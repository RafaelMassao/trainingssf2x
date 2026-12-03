-- Prova visual: as caixas continuam desenhadas na t1 (TSWEEP)?
-- Forca HIT_ON=1 e HUD_ON=0 TODO quadro (para nenhuma parte do cinto poder
-- limpar a flag) e fotografia nos quadros em que o soco forte esta ativo.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'bx'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_t1.bin'
local CAM = OUT .. TAG
os.execute('mkdir -p ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local scr = manager.machine.screens[':screen']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN, STATE, PREV = 0xff7f06, 0xff7f37, 0xff7f07, 0xff8008, 0xff7f19
local frame, tfight, n = 0, nil, 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n') end
  if not tfight then return end
  n = n + 1
  prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 1)   -- forcado todo quadro
  if n % 24 == 0 then F0['P1 Strong Punch']:set_value(1) end
  if n % 24 == 5 then F0['P1 Strong Punch']:clear_value() end
  if n % 24 == 8 then F0['P1 Medium Punch']:set_value(1) end
  if n % 24 == 13 then F0['P1 Medium Punch']:clear_value() end
  if n % 6 == 3 and n < 400 and n > 60 then
    scr:snapshot(CAM .. '/k' .. string.format('%03d', n) .. '.png')
    if n % 48 == 3 then
      say(TAG .. ' n=' .. n .. ' HIT=' .. prog:read_u8(HIT_ON) .. ' MENU=' .. prog:read_u8(MENU_OPEN) ..
          ' PREV=' .. prog:read_u8(PREV) .. ' PLOW=' .. prog:read_u16(0xff7fb8) ..
          ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    end
  end
  if n >= 400 then
    local h = prog:read_u8(HIT_ON)
    say(TAG .. ' FIM n=' .. n .. ' HIT_ao_sair=' .. h .. ' MENU=' .. prog:read_u8(MENU_OPEN) .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
