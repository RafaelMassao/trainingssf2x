-- V23 PROBE 59 - ACHAR UM AZULEJO REALMENTE SOLIDO PARA A TARJA E PARA AS BARRAS.
-- Sintoma relatado: (1) texto com tom avermelhado -> a tarja atras das etiquetas
-- e 0xF270, que e xadrez: metade dos pixels e o palco quente aparecendo;
-- (2) barra cheia parece fileira de "1" -> o tile de preenchimento tambem e
-- listrado na horizontal.
-- Este probe troca, em RAM e sem rebuild: os 10 registros da tabela
-- fast_hud_underlay_v7 (azulejo + atributo), o imediato do azulejo cheio e o do
-- azulejo vazio dentro das barras, todos para o mesmo candidato T.  A analise
-- offline mede a fraccao de pixels de UMA cor so na tarja e na banda cheia:
-- azulejo xadrez fica em ~50%, solido passa de 90%.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p59'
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
local UNDER = 0x381c8a
local fillat, trailat = nil, nil
for p = 0x380000, 0x390000, 2 do
  if prog:read_u16(p) == 0x343C then
    local v = prog:read_u16(p + 2)
    if v == 0xF264 and not fillat then fillat = p + 2 end
    if v == 0xF270 and not trailat then trailat = p + 2 end
  end
end
say(string.format('P59 tabela %06X | cheio em %s | vazio em %s\n', UNDER,
    fillat and string.format('%06X', fillat) or 'NAO',
    trailat and string.format('%06X', trailat) or 'NAO'))
local CAND = { 0xF264, 0xF270, 0xF25C, 0xF258, 0xF260, 0xF268, 0xF26C, 0xF274, 0xF278,
               0xF27C, 0xF280, 0xF284, 0xF240, 0xF244, 0xF248, 0xF24C, 0xF250, 0xF254 }
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0
local function setall(t)
  for i = 0, 9 do poke16(UNDER + i * 8 + 4, t); poke16(UNDER + i * 8 + 6, 0x0002) end
  if fillat then poke16(fillat, t) end
  if trailat then poke16(trailat, t) end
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
    say(string.format('P59 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 22)
  prog:write_u8(0xff88ab, 90)
  if t < 40 then return end
  if lote == 0 then lote = 1; return end
  local T = CAND[lote]
  if not T then say('P59 FIM\n'); manager.machine:exit() end
  setall(T)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P59 lote=%d tile=%04X\n', lote, T))
  lote = lote + 1
  if frame > 9000 then say('P59 TIMEOUT\n'); manager.machine:exit() end
end)
say('P59 inicio\n')
