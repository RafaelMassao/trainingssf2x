-- MAME ssf2xjr1 driver-load adapter and input-only validation.
-- The stock driver omits ROM10. Load its raw and decrypted words into the
-- existing program/opcodes ROM maps; never write sprites, menu state or gameplay RAM.
local root = "/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate_v2/"
local out = "/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/screenshots/"
local cpu = manager.machine.devices[":maincpu"]
local program = cpu.spaces["program"]
local opcodes = cpu.spaces["opcodes"]
local function file_bytes(path)
  local f = assert(io.open(path, "rb")); local b = f:read("*a"); f:close(); return b
end
local decoded = file_bytes(root .. "ssf2xjr1_training_decrypted.bin")
for _,seg in ipairs({{0x000000, "ssf2xjr1_training_ROM3.bin"}, {0x380000, "ssf2xjr1_training_ROM10.bin"}}) do
  local base, raw = seg[1], file_bytes(root .. seg[2])
  assert(#raw == 0x80000)
  for i = 1, #raw, 2 do
    local a = base + i - 1
    program:write_direct_u16(a, raw:byte(i+1) * 256 + raw:byte(i))
    opcodes:write_direct_u16(a, decoded:byte(a+1) * 256 + decoded:byte(a+2))
  end
  print(string.format("DRIVER_ROM_LOAD %06X..%06X bytes=%d",base,base+#raw-1,#raw))
end
assert(opcodes:read_u16(0x19a8)==0x4eb9 and opcodes:read_u16(0x19aa)==0x0038 and opcodes:read_u16(0x19ac)==0)
assert(opcodes:read_u16(0x19de)==0x4eb9 and opcodes:read_u16(0x19e0)==0x0038 and opcodes:read_u16(0x19e2)==0)
local ports = manager.machine.ioport.ports
local coin = ports[":IN2"].fields["Coin 1"]
local start = ports[":IN2"].fields["1 Player Start"]
local right = ports[":IN0"].fields["P1 Right"]
local down = ports[":IN0"].fields["P1 Down"]
local up = ports[":IN0"].fields["P1 Up"]
local lp = ports[":IN0"].fields["P1 Button 1"]
local frame, boxer, right_release, lp_release = 0, false, nil, nil
local fight_start, coin_open_start, menu_frame = nil, nil, nil
local checkpoints = 0
local function snap(name)
  manager.machine.screens[":screen"]:snapshot(out .. name .. ".png")
  print("SCREENSHOT " .. out .. name .. ".png")
end
local function check(label, expected_open, expected_sel)
  local open,sel = program:read_u8(0xff7f07),program:read_u8(0xff7f08)
  local state = program:read_u16(0xff8008)
  assert(open==expected_open, label.." MENU_OPEN wrong")
  assert(sel==expected_sel, label.." MENU_SEL wrong")
  assert(state==0x000a, label.." fight stopped")
  assert(program:read_u16(0xff7f0e)==0x5452, label.." scratch signature corrupted")
  checkpoints = checkpoints+1
  print(string.format("PASS %s frame=%d open=%d sel=%d state=%04X HP1=%04X HP2=%04X super1=%02X super2=%02X",label,frame,open,sel,state,program:read_u16(0xff8478),program:read_u16(0xff8878),program:read_u8(0xff8702),program:read_u8(0xff8b02)))
end
emu.register_frame_done(function()
  frame=frame+1
  if frame==1100 then coin:set_value(1) end
  if frame==1106 then coin:clear_value() end
  if frame==1160 then start:set_value(1) end
  if frame==1166 then start:clear_value() end
  if frame==1350 then down:set_value(1) end
  if frame==1353 then down:clear_value() end
  if frame==1400 then up:set_value(1) end
  if frame==1403 then up:clear_value() end
  if not boxer and frame>=1450 and frame<1750 and (frame-1450)%30==0 then right:set_value(1); right_release=frame+3 end
  if right_release and frame>=right_release then right:clear_value(); right_release=nil end
  if not boxer and program:read_u8(0xff87df)==0x0a then
    boxer=true; lp:set_value(1); lp_release=frame+3
    print("BOXER_SELECTED frame="..frame)
  end
  if lp_release and frame>=lp_release then lp:clear_value(); lp_release=nil end
  if not fight_start and program:read_u16(0xff8008)==0x000a then
    fight_start=frame; coin_open_start=frame+120; print("FIGHT_STARTED frame="..frame)
  end
  if coin_open_start and frame==coin_open_start then coin:set_value(1) end
  if coin_open_start and frame==coin_open_start+36 then coin:clear_value() end
  if not menu_frame and fight_start and program:read_u8(0xff7f07)==1 then menu_frame=frame; print("MENU_OPEN frame="..frame) end
  if not menu_frame then return end
  local age=frame-menu_frame
  if age==12 then check("open-visible",1,0); snap("menu-validated-open") end
  if age==30 then down:set_value(1) end
  if age==33 then down:clear_value() end
  if age==45 then check("navigate-down",1,1) end
  if age==50 then right:set_value(1) end
  if age==53 then right:clear_value() end
  if age==66 then
    check("toggle-p1-super-off",1,1); assert(program:read_u8(0xff7f01)==0); snap("menu-validated-toggle-off")
  end
  if age==75 or age==90 or age==105 or age==170 or age==190 then down:set_value(1) end
  if age==78 or age==93 or age==108 or age==173 or age==193 then down:clear_value() end
  if age==115 then check("scroll-to-dizzy",1,4); snap("menu-validated-dizzy") end
  if age==120 or age==140 or age==155 or age==200 then right:set_value(1) end
  if age==123 or age==143 or age==158 or age==203 then right:clear_value() end
  if age==135 then check("dizzy-always",1,4); assert(program:read_u8(0xff7f04)==2) end
  if age==150 then check("dizzy-normal",1,4); assert(program:read_u8(0xff7f04)==0) end
  if age==165 then check("dizzy-off-restored",1,4); assert(program:read_u8(0xff7f04)==1) end
  if age==218 then check("scroll-hud-off",1,6); assert(program:read_u8(0xff7f06)==0); snap("menu-validated-lower-options") end
  if age==230 then coin:set_value(1) end
  if age==245 then coin:clear_value() end
  if age==265 then check("coin-close",0,6); snap("menu-validated-closed") end
  if age==320 then coin:set_value(1) end
  if age==356 then coin:clear_value() end
  if age==370 then check("coin-reopen",1,6); snap("menu-validated-reopened") end
  if age==450 then
    check("fight-stable-after-menu",1,6)
    print(string.format("VALIDATION_COMPLETE checkpoints=%d boxer=%02X frames_since_menu=%d",checkpoints,program:read_u8(0xff87df),age))
  end
end)
