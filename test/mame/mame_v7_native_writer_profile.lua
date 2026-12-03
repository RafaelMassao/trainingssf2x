local root=assert(os.getenv('TIMING_ROOT'))
local p=manager.machine.devices[':maincpu'].spaces['program']
local cpu=manager.machine.devices[':maincpu']
local counts={}
local taps={}
local samples=0
for _,base in ipairs({0x700000,0x708000})do
 taps[#taps+1]=p:install_write_tap(base,base+621*8-1,'native-object-writer-'..base,function(offset,value,mask)
  if samples<12 and p:read_u16(0xff8008)==0xa then
   samples=samples+1
   print(string.format('OBJECT_TAP_SAMPLE offset=%X base=%X data=%X pc=%X curpc=%X',offset,base,value,cpu.state['PC'].value,cpu.state['CURPC'] and cpu.state['CURPC'].value or 0))
  end
  if p:read_u16(0xff8008)==0xa and (offset-base)%8==6 then
   local pc=cpu.state['PC'].value
   if pc<0x380000 or pc>=0x400000 then counts[pc]=(counts[pc] or 0)+1 end
  end
 end)
end
_G.v7_native_object_profile_taps=taps
assert(loadfile(root..'mame_v7_palette_monitor.lua'))(root)
assert(loadfile('/home/ubuntu/work/ssf2x_analysis/tools/mame_v7_charge_timing_probe.lua'))()
emu.register_stop(function()
 local keys={};for pc in pairs(counts)do keys[#keys+1]=pc end;table.sort(keys)
 for _,pc in ipairs(keys)do print(string.format('NATIVE_OBJECT_WRITER PC=%08X count=%d',pc,counts[pc]))end
end)
