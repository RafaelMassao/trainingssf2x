-- Sonda V40-B (v69): MEDICAO DO MOTOR.
-- O byte 0xFF801C do jogo soma +1 a cada quadro de logica (v68scan: 300/300).
-- Se HUD/HITBOX custarem mais ciclos do que o quadro do 68000 suporta, a logica
-- atrasa e esse tick passa a render 0 em alguns quadros (engasgo) ou 2 para
-- recuperar.  Este script roda cinco janelas de 300 quadros com o MESMO roteiro
-- de inputs e conta o tick por quadro emulado em cada combinacao.
local TAG = os.getenv('V38_TAG') or 'v69'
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
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local K = { up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'], b3 = in0.fields['P1 Button 3'] }
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local TICK, TICK2, TIMER = 0xff801c, 0xff796d, 0xff801d
local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
-- janelas: nome, HUD, HITBOX.  300 quadros cada.
local WIN = {
  { '00 nada',        0, 0 },
  { '10 so HUD',      1, 0 },
  { '01 so HITBOX',   0, 1 },
  { '11 HUD+HITBOX',  1, 1 },
  { '00 volta',       0, 0 },
  { '11 de novo',     1, 1 },
}
local WLEN = 300
local st = nil          -- estado da janela corrente
local hist = {}         -- por janela: lista de deltas do tick
local lasttick = nil
local function abre(i)
  local wdef = WIN[i]
  prog:write_u8(HUD_ON, wdef[2]); prog:write_u8(HIT_ON, wdef[3])
  st = { i = i, nome = wdef[1], hist = {}, zero = 0, lutfora = 0 }
  lasttick = b(TICK)
  say(string.format('%s ABE %s HUD=%d HIT=%d\n', TAG, wdef[1], wdef[2], wdef[3]))
end
local function fecha()
  local h, n = st.hist, #st.hist
  local soma, mn, mx, z = 0, 999, 0, 0
  for _, v in ipairs(h) do soma = soma + v; if v < mn then mn = v end; if v > mx then mx = v end; if v == 0 then z = z + 1 end end
  local s = {}
  for _, v in ipairs(h) do s[v + 1] = (s[v + 1] or 0) + 1 end
  say(string.format('%s FECH %s quadros=%d tick/quadro=%.4f soma=%d min=%d max=%d quadros-com-tick-0=%d lut-fora=%d hist(0..3)=%s/%s/%s/%s\n',
      TAG, st.nome, n, soma / n, soma, mn, mx, z, st.lutfora, tostring(s[1] or 0), tostring(s[2] or 0), tostring(s[3] or 0), tostring(s[4] or 0)))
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
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    say(string.format('%s LUTA %d\n', TAG, tfight))
    lasttick = b(TICK)
    abre(1)
  end
  if not tfight then return end
  local t = frame - tfight
  -- ROTEIRO IDENTICO em todas as janelas (mesmo custo do proprio jogo)
  local k = t % 300
  if k < 40 then                       -- neutro
  elseif k < 90 then                   -- jabs rapidos
    if (k % 8) < 3 then pulse(K.b1, 6) end
  elseif k < 140 then                  -- andando para frente
    hold(K.right, 26)
  elseif k < 190 then                  -- pulos com soco
    if (k % 24) < 3 then pulse(K.up, 16); pulse(K.b2, 16) end
  elseif k < 240 then                  -- agachado defendendo
    hold(K.down, 26); hold(K.b3, 26)
  else                                 -- especial + soco forte
    if (k % 20) < 3 then pulse(K.b4 or K.b3, 12) end
    hold(K.right, 18); pulse(K.b2, 10)
  end
  -- MEDICAO
  local cur = b(TICK)
  local d = (cur - lasttick) % 256
  lasttick = cur
  if st.i and #st.hist < WLEN then
    if w(0xff8008) ~= 0x0a then st.lutfora = st.lutfora + 1 end
    st.hist[#st.hist + 1] = d
    if d == 0 then st.zero = st.zero + 1 end
    if #st.hist == WLEN then
      fecha()
      if WIN[st.i + 1] then local nx = st.i + 1; abre(nx) end
    end
  end
  if t == 2000 then say(TAG .. ' TIMER(FF801D)=' .. b(TIMER) .. ' tick=' .. b(TICK) .. '\n') end
  if st.i == #WIN and #st.hist >= WLEN then
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 40000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
