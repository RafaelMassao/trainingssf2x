-- V20 PROBE 16 - QA do HUD novo
--
-- Roda o MESMO roteiro contra dois conjuntos de ROM, para sair o par
-- antes/depois:
--   * kit V19  -> mostra o bug (etiquetas somem durante o ghost) e a ausencia
--     do aviso quando HUD_ON = 0;
--   * arvore V20 (qa_v20_tree) -> etiquetas + banner juntos, banner com HUD
--     desligado, e as quatro barras de stun.
--
-- Nada aqui faz poke na ROM10: a diferenca vem do proprio romset.  Os valores
-- medidos (+0x5D/+0x5F do P1 e do P2 e as sombras 0xFF301C/0xFF301D) vao para o
-- log e servem para calibrar V20_STEP_M / V20_STEP_L.
local OUT = (os.getenv('V20_OUT') or
    '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/')
local TAG = (os.getenv('V20_TAG') or 'v20')
-- print() do MAME vai para o stdout BUFFERIZADO: quando a execucao termina por
-- -seconds_to_run nada e despejado (as sondas anteriores so gravavam porque
-- chamavam manager.machine:exit()).  Aqui o print local passa a escrever num
-- arquivo com flush a cada linha.
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function print(...)
  local t = {}
  for i = 1, select('#', ...) do t[i] = tostring(select(i, ...)) end
  local linha = table.concat(t, ' ')
  LOG:write(linha); LOG:flush()
  io.write(linha)
end
-- A ROM10 nao existe no set do MAME (so o loader do kit faz poke).  Entao o
-- arquivo do build precisa ser escrito no espaco do CPU antes de qualquer teste.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local function r8(a) return prog:read_u8(a) end
local function r16(a) return prog:read_u16(a) end
local function w8(a, v) prog:write_u8(a, v) end
local function w16(a, v) prog:write_u16(a, v) end
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V20H ROM10 pokeada: ' .. CHIP .. ' (' .. #raw .. ' bytes)\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local HK = ports[':IN1'].fields['P1 Button 6']
local frame, tfight = 0, nil

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() w8(0xff87df, 0x0a); w8(0xff8bdf, 0x0a) end)
at(3200, function() w8(0xff87df, 0x0a); w8(0xff8bdf, 0x0a) end)

local P1M, P1L = 0xff84ad, 0xff84ab
local P2M, P2L = 0xff88ad, 0xff88ab
local SM, SL = 0xff301c, 0xff301d
local MAX = {}
local f = io.open(OUT .. TAG .. "-diag.txt", "w")
local hits, dizzy_at = 0, nil

local function foto(t, nome)
  at(t, function()
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
    print(string.format('V20H foto %s t=%d\n', nome, t))
  end)
end

local function amostra(tag)
  local v = { p1m = r8(P1M), p1l = r8(P1L), p2m = r8(P2M), p2l = r8(P2L),
              sm = r8(SM), sl = r8(SL), c = r8(0xff301e), h = r8(0xff301f) }
  for k, x in pairs(v) do MAX[k] = math.max(MAX[k] or 0, x) end
  print(string.format(
      'V20H %-8s t=%d P1 m=%3d l=%3d | P2 m=%3d l=%3d | sombra m=%3d l=%3d | '
      .. 'st2=%02X f123=%02X mode=%d hud=%d gh=%d len=%d\n',
      tag, frame, v.p1m, v.p1l, v.p2m, v.p2l, v.sm, v.sl,
      r8(0xff8851), r8(0xff8971), r8(0xff7f04), r8(0xff7f06),
      r8(0xff3002), r16(0xff3006)))
end

local connects = 0
local function bate()
  hits = hits + 1
  -- Mantem o boneco do MESMO lado em que ele ja esta, apenas colado no P1.
  -- Fixar em -34 jogava o P2 para tras do P1 quando os dois trocavam de lado
  -- (cross-up / reinicio de round) e o golpe passava longe: a barra nao enchia.
  local p1x, p2x = r16(0xff8454), r16(0xff8854)
  local side = (p2x >= p1x) and 1 or -1
  w16(0xff8854, (p1x + side * 34) & 0xffff)
  if r8(0xff8851) == 0x0e then connects = connects + 1 end
  HK:set_value(1)
  at(frame + 8, function() HK:clear_value() end)
end

