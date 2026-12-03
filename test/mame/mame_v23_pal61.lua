-- V23 PROBE 61 - LER A REGIAO DE GRAFICOS JA DECODIDA PELO MAME E ACHAR AZULEJOS
-- 16x16 REALMENTE SOLIDOS (nenhum pixel transparente, uma caneta so).  Com um tile
-- assim a barra para de ser listrada (o "1111" que o usuario viu) e a tarja atras
-- das etiquetas passa a ser preta opaca, matando o tom avermelhado que vem do
-- palco atras do xadrez 0xF270.
-- A sonda tambem mede o histograma de canetas dos tiles de fonte usados pelas
-- etiquetas: texto 100% branco so sai se TODAS as canetas usadas pelo glifo
-- forem claras na linha de paleta escolhida.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local LOG = io.open(OUT .. 'p61.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end

local names = {}
for k in pairs(manager.machine.memory.regions) do names[#names + 1] = k end
table.sort(names)
for _, k in ipairs(names) do
  local r = manager.machine.memory.regions[k]
  local ok, v = pcall(function() return r.size end)
  say(string.format('REGIAO %s size=%s\n', k, ok and tostring(v) or 'NA'))
end

local reg, rname = nil, nil
for _, k in ipairs(names) do
  if k == ':gfx' or k == 'gfx' or string.find(k, 'gfxdecode', 1, true) then reg = manager.machine.memory.regions[k]; rname = k; break end
end
if not reg then
  for _, k in ipairs({ 'gfx1', 'gfx2', 'gfx3', 'gfx4' }) do
    if manager.machine.memory.regions[k] then reg = manager.machine.memory.regions[k]; rname = k; break end
  end
end
if not reg then
  say('P61 SEM REGIAO DE GFX\n')
  return
end
local oksize, sz = pcall(function() return reg.size end)
say(string.format('REGIAO_ESCOLHIDA %s size=%s\n', rname, tostring(sz)))
local LIMIT = (oksize and sz) and (sz - 260) or 0x1000000

local function histo(base, n)
  local h = {}
  for i = 0, n - 1 do
    local p = reg:read_u8(base + i)
    h[p] = (h[p] or 0) + 1
  end
  local list = {}
  for p, c in pairs(h) do list[#list + 1] = { p = p, c = c } end
  table.sort(list, function(a, b) return a.c > b.c end)
  local s = ''
  for i = 1, math.min(#list, 8) do s = s .. string.format(' p%d=%d', list[i].p, list[i].c) end
  return s
end

for _, t in ipairs({ 0xF264, 0xF270, 0x8041, 0x8047, 0x8054, 0x0001, 0x0002 }) do
  say(string.format('TILE %04X hist:%s\n', t, histo(t * 256, 256)))
end

-- varredura em dois estagios: 20 amostras espalhadas, depois os 256 pixels
local achados, verifs = 0, 0
for t = 0, 0xFFFF do
  local base = t * 256
  if base + 255 <= LIMIT then
    local b0 = reg:read_u8(base + 8)
    if b0 ~= 0 then
      local same = true
      for y = 1, 15 do
        if reg:read_u8(base + y * 16 + 8) ~= b0 then same = false; break end
      end
      if same then
        for _, i in ipairs({ 0, 3, 7, 15, 16, 31, 96, 111, 240, 255 }) do
          if reg:read_u8(base + i) ~= b0 then same = false; break end
        end
      end
      if same then
        verifs = verifs + 1
        local full = true
        for i = 0, 255 do
          if reg:read_u8(base + i) ~= b0 then full = false; break end
        end
        if full then
          say(string.format('SOLIDO %04X pen=%d\n', t, b0))
          achados = achados + 1
        end
      end
    end
  end
  if t % 8192 == 8191 then say(string.format('... varrido ate %04X solidos=%d verifs=%d\n', t, achados, verifs)) end
  if achados >= 120 then break end
end
say(string.format('P61 FIM solidos=%d verifs=%d\n', achados, verifs))
manager.machine:exit()
