-- ROM10 loader only, service switch input, native GPU/palette readbacks and screenshots.
local root=os.getenv('SERVICE_ROOT')
dofile(root..'mame_avalaunch_loader.lua')
local p=manager.machine.devices[':maincpu'].spaces['program']
local ports=manager.machine.ioport.ports
local test=nil
for portname,port in pairs(ports)do
 for name,field in pairs(port.fields)do
  if name:find('Service') or name:find('Test')then print('SERVICE_FIELD '..portname..' '..name)end
  if name=='Service Mode' then test=field end
 end
end
local f=0
emu.register_frame_done(function()
 f=f+1
 if f==1100 then assert(test,'Service Mode input missing');test:set_value(1)end
 if f==1110 then test:clear_value()end
 if f==1300 or f==1500 then
  manager.machine.screens[':screen']:snapshot(root..'service-'..f..'.png')
  print(string.format('SERVICE_STATE %d %04X',f,p:read_u16(0xff8008)))
  local file=assert(io.open(root..'service-gpu-'..f..'.csv','w'));file:write('object,x,y,tile,attr\n')
  for i=0,1023 do local a=0x708000+i*8;file:write(string.format('%d,%04X,%04X,%04X,%04X\n',i,p:read_u16(a),p:read_u16(a+2),p:read_u16(a+4),p:read_u16(a+6)))end;file:close()
  local pal=assert(io.open(root..'service-palette-'..f..'.csv','w'));pal:write('group,pen,word\n')
  for group=0,191 do for pen=0,15 do pal:write(string.format('%d,%d,%04X\n',group,pen,p:read_u16(0x900000+group*32+pen*2)))end end;pal:close()
  local vram=assert(io.open(root..'service-vram-'..f..'.bin','wb'))
  for a=0x900000,0x92fffe,2 do local w=p:read_u16(a);vram:write(string.char(w>>8,w&255))end;vram:close()
 end
 if f==1550 then manager.machine:exit()end
end)
