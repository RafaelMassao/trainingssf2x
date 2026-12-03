-- V19  MEDIDOR DE SLOW DOWN (kit Windows)
--
-- O fps de VBlank do emulador quase nunca cai; o que cai e o numero de TICKS que
-- o motor do jogo consegue processar por quadro.  Este script mede isso com o
-- relogio do round (0xFF8DCE, o mesmo endereco que o script do Pof usa): quantos
-- quadros de video o jogo gasta para decrementar 1 segundo de partida.
--    ate 24  = velocidade cheia  (1 tick por VBlank)
--    25-27   = slow down          (o motor perdeu ~1 tick em 5)
--
-- Uso: MEDIR_SLOWDOWN.bat.  Faca suas fichas (2 toques rapidos = GRAVANDO, 1
-- toque = TOCA) e observe a linha mudar de estado.  O script carrega a ROM10 em
-- 0x380000 (mesmo truque do v18i_loader.lua, porque o soquete 10 nao existe no
-- romset oficial do MAME) e depois SO LE memoria: nao escreve em ROM, nao escreve
-- RAM de jogo, nao simula botao.

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']

local function poke16(addr, value)
  prog:write_direct_u16(addr, value)
  if opcodes then opcodes:write_direct_u16(addr, value) end
end

-- 1) carrega a ROM10 (identico ao v18i_loader.lua) --------------------------
local chip = 'chips/ssf2xjdi_training.10'
local fh = io.open(chip, 'rb')
if fh then
  local raw = fh:read('*a')
  fh:close()
  if #raw == 524288 then
    for i = 1, #raw, 2 do
      poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
    end
    print(string.format('V19VEL ROM10 carregada bytes=%d endereco=0x380000 hook_rom3=0x%04x\n',
        #raw, prog:read_direct_u16(0x782a0)))
  else
    print('V19VEL ROM10 com tamanho inesperado: ' .. #raw .. '\n')
  end
else
  print('V19VEL nao encontrou chips/ssf2xjdi_training.10 (rode a partir da pasta do kit)\n')
end

-- 2) medidor ----------------------------------------------------------------
local TM = 0xff8dce
local GH_STATE, GH_LEN, GH_POS = 0xff3002, 0xff3006, 0xff3008

local frame, last_tm, last_tm_frame, samples = 0, nil, 0, {}

emu.register_frame_done(function()
  frame = frame + 1

  local tm = prog:read_u8(TM)
  if last_tm ~= nil and tm ~= last_tm then
    local per = frame - last_tm_frame
    if per > 0 and per < 400 then samples[#samples + 1] = per end
    last_tm_frame = frame
  end
  last_tm = tm

  if frame % 120 == 0 then
    local n = #samples
    local tot, cnt = 0, 0
    for i = math.max(1, n - 8), n do tot = tot + samples[i]; cnt = cnt + 1 end
    local mean = cnt > 0 and tot / cnt or 0
    local st = prog:read_u8(GH_STATE)
    local nome = ({ 'PARADO  ', 'GRAVANDO', 'TOCANDO ' })[st + 1] or '?'
    local veredito
    if mean <= 0 then
      veredito = 'aguardando o relogio do round andar'
    elseif mean <= 24.0 then
      veredito = 'VELOCIDADE CHEIA (sem slow down)'
    elseif mean <= 25.0 then
      veredito = 'levemente abaixo da cheia'
    else
      veredito = 'SLOW DOWN (motor perdendo tick)'
    end
    print(string.format('V19VEL t=%ds ghost=%s VBlank/seg=%.2f record:len=%d pos=%d -> %s\n',
        frame // 60, nome, mean, prog:read_u16(GH_LEN), prog:read_u16(GH_POS), veredito))
    samples = {}
  end
end)

print('V19VEL iniciado: 22,5 = velocidade cheia; 26 = slow down. Ctrl+C no console para sair.\n')
