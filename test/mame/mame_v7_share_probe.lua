-- API inspection only, never write GPU, palettes or gameplay RAM.
local shares=manager.machine.memory.shares
for tag,share in pairs(shares)do
 if tag:find('objram')then
  print('PHYSICAL_SHARE '..tag..' bytes='..tostring(share.size)..' width='..tostring(share.bitwidth))
  local ok,value=pcall(function()return share:read_u16(0)end)
  print('PHYSICAL_SHARE_READ '..tostring(ok)..' '..tostring(value))
 end
end
emu.register_frame_done(function()manager.machine:exit()end)
