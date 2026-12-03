-- V22 PROBE - QA do HUD com a agenda ANCORADA NO INICIO DA LUTA.
--
-- A sonda anterior (mame_v20_hud.lua) agendava as fotos por quadro ABSOLUTO
-- (at(off)) mas ligava/desligava o HUD por quadro RELATIVO (if t == off, com
-- t = frame - tfight).  Como tfight ~ 3450..4450, as fases C e D foram fotografadas
-- com o HUD ainda LIGADO: o rotulo "sem HUD" nunca foi medido de verdade.
-- Aqui tudo e agendado em at(fight + off) depois de detectar a luta, entao cada foto
-- esta no estado que o nome dela diz.
--
-- Cada foto vem com o estado do MESMO quadro no mesmo log (GH_STATE, HUD_ON,
-- GH_BANNER, GH_LEN, GH_POS) e e acompanhada de uma rajada de 8..16 quadros seguidos:
-- assim da para medir se o aviso pisca em algum quadro.
local OUT = (os.getenv('V20_OUT') or
    '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/')
local TAG = (os.getenv('V20_TAG') or 'v22')
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function print(...)
  local t = {}
  for i = 1, select('#', ...) do t[i] = tostring(select(i, ...)) end
  local linha = table.concat(t, ' ')
  LOG:write(linha); LOG:flush()
  io.write(linha)
end

local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V22 ROM10 pokeada: ' .. CHIP .. ' (' .. #raw .. ' bytes)\n')

local function r8(a) return prog:read_u8(a) end
local function r16(a) return prog:read_u16(a) end
local function w8(a, v) prog:write_u8(a, v) end
local function w16(a, v) prog:write_u16(a, v) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local HK = ports[':IN1'].fields['P1 Button 6']

local HUD, MODE = 0xff7f06, 0xff7f04
local ST, FLAGS, BANNER, LEN, POS, SEQ =
    0xff3002, 0xff3003, 0xff3005, 0xff3006, 0xff3008, 0xff300c
local P1M, P1L, P2M, P2L = 0xff84ad, 0xff84ab, 0xff88ad, 0xff88ab
local SM, SL = 0xff301c, 0xff301d

local frame, fight = 0, 0
local MAX, hits, connects = {}, 0, 0
local Q = {}

local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function rel(off, fn) at(fight + off, fn) end
local function snapshot(nome)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
end
-- foto + estado do MESMO quadro, no mesmo callback
local function foto(off, nome)
  rel(off, function()
    snapshot(nome)
    print(string.format('V22 foto %-22s abs=%d gh=%d hud=%d ban=%d len=%d pos=%d '
        .. 'm1=%d l1=%d m2=%d l2=%d sm=%d sl=%d\n',
        nome, frame, r8(ST), r8(HUD), r8(BANNER), r16(LEN), r16(POS),
        r8(P1M), r8(P1L), r8(P2M), r8(P2L), r8(SM), r8(SL)))
  end)
end
local function rajada(off0, n, sufixo)
  for k = 0, n - 1 do
    rel(off0 + k, function()
      local nm = sufixo .. k
      snapshot(nm)
      print(string.format('V22 quadro %-14s abs=%d gh=%d hud=%d len=%d pos=%d seq=%d '
          .. 'bnr=%d str=%d off=%d lw=%d/%d\n',
          nm, frame, r8(ST), r8(HUD), r16(LEN), r16(POS), r16(SEQ),
          r8(0xff301f), r8(0xff301b), r8(0xff301e), r16(0xff82be), r16(0xff82c0)))
    end)
  end
end
local function ficha(off)
  rel(off, function() coin:set_value(1) end)
  rel(off + 8, function() coin:clear_value() end)
end
local function duplo(off) ficha(off); ficha(off + 16) end

local function amostra(tag)
  local v = { p1m = r8(P1M), p1l = r8(P1L), p2m = r8(P2M), p2l = r8(P2L),
              sm = r8(SM), sl = r8(SL) }
  for k, x in pairs(v) do MAX[k] = math.max(MAX[k] or 0, x) end
  print(string.format('V22 %-11s abs=%d P1 m=%3d l=%3d | P2 m=%3d l=%3d | sombra '
      .. 'm=%3d l=%3d | st2=%02X mode=%d hud=%d gh=%d len=%d\n',
      tag, frame, v.p1m, v.p1l, v.p2m, v.p2l, v.sm, v.sl,
      r8(0xff8851), r8(MODE), r8(HUD), r8(ST), r16(LEN)))
end

