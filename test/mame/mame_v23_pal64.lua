-- V23 PROBE 64 - DUMP COMPLETO DA PALETA + GRADE DE CONFIRMACAO.
-- Motivo: o zoom do build V22 mostra que o REDUCE dos letras vem das proprias
-- canetas do glifo (contorno pen7 branco, miolo canetas quentes da linha 0x008),
-- e a tarja 0xF270 e xadrez em pitch de 32 px (deixa o palco vazar nas emendas).
-- Este probe:
--  (1) despeja as 512 linhas x 16 canetas da CPS-B lidas em 0x900000 no meio da
--      luta, marca em Lua as linhas UNIFORMES: claras (todas >= 170) e escuras
--      (todas <= 60);
--  (2) monta grade 5x2 com o glifo 'A' (0x8041) nas 5 linhas claras mais claras e
--      o azulejo solido 0xF244 nas 5 linhas escuras, e fotografa.  A foto confirma
--      se o glifo sai 100% branco (sem miolo vermelho) com aquela linha.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p64'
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
  if prog:read_u16(p) == 0xF270 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
say(string.format('P64 UNDER=%06X\n', UNDER or 0))

local function rgb(w)
  local b = math.floor(w / 256) % 16
  local g = math.floor(w / 16) % 16
  local r = w % 16
  return r * 17, g * 17, b * 17
end
local claras, escuras = {}, {}
local function dumppal()
for row = 0, 511 do
  local s = string.format('PAL %03X:', row)
  local minlum, maxlum = 99999, -1
  local allclear, alldark = true, true
  for pen = 0, 15 do
    local w = prog:read_u16(0x900000 + (row * 16 + pen) * 2)
    local r, g, b = rgb(w)
    local lum = r + g + b
    s = s .. string.format(' %d,%d,%d', r, g, b)
    if lum < minlum then minlum = lum end
    if lum > maxlum then maxlum = lum end
    if lum < 510 then allclear = false end
    if lum > 90 then alldark = false end
  end
  say(s .. '\n')
  if allclear then claras[#claras + 1] = { row = row, min = minlum } end
  if alldark then escuras[#escuras + 1] = { row = row, max = maxlum } end
end
say(string.format('P64 linhas_claras_uniformes=%d linhas_escuras_uniformes=%d\n', #claras, #escuras))
local function fmt(list, n)
  local s = {}
  for i = 1, math.min(#list, n) do s[#s + 1] = string.format('%03X', list[i].row) end
  return table.concat(s, ' ')
end
say('CLARAS ' .. fmt(claras, 12) .. '\n')
say('ESCURAS ' .. fmt(escuras, 12) .. '\n')
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
local SX = { 40, 76, 112, 148, 184 }
local GRID = {}
local function build_grid()
  for i = 1, 5 do
    local c = claras[i]
    GRID[i] = { tile = 0x8041, row = c and c.row or 0x008 }
  end
  for i = 1, 5 do
    local e = escuras[i]
    GRID[5 + i] = { tile = 0xF244, row = e and e.row or 0x109 }
  end
end

local function setgrid()
  build_grid()
  for i = 1, 10 do
    local g = GRID[i]
    poke16(UNDER + (i - 1) * 8 + 0, 0xE000 + 64 + SX[((i - 1) % 5) + 1])
    poke16(UNDER + (i - 1) * 8 + 2, (i - 1) < 5 and 0x00C0 or 0x00D8)
    poke16(UNDER + (i - 1) * 8 + 4, g.tile)
    poke16(UNDER + (i - 1) * 8 + 6, 0x9000 + g.row)
  end
  say('P64 grade ' .. table.concat((function()
        local t = {}
        for i = 1, 10 do t[#t + 1] = string.format('%04X@%03X', GRID[i].tile, GRID[i].row) end
        return t
      end)(), ' ') .. '\n')
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-grade.png')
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
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P64 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 120 then
    dumppal()
    setgrid()
    say('P64 FIM\n')
    manager.machine:exit()
  end
end)
say('P64 inicio\n')
