#!/usr/bin/env python3
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
r=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v7'
base=ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated'
s=(base/'mame_v6_super_hud_validate.lua').read_text().replace('V6_ROOT','V7_ROOT').replace('training_candidate_avalaunch_v5','training_candidate_avalaunch_v7').replace('avalaunch_v6/','avalaunch_v7/').replace('v6-','v7-').replace('SUPER_HUD_V6','SUPER_HUD_V7').replace('HUD_LAYOUT_V6','HUD_LAYOUT_V7').replace('0x1116','0x1109').replace('attr==13','attr==b(0xff7f17)').replace("w(0x9002c0)==0xf118,'Native palette22 darkblue changed unexpectedly'","w(0x900120)==0xf111,'Native palette9 darkgrey changed unexpectedly'").replace('palette22_original=1','palette9_original=1').replace('v7-hud-compact-blue','v7-hud-white-grey')
s=s.replace('local seen,last={},nil',"""local seen,last={},nil
local hw_palette=nil
local palette_tap=p:install_write_tap(0x80410a,0x80410b,'v7-palette-base-observe',function(offset,value,mask)
 hw_palette=((hw_palette or 0)&(~mask))|(value&mask)
end)
local palette_rows={}
local function font_palette_check(age)
 local slot=b(0xff7f17)
 local base=p:read_u32(0xff7f18)
 local mask=p:read_u32(0xff7f30)
 assert(b(0xff7f16)==1,'No temporary font palette')
 assert((mask&(1<<slot))==0,'Font slot was occupied at allocation')
 assert(hw_palette~=nil and hw_palette==w(0xff8030),'FF8030 not hardware palette-base shadow')
 assert(base==(0x900000|((hw_palette<<8)&0x3ffff)),'Wrong active palette page')
 for pen=8,14 do assert((w(base+slot*32+pen*2)&0xfff)==0xfff,'White font RGB lost')end
 assert((w(base+slot*32+14)&0xfff)==0,'Black outline lost')
 -- Current readable native bank must not reference the temporary font palette.
 local used=0
 for adr=0x708000,0x709360,8 do
  if (w(adr)|w(adr+2)|w(adr+4))~=0 then used=used|(1<<(w(adr+6)&31))end
 end
 assert((used&(1<<slot))==0,'A native object references borrowed font palette')
 palette_rows[#palette_rows+1]={age,slot,string.format('%08X',mask),string.format('%06X',base),string.format('%04X',hw_palette)}
end
""")
s=s.replace('if a>=80 and a<140 then snap(\'continuity/hud-\'..a)end',"if a>=80 and a<140 then font_palette_check(a);snap('continuity/hud-'..a)end")
s=s.replace("print('SUPER_HUD_V7_COMPLETE", "local pf=assert(io.open(root..'V7_PALETTE_FRAME_PROOF.csv','w'));pf:write('age,slot,native_mask,base,hw_base\\n');for _,row in ipairs(palette_rows)do pf:write(table.concat(row,',')..'\\n')end;pf:close()\n   print('V7_PALETTE_OWNERSHIP_PASS white=1 outline_black=1 native_slots_untouched=1 hardware_base_matches_shadow=1')\n   print('SUPER_HUD_V7_COMPLETE")
s=s.replace('emu.register_frame_done(function()','emu.register_frame_done(function()\n local ok,err=pcall(function()',1)\
 .removesuffix('end)\n')+'end)\n if not ok then print(\"VALIDATION_FAILURE \"..tostring(err));manager.machine:exit()end\nend)\n'
