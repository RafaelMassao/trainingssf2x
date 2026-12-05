-- V49 SONDA 3: de onde vem o custo?  Reporta por fase:
--   CALLS  = vezes que a rotina das caixas rodou no quadro (GH_V40_PROF=1; com o
--            chip V47 normal vale 0 porque os contadores estao desligados)
--   COLL   = quadros em que o cursor do JOGO ja tinha passado de 0x701900
--   CMAX   = maior cursor da fila visto na luta  -> (0x701900-CMAX)/8 = quantos
--            registros PRECISAMOS preencher por quadro so para a lista chegar
--            no nosso pool (o "rastro" que a V38 criou e ninguem contou)
--   MED/PREV/PLOW = as metricas de sempre.
local TAG = os.getenv('V38_TAG') or 'cl1'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v49/'
os.execute('mkdir -p ' .. OUT)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local CHIP = os.getenv('V37_CHIP')
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function L(a) return prog:read_u32(a) end
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local F0 = ports[':IN0'].fields
local coin, s1p, s2p = F2['Coin 1'], F2['1 Player Start'], F2['2 Players Start']
local UP, RT = F0['P1 Up'], F0['P1 Right']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local PREV, PLOW = 0xff7f19, 0xff7fb8
local CALLS = tonumber(os.getenv('V38_CALLS')) or 0xff7f88
local COLL, CMAX = 0xff7fe0, 0xff7fe4
local PY = 0xff8458
local N = tonumber(os.getenv('V38_NF')) or 500
local cods = {}
for s in (os.getenv('V38_FASES') or '00,10,01,11'):gmatch('([^,]+)') do cods[#cods + 1] = s end
local JUMPS = {}
for v in (os.getenv('V38_JUMPS') or '140,240,340'):gmatch('([^,]+)') do JUMPS[#JUMPS+1]=tonumber(v) end
local frame, tfight, st, rel = 0, nil, nil, {}
local function abre(i)
  local c = cods[i]
  st = { i = i, c = c, h = tonumber(c:sub(1, 1)), t = tonumber(c:sub(2, 2)),
         n = 0, cl = {}, jumps = {}, air = nil, y0 = 0, yest = -1, yst = 0, ped = 0,
         col0 = L(COLL), max0 = L(CMAX) }
  UP:clear_value(); RT:clear_value()
  prog:write_u8(HUD_ON, st.h); prog:write_u8(HIT_ON, st.t); prog:write_u8(MENU_OPEN, 0)
  prog:write_u32(CALLS, 0)
  say(string.format('%s FASE %s HUD=%d HIT=%d\n', TAG, c, st.h, st.t))
end
local function med(a)
  if #a == 0 then return -1 end
  local s = {} for i = 1, #a do s[i] = a[i] end
  for i = 1, #s do for j = i + 1, #s do if s[j] < s[i] then local x = s[i]; s[i] = s[j]; s[j] = x end end end
  return s[math.floor((#s + 1) / 2)]
end
local function fecha()
  local gap = -1
  if st.max0 >= 0x700000 and st.max0 < 0x701900 then gap = (0x701900 - st.max0) / 8 end
  say(string.format('%s RES %s MED=%d PREV=%d PLOW=%d CALLS=%d COLL+=%d CMAX=%06x gap=%d\n',
      TAG, st.c, med(st.jumps), b(PREV), w(PLOW), med(st.cl), L(COLL) - st.col0, st.max0, gap))
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 400 then coin:set_value(1) end
  if frame == 404 then coin:clear_value() end
  if frame == 420 then coin:set_value(1) end
  if frame == 424 then coin:clear_value() end
  if frame == 460 then s1p:set_value(1) end
  if frame == 468 then s1p:clear_value() end
  if frame == 540 then s2p:set_value(1) end
  if frame == 548 then s2p:clear_value() end
  if frame == 550 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  local lut = (w(0xff8008) == 0x0a)
  if lut and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1) end
  if not st then return end
  if not lut then
    if frame - (st and frame or 0) > 0 and tfight and frame - tfight > 4000 then
      say(TAG .. ' SEM LUTA HA 4000q ABORT\n'); LOG:close(); manager.machine:exit()
    end
    return
  end
  st.n = st.n + 1
  st.cl[#st.cl + 1] = L(CALLS)
  prog:write_u32(CALLS, 0)
  local mx = L(CMAX); if mx > st.max0 then st.max0 = mx end
  if st.n % 15 == 0 then
    prog:write_u8(HUD_ON, st.h); prog:write_u8(HIT_ON, st.t)
  end
  local y = w(PY)
  if y == st.yest then st.yst = st.yst + 1 else st.yst = 0 end
  st.yest = y
  if st.air then
    st.air = st.air + 1
    if st.air > 8 and y == st.y0 and st.yst >= 2 then st.jumps[#st.jumps + 1] = st.air; st.air = nil
    elseif st.air > 150 then st.jumps[#st.jumps + 1] = -st.air; st.air = nil end
  elseif st.ped < #JUMPS and st.n >= JUMPS[st.ped + 1] and st.yst >= 6 then
    st.ped = st.ped + 1
    UP:set_value(1); st.y0 = y; st.air = 0
    rel[#rel + 1] = { k = UP, at = frame + 5 }
  end
  if st.n >= N then
    fecha()
    if cods[st.i + 1] then abre(st.i + 1) else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