emu.register_frame_done(function()
  frame = frame + 1
  while #Q > 0 and Q[1].f <= frame do
    local e = table.remove(Q, 1)
    local ok, err = pcall(e.fn)
    if not ok then print('V20H ERRO ' .. tostring(err) .. '\n') end
  end
  if prog:read_u16(0xff8008) == 0x000a and not tfight then
    tfight = frame
    w8(0xff7f04, 0)                        -- STUN normal
    w8(0xff7f06, 1)                        -- HUD ligado
    print(string.format('V20H LUTA comecou no frame %d (%s)\n', frame, TAG))
  end
  if frame % 200 == 0 then
    print(string.format('V20H ..t=%d global=%04X chars=%02X/%02X mode=%d hud=%d gh=%d\n',
        frame, r16(0xff8008), r8(0xff87df), r8(0xff8bdf), r8(0xff7f04),
        r8(0xff7f06), r8(0xff3002)))
  end
  if not tfight then return end
  local t = frame - tfight
  -- Vida travada nos dois lados (mesmos enderecos do script do POF, linhas
  -- 64..71): sem isso o round acaba depois de ~8 golpes e os golpes param de
  -- conectar, deixando as fases B..G sem dado nenhum.
  w16(0xff8478, 0x0090); w16(0xff847a, 0x0090); w16(0xff860a, 0x0090)
  w16(0xff8878, 0x0090); w16(0xff887a, 0x0090); w16(0xff8a0a, 0x0090)
  -- e o tempo do round, senao a luta acaba em ~99 s e as fases B..G ficam sem
  -- golpe nenhum (o script do POF faz o mesmo em 0xFF8DCE, linhas 36-40)
  w16(0xff8dce, 0x9928)
  -- pico por quadro dos quatro canais, para calibrar V20_STEP_M / V20_STEP_L
  for _, par in ipairs({ { P1M, 'p1m' }, { P1L, 'p1l' }, { P2M, 'p2m' },
                          { P2L, 'p2l' }, { SM, 'sm' }, { SL, 'sl' } }) do
    local v = r8(par[1])
    if v > (MAX[par[2]] or 0) then MAX[par[2]] = v end
  end
  -- A) barras vivas, 34 frames entre golpes, ate 2600
  if t >= 300 and t <= 2500 and (t - 300) % 34 == 0 then
    bate()
    if hits % 4 == 0 then amostra('A' .. hits) end
    if r8(0xff8971) ~= 0 and not dizzy_at then
      dizzy_at = hits
      print(string.format('V20H DIZZY depois de %d golpes t=%d '
          .. 'P1 m=%d l=%d P2 m=%d l=%d\n', hits, t, r8(P1M), r8(P1L), r8(P2M), r8(P2L)))
      amostra('A-dizzy')
    end
  end
  -- foto com valores forcados: prova o calculo de preenchimento (quantos
  -- segmentos acendem por barra) sem depender de golpe conectar.
  if t == 1097 then w8(P1M, 9); w8(P1L, 30); w8(P2M, 18); w8(P2L, 66) end
  if t == 1100 then foto(t, 'A-forcado') end
  if t == 1200 then foto(t, 'A-vivo') end
  -- B) STUN = NUNCA: barras vindo da sombra
  if t == 2700 then
    w8(0xff7f04, 1)
    print('V20H modo STUN=NUNCA\n')
    amostra('B-inicio')
  end
  if t >= 2800 and t <= 3900 and (t - 2800) % 34 == 0 then
    bate()
    if hits % 4 == 0 then amostra('B' .. hits) end
  end
  -- STUN=NUNCA: a sombra e escrita em cima da hora para a foto mostrar as
  -- duas barras do boneco vindas da sombra (21/24 e 66/88).
  if t == 3396 then w8(SM, 21); w8(SL, 66) end
  if t == 3398 then foto(t, 'B-nunca') end
  if t == 4100 then amostra('B-depois') end        -- decaimento da sombra
  -- C) HUD desligado + gravando: so o aviso
  if t == 4300 then
    w8(0xff7f06, 0)
    print('V20H HUD desligado\n')
    amostra('C-hud-off')
  end
  if t == 4400 then coin:set_value(1) end
  if t == 4408 then coin:clear_value() end
  if t == 4416 then coin:set_value(1) end
  if t == 4424 then coin:clear_value() end
  if t == 4600 then foto(t, 'C-gravando-sem-hud') end
  if t == 4604 then amostra('C-gravando') end
  -- D) HUD ligado gravando: banner + etiquetas + barras juntos
  if t == 4900 then w8(0xff7f06, 1) end
  if t == 5100 then foto(t, 'D-gravando-com-hud') end
  for k = 1, 20 do
    if t == 5100 + k then foto(t, 'Df' .. k) end
  end
  if t >= 5100 and t <= 5124 then
    f:write(string.format('DIAG D t=%d in=%d out=%d gh=%d len=%d\n',
      t, r8(0xff301e), r8(0xff301f), r8(0xff3002), r16(0xff3006)))
    f:flush()
  end
  if t >= 5800 and t <= 5824 then
    f:write(string.format('DIAG E t=%d in=%d out=%d gh=%d len=%d\n',
      t, r8(0xff301e), r8(0xff301f), r8(0xff3002), r16(0xff3006)))
    f:flush()
    if t % 2 == 0 then foto(t, 'Ef' .. t) end
  end
  if t == 5104 then amostra('D-hud-on') end
  -- E) tocando (replay) com HUD ligado, depois sem HUD
  if t == 5400 then coin:set_value(1) end
  if t == 5500 then coin:clear_value() end
  if t == 5800 then foto(t, 'E-tocando-com-hud') end
  if t == 5804 then amostra('E-tocando') end
  if t == 6000 then w8(0xff7f06, 0) end
  if t == 6200 then foto(t, 'F-tocando-sem-hud') end
  -- G) sem Boxer em campo: aviso continua aparecendo
  if t == 6500 then
    w8(0xff7f06, 1)
    w8(0xff87df, 0x00); w8(0xff8bdf, 0x00)
    print('V20H sem boxer\n')
  end
  if t == 6700 then foto(t, 'G-sem-boxer') end
  if t == 6704 then amostra('G-nobox') end
  if t >= 7000 then
    local chaves = {}
    for k in pairs(MAX) do chaves[#chaves + 1] = k end
    table.sort(chaves)
    local s = 'V20H MAXIMOS ' .. TAG .. ' connects=' .. connects .. ':'
    for _, k in ipairs(chaves) do s = s .. string.format(' %s=%d', k, MAX[k]) end
    print(s .. '\n')
    print(string.format('\nV20H FIM golpes=%d dizzy_apos=%s\n', hits, tostring(dizzy_at)))
    manager.machine:exit()
  end
  if frame > 15000 then print('V20H TIMEOUT\n'); manager.machine:exit() end
end)
print('V20H sonda do HUD V20 iniciada tag=' .. TAG .. '\n')
