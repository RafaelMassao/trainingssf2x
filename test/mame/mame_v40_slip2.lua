-- V40j: REGUA DENSIVA.  Em vez do pulo (ruidoso, depende do personagem), mede
-- quantos quadros LOGICOS do jogo rodam por quadro DE TELA.  base ~1.00;
-- 0.80 = perde 1 a cada 5.  Nao precisa de cronometro nem de pulo e aceita
-- ablacao: V38_LIST="addr:len ..." congela a janela durante a propria etapa.
-- Carrega o chip igual a engine3 (sem chip a ROM10 solta da arvore e antiga).
local TAG = os.getenv('V38_TAG') or 'slip'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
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
say(TAG .. ' chip ' .. #raw .. 'B\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local p2s = in2.fields['2 Players Start']
local TICK, CALLS, TILES = 0xff801c, 0xff7fac, 0xff7fa8
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local STEP = tonumber(os.getenv('V38_STEP')) or 500

local et = { { 'base', nil, 0, 0 } }
for spec in (os.getenv('V38_LIST') or ''):gmatch('%S+') do
  local i = spec:find(':')
  et[#et + 1] = { spec, { tonumber(spec:sub(1, i - 1), 16), tonumber(spec:sub(i + 1)) }, 0, 0 }
end
et[#et + 1] = { 'hud', nil, 1, 0 }
et[#et + 1] = { 'box', nil, 0, 1 }
et[#et + 1] = { 'both', nil, 1, 1 }
et[#et + 1] = { 'pos', nil, 0, 0 }

local f, tf, k, st = 0, nil, 1, nil
local function abre(i)
  local e = et[i]
  st = { r = e[1], w = e[2], n = 0, f0 = f, t0 = prog:read_u16(TICK),
         c0 = prog:read_u32(CALLS), h = e[3], t = e[4] }
  prog:write_u8(HUD_ON, e[3]); prog:write_u8(HIT_ON, e[4])
  say(string.format('%s ETAPA %s hud=%d box=%d\n', TAG, e[1], e[3], e[4]))
end
local function fecha()
  local dt = prog:read_u16(TICK) - st.t0
  local dc = prog:read_u32(CALLS) - st.c0
  local tel = f - st.f0
  say(string.format('%s RAZ %s tick=%d/%d cham=%d/%d tcham=%d raz=%.3f\n',
      TAG, st.r, dt, tel, dc, tel, prog:read_u32(TILES), dc / tel))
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
  if not st then
    if f > 6000 then say(TAG .. ' SEM LUTA m8008=' ..
      prog:read_u16(0xff8008) .. '\n'); LOG:close(); manager.machine:exit() end
    return
  end
  st.n = st.n + 1
  if st.w then
    for a = st.w[1], st.w[1] + st.w[2] - 1, 2 do prog:write_u16(a, 0) end
  end
  if st.n % 15 == 0 then
    prog:write_u8(HUD_ON, st.h); prog:write_u8(HIT_ON, st.t)
  end
  if st.n >= STEP then
    fecha()
    k = k + 1
    if k > #et then say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    else abre(k) end
  end
end)
say(TAG .. ' inicio passos=' .. #et .. '\n')
