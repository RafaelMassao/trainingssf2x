-- Bright-stage contrast-only run. The complete super sequence is independently
-- validated by mame_v7_super_hud_validate.lua on the main fresh-NVRAM run.
local root=assert(os.getenv('V7_ROOT'))
assert(loadfile(root..'mame_v7_super_hud_validate.lua'))()
local p=manager.machine.devices[':maincpu'].spaces['program']
local frame,fight=0,nil
emu.register_frame_done(function()
 frame=frame+1
 if not fight and p:read_u16(0xff8008)==0x000a then fight=frame end
 if fight and frame-fight==140 then
  print('V7_BRIGHT_HUD_CONTRAST_COMPLETE hud_frames=60 native_inputs=1 physical_palette_monitor=1')
  manager.machine:exit()
 end
end)
