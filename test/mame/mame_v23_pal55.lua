-- V23 PROBE 55 - QUAL LINHA DE PALETA DA FONTE FICA BRANCA COM CONTORNO PRETO.
-- A sonda 54 leu a CPS-B: a linha 8 (a da V22) tem branco na caneta 7 mas a
-- caneta mais escura dela e (0,34,85), azul - por isso o texto sai com sombra
-- azedando.  Aqui varre as linhas onde a paleta tem branco E preto, fotografando
-- o painel, e mede quantos pixels brancos e quantos azuis/vermelhos de contorno.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p55'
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
local colat = nil
for p = 0x380000, 0x390000, 2 do
  if prog:read_u16(p) == 0x387C and prog:read_u16(p + 2) == 0x0008 then colat = p + 2; break end
end
say(string.format('P55 pastilha da cor em %s\n', colat and string.format('%06X', colat) or 'NAO'))
local CAND = { 0x0008, 0x0006, 0x000a, 0x000b, 0x000c, 0x000e, 0x000f, 0x0019,
               0x0001, 0x000d, 0x0010, 0x0024, 0x0025, 0x0100, 0x0106, 0x010b }
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0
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
    prog:write_u8(0xff88ad, 20)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P55 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 20)
  prog:write_u8(0xff88ab, 90)
  if t < 40 then return end
  if lote == 0 then lote = 1; return end
  local v = CAND[lote]
  if not v then say('P55 FIM\n'); manager.machine:exit() end
  poke16(colat, v)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P55 lote=%d attr=%04X\n', lote, v))
  lote = lote + 1
  if frame > 9000 then say('P55 TIMEOUT\n'); manager.machine:exit() end
end)
say('P55 inicio\n')
