-- V35 PROBE 109 - A/B deterministico da regra "primeiro toque stun, depois NORMAL".
--  R1 SEMPRE, golpe em boneco EM PE            -> tem de stunar na hora (diz+1)
--  R2 SEMPRE, golpe com +0x03 forcado em 0x0E  -> V34 stunava de novo e zerava o
--      medidor; V35 tem de somar +0x5C/+0x5E igual ao NORMAL e nao stunar.
--  R3 SEMPRE, boneco ATACANDO (P2 socando)     -> tem de continuar stunando na hora
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local CHIP = os.getenv('V35_CHIP')
local TAG = os.getenv('V35_TAG') or 'new'
local LOG = io.open(OUT .. 'p109_' .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P109 ' .. TAG .. ' chip ' .. CHIP .. '\n')
local P1, P2 = 0xff844e, 0xff884e
local function b8(a) return prog:read_u8(a) end
local function b16(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f(n) return in0.fields[n] end
local b1, bf2 = f('P1 Button 1'), f('P2 Button 1')
-- t0, t1, period, poke0e, p2socando
local PH = { {60,200,45,0,0,'R1-neutro'}, {210,380,14,1,0,'R2-reak'}, {390,560,14,0,1,'R3-atacando'} }
local frame, tfight, pin1, pin2, prev = 0, nil, nil, nil, nil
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
    prog:write_u8(0xff7f04, 2)   -- SEMPRE
    say(string.format('P109 LUTA %d modo=2\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local cur = nil
  for _, p in ipairs(PH) do if t >= p[1] and t < p[2] then cur = p end end
  b1:clear_value(); bf2:clear_value()
  if cur then
    local k = t - cur[1]
    if k == 0 then
      pin1 = b16(P1 + 6); pin2 = pin1 + 34
      say(string.format('P109 %s inicio period=%d poke0e=%d p2atk=%d st=%d met=%d win=%d\n',
        cur[6], cur[3], cur[4], cur[5], b8(P2 + 3), b16(P2 + 0x5e), b16(P2 + 0x5c)))
    end
    prog:write_u16(P1 + 6, pin1); prog:write_u16(P2 + 6, pin2)
    if cur[5] == 1 and k % 6 < 3 then bf2:set_value(1) end     -- boneco socando
    if cur[4] == 1 then prog:write_u8(P2 + 3, 0x0e) end        -- vitima "apanhando"
    if k % cur[3] < 3 then b1:set_value(1) end
  end
  local s = string.format('%d %d %d %d %d %d', b8(P2 + 3), b8(P2 + 0x123), b16(P2 + 0x5c),
    b16(P2 + 0x5e), b8(P2 + 0x256), b16(P2 + 0x2a))
  if cur and s ~= prev then
    say(string.format('CH t=%-4d %-12s st=%-3d f123=%d win=%-3d met=%-3d diz=%d hp2=%d\n',
      t, cur[6], b8(P2 + 3), b8(P2 + 0x123), b16(P2 + 0x5c), b16(P2 + 0x5e), b8(P2 + 0x256),
      b16(P2 + 0x2a)))
    prev = s
  end
  if t == 570 then say('P109 FIM\n'); manager.machine:exit() end
  if frame > 15000 then say('P109 TIMEOUT\n'); manager.machine:exit() end
end)
say('P109 inicio\n')
