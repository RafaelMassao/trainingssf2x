-- V22 PROBE 51 - TINTA DA PARTE CHEIA COM O TILE NOVO.
-- Com 0xF270 a barra era listrada; com 0xF264 ficou solida, mas a linha de
-- paleta 0 (que antes era vermelho) agora cai em branco, porque o tile novo usa
-- outro pen.  Varre %d6 (move.l #V21_ATTR_M,%d6 = 26 7C 00 00 00 00) e fotografa
-- com o medidor em 22/34, medindo a cor dominante da regiao cheia e a altura
-- real pintada.  A janela (0x2E 7C 00 00 00 07) aparece na mesma foto.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p51'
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
local mat, lat = nil, nil
for p = 0x380000, 0x390000, 2 do
  local w = prog:read_u16(p)
  if not mat and w == 0x267C and prog:read_u16(p + 2) == 0 and prog:read_u16(p + 4) == 0 then mat = p + 4 end
  if not lat and w == 0x2E7C and prog:read_u16(p + 2) == 0 and prog:read_u16(p + 4) == 0x0007 then lat = p + 4 end
end
say(string.format('P51 move.l #ATTR_M,%%d6 em %s | #ATTR_L,%%d7 em %s\n',
    mat and string.format('%06X', mat) or 'NAO', lat and string.format('%06X', lat) or 'NAO'))
local CAND = { 0x0000, 0x0001, 0x0002, 0x0003, 0x0004, 0x0005, 0x0006, 0x0007,
               0x0008, 0x000a, 0x000b, 0x000c }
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
    say(string.format('P51 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  prog:write_u8(0xff88ad, 22)
  prog:write_u8(0xff88ab, 90)
  local t = frame - tfight
  if t < 40 then return end
  if lote == 0 then lote = 1; return end
  local v = CAND[lote]
  if not v then say('P51 FIM\n'); manager.machine:exit() end
  if mat then poke16(mat, v) end
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02d', lote) .. '.png')
  say(string.format('P51 lote=%d attr_m=%04X\n', lote, v))
  lote = lote + 1
  if frame > 9000 then say('P51 TIMEOUT\n'); manager.machine:exit() end
end)
say('P51 inicio\n')
