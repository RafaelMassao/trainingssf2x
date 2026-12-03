-- Final candidate, real inputs and real hits. Never writes gameplay RAM.
local root='/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate_v3/'
local out=root..'screenshots/'
local cpu=manager.machine.devices[':maincpu']
local program,opcodes=cpu.spaces['program'],cpu.spaces['opcodes']
local function bytes(path)local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local decoded=bytes(root..'ssf2xjr1_training_decrypted.bin')
for _,seg in ipairs({{0,'ssf2xjr1_training_ROM3.bin'},{0x80000,'ssf2xjr1_training_ROM4.bin'},{0x380000,'ssf2xjr1_training_ROM10.bin'}})do
 local base,raw=seg[1],bytes(root..seg[2]);assert(#raw==0x80000)
 for i=1,#raw,2 do local a=base+i-1;program:write_direct_u16(a,raw:byte(i+1)*256+raw:byte(i));opcodes:write_direct_u16(a,decoded:byte(a+1)*256+decoded:byte(a+2))end
 print(string.format('DRIVER_ROM_LOAD %06X bytes=%d',base,#raw))
end
local ports=manager.machine.ioport.ports
local in0,in1,in2=ports[':IN0'],ports[':IN1'],ports[':IN2']
local coin1,coin2=in2.fields['Coin 1'],in2.fields['Coin 2']
local start1,start2=in2.fields['1 Player Start'],in2.fields['2 Players Start']
local right,left,down,up=in0.fields['P1 Right'],in0.fields['P1 Left'],in0.fields['P1 Down'],in0.fields['P1 Up']
local b1,b2,b3=in0.fields['P1 Button 1'],in0.fields['P1 Button 2'],in0.fields['P1 Button 3']
local p2b1=in0.fields['P2 Button 1']
local frame,releases=0,{}
local function pulse(key,n)key:set_value(1);releases[#releases+1]={key=key,at=frame+(n or 3)}end
local function u8(a)return program:read_u8(a)end
local function u16(a)return program:read_u16(a)end
local function snap(n)manager.machine.screens[':screen']:snapshot(out..n..'.png');print('SCREENSHOT '..out..n..'.png')end
local function log(tag)
 print(string.format('%s F=%d open=%d tab=%d row=%d mode=%d pos=%d X=%04X/%04X cam=%04X Y=%04X/%04X HP2=%04X ST=%02X/%02X meter=%04X dizzy=%02X duration=%04X',tag,frame,u8(0xff7f07),u8(0xff7f12),u8(0xff7f08),u8(0xff7f04),u8(0xff7f05),u16(0xff8454),u16(0xff8854),u16(0xff8ed4),u16(0xff8458),u16(0xff8858),u16(0xff8878),u8(0xff8451),u8(0xff8851),u16(0xff88ac),u8(0xff8971),u16(0xff8a3e)))
 print(string.format('NATIVE_CAMERA_BOUNDS min=%04X max=%04X',u16(0xff8c54),u16(0xff8c56)))
end
local function check_position(name,pos,p1,p2)
 assert(u8(0xff7f07)==1 and u8(0xff7f05)==pos,name..' menu selection')
 log('POSITION_SAMPLE_'..name);snap('v3-position-'..name)
 assert(math.abs(u16(0xff8454)-p1)<=2,name..' P1 coordinate')
 assert(math.abs(u16(0xff8854)-p2)<=2,name..' P2 coordinate')
 log('PASS_POSITION_'..name);snap('v3-position-'..name)
end
local p1_selected,p2_selected=false,false
local fight_start,menu_start,menu2_start,phase_start=nil,nil,nil,nil
local phase='setup'
local prevhp,hits,always_hits=0,0,0
local always_seen=false
local last_attack=-100
local max_meter=0
local function approach_and_attack()
 local x1,x2=u16(0xff8454),u16(0xff8854)
 local idle=(u8(0xff8451)==0 or u8(0xff8451)==2)
 if idle and math.abs(x2-x1)>42 then
  if x2>x1 then left:clear_value();right:set_value(1)else right:clear_value();left:set_value(1)end
 else
  right:clear_value();left:clear_value()
  if idle and frame-last_attack>=24 then pulse(b3,3);last_attack=frame end
 end
end
emu.register_frame_done(function()
 frame=frame+1
 for i=#releases,1,-1 do if frame>=releases[i].at then releases[i].key:clear_value();table.remove(releases,i)end end
 if frame==1100 then pulse(coin1,6)end
 if frame==1120 then pulse(coin2,6)end
 if frame==1160 then pulse(start1,6)end
 if frame==1280 or frame==1340 then pulse(start2,6)end
 if not fight_start and frame>=1450 and frame<2100 then
  if not p1_selected then if u8(0xff87df)==0xa then pulse(b1,4);p1_selected=true;print('P1_BOXER_SELECTED F='..frame)elseif frame%30==0 then pulse(right,4)end end
  if not p2_selected and frame>=1520 then pulse(p2b1,4);p2_selected=true;print('P2_CONFIRMED ID='..u8(0xff8bdf))end
 end
 if not fight_start and u16(0xff8008)==0xa then fight_start=frame;print('TWO_HUMANS_FIGHT F='..frame);log('initial');snap('v3-two-players-initial')end
 if fight_start and not menu_start and frame-fight_start==90 then pulse(coin1,36);menu_start=frame end
 if phase=='setup' and menu_start then
  local age=frame-menu_start
  if age==48 or age==60 then pulse(down)end
  if age==72 then pulse(b1)end -- P2 health normal (no frame refill masking damage)
  if age==84 or age==96 or age==108 then pulse(up)end
  if age==120 then pulse(right)end
  if age==132 or age==144 then pulse(down)end
  if age==156 then pulse(right)end
  if age==216 then check_position('esquerda',1,0x1a8,0x128)end
  if age==230 then pulse(right)end
  if age==290 then check_position('direita',2,0x358,0x3d8)end
  if age==304 then pulse(right)end
  if age==364 then check_position('meio',0,0x200,0x280)end
  if age==376 then pulse(up)end
  if age==388 then pulse(right)end -- stun 1 NUNCA -> 2 SEMPRE
  if age==400 then pulse(b2)end
  if age==418 then
   assert(u8(0xff7f07)==0 and u8(0xff7f04)==2 and u8(0xff7f02)==0,'always setup failed')
   phase='always';phase_start=frame;prevhp=u16(0xff8878);hits=0;log('ALWAYS_BEGIN')
  end
 end
 if phase=='always' then
  approach_and_attack()
  local hp=u16(0xff8878)
  if hp<prevhp then hits=hits+1;log('REAL_HIT_ALWAYS_'..hits)end
  prevhp=hp
  if u8(0xff8971)~=0 or u16(0xff8a3e)~=0 then
   assert(hits>=1,'dizzy without real connected hit');always_seen=true;always_hits=hits
   log('PASS_ALWAYS_DIZZY_ON_CONNECTED_HIT');snap('v3-stun-sempre-hit')
   phase='recovery';phase_start=frame;right:clear_value();left:clear_value()
  elseif frame-phase_start>700 then error('always mode did not cause real dizzy')end
 end
 if phase=='recovery' then
  if frame-phase_start>100 and u8(0xff8971)==0 and u16(0xff8a3e)==0 and (u8(0xff8851)==0 or u8(0xff8851)==2)then
   phase='never_setup';pulse(coin1,36);menu2_start=frame;log('RECOVERED_OPEN_MENU')
  elseif frame-phase_start>1200 then error('dummy did not recover')end
 end
 if phase=='never_setup' then
  local age=frame-menu2_start
  if age==48 then pulse(left)end -- SEMPRE2 -> NUNCA1
  if age==60 then pulse(down)end
  if age==72 or age==84 or age==96 then pulse(right)end -- reset both to mid again
  if age==108 then pulse(up)end
  if age==120 then pulse(b2)end
  if age==138 then
   assert(u8(0xff7f07)==0 and u8(0xff7f04)==1,'never setup failed')
   phase='never';phase_start=frame;prevhp=u16(0xff8878);hits=0;last_attack=-100;log('NEVER_BEGIN')
  end
 end
 if phase=='never' then
  approach_and_attack()
  local hp=u16(0xff8878)
  if hp<prevhp then hits=hits+1;log('REAL_HIT_NEVER_'..hits)end
  prevhp=hp
  assert(u8(0xff8971)==0 and u16(0xff8a3e)==0,'NEVER entered dizzy')
  max_meter=math.max(max_meter,u16(0xff88ac))
  if hits>=10 and frame-phase_start>220 then
   assert(always_seen,'positive dizzy control missing');log('PASS_NEVER_TEN_REAL_HITS_NO_DIZZY');snap('v3-stun-nunca-hit')
   print(string.format('GAMEPLAY_VALIDATION_COMPLETE positions=3 always_hits=%d never_hits=%d never_max_meter=%d input_only=1',always_hits,hits,max_meter));manager.machine:exit();phase='done'
  elseif frame-phase_start>1800 then error('Insufficient real hits in never phase: '..hits)end
 end
 if frame>6500 then print('GAMEPLAY_TIMEOUT phase='..phase);manager.machine:exit()end
end)
