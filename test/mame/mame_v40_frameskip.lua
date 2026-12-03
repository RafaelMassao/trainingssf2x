-- Sonda V40-C (v71): DETECTOR DE QUADRO PULADO pelo motor do jogo.
-- A v70 mostrou que o contador de quadro do jogo (0xFF801C) avanca 1 por quadro
-- emulado em TODAS as combinacoes.  Isso ainda nao prova que o LACO DE DESENHO
-- do jogo rodou: se ele nao terminar dentro do orcamento, o quadro e renderizado
-- com a MESMA tabela de objetos do anterior (um "drop" visivel como travada).
-- Aqui: mantem os dois lutadores andando (entao a tabela DO JOGO tem de mudar
-- todo quadro), faz hash so dos registros do jogo (banco B, fora das areas que
-- sao nossas: 421..620, 774..799, 800..1023) e conta repeticoes consecutivas,
-- por janela de combinacao HUD/HITBOX.
local TAG = os.getenv('V38_TAG') or 'v71'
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
local sw = function(a) local v = w(a); if v >= 0x8000 then v = v - 0x10000 end return v end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local K = { up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'], b3 = in0.fields['P1 Button 3'] }
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local TICK = 0xff801c
-- trechos da tabela que sao DO JOGO (banco B): 0..420 e 621..773
local CHUNKS = { { 0, 420 }, { 621, 773 } }
local function hash_jogo()
  local h = 0
  for _, c in ipairs(CHUNKS) do
    local a = 0x708000 + c[1] * 8
    local n = (c[2] - c[1] + 1) * 8
    for i = 0, n - 1, 4 do
      h = (h * 31 + b(a + i)) % 2147483647
      h = (h * 31 + b(a + i + 1)) % 2147483647
    end
  end
  return h
end
local WIN = { { '00 nada', 0, 0 }, { '10 so HUD', 1, 0 }, { '01 so HITBOX', 0, 1 },
              { '11 HUD+HITBOX', 1, 1 }, { '11 de novo', 1, 1 }, { '00 control', 0, 0 } }
local WLEN = 240
local frame, tfight, rel, holds = 0, nil, {}, {}
local st, lasth, lasttick = nil, nil, nil
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function abre(i)
  local d = WIN[i]
  prog:write_u8(HUD_ON, d[2]); prog:write_u8(HIT_ON, d[3])
  st = { i = i, nome = d[1], rep = 0, n = 0, saltos = 0, andou_mas_mesma_tabela = 0, parado = 0, px = sw(0xff8454) }
  lasth = hash_jogo(); lasttick = b(TICK)
  prog:write_u8(0xff8196, 0)   -- limpa a trava do menu, se houver
  say(string.format('%s ABE %s HUD=%d HIT=%d\n', TAG, d[1], d[2], d[3]))
end
local function fecha()
  local s = st
  say(string.format('%s FECH %-14s quadros=%d repetidas=%d (%.2f%%) tick-saltos=%d ANDOU-COM-TABELA-IGUAL=%d parado=%d\n',
      TAG, s.nome, s.n, s.rep, s.rep / s.n * 100, s.saltos, s.andou_mas_mesma_tabela, s.parado))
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
    tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1)
  end
  if not tfight or not st then return end
  -- MANTM O LUTADOR ANDANDO (vaivem): se ele mudou de X, a tabela do jogo e
  -- obrigada a mudar neste quadro.  Hash igual com X diferente = quadro pulado.
  local cyc = st.n % 60
  if cyc < 28 then hold(K.right, 20) elseif cyc < 56 then hold(K.left, 20) end
  -- reancla o P2 para nao colidir com o P1 (o boneco anda sempre para tras)
  local t = frame - tfight
  local h = hash_jogo()
  local tk = b(TICK)
  local px = sw(0xff8454)
  st.n = st.n + 1
  if h == lasth then st.rep = st.rep + 1 end
  if px ~= st.px and h == lasth then st.andou_mas_mesma_tabela = st.andou_mas_mesma_tabela + 1 end
  if px == st.px then st.parado = st.parado + 1 end
  st.px = px
  local d = (tk - lasttick) % 256
  if d ~= 1 then st.saltos = st.saltos + 1 end
  lasttick = tk; lasth = h
  if st.n >= WLEN then
    fecha()
    if WIN[st.i + 1] then abre(st.i + 1) else
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
