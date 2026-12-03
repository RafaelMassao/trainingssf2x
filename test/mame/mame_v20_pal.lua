-- V20 PROBE 13 - (a) paleta do tile opaco  (b) teto real da lista de objetos
--
-- (a) os 10 registros do underlay viram o MESMO tile opaco (0x0100, que no probe
--     11 desenhou bloco preto) com grupos de paleta diferentes; assim escolho a
--     cor do preenchimento da barra sem rebuild.
-- (b) depois removo o pulo de etiquetas (nops em 0x38193A) e elevo os imediais de
--     OBJ_END (0x380B6C e 0x3804F2) para valores maiores, contando pixels brancos
--     na banda do HUD: se aumentar, ha folga para as barras.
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
local function ler32(a) return peek16(a) * 65536 + peek16(a + 2) end
local function escreve32(a, v) poke16(a, v // 65536); poke16(a + 2, v % 65536) end
local r8 = function(a) return prog:read_u8(a) end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V20P chip carregada\n')

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = peek16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local SKIP_BRANCH = 0x38193A    -- bne.w .gh_v18_skip_labels (2 words)
local CLAMP_EMIT = 0x380B6C     -- long do cmpa.l #OBJ_END,%a1 em emit_char
local CLAMP_CLEAR = 0x3804F2    -- long do cmpa.l #OBJ_END,%a1 no clear_overlay_tail
local grupos = { 0x0d, 0x0e, 0x0f, 0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16 }
local skip_original, emit_original, tail_original = nil, nil, nil

local function set_end(v) escreve32(CLAMP_EMIT, v); escreve32(CLAMP_CLEAR, v) end
local function pulo_off() poke16(SKIP_BRANCH, 0x4E71); poke16(SKIP_BRANCH + 2, 0x4E71) end
local function pulo_on()
  poke16(SKIP_BRANCH, skip_original[1]); poke16(SKIP_BRANCH + 2, skip_original[2])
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

local frame, tfight = 0, nil

at(4200, function()
  skip_original = { peek16(SKIP_BRANCH), peek16(SKIP_BRANCH + 2) }
  emit_original = ler32(CLAMP_EMIT); tail_original = ler32(CLAMP_CLEAR)
  print(string.format('V20P orig skip=%04X %04X emit=%06X tail=%06X tst=%04X\n',
      skip_original[1], skip_original[2], emit_original, tail_original,
      peek16(SKIP_BRANCH - 6)))
  local ok, e = pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'pal-00-base.png') end)
  print('V20P base shot ' .. tostring(ok) .. ' ' .. tostring(e or '') .. '\n')
end)

for gi = 1, #grupos do
  at(4300 + (gi - 1) * 20, function()
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (88 + i * 32))
      poke16(TAB + i * 8 + 2, 64)
      poke16(TAB + i * 8 + 4, 0x0100)
      poke16(TAB + i * 8 + 6, grupos[gi] * 256 + 9)
    end
  end)
end
at(4300 + #grupos * 20 + 20, function()
  manager.machine.screens[':screen']:snapshot(OUT .. 'pal-01-zoom9.png')
  print('V20P pal-01 grupos ' .. table.concat(grupos, ',') .. '\n')
end)

-- agora cada slot com UM grupo diferente (mesma foto, mais facil de comparar)
for gi = 1, #grupos do
  at(4900 + (gi - 1) * 20, function()
    poke16(TAB + (gi - 1) * 8 + 0, 0xe000 + (88 + (gi - 1) * 32))
    poke16(TAB + (gi - 1) * 8 + 2, 64)
    poke16(TAB + (gi - 1) * 8 + 4, 0x0100)
    poke16(TAB + (gi - 1) * 8 + 6, grupos[gi] * 256 + 9)
  end)
end
at(4900 + #grupos * 20 + 20, function()
  manager.machine.screens[':screen']:snapshot(OUT .. 'pal-02-um-por-slot.png')
  print('V20P pal-02\n')
end)

local teto = { 0x7015F0, 0x701700, 0x701A00, 0x701C00, 0x702000 }
for ti = 1, #teto do
  at(5400 + (ti - 1) * 90, function()
    restaurar(); pulo_off(); set_end(teto[ti])
    print(string.format('V20P teto %d = %06X (emit=%06X)\n', ti, teto[ti], ler32(CLAMP_EMIT)))
  end)
  at(5400 + (ti - 1) * 90 + 60, function()
    manager.machine.screens[':screen']:snapshot(OUT .. string.format('teto-%d.png', ti))
  end)
end
at(5400 + #teto * 90 + 30, function()
  pulo_on(); set_end(emit_original); restaurar()
  manager.machine.screens[':screen']:snapshot(OUT .. 'teto-99-revert.png')
  print('V20P FIM\n'); manager.machine:exit()
end)

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20P LUTA frame=%d\n', frame))
  end
  if frame > 8000 then
    if skip_original then pulo_on(); set_end(emit_original) end
    restaurar()
    print('V20P TIMEOUT\n'); manager.machine:exit()
  end
end)
print('V20P inicio\n')
