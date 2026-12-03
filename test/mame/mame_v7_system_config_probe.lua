-- Native inputs/readbacks only; no palette, object or gameplay writes.
local root=os.getenv('SERVICE_ROOT')
dofile(root..'mame_avalaunch_loader.lua')
local p=manager.machine.devices[':maincpu'].spaces['program']
local ports=manager.machine.ioport.ports
local test=ports[':IN2'].fields['Service Mode']
local down=ports[':IN0'].fields['P1 Down']
local button=ports[':IN0'].fields['P1 Button 1']
local f=0
emu.register_frame_done(function()
 f=f+1
 if f==1100 then test:set_value(1)end
 if f==1110 then test:clear_value()end
 if f==1330 or f==1360 then down:set_value(1)end
 if f==1333 or f==1363 then down:clear_value()end
 if f==1390 then button:set_value(1)end
 if f==1394 then button:clear_value()end
 if f==1300 or f==1500 then
  manager.machine.screens[':screen']:snapshot(root..'system-config-'..f..'.png')
  print(string.format('SYSTEM_CONFIG_STATE %d %04X PALBASE=%04X',f,p:read_u16(0xff8008),p:read_u16(0xff8030)))
  local vram=assert(io.open(root..'system-vram-'..f..'.bin','wb'))
  for a=0x900000,0x92fffe,2 do local w=p:read_u16(a);vram:write(string.char(w>>8,w&255))end;vram:close()
 end
 if f==1550 then manager.machine:exit()end
end)
