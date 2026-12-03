local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local function w(a) return p:read_u16(a) end
local ports = manager.machine.ioport.ports
local coin = ports[':IN2'].fields['Coin 1']
local f, before = 0, nil
print('V18P coin name=' .. tostring(coin and coin.name) .. ' mask=' .. (coin and string.format('%04X', coin.mask) or '?'))
emu.register_frame_done(function()
  f = f + 1
  if f == 5 then
    for _, tag in ipairs({':IN0', ':IN1', ':IN2'}) do
      local pt = ports[tag]
      local names = {}
      local i = 0
      for name, fld in pairs(pt.fields) do
        names[#names + 1] = string.format('%s=%04X', name, fld.mask)
        i = i + 1
      end
      table.sort(names)
      print('V18P ' .. tag .. ' n=' .. i .. ' ' .. table.concat(names, ' '))
    end
    before = {w(0x804000), w(0x804010), w(0x804020)}
    if coin then coin:set_value(1) end
  end
  if f == 9 then
    print(string.format('V18P coin=1 antes=%04X %04X %04X depois=%04X %04X %04X diffIN2=%04X',
      before[1], before[2], before[3], w(0x804000), w(0x804010), w(0x804020), bit.bxor(before[3], w(0x804020))))
    if coin then coin:clear_value() end
    manager.machine:exit()
  end
end)
