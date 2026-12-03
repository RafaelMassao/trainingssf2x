-- V20 PROBE 4 - a lista de objetos acaba mesmo no slot 702?
--
-- O HUD escreve 10 fundos + 53 etiquetas direto na tabela e numeros/banner via
-- emit_char, que para em OBJ_END = 0x7015F0 (slot 702). Para caber banner +
-- etiquetas + barras de stun juntos preciso saber se o hardware desenha slots
-- alem de 702. O probe, em plena gravacao:
--   fase A: chip original (HUD pula etiquetas quando o banner esta ativo)
--   fase B: remove o pulo e mantem OBJ_END  -> mede quantos glifos aparecem
--   fase C: raiseia OBJ_END para 0x701700 (slot 736) -> se aparecer mais coisa,
--           a tabela e maior que 81 e as barras cabem
--   fase D: OBJ_END de volta e pulo restaurado (confere reversibilidade)
-- A prova e pixel: tools/check_v20_ceiling.py conta branco na faixa do HUD.

local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local OUT = (os.getenv('V20_OUT') or './')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local function peek16(a) return prog:read_direct_u16(a) end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
if not fh then print('V20C ERRO: sem chip 10\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print(string.format('V20C ROM10=%dB hook_rom3=0x%04X\n', #raw, peek16(0x782a0)))

-- enderecos dos patches, obtidos do payload.bin desta build
local SKIP_TESTE = 0x381934   -- tst.b GH_BANNER
local SKIP_BRANCH = 0x38193A  -- bne.w skip_labels
local CLAMP_EMIT  = 0x380B6C  -- long do cmpa.l #OBJ_END,%a1 em emit_char (payload+0xB6C)
local CLAMP_CLEAR = 0x03804F2 -- long do cmpa.l #OBJ_END,%a1 no clear_overlay_tail (payload+0x4F2)
local OBJ_END_ORIG = 0x007015F0
local OBJ_END_NOVO = 0x00701700

local guardado = {}
local function ler32(a) return peek16(a) * 65536 + peek16(a + 2) end
local function escreve32(a, v) poke16(a, v // 65536); poke16(a + 2, v % 65536) end

local function aplica(sem_pulo, novo_end)
  if not guardado[SKIP_BRANCH] then
    assert(peek16(SKIP_BRANCH - 6) == 0x4a39, 'tst.b GH_BANNER nao esta onde eu pensei')
    assert(ler32(CLAMP_EMIT) == OBJ_END_ORIG, 'clamp emit_char inesperado')
    assert(ler32(CLAMP_CLEAR) == OBJ_END_ORIG, 'clamp clear inesperado')
    guardado[SKIP_BRANCH] = { peek16(SKIP_BRANCH), peek16(SKIP_BRANCH + 2) }
    guardado[CLAMP_EMIT] = { ler32(CLAMP_EMIT) }
    guardado[CLAMP_CLEAR] = { ler32(CLAMP_CLEAR) }
  end
  if sem_pulo then
    poke16(SKIP_BRANCH, 0x4E71); poke16(SKIP_BRANCH + 2, 0x4E71)
  else
    poke16(SKIP_BRANCH, guardado[SKIP_BRANCH][1]); poke16(SKIP_BRANCH + 2, guardado[SKIP_BRANCH][2])
  end
  escreve32(CLAMP_EMIT, novo_end); escreve32(CLAMP_CLEAR, novo_end)
  print(string.format('V20C patch sem_pulo=%s OBJ_END=0x%06X (branch=0x%04X %04X emit=0x%08X)\n',
      tostring(sem_pulo), novo_end, peek16(SKIP_BRANCH), peek16(SKIP_BRANCH + 2), ler32(CLAMP_EMIT)))
end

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
at(3200, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
-- PLIM-PLIM para GRAVANDO
at(3600, function() coin:set_value(1) end); at(3604, function() coin:clear_value() end)
at(3608, function() coin:set_value(1) end); at(3612, function() coin:clear_value() end)
for k = 0, 40 do
  at(3640 + k * 20, function() LP:set_value(1) end)
  at(3640 + k * 20 + 8, function() LP:clear_value() end)
end

local frame, tfight = 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then tfight = frame end
  if not tfight then return end
  local t = frame - tfight
  if t == 400 then
    print(string.format('V20C GH_STATE=%d LEN=%d\n', prog:read_u8(0xff3002), prog:read_u16(0xff3006)))
    manager.machine.screens[':screen']:snapshot(OUT .. 'ceia-A-chip.png')
  end
  if t == 430 then aplica(true, OBJ_END_ORIG) end
  if t == 500 then manager.machine.screens[':screen']:snapshot(OUT .. 'ceia-B-sem-pulo-end702.png') end
  if t == 530 then aplica(true, OBJ_END_NOVO) end
  if t == 600 then manager.machine.screens[':screen']:snapshot(OUT .. 'ceia-C-sem-pulo-end736.png') end
  if t == 630 then aplica(false, OBJ_END_ORIG) end
  if t == 700 then
    manager.machine.screens[':screen']:snapshot(OUT .. 'ceia-D-revertido.png')
    print('V20C FIM\n'); manager.machine:exit()
  end
  if frame > 6000 then print('V20C TIMEOUT\n'); manager.machine:exit() end
end)
print('V20C inicio\n')
