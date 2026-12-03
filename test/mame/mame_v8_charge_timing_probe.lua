-- Comparison probe: ROM10 loader, native inputs, passive taps, RAM reads only.
local root=assert(os.getenv('TIMING_ROOT'))
local out=assert(os.getenv('TIMING_OUT'))
dofile(root..'mame_avalaunch_loader.lua')
local cpu=manager.machine.devices[':maincpu'];local p=cpu.spaces['program']
local screen=manager.machine.screens[':screen']
local function b(a)return p:read_u8(a)end
local function w(a)return p:read_u16(a)end
local ports=manager.machine.ioport.ports;local i0,i2=ports[':IN0'],ports[':IN2']
local c1,c2=i2.fields['Coin 1'],i2.fields['Coin 2']
local s1,s2=i2.fields['1 Player Start'],i2.fields['2 Players Start']
local l,r,d=i0.fields['P1 Left'],i0.fields['P1 Right'],i0.fields['P1 Down']
local b1,p2b1=i0.fields['P1 Button 1'],i0.fields['P2 Button 1']
local b2,b3=i0.fields['P1 Button 2'],i0.fields['P1 Button 3']
local hud_off=os.getenv('TIMING_HUD_OFF')=='1'
local start=tonumber(os.getenv('TIMING_CHARGE_AGE')) or 90;local finish=start+100
local frame,release=0,{};local selected1,selected2=false,false;local fight=nil
local rows,swaps={},{};local first={};local swap_start=nil
local native_last,native_ticks=nil,0
local previous_bank=nil;local bank_writes={}
local tap=p:install_write_tap(0x8040e0,0x8040e1,'temporary-bank-observe',function(offset,value,mask)
 if w(0xff8008)==0xa then
  local period=screen.frame_period
  local total=math.floor(period/screen.scan_period+0.5)
  local v=math.floor(((period-screen:time_until_pos(0))%period)/screen.scan_period)
  local shadow=w(0xff82c4)&1;local pending=b(0xff82c8)~=0 and 1 or 0
  local actual=shadow~pending;local data=value&1
  bank_writes[#bank_writes+1]={frame,v,data,shadow,pending,actual}
  if previous_bank and previous_bank.shadow==shadow and previous_bank.pending==pending and previous_bank.data==(actual~1) and data==actual then
   local duration=(v-previous_bank.v)%total
   local crosses=((240-previous_bank.v)%total)<=duration
   swaps[#swaps+1]={frame,previous_bank.v,v,duration,crosses and 1 or 0,data,actual}
  end
  previous_bank={v=v,data=data,shadow=shadow,pending=pending}
 end
end)
_G.v7_bank_timing_tap=tap
local function pulse(k,n)k:set_value(1);release[#release+1]={key=k,at=frame+(n or 4)}end
emu.register_frame_done(function()
 local ok,err=pcall(function()
 frame=frame+1
 if frame==2100 then tap:reinstall()end
 for i=#release,1,-1 do if frame>=release[i].at then release[i].key:clear_value();table.remove(release,i)end end
 if frame==1100 then pulse(c1,6)end
 if frame==1120 then pulse(c2,6)end
 if frame==1160 then pulse(s1,6)end
 if frame==1280 or frame==1340 then pulse(s2,6)end
 if not fight and frame>=1450 and frame<2100 then
  if not selected1 then if b(0xff87df)==0xa then pulse(b1,4);selected1=true elseif frame%30==0 then pulse(r,4)end end
  if not selected2 and frame>=1520 then pulse(p2b1,4);selected2=true end
 end
 if not fight and w(0xff8008)==0xa then fight=frame;print('FIGHT_FIRST frame='..frame)end
  if fight then
  local age=frame-fight
  if hud_off then
   if age==90 then pulse(s1,36)end
   if age==140 or age==152 then pulse(b3,3)end
   if age==164 then pulse(b1,3)end
   if age==176 then pulse(b2,3)end
   if age==190 then assert(b(0xff7f06)==0 and b(0xff7f07)==0,'Native menu HUD-off failed')end
  end
  if age==start then l:set_value(1);d:set_value(1);native_last=b(0xff801d);print('HOLD_BEGIN frame='..frame..' age='..age..' actor='..b(0xff8451)..' native_frame='..native_last..' turbo='..b(0xff83a9))end
  if age>=start and age<=finish then
   local current=b(0xff801d);local delta=(current-native_last)%256;native_ticks=native_ticks+delta;native_last=current
   local vals={b(0xff84ce),b(0xff84d6),b(0xff850e),b(0xff852b),b(0xff8524),b(0xff8522)}
   rows[#rows+1]={age,vals[1],vals[2],vals[3],vals[4],vals[5],vals[6],current,native_ticks,delta}
   for i,v in ipairs(vals)do if v==4 and not first[i]then first[i]=age;print('CHARGE_READY field='..i..' age='..age..' held='..(age-start)..' frame='..frame..' native_ticks='..native_ticks)end end
  end
  if age==finish then
   local f=assert(io.open(out..'charges.csv','w'));f:write('age,gs,gu,bh,st,ud,cb,native_frame,native_ticks,native_delta\n');for _,v in ipairs(rows)do f:write(table.concat(v,',')..'\n')end;f:close()
   local g=assert(io.open(out..'bank_swaps.csv','w'));g:write('frame,start_line,end_line,duration_lines,latch_crossed,restored,native_shadow\n');for _,v in ipairs(swaps)do g:write(table.concat(v,',')..'\n')end;g:close()
   local h=assert(io.open(out..'bank_writes.csv','w'));h:write('frame,line,data,shadow,pending,actual_native\n');for _,v in ipairs(bank_writes)do h:write(table.concat(v,',')..'\n')end;h:close()
   assert(first[1] and first[2] and first[3],'Vertical charges never reached4')
   print('TIMING_PROBE_COMPLETE swaps='..#swaps..' input_only=1');manager.machine:exit()
  end
 end
 if frame>4500 then error('Timing probe timeout')end
 end)
 if not ok then print('VALIDATION_FAILURE '..tostring(err));manager.machine:exit()end
end)
