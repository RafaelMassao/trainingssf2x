-- V21 PROBE 25 - glifos FINOS e paletas, estilo plano (sem agendamento aninhado).
--
-- Contexto: na V20 as barras de stun usaram o quadrado 16x16 (0xF25C) com a
-- paleta escura da caixa, virando duas tarjas pretas de 128x32 no meio da tela,
-- e o rotulo saiu com a mesma paleta (preto sobre preto).  O pedido agora e:
--HUD so para o P1 (golpes especiais) e as duas barras de stun so para o P2,
-- finas e na cor certa.
--
-- Esta sonda nao precisa de rebuild: escreve na tabela de underlay viva
-- (0x381CA0, 10 registros de 8 bytes, copiados lista de objetos pelo HUD a cada
-- quadro) e fotografa.  A analise mede em cada caixa: fraction de tinta,
-- extensao vertical (espessura) e RGB medio.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'g25')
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

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = prog:read_u16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local inp = manager.machine.memory.regions['maincpu']  -- nao usado; ports abaixo

-- Candidatos: tracos da pagina da fonte (codigo = ASCII | 0x8000), glifos de 8x8.
local H = { 0x802d, 0x805f, 0x803d, 0x807c, 0x802e, 0x8022, 0x8027, 0x802f, 0x803a, 0x803b }
-- Comparacao: os solidos de 16x16 que a V20 usou (para ver a diferenca de altura).
local S = { 0x80bf, 0x80c0, 0x80c1, 0x80c2, 0x80b0, 0x80b1, 0x80b2, 0xf25c, 0x80a9, 0x80aa }
-- Varredura de paleta: as 16 paletas de sprite possiveis no atributo (bits 0..3)
-- mais a mesa da caixa; sempre com o hifen de 8 px.
local AT = { 0x0000, 0x0001, 0x0002, 0x0003, 0x0004, 0x0005, 0x0006, 0x0007,
             0x0008, 0x0009, 0x000a, 0x000b, 0x000c, 0x000d, 0x000e, 0x000f,
             0x100d, 0x110d, 0x200d, 0x300d }

local LOTES = {
  { nome = 'A', codes = H, attr = 0x000d, pitch = 8,  y = 64 },
  { nome = 'B', codes = S, attr = 0x000d, pitch = 16, y = 64 },
  { nome = 'C', codes = H, attr = 0x000d, pitch = 8,  y = 64 },  -- sobrescrito por paletas
  { nome = 'D', codes = H, attr = 0x000d, pitch = 8,  y = 64 },
}

local function pinta(L)
  for i = 0, 9 do
    poke16(TAB + i * 8 + 0, 0xe000 + (64 + 40 + i * L.pitch))
    poke16(TAB + i * 8 + 2, L.y)
    poke16(TAB + i * 8 + 4, L.codes[i + 1])
    local a = L.attr
    if L.nome == 'C' then a = AT[i + 1] end
    if L.nome == 'D' then a = AT[i + 11] end
    poke16(TAB + i * 8 + 6, a)
  end
  local s = 'LOTE ' .. L.nome .. ' '
  for i = 1, 10 do
    local a = L.attr
    if L.nome == 'C' then a = AT[i] end
    if L.nome == 'D' then a = AT[i + 10] end
    s = s .. string.format('%04X/%04X ', L.codes[i], a)
  end
  say(s .. '\n')
end

local frame, tfight, base = 0, nil, nil
local foto = 0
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
  if frame == 1250 then
    prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1)      -- HUD do Boxer ligado (linha de referncia)
    prog:write_u8(0xff7f04, 0)      -- stun NORMAL aqui: queremos ver o teto real
    say(string.format('G25 LUTA frame=%d\n', tfight))
  end
  if tfight and frame == tfight + 200 then restaurar(); say('G25 BASE limpa\n') end
  if tfight and frame == tfight + 220 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-base.png'); say('G25 shot base\n')
  end
  for k = 1, #LOTES do
    if tfight and frame == tfight + 300 + (k - 1) * 60 then pinta(LOTES[k]) end
    if tfight and frame == tfight + 320 + (k - 1) * 60 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. LOTES[k].nome .. '.png')
      say('G25 shot ' .. LOTES[k].nome .. '\n')
    end
  end
  if tfight and frame == tfight + 560 then restaurar(); say('G25 FIM\n'); manager.machine:exit() end
  if frame > 9000 then restaurar(); say('G25 TIMEOUT\n'); manager.machine:exit() end
end)
say('G25 inicio\n')
