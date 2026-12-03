-- V19  MEDIDOR DE VELOCIDADE DO MOTOR (para o MAME do Windows)
-- O fps de VBlank quase nunca cai; o que cai e o numero de ticks que o jogo
-- consegue processar por quadro.  Este script mede isso com o relogio do round
-- (0xFF8DCE, o mesmo endereco do script do Pof): quantos quadros de video o
-- jogo gasta para decrementar 1 segundo de partida.
--   ~22,5  = velocidade cheia (o jogo esta rodando 1 tick por VBlank)
--   ~26    = motor 19% mais lento (o tal slow down)
-- Como usar: rode com -autoboot_script ferramentas\v19_velocidade.lua e faca
-- suas fichas para gravar/tocar o ghost.  A cada 2 segundos sai uma linha.
-- Nao escreve nada na ROM nem na RAM: so le.  Ctrl+C no console para parar.

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local TM = 0xff8dce
local GH = { STATE = 0xff3002, LEN = 0xff3006, POS = 0xff3008 }

local frame, last_tm, last_tm_frame = 0, nil, 0
local samples, phase_last, phase_frame = {}, nil, 0

local function fmt(x) return string.format('%5.2f', x) end

emu.register_frame_done(function()
  frame = frame + 1
  local tm = p:read_u8(TM)
  if last_tm ~= nil and tm ~= last_tm then
    local per = frame - last_tm_frame
    if per > 0 and per < 400 then samples[#samples + 1] = per end
    last_tm_frame = frame
  end
  last_tm = tm

  local st = p:read_u8(GH.STATE)
  if st ~= phase_last then
    phase_last = st
    phase_frame = frame
  end

  if frame % 120 == 0 then
    -- media movel dos ultimos decrementos
    local n = #samples
    local lo = math.max(1, n - 8)
    local tot, cnt = 0, 0
    for i = lo, n do tot = tot + samples[i]; cnt = cnt + 1 end
    local mean = cnt > 0 and tot / cnt or 0
    local nome = ({ 'PARADO', 'GRAVANDO', 'TOCANDO' })[st + 1] or '?'
    local len = p:read_u16(GH.LEN)
    local pos = p:read_u16(GH.POS)
    local veredito
    if mean <= 0 then veredito = 'aguardando o relogio andar...'
    elseif mean <= 24.0 then veredito = 'VELOCIDADE CHEIA'
    elseif mean <= 25.0 then veredito = 'levemente abaixo (24-25)'
    else veredito = 'SLOW DOWN (acima de 25)' end
    print(string.format('V19VEL f=%d ghost=%-8s VBlank/seg=%s  record:len=%d pos=%d  -> %s\n',
        frame, nome, fmt(mean), len, pos, veredito))
    samples = {}
  end
end)

print('V19VEL iniciado. 22,5 = velocidade cheia; 26 = slow down. Ghost em 0xFF3002.\n')
