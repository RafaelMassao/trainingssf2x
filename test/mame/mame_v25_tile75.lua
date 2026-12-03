-- V25 PROBE 75 - CAÇA AO AZULEJO REALMENTE SOLIDO, sem tocar em nada do resto.
-- Lição das sondas 73/74: attr com BIT 12 LIGADO = translucencia (o tile bate
-- com o palco e nunca sai a cor pura), entao a medicao de "100% de uma cor" estava
-- errada.  Aqui os 42 registros da tabela do painel viram uma GRADE OPACA
-- (attr 0x00a1, sem bit 12) na linha 0x0A1 pintada de magenta puro.  Celula com
-- ~100% de magenta EXATO = azulejo solido de verdade.  Varremos 0xF240..0xF269
-- (a vizinhanca do "1" 0xF264, da tarja 0xF270 e da "florzinha" 0xF244).
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p75'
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
  if prog:read_u16(p) == 0xe058 and prog:read_u16(p + 2) == 0x0038 then UNDER = p; break end
end
say(string.format('P75 UNDER=%s\n', UNDER and string.format('%06X', UNDER) or 'NAO'))
if not UNDER then manager.machine:exit() return end

-- linha 0x0A1 opaca: caneta 0 = magenta, todas as outras = magenta tambem
for pen = 0, 15 do prog:write_u16(0x900000 + (0x0a1 * 16 + pen) * 2, 0x0F0F) end
local CAND = {}
for i = 0, 41 do CAND[i + 1] = 0xf240 + i end
for i = 1, 42 do
  local e = UNDER + (i - 1) * 8
  local col, row = (i - 1) % 14, math.floor((i - 1) / 14)
  poke16(e + 0, 0xe000 + 0x40 + col * 16)
  poke16(e + 2, 0x0090 + row * 16)
  poke16(e + 4, CAND[i])
  poke16(e + 6, 0x00a1)
end
say('P75 grade montada (attr opaco 0x00A1)\n')
for i = 1, 42, 14 do
  local s = {}
  for j = i, math.min(i + 13, 42) do s[#s + 1] = string.format('%04X', CAND[j]) end
  say('P75 linha ' .. math.floor((i - 1) / 14) .. ': ' .. table.concat(s, ' ') .. '\n')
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
    say(string.format('P75 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 150 then
    for pen = 0, 15 do prog:write_u16(0x900000 + (0x0a1 * 16 + pen) * 2, 0x0F0F) end
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-grade-opaca.png')
    say('P75 foto tirada\n')
    say(string.format('P75 linha 0x0A1 pen0=%04X pen7=%04X\n',
        prog:read_u16(0x900000 + 0x0a1 * 32), prog:read_u16(0x900000 + 0x0a1 * 32 + 14)))
    say('P75 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P75 TIMEOUT\n'); manager.machine:exit() end
end)
say('P75 inicio\n')
