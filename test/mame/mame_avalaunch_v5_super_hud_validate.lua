-- Only ROM10 loader, physical inputs, readbacks and real screenshots.
local root=os.getenv('V5_ROOT') or '/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate_avalaunch_v5/'
dofile(root..'mame_avalaunch_loader.lua')
local p=manager.machine.devices[':maincpu'].spaces['program']
local function b(a)return p:read_u8(a)end
local function w(a)return p:read_u16(a)end
local ports=manager.machine.ioport.ports
local i0,i2=ports[':IN0'],ports[':IN2']
local c1,c2=i2.fields['Coin 1'],i2.fields['Coin 2']
local s1,s2=i2.fields['1 Player Start'],i2.fields['2 Players Start']
local l,r,d=i0.fields['P1 Left'],i0.fields['P1 Right'],i0.fields['P1 Down']
local b1,p2b1=i0.fields['P1 Button 1'],i0.fields['P2 Button 1']
local f,releases=0,{}
local p1,p2,fight=false,false,nil
local seen,last={},nil
local rows={}
local function pulse(k,n)k:set_value(1);releases[#releases+1]={k=k,at=f+(n or 3)}end
local function snap(name)manager.machine.screens[':screen']:snapshot(root..'screenshots/'..name..'.png')end
local function glyphs()
 local code={}
 -- Read object RAM through its readable alias; no VRAM writes here.
 for a=0x709368,0x7095e8,8 do
  local x,y,t=w(a)%0x2000,w(a+2),w(a+4)
  if x>=0x190 and x<=0x1a0 and y==0x70 and t>=0x8000 and t<=0x8009 then code[#code+1]={x=x,d=t-0x8000}end
 end
 table.sort(code,function(a,b)return a.x<b.x end)
 local s='';for _,v in ipairs(code)do s=s..v.d end
 return s
end
emu.register_frame_done(function()
 f=f+1
 for i=#releases,1,-1 do if f>=releases[i].at then releases[i].k:clear_value();table.remove(releases,i)end end
 if f==1100 then pulse(c1,6)end
 if f==1120 then pulse(c2,6)end
 if f==1160 then pulse(s1,6)end
 if f==1280 or f==1340 then pulse(s2,6)end
 if not fight and f>=1450 and f<2100 then
  if not p1 then if b(0xff87df)==0xa then pulse(b1,4);p1=true elseif f%30==0 then pulse(r,4)end end
  if not p2 and f>=1520 then pulse(p2b1,4);p2=true end
 end
 if not fight and w(0xff8008)==0xa then fight=f end
 if fight then
  local a=f-fight
  if a==90 then l:set_value(1);d:set_value(1)end
  if a==166 then l:clear_value();d:clear_value();r:set_value(1)end
  if a==170 then r:clear_value();l:set_value(1)end
  if a==174 then l:clear_value();r:set_value(1)end
  if a==175 then pulse(b1,4)end
  if a==180 then r:clear_value()end
  if a>=160 and a<=190 then
   local value=b(0xff8522);seen[value]=true
   local digits=glyphs()
   rows[#rows+1]={f,a,value,digits,b(0xff8451),b(0xff8702)}
   if value~=last then print(string.format('SUPER_STATE frame=%d age=%d CB=%d displayed=%s actor=%02X',f,a,value,digits,b(0xff8451)));last=value end
   if a>=167 and a<=180 then snap('v5-super-frame-'..a..'-raw-'..value..'-display-'..digits)end
  end
  if a==220 then
   assert(seen[4] and seen[6] and seen[8] and seen[10] and seen[12],'Not all real super states observed')
   local ten,twelve=false,false
   for _,v in ipairs(rows)do if v[4]=='10' then ten=true end;if v[4]=='12' then twelve=true end;assert(#v[4]<=2,'Three digit state remains')end
   assert(ten and twelve,'10/12 not confirmed in rendered object glyphs')
   local file=assert(io.open(root..'SUPER_HUD_V5.csv','w'));file:write('frame,age,raw_cb,rendered_digits,actor_state,super_meter\n')
   for _,v in ipairs(rows)do file:write(table.concat(v,',')..'\n')end;file:close()
   print('SUPER_HUD_V5_COMPLETE raw4_6_8_10_12=1 rendered10=1 rendered12=1 max_digits=2 input_only=1');manager.machine:exit()
  end
 end
 if f>5000 then error('Super HUD timeout')end
end)
