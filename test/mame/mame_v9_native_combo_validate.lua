-- Controlled SSF2X proof: only ROM10 loading, physical inputs, RAM reads and snapshots.
local root=os.getenv('REACTION_ROOT') or '/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v3_validated/'
local out=os.getenv('REACTION_OUT') or '/home/ubuntu/work/ssf2x_analysis/hit_reaction_analysis/'
local case=os.getenv('REACTION_CASE') or 'never-full'
local chain_step=tonumber(os.getenv('REACTION_CHAIN_STEP')) or 11
local reverse=os.getenv('REACTION_VICTIM')=='P1'
local active_reverse=false
local base=case=='base'
if not base then dofile(root..'mame_avalaunch_loader.lua');assert(loadfile(root..'mame_v8_palette_monitor.lua'))(root)end
local cpu=manager.machine.devices[':maincpu']
local p=cpu.spaces['program']
local function actor_address(a)
 if active_reverse then
  if a>=0xff8800 and a<=0xff8bff then return a-0x400 end
  if a>=0xff8400 and a<=0xff87ff then return a+0x400 end
 end
 return a
end
local function b(a)return p:read_u8(actor_address(a))end
local function w(a)return p:read_u16(actor_address(a))end
local function q(a)return p:read_u32(actor_address(a))end
local ports=manager.machine.ioport.ports
local in0,in1,in2=ports[':IN0'],ports[':IN1'],ports[':IN2']
local c1,c2=in2.fields['Coin 1'],in2.fields['Coin 2']
local s1,s2=in2.fields['1 Player Start'],in2.fields['2 Players Start']
local right,left,up,down=in0.fields['P1 Right'],in0.fields['P1 Left'],in0.fields['P1 Up'],in0.fields['P1 Down']
local b1,b2,b3=in0.fields['P1 Button 1'],in0.fields['P1 Button 2'],in0.fields['P1 Button 3']
local p2b1=in0.fields['P2 Button 1']
local frame,releases=0,{}
local function pulse(key,n)key:set_value(1);releases[#releases+1]={key=key,at=frame+(n or 3)}end
local selected1,selected2=false,false
local fight,menu_start,attack_begin,first_hit,finish=nil,nil,nil,nil,nil
local phase='setup'
local rows={}
local sample_origin=nil
local xfirst,hurt_frames,freeze_frames,hitstun_nonzero,anim_changes,max_combo,hits=0,0,0,0,0,0,0
local last_anim,last_freeze,last_health=nil,0,nil
local xlast,xmax,xmin,first_damage,first_counter=nil,nil,nil,nil,nil
local function snap(tag)manager.machine.screens[':screen']:snapshot(out..case..'-'..tag..'.png')end
local function save()
 local file=assert(io.open(out..case..'.csv','w'))
 file:write('case,frame,relative,phase,hp,hp_backup,hp_hud,state,substate,x,y,hitfreeze,hitstun,anim_ptr,anim_left,dizzy_flag,dizzy_duration,stun_timeout,stun_meter,combo,menu,pin,p1_state,p1_x,p1_hitfreeze\n')
 for _,r in ipairs(rows)do file:write(table.concat(r,',')..'\n')end
 file:close()
 print(string.format('REACTION_RESULT case=%s hits=%d hurt_frames=%d freeze_frames=%d hitstun_nonzero=%d animation_changes=%d pushback=%d max_combo=%d hp_end=%04X pin=%d',case,hits,hurt_frames,freeze_frames,hitstun_nonzero,anim_changes,(xmax or 0)-(xmin or 0),max_combo,w(0xff8878),b(0xff7f0c)))
end
emu.register_frame_done(function()
 frame=frame+1
 for i=#releases,1,-1 do if frame>=releases[i].at then releases[i].key:clear_value();table.remove(releases,i)end end
 if frame==1100 then pulse(c1,6)end
 if frame==1120 then pulse(c2,6)end
 if frame==1160 then pulse(s1,6)end
 if frame==1280 or frame==1340 then pulse(s2,6)end
 if not fight and frame>=1450 and frame<2100 then
  if not selected1 then if b(0xff87df)==0xa then pulse(b1,4);selected1=true elseif frame%30==0 then pulse(right,4)end end
  if not selected2 and frame>=1520 then pulse(p2b1,4);selected2=true end
 end
 if not fight and w(0xff8008)==0xa then fight=frame;print('FIGHT '..case..' F='..frame)end
 if phase=='setup' and fight and frame-fight==90 then
  if base then phase='approach'else pulse(s1,36);menu_start=frame;phase='menu'end
 end
 if phase=='menu' then
  local age=frame-menu_start
  if age==48 or age==60 then pulse(down)end
  if age==72 and case:find('off')then pulse(b1)end -- life P2 off
  if age==84 or age==96 or age==108 then pulse(up)end
  if age==120 then pulse(right)end -- dummy tab
  if age==132 then pulse(down)end
  if age==144 and case:find('normal')then pulse(left)end -- NUNCA1 -> NORMAL0
  if age==156 then pulse(down)end -- position
  if age==168 or age==180 or age==192 then pulse(right)end -- return to middle
  if age==204 and case:find('down')then pulse(down)end
  if (age==216 or age==228) and case:find('down')then pulse(right)end
  if age==260 then pulse(b2)end
  if age==280 then
   assert(b(0xff7f07)==0 and b(0xff7f0c)==0,'Menu or pin not released')
   assert(b(0xff7f34)==(case:find('down') and 2 or 0),'Wrong native P2 joystick hold mode')
   assert(b(0xff7f02)==(case:find('off') and 0 or 1),'Wrong health option')
   assert(b(0xff7f04)==(case:find('normal') and 0 or 1),'Wrong dizzy option')
   phase='approach'
  end
 end
 if phase=='approach' then
  if reverse and not active_reverse then
   active_reverse=true
   right,left,up,down=in0.fields['P2 Left'],in0.fields['P2 Right'],in0.fields['P2 Up'],in0.fields['P2 Down']
   b1=in0.fields['P2 Button 1']
  end
  if math.abs(w(0xff8854)-w(0xff8454))>42 then right:set_value(1)else right:clear_value();down:set_value(1);attack_begin=frame+12;phase='attack'end
 end
 if phase=='attack' then
  if frame==attack_begin then
   local initial_hp=w(0xff8878)
   assert(initial_hp==0x7fff,'Victim HP not full before first input')
   print(string.format('PRE_HIT_HP case=%s hp=%04X dir_mode=%d',case,initial_hp,b(0xff7f34)))
   pulse(b1,3);print('ATTACK '..case..' X='..w(0xff8454)..'/'..w(0xff8854));last_health=initial_hp
  end
  if first_hit and frame==first_hit+chain_step then pulse(b1,3)end
  if first_hit and frame==first_hit+chain_step*2 then pulse(b1,3)end
  local freeze=b(0xff8895)
  if frame>=attack_begin and freeze>0 and last_freeze==0 then
   hits=hits+1
   if not first_hit then first_hit=frame;finish=frame+100;xfirst=w(0xff8854);xmin=xfirst;xmax=xfirst;snap('first-hit')end
  end
  if first_hit then
   local state,x,anim=b(0xff8851),w(0xff8854),q(0xff8868)
   xmax=math.max(xmax,x);xmin=math.min(xmin,x)
   if state==0xe then hurt_frames=hurt_frames+1 end
   if freeze>0 then freeze_frames=freeze_frames+1 end
   if b(0xff896b)>0 then hitstun_nonzero=hitstun_nonzero+1 end
   if last_anim and last_anim~=anim then anim_changes=anim_changes+1 end
   last_anim=anim
   max_combo=math.max(max_combo,b(0xff8a42))
   if not sample_origin and state==0x0e and w(0xff8878)<0x7fff then
    sample_origin=frame
    print('FIRST_HIT_STATE_SETTLED sample_delta='..(frame-first_hit)..' physical_attack_timing_unchanged=1')
   end
   if sample_origin then rows[#rows+1]={case,frame,frame-sample_origin,phase,w(0xff8878),w(0xff887a),w(0xff8a0a),state,b(0xff8852),x,w(0xff8858),freeze,b(0xff896b),anim,b(0xff8867),b(0xff8971),w(0xff8a3e),w(0xff88aa),w(0xff88ac),b(0xff8a42),b(0xff7f07),b(0xff7f0c),b(0xff8451),w(0xff8454),b(0xff8495)}end
   if frame==first_hit+15 then snap('reaction')end
   if frame==finish then save();snap('finish');down:clear_value();manager.machine:exit()end
  elseif frame>attack_begin+100 then error('No connected hit in '..case)end
  last_freeze=freeze
 end
 if frame>6000 then error('Reaction timeout '..case..' phase='..phase)end
end)
