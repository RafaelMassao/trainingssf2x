-- V20 PROBE 18 - varredura NUMERICA de tiles para as barras de stun
--
-- Motivo: a sonda 14 olhou folha de contato e concluiu que 0xBF/0xC0 eram
-- solidos; na V20 o 0xBF da pagina da fonte desenhou '?' e o da pagina 0
-- desenhou um icone colorido.  Aqui cada tile e medido no pixel: preencho os 10
-- registros do underlay (a tabela viva em 0x381CA0, copiada pelo HUD todo
-- quadro) com um lote de 10 codigos, tiro um snapshot e calculo media e
-- desvio-padro de cada bloco de 16x16.  Solido = desvio-padro ~0; claro = media
-- alta; escuro = media baixa; transparente = fica a cor da caixa do HUD.
--
-- Nao depende de ler a lista de objetos (a janela 0x700000 e so de escrita).
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/')
local TAG = (os.getenv('V20_TAG') or 'ts')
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
say('TS CHIP ' .. CHIP .. ' ' .. #raw .. ' bytes\n')

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = prog:read_u16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

-- Lotes: pagina 0 (sem 0x8000) e pagina da fonte (com 0x8000), attr 0x000D
-- (o mesmo das etiquetas) e tambem attr 0x0000 e 0x1109 para o codigo vencedor.
local LOTES = {
  { codes = { 0x003d, 0x001e, 0x0026, 0x0032, 0x0072, 0x0075, 0x0076, 0x0079,
              0x007a, 0x007d }, attr = 0x000d, nome = 'claroD' },
  { codes = { 0x0021, 0x0042, 0x002a, 0x0011, 0x0015, 0x0016, 0x001a, 0x0031,
              0x003a, 0x007e }, attr = 0x000d, nome = 'escuroD' },
  { codes = { 0x003d, 0x001e, 0x0026, 0x0032, 0x0072, 0x0075, 0x0076, 0x0079,
              0x007a, 0x007d }, attr = 0x1109, nome = 'claro9' },
  { codes = { 0x0021, 0x0042, 0x002a, 0x0011, 0x0015, 0x0016, 0x001a, 0x0031,
              0x003a, 0x007e }, attr = 0x1109, nome = 'escuro9' },
}
local frame, tfight = 0, nil
local shot = 0
for b = 1, #LOTES do
  at(4200 + b * 30, function()
    local L = LOTES[b]
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (88 + i * 32))
      poke16(TAB + i * 8 + 2, 64)
      poke16(TAB + i * 8 + 4, L.codes[i + 1])
      poke16(TAB + i * 8 + 6, L.attr)
    end
    local s = string.format('TS lote=%s attr=%04X codes=', L.nome, L.attr)
    for i = 1, 10 do s = s .. string.format(' %04X', L.codes[i]) end
    say(s .. '\n')
    local nome = string.format('%s-%02d', L.nome, b)
    at(frame + 20, function()
      manager.machine.screens[':screen']:snapshot(OUT .. 'ts/' .. nome .. '.png')
      say('TS shot ' .. nome .. '\n')
    end)
  end)
end
at(4200 + (#LOTES + 2) * 30, function()
  restaurar(); say('TS FIM\n'); manager.machine:exit()
end)

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1)
    say(string.format('TS LUTA frame=%d\n', frame))
  end
  if frame > 9000 then restaurar(); say('TS TIMEOUT\n'); manager.machine:exit() end
end)
say('TS inicio lotes=' .. #LOTES .. '\n')
