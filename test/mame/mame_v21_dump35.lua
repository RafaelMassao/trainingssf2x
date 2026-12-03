-- PROBE 35: despe todo o espaco de programa 0..0x3FFFFF para busca offline.
local CHIP = (os.getenv('V20_CHIP') or
  '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local f = io.open(OUT .. 'p35.bin', 'wb')
local buf = {}
for a = 0, 0x3ffffe, 2 do
  local v = prog:read_u16(a)
  buf[#buf + 1] = string.char(v // 256, v % 256)
  if #buf >= 4096 then f:write(table.concat(buf)); buf = {} end
end
if #buf then f:write(table.concat(buf)) end
f:close()
print('P35 dump ok')
