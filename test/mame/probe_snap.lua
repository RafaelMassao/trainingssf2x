-- Testa se manager.machine.screens[':screen']:snapshot() produz imagem utilisavel
-- com -video none.  Poka o chip, espera o estado 0x0006 e tira duas fotos.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/'
local LOG = assert(io.open(OUT .. 'snapt.log', 'w'))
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
say('screen=' .. tostring(scr) .. ' rows=' .. tostring(scr and scr.height))
local n, shots = 0, 0
emu.register_frame_done(function()
  n = n + 1
  if n == 3600 or n == 3620 then
    local ok, err = pcall(function()
      scr:snapshot(OUT .. 'snapt-' .. n .. '.png')
    end)
    say('snapshot ' .. n .. ' ok=' .. tostring(ok) .. ' err=' .. tostring(err))
    shots = shots + 1
  end
  if n == 3600 then
    prog:write_u8(0xff7f06, 1)          -- HUD ligado
    prog:write_u8(0xff3002, 1)          -- forca estado do ghost (gravando)
  end
  if n > 3700 then manager.machine:exit() end
end)
