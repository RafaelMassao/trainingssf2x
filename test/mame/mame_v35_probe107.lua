-- V35 PROBE 107 - prova da correcao do SEMPRE.
--   FASE A: SEMPRE, golpes ESPACADOS (deve stunar em cada golpe, como antes).
--   FASE B: SEMPRE, golpes ENCADEADOS com as posicoes pinadas (combo de verdade).
--   FASE C: NORMAL, mesmo padrao da B  -> referencia da contabilidade.
--   FASE D: NUNCA, mesmo padrao         -> garde de nao-regressao.
-- Chip e log vao por variavel de ambiente (V35_CHIP / V35_LOG) para rodar o
-- mesmo roteiro na ROM da V34 (antes) e na da V35 (depois).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local CHIP = os.getenv('V35_CHIP')
  or '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOGP = os.getenv('V35_LOG') or (OUT .. 'p107.log')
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
say('P107 chip ' .. CHIP .. ' (' .. #raw .. ' B)\n')

local P1, P2 = 0xff844e, 0xff884e
local function b8(a) return prog:read_u8(a) end
local function b16(a) return prog:read_u16(a) end

local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f(name) return in0.fields[name] end
local d1, r1, u1, b1, b3 = f('P1 Down'), f('P1 Right'), f('P1 Up'), f('P1 Button 1'), f('P1 Button 3')

local PH = { {60,300,2,'A-sempre-solo',50}, {320,560,2,'B-sempre-combo',12},
             {580,820,0,'C-normal-combo',12}, {840,1000,1,'D-nunca',12} }
local frame, tfight, pin1, pin2 = 0, nil, nil, nil
local prev = {}
local function sig()
  return table.concat({b8(P2+0x03), b8(P2+0x123), b8(P2+0x124), b16(P2+0x005c), b16(P2+0x005e),
    b8(P2+0x256), b8(P2+0x2b1), b8(P2+0x55), b16(P2+0x002a), b16(P1+0x002a)}, ',') end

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
    prog:write_u8(0xff7f00, 1); prog:write_u8(0xff7f02, 1)   -- vida cheia dos dois
    prog:write_u8(0xff7f03, 0)
    say(string.format('P107 LUTA %d x1=%04x x2=%04x\n', tfight, b16(P1+6), b16(P2+6)))
  end
  if not tfight then return end
  local t = frame - tfight
  local cur = nil
  for _,p in ipairs(PH) do if t>=p[1] and t<p[2] then cur = p end end
  d1:clear_value(); r1:clear_value(); u1:clear_value(); b1:clear_value(); b3:clear_value()
  if cur then
    prog:write_u8(0xff7f04, cur[3])
    local t0, period = cur[1], cur[5]
    local k = t - t0
    if k == 0 then
      pin1 = b16(P1+6); pin2 = pin1 + 46
      say(string.format('P107 %s inicio modo=%d period=%d pin1=%04x pin2=%04x\n',
        cur[4], cur[3], period, pin1, pin2))
    end
    prog:write_u16(P1+6, pin1); prog:write_u16(P2+6, pin2)   -- posicoes travadas
    if k % period < 3 then b1:set_value(1) end               -- jab (pulsos limpos)
    if k % 40 < 4 then r1:set_value(1) end                   -- empurra pra dentro do alcance
  end
  local s = sig()
  if cur and (s ~= prev[1] or t % 7 == 0) then
    local v = {}
    for x in s:gmatch('[^,]+') do v[#v+1] = x end
    say(string.format('TR t=%d %-14s st=%3s f123=%s f124=%s win=%3s met=%3s diz=%s stp=%s atk=%s hp2=%s hp1=%s\n',
      t, cur[4], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10]))
  end
  prev[1] = s
  if t == 1010 then say('P107 FIM\n'); manager.machine:exit() end
  if frame > 14000 then say('P107 TIMEOUT\n'); manager.machine:exit() end
end)
say('P107 inicio\n')
