-- Sonda V40-E2 (v77): taxa do MOTOR do jogo medida por DESLOCAMENTO.
-- Andar para frente = ~2,09 px por QUADRO DE LOGICA (medido na v76, fase limpa).
-- Se HUD+HITBOX estourarem o orcamento de 166k ciclos do 68000 (cps1.cpp:3912,
-- 10 MHz / 59,94 Hz), o jogo completa menos lacos de logica por quadro emulado e
-- o Boxer anda MENOS px nos mesmos 150 quadros.  O tick 0xFF801C nao detecta isso
-- porque e incrementado na interrupcao de VBlank (cps1.cpp:3916).
-- Corrigido da v76: no inicio de CADA fase a posicao do P1 e devolvida para BASE,
-- senao o lutador encosta no limite da tela e as fases seguintes viram zero.
local TAG = os.getenv('V38_TAG') or 'v77'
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
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function sw(a) local v = w(a); if v >= 0x8000 then v = v - 0x10000 end return v end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local K = { right = in0.fields['P1 Right'] }
local HUD_ON, HIT_ON, TICK = 0xff7f06, 0xff7f37, 0xff801c
local PREV, PLOW = 0xff7f19, 0xff7fb8
local P1X, BASE = 0xff8454, 552
local FASES = { { '00 nada', 0, 0 }, { '11 junto', 1, 1 }, { '00 de novo', 0, 0 },
                { '11 de novo', 1, 1 }, { '01 so HIT', 0, 1 }, { '10 so HUD', 1, 0 },
                { '11 mais uma', 1, 1 }, { '00 mais uma', 0, 0 } }
local SETTLE, WALK = 45, 150
local frame, tfight, rel, holds = 0, nil, {}, {}
local st = nil
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function abre(i)
  local d = FASES[i]
  prog:write_u8(HUD_ON, d[2]); prog:write_u8(HIT_ON, d[3])
  prog:write_u16(P1X, BASE)
  st = { i = i, nome = d[1], n = 0, x0 = nil, xf = nil, ticks = 0, move = 0, px = BASE, lt = nil }
  for _ = 1, 3 do prog:write_u16(P1X, BASE) end
  K.right:clear_value()
  say(string.format('%s FASE %s HUD=%d HIT=%d x=%d\n', TAG, d[1], d[2], d[3], sw(P1X)))
end
local function fecha()
  local s = st
  local dx = s.xf - s.x0
  say(string.format('%s RES %s px=%d mov=%d/%d tick=%d PREV=%d PLOW=%d px/tick=%.4f\n',
      TAG, s.nome, dx, s.move, WALK, s.ticks, w(PREV), w(PLOW), dx / (s.ticks + 0.0001)))
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  for i = #holds, 1, -1 do if frame >= holds[i].at then holds[i].k:clear_value(); table.remove(holds, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1) end
  if not tfight or not st then return end
  st.n = st.n + 1
  if st.n == SETTLE + 1 then
    st.x0 = sw(P1X); st.px = st.x0
    hold(K.right, WALK + 20)
  end
  if st.n > SETTLE and st.n <= SETTLE + WALK then
    local t = b(TICK)
    if st.lt then st.ticks = st.ticks + ((t - st.lt) % 256) end
    st.lt = t
    local x = sw(P1X)
    if x ~= st.px then st.move = st.move + 1 end
    st.px = x; st.xf = x
  end
  if st.n == SETTLE + WALK then K.right:clear_value() end
  if st.n >= SETTLE + WALK + 12 then
    fecha()
    if FASES[st.i + 1] then
      abre(st.i + 1)
    else
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
