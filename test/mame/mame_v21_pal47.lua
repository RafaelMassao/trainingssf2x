-- V21 PROBE 47 - DOIS NUMEROS QUE FALTAM, MEDIDOS NO CHIP CORRIDO.
--  (A) QUAL ATRIBUTO IMPRIME BRANCO no caminho do HUD?  Em luta o %a4 vem de
--      FONT_DRAW_WORD e a alocacao nao acha slot livre, entao sobra 0x0000 =
--      dourado do nome.  Varre a tabela fast_hud_labels_v7 (registros de 8
--      bytes, attr em +6, glifo 0x8000|c em +4) e fotografa cada candidato.
--  (B) QUAL TILE PINTA BANDA SOLIDA?  Patcheia o imediato do tile dentro de
--      gh_v21_bars_v21 (bytes 32 7C F2 70 = move.w #$f270,%d2) e fotografa,
--      medindo altura pintada e solidez (0x0000 no lugar do dithering).
-- O tile da barra fica 0xF270 no lote A e varia no lote B; no lote B o attr do
-- cheio e 0x0000 (vermelho) para a tinta aparecer contra o cenario.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p47')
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

local LABELS = 0x381cda
local BARFUN = 0x384382
-- descobre quantos registros tem a tabela de etiquetas (para no primeiro que
-- nao parecer glifo de fonte com 0xe0xx/0x8xxx)
local nlab, a = 0, LABELS
while nlab < 80 do
  local w0 = prog:read_u16(a)
  local w2 = prog:read_u16(a + 4)
  if w0 >= 0xe000 and w0 <= 0xe1ff and w2 >= 0x8000 then
    nlab = nlab + 1; a = a + 8
  else
    break
  end
end
say(string.format('P47 tabela de etiquetas: %d registros em %06X..%06X\n', nlab, LABELS, a - 1))
-- endereco do imediato do tile dentro das barras
local tileat = nil
for p = BARFUN, BARFUN + 0x180, 2 do
  if prog:read_u16(p) == 0x327C and prog:read_u16(p + 2) == 0xF270 then tileat = p; break end
end
say(string.format('P47 imediato do tile das barras em %s\n', tileat and string.format('%06X', tileat) or 'NAO ACHADO'))

local salvos = {}
for i = 0, nlab - 1 do salvos[i + 1] = prog:read_u16(LABELS + i * 8 + 6) end
local function setlab(v)
  for i = 0, nlab - 1 do poke16(LABELS + i * 8 + 6, v) end
end
local function remlab()
  for i = 0, nlab - 1 do poke16(LABELS + i * 8 + 6, salvos[i + 1]) end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local RT = ports[':IN0'].fields['P1 Right']
local frame, tfight = 0, nil
local LOTS = {}
for _, v in ipairs({ 0x0000, 0x0001, 0x0002, 0x0003, 0x0004, 0x0005, 0x0006, 0x0007,
                     0x0009, 0x000d, 0x0109, 0x1109 }) do
  table.insert(LOTS, { k = 'lab', v = v })
end
if tileat then
  for _, t in ipairs({ 0xF270, 0xF25C, 0xF240, 0xF244, 0xF248, 0xF24C, 0xF250, 0xF254,
                       0xF258, 0xF260, 0xF264, 0xF268, 0xF26C, 0xF274, 0xF278, 0xF27C,
                       0xF280, 0xF284 }) do
    table.insert(LOTS, { k = 'tile', v = t })
  end
end
local lote = 0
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
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f04, 0)
    say(string.format('P47 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  -- medidor/cronometro vivos para a barra aparecer cheia em ~2/3
  prog:write_u16(0xff88ac, 22)
  prog:write_u16(0xff88aa, 90)
  if t < 30 then return end
  if lote == 0 then lote = 1; return end
  local L = LOTS[lote]
  if not L then
    remlab()
    if tileat then poke16(tileat + 2, 0xF270) end
    say('P47 FIM\n'); manager.machine:exit()
  end
  if L.k == 'lab' then
    setlab(L.v)
    if tileat then poke16(tileat + 2, 0xF270) end
  else
    remlab()
    poke16(tileat + 2, L.v)
  end
  local nome = string.format('p%02d', lote)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
  say(string.format('P47 %s lote=%d kind=%s valor=%04X\n', nome, lote, L.k, L.v))
  lote = lote + 1
  if frame > 7000 then say('P47 TIMEOUT\n'); manager.machine:exit() end
end)
say('P47 inicio\n')
