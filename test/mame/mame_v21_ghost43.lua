-- V21 PROBE 43 - GHOST NA CARA, SEM ESPERANCA DE SONDA ANTIGA.
-- A bateria (V20 e V21, os dois chips) devolve amostras=0/len=0: a sonda velha
-- nao consegue mais ligar a gravacao neste ambiente.  Esta sonda fala direto com
-- a RAM do recurso (STATE 0xFF3002, FLAGS 0xFF3003, ERR 0xFF3004, BANNER
-- 0xFF3005, LEN 0xFF3006, POS 0xFF3008, SEQ 0xFF300C, FACE 0xFF3013) e pergunta
-- o basico: o toque duplo de ficha liga GH_STATE=1?  O manche do P1 passa a
-- mover o P2 e o LEN cresce?  Um toque simples reproduz (STATE=2)?
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p43')
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2'].fields
local f0 = ports[':IN0'].fields
local f1 = ports[':IN1'].fields
local coin, s1, s2 = in2['Coin 1'], in2['1 Player Start'], in2['2 Players Start']
local RT, LT, DN = f0['P1 Right'], f0['P1 Left'], f0['P1 Down']
local B1 = f1['P1 Button 1']

local ST, FL, ER, BN, LN, PS, SQ, FC = 0xff3002, 0xff3003, 0xff3004, 0xff3005,
                                      0xff3006, 0xff3008, 0xff300c, 0xff3013
local X1, X2 = 0xff8454, 0xff8854
local frame, tfight = 0, nil
local pend = {}
local function pulse(field, on, off)
  table.insert(pend, { f = field, on = frame + on, off = frame + on + off, done = false })
end
local function twice()                 -- toque duplo: PLIM-PLIM (20 quadros)
  pulse(coin, 0, 6); pulse(coin, 14, 6)
end
local function once() pulse(coin, 0, 6) end
local function snap(nome)
  say(string.format('P43 %-10s st=%d flags=%02X err=%d banner=%d len=%d pos=%d seq=%d face=%d x1=%d x2=%d\n',
    nome, prog:read_u8(ST), prog:read_u8(FL), prog:read_u8(ER), prog:read_u8(BN),
    prog:read_u8(LN), prog:read_u8(PS), prog:read_u16(SQ), prog:read_u8(FC),
    prog:read_u16(X1), prog:read_u16(X2)))
end
emu.register_frame_done(function()
  frame = frame + 1
  for _, p in ipairs(pend) do
    if not p.done and frame == p.on then p.f:set_value(1) end
    if not p.done and frame == p.off then p.f:clear_value(); p.done = true end
  end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1106 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1126 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f04, 0)
    say(string.format('P43 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then snap('base') end
  if t == 120 then twice() say('P43 toque duplo enviado\n') end
  if t == 200 then snap('apos2toques') end
  if t == 210 then RT:clear_value() end
  if t >= 210 and t < 330 then
    if (t % 30) == 0 then RT:set_value(1) end
    if (t % 30) == 15 then RT:clear_value() end
    if (t % 60) == 30 then pulse(B1, 0, 5) end
  end
  if t == 340 then snap('fim-gravacao'); RT:clear_value(); LT:clear_value(); DN:clear_value() end
  if t == 350 then once() say('P43 um toque (tocar)\n') end
  if t == 420 then snap('tocando-1') end
  if t == 600 then snap('tocando-2') end
  if t == 900 then snap('fim') end
  if (t % 40) == 0 and t < 360 then snap('t' .. t) end
  if t >= 900 then
    local ok = prog:read_u8(ST)
    say(string.format('P43 VEREDITO estado_final=%d len=%d seq=%d banner=%d err=%d\n', ok, prog:read_u8(LN), prog:read_u16(SQ), prog:read_u8(BN), prog:read_u8(ER)))
    manager.machine:exit()
  end
  if frame > 6200 then say('P43 TIMEOUT\n'); manager.machine:exit() end
end)
say('P43 inicio\n')
