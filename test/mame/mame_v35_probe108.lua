-- V35 PROBE 108 - medir o mecanismo que decide a arquitetura do SEMPRE:
--  P1  duracao exata da reacao de golpe (estado +0x03 quadro a quadro)
--  P2  o que acontece se +0x123 for escrito com o boneco NEUTRO (dizzy na hora?
--      ou flag pendurado?)  -> decide "adiar o stun para o fim da sequencia"
--  P3  cadeia de jabs em NORMAL com distancia travada: gap real entre golpes
--      e contabilizacao de +0x5C/+0x5E
--  P4  golpe forte (queda): quais valores assume o estado +0x03
--  P5  mesma cadeia da P3 com o ROM V35 em SEMPRE (comportamento atual)
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local CHIP = os.getenv('V35_CHIP')
  or '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOGP = os.getenv('V35_LOG') or (OUT .. 'p108.log')
local LOG = io.open(LOGP, 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P108 chip ' .. CHIP .. '\n')

local P1, P2 = 0xff844e, 0xff884e
local function b8(a) return prog:read_u8(a) end
local function b16(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f(n) return in0.fields[n] end
local r1, b1, b3 = f('P1 Right'), f('P1 Button 1'), f('P1 Button 3')
-- fase: t0, t1, modo, nome, period(0=nada), pin(1=trava distancia), gap
local PH = {
  { 60, 200, 0, 'P1-reak',   0, 1, 0 },
  {210, 340, 0, 'P2-flag',   0, 1, 0 },
  {350, 500, 0, 'P3-chain', 14, 1, 0 },
  {510, 660, 0, 'P4-forte', 45, 1, 0 },
  {670, 830, 2, 'P5-sempre',14, 1, 0 },
}
local frame, tfight, pin1, pin2 = 0, nil, nil, nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if b16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f00, 1); prog:write_u8(0xff7f02, 1); prog:write_u8(0xff7f03, 0)
    say(string.format('P108 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local cur = nil
  for _, p in ipairs(PH) do if t >= p[1] and t < p[2] then cur = p end end
  r1:clear_value(); b1:clear_value(); b3:clear_value()
  if cur then
    prog:write_u8(0xff7f04, cur[3])
    local t0, period = cur[1], cur[5]
    local k = t - t0
    if k == 0 then
      pin1 = b16(P1 + 6); pin2 = pin1 + 34
      say(string.format('P108 %s inicio modo=%d period=%d x1=%04x x2=%04x st=%d met=%d win=%d\n',
        cur[4], cur[3], period, pin1, pin2, b8(P2 + 3), b16(P2 + 0x5e), b16(P2 + 0x5c)))
    end
    if cur[6] == 1 then prog:write_u16(P1 + 6, pin1); prog:write_u16(P2 + 6, pin2) end
    if cur[4] == 'P1-reak' and k == 20 then b1:set_value(1) end           -- 1 jab isolado
    if cur[4] == 'P1-reak' and k == 21 then b1:set_value(1) end
    if cur[4] == 'P2-flag' and k == 10 then prog:write_u8(P2 + 0x123, 1)  -- POKE em neutro
      end
    if cur[4] == 'P2-flag' and k == 100 then prog:write_u8(P2 + 0x123, 0) end
    if period > 0 and k % period < 3 then
      if cur[4] == 'P4-forte' then b3:set_value(1) else b1:set_value(1) end
    end
  end
  if cur then
    say(string.format('FR t=%d %-9s st=%3d s04=%02x f123=%d f124=%d blk=%d atk=%3d win=%3d met=%3d diz=%d stp=%d dist=%d hp2=%d\n',
      t, cur[4], b8(P2 + 3), b8(P2 + 4), b8(P2 + 0x123), b8(P2 + 0x124), b8(P2 + 0x49),
      b8(P2 + 0x55), b16(P2 + 0x5c), b16(P2 + 0x5e), b8(P2 + 0x256), b8(P2 + 0x2b1),
      b16(P2 + 6) - b16(P1 + 6), b16(P2 + 0x2a)))
  end
  if t == 840 then say('P108 FIM\n'); manager.machine:exit() end
  if frame > 15000 then say('P108 TIMEOUT\n'); manager.machine:exit() end
end)
say('P108 inicio\n')
