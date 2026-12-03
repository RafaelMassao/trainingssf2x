-- V20 PROBE 1 - teto da lista de objetos do overlay
--
-- O HUD ocupa as slots 621..701 (81 registros) porque a V7 assumiu que o
-- terminador original fica na slot 702. Para banner + etiquetas + barras de stun
-- juntos preciso saber se ha espaco alem disso. Este probe carrega a ROM10 do kit
-- (mesmo truque do v18i_loader.lua), entra em luta Boxer x Boxer, fotografa a
-- tabela e escreve registros de teste em slots altas, fotografando a tela antes e
-- depois. A compara de pixels (tools/check_v20_pool.py) diz quais slots novas
-- aparecem de fato na tela.

local OUT = (os.getenv('V20_OUT') or './')
local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end

-- 1) ROM10 --------------------------------------------------------------------
local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
if not fh then print('V20P ERRO: sem chips/ssf2xjdi_training.10\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print(string.format('V20P ROM10 bytes=%d hook_rom3=0x%04x\n', #raw, prog:read_direct_u16(0x782a0)))

-- 2) tabela de objetos --------------------------------------------------------
local OBJ = 0x700000
local function rd8(i)
  local a = OBJ + i * 8
  return { prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6) }
end
local function wr8(i, w)
  local a = OBJ + i * 8
  for _, b in ipairs({ a, a + 0x8000 }) do
    prog:write_direct_u16(b, w[1]); prog:write_direct_u16(b + 2, w[2])
    prog:write_direct_u16(b + 4, w[3]); prog:write_direct_u16(b + 6, w[4])
  end
end

local TESTES = { 702, 703, 704, 710, 720, 740, 760, 800, 900, 1000 }
local function escreve_teste()
  local base = rd8(621)                       -- registro modelo (underlay do HUD)
  for n, slot in ipairs(TESTES) do
    local w = { base[1], base[2], base[3], base[4] }
    w[1] = 0xe000 | (32 + n * 32)             -- x
    w[2] = 0x0098 + n * 10                    -- y
    wr8(slot, w)
    print(string.format('V20P teste slot=%4d x=%3d y=%3d tile=%04X attr=%04X\n',
        slot, 32 + n * 32, 0x98 + n * 10, w[3], w[4]))
  end
end

local function dump(tag, de, ate)
  local nz, ultimo = 0, -1
  for i = 0, 1023 do
    local w = rd8(i)
    if w[1] ~= 0 or w[2] ~= 0 or w[3] ~= 0 or w[4] ~= 0 then nz = nz + 1; ultimo = i end
  end
  print(string.format('V20P %s: nao_zero=%d ultimo_slot=%d\n', tag, nz, ultimo))
  for i = de, ate do
    local w = rd8(i)
    print(string.format('V20P   %s slot %4d  %04X %04X %04X %04X\n', tag, i, w[1], w[2], w[3], w[4]))
  end
end

local function snap(tag)
  local ok, err = pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'pool-' .. tag .. '.png') end)
  print('V20P snap ' .. tag .. ' ok=' .. tostring(ok) .. ' ' .. tostring(err) .. '\n')
end

-- 3) driver: duas fichas, 1P, 2P, Boxer dos dois lados ------------------------
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local LP = ports[':IN1'].fields['P1 Button 4']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(2000, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(3200, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

local frame, tfight, st = 0, nil, 'menu'
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20P LUTA em frame=%d\n', frame))
  end
  if frame == 1800 then snap('menu') end
  if tfight and frame == tfight + 100 then
    dump('antes', 615, 625); dump('antes borda', 698, 712); snap('antes')
  end
  if tfight and frame == tfight + 130 then escreve_teste() end
  if tfight and frame == tfight + 170 then
    dump('depois', 698, 712); snap('depois')
    for _, slot in ipairs({ 702, 704, 720, 800, 1000 }) do
      local w = rd8(slot)
      print(string.format('V20P persistiu slot=%4d -> %04X %04X %04X %04X\n', slot, w[1], w[2], w[3], w[4]))
    end
  end
  if tfight and frame == tfight + 230 then
    print(string.format('V20P stun p1=%02X p2=%02X | link p1=%04X p2=%04X | dizzy p1=%04X p2=%04X\n',
        prog:read_u8(0xff84ad), prog:read_u8(0xff88ad), prog:read_u16(0xff84ab), prog:read_u16(0xff88ab),
        prog:read_u16(0xff84ae), prog:read_u16(0xff88ae)))
    print('V20P FIM\n'); manager.machine:exit()
  end
  if frame > 7000 then print('V20P TIMEOUT sem luta frame=' .. frame .. '\n'); manager.machine:exit() end
end)
print('V20P inicio\n')
