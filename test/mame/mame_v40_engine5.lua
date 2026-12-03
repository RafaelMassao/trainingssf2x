-- Sonda V40-G: mesma metrica calibrada da V19 (duracao do pulo do P1 em quadros
-- emulados; saudavel 36-40, slow down da V19 aparecia como 44), mas com dois
-- consertos que a v82 pediu:
--   1) o pulo so e disparado quando w(0xff8458) esta ESTAVEL ha 6 quadros, ou
--      seja, com o lutador no chao.  A v82 mediu [7,7] porque o pulo comecou no
--      ar -- numero sem sentido.
--   2) se as flags forem pokadas no frame exato em que a luta abre, o jogo limpa
--      a RAM na abertura do round e apaga; aqui as flags sao reafirmadas a cada
--      15 quadros da fase.
-- Reporta os saltos e a MEDIANA por fase, mais PREV/PLOW e VBlanks/decremento do
-- relogio do round (0xff8fe3/0xff8fe7).
local TAG = os.getenv('V38_TAG') or 'v83'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local NOMES = { ['00'] = 'nada', ['10'] = 'soHUD', ['01'] = 'soHIT', ['11'] = 'junto' }
local cods = {}
for s in (os.getenv('V38_FASES') or '00,11,00,11,01,10'):gmatch('([^,]+)') do
  cods[#cods + 1] = s
end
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
if not fh then say(TAG .. ' SEM CHIP ' .. CHIP .. '\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local UP = in0.fields['P1 Up']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local SKIP_PAL, SKIP_DRAW = 0xff7f3c, 0xff7f3d   -- V40d: atribuicao de custo
local PREV, PLOW = 0xff7f19, 0xff7fb8
local PY = 0xff8458
local CALLS, TILES = 0xff7fac, 0xff7fa8
local TIMER = { 0xff8fe3, 0xff8fe7 }
local N = tonumber(os.getenv('V38_NF')) or 900
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local JUMPS = {}
for q = 60, 100000, 55 do JUMPS[#JUMPS + 1] = q end
PNOMES = {}
for pn,pt in pairs(ports) do
  local nn = {}
  for fn,f in pairs(pt.fields) do nn[#nn + 1] = fn end
  table.sort(nn)
  PNOMES[#PNOMES + 1] = pn .. ':' .. table.concat(nn, '|')
end
local frame, tfight, rel = 0, nil, {}
local st = nil
local function abre(i)
  local c = cods[i]
  local h, t = tonumber(c:sub(1, 1)), tonumber(c:sub(2, 2))
  local pl, dr = tonumber(c:sub(3, 3)) or 0, tonumber(c:sub(4, 4)) or 0
  local nd = tonumber(c:sub(5, 5)) or 0          -- V40f: 1 = desliga carimbo
  st = { i = i, c = c, h = h, t = t, pl = pl, dr = dr, n = 0, w0 = frame, tv = {}, dec = {},
         jumps = {}, air = nil, y0 = 0, ylo = 0, yest = -1, ystable = 0, pedidos = 0, nd = nd }
  for k = 1, #TIMER do st.tv[k] = b(TIMER[k]); st.dec[k] = 0 end
  UP:clear_value()
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  st.call0 = 0; st.tile0 = 0
  prog:write_u8(HUD_ON, h); prog:write_u8(HIT_ON, t)
  prog:write_u8(SKIP_PAL, pl); prog:write_u8(SKIP_DRAW, dr)
  prog:write_u8(0xff7f3e, nd)
  say(string.format('%s FASE %s(%s) HUD=%d HIT=%d SKIPPAL=%d SKIPDRAW=%d\n', TAG, c, NOMES[c] or '?', h, t, pl, dr))
end
local function med(s)
  if #s == 0 then return -1 end
  local a = {}
  for i = 1, #s do a[i] = s[i] end
  for i = 1, #a do for j = i + 1, #a do
    if a[j] < a[i] then local x = a[i]; a[i] = a[j]; a[j] = x end end end
  return a[math.floor((#a + 1) / 2)]
end
local function fecha()
  local s = st
    -- throughput: decrementos reais do cronometro em N quadros.  Saudavel = o
  -- numero que a fase 00 dá; se cair, o 68000 nao deu conta do frame (slowdown).
  local decmin = math.min(s.dec[1] or 0, s.dec[2] or 0)
  say(string.format('%s RES %s luta=%d/%d quadros_host=%d saltos=[%s] MED=%d NP=%d DEC=%d/%d PREV=%d PLOW=%d CAR %d/%d %d/%d/%d/%d/%d/%d\n',
      TAG, s.c, s.n, N, frame - s.w0, table.concat(s.jumps, ','), med(s.jumps), #s.jumps,
      decmin, s.n, b(PREV), w(PLOW), w(0xff8210), w(0xff8212), w(0xff8214), w(0xff8216), w(0xff8218), w(0xff821a), w(0xff821c), w(0xff821e)))
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, CH); prog:write_u8(0xff8bdf, CH) end
  local lut = (w(0xff8008) == 0x0a)
  if lut and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1) end
  if not st then return end
  if not lut then
    if frame - st.w0 > 3000 then
      say(TAG .. ' SEM LUTA HA 3000q\n'); fecha()
      if cods[st.i + 1] then abre(st.i + 1) else say(TAG .. ' ABORT\n'); LOG:close(); manager.machine:exit() end
    end
    return
  end
  st.n = st.n + 1
  -- V40k: dummy IMOBIL.  As fases anteriores viravam lixo quando o P2 derrubava
  -- o P1: com o P1 no chao o UP nao decola e o detector registrava "pulo" de 9 ou
  -- 21 quadros sem o Y sair do lugar.  Zero os dois cabos do IN2 todo quadro - os
  -- creditos ja estao gravados, entao nao afeta a partida.
  -- varre os cabos e zera tudo que pertence ao P2 (nome contem 'P2'), sem
  -- tocar no P1 (que precisa pular) nem na ficha/start (que segura a partida).
  if P2F == nil then
    P2F = {}
    for pn,pt in pairs(ports) do
      for fn,f in pairs(pt.fields) do
        if fn:find('P2') then P2F[#P2F + 1] = f end
      end
    end
    say(TAG .. ' CAMPOS_P2=' .. #P2F .. ' PORTS=' .. table.concat(PNOMES, ',') .. '\n')
  end
  for k = 1, #P2F do P2F[k]:clear_value() end
  st.call0 = prog:read_u32(CALLS); st.tile0 = prog:read_u32(TILES)
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  if st.n % 15 == 0 then
    prog:write_u8(HUD_ON, st.h); prog:write_u8(HIT_ON, st.t)
    prog:write_u8(SKIP_PAL, st.pl); prog:write_u8(SKIP_DRAW, st.dr)
    prog:write_u8(0xff7f3e, st.nd)
  end
  for k = 1, #TIMER do
    local v = b(TIMER[k])
    if v < st.tv[k] then st.dec[k] = st.dec[k] + 1 end
    if v ~= st.tv[k] then st.tv[k] = v end
  end
  local y = w(PY)
  if y == st.yest then st.ystable = st.ystable + 1 else st.ystable = 0 end
  st.yest = y
  if st.air then
    st.air = st.air + 1
    if y < st.ylo then st.ylo = y end
    if st.air > 8 and y == st.y0 and st.ystable >= 2 then
      if st.y0 - st.ylo >= 10 then
        st.jumps[#st.jumps + 1] = st.air
      end
      st.air = nil
    elseif st.air > 150 then
      st.air = nil
    end
  elseif st.pedidos < #JUMPS and st.n >= JUMPS[st.pedidos + 1] and st.ystable >= 6 then
    st.pedidos = st.pedidos + 1
    UP:set_value(1)
    st.y0 = y; st.air = 0; st.ylo = y
    rel[#rel + 1] = { k = UP, at = frame + 5 }
  end
  if st.n >= N then
    fecha()
    if cods[st.i + 1] then abre(st.i + 1)
    else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
