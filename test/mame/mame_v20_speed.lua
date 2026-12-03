-- V20 SPEED: mede o custo real do HUD/barras/ghost no motor.
--
-- Metodologia idêntica ao medidor do kit V19 (ferramentas/v19_medidor_slowdown.lua):
-- o fps de VBlank do emulador não cai; o que cai é o número de TICKS que o jogo
-- processa por quadro.  Medimos quantos quadros de vídeo o jogo gasta para o relógio
-- do round (0xFF8DCE) decrementar 1 segundo.
--     ate 24  = velocidade cheia
--     25-27   = slow down
-- Referência da V19: 22,6 VBlanks/decremento.
--
-- Diferença para o medidor do kit: aqui as fases são automáticas (ficha dupla =
-- GRAVANDO, ficha simples = TOCANDO/PARA) e o relógio é recolocado em 60 s no início
-- de cada fase para caber tudo dentro do round.  Fora isso só escreve no relógio.
local OUT = (os.getenv('V20_OUT') or
    '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/')
local TAG = (os.getenv('V20_TAG') or 'v20speed')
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
print('V20S ROM10 pokeada (' .. #raw .. ' bytes)\n')

local function r8(a) return prog:read_u8(a) end
local function r16(a) return prog:read_u16(a) end
local function w8(a, v) prog:write_u8(a, v) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']

local TM = 0xff8dce
local frame, tfight = 0, nil
local phase = 'boot'
local last_tm, last_frame = nil, 0
local S = {}                                    -- fase -> lista de deltas

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function setphase(nome, f)
  at(f, function()
    phase = nome
    last_tm = nil
    w8(TM, 0x60)                                -- volta o relogio a 60 s
    print(string.format('V20S fase %s no frame %d (gh=%d hud=%d len=%d)\n',
        nome, frame, r8(0xff3002), r8(0xff7f06), r16(0xff3006)))
  end)
end
local function coinat(f)
  at(f, function() coin:set_value(1) end)
  at(f + 4, function() coin:clear_value() end)
end

-- atrair o jogo: fichas + start
at(600, function() coin:set_value(1) end);  at(604, function() coin:clear_value() end)
at(620, function() coin:set_value(1) end);  at(624, function() coin:clear_value() end)
at(700, function() s1:set_value(1) end);    at(708, function() s1:clear_value() end)
at(760, function() s2:set_value(1) end);    at(768, function() s2:clear_value() end)

-- fases (relativas ao inicio da luta, resolvidas no corpo do frame)
local function fase(f0, nome, acoes)
  for _, a in ipairs(acoes) do a(f0 + a[1]) end
end

emu.register_frame_done(function()
  frame = frame + 1
  while #Q > 0 and Q[1].f <= frame do
    local e = table.remove(Q, 1)
    local ok, err = pcall(e.fn)
    if not ok then print('V20S ERRO ' .. tostring(err) .. '\n') end
  end
  if not tfight and r16(0xff8008) == 0x000a then
    tfight = frame
    w8(0xff7f04, 0)                             -- STUN normal
    w8(0xff7f06, 1)                             -- HUD BOXER ligado (pior caso)
    print('V20S LUTA no frame ' .. tfight .. '\n')
    local f0 = tfight
    setphase('vivo', f0 + 60)
    -- grava: dois toques rapidos de ficha
    coinat(f0 + 120); coinat(f0 + 132)
    setphase('gravando', f0 + 150)
    -- para de gravar e toca: um toque
    coinat(f0 + 900)
    setphase('tocando', f0 + 940)
    -- para a tocada
    coinat(f0 + 1700)
    setphase('parado', f0 + 1740)
    at(f0 + 2400, function()
      print('V20S FIM\n')
      local chaves = {}
      for k in pairs(S) do chaves[#chaves + 1] = k end
      table.sort(chaves)
      for _, k in ipairs(chaves) do
        local v, soma, mn, mx = S[k], 0, 9999, 0
        for _, x in ipairs(v) do soma = soma + x; mn = math.min(mn, x); mx = math.max(mx, x) end
        print(string.format('V20S %-9s n=%2d media=%5.2f min=%d max=%d\n',
            k, #v, soma / math.max(1, #v), mn, mx))
      end
      manager.machine:exit()
    end)
  end
  if not tfight then return end

  -- amostra do custo: decremento do relogio do round
  local tm = r8(TM)
  if last_tm ~= nil and tm ~= last_tm and tm < last_tm then
    local d = frame - last_frame
    if d > 4 and d < 200 then
      S[phase] = S[phase] or {}
      table.insert(S[phase], d)
      print(string.format('V20S %s tm=%d delta=%d gh=%d len=%d pos=%d\n',
          phase, tm, d, r8(0xff3002), r16(0xff3006), r16(0xff3008)))
    end
    last_frame = frame
  elseif last_tm == nil then
    last_frame = frame
  end
  last_tm = tm
end)
