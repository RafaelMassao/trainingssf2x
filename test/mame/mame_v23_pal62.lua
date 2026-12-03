-- V23 PROBE 62 - Decifrar de vez o que e solido.
-- (1) ASCII-art de tiles da fonte e das barras para conferir o mapeamento
--     tile -> deslocamento na regiao :gfx (se aparecer a letra, o mapa esta certo).
-- (2) Dump COMPLETO das 16 canetas das linhas usadas pelo texto (0x008), pela
--     tarja (0x109) e da linha preta (0x002) / branca (0x000).
-- (3) Dump dos objetos nativos do HUD do jogo (faixa y<=48) - la estao os azulejos
--     solidos das barras de vida/super que o proprio jogo usa.
-- (4) Grade de teste: pokea a tabela fast_hud_underlay_v7 (end. dinamico pelo
--     padrao F270/1109) com 10 candidatos por lote em y de tela 128/144, todos com
--     attr 0x8002 (linha 0x002 = todas as canetas pretas).  Azulejo solido vira um
--     quadrado 16x16 preto puro; mede-se a fracao de (0,0,0) no offline.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p62'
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

local UNDER = nil
for p = 0x380000, 0x388000, 2 do
  if prog:read_u16(p) == 0xF270 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
local fillat, trailat = nil, nil
for p = 0x380000, 0x390000, 2 do
  if prog:read_u16(p) == 0x343C then
    local v = prog:read_u16(p + 2)
    if v == 0xF264 and not fillat then fillat = p + 2 end
    if v == 0xF270 and not trailat then trailat = p + 2 end
  end
end
say(string.format('P62 UNDER=%06X cheio=%s vazio=%s\n', UNDER or 0,
    fillat and string.format('%06X', fillat) or 'NAO',
    trailat and string.format('%06X', trailat) or 'NAO'))

-- (1) ASCII-art da regiao de graficos decodificada
local gfx = manager.machine.memory.regions[':gfx']
local function art(t)
  if not gfx then return end
  say(string.format('--- tile %04X (offset %06X) ---\n', t, t * 256))
  for y = 0, 15 do
    local s = ''
    for x = 0, 15 do s = s .. (gfx:read_u8(t * 256 + y * 16 + x) ~= 0 and '#' or '.') end
    say(s .. '\n')
  end
end
for _, t in ipairs({ 0x8041, 0xF264, 0xF270 }) do art(t) end

-- (2) canetas completas
local function pen(row, p)
  local v = prog:read_u16(0x900000 + (row * 16 + p) * 2)
  return (v % 16) * 17, ((v - (v % 16)) / 16 % 16) * 17, ((v - (v % 256)) / 256 % 16) * 17
end
for _, row in ipairs({ 0x000, 0x002, 0x008, 0x009, 0x109, 0x108, 0x10A }) do
  local s = string.format('CANETAS %03X:', row)
  for p = 0, 15 do
    local r, g, b = pen(row, p)
    s = s .. string.format(' %d=(%d,%d,%d)', p, r, g, b)
  end
  say(s .. '\n')
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote, scanned = 0, nil, 0, false
local CAND = { 0xF264, 0xF270, 0xF268, 0xF26C, 0xF260, 0xF25C, 0xF240, 0xF244, 0x808D, 0x80DB }

local function setgrid()
  for i = 0, 9 do
    local T = CAND[(lote - 1) * 10 + i + 1]
    if T then
      local ox = (i % 5)
      poke16(UNDER + i * 8 + 0, 0xE000 + 104 + ox * 32)
      poke16(UNDER + i * 8 + 2, i < 5 and 0x90 or 0xA8)
      poke16(UNDER + i * 8 + 4, T)
      poke16(UNDER + i * 8 + 6, 0x8002)
    end
  end
end

local function dump_native()
  local n = 0
  for a = 0x701368, 0x701900, 8 do
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w0 >= 0xE000 and w0 <= 0xE3FF then
      local sx = (w0 - 0xE000) - 64
      local sy = w1 - 16
      if sy >= 0 and sy <= 48 and sx >= -16 and sx <= 383 then
        n = n + 1
        say(string.format('NATVA %06X sx=%d sy=%d tile=%04X at=%04X\n', a, sx, sy, w2, w3))
      end
    end
  end
  say(string.format('P62 nativos na faixa do HUD: %d\n', n))
  local seen = {}
  for a = 0x701368, 0x701900, 8 do
    local w0, w1, w2 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4)
    if w0 >= 0xE000 and w0 <= 0xE3FF then
      local sy = w1 - 16
      if sy >= 0 and sy <= 40 and w2 < 0x8000 then
        local novo = true
        for _, v in ipairs(CAND) do if v == w2 then novo = false end end
        if novo and #CAND < 60 then CAND[#CAND + 1] = w2 end
      end
    end
  end
  say(string.format('P62 total candidatos: %d\n', #CAND))
end

emu.register_frame(function()
  if tfight and (frame - tfight) == 45 and not scanned then
    scanned = true
    dump_native()
  end
end)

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
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P62 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  if t < 70 then return end
  if lote == 0 then lote = 1; return end
  setgrid()
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P62 lote=%d tiles=%s\n', lote,
    table.concat(CAND, ' ', (lote - 1) * 10 + 1, math.min(lote * 10, #CAND))))
  lote = lote + 1
  if (lote - 1) * 10 >= #CAND then say('P62 FIM\n'); manager.machine:exit() end
  if frame > 20000 then say('P62 TIMEOUT\n'); manager.machine:exit() end
end)
say('P62 inicio\n')
