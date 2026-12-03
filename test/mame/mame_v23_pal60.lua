-- V23 PROBE 60 - ACHAR (a) azulejos SOLIDOS que o proprio jogo usa nas barras de
-- vida/super e (b) uma linha de paleta onde TODAS as canetas do glifo sejam claras,
-- para o texto sair branco sem "tom de vermelho".
-- Passo 1: na luta, varre a lista de objetos nativa na faixa das barras de vida e
-- anota cada (tile,attr). Um tile que se repete varias vezes na MESMA linha e
-- justamente o recheio de uma barra -> e solido por construcao.
-- Passo 2: despeja as 16 canetas das linhas usadas pelo texto/tarja e procura linha
-- com canetas 1..7 todas claras (>=170 em R,G,B).
-- Passo 3: para cada candidato de recheio, pokea a tabela fast_hud_underlay_v7
-- (localizada pelo padrao tile=F270/attr=1109) e os imediatios das barras, com
-- attr de tarja 0x0002 (preto puro) e tira um snapshot.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p60'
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

-- localizar a tabela da tarja pelo padrao (tile 0xF270, attr 0x1109)
local UNDER = nil
for p = 0x380000, 0x388000, 2 do
  if prog:read_u16(p) == 0xF270 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
say(string.format('P60 UNDER=%s\n', UNDER and string.format('%06X', UNDER) or 'NAO'))
local fillat, trailat = nil, nil
for p = 0x380000, 0x390000, 2 do
  if prog:read_u16(p) == 0x343C then
    local v = prog:read_u16(p + 2)
    if v == 0xF264 and not fillat then fillat = p + 2 end
    if v == 0xF270 and not trailat then trailat = p + 2 end
  end
end
say(string.format('P60 cheio=%s vazio=%s\n',
    fillat and string.format('%06X', fillat) or 'NAO',
    trailat and string.format('%06X', trailat) or 'NAO'))

local function pen(row, p)
  local v = prog:read_u16(0x900000 + (row * 16 + p) * 2)
  return (v % 16) * 17, ((v - (v % 16)) / 16 % 16) * 17, ((v - (v % 256)) / 256 % 16) * 17
end
local function dumprow(row)
  local s = string.format('ROW %03X:', row)
  for p = 0, 15 do
    local r, g, b = pen(row, p)
    s = s .. string.format(' %d(%d,%d,%d)', p, r, g, b)
  end
  say(s .. '\n')
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
local lote, CAND, dumped = 0, {}, false

local function scan_bars()
  local count, first = {}, {}
  for a = 0x701368, 0x701900, 8 do
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w0 >= 0xE000 then
      local sx = (w0 - 0xE000) - 64
      local sy = w1 - 16
      if sy >= 8 and sy <= 40 and sx >= 0 and sx <= 383 and (w2 - 0x8000) >= 0x400 then
        say(string.format('BARREC sx=%d sy=%d tile=%04X at=%04X\n', sx, sy, w2, w3))
        local k = string.format('%04X/%04X', w2, w3)
        count[k] = (count[k] or 0) + 1
        first[k] = count[k]
      end
    end
  end
  local list = {}
  for k, n in pairs(count) do if n >= 3 then list[#list + 1] = { k = k, n = n } end end
  table.sort(list, function(x, y) return x.n > y.n end)
  for i = 1, math.min(#list, 20) do
    local t = tonumber(string.sub(list[i].k, 1, 4), 16)
    local r = tonumber(string.sub(list[i].k, 6, 9), 16)
    say(string.format('CANDIDATO tile=%04X at=%04X repeticoes=%d\n', t, r, list[i].n))
    local found = false
    for _, v in ipairs(CAND) do if v == t then found = true end end
    if not found then CAND[#CAND + 1] = t end
  end
  for _, r in ipairs({ 0x000, 0x002, 0x008, 0x009, 0x00A, 0x01A }) do dumprow(r) end
  for row = 0, 63 do
    local ok, minimo = true, 999
    for p = 1, 7 do
      local r, g, b = pen(row, p)
      local m = math.min(r, g, b)
      if m < minimo then minimo = m end
      if m < 170 then ok = false end
    end
    if ok then say(string.format('LINHA_CLARA %03X minimo_caneta=%d\n', row, minimo)) end
  end
  say(string.format('P60 candidatos: %d\n', #CAND))
end

local function setall(t)
  if UNDER then
    for i = 0, 9 do poke16(UNDER + i * 8 + 4, t); poke16(UNDER + i * 8 + 6, 0x0002) end
  end
  if fillat then poke16(fillat, t) end
  if trailat then poke16(trailat, t) end
end

emu.register_frame(function()
  if frame == 40 and tfight and not dumped then
    dumped = true
    scan_bars()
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
    say(string.format('P60 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  if t < 60 then return end
  if lote == 0 then lote = 1; return end
  if #CAND == 0 then CAND[1] = 0xF264; CAND[2] = 0xF270 end
  local T = CAND[lote]
  if not T then
    -- extra: tarja preta sem tile de UI = tile 0x0000 (pode ser vazio)
    say('P60 FIM\n'); manager.machine:exit()
  end
  setall(T)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P60 lote=%d tile=%04X\n', lote, T))
  lote = lote + 1
  if frame > 12000 then say('P60 TIMEOUT\n'); manager.machine:exit() end
end)
say('P60 inicio\n')
