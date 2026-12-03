local root=assert(os.getenv('TIMING_ROOT'))
local p=manager.machine.devices[':maincpu'].spaces['program']
local cpu=manager.machine.devices[':maincpu']
local counts={};local taps={};local f=0
local events=0
local samples={}
for _,item in ipairs({{'active',0xff7f16},{'maskvalid',0xff7f38},{'draw',0xff7f1e},{'bank',0x8040e0}})do
 taps[#taps+1]=p:install_write_tap(item[2],item[2]+1,'fontprofile-'..item[1],function(offset,value,mask)
  if p:read_u16(0xff8008)==0xa then
   counts[item[1]]=(counts[item[1]]or 0)+1
   if events<24 then events=events+1;samples[#samples+1]={f,item[1],offset,value,mask,p:read_u16(0xff82c4),p:read_u8(0xff7f38),p:read_u8(0xff7f39)}end
  end
 end)
end
_G.v7_hot_taps=taps
assert(loadfile('/home/ubuntu/work/ssf2x_analysis/tools/mame_v7_charge_timing_probe.lua'))()
emu.register_frame_done(function()
 f=f+1
 if f==2100 then for _,tap in ipairs(taps)do tap:reinstall()end end
 if f%100==0 and p:read_u16(0xff8008)==0xa then
  local slot=p:read_u8(0xff7f17);local base=p:read_u32(0xff7f18);local match=true
  local mismatch={}
  for i=0,15 do
   local actual=p:read_u16(base+slot*32+i*2)&0xfff;local expected=p:read_u16(0x2e4c00+i*2)&0xfff;if i==7 then expected=0 end
   if actual~=expected then match=false;mismatch[#mismatch+1]=string.format('%d:%03X/%03X',i,actual,expected)end
  end
  print(string.format('FONT_HOT_PROFILE frame=%d active=%d mask=%d bank=%d shadow=%d slot=%d sigmatch=%s mismatch=%s',f,p:read_u8(0xff7f16),p:read_u8(0xff7f38),p:read_u8(0xff7f39),p:read_u16(0xff82c4),slot,tostring(match),table.concat(mismatch,',')))
 end
end)
emu.register_stop(function()
 for _,v in ipairs(samples)do print('HOT_EVENT '..table.concat(v,','))end
 for name,count in pairs(counts)do print('HOT_COUNT '..name..'='..count)end
end)
