-- V22 PROBE 49 - ESCOLHER A COR BRANCA DO PAINEL E O TILE SOLIDO DA BARRA.
-- Dois lotes na MESMA luta:
--   A) patcheia o imediato da pastilha sentinela (movea.w #$00d0,%a4 = 38 7C 00 D0)
--      e fotografa: mede quantos pixels a tinta dos textos chega perto de branco.
--   B) patcheia o imediato do tile das barras (move.w #$f270,%d2 = 34 3C F2 70)
--      e fotografa: mede se a banda e SOLIDA (uma cor so) e a altura pintada.
-- A medicao e feita na propria lista de objetos: o probe le x/y dos registros que
-- estao com o valor em teste, converte para tela (obj - 64 no x, obj - 16 no y)
-- e amostra a caixa 16x16 no PNG salvo.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p49')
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

local colat, tileat = nil, nil
for p = 0x380000, 0x390000, 2 do
  local w = prog:read_u16(p)
  if not colat and w == 0x387C and prog:read_u16(p + 2) == 0x00D0 then colat = p + 2 end
  if not tileat and w == 0x343C and prog:read_u16(p + 2) == 0xF270 then tileat = p + 2 end
end
say(string.format('P49 pastilha em %s | tile em %s\n',
    colat and string.format('%06X', colat) or 'NAO', tileat and string.format('%06X', tileat) or 'NAO'))

local CAND_COL = { 0x0000, 0x0001, 0x0002, 0x0004, 0x0006, 0x0008, 0x000a, 0x000c,
                   0x000e, 0x0010, 0x0014, 0x0018, 0x001c, 0x0020, 0x0030, 0x0040,
                   0x0080, 0x0109 }
local CAND_TILE = { 0xF270, 0xF25C, 0xF260, 0xF264, 0xF268, 0xF26C, 0xF274, 0xF278,
                    0xF27C, 0xF280, 0xF284, 0xF240, 0xF244, 0xF248, 0xF24C, 0xF250, 0xF254, 0xF258 }
local LOTS = {}
for _, v in ipairs(CAND_COL) do table.insert(LOTS, { k = 'col', v = v }) end
if tileat then for _, v in ipairs(CAND_TILE) do table.insert(LOTS, { k = 'tile', v = v }) end end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0
local geo = {}
local function dump_geo(kind, val)
  geo = {}
  for a = 0x701368, 0x701900, 8 do
    local w0 = prog:read_u16(a)
    local w1 = prog:read_u16(a + 2)
    local w2 = prog:read_u16(a + 4)
    local w3 = prog:read_u16(a + 6)
    if w0 >= 0xE000 and w0 <= 0xE1FF then
      if (kind == 'col' and w3 == val and w2 >= 0x8000) or (kind == 'tile' and w2 == val) then
        local sx = (w0 - 0xE000) - 64
        local sy = (w1 % 512) - 16
        if sx >= 0 and sy >= 0 then table.insert(geo, { sx, sy }) end
      end
    end
  end
end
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
    say(string.format('P49 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff301c, 22)
  prog:write_u8(0xff301d, 90)
  if t < 40 then return end
  if lote == 0 then lote = 1; return end
  local L = LOTS[lote]
  if not L then
    if colat then poke16(colat, 0x00D0) end
    if tileat then poke16(tileat, 0xF270) end
    say('P49 FIM\n'); manager.machine:exit()
  end
  if L.k == 'col' and colat then
    poke16(colat, L.v)
    if tileat then poke16(tileat, 0xF270) end
  elseif L.k == 'tile' and tileat then
    if colat then poke16(colat, 0x1000) end
    poke16(tileat, L.v)
  end
  dump_geo(L.k, L.v)
  local nome = string.format('%s%02d', L.k, lote)
  local scr = manager.machine.screens[':screen']
  scr:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
  local g = {}
  for _, r in ipairs(geo) do table.insert(g, string.format('%d,%d', r[1], r[2])) end
  say(string.format('P49 %s val=%04X n=%d pos=%s\n', nome, L.v, #geo, table.concat(g, ' ')))
  lote = lote + 1
  if frame > 9000 then say('P49 TIMEOUT\n'); manager.machine:exit() end
end)
say('P49 inicio\n')
