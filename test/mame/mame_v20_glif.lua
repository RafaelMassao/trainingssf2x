-- V20 PROBE 14 - varrer codigos de glifo da fonte atras de um bloco SOLIDO e CLARO
--
-- As etiquetas usam %a4 = palavra em 0xFF7F1E (FONT_DRAW_WORD). Leio esse valor do
-- RAM e uso como atributo dos testes: assim o glifo sai na MESMA cor do texto do
-- HUD. Preencho os 10 registros do underlay com glifos consecutivos e tiro 24
-- fotos; a analise mede, por retangulo, quantos pixels claros o tile cobre.
-- O vencedor vira o preenchimento das barras de stun.
local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/pool/')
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

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = peek16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(3200, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

local frame, tfight, attr_font = 0, nil, nil

local function lote(b)
  for i = 0, 9 do
    poke16(TAB + i * 8 + 0, 0xe000 + (88 + i * 32))
    poke16(TAB + i * 8 + 2, 64)
    poke16(TAB + i * 8 + 4, 0x8000 + 0x20 + b * 10 + i)
    poke16(TAB + i * 8 + 6, attr_font)
  end
end

local NB = 23
for b = 0, NB do
  at(4400 + b * 40, function()
    lote(b)
    print(string.format('V20Q lote %d codigos %02X..%02X attr=%04X\n',
        b, 0x20 + b * 10, 0x20 + b * 10 + 9, attr_font))
  end)
  at(4400 + b * 40 + 30, function()
    manager.machine.screens[':screen']:snapshot(OUT .. string.format('glif-%02d.png', b))
  end)
end
at(4400 + (NB + 1) * 40, function()
  restaurar(); print('V20Q restaurado\n'); manager.machine:exit()
end)

emu.register_frame_done(function()
  frame = frame + 1
  if not attr_font and frame > 100 then
    attr_font = peek16(0xff7f1e)
    print(string.format('V20Q FONT_DRAW_WORD=%04X\n', attr_font))
  end
  for j = #Q, 1, -1 do
    if frame >= Q[j].f and attr_font then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20Q LUTA frame=%d\n', frame))
  end
  if frame > 8000 then restaurar(); print('V20Q TIMEOUT\n'); manager.machine:exit() end
end)
print('V20Q inicio\n')
