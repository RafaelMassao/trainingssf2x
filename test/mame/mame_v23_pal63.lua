-- V23 PROBE 63 - CAÇAR UM AZULEJO REALMENTE SOLIDO NO ESPACO DE OBJETOS.
-- Descoberta que explica a reclamacao: o tile 0xF264 que a V22 usava como recheio
-- da barra e, na verdade, o GLIFO DO NUMERO "1" (o zoom mostra 1-1-1-1 com serifa
-- vermelha).  O 0xF270 da tarja e um xadrez (metade palco).  Ou seja: nenhum dos
-- dois e barra.
-- Este probe monta uma grade 5x2 com 10 candidatos por lote na parte de baixo da
-- tela (chao do palco, sem sprites por cima), todos com attr 0x9109 = linha de
-- paleta 0x109, cujas 16 canetas sao TODAS (17,17,17) - medido na sonda 54.  Assim
-- pixel (17,17,17) = azulejo opaco e qualquer outra cor = transparencia.  O
-- offline mede a fracao solida por LINHA de 16x16, o que tambem revela azulejos
-- solidos so em algumas linhas (sublinhado, traco de "-") uteis para barra fina.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p63'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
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
local UNDER = nil
for p = 0x380000, 0x388000, 2 do
  if prog:read_u16(p) == 0xF270 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
say(string.format('P63 UNDER=%06X leitura=%04X/%04X\n', UNDER or 0,
    prog:read_u16(UNDER or 0), prog:read_u16((UNDER or 0) + 2)))

local CAND = {}
local function add(t) CAND[#CAND + 1] = t end
-- glifos de traco/block da fonte
for _, t in ipairs({ 0x802D, 0x803D, 0x805F, 0x807C, 0x80A5, 0x80B0, 0x80DB, 0x80DC,
                     0x80DD, 0x80DE, 0x80DF, 0x80F0, 0x80FE, 0x80FF, 0x80B1, 0x80B2 }) do add(t) end
-- varredura grossa do espaço de objetos
for t = 0x0000, 0xEFFF, 0x0200 do add(t) end
for t = 0xF000, 0xF1FF, 0x0010 do add(t) end
for t = 0xF200, 0xF3FF, 0x0004 do add(t) end
for t = 0xF400, 0xFFFF, 0x0040 do add(t) end
say(string.format('P63 candidatos: %d\n', #CAND))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0
local SX = { 40, 76, 112, 148, 184 }

local function setgrid()
  for i = 0, 9 do
    local T = CAND[(lote - 1) * 10 + i + 1]
    if T then
      poke16(UNDER + i * 8 + 0, 0xE000 + 64 + SX[(i % 5) + 1])
      poke16(UNDER + i * 8 + 2, i < 5 and 0x00C0 or 0x00D8)
      poke16(UNDER + i * 8 + 4, T)
      poke16(UNDER + i * 8 + 6, 0x9109)
    end
  end
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P63 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  if t < 60 then return end
  if lote == 0 then lote = 1; return end
  if (lote - 1) * 10 >= #CAND then say('P63 FIM\n'); manager.machine:exit() end
  setgrid()
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  local s = {}
  for i = 0, 9 do
    local T = CAND[(lote - 1) * 10 + i + 1]
    s[#s + 1] = T and string.format('%04X', T) or '-'
  end
  say(string.format('P63 lote=%d tiles=%s\n', lote, table.concat(s, ' ')))
  lote = lote + 1
  if frame > 30000 then say('P63 TIMEOUT\n'); manager.machine:exit() end
end)
say('P63 inicio\n')
