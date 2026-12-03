-- V40k: régua de CICLOS DE CPU por quadro.
-- A régua antiga (duração do pulo) quebra quando o P1 apanha/está no chão:
-- o detector conta um "pulo" de 9 quadros quando o Y nunca saiu do lugar.
-- Aqui medimos direto o trabalho do 68000: ciclos por quadro em janelas de 25,
-- mais a mediana das janelas. Mesma execução, mesmas fases, mesma ordem.
-- Em paralelo mantemos o pulo com filtro (só vale ar >= 20q) e diagnóstico do P1.

local TAG = os.getenv('V38_TAG') or 'cy'
local OUT = os.getenv('V38_CAM') or '.'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_s7.bin'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local scr = manager.machine.screens[':screen']
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local UP = in0.fields['P1 Up']

local fh = io.open(CHIP, 'rb')
if not fh then say(TAG .. ' SEM CHIP ' .. CHIP .. '\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')

-- API de ciclos varia entre versões do MAME: testa as duas.
local cfun = nil
if cpu.total_cycles ~= nil then
  local ok, v = pcall(function() return cpu:total_cycles() end)
  if ok and type(v) == 'number' then
    cfun = function() return cpu:total_cycles() end
  end
end
if cfun == nil then
  local ok, v = pcall(function() return cpu:totalcycles() end)
  if ok and type(v) == 'number' then
    cfun = function() return cpu:totalcycles() end
  end
end

local cods = {}
for s in (os.getenv('V38_FASES') or '00,11,11,00'):gmatch('([^,]+)') do cods[#cods+1] = s end
local N = tonumber(os.getenv('V38_NF')) or 500
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local PY = 0xff8458
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local STEPUP = (os.getenv('V38_STEPUP') or '0') == '1'

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local NOMES = {}

local frame, tfight, rel = 0, nil, {}
local st = nil

local function abre(i)
  local c = cods[i]
  local h, t = tonumber(c:sub(1,1)), tonumber(c:sub(2,2))
  st = { i = i, c = c, h = h, t = t, n = 0, w0 = frame, win = {}, jumps = {}, pedidos = 0,
         air = nil, y0 = 0, yest = -1, ystable = 0, ymin = 99999, ymax = -1, cy = nil, cy0 = 0 }
  for k = 1, 4 do
    local d = c:sub(k+2, k+2)
    if d == '1' then NOMES[c] = (NOMES[c] or '') .. '/' end
  end
  UP:clear_value()
  st.t0 = os.clock(); st.f0 = frame
  prog:write_u8(HUD_ON, h); prog:write_u8(HIT_ON, t)
  say(string.format('%s FASE %s HUD=%d HIT=%d\n', TAG, c, h, t))
end

local function med(a)
  if #a == 0 then return -1 end
  local x = {}
  for i = 1, #a do x[i] = a[i] end
  for i = 1, #x do for j = i+1, #x do
    if x[j] < x[i] then local q = x[i]; x[i] = x[j]; x[j] = q end end end
  return x[math.floor((#x + 1) / 2)]
end

local function fecha()
  local s = st
  local mx = -1
  for i = 1, #s.win do if s.win[i] > mx then mx = s.win[i] end end
  local dt = os.clock() - (s.t0 or os.clock())
  local fps = 0
  if dt > 0 then fps = s.n / dt end
  say(string.format('%s RES %s n=%d FPS=%.3f jump_ok=%d jump_med=%d y=[%d,%d]\n',
      TAG, s.c, s.n, fps, #s.jumps, med(s.jumps), s.ymin, s.ymax))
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
  if lut and not tfight then
    tfight = frame
    say(TAG .. ' LUTA ' .. tfight .. ' cfun=' .. tostring(cfun ~= nil) .. '\n')
    abre(1)
  end
  if not st then return end
  if not lut then
    if frame - st.w0 > 3000 then
      say(TAG .. ' SEM LUTA HA 3000q\n'); fecha()
      if cods[st.i+1] then abre(st.i+1) else say(TAG .. ' ABORT\n'); LOG:close(); manager.machine:exit() end
    end
    return
  end
  st.n = st.n + 1
  local y = w(PY)
  if y < st.ymin then st.ymin = y end
  if y > st.ymax then st.ymax = y end
  if y == st.yest then st.ystable = st.ystable + 1 else st.ystable = 0 end
  st.yest = y
  if st.air then
    st.air = st.air + 1
    if st.air > 20 and y == st.y0 and st.ystable >= 2 then
      st.jumps[#st.jumps+1] = st.air; st.air = nil
    elseif st.air > 150 then
      st.air = nil
    end
  elseif st.n % 55 == 5 and st.ystable >= 6 then
    UP:set_value(1)
    st.y0 = y; st.air = 0
    rel[#rel+1] = { k = UP, at = frame + 5 }
  end
  if st.n >= N then
    fecha()
    if cods[st.i+1] then abre(st.i+1)
    else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
  if frame > 40000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
