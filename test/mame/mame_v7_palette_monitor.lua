-- Read BOTH physical object shares. This diagnostic never switches banks.
local root=...
local p=manager.machine.devices[':maincpu'].spaces['program']
local a=assert(manager.machine.memory.shares[':objram1'])
local c=assert(manager.machine.memory.shares[':objram2'])
local failed=false
local correlated={false,false}
local prefix_proven=false
emu.register_frame_done(function()
 if failed or p:read_u16(0xff8008)~=0xa then return end
 local slots={}
 if p:read_u8(0xff7f16)==1 then slots[p:read_u8(0xff7f17)]=true end
 if p:read_u8(0xff7f1c)==1 then slots[p:read_u8(0xff7f1d)]=true end
 local bound=0
 if p:read_u8(0xff838c)==0 then
  bound=math.min(p:read_u16(0xff82be),p:read_u16(0xff82c0))
  if bound>=621 then bound=0 end
 end
 for bank,share in ipairs({a,c})do
  if not correlated[bank]then
   for i=621,701 do
    local tile=share:read_u16(i*8+4);local attr=share:read_u16(i*8+6)
    if tile>=0x8000 and tile<=0x80ff and slots[attr&31]then
     correlated[bank]=true
     print('PHYSICAL_SHARE_FONT_CORRELATION bank='..bank..' tile='..string.format('%04X',tile)..' slot='..(attr&31))
     break
    end
   end
  end
  for i=0,620 do
   local n=i*8
   if i<bound and (share:read_u16(n)|share:read_u16(n+2)|share:read_u16(n+4)|share:read_u16(n+6))~=0 then
    failed=true
    print('NATIVE_PREFIX_INVARIANT_FAILURE bank='..bank..' object='..i..' bound='..bound)
    manager.machine:exit();return
   end
   if (share:read_u16(n)|share:read_u16(n+2)|share:read_u16(n+4))~=0 then
    local slot=share:read_u16(n+6)&31
    if slots[slot]then
     failed=true
     print('NATIVE_PALETTE_CONFLICT object='..i..' slot='..slot)
     manager.machine:exit();return
    end
   end
  end
 end
 if bound>0 and not prefix_proven then
  prefix_proven=true
  print('NATIVE_EMPTY_PREFIX_BOTH_BANKS_PROVEN bound='..bound..' full_physical_read_only=1')
 end
end)
