-- V18 levantamento 3: mapa das portas de input (bits do P2), tempo de maquina,
-- ciclos da CPU e custo de leitura em bloco via Lua.
local done = false
local m = manager.machine
local cpu = m.devices[':maincpu']
local p = cpu.spaces['program']

local function try(desc, f)
  local ok, r = pcall(f)
  print('V18C ' .. desc .. ' -> ok=' .. tostring(ok) .. ' tipo=' .. type(r) .. ' val=' .. tostring(r))
  return ok, r
end

local function clk()
  local ok, t = pcall(function() return os.clock() end)
  if ok and type(t) == 'number' then return t, 'os.clock' end
  ok, t = pcall(function() return emu.timestamp() end)
  if ok and type(t) == 'number' then return t / 1000000, 'emu.timestamp' end
  ok, t = pcall(function() return os.time() end)
  return t, 'os.time'
end

local function sweep(tag)
  local port = m.ioport.ports[tag]
  if not port then print('V18C PORT ' .. tag .. ' NAO EXISTE') return end
  local base = port:read()
  print(string.format('V18C PORT %s width=%d base=%04X', tag, port.width or -1, base))
  local list = {}
  for fname, fld in pairs(port.fields) do list[#list + 1] = { n = fname, f = fld } end
  table.sort(list, function(a, b) return a.n < b.n end)
  for _, it in ipairs(list) do
    local mask = select(2, try('mask', function() return it.f.mask end))
    local ok, v = pcall(function()
      it.f:set_value(1)
      local x = port:read()
      it.f:clear_value()
      return x
    end)
    if ok then
      print(string.format('V18C   %-18s pressed=%04X diff=%04X mask=%s', it.n, v, base - v,
        tostring(mask)))
    else
      print('V18C   ' .. it.n .. ' FALHOU')
    end
  end
end

emu.register_frame_done(function()
  if done then return end
  done = true
  local names = {}
  for name in pairs(m.ioport.ports) do names[#names + 1] = name end
  table.sort(names)
  print('V18C portas: ' .. table.concat(names, ' '))
  for _, tag in ipairs(names) do sweep(tag) end
  print('V18C ===== TEMPO / CICLOS =====')
  try('machine.time', function() return m.time end)
  try('time:as_seconds()', function() return m.time:as_seconds() end)
  try('time.seconds', function() return m.time.seconds end)
  try('cpu.total_cycles', function() return cpu.total_cycles end)
  try('cpu:total_cycles()', function() return cpu:total_cycles() end)
  try('cpu.cycles', function() return cpu.cycles end)
  try('cpu.state', function() return cpu.state end)
  try('cpu.program_counter', function() return cpu.program_counter end)
  try('machine.speed_factor', function() return m.speed_factor end)
  try('machine.throttle_mode', function() return m.throttle_mode end)
  print('V18C ===== CUSTO DE LEITURA (36KB) =====')
  local t0, kind = clk()
  local acc = 0
  for i = 0, 36 * 1024 - 2, 2 do acc = acc + p:read_u16(0xff7000 + i) end
  local t1 = clk()
  print(string.format('V18C palavras: %.4f s (%s) -> %.3f us/word acc=%d', t1 - t0, kind,
    (t1 - t0) * 1e6 / 18432, acc))
  local t2 = clk()
  local acc2 = 0
  for i = 0, 36 * 1024 - 4, 4 do acc2 = acc2 + p:read_u32(0xff7000 + i) end
  local t3 = clk()
  print(string.format('V18C longs: %.4f s -> %.3f us/long acc=%d', t3 - t2, (t3 - t2) * 1e6 / 9216, acc2))
  manager.machine:exit()
end)
