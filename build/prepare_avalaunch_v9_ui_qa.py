#!/usr/bin/env python3
"""V8 physical UI tests, adapted only for V9 non-destructive video presentation.
Native-prefix/marker checks use the physical shares, not unreliable bank-remapped
write taps. ROM opcode assertions plus the builder's byte whitelist prove the
three removed video operations. No emulated gameplay/video memory is written.
"""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated'
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9'
s = (BASE / 'mame_v8_ui_validate.lua').read_text()
probe = r'''-- Passive physical-share readback; no bank changes or replacement data.
local shares={assert(manager.machine.memory.shares[':objram1']),assert(manager.machine.memory.shares[':objram2'])}
local markers=nil
local menu_video_frames=0
local native_min={621,621}
local function save_markers()
 markers={}
 for bank,share in ipairs(shares)do
  markers[bank]={}
  for offset=0,6,2 do markers[bank][offset]=share:read_u16(702*8+offset)end
 end
end
local function check_native_video()
 assert(markers,'Pre-menu object markers not sampled')
 assert(p:read_direct_u16(0x380f5a)==0x4e75,'Old native-object erase is not RTS')
 assert(p:read_direct_u16(0x381346)==0x6000 and p:read_direct_u16(0x381348)==0x0036,'Oversized background is not skipped')
 assert(p:read_direct_u16(0x380fa4)==0x4e71,'Old CPS-B restore instruction still present')
 for bank,share in ipairs(shares)do
  local active=0
  for i=0,620 do
   local n=i*8
   if (share:read_u16(n)|share:read_u16(n+2)|share:read_u16(n+4))~=0 then active=active+1 end
  end
  assert(active>0,'Native object prefix erased in bank'..bank)
  native_min[bank]=math.min(native_min[bank],active)
  for offset=0,6,2 do assert(share:read_u16(702*8+offset)==markers[bank][offset],'Native list marker changed in bank'..bank)end
  for i=621,701 do
   local n=i*8
   local tile,attr=share:read_u16(n+4),share:read_u16(n+6)
   if tile~=0 then assert(tile>=0x8000 and tile<0x8100 and (attr&0xff00)==0,'Non-font oversized menu object detected')end
  end
 end
 menu_video_frames=menu_video_frames+1
end
'''
# Insert after p/w helpers so the passive checks capture those locals correctly.
needle='local function sample(tag)'
assert s.count(needle)==1
s=s.replace(needle,probe+needle,1)
s=s.replace("if fight and not open_coin and f-fight==90 then", "if fight and not open_coin and f-fight==85 then save_markers()end\n if fight and not open_coin and f-fight==90 then",1)
s=s.replace("print(string.format('BLACK_MENU_READBACK", "print(string.format('OVERLAY_MENU_READBACK")
s=s.replace("assert((hw_control&0x3e)==0 and b(0xff7f15)==1,'Background layers not disabled')", "assert(hw_control==w(0xff804e) and b(0xff7f15)==0,'Native video shadow altered by menu')")
s=s.replace('  local ys={};', '  check_native_video()\n  local ys={};',1)
s=s.replace('if age>=40 and age<100 then snap(', 'if age>=40 and age<100 then check_native_video();snap(',1)
s=s.replace('PASS_V8_WHITE_GREEN_MENU_AND_12PX_ROWS','PASS_V9_WHITE_GREEN_MENU_AND_12PX_ROWS')
s=s.replace('Black presentation not cleared','Legacy full-screen flag not clear')
s=s.replace('Native video control not restored','Native video control differs after close')
s=s.replace('PASS_NATIVE_VIDEO_RESTORED_THREE_FRAMES','PASS_NATIVE_VIDEO_UNCHANGED_THREE_FRAMES_AFTER_CLOSE')
s=s.replace('v8-menu-black-','v9-menu-overlay-').replace('v8-final-','v9-final-').replace('v8-restored-frame-','v9-after-close-frame-')
s=s.replace("print(string.format('INPUT_VALIDATION_COMPLETE", "assert(menu_video_frames>=60,'Native-video readback sample too short')\n  print(string.format('V9_VIDEO_PRESERVATION_PASS readback_frames=%d native_bank1_min=%d native_bank2_min=%d marker702_unchanged=1 disabled_video_opcodes_verified=1',menu_video_frames,native_min[1],native_min[2]))\n  print(string.format('INPUT_VALIDATION_COMPLETE")
(OUT / 'mame_v9_ui_validate.lua').write_text(s)
print('V9_UI_QA_PREPARED physical_shares_read_only=1 input_tests_retained=1 no_remapped_write_tap_dependency=1')
