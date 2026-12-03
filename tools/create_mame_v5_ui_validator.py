#!/usr/bin/env python3
"""Create the physical-input UI test with passive observation of write-only CPS-B."""
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
r=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v5'
s=(r/'mame_avalaunch_input_validate.lua').read_text()
s=s.replace('local p=program\n','''local p=program
local hw_control=nil
local layer_tap=program:install_write_tap(0x804166,0x804167,'v5-layer-control-observe',function(offset,value,mask)
 hw_control=((hw_control or 0)&(~mask))|(value&mask)
end)
''')
s=s.replace(' if age==30 then pulse(r,60)end',''' if age==21 then
  assert(layer_tap~=nil and hw_control~=nil,'No native video writes observed')
  print(string.format('BLACK_MENU_READBACK observed_hw=%04X shadow=%04X active=%d',hw_control,w(0xff804e),b(0xff7f15)))
  assert((hw_control&0x3e)==0 and b(0xff7f15)==1,'Background layers not disabled')
  local ys={};for address=0x709368,0x7095e8,8 do local y=w(address+2);if y==0x58 or y==0x64 or y==0x70 or y==0x7c then ys[y]=true end end
  assert(ys[0x58] and ys[0x64] and ys[0x70] and ys[0x7c],'Rows not spaced12px')
  print('PASS_BLACK_MENU_CONTROL_AND_12PX_ROWS');snap('v5-menu-black-treino')
 end
 if age==30 then pulse(r,60)end''')
s=s.replace(' if age==340 then pulse(r,30)end',''' if age==313 or age==314 or age==315 then
  assert(b(0xff7f07)==0 and b(0xff7f15)==0,'Black presentation not cleared')
  assert(hw_control==w(0xff804e),'Native video control not restored')
  snap('v5-restored-frame-'..age)
  if age==315 then print('PASS_NATIVE_VIDEO_RESTORED_THREE_FRAMES')end
 end
 if age==340 then pulse(r,30)end''')
(r/'mame_v5_ui_validate.lua').write_text(s)
print('V5_UI_VALIDATOR_READY')
