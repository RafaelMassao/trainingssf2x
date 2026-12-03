-- Sonda V40-F (v78): TAXA DA ENGINE por combinacao, com as DUAS metricas ja
-- calibradas na V19 (build_training_avalaunch_v11_catalog.py:954):
--   "relogio do round a 26 VBlanks/decremento em vez de 22,5; pulo do P1 com 44
--    em vez de 36".  Foi assim que o slow down do ghost foi provado.
-- O relogio do round decrementa a cada ~22,5 LACOS DE LOGICA do jogo.  Medindo
-- quantos VBlanks (quadros emulados) se passam por decremento, qualquer quadro
-- de logica perdido vira numero: 22,5 = saudavel, 26+ = engine estourada.
-- So contam quadros com w(0xff8008)==0x0a (luta), porque no meio da medicao o
-- relogio pode zerar e a rodada recomeca; incremento de timer (volta a 99) nao
-- e contado como decremento.
local TAG = os.getenv('V38_TAG') or 'v78'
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
local UP = in0.fields['P1 Up']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local PREV, PLOW = 0xff7f19, 0xff7fb8
local PY = 0xff8458
local TIMER = { 0xff8fe3, 0xff8fe7 }
local FASES = { { '00 nada', 0, 0 }, { '11 junto', 1, 1 }, { '01 so HIT', 0, 1 },
                { '10 so HUD', 1, 0 }, { '11 de novo', 1, 1 }, { '00 de novo', 0, 0 } }
local N = 900                      -- quadros de LUTA por fase
local JUMPS = { 120, 400, 680 }
local frame, tfight, rel = 0, nil, {}
local st = nil
local function abre(i)
  local d = FASES[i]
  prog:write_u8(HUD_ON, d[2]); prog:write_u8(HIT_ON, d[3])
  st = { i = i, nome = d[1], n = 0, w0 = frame, tv = {}, dec = {}, jumps = {}, air = nil, y0 = 0 }
  for k = 1, #TIMER do st.tv[k] = b(TIMER[k]); st.dec[k] = 0 end
  UP:clear_value()
  say(string.format('%s FASE %s HUD=%d HIT=%d timer=%d/%d\n',
      TAG, d[1], d[2], d[3], st.tv[1], st.tv[2]))
end
local function fecha()
  local s = st
  local nf = frame - s.w0
  say(string.format('%s RES %s luta=%d/%d quadros_host=%d dec=[%d,%d] VB/dec=%.2f,%.2f saltos=[%s] PREV=%d PLOW=%d\n',
      TAG, s.nome, s.n, N, nf, s.dec[1], s.dec[2],
      s.n / (s.dec[1] + 0.0001), s.n / (s.dec[2] + 0.0001),
      table.concat(s.jumps, ','), b(PREV), w(PLOW)))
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
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  local lut = (w(0xff8008) == 0x0a)
  if lut and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1) end
  if not st then return end
  if not lut then
    if frame - st.w0 > 3000 then say(TAG .. ' SEM LUTA HA 3000 q\n'); fecha()
      if FASES[st.i + 1] then abre(st.i + 1) else say(TAG .. ' ABORT\n'); LOG:close(); manager.machine:exit() end end
    return
  end
  st.n = st.n + 1
  for k = 1, #TIMER do
    local v = b(TIMER[k])
    if v < st.tv[k] then st.dec[k] = st.dec[k] + 1 end
    if v ~= st.tv[k] then st.tv[k] = v end
  end
  for _, jf in ipairs(JUMPS) do
    if st.n == jf then
      UP:set_value(1)
      st.y0 = w(PY); st.air = 0
      rel[#rel + 1] = { k = UP, at = frame + 5 }
    end
  end
  if st.air then
    st.air = st.air + 1
    if st.air > 6 and w(PY) == st.y0 then
      st.jumps[#st.jumps + 1] = st.air; st.air = nil
    elseif st.air > 150 then
      st.jumps[#st.jumps + 1] = -st.air; st.air = nil
    end
  end
  if st.n >= N then
    fecha()
    if FASES[st.i + 1] then abre(st.i + 1)
    else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
