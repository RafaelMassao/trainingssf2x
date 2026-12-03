-- V26 PROBE 78 - prova final antes da mudanca cirurgica.
-- (1) poke o medidor/cronometro do P2 para a V22 desenhar o RECHEIO e ler na
--     tabela qual tile+attr a V22 usa hoje (valor exato para o revert).
-- (2) dump da paleta 0..255 para amarrar col -> cor real.
-- (3) faixas de teste com o tile da barra de vida (code 0xE7A4, attr nativo
--     0x000C) em varios attrs, escritas TODOS os quadros nos dois bancos, numa
--     area livre depois da overlay da V22.  Compor com uma faixa de controle
--     usando 0xF264 (o tile atual, que desenha "1").
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p78'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local CHIP = '/home/ubuntu/work/ssf2x_analysis/windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO/chips/ssf2xjdi_training.10'
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P78 chip V22 recarregado\n')

local LIFE, CTRL = 0xE7A4, 0xF264
local TESTS = {
  { LIFE, 0x000c }, { LIFE, 0x008c }, { LIFE, 0x0081 }, { LIFE, 0x0082 },
  { LIFE, 0x0009 }, { LIFE, 0x0008 }, { CTRL, 0x0081 },
}
local FREE_A, FREE_B = 0x701A00, 0x709A00

local function putword(a, v) prog:write_direct_u16(a, v); prog:write_u16(a, v) end
local function bands()
  for k, t in ipairs(TESTS) do
    local yscr = 96 + (k - 1) * 14
    for i = 0, 5 do
      for _, base in ipairs({ FREE_A, FREE_B }) do
      local e = base + ((k - 1) * 6 + i) * 8
        putword(e,     0xe000 + 112 + i * 16)
        putword(e + 2, yscr + 16)
        putword(e + 4, t[1])
        putword(e + 6, t[2])
      end
    end
  end
end

local function decwin(win, label, lo, hi)
  for i = lo, hi do
    local a = win + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2),
        prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w2 == 0xf264 or w2 == 0xf270 then
      say(string.format('P78 %s r%03d sx=%4d sy=%4d w2=%04X w3=%04X\n',
          label, i, (w0 % 0x200) - 64, (w1 % 0x200) - 16, w2, w3))
    end
  end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1500 or frame == 3500 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-boot' .. frame .. '.png') end
  if frame % 600 == 1 then say(string.format('P78 heartbeat %d 0xff8008=%04X\n', frame, prog:read_u16(0xff8008))) end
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
    say(string.format('P78 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  bands()
  if t == 30 then
    say('P78 ===== registros da V22 (recheio/trilha) =====\n')
    decwin(0x709368, 'B', 0, 300)
    decwin(0x701368, 'A', 0, 300)
  end
  if t == 32 then
    say('P78 ===== paleta 0..255 =====\n')
    for idx = 0, 255 do
      local w = prog:read_u16(0x900000 + idx * 2)
      say(string.format('P78 pal[%3d]=%04X rgb=(%d,%d,%d)\n', idx, w,
          (w % 16) * 17, ((w // 16) % 16) * 17, ((w // 256) % 16) * 17))
    end
  end
  if t == 34 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-faixas.png')
    say('P78 foto faixas\n')
    for k = 1, #TESTS do
      local yscr = 96 + (k - 1) * 14
      say(string.format('P78 faixa %d tile=%04X attr=%04X y=%d\n', k, TESTS[k][1], TESTS[k][2], yscr))
    end
    say('P78 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P78 TIMEOUT\n'); manager.machine:exit() end
end)
say('P78 inicio\n')
