-- ROM driver adapter and input-only functional tests; no Lua menu drawing or gameplay writes.
local root='/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate_v3/'
local out=root..'screenshots/'
local cpu=manager.machine.devices[':maincpu']
local program,opcodes=cpu.spaces['program'],cpu.spaces['opcodes']
local function bytes(path) local f=assert(io.open(path,'rb')); local s=f:read('*a');f:close();return s end
local decoded=bytes(root..'ssf2xjr1_training_decrypted.bin')
for _,seg in ipairs({{0,'ssf2xjr1_training_ROM3.bin'},{0x80000,'ssf2xjr1_training_ROM4.bin'},{0x380000,'ssf2xjr1_training_ROM10.bin'}}) do
 local base,raw=seg[1],bytes(root..seg[2]);assert(#raw==0x80000)
 for i=1,#raw,2 do
  local a=base+i-1
  program:write_direct_u16(a,raw:byte(i+1)*256+raw:byte(i))
  opcodes:write_direct_u16(a,decoded:byte(a+1)*256+decoded:byte(a+2))
 end
 print(string.format('DRIVER_ROM_LOAD %06X bytes=%d',base,#raw))
end
assert(opcodes:read_u16(0x19aa)==0x38 and opcodes:read_u16(0x19e0)==0x38)
local ports=manager.machine.ioport.ports
local coin=ports[':IN2'].fields['Coin 1']
local start=ports[':IN2'].fields['1 Player Start']
local right=ports[':IN0'].fields['P1 Right']
local left=ports[':IN0'].fields['P1 Left']
local down=ports[':IN0'].fields['P1 Down']
local up=ports[':IN0'].fields['P1 Up']
local b1=ports[':IN0'].fields['P1 Button 1']
local b2=ports[':IN0'].fields['P1 Button 2']
local b3=ports[':IN0'].fields['P1 Button 3']
local frame,boxer,right_release,b1_release=0,false,nil,nil
local fight_start,coin_start,menu_frame=nil,nil,nil
local actions,checkpoints={},0
local function at(t,fn) assert(not actions[t]);actions[t]=fn end
local function pulse(t,key,n) at(t,function()key:set_value(1)end);at(t+(n or 3),function()key:clear_value()end) end
local function snap(name)manager.machine.screens[':screen']:snapshot(out..name..'.png');print('SCREENSHOT '..out..name..'.png')end
local function check(label,open,tab,row,focus)
 assert(program:read_u8(0xff7f07)==open,label..' open')
 assert(program:read_u8(0xff7f12)==tab,label..' tab')
 assert(program:read_u8(0xff7f08)==row,label..' row')
 if focus then assert(program:read_u8(0xff7f13)==focus,label..' focus')end
 assert(program:read_u16(0xff8008)==0xa,label..' fight state')
 assert(program:read_u16(0xff7f0e)==0x5453,label..' signature')
 checkpoints=checkpoints+1
 print(string.format('PASS %s frame=%d open=%d tab=%d row=%d focus=%d HP=%04X/%04X super=%02X/%02X X=%04X/%04X',label,frame,open,tab,row,program:read_u8(0xff7f13),program:read_u16(0xff8478),program:read_u16(0xff8878),program:read_u8(0xff8702),program:read_u8(0xff8b02),program:read_u16(0xff8454),program:read_u16(0xff8854)))
end
local function flag(addr,v)assert(program:read_u8(addr)==v,string.format('flag %06X expected %d',addr,v))end
at(12,function()check('treino-open',1,0,0,0);snap('v3-treino')end)
pulse(20,b1);at(32,function()check('p1-life-normal',1,0,0);flag(0xff7f00,0)end)
pulse(38,down);pulse(50,b1);at(62,function()check('p1-super-normal',1,0,1);flag(0xff7f01,0)end)
pulse(68,down);pulse(80,b1);at(92,function()check('p2-life-normal',1,0,2);flag(0xff7f02,0)end)
pulse(98,down);pulse(110,b1);at(122,function()check('all-normal-max-sprite-budget',1,0,3);flag(0xff7f03,0);snap('v3-treino-all-normal')end)
pulse(128,b1);pulse(140,up);pulse(152,b1);pulse(164,up);pulse(176,b1);pulse(188,up);pulse(200,b1);pulse(212,up)
at(224,function()check('all-full-tab-focus',1,0,0,1);for a=0xff7f00,0xff7f03 do flag(a,1)end end)
pulse(230,right);at(242,function()check('joystick-tab-dummy',1,1,0,1)end)
pulse(248,down);at(260,function()check('dummy-nunca-default',1,1,0,0);flag(0xff7f04,1);snap('v3-dummy')end)
pulse(266,right);at(278,function()check('stun-sempre',1,1,0);flag(0xff7f04,2)end)
pulse(284,right);at(296,function()check('stun-normal',1,1,0);flag(0xff7f04,0)end)
pulse(302,left);at(314,function()check('stun-left-wrap-sempre',1,1,0);flag(0xff7f04,2)end)
pulse(320,left);at(332,function()check('stun-nunca-restored',1,1,0);flag(0xff7f04,1)end)
pulse(338,down);pulse(350,right);at(362,function()check('position-esquerda',1,1,1);flag(0xff7f05,1);snap('v3-dummy-esquerda')end)
pulse(368,right);at(380,function()check('position-direita',1,1,1);flag(0xff7f05,2);snap('v3-dummy-direita')end)
pulse(386,left);at(398,function()check('position-left-back',1,1,1);flag(0xff7f05,1)end)
pulse(404,left);at(416,function()check('position-meio-restored',1,1,1);flag(0xff7f05,0)end)
pulse(422,up);pulse(434,up);pulse(446,right);pulse(458,down)
at(470,function()check('joystick-tab-boxer',1,2,0,0);snap('v3-boxer')end)
pulse(476,b1);at(488,function()check('hud-off',1,2,0);flag(0xff7f06,0)end)
pulse(494,b2);at(506,function()check('b2-close',0,2,0);snap('v3-closed-hud-off')end)
pulse(512,coin,36);at(560,function()check('coin-reopen-preserves-options',1,2,0);flag(0xff7f06,0)end)
pulse(566,b1);pulse(578,b3);at(590,function()check('b3-shortcut-treino',1,0,0);flag(0xff7f06,1)end)
pulse(596,up);pulse(608,left);at(620,function()check('joystick-left-tab-wrap',1,2,0,1)end)
pulse(626,down);pulse(638,b2);at(650,function()check('close-hud-active',0,2,0);snap('v3-boxer-hud')end)
at(750,function()check('fight-stable-after-tabs',0,2,0);print('VALIDATION_COMPLETE checkpoints='..checkpoints..' age=750')end)
local continuity=0
emu.register_frame_done(function()
 frame=frame+1
 if frame==1100 then coin:set_value(1)end
 if frame==1106 then coin:clear_value()end
 if frame==1160 then start:set_value(1)end
 if frame==1166 then start:clear_value()end
 if frame==1350 then down:set_value(1)end
 if frame==1353 then down:clear_value()end
 if frame==1400 then up:set_value(1)end
 if frame==1403 then up:clear_value()end
 if not boxer and frame>=1450 and frame<1750 and (frame-1450)%30==0 then right:set_value(1);right_release=frame+3 end
 if right_release and frame>=right_release then right:clear_value();right_release=nil end
 if not boxer and program:read_u8(0xff87df)==0xa then boxer=true;b1:set_value(1);b1_release=frame+3;print('BOXER_SELECTED frame='..frame)end
 if b1_release and frame>=b1_release then b1:clear_value();b1_release=nil end
 if not fight_start and program:read_u16(0xff8008)==0xa then fight_start=frame;coin_start=frame+120;print('FIGHT_STARTED frame='..frame)end
 if coin_start and frame==coin_start then coin:set_value(1)end
 if coin_start and frame==coin_start+36 then coin:clear_value()end
 if not menu_frame and fight_start and program:read_u8(0xff7f07)==1 then menu_frame=frame;print('MENU_OPEN frame='..frame)end
 if not menu_frame then return end
 local age=frame-menu_frame
 if actions[age]then actions[age]()end
 if age>=12 and age<=71 then
  manager.machine.screens[':screen']:snapshot(out..string.format('continuity/f%03d.png',age))
  continuity=continuity+1
  if age==71 then print('CONTINUITY_CAPTURE frames='..continuity..' check-rendered-glyph-pixels')end
 end
end)
