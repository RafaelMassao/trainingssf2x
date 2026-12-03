-- V19 UNIT: testa a funcao de episodios do mame_v18_ghost.lua EXTRAINdo o texto
-- real da funcao (sem reimplementar).  Usa um ambiente proprio para o chunk,
-- porque o _ENV do autoboot do MAME nao e a global que load() enxerga.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local src = assert(io.open(ROOT .. 'reversal_impl/mame_v18_ghost.lua', 'r')):read('*a')
local i = assert(src:find('local function episodes(bit)', 1, true), 'funcao nao encontrada')
local r = assert(src:find('return runs, hits', i, true))
local j = assert(src:find('\n    end', r, true)) + 8
io.write('V19UNIT trecho=' .. (j - i) .. ' bytes\n')

local holder = setmetatable({ ek = nil, gk = nil, trans = 0, best_sh = 0 }, { __index = _G })
local episodes = assert(load(
  'local function bitset(v, k) return math.floor(v / 2 ^ k) % 2 == 1 end\n'
  .. src:sub(i, j) .. '\nreturn episodes\n', 'eps', 't', holder))()

local function mk(npress, miss, off, esp)
  local e, g = {}, {}
  for k = 1, 200 do e[k] = 0; g[k] = 0 end
  local idx = 1
  for k = 1, npress do
    for f = 1, 6 do e[idx] = e[idx] + 4; idx = idx + 1 end
    if miss ~= k then
      for f = 1, 6 do
        local t = idx - 6 + f - 1 + off
        if t >= 1 and t <= 200 then g[t] = g[t] + 4 end
      end
    end
    idx = idx + (esp or 6)
  end
  return e, g
end

local all = true
local function check(nome, npress, miss, off, sh, er, eh, curto, esp)
  local e, g = mk(npress, miss, off, esp)
  if curto then for k = 4, 6 do e[k] = e[k] - 4 end end
  holder.ek, holder.gk, holder.trans, holder.best_sh = e, g, 200, sh
  local runs, hits = episodes(2)
  local ok = (runs == er and hits == eh)
  io.write(string.format('V19UNIT %-24s runs=%d hits=%d esperado=%d/%d %s\n',
    nome, runs, hits, er, eh, ok and 'OK' or 'ERRO'))
  all = all and ok
end

check('1_iguais', 3, nil, 0, 0, 3, 3, nil, 30)
check('2_pressao_sumida', 3, 2, 0, 0, 3, 2, nil, 30)
check('3_fase_compensada', 3, nil, 1, 1, 3, 3, nil, 30)
check('4_tolerancia_2', 3, nil, 2, 0, 3, 3, nil, 30)
check('5_deslocamento_8_sem_fase', 3, nil, 8, 0, 3, 0, nil, 30)
check('6_pressao_curta', 1, nil, 0, 0, 0, 0, true)
io.write('V19UNIT VEREDITO ' .. tostring(all) .. '\n')
manager.machine:exit()
