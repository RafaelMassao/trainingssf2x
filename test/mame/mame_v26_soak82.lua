-- V25 PROBE 82 - soak com HIT REAL: aproxima o P1 e bate, conferindo medidor /
-- janela de stun / contador da sombra e fotografando o painel no fim.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p82'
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
say('P82 chip (chip atual da entrega) recarregado\n')

local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local right, jab, strong = in0.fields['P1 Right'], in0.fields['P1 Button 1'], in0.fields['P1 Button 3']

local frame, tfight, bad, hits = 0, nil, 0, 0
local maxmed, maxwin = 0, 0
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
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    say(string.format('P82 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t > 20 and t <= 1400 then
    -- fecha a distancia nas primeiras 60 frames e depois bate em ritmo
    if t < 90 then right:set_value(1) else right:clear_value() end
    local ph = (t - 90) % 24
    if ph >= 0 and ph < 3 then jab:set_value(1) elseif ph == 3 then jab:clear_value() end
    if ph == 12 and t >= 120 then strong:set_value(1) elseif ph == 15 then strong:clear_value() end
    local st = prog:read_u16(0xff8008)
    if st ~= 0x0a then
      bad = bad + 1
      if bad <= 6 then say(string.format('P82 t=%d estado=%04X (reset?)\n', t, st)) end
    end
    local med, win, sh = prog:read_u8(0xff88ad), prog:read_u8(0xff88ab), prog:read_u8(0xff301f)
    if med > maxmed then maxmed = med end
    if win > maxwin then maxwin = win end
    if sh > hits then hits = sh end
    if (t - 20) % 200 == 0 then
      say(string.format('P82 t=%d sombra=%d medidor=%d janela=%d estado=%04X\n', t, sh, med, win, st))
    end
  else
    right:clear_value(); jab:clear_value(); strong:clear_value()
  end
  if t == 1402 then
    say(string.format('P82 FIM: hits sombra=%d max medidor=%d max janela=%d bad=%d\n',
        hits, maxmed, maxwin, bad))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    manager.machine:exit()
  end
  if frame > 20000 then say('P82 TIMEOUT\n'); manager.machine:exit() end
end)
say('P82 inicio\n')
