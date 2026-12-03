local m = manager.machine
print('register_pre existe?', tostring(emu.register_pre), 'register_post?', tostring(emu.register_post))
local n, frames = 0, 0
local byrange = {}
local ok = pcall(function()
  emu.register_pre(function()
    n = n + 1
    local ok2, pc = pcall(function() return m.debug end)
  end)
end)
print('registrar pre ok?', ok)
emu.register_frame_done(function()
  frames = frames + 1
  if frames == 10 then
    print(string.format('10 quadros: %d instrucoes (%.1f por quadro)', n, n / frames))
    manager.machine:exit()
  end
end)