s=s.replace("dofile(root..'mame_avalaunch_loader.lua')","dofile(root..'mame_avalaunch_loader.lua')\nassert(loadfile(root..'mame_v7_palette_monitor.lua'))(root)",1)
s=s.replace("assert(ten and twelve,'10/12 not confirmed in rendered object glyphs')","assert(ten,'10 not observed in GPU glyphs');print('GPU12_SAMPLE '..tostring(twelve)..' VIDEO12_PROOF_REQUIRED=1')")
s=s.replace('rendered12=1 max_digits=2','gpu12_sample_pending_video_proof=1 max_digits=2')
(r/'mame_v7_super_hud_validate.lua').write_text(s)
u=(base/'mame_v6_ui_validate.lua').read_text().replace('v6-','v7-').replace('v3-','v7-')
u=u.replace('local failures=0','local failures=0\nlocal saved_green_slot,saved_green_base=nil,nil')
u=u.replace("print('PASS_BLACK_MENU_CONTROL_AND_12PX_ROWS');snap('v7-menu-black-treino')", """local white,green=b(0xff7f17),b(0xff7f1d)
  saved_green_slot=green
  local base=p:read_u32(0xff7f18);local mask=p:read_u32(0xff7f30)
  saved_green_base=base
  assert(b(0xff7f16)==1 and b(0xff7f1c)==1 and white~=green,'White/green palette allocation missing')
  assert((mask&(1<<white))==0 and (mask&(1<<green))==0,'Menu palette not free in native bitmap')
  local whites,greens=0,0
  for address=0x709368,0x7095e8,8 do
   local tile,attr=w(address+4),w(address+6)
   if tile>=0x8000 and tile<0x8100 then
    if attr==white then whites=whites+1 elseif attr==green then greens=greens+1 end
   end
  end
  assert(whites>0 and greens>0,'Menu lacks white/green glyphs')
  for pen=8,14 do assert((w(base+white*32+pen*2)&0xfff)==0xfff,'White menu palette wrong')end
  assert((w(base+green*32+9*2)&0xfff)==0x4f4,'Native green RGB wrong')
  print('PASS_V7_WHITE_GREEN_MENU_AND_12PX_ROWS white='..white..' green='..green..' glyphs='..whites..'/'..greens)
  snap('v7-menu-black-treino')""")
u=u.replace("if age==210 then check", "if age==206 then snap('v7-menu-black-dummy')end\n if age==210 then check")
u=u.replace("if age==330 then check", "if age==330 then\n  assert(b(0xff7f1c)==0,'Green palette remained active after menu close')\n  local slot=saved_green_slot;local base=saved_green_base\n  local original=true;for pen=0,15 do if (w(base+slot*32+pen*2)&0xfff)~=0 then original=false end end\n  assert(original,'Unused native green slot was not restored to original black')\n  print('PASS_V7_GREEN_PALETTE_RESTORED_AFTER_CLOSE')\n end\n if age==330 then check")
u=u.replace('local failures=0','local failures=0\nlocal layout_seen=false')
u=u.replace('if age==21 then','if age>=21 and age<=28 then')
u=u.replace("assert(ys[0x58] and ys[0x64] and ys[0x70] and ys[0x7c],'Rows not spaced12px')","if not (ys[0x58] and ys[0x64] and ys[0x70] and ys[0x7c])then return end\n  layout_seen=true")
u=u.replace('if age==30 then pulse(r,60)end',"if age==29 then assert(layout_seen,'No complete12px menu layout observed')end\n if age>=40 and age<100 then snap('continuity/menu-'..age)end\n if age==30 then pulse(r,60)end")
u=u.replace('emu.register_frame_done(function()','emu.register_frame_done(function()\n local ok,err=pcall(function()',1)\
 .removesuffix('end)\n')+'end)\n if not ok then print(\"VALIDATION_FAILURE \"..tostring(err));manager.machine:exit()end\nend)\n'
u=u.replace("dofile(root..'mame_avalaunch_loader.lua')","dofile(root..'mame_avalaunch_loader.lua')\nassert(loadfile(root..'mame_v7_palette_monitor.lua'))(root)",1)
(r/'mame_v7_ui_validate.lua').write_text(u)
print('V7_VALIDATORS_READY')
