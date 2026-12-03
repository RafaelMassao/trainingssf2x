-- V20 PROBE 15 - quanto a lista NATIVA de objetos desce, em cena pesada
--
-- A V9S reserva os slots 621..701 da tabela (0x701368..0x7015F0) e o comentario
-- diz "para antes do terminador original 702".  A V20 precisa de ~139 registros
-- (etiquetas sempre + banner + 4 barras), entao o teto vai subir.  Antes de subir
-- o teto preciso saber se o JOGO usa slots altos: `native_palette_bitmap_v7` le o
-- "descending-list low-water mark" em 0xFF82BE / 0xFF82C0 e varre [mark, 621).
-- Esse probe grava, quadro a quadro, o menor valor visto nessas duas palavras e o
-- minimo global da luta inteira (com dizzy forcado = estrelas, que e quando a
-- tabela mais enche).  Se o minimo ficar longe do nosso teto, o teto novo e seguro.
local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function peek16(a) return prog:read_u16(a) end
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1 = ports[':P1']
local frame, minbe, minc0, nfight = 0, 65535, 65535, 0
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(3400, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
-- dizzy forcado (modo 2 do menu) -> estrelas no boneco = mais objetos na tabela
at(3500, function() prog:write_u8(0xff7f04, 0x02); print('V20Q dizzy=SEMPRE\n') end)
-- golpe forte repetido no boneco para gerar hits, freezes e efeito de impacto
local kick = 0
for t = 3600, 8200, 30 do
  at(t, function() kick = kick + 1
    prog:write_u16(0xff808a, 0x0007)      -- IN1 espelho: LK+MK+HK forcados? (0=normal)
  end)
  at(t + 6, function() prog:write_u16(0xff808a, 0x0007) end)
  at(t + 14, function() prog:write_u16(0xff808a, 0x0000) end)
end
at(8400, function()
  print(string.format('V20Q FIM lutas=%d quadros=%d minBE=%d minC0=%d\n', kick, frame, minbe, minc0))
  manager.machine:exit()
end)

emu.register_frame_done(function()
  frame = frame + 1
  local e = Q[1]
  if e and frame >= e.f then table.remove(Q, 1); pcall(e.fn) end
  if frame < 3350 then return end
  local be, c0 = peek16(0xff82be), peek16(0xff82c0)
  if peek16(0xff8008) == 0x000a then
    nfight = nfight + 1
    if be < minbe then minbe = be end
    if c0 < minc0 then minc0 = c0 end
  end
  if frame % 300 == 0 then
    print(string.format('V20Q t=%d BE=%d C0=%d minBE=%d minC0=%d st=%04X\n',
        frame, be, c0, minbe, minc0, peek16(0xff8008)))
  end
end)
print('V20Q inicio do probe de low-water\n')
