-- Diagnóstico de boot da V10: não escreve nada, só observa.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('V10_OUT') or (ROOT .. 'reversal_impl/qa/v10/')
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2'].fields
local frame, releases = 0, {}
local function pulse(name, n)
  local k = in2[name]; k:set_value(1)
  releases[#releases + 1] = { k = k, at = frame + (n or 5) }
end
local function snap(t)
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'boot-' .. t .. '.png') end)
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame % 200 == 0 then
    print(string.format('BOOT frame=%d global=%04X p1st=%02X p2st=%02X hook=%d magic=%04X mode=%d ',
      frame, p:read_u16(0xff8008), p:read_u8(0xff8451), p:read_u8(0xff8851),
      p:read_u16(0xff7af0), p:read_u16(0xff795e), p:read_u8(0xff7950)))
  end
  if frame == 900 or frame == 1800 or frame == 2600 then snap('f' .. frame) end
  if frame == 1000 or frame == 1040 then pulse('Coin 1', 6) end
  if frame == 1080 then pulse('1 Player Start', 6) end
  if frame == 1200 then pulse('2 Players Start', 6) end
  if frame > 4000 then print('BOOT_DONE'); manager.machine:exit() end
end)
