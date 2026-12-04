-- V47: QUANTO O HACK CONSOME DO ORCAMENTO DE CPU DE CADA QUADRO.
--
-- Na placa CPS-2 o frame tem ~177.000 ciclos (10,66 MHz / 60).  O que o Massao
-- sente como "engasgo" e o jogo ficando sem orçamento: ciclos gastos pelo nosso
-- motor + registros a mais (o chip de video halta o 68000 enquanto le object
-- RAM).  Este cinto mede, por momento, a mediana de CICLOS POR QUADRO da maquina
-- inteira e de registros nao-zerados, com o chip em cada combinacao.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_NF (quadros por momento, padrao 90).
local TAG = os.getenv('V38_TAG') or 'cost'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP')
local NF = tonumber(os.getenv('V38_NF')) or 90
local LOG = io.open(OUT .. 'cost-' .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
if not CHIP then say(TAG .. ' SEM CHIP\n'); os.exit(1) end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' nf=' .. NF .. '\n')

local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local CALLS, TILES = 0xff7fac, 0xff7fa8
local PREV, PLOW = 0xff7f19, 0xff7fb8
local STATE = 0xff8008
local BANCOS = { 0x700000, 0x708000 }

local function registros()
  local t = 0
  for _, base in ipairs(BANCOS) do
    for i = 0, 1023 do
      if prog:read_u32(base + i * 8) ~= 0 then t = t + 1 end
    end
  end
  return t
end

local function med(a)
  if #a == 0 then return 0 end
  table.sort(a); return a[math.floor((#a + 1) / 2)]
end

local FASES = { 'nada', 'hud', 'hit', 'juntos', 'menu' }
-- MAME 0.264 nao expoe total_cycles no Lua: a medida e MICROSEGUNDOS de CPU do
-- processo por quadro emulado.  Serve exatamente para o que importa aqui: o
-- trabalho EXTRA por quadro (motor 68000 + varredura de objeto), comparando as
-- proprias fases uma contra a outra e um motor contra o outro.
local okc, clock = pcall(function() return os.clock() end)
if not okc or type(clock) ~= 'number' then
  say(TAG .. ' sem os.clock\n'); LOG:close(); os.exit(1)
end
local frame, fase, n, cyc0 = 0, 0, 0, 0
local R = {}
for _, c in ipairs(FASES) do R[c] = { c = {}, r = {}, k = {}, t = {}, p = {}, w = {} } end

local function liga()
  local c = FASES[fase]
  prog:write_u8(HUD_ON, (c == 'hud' or c == 'juntos' or c == 'menu') and 1 or 0)
  prog:write_u8(HIT_ON, (c == 'hit' or c == 'juntos' or c == 'menu') and 1 or 0)
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if fase == 0 and prog:read_u16(STATE) == 0x0a then
    fase, n = 1, 0; liga(); say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if fase == 0 then return end
  n = n + 1

  local c = FASES[fase]
  local s = R[c]
  if n > 10 then
    local cyc = os.clock()
    if cyc0 > 0 then s.c[#s.c + 1] = math.floor((cyc - cyc0) * 1e6) end
    cyc0 = cyc
    s.r[#s.r + 1] = registros()
    s.k[#s.k + 1] = prog:read_u32(CALLS)
    s.t[#s.t + 1] = prog:read_u32(TILES)
    s.p[#s.p + 1] = prog:read_u8(PREV)
    s.w[#s.w + 1] = prog:read_u16(PLOW)
    prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  else
    cyc0 = os.clock()
  end

  if c == 'menu' then
    if n == 60 then F2['1 Player Start']:set_value(1) end
    if n == 120 then F2['1 Player Start']:clear_value() end
    if n > 150 and prog:read_u8(MENU_OPEN) == 1 and #s.c >= NF then
    say(TAG .. string.format(' %-8s us/q med=%d registros=%d calls=%d tiles=%d PREV=%d PLOW=%d\n',
        c, med(s.c), med(s.r), med(s.k), med(s.t), med(s.p), med(s.w)))
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    elseif n > 600 then
      say(TAG .. ' MENU NAO ABRIU\n'); LOG:close(); manager.machine:exit()
    end
  elseif n > 10 + NF then
    say(TAG .. string.format(' %-8s us/q med=%d registros=%d calls=%d tiles=%d PREV=%d PLOW=%d\n',
        c, med(s.c), med(s.r), med(s.k), med(s.t), med(s.p), med(s.w)))
    fase, n = fase + 1, 0
    if fase > #FASES then say(TAG .. ' SEM MENU\n'); LOG:close(); manager.machine:exit() end
    liga()
  end
end)
say(TAG .. ' inicio\n')
