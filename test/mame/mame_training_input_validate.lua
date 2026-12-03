-- Final input-only proof. No position pins are selected in this test.
local root='/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate_v3/'
local cpu=manager.machine.devices[':maincpu']
local p,o=cpu.spaces['program'],cpu.spaces['opcodes']
local function bytes(n)local f=assert(io.open(root..n,'rb'));local b=f:read('*a');f:close();return b end
local decoded=bytes('ssf2xjr1_training_decrypted.bin')
for _,seg in ipairs({{0,'ssf2xjr1_training_ROM3.bin'},{0x80000,'ssf2xjr1_training_ROM4.bin'},{0x380000,'ssf2xjr1_training_ROM10.bin'}})do
 local raw=bytes(seg[2]);assert(#raw==0x80000)
 for i=1,#raw,2 do local a=seg[1]+i-1;p:write_direct_u16(a,raw:byte(i+1)*256+raw:byte(i));o:write_direct_u16(a,decoded:byte(a+1)*256+decoded:byte(a+2))end
 print(string.format('DRIVER_ROM_LOAD %06X bytes=%d',seg[1],#raw))
end
local port=manager.machine.ioport.ports
local in0,in1,in2=port[':IN0'],port[':IN1'],port[':IN2']
local c1,c2=in2.fields['Coin 1'],in2.fields['Coin 2']
local s1,s2=in2.fields['1 Player Start'],in2.fields['2 Players Start']
local r,l,u,d=in0.fields['P1 Right'],in0.fields['P1 Left'],in0.fields['P1 Up'],in0.fields['P1 Down']
local b1,b2,b4=in0.fields['P1 Button 1'],in0.fields['P1 Button 2'],in1.fields['P1 Button 4']
local r2,b12=in0.fields['P2 Right'],in0.fields['P2 Button 1']
local f,release=0,{}
local function pulse(key,n)key:set_value(1);release[#release+1]={key=key,at=f+(n or 3)}end
local function b(a)return p:read_u8(a)end
local function w(a)return p:read_u16(a)end
local function sample(tag)
 print(string.format('%s F=%d OPEN=%d GUARD=%d TAB=%d ROW=%d PIN=%d X=%04X/%04X Y=%04X/%04X ST=%02X/%02X input=%02X/%02X',tag,f,b(0xff7f07),b(0xff7f14),b(0xff7f12),b(0xff7f08),b(0xff7f0c),w(0xff8454),w(0xff8854),w(0xff8458),w(0xff8858),b(0xff8451),b(0xff8851),b(0xff847e),b(0xff887e)))
end
local function snap(n)manager.machine.screens[':screen']:snapshot(root..'screenshots/'..n..'.png')end
local selected1,selected2=false,false
local fight,menu,open_coin=nil,nil,nil
local x0,y0,x20,y20,x_before_walk=nil,nil,nil,nil,nil
local attacks_open,jumps_open,attack_after_close=0,0,false
local failures=0
local function check(ok,label)
 if ok then print('PASS '..label)else failures=failures+1;print('FAIL '..label)end
 sample(label)
end
emu.register_frame_done(function()
 f=f+1
 for i=#release,1,-1 do if f>=release[i].at then release[i].key:clear_value();table.remove(release,i)end end
 if f==1100 then pulse(c1,6)end
 if f==1120 then pulse(c2,6)end
 if f==1160 then pulse(s1,6)end
 if f==1280 or f==1340 then pulse(s2,6)end
 if not fight and f>=1450 and f<2100 then
  if not selected1 then if b(0xff87df)==0xa then pulse(b1,4);selected1=true elseif f%30==0 then pulse(r,4)end end
  if not selected2 and f>=1520 then pulse(b12,4);selected2=true end
 end
 if not fight and w(0xff8008)==0xa then fight=f;print('FIGHT_STARTED F='..f);snap('v3-input-two-humans')end
 if fight and not open_coin and f-fight==90 then pulse(c1,36);open_coin=f end
 if fight and not menu and b(0xff7f07)==1 then menu=f;print('MENU_OPEN F='..f)end
 if not menu then return end
 local age=f-menu
 if age==20 then x0,y0,x20,y20=w(0xff8454),w(0xff8458),w(0xff8854),w(0xff8858);check(b(0xff7f0c)==0,'no-position-pin-in-input-test');snap('v3-final-treino')end
 if age==30 then pulse(r,60)end
 if age==100 then check(w(0xff8454)==x0 and w(0xff8458)==y0,'right60-no-walk');check(w(0xff8854)==x20 and w(0xff8858)==y20,'human-dummy-neutral')end
 if age==120 then pulse(u,30)end
 if age==158 then check(w(0xff8458)==y0 and b(0xff8451)==0,'up30-no-jump')end
 if age==164 then pulse(r)end -- focused tab bar -> DUMMY
 if age==180 then pulse(b1,20)end
 if age==210 then check(b(0xff8451)==0 and b(0xff7f12)==1,'b1-no-punch-menu-navigates')end
 if age==220 then pulse(b4,20)end
 if age==250 then check(b(0xff8451)==0,'b4-no-kick')end
 if age==260 then pulse(r2,30)end
 if age==300 then check(w(0xff8854)==x20 and b(0xff8851)==0,'p2-right30-blocked');snap('v3-input-menu-blocked')end
 if age==302 then pulse(in0.fields['P1 Button 3'])end
 if age==306 then snap('v3-final-boxer')end
 if age>=30 and age<=300 then
  if b(0xff8451)==0xa then attacks_open=attacks_open+1 end
  if w(0xff8458)~=y0 then jumps_open=jumps_open+1 end
 end
 if age==310 then pulse(b2)end
 if age==330 then check(b(0xff7f07)==0 and b(0xff7f14)==0 and b(0xff8451)==0,'b2-close-no-leaked-punch');x_before_walk=w(0xff8454)end
 if age==340 then pulse(r,30)end
 if age==380 then check(w(0xff8454)>x_before_walk,'right30-control-restored')end
 if age==410 then pulse(b1)end
 if age>=410 and age<=440 and b(0xff8451)==0xa then attack_after_close=true end
 if age==450 then check(attack_after_close,'punch-control-restored');check(attacks_open==0 and jumps_open==0,'zero-attacks-zero-jumps-while-open')end
 if age==480 then l:set_value(1);d:set_value(1)end
 if age==600 then
  local vals={b(0xff84ce),b(0xff84d6),b(0xff850e),b(0xff852b),b(0xff8524),b(0xff8522)}
  print('LIVE_CHARGES GS/GU/BH/ST/UD/CB='..table.concat(vals,','))
  check(vals[1]==4 and vals[2]==4 and vals[3]==4,'vertical-charges-ready-hud-live')
  check(w(0xff8478)==0x7fff or b(0xff7f00)==0,'life-option-consistent')
  check(b(0xff8702)==0x30 and b(0xff8b02)==0x30,'both-super-bars-full')
  snap('v3-boxer-hud-charged')
  l:clear_value();d:clear_value()
  print(string.format('INPUT_VALIDATION_COMPLETE failures=%d attacks_open=%d jumps_open=%d position_pin_used=0 input_only=1',failures,attacks_open,jumps_open));manager.machine:exit()
 end
 if f>4200 then print('INPUT_TIMEOUT');manager.machine:exit()end
end)
