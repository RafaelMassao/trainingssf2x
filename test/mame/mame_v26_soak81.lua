-- V25 PROBE 81 - soak de regressao (1500 quadros de soco/chute) + nomes dos
-- campos de :IN0 (a sonda 81 errou porque 'P1 Button 5' nao existe neste set).
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p81'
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
say('P81 chip V25 recarregado\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
for name, f in pairs(in0.fields) do say('P81 IN0 campo: ' .. name .. '\n') end
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function pick(...)
  for _, n in ipairs({ ... }) do if in0.fields[n] then return in0.fields[n] end end
  return nil
end
local b_punch, b_kick = pick('P1 Button 1', 'P1 Button 2'), pick('P1 Button 3', 'P1 Button 4', 'P1 Button 5')
say(string.format('P81 punch=%s kick=%s\n', b_punch and 'ok' or 'NAO', b_kick and 'ok' or 'NAO'))

local frame, tfight, bad, amostras = 0, nil, 0, 0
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
    say(string.format('P81 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t > 20 and t <= 1520 then
    amostras = amostras + 1
    local ph = (t - 20) % 20
    if ph < 3 and b_punch then b_punch:set_value(1) elseif ph == 3 and b_punch then b_punch:clear_value() end
    if ph == 8 and b_kick then b_kick:set_value(1) elseif ph == 11 and b_kick then b_kick:clear_value() end
    local st = prog:read_u16(0xff8008)
    if st ~= 0x0a then
      bad = bad + 1
      if bad <= 6 then say(string.format('P81 t=%d estado=%04X (reset?)\n', t, st)) end
    end
    if (t - 20) % 300 == 0 then
      say(string.format('P81 soak t=%d golpes vistos pela sombra=%d medidor=%d janela=%d bad=%d\n',
          t, prog:read_u8(0xff301f), prog:read_u8(0xff88ad), prog:read_u8(0xff88ab), bad))
    end
  else
    if b_punch then b_punch:clear_value() end
    if b_kick then b_kick:clear_value() end
  end
  if t == 1522 then
    say(string.format('P81 FIM soak: amostras=%d fora-do-estado=%d\n', amostras, bad))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    manager.machine:exit()
  end
  if frame > 20000 then say('P81 TIMEOUT\n'); manager.machine:exit() end
end)
say('P81 inicio\n')
