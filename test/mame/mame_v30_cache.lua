-- Sonda 99 (V30) - o que gh_v30_scan escolheu de verdade?
-- Dumpa, em dois momentos da luta viva: (a) os 6 pares (caneta-2)<<8|linha da
-- cache 0xFF7928, (b) as 32 linhas x 16 canetas da paleta de objeto em 0x900000,
-- (c) os registros das duas barras (tile + atributo) e (d) os campos do jogo.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'pc2'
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
say('PC2 chip recarregado\n')

local frame = 0
local tfight = nil
local METER = 0xFF88AD
local vals = {2, 8, 14, 20, 26, 32}

local function dump_paleta(rot)
  say('PC2 ' .. rot .. ' PALETA\n')
  for l = 0, 31 do
    local s = string.format('%02X', l)
    for p = 0, 15 do
      s = s .. string.format(' %04X', prog:read_u16(0x900000 + l * 32 + p * 2))
    end
    say(s .. '\n')
  end
end

local function dump_cache(rot)
  say('PC2 ' .. rot .. ' CACHE ')
  for k = 0, 5 do
    local w = prog:read_u16(0xFF7928 + k * 2)
    local pen = math.floor(w / 256)
    say(string.format('%d:%04X(p%X,L%02X) ', k, w, pen + 2, w % 256))
  end
  say(string.format('cnt=%d ok=%d lcol=%04X\n', prog:read_u8(0xFF7935),
      prog:read_u8(0xFF7934), prog:read_u16(0xFF7936)))
end

local function dump_barras(rot)
  say('PC2 ' .. rot .. ' REGISTROS ')
  local s = {}
  for a = 0x700000, 0x70bFF8, 8 do
    local y = prog:read_u16(a + 2)
    if y == 0x0040 or y == 0x004C then
      s[#s + 1] = string.format('%04X/%04X', prog:read_u16(a + 4), prog:read_u16(a + 6))
    end
  end
  say(table.concat(s, ' ') .. '\n')
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then manager.machine.ioport.ports[':IN2'].fields['Coin 1']:set_value(1) end
  if frame == 1104 then manager.machine.ioport.ports[':IN2'].fields['Coin 1']:clear_value() end
  if frame == 1120 then manager.machine.ioport.ports[':IN2'].fields['Coin 1']:set_value(1) end
  if frame == 1124 then manager.machine.ioport.ports[':IN2'].fields['Coin 1']:clear_value() end
  if frame == 1160 then manager.machine.ioport.ports[':IN2'].fields['1 Player Start']:set_value(1) end
  if frame == 1168 then manager.machine.ioport.ports[':IN2'].fields['1 Player Start']:clear_value() end
  if frame == 1240 then manager.machine.ioport.ports[':IN2'].fields['2 Players Start']:set_value(1) end
  if frame == 1248 then manager.machine.ioport.ports[':IN2'].fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    say(string.format('PC2 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  -- forca o medidor em todo quadro (a sombra copia no mesmo VBlank)
  if t >= 60 and t <= 200 then
    local idx = math.floor((t - 60) / 24)
    if idx > 5 then idx = 5 end
    prog:write_u8(METER, vals[idx + 1])
    prog:write_u16(0xFF88AB, 90)
    prog:write_u16(0xFF88AE, 90)
  end
  if t == 70 or t == 190 then
    local rot = 'T' .. t
    dump_cache(rot)
    dump_barras(rot)
    say(string.format('PC2 %s med_sombra=%d janela=%d\n', rot, prog:read_u8(0xFF301C), prog:read_u8(0xFF301D)))
  end
  if t == 190 then dump_paleta('T190') end
  if t == 190 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    say('PC2 FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('PC2 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('PC2 inicio\n')
