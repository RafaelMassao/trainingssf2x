-- V45: contador de REGISTROS DE OBJETO por quadro (varredura do array inteiro).
--
-- O custo real do HUD/menu/caixas nao e o 68000: e o acesso a object RAM, porque o
-- chip de video halta a CPU durante a varredura (V45_NOTAS_GFX.md).  Varre os 1024
-- slots das duas janelas fisicas da CPS-2 (0x700000 e o espelho +0x8000) e conta os
-- registros nao-zerados.  O jogo tambem escreve la, por isso o numero que importa e o
-- DELTA entre os momentos, tomado pela mediana de NF quadros:
--   nada   : HUD e caixas desligados
--   hud    : so o painel do Boxer
--   hit    : so as caixas
--   juntos : o pior caso reclamado ("HUD e HITBOX juntos ficam inviaveis")
--   menu   : com o menu aberto (aqui o motor novo de tiles assados age)
-- Envs: V37_CHIP (obrigatorio), V38_TAG, V38_NF (quadros por momento, padrao 90).
local TAG = os.getenv('V38_TAG') or 'mrec'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q2.bin'
local NF = tonumber(os.getenv('V38_NF')) or 90
local LOG = io.open(OUT .. 'mrec-' .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
if not fh then say(TAG .. ' SEM CHIP ' .. CHIP .. '\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B nf=' .. NF .. '\n')

local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local STATE = 0xff8008
local BASE = { 0x700000, 0x708000 }
local SLOTS = 1024

local function varre(a)
  local q = 0
  for i = 0, SLOTS - 1 do
    local o = a + i * 8
    if prog:read_u32(o) ~= 0 then q = q + 1
    elseif prog:read_u32(o + 4) ~= 0 then q = q + 1 end
  end
  return q
end
local function melhor()
  -- as duas janelas sao o mesmo array visto por banks diferentes; o jogo so le a
  -- bank ativa, entao a que tiver MAIS registros escritos e a do quadro atual
  local q = varre(BASE[1])
  local q2 = varre(BASE[2])
  return math.max(q, q2)
end

local mediana = {}
local function med(t)
  if #t == 0 then return -1 end
  local a = {}
  for i = 1, #t do a[i] = t[i] end
  table.sort(a)
  return a[math.floor((#a + 1) / 2)]
end
local function rel(t, nome, ref)
  local m = med(t)
  say(string.format('%s %-7s n=%d min=%d med=%d max=%d delta=%s\n',
      TAG, nome, #t, #t > 0 and t[1] or -1, m,
      (function() local x = -1 for i = 1, #t do if t[i] > x then x = t[i] end end return x end)(),
      ref and tostring(m - ref) or '-'))
  return m
end

local R = {}
local FASES = { 'nada', 'hud', 'hit', 'juntos', 'menu' }
local fase, n, frame = 0, 0, 0
local function liga()
  local c = FASES[fase]
  if c == 'nada' then prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0) end
  if c == 'hud' then prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 0) end
  if c == 'hit' then prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 1) end
  if c == 'juntos' then prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1) end
  R[c] = R[c] or {}
  say(TAG .. '>> fase ' .. c .. '\n')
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
    fase, n = 1, 0; liga()
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if fase == 0 then return end
  n = n + 1

  if FASES[fase] == 'menu' then
    if n == 60 then F2['1 Player Start']:set_value(1) end
    if n == 120 then F2['1 Player Start']:clear_value() end
    if n > 150 and prog:read_u8(MENU_OPEN) == 1 then
      table.insert(R['menu'], melhor())
      if #R['menu'] >= NF then
        R['base'] = med(R['juntos'])
        for _, c in ipairs(FASES) do rel(R[c] or {}, c, c == 'nada' and nil or med(R['nada'])) end
        say(TAG .. ' FIM estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
        LOG:close(); manager.machine:exit()
      end
    elseif n > 600 then
      say(TAG .. ' MENU NAO ABRIU\n'); LOG:close(); manager.machine:exit()
    end
  else
    if n > 20 then table.insert(R[FASES[fase]], melhor()) end
    if n > 20 + NF then
      local c = FASES[fase]
      rel(R[c], c, fase == 1 and nil or med(R['nada']))
      fase, n = fase + 1, 0
      if fase > #FASES then
        say(TAG .. ' SEM MENU\n'); LOG:close(); manager.machine:exit()
      end
      liga()
    end
  end
end)
say(TAG .. ' inicio\n')
