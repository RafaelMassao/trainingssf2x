-- V40j: REGUA DENSIVA.  Em vez do pulo (ruidoso e dependente do personagem),
-- mede quantos quadros LOGICOS do jogo rodam por quadro DE TELA.  1.00 = sem
-- slowdown; 0.80 = perde 1 a cada 5.  Funciona com os lutadores ociosos, nao
-- precisa de cronometro nem de pulo, e aceita ablacao: V38_LIST="addr:len ..."
-- congela cada janela durante a propria etapa.
local TAG = os.getenv('V38_TAG') or 'slip'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/' .. TAG .. '.log'
local LOG = io.open(OUT, 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local p2s = in2.fields['2 Players Start']
local TICK, CALLS, TILES = 0xff801c, 0xff7fac, 0xff7fa8
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local STEP = tonumber(os.getenv('V38_STEP')) or 500

-- etapas: (rotulo, janela a congelar ou nil, hud, hitbox)
local et = { { 'base', nil, 0, 0 } }
for spec in (os.getenv('V38_LIST') or ''):gmatch('%S+') do
  local i = spec:find(':')
  et[#et + 1] = { spec:sub(1, i - 1),
                  { tonumber(spec:sub(1, i - 1), 16), tonumber(spec:sub(i + 1)) }, 0, 0 }
end
et[#et + 1] = { 'hud', nil, 1, 0 }
et[#et + 1] = { 'box', nil, 0, 1 }
et[#et + 1] = { 'both', nil, 1, 1 }
et[#et + 1] = { 'fim', nil, 0, 0 }

local f, tf, k = 0, nil, 1
local st
local function abre(i)
  local e = et[i]
  prog:write_u8(HUD_ON, e[3]); prog:write_u8(HIT_ON, e[4])
  st = { r = e[1], w = e[2], n = 0, f0 = f, t0 = prog:read_u16(TICK),
         c0 = prog:read_u32(CALLS), h = e[3], t = e[4] }
  say(string.format('%s ETAPA %s hud=%d box=%d\n', TAG, e[1], e[3], e[4]))
end
local function fecha()
  local dt = prog:read_u16(TICK) - st.t0
  local dc = prog:read_u32(CALLS) - st.c0
  local tel = f - st.f0
  local raz = (dt > 0) and (dc / tel) or -1
  say(string.format('%s RAZ %s ticks=%d cham=%d tela=%d raz=%.3f cham/tela=%.3f\n',
      TAG, st.r, dt, dc, tel, raz, dc / tel))
end

emu.register_frame_done(function()
  f = f + 1
  if f == 1100 or f == 1120 then coin:set_value(1) end
  if f == 1104 or f == 1124 then coin:clear_value() end
  if f == 1160 then s1:set_value(1) end
  if f == 1168 then s1:clear_value() end
  if f == 1240 then p2s:set_value(1) end
  if f == 1248 then p2s:clear_value() end
  if f == 1250 then prog:write_u8(0xff87df, CH); prog:write_u8(0xff8bdf, CH) end
  local lut = (prog:read_u16(0xff8008) == 0x0a)
  if lut and not tf then tf = f; say(TAG .. ' LUTA ' .. tf .. '\n'); abre(1) end
  if not st then return end
  st.n = st.n + 1
  if st.w then
    for a = st.w[1], st.w[1] + st.w[2] - 1, 2 do prog:write_u16(a, 0) end
  end
  if st.n >= STEP then
    fecha()
    k = k + 1
    if k > #et then say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    else abre(k) end
  end
  if f > 30000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio passos=' .. #et .. '\n')
