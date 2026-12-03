-- V24 PROBE 72 - MATRIZ azulejo x linha no PAINEL REAL. A banda do painel e
-- desenhada por 3 linhas de 12 registros + 6 registros da plaqueta; aqui cada
-- banda recebe uma combinacao diferente para saber O QUE impede de pintar:
--   A (screen y 40..55): tile 0xF130 @ 0x1109  (controle: sonda 66 pintou)
--   B (screen y 56..71): tile 0xF130 @ 0x11a3  (como ficou o build)
--   C (screen y 72..87): tile 0xF244 @ 0x11a3  (isola o azulejo)
--   D (plaqueta):        tile 0xF3CC @ 0x11a3  (outro azulejo solido)
-- Se A pinta e B nao, a culpa e a LINHA >= 0x100; se C pinta, a culpa e o tile.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p72'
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
for p = 0x380000, 0x38ffff, 2 do
  if prog:read_u16(p) == 0xe058 and prog:read_u16(p + 2) == 0x0038
     and prog:read_u16(p + 4) == 0xf130 and prog:read_u16(p + 6) == 0x11a3 then
    UNDER = p; break
  end
end
say(string.format('P72 UNDER=%s\n', UNDER and string.format('%06X', UNDER) or 'NAO'))
if not UNDER then manager.machine:exit() return end

local bands = {
  { 0, 12, 0xf130, 0x1109 },   -- A
  { 12, 12, 0xf130, 0x11a3 },  -- B
  { 24, 12, 0xf244, 0x11a3 },  -- C
  { 36, 6, 0xf3cc, 0x11a3 },   -- D
}
for _, b in ipairs(bands) do
  for i = 0, b[2] - 1 do
    local e = UNDER + (b[1] + i) * 8
    poke16(e + 4, b[3])
    poke16(e + 6, b[4])
  end
end
say('P72 bandas reconfiguradas\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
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
    say(string.format('P72 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  if t == 150 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-bandas.png')
    say('P72 foto tirada\n')
    local scr = manager.machine.screens[':screen']
    say(string.format('P72 linhas 109=%04X 1a3=%04X 1a0=%04X 0a3=%04X 1ff=%04X\n',
        prog:read_u16(0x900000 + 0x109 * 32), prog:read_u16(0x900000 + 0x1a3 * 32),
        prog:read_u16(0x900000 + 0x1a0 * 32), prog:read_u16(0x900000 + 0x0a3 * 32),
        prog:read_u16(0x900000 + 0x1ff * 32)))
    say('P72 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P72 TIMEOUT\n'); manager.machine:exit() end
end)
say('P72 inicio\n')
