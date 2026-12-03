-- V20 SPEED 2: custo real do HUD/barras/ghost no motor, ancorado na luta.
--
-- Metodologia do medidor do kit V19 (ferramentas/v19_medidor_slowdown.lua): o fps de
-- VBlank do emulador nao cai; o que cai e o numero de TICKS que o jogo processa por
-- quadro.  Medimos quantos quadros de video o jogo gasta para o relogio do round
-- (0xFF8DCE, byte BCD) decrementar.  O valor absoluto depende da maquina; o que vale
-- e a RAZAO entre as fases:
--     vivo (sem ghost) = base
--     gravando         = tem de dar o mesmo
--     tocando          = tem de dar o mesmo
--     parado           = volta para a base
-- O round de 99 s da ~3300 quadros, entao as quatro fases cabem sem escrever no
-- relogio (a versao anterior gravava 0x60 no relogio e perdia as amostras).
local OUT = (os.getenv('V20_OUT') or
    '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/')
local TAG = (os.getenv('V20_TAG') or 'v20speed2')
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
print('V2S ROM10 pokeada (' .. #raw .. ' bytes)\n')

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

local TM = 0xff8dce
local frame, tfight = 0, nil
local phase = 'boot'
local last_tm, last_frame = nil, 0
local S, amostras_ruins = {}, 0

local Q = {}
local fight = 0        -- declarado antes de setfase/ficha: as closures precisa
             -- m ver o local no momento em que sao compiladas
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function setfase(off, nome)
  at(fight + off, function()
    phase = nome
    print(string.format('V2S fase %-9s abs=%d rel=%d gh=%d hud=%d len=%d tm=%d\n',
        nome, frame, frame - fight, r8(0xff3002), r8(0xff7f06), r16(0xff3006), r8(TM)))
  end)
end
-- toque de ficha no padrao que a sonda do HUD usa (8 ligado, 8 desligado)
local function ficha(off)
  at(fight + off, function() coin:set_value(1) end)
  at(fight + off + 8, function() coin:clear_value() end)
end

local function sum(v) local s = 0; for _, x in ipairs(v) do s = s + x end; return s end
local function planejar()
  setfase(120, 'vivo')
  ficha(700); ficha(720)                 -- dois toques rapidos = GRAVANDO
  setfase(760, 'gravando')
  ficha(1500)                            -- um toque = TOCANDO
  setfase(1560, 'tocando')
  ficha(2300)                            -- um toque = PARA
  setfase(2360, 'parado')
  at(fight + 3000, function()
    print('V2S FIM\n')
    local base = S['vivo'] and (#S['vivo'] > 0 and sum(S['vivo']) / #S['vivo']) or nil
    for _, k in ipairs({ 'vivo', 'gravando', 'tocando', 'parado' }) do
      local v = S[k]
      if v and #v > 0 then
        local s, mn, mx = 0, 9999, 0
        for _, x in ipairs(v) do s = s + x; mn = math.min(mn, x); mx = math.max(mx, x) end
        local media = s / #v
        print(string.format('V2S %-9s n=%2d media=%6.2f min=%d max=%d razao_vs_vivo=%s\n',
            k, #v, media, mn, mx,
            base and string.format('%5.3f', media / base) or 'n/d'))
      else
        print(string.format('V2S %-9s SEM AMOSTRA\n', k))
      end
    end
    print(string.format('V2S amostras_descartadas=%d\n', amostras_ruins))
    manager.machine:exit()
  end)
end
emu.register_frame_done(function()
  frame = frame + 1
  while #Q > 0 and Q[1].f <= frame do
    local e = table.remove(Q, 1)
    local ok, err = pcall(e.fn)
    if not ok then print('V2S ERRO ' .. tostring(err) .. '\n') end
  end
  if fight == 0 and r16(0xff8008) == 0x000a then
    fight = frame
    tfight = frame
    w8(0xff7f04, 0)                       -- STUN normal
    w8(0xff7f06, 1)                       -- HUD BOXER ligado (pior caso)
    print('V2S LUTA no frame ' .. fight .. '\n')
    planejar()
  end
  if fight == 0 then return end
  local t = frame - fight
  -- vida travada para o round nao acabar por KO (nao mexemos no relogio: ele e o
  -- relogio da medicao)
  w16(0xff8478, 0x0090); w16(0xff847a, 0x0090)
  w16(0xff8878, 0x0090); w16(0xff887a, 0x0090)
  -- golpe de vez em quando, para o quadro ter sprites (mesma carga nas 4 fases)
  if t >= 100 and (t - 100) % 34 == 0 then
    local p1x, p2x = r16(0xff8454), r16(0xff8854)
    local side = (p2x >= p1x) and 1 or -1
    w16(0xff8854, (p1x + side * 34) & 0xffff)
    HK:set_value(1)
    at(frame + 8, function() HK:clear_value() end)
  end
  local tm = r8(TM)
  if last_tm ~= nil and tm ~= last_tm and tm < last_tm then
    local d = frame - last_frame
    if d > 8 and d < 120 and phase ~= 'boot' then
      S[phase] = S[phase] or {}
      table.insert(S[phase], d)
      print(string.format('V2S %-9s tm=%d delta=%d gh=%d len=%d pos=%d\n',
          phase, tm, d, r8(0xff3002), r16(0xff3006), r16(0xff3008)))
    else
      amostras_ruins = amostras_ruins + 1
    end
    last_frame = frame
  elseif last_tm == nil then
    last_frame = frame
  end
  last_tm = tm
  if frame > 12000 then print('V2S TIMEOUT\n'); manager.machine:exit() end
end)

at(1100, function() coin:set_value(1) end);  at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end);  at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);    at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);    at(1248, function() s2:clear_value() end)
at(1250, function() w8(0xff87df, 0x0a); w8(0xff8bdf, 0x0a) end)
print('V2S sonda iniciada tag=' .. TAG .. '\n')
