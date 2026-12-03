-- PROBE 34: despe o codigo da maquina de stun para desmontar fora do MAME.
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
local faixas = { {0x0007f000, 0x0007f200}, {0x0007ee00, 0x0007f000}, {0x00089b00, 0x00089d00} }
local f = io.open(OUT .. 'p34.bin', 'wb')
for _, r in ipairs(faixas) do
  for a = r[1], r[2] - 1, 2 do
    f:write(string.char(prog:read_u16(a) // 256, prog:read_u16(a) % 256))
  end
end
f:close()
print('P34 dump ok', #raw)
