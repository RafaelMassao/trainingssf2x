#!/usr/bin/env python3
"""Keep V8 physical inputs/timing intact; sample a settled native hurt state.
A frame callback can see the first HP write before the native state write. Start
CSV rows on the first settled hurt-state sample, without changing first_hit or
any attack input schedule. Retain the logged delay and observe both hitfreezes.
"""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
s = (ROOT / 'tools/mame_v8_native_combo_validate.lua').read_text()
s = s.replace('local rows={}\n', 'local rows={}\nlocal sample_origin=nil\n', 1)
s = s.replace('p1_state,p1_x\\n', 'p1_state,p1_x,p1_hitfreeze\\n', 1)
old = '   rows[#rows+1]={case,frame,frame-first_hit,'
assert s.count(old) == 1
s = s.replace(old, '''   if not sample_origin and state==0x0e and w(0xff8878)<0x7fff then
    sample_origin=frame
    print('FIRST_HIT_STATE_SETTLED sample_delta='..(frame-first_hit)..' physical_attack_timing_unchanged=1')
   end
   if sample_origin then rows[#rows+1]={case,frame,frame-sample_origin,''', 1)
old = 'b(0xff8451),w(0xff8454)}\n'
assert s.count(old) == 1
s = s.replace(old, 'b(0xff8451),w(0xff8454),b(0xff8495)}end\n', 1)
(ROOT / 'tools/mame_v9_native_combo_validate.lua').write_text(s)
print('V9_COMBO_SAMPLER_READY native_inputs_timing_unchanged=1 both_actor_hitfreeze_readback=1')
