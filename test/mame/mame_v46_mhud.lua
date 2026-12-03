-- V46: onde o HUD mora?  Varre o array de objetos POR FAIXA de slots e compara o
-- quadro com HUD_ON=0 e HUD_ON=1, na MESMA luta e nos MESMOS quadros.  A sonda da
-- V45 (mame_v45_mrec.lua) mediu o array inteiro e deu delta 0 para o HUD, o que e
-- ou uma otima noticia (painel sem custo de registro) ou um artefato de medicao.
-- Aqui separamos as faixas: 0..420 (jogo), 421..620 (pool do painel V33/V37),
-- 621..773 (menu), 774..1023 (pool baixo das caixas).
local TAG = os.getenv('V38_TAG') or 'mhud'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q2.bin'
local NF = tonumber(os.getenv('V38_NF')) or 60
local LOG = io.open(OUT .. 'mhud-' .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local STATE = 0xff8008
local FAIXAS = { { 0, 421 }, { 421, 621 }, { 621, 774 }, { 774, 1024 } }
local NOMES = { 'jogo', 'painel421', 'menu621', 'caixas774' }
local BASE = { 0x700000, 0x708000 }

local function confaixa(a, s, e)
  local q = 0
  for i = s, e - 1 do
    local o = a + i * 8
    if prog:read_u32(o) ~= 0 or prog:read_u32(o + 4) ~= 0 then q = q + 1 end
  end
  return q
end
-- retorna a lista de contagens por faixa, tomando o MAXIMO dos dois bancos
local function snapshot()
  local r = {}
  for k = 1, #FAIXAS do
    local v = confaixa(BASE[1], FAIXAS[k][1], FAIXAS[k][2])
    local w = confaixa(BASE[2], FAIXAS[k][1], FAIXAS[k][2])
    r[k] = math.max(v, w)
  end
  return r
end
local function med(t)
  local a = {}
  for i = 1, #t do a[i] = t[i] end
  table.sort(a); return a[math.floor((#a + 1) / 2)]
end
local function rel(t, nome)
  local s = {}
  for k = 1, #FAIXAS do s[k] = NOMES[k] .. '=' .. med(t[k]) end
  say(string.format('%s %-8s n=%d  %s\n', TAG, nome, #t[1], table.concat(s, ' ')))
end

local A, B = {}, {}
for k = 1, #FAIXAS do A[k] = {}; B[k] = {} end
local fase, n, frame = 0, 0, 0
local function amostra(tabela)
  local r = snapshot()
  for k = 1, #FAIXAS do tabela[k][#tabela[k] + 1] = r[k] end
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if fase == 0 and prog:read_u16(STATE) == 0x0a then
    fase, n = 1, 0
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
    say(TAG .. ' LUTA ' .. frame .. ' HUD=0 HIT=0\n')
  end
  if fase == 0 then return end
  n = n + 1
  if fase == 1 then
    if n > 10 then amostra(A) end
    if n > 10 + NF then
      rel(A, 'hud-off')
      prog:write_u8(HUD_ON, 1)
      fase, n = 2, 0
      say(TAG .. '>> HUD=1\n')
    end
  else
    if n > 10 then amostra(B) end
    if n > 10 + NF then
      rel(B, 'hud-on')
      local d = {}
      for k = 1, #FAIXAS do d[k] = NOMES[k] .. '=' .. (med(B[k]) - med(A[k])) end
      say(TAG .. ' DELTA  ' .. table.concat(d, ' ') .. '\n')
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
end)
say(TAG .. ' inicio\n')
