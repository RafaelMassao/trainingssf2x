local root=assert(os.getenv('TIMING_ROOT'))
local p=manager.machine.devices[':maincpu'].spaces['program']
local saved=nil
local frame,fight=0,nil
assert(loadfile('/home/ubuntu/work/ssf2x_analysis/tools/mame_v8_charge_timing_probe.lua'))()
assert(loadfile(root..'mame_v8_palette_monitor.lua'))(root)
emu.register_frame_done(function()
 local ok,err=pcall(function()
  frame=frame+1
  if not fight and p:read_u16(0xff8008)==0xa then fight=frame end
  if not fight then return end
  local age=frame-fight
  if age==130 then
   assert(p:read_u8(0xff7f07)==1,'Menu not opened by native Start hold')
   assert(p:read_u8(0xff7f16)==1 and p:read_u8(0xff7f1c)==1,'Font palettes missing')
   saved={base=p:read_u32(0xff7f18),white=p:read_u8(0xff7f17),green=p:read_u8(0xff7f1d),backup_white={},backup_green={}}
   for i=0,15 do
    saved.backup_white[i+1]=p:read_u16(0xff7f40+i*2)&0xfff
    saved.backup_green[i+1]=p:read_u16(0xff7f60+i*2)&0xfff
   end
  end
  if age==190 then
   assert(saved,'No backup proof')
   assert(p:read_u8(0xff7f06)==0 and p:read_u8(0xff7f07)==0,'HUD/menu not disabled')
   assert(p:read_u8(0xff7f16)==0 and p:read_u8(0xff7f1c)==0,'Borrowed palettes remained active')
   for i=0,15 do
    assert((p:read_u16(saved.base+saved.white*32+i*2)&0xfff)==saved.backup_white[i+1],'White palette original RGB not restored')
    assert((p:read_u16(saved.base+saved.green*32+i*2)&0xfff)==saved.backup_green[i+1],'Green palette original RGB not restored')
   end
   local banks={manager.machine.memory.shares[':objram1'],manager.machine.memory.shares[':objram2']}
   for _,share in ipairs(banks)do
    for i=621,701 do assert((share:read_u16(i*8)|share:read_u16(i*8+2)|share:read_u16(i*8+4)|share:read_u16(i*8+6))==0,'Disabled overlay object remained')end
   end
   print('V8_HUD_OFF_WHITE_GREEN_RESTORE_PASS native_inputs=1 original_rgb_restored=1 overlay_cleared_both_banks=1')
  end
 end)
 if not ok then print('VALIDATION_FAILURE '..tostring(err));manager.machine:exit()end
end)
