#!/usr/bin/env python3
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
r = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v6'
s = (ROOT / 'tools/mame_avalaunch_v5_super_hud_validate.lua').read_text()
s = s.replace('V5_ROOT', 'V6_ROOT').replace('avalaunch_v5/', 'avalaunch_v6/').replace('y==0x70', 'y==0x58').replace('v5-super', 'v6-super').replace('SUPER_HUD_V5', 'SUPER_HUD_V6')
s = s.replace('local seen,last={},nil', 'local seen,last={},nil\nlocal layout_seen=false')
s = s.replace('if a==220 then', "if a==220 then\n assert(layout_seen,'Compact HUD layout never observed')")
s = s.replace('if a==90 then', '''if a>=80 and a<140 then
 local bars=0;local ys={};local total=0
 for addr=0x709368,0x7095e8,8 do
  local tile,attr=w(addr+4),w(addr+6)
  if tile==0xf270 and attr==0x1116 then bars=bars+1
  elseif attr==13 and tile>=0x8000 and tile<=0x80ff then ys[w(addr+2)]=true;total=total+1 end
 end
 assert(w(0x9002c0)==0xf118,'Native palette22 darkblue changed unexpectedly')
 if bars==10 and ys[0x40] and ys[0x4c] and ys[0x58] and not ys[0x70] then
  if not layout_seen then print('HUD_LAYOUT_V6_PASS bars='..bars..' glyphs='..total..' row_step12=1 title_removed=1 palette22_original=1')end
  layout_seen=true
 end
 if a==80 then print('HUD_BUFFER_INITIAL bars='..bars..' glyphs='..total)end
 if a==90 then snap('v6-hud-compact-blue')end
 end
 if a>=80 and a<140 then snap('continuity/hud-'..a)end
 if a==90 then''')
(r / 'mame_v6_super_hud_validate.lua').write_text(s)
u = (r / 'mame_v5_ui_validate.lua').read_text().replace("'v5-", "'v6-")
(r / 'mame_v6_ui_validate.lua').write_text(u)
print('V6_VALIDATORS_READY')
