-- V26 PROBE 79 - teste definitivo do azulejo novo DENTRO da barra da V22.
-- A V22 desenha: recheio = tile 0xF264 com attr 0x0000 (medidor) e 0x0007
-- (cronometro); trilha = 0xF270 com attr 0x0009 (medido na tabela viva, sonda 78).
-- Aqui trocamos o IEDIATADO do tile para 0xE7A4 (o azulejo da barra de vida) e
-- deixamos o medidor com o attr da V22 (0x0000) e o cronometro com o attr nativo
-- da propria barra de vida (0x000C): a foto compara as duas cores num so round.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO/chips/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p79'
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
say('P79 chip V22 recarregado\n')

-- movem/imediato: move.w #$imm,%dN  -> opcode 0x303C + N*0x0100
local TILE_C = 0x343C
local sites = {}
for p = 0x380000, 0x38ffff, 2 do
  if prog:read_u16(p) == TILE_C then
    local imm = prog:read_u16(p + 2)
    if imm == 0xf264 or imm == 0xf270 then
      sites[#sites + 1] = { p, imm }
      say(string.format('P79 site tile %06X imm=%04X\n', p, imm))
    end
  end
end
-- imediatos de attr na vizinhanca do site do recheio
if #sites > 0 then
  local base = sites[1][1]
  say('P79 --- imediatos move.w #imm,dN proximos (base %06X) ---\n', base)
  for p = base - 0x60, base + 0x60, 2 do
    local op = prog:read_u16(p)
    if op % 0x0100 == 0x003C and op >= 0x303C and op <= 0x3E3C then
      say(string.format('P79   %06X op=%04X imm=%04X\n', p, op, prog:read_u16(p + 2)))
    end
  end
end
local function patch(old, new)
  local n = 0
  for _, s in ipairs(sites) do
    if s[2] == old then poke16(s[1] + 2, new); n = n + 1 end
  end
  say(string.format('P79 tile %04X -> %04X em %d sites\n', old, new, n))
end
-- trocar o recheio e o attr do cronometro (0x0007 -> 0x000C, o da barra de vida)
patch(0xf264, 0xe7a4)
for p = 0x380000, 0x38ffff, 2 do
  local op = prog:read_u16(p)
  if op % 0x0100 == 0x003C and op >= 0x303C and op <= 0x3E3C then
    if prog:read_u16(p + 2) == 0x0007 then
      poke16(p + 2, 0x000c)
      say(string.format('P79 attr 0007 -> 000C em %06X\n', p))
    end
  end
end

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
    say(string.format('P79 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)   -- medidor: metade
  prog:write_u8(0xff88ab, 60)   -- cronometro: metade
  if t == 40 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-barras.png')
    say('P79 foto barras\n')
  end
  if t == 42 then
    for i = 0, 12 do
      local a = 0x709368 + (69 + i) * 8
      say(string.format('P79 medidor i=%2d sx=%4d sy=%4d w2=%04X w3=%04X\n', i,
          (prog:read_u16(a) % 0x200) - 64, (prog:read_u16(a + 2) % 0x200) - 16,
          prog:read_u16(a + 4), prog:read_u16(a + 6)))
    end
    for i = 0, 12 do
      local a = 0x709368 + (81 + i) * 8
      say(string.format('P79 cronom  i=%2d sx=%4d sy=%4d w2=%04X w3=%04X\n', i,
          (prog:read_u16(a) % 0x200) - 64, (prog:read_u16(a + 2) % 0x200) - 16,
          prog:read_u16(a + 4), prog:read_u16(a + 6)))
    end
    say('P79 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P79 TIMEOUT\n'); manager.machine:exit() end
end)
say('P79 inicio\n')
