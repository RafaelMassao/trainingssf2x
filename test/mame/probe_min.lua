-- Probe minimo: o script carrega? as frames avancam? o chip foi pokado?
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/shots/'
local TAG = os.getenv('V20_TAG') or 'min'
local LOG = assert(io.open(OUT .. TAG .. '.log', 'w'))
local function print(...)
  local t = {}
  for i = 1, select('#', ...) do t[i] = tostring(select(i, ...)) end
  LOG:write(table.concat(t, ' ') .. '\n'); LOG:flush()
end
print('LOADED tag=' .. TAG)
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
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
print('POKED ' .. #raw .. ' bytes; 0xff8008=' .. string.format('%04X', prog:read_u16(0xff8008)))
local n = 0
emu.register_frame_done(function()
  n = n + 1
  if n % 100 == 0 then
    print('FRAME ' .. n .. ' estado=' .. string.format('%04X', prog:read_u16(0xff8008)) ..
      ' banner=' .. string.format('%02X', prog:read_u8(0xff3005)) ..
      ' gh=' .. string.format('%02X', prog:read_u8(0xff3002)))
  end
end)
