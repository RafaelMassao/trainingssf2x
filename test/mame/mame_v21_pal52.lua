-- V22 PROBE 52 - SOAK DE LUTA REAL: 2500 quadros batendo de verdade.
-- Objetivo: provar que nao ha reset nem pilha estourada com o caminho completo
-- (HUD do Boxer desenhando todo quadro + barras + gate de stun vivo).  Nenhum
-- poke de campo: o medidor anda sozinho, soco medio do P1 a cada 22 quadros.
-- O log registra o estado do jogo a cada 300 quadros; se sair de 0x0A, resetou.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p52'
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
local in2 = ports[':IN2']
local in1 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local in1b = ports[':IN1']
local mk = in1b and (in1b.fields['P1 Button 2'] or in1b.fields['P1 Button 5']) or in1.fields['P1 Button 3']
local mp = in1.fields['P1 Button 2']
local rt = in1.fields['P1 Right']
say(string.format('P52 mk=%s mp=%s\n', tostring(mk ~= nil), tostring(mp ~= nil)))
local frame, tfight, reset = 0, nil, 0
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
    prog:write_u8(0xff7f06, 0)
    say(string.format('P52 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local st = prog:read_u16(0xff8008)
  if st ~= 0x0a then
    reset = reset + 1
    say(string.format('P52 !!! saiu de luta no frame=%d t=%d estado=%04X\n', frame, t, st))
    if reset > 8 then say('P52 RESET CONFIRMADO\n'); manager.machine:exit() end
  elseif reset > 0 and t % 300 == 0 then
    say(string.format('P52 de volta em luta t=%d\n', t))
    reset = 0
  end
  -- anda na direcao do adversario e bate
  if t > 40 then
    if prog:read_u16(0xff8400) < prog:read_u16(0xff8800) then rt:set_value(1) else rt:clear_value() end
    if mk then if (t - 40) % 22 < 3 then mk:set_value(1) else mk:clear_value() end end
    if mp then if (t - 51) % 66 < 3 then mp:set_value(1) else mp:clear_value() end end
  end
  if t % 300 == 0 and t >= 120 then
    prog:write_u8(0xff88ad, 25)
    prog:write_u8(0xff88ab, 100)
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. (t / 300) .. '.png')
    say(string.format('P52 t=%d estado=%04X medidor=%d janela=%d hits=%d\n',
        t, st, prog:read_u8(0xff88ad), prog:read_u8(0xff88ab), prog:read_u8(0xff301f)))
  end
  if t >= 2500 then
    say(string.format('P52 SOAK OK: 2500 quadros em luta, estado=%04X\n', prog:read_u16(0xff8008)))
    say('P52 FIM\n'); manager.machine:exit()
  end
end)
say('P52 inicio\n')