local function bate()
  hits = hits + 1
  local p1x, p2x = r16(0xff8454), r16(0xff8854)
  local side = (p2x >= p1x) and 1 or -1
  w16(0xff8854, (p1x + side * 34) & 0xffff)
  if r8(0xff8851) == 0x0e then connects = connects + 1 end
  HK:set_value(1)
  at(frame + 8, function() HK:clear_value() end)
end

local function planejar()
  -- A) HUD ligado, STUN normal: barras vivas + baseline SEM ghost (Ax = mesma
  --    janela sem aviso, para o diff das fotos mostrar so as letras)
  amostra('A-inicio')
  foto(1200, 'A-vivo'); rajada(1210, 12, 'Ax')
  rel(1097, function() w8(P1M, 9); w8(P1L, 30); w8(P2M, 18); w8(P2L, 66) end)
  foto(1100, 'A-forcado')
  -- B) STUN = NUNCA: barras vindas da sombra
  rel(2700, function() w8(MODE, 1); amostra('B-inicio') end)
  rel(3396, function() w8(SM, 21); w8(SL, 66) end)
  foto(3398, 'B-nunca'); rajada(3400, 8, 'Bx')
  -- C) gravando SEM HUD
  rel(4000, function() w8(HUD, 0); amostra('C-hud-off') end)
  duplo(4100)
  foto(4600, 'C-gravando-sem-hud'); rajada(4610, 12, 'Cx')
  -- D) gravando COM HUD (banner + etiquetas + barras juntos)
  rel(5000, function() w8(HUD, 1); amostra('D-hud-on') end)
  foto(5300, 'D-gravando-com-hud'); rajada(5310, 16, 'Dx')
  -- E) tocando COM HUD
  ficha(6000)
  foto(6400, 'E-tocando-com-hud'); rajada(6410, 16, 'Ex')
  -- F) tocando SEM HUD
  rel(7000, function() w8(HUD, 0) end)
  foto(7300, 'F-tocando-sem-hud'); rajada(7310, 8, 'Fx')
  -- G) tocando, HUD ligado, nenhum Boxer em campo
  rel(8000, function()
    w8(HUD, 1); w8(0xff87df, 0x00); w8(0xff8bdf, 0x00)
    print('V22 sem boxer\n'); amostra('G-nobox')
  end)
  foto(8300, 'G-sem-boxer'); rajada(8310, 8, 'Gx')
  rel(8700, function()
    local chaves = {}
    for k in pairs(MAX) do chaves[#chaves + 1] = k end
    table.sort(chaves)
    local s = 'V22 MAXIMOS ' .. TAG .. ' connects=' .. connects .. ' golpes=' .. hits .. ':'
    for _, k in ipairs(chaves) do s = s .. string.format(' %s=%d', k, MAX[k]) end
    print(s .. '\n')
    manager.machine:exit()
  end)
end

emu.register_frame_done(function()
  frame = frame + 1
  while #Q > 0 and Q[1].f <= frame do
    local e = table.remove(Q, 1)
    local ok, err = pcall(e.fn)
    if not ok then print('V22 ERRO ' .. tostring(err) .. '\n') end
  end
  if fight == 0 and r16(0xff8008) == 0x000a then
    fight = frame
    w8(MODE, 0); w8(HUD, 1)
    print('V22 LUTA no frame ' .. fight .. '\n')
    planejar()
  end
  if fight == 0 then return end
  local t = frame - fight
  -- vida e relogio travados (enderecos do script do POF) para as fases C..G
  -- ainda terem round ativo
  w16(0xff8478, 0x0090); w16(0xff847a, 0x0090); w16(0xff860a, 0x0090)
  w16(0xff8878, 0x0090); w16(0xff887a, 0x0090); w16(0xff8a0a, 0x0090)
  w16(0xff8dce, 0x9928)
  for _, par in ipairs({ { P1M, 'p1m' }, { P1L, 'p1l' }, { P2M, 'p2m' },
                          { P2L, 'p2l' }, { SM, 'sm' }, { SL, 'sl' } }) do
    local v = r8(par[1])
    if v > (MAX[par[2]] or 0) then MAX[par[2]] = v end
  end
  if t >= 300 and t <= 2500 and (t - 300) % 34 == 0 then
    bate()
    if hits % 8 == 0 then amostra('A' .. hits) end
  end
  if frame > 20000 then print('V22 TIMEOUT\n'); manager.machine:exit() end
end)

-- atrair o jogo: quadro absoluto mesmo, antes da luta nao existe fight
at(1100, function() coin:set_value(1) end);  at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end);  at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);    at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);    at(1248, function() s2:clear_value() end)
at(1250, function() w8(0xff87df, 0x0a); w8(0xff8bdf, 0x0a) end)
print('V22 sonda iniciada tag=' .. TAG .. '\n')
