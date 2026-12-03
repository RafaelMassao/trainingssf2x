-- Sonda de API: descobrir como medir ciclos/ tempo emulado nesta build.
local cpu = manager.machine.devices[':maincpu']
local m = manager.machine
print('--- cpu.state (chaves) ---')
for k, v in pairs(cpu.state) do print('  state', k, tostring(v)) end
local tenta = {
  { 'cpu:total_cycles()',     function() return cpu:total_cycles() end },
  { 'cpu.cycles',             function() return cpu.cycles end },
  { 'cpu.total_cycles',       function() return cpu.total_cycles end },
  { 'cpu.clock',              function() return cpu.clock end },
  { 'm.total_cycles',         function() return m.total_cycles end },
  { 'm.time_attained',        function() return m.time_attained end },
  { 'm.current_time',         function() return m.current_time end },
  { 'm.total_time',           function() return m.total_time end },
  { 'm.time',                 function() return m.time end },
  { 'emu.time_attained',      function() return emu.time_attained end },
  { 'emu.total_cycles',       function() return emu.total_cycles end },
  { 'emu.attained',           function() return emu.attained end },
  { 'emu.realtime_available', function() return emu.realtime_available end },
  { 'm.primary_thread.running_emu_speed', function() return m.primary_thread and m.primary_thread.running_emu_speed end },
  { 'm.debug',                function() return m.debug end },
  { 'm.options',              function() return m.options and m.options.frontend end },
}
for _, t in ipairs(tenta) do
  local ok, v = pcall(t[2])
  print('TESTE', t[1], ok, tostring(v), (type(v) == 'table' and 'table' or ''))
end
if m.current_time then
  local ct = m.current_time
  local ok, s = pcall(function() return ct.as_attoseconds end)
  print('current_time.as_attoseconds', ok, tostring(s), ct.attoseconds, ct.marks, ct.seconds)
end
emu.register_frame_done(function()
  if emu.frame == 30 then
    local ok, ct = pcall(function() return m.current_time end)
    print('t30 current_time ok=' .. tostring(ok), tostring(ct))
    manager.machine:exit()
  end
end)
