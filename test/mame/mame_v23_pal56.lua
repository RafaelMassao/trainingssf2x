-- V23 PROBE 56 - BARRA FEITA COM GLIFO DA FONTE (bloco solidO), NAO DO SET DA
-- UI.  Os dois tiles da folha de interface que eu vinha usando sao listrados:
-- 0xF270 e xadrez e 0xF264 e uma fileira de risquinhos (o "1111" que o usuario
-- viu).  A fonte do proprio jogo tem bloco cheio: 0x8D (usado no sublinhado do
-- aviso) e 0x8F (canto).  Patcheia o imediato do tile das barras
-- (move.w #$f264,%d2) para cada candidato e fotografa, com as duas barras
-- cheias e com a segunda metade vazia para ver trilha e preenchimento juntos.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p56'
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
local tileat, tile2at = nil, nil
for p = 0x380000, 0x390000, 2 do
  if prog:read_u16(p) == 0x343C then
    local v = prog:read_u16(p + 2)
    if v == 0xF264 and not tileat then tileat = p + 2 end
    if v == 0xF270 and not tile2at then tile2at = p + 2 end
  end
end
say(string.format('P56 tile cheio em %s | tile trilha em %s\n',
    tileat and string.format('%06X', tileat) or 'NAO', tile2at and string.format('%06X', tile2at) or 'NAO'))
local CAND = { { 0xF264, 0xF270 }, { 0x808D, 0x808D }, { 0x808F, 0x808D }, { 0x80DB, 0x80DB },
               { 0x80DC, 0x80DC }, { 0x80F0, 0x80F0 }, { 0x800C, 0x800C }, { 0x808D, 0x8020 } }
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0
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
    say(string.format('P56 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  -- medidor em 17 de 34: metade cheia, metade trilha, na mesma foto
  prog:write_u8(0xff88ad, 17)
  prog:write_u8(0xff88ab, 128)
  if t < 40 then return end
  if lote == 0 then lote = 1; return end
  local C = CAND[lote]
  if not C then say('P56 FIM\n'); manager.machine:exit() end
  if tileat then poke16(tileat, C[1]) end
  if tile2at then poke16(tile2at, C[2]) end
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P56 lote=%d cheio=%04X trilha=%04X\n', lote, C[1], C[2]))
  lote = lote + 1
  if frame > 9000 then say('P56 TIMEOUT\n'); manager.machine:exit() end
end)
say('P56 inicio\n')
