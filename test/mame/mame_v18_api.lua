-- V18 levantamento 2: introspectar a API de memoria do MAME 0.264 (leitura em bloco?)
local done = false
local function keys(t)
  local out = {}
  if type(t) ~= 'table' then return '<' .. type(t) .. '>' end
  for k, v in pairs(t) do out[#out + 1] = tostring(k) .. ':' .. type(v) end
  table.sort(out)
  return table.concat(out, ' ')
end
local function meta_keys(o)
  local mt = getmetatable(o)
  if not mt then return '<sem metatable>' end
  local parts = {}
  for _, field in ipairs({ '__index', '__newindex', '__call' }) do
    if mt[field] then parts[#parts + 1] = field .. '={' .. keys(mt[field]) .. '}' end
  end
  if #parts == 0 then parts[1] = 'mt={' .. keys(mt) .. '}' end
  return table.concat(parts, ' ')
end
emu.register_frame_done(function()
  if done then return end
  done = true
  local m = manager.machine
  print('V18B memory keys: ' .. keys(m.memory))
  print('V18B memory meta: ' .. meta_keys(m.memory))
  local reg = m.memory.regions[':maincpu']
  print('V18B region meta: ' .. meta_keys(reg))
  local sp = m.devices[':maincpu'].spaces['program']
  print('V18B space meta: ' .. meta_keys(sp))
  local ok, r = pcall(function() return reg:read_u32(0x0, 0x10) end)
  print('V18B read_u32(0,0x10) ok=' .. tostring(ok) .. ' tipo=' .. type(r) .. ' v=' .. tostring(r))
  local ok2, r2 = pcall(function() return sp:read_u16(0xff8000, 0xff8010) end)
  print('V18B space read_u16(a,b) ok=' .. tostring(ok2) .. ' tipo=' .. type(r2) .. ' v=' .. tostring(r2))
  local ok3, mb = pcall(function() return m.memory.bytes end)
  print('V18B memory.bytes ok=' .. tostring(ok3) .. ' tipo=' .. type(mb))
  if mb then
    print('V18B bytes meta: ' .. meta_keys(mb))
    local oka, a = pcall(function() return mb[':maincpu'] end)
    print('V18B bytes[:maincpu] ok=' .. tostring(oka) .. ' tipo=' .. type(a) .. (a and (' meta=' .. meta_keys(a)) or ''))
    local okz, z = pcall(function() return m.memory.regions[':maincpu'].zone end)
    print('V18B reg.zone ok=' .. tostring(okz) .. ' tipo=' .. type(z) .. ' val=' .. tostring(z))
  end
  local oks, snaps = pcall(function() return m.memory.snapshots end)
  print('V18B memory.snapshots ok=' .. tostring(oks) .. ' tipo=' .. type(snaps) .. (snaps and (' meta=' .. meta_keys(snaps)) or ''))
  local okd, dbg = pcall(function() return m.debug end)
  print('V18B machine.debug ok=' .. tostring(okd) .. ' tipo=' .. type(dbg) .. (dbg and (' meta=' .. meta_keys(dbg)) or ''))
  manager.machine:exit()
end)
