-- V21 PROBE 24 - glifos FINOS (pagina da fonte, 8x8) x paletas.
--
-- Motivo da rodada: na V20 as barras usaram 0xF25C (quadrado 16x16) com a paleta
-- escura da caixa -> duas tarjas pretas de 128x32 atravessando o centro da tela,
-- cobrindo os lutadores, e o rotulo 'ST'/'CN' saiu preto-sobre-preto.  O teste
-- aqui e o contrario: procurar na propriua fonte da ROM um traco horizontal de 8
-- px (hifen/igual/underscore) e varrer as paletas para achar a cor do enchimento.
--
-- Metodo: a tabela de underlay viva em 0x381CA0 (10 registros de 8 bytes) e
-- copiada lista de objetos pelo HUD todo quadro, entao basta pokar aqui para o
-- pixel aparecer - sem rebuild.  Cada lote tira uma foto.  A analise compara com
-- o fundo (baseline) e mede extensao vertical (espessura) e cor dos pixels de tinta.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'g24')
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
say('G24 chip ' .. #raw .. ' bytes\n')

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = prog:read_u16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1HK = 0x800000, 0x800000 -- (nao usado; mantido so por simetria com as outras sondas)

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end);  at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end);  at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);    at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);    at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

-- Lote A: tracos horizontais possiveis na pagina da fonte (codigo = ASCII | 0x8000).
local H = {
  0x802d, 0x805f, 0x803d, 0x807c, 0x802e, 0x80b0, 0x80b1, 0x80b2, 0x8022, 0x8027,
}
-- Lote B: solidos conhecidos (para comparar a espessura do que temos hoje).
local S = { 0x80bf, 0x80c0, 0x80c1, 0x80c2, 0x80a9, 0x80aa, 0x80ab, 0x80ac, 0x80ad, 0x80ae }
-- Lote C: varredura de paleta com o traco de 8 px (codigo posto depois, quando soubermos).
local ATTRS = { 0x0000, 0x0001, 0x0002, 0x0003, 0x0004, 0x0005, 0x0006, 0x0007,
                0x0008, 0x0009, 0x000a, 0x000b, 0x000c, 0x000d, 0x000e, 0x000f,
                0x1000, 0x1100, 0x1109, 0x2109 }

-- x/y definitivos do teste: faixa do HUD (screen 48..64) comeca em obj x=64+24,
-- y obj = 64 (screen 48) e 72 (screen 56).  8 px de passo entre candidatos.
local function lote(nome, codes, attr, yobj, pitch)
  return function()
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (64 + 24 + i * pitch))
      poke16(TAB + i * 8 + 2, yobj)
      poke16(TAB + i * 8 + 4, codes[i + 1])
      poke16(TAB + i * 8 + 6, attr)
    end
    local s = string.format('LOTE %s attr=%04X y=%d pitch=%d codes=', nome, attr, yobj, pitch)
    for i = 1, 10 do s = s .. string.format(' %04X', codes[i]) end
    say(s .. '\n')
    at(frame + 20, function()
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
      say('SHOT ' .. nome .. '\n')
    end)
  end
end

local frame, tfight = 0, nil
local b = 0
local function passo()
  b = b + 1
  at(frame + 60 + b * 40, lote('A', H, 0x000d, 64, 8))
  at(frame + 60 + b * 40 + 40, lote('B', S, 0x000d, 64, 16))
  -- varredura de paleta em duas metades, com o mesmo codigo (hifen) e passo 8
  local half = {}
  for i = 1, 10 do half[i] = 0x802d end
  at(frame + 60 + b * 40 + 80,  function()
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (64 + 24 + i * 8))
      poke16(TAB + i * 8 + 2, 64)
      poke16(TAB + i * 8 + 4, half[i + 1])
      poke16(TAB + i * 8 + 6, ATTRS[i + 1])
    end
    say('LOTE C1 attrs=' .. table.concat((function() local t = {} for i = 1, 10 do t[i] = string.format('%04X', ATTRS[i]) end return t end)(), ' ') .. '\n')
  end)
  at(frame + 60 + b * 40 + 100, function()
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-C1.png')
    say('SHOT C1\n')
  end)
  at(frame + 60 + b * 40 + 120, function()
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (64 + 24 + i * 8))
      poke16(TAB + i * 8 + 2, 64)
      poke16(TAB + i * 8 + 4, half[i + 1])
      poke16(TAB + i * 8 + 6, ATTRS[i + 11])
    end
    say('LOTE C2 attrs=' .. table.concat((function() local t = {} for i = 11, 20 do t[i - 10] = string.format('%04X', ATTRS[i]) end return t end)(), ' ') .. '\n')
  end)
  at(frame + 60 + b * 40 + 140, function()
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-C2.png')
    say('SHOT C2\n')
  end)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1)          -- HUD ligado: as barras ficam na faixa do painel
    prog:write_u8(0xff7f04, 1)          -- STUN NUNCA
    prog:write_u8(0xff84ad, 0)
    say(string.format('G24 LUTA frame=%d\n', frame))
    at(frame + 120, passo)
    at(frame + 1200, function() restaurar(); say('G24 FIM\n'); manager.machine:exit() end)
  end
  if frame > 9000 then restaurar(); say('G24 TIMEOUT\n'); manager.machine:exit() end
end)
say('G24 inicio\n')
