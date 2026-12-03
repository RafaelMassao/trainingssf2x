-- V20 PROBE 17 - a ROM nova ao menos sobe?  fotos em 2000/3500/5000 + estados
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/')
local TAG = (os.getenv('V20_TAG') or 'boot')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush(); io.write(s) end
local function r8(a) return prog:read_u8(a) end
local function r16(a) return prog:read_u16(a) end
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
if os.getenv('V20_POKE') then
  local fh = io.open(os.getenv('V20_POKE'), 'rb')
  local raw = fh:read('*a'); fh:close()
  for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
  say('V20B poke ' .. tostring(os.getenv('V20_POKE')) .. ' bytes=' .. #raw .. '\n')
end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local frame = 0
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
  if frame % 250 == 0 then
    say(string.format('V20B t=%d global=%04X chars=%02X/%02X hud=%d mode=%d\n',
        frame, r16(0xff8008), r8(0xff87df), r8(0xff8bdf), r8(0xff7f06), r8(0xff7f04)))
  end
  if frame == 2000 or frame == 3500 or frame == 5000 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. frame .. '.png')
  end
  if frame == 6000 then say('V20B FIM\n'); LOG:close(); manager.machine:exit() end
end)
say('V20B inicio\n')
