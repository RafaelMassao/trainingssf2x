-- Sonda rapida: descobrir a API de ciclos do 68000 nesta build do MAME.
local cpu = manager.machine.devices[':maincpu']
local ok1, v1 = pcall(function() return cpu.total_cycles end)
local ok2, v2 = pcall(function() return cpu.clock end)
local ok3, v3 = pcall(function() return cpu.type end)
local ok4, v4 = pcall(function() return manager.machine.time_attained end)
local ok5, v5 = pcall(function() return cpu.cycle_period end)
print('total_cycles', ok1, v1)
print('clock', ok2, v2)
print('type', ok3, v3)
print('time_attained', ok4, v5 == nil and manager.machine.total_time or v5)
print('cycle_period', ok5, v5)
print('machine.total_time', tostring(manager.machine.total_time))
local n = 0
emu.register_frame_done(function()
  n = n + 1
  if n <= 6 then
    local c = cpu.total_cycles
    print(string.format('quadro %d total_cycles=%d', n, c))
  end
  if n == 40 then
    local c = cpu.total_cycles
    print(string.format('fim: total_cycles=%d, ciclos por quadro ~ %d', c, math.floor(c / n)))
    manager.machine:exit()
  end
end)
