-- V25 PROBE 80 - validacao da mudanca cirurgica.
-- Espera: a tabela viva identica a da V22 (dump da sonda 78), com UMA diferenca:
-- o recheio das barras passa de w2=F264 para w2=E7A4 (o azulejo da barra de
-- vida).  Painel (F270/0x1109), trilha (F270/0x0009), texto (fonte com attr
-- 0x0008) e geometria (sy 48/60/72) nao podem ter mudado.  Depois: 1200 quadros
-- de soco/chute do P1 contando resets.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p80'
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
say('P80 chip V25 recarregado (' .. #raw .. ' bytes)\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local btn2, btn5 = in0.fields['P1 Button 2'], in0.fields['P1 Button 5']
local frame, tfight, resets = 0, nil, 0
local seen = {}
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
    say(string.format('P80 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t <= 44 then prog:write_u8(0xff88ad, 24); prog:write_u8(0xff88ab, 60) end
  if t == 40 then
    say('P80 ===== tabela viva (overlay) =====\n')
    for i = 0, 110 do
      local a = 0x709368 + i * 8
      local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2),
          prog:read_u16(a + 4), prog:read_u16(a + 6)
      if w0 ~= 0 or w1 ~= 0 or w2 ~= 0 or w3 ~= 0 then
        local key = string.format('%04X/%04X', w2, w3)
        seen[key] = (seen[key] or 0) + 1
        say(string.format('P80 r%03d sx=%4d sy=%4d w2=%04X w3=%04X\n', i,
            (w0 % 0x200) - 64, (w1 % 0x200) - 16, w2, w3))
      end
    end
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-painel.png')
    say('P80 foto painel\n')
  end
  if t > 44 and t <= 1244 then
    if (t - 44) % 24 < 3 then btn2:set_value(1) elseif (t - 44) % 24 < 6 then btn5:set_value(1)
    else btn2:clear_value(); btn5:clear_value() end
    if prog:read_u16(0xff8008) ~= 0x0a then
      resets = resets + 1
      if resets < 8 then say(string.format('P80 t=%d estado=%04X\n', t, prog:read_u16(0xff8008))) end
    end
  else
    btn2:clear_value(); btn5:clear_value()
  end
  if t == 1250 then
    say('P80 ===== resumo de (tile/attr) vistos =====\n')
    for k, v in pairs(seen) do say(string.format('P80 %s x%d\n', k, v)) end
    say(string.format('P80 soak 1200 quadros: amostras fora do estado 0x0A = %d\n', resets))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-soak.png')
    say('P80 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P80 TIMEOUT\n'); manager.machine:exit() end
end)
say('P80 inicio\n')
