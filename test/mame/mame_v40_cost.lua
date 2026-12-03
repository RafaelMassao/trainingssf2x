-- Sonda V40-D (v72..v75): CUSTO NO HOST, por combinacao de HUD/HITBOX.
-- O MAME com -nothrottle gasta tempo de CPU proporcional ao trabalho da maquina
-- emulada.  Se o nosso codigo come parte do orcamento do quadro, isso aparece
-- como "Average speed" MENOR na mesma cena.  Para a cena ser identica nas quatro
-- corridas, o roteiro de inputs e deterministico (mesma frame, mesmo botao) e a
-- unica coisa que muda e o byte da opcao,forcado no mesmo quadro em todas.
-- Leitura: V40_COMBO=00 | 10 | 01 | 11
local TAG = os.getenv('V38_TAG') or 'v72'
local COMBO = os.getenv('V40_COMBO') or '00'
local HUDV, HITV = tonumber(COMBO:sub(1, 1)), tonumber(COMBO:sub(2, 2))
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local K = { up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'], b3 = in0.fields['P1 Button 3'] }
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local frame, tfight, rel, holds, setado = 0, nil, {}, {}, false
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  for i = #holds, 1, -1 do if frame >= holds[i].at then holds[i].k:clear_value(); table.remove(holds, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then tfight = frame end
  if not tfight then return end
  local t = frame - tfight
  if not setado and t == 2 then
    setado = true
    prog:write_u8(HUD_ON, HUDV); prog:write_u8(HIT_ON, HITV)
    say(string.format('%s combo=%s HUD=%d HIT=%d LUTA=%d\n', TAG, COMBO, HUDV, HITV, tfight))
  end
  -- ROTEIRO DETERMINISTICO (identico nas quatro corridas)
  local cyc = t % 120
  if t < 40 then                       -- estabiliza apos o round start
  elseif cyc < 26 then hold(K.right, 22)
  elseif cyc < 52 then hold(K.left, 22)
  elseif cyc < 60 then pulse(K.b1, 8)
  elseif cyc < 90 then hold(K.down, 26); pulse(K.b2, 8)
  else pulse(K.b3, 10); hold(K.up, 20) end
  if t == 900 then
    say(string.format('%s FIM combo=%s t=%d HUD=%d HIT=%d PREV=%d PLOW=%d\n',
        TAG, COMBO, t, b(HUD_ON), b(HIT_ON), b(0xff7f19), w(0xff7fb8)))
    LOG:close(); manager.machine:exit()
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio combo=' .. COMBO .. '\n')
