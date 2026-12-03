-- Confirma que :snapshot() com -video none devolve quadros DISTINTOS durante a luta.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/'
local LOG = assert(io.open(OUT .. 'snapf.log', 'w'))
local function say(s) LOG:write(s .. '\n'); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open('/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('poke ok')
local scr = manager.machine.screens[':screen']
local n, fight = 0, 0
emu.register_frame_done(function()
  n = n + 1
  if fight == 0 and prog:read_u16(0xff8008) == 0x0006 then
    fight = n
    prog:write_u8(0xff7f06, 1)
    say('luta em ' .. n)
  end
  if fight > 0 then
    local t = n - fight
    prog:write_u16(0xff8478, 0x0090); prog:write_u16(0xff847a, 0x0090)
    prog:write_u16(0xff8878, 0x0090); prog:write_u16(0xff887a, 0x0090)
    prog:write_u16(0xff8dce, 0x9928)
    if t >= 400 and t <= 415 then
      scr:snapshot(OUT .. 'snapf-' .. t .. '.png')
      if t % 4 == 0 then
        say('t=' .. t .. ' x1=' .. string.format('%04X', prog:read_u16(0xff849e)) ..
            ' p1m=' .. prog:read_u8(0xff84ad))
      end
    end
    if t > 470 then manager.machine:exit() end
  end
  if n > 9000 then manager.machine:exit() end
end)
