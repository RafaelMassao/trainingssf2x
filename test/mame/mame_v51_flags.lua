-- mame_v51_flags.lua - SONDAGEM DAS FLAGS NO JOGO PURO (set sem hook).
-- Motivo: na medicao stock de 05/12 as fases 10/01/11 deram 44/47/54 contra 40
-- da fase 00 -- mas no set stock o payload NUNCA roda (ROM3 sem hook, 11 bytes a
-- menos), entao quem mudou o comportamento do jogo foi a ESCRITA na RAM, nao o
-- nosso codigo.  Esta sonda pokeia UM endereco por fase e mede a duracao do pulo
-- do P1, exatamente como a engine4.  Se um byte "inocuo" de RAM deixar o jogo
-- mais lento no stock, os +14 quadros atribuidos ao HUD+HITBOX sao em parte
-- poluicao de variavel do jogo -- e trocar as flags de lugar (janela livre
-- 0xff7a00..) pode zerar o delay sem mexer em mais nada.
-- Env: V51_FASES="addr:valor,..." (hex sem 0x); default abaixo.
local TAG = os.getenv('V51_TAG') or 'v51flags'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local prog = manager.machine.devices[':maincpu'].spaces['program']
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local UP = in0.fields['P1 Up']
local PY = 0xff8458
local N = tonumber(os.getenv('V51_NF')) or 400
local JUMPS = { 150, 420 }
local fase = os.getenv('V51_FASES') or 'none,ff7f06:1,ff7f37:1,ff7f3c:1,ff7f3d:1,ff7a00:1,ff7f06:1+ff7f37:1'
local lista = {}
for item in fase:gmatch('([^,]+)') do
  local pokes = {}
  if item ~= 'none' then
    for part in item:gmatch('([^+]+)') do
      local a, v = part:match('([0-9a-fA-F]+):([0-9a-fA-F]+)')
      if a then pokes[#pokes + 1] = { tonumber(a, 16), tonumber(v, 16) } end
    end
  end
  lista[#lista + 1] = { nome = item, pokes = pokes }
end
local frame, st, rel = 0, nil, {}
local function abre(i)
  local s = lista[i]
  st = { i = i, nome = s.nome, n = 0, jumps = {}, air = nil, y0 = 0, yest = -1,
         ystable = 0, pedidos = 0, w0 = frame }
  for _, p in ipairs(s.pokes) do prog:write_u8(p[1], p[2]) end
  UP:clear_value()
  say(string.format('%s FASE %d %s\n', TAG, i, s.nome))
end
local function med(a)
  if #a == 0 then return -1 end
  local b = {} for i = 1, #a do b[i] = a[i] end
  table.sort(b) return b[math.floor((#b + 1) / 2)]
end
local function fecha()
  local s = st
  prog:write_u8(0xff7f06, 0); prog:write_u8(0xff7f37, 0)
  prog:write_u8(0xff7f3c, 0); prog:write_u8(0xff7f3d, 0)
  say(string.format('%s RES %-28s saltos=[%s] MED=%d\n', TAG, s.nome,
      table.concat(s.jumps, ','), med(s.jumps)))
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then UP:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  local lut = (prog:read_u16(0xff8008) == 0x0a)
  if lut and not st then say(TAG .. ' LUTA ' .. frame .. '\n'); abre(1) end
  if not st then
    if frame > 20000 then say(TAG .. ' SEM LUTA\n'); LOG:close(); manager.machine:exit() end
    return
  end
  if not lut then
    if frame - st.w0 > 2500 then
      say(TAG .. ' SEM LUTA HA 2500q\n'); fecha()
      if lista[st.i + 1] then abre(st.i + 1) else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
    end
    return
  end
  st.n = st.n + 1
  if st.n % 15 == 0 then
    for _, p in ipairs(lista[st.i].pokes) do prog:write_u8(p[1], p[2]) end
  end
  local y = prog:read_u16(PY)
  if y == st.yest then st.ystable = st.ystable + 1 else st.ystable = 0 end
  st.yest = y
  if st.air then
    st.air = st.air + 1
    if st.air > 8 and y == st.y0 and st.ystable >= 2 then
      st.jumps[#st.jumps + 1] = st.air; st.air = nil
    elseif st.air > 150 then st.jumps[#st.jumps + 1] = -st.air; st.air = nil end
  elseif st.pedidos < #JUMPS and st.n >= JUMPS[st.pedidos + 1] and st.ystable >= 6 then
    st.pedidos = st.pedidos + 1
    UP:set_value(1); st.y0 = y; st.air = 0
    rel[#rel + 1] = { at = frame + 5 }
  end
  if st.n >= N then
    fecha()
    if lista[st.i + 1] then abre(st.i + 1) else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
end)
say(TAG .. ' inicio\n')
