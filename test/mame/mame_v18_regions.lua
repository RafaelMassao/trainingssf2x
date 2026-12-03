-- V18 levantamento 1: mapear regioes/sizes/spaces para achar work RAM legivel em bloco.
local seen = false
emu.register_frame_done(function()
  if seen then return end
  seen = true
  local m = manager.machine
  for name, reg in pairs(m.memory.regions) do
    local extra = {}
    for _, k in ipairs({ 'address', 'base_address', 'start_address', 'offset', 'width' }) do
      local ok, v = pcall(function() return reg[k] end)
      if ok and type(v) ~= 'function' and v ~= nil then extra[#extra + 1] = k .. '=' .. tostring(v) end
    end
    print(string.format('V18 REGION %-22s size=%-8d %s', name, tonumber(reg.size) or -1, table.concat(extra, ' ')))
  end
  for tag, sp in pairs(m.devices[':maincpu'].spaces) do
    print('V18 SPACE ' .. tostring(tag))
  end
  -- teste de leitura em bloco (string) em cada regiao
  for name, reg in pairs(m.memory.regions) do
    local ok, s = pcall(function() return reg:read_u8(0x0, 0x3) end)
    print(string.format('V18 BLKREAD %-20s ok=%s tipo=%s valor=%s', name, tostring(ok), type(s),
      ok and string.format('%s', tostring(s):gsub('.', function(c) return string.format('%02X', c:byte()) end)) or '-'))
  end
  manager.machine:exit()
end)
