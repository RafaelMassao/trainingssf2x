-- Biseção: ROM3 com hook real + payload V9S (antigo). Se o jogo subir,
-- o hook está correto e o problema é o código V10; senão, é o hook.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. (os.getenv('BISECT_CHIP') or 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10')
local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print(string.format('BISECT chip=%s rom3site=%04X cpu380000=%04X 382768=%04X',
  CHIP:match('[^/]+$'), p:read_direct_u16(0x782a0), p:read_u16(0x380000), p:read_u16(0x382768)))
local frame = 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 30 or frame == 120 or frame == 400 or frame == 900 or frame == 1500 or frame == 2400 then
    print(string.format('BISECT frame=%d global=%04X magic=%04X p2char=%02X p2st=%02X',
      frame, p:read_u16(0xff8008), p:read_u16(0xff795e), p:read_u8(0xff8bdf), p:read_u8(0xff8851)))
  end
  if frame == 900 then
    local in2 = manager.machine.ioport.ports[':IN2'].fields
    in2['Coin 1']:set_value(1)
    manager.machine:popmessage('')
  end
  if frame == 910 then manager.machine.ioport.ports[':IN2'].fields['Coin 1']:clear_value() end
  if frame == 950 then manager.machine.ioport.ports[':IN2'].fields['1 Player Start']:set_value(1) end
  if frame == 960 then manager.machine.ioport.ports[':IN2'].fields['1 Player Start']:clear_value() end
  if frame > 2500 then print('BISECT_DONE'); manager.machine:exit() end
end)
