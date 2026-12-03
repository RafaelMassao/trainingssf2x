-- V23 PROBE 67 - MATRIZ azulejo x linha de paleta, para fechar as cores.
-- Confirmado na sonda 66: 0xF244 SO PARECE solido (32% na linha 0x109); os
-- azulejos que dao 100% de cobertura com o attr da casa (0x_109) sao 0xF130 e
-- 0xF3CC.  Falta saber que COR cada linha entrega para esses azulejos e para os
-- glifos da fonte (0x8041 'A' e 0x8054 'T'), porque a reclamacao do usuario e o
-- miolo vermelho das letras: na linha 8 o contorno e pen7 (255,255,255) mas o
-- miolo usa canetas quentes.  Cada lote mede 10 celdas 16x16 e o offline junta
-- com o dump das 16 canetas daquelas linhas -> da para escolher linha do painel
-- (preto), do recheio (amarelo/ciano) e do texto (TODAS as canetas do glifo
-- claras), sem escrever paleta nenhuma.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p67'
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
for p = 0x380000, 0x388000, 2 do
  if prog:read_u16(p) == 0xF244 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
say(string.format('P67 UNDER=%06X\n', UNDER or 0))

local ROWS1 = { 0x000, 0x001, 0x006, 0x007, 0x008, 0x00A, 0x00C, 0x00E, 0x00F, 0x019 }
local ROWS2 = { 0x01A, 0x020, 0x021, 0x024, 0x025, 0x015, 0x009, 0x002, 0x00B, 0x010 }
local LOTS = {
  { tile = 0xF130, rows = ROWS1 },
  { tile = 0xF130, rows = ROWS2 },
  { tile = 0x8041, rows = ROWS1 },
  { tile = 0x8054, rows = ROWS2 },
}
local SX = { 40, 76, 112, 148, 184 }

local function dump_rows(rows, tag)
  for _, row in ipairs(rows) do
    local s = string.format('PENS %s %03X:', tag, row)
    for pen = 0, 15 do
      local v = prog:read_u16(0x900000 + (row * 16 + pen) * 2)
      local r = v % 16
      local g = math.floor(v / 16) % 16
      local b = math.floor(v / 256) % 16
      s = s .. string.format(' %d,%d,%d', r * 17, g * 17, b * 17)
    end
    say(s .. '\n')
  end
end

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
    prog:write_u8(0xff88ad, 28)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P67 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 28)
  prog:write_u8(0xff88ab, 90)
  if t < 90 then return end
  if lote == 0 then lote = 1; return end
  local L = LOTS[lote]
  if not L then
    say('P67 FIM\n'); manager.machine:exit()
  end
  dump_rows(L.rows, string.format('L%d', lote))
  for i = 1, 10 do
    poke16(UNDER + (i - 1) * 8 + 0, 0xE000 + 64 + SX[((i - 1) % 5) + 1])
    poke16(UNDER + (i - 1) * 8 + 2, (i - 1) < 5 and 0x00C0 or 0x00D8)
    poke16(UNDER + (i - 1) * 8 + 4, L.tile)
    poke16(UNDER + (i - 1) * 8 + 6, 0x1000 + L.rows[i])
  end
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. string.format('-%02d.png', lote))
  say(string.format('P67 lote=%d tile=%04X rows=%s\n', lote, L.tile,
      table.concat((function() local s = {} for i = 1, 10 do s[#s + 1] = string.format('%03X', L.rows[i]) end; return s end)(), ' ')))
  lote = lote + 1
  if frame > 20000 then say('P67 TIMEOUT\n'); manager.machine:exit() end
end)
say('P67 inicio\n')
