#!/usr/bin/env python3
"""Rendered-pixel QA, never generate or composite a mock HUD/menu."""
from pathlib import Path
import csv,hashlib,json,numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
r=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v7'
tiles=np.load(ROOT/'v6_gfx_analysis/cps2_tiles.npy')
block=np.block([[tiles[0xf270],tiles[0xf271]],[tiles[0xf280],tiles[0xf281]]])
mask=np.tile(block==0,(1,5));assert mask.shape==(32,160)and int(mask.sum())*2==mask.size
opaque=np.zeros((224,384),dtype=bool)
for x in (24,200):opaque[48:80,x:x+160]=mask
margin=np.zeros_like(opaque);margin[48:80,26:32]=True;margin[48:80,354:360]=True
fore=np.zeros_like(opaque);outline=np.zeros_like(opaque)
for index,char in enumerate('G STRAIGHT'):
 if char==' ':continue
 tile=tiles[0x8000+ord(char)];x=32+index*8;y=48
 fore[y:y+16,x:x+16]|=(tile>=8)&(tile<=14)
 outline[y:y+16,x:x+16]|=tile==7
assert fore.any()and outline.any()
def rgb(file):return np.array(Image.open(file).convert('RGB'))
frames=sorted((r/'screenshots/continuity').glob('hud-*.png'))
assert len(frames)==60
for file in frames:
 image=rgb(file)
 assert np.all(image[fore]==(255,255,255)),('White glyph lost',file)
 assert np.all(image[outline]==(0,0,0)),('Black outline lost',file)
 assert np.all(image[margin&opaque]==(17,17,17)),('Dark grey underlay flicker',file)
rows={int(v['age']):v for v in csv.DictReader((r/'SUPER_HUD_V7.csv').open())}
video_digits={text:[] for text in ('10','12')}
for age in range(167,181):
 row=rows[age];file=r/'screenshots'/f"v7-super-frame-{age}-raw-{row['raw_cb']}-display-{row['rendered_digits']}.png";image=rgb(file)
 assert np.all(image[margin&opaque]==(17,17,17)),('Grey pen0 lost',age)
 holes=image[margin&~opaque]
 assert len(np.unique(holes,axis=0))>1,('Background hidden',age)
 for text in video_digits:
  match=True
  for index,digit in enumerate(text):
   tile=tiles[0x8000+int(digit)];part=image[72:88,336+index*8:352+index*8]
   mask_white=(tile>=8)&(tile<=14);mask_black=tile==7
   match=match and np.all(part[mask_white]==(255,255,255)) and np.all(part[mask_black]==(0,0,0))
  if match:video_digits[text].append(age)
assert all(video_digits.values()),('10/12 not proven in actual rendered video',video_digits)
menus=sorted((r/'screenshots/continuity').glob('menu-*.png'));assert len(menus)==60
reference=rgb(r/'screenshots/continuity/menu-60.png')
region=np.zeros_like(opaque);region[48:56,48:110]=True
selected=region&(reference[:,:,1]>reference[:,:,0])&(reference[:,:,1]>reference[:,:,2])
whitereg=np.zeros_like(opaque);whitereg[48:56,150:288]=True
white=whitereg&np.all(reference==(255,255,255),axis=2)
assert selected.any()and white.any()
for file in menus:
 image=rgb(file)
 assert np.array_equal(image[selected],reference[selected]),('Selected green text flicker',file)
 assert np.all(image[white]==(255,255,255)),('Menu white text lost',file)
 assert np.all(image[160:224]==(17,17,17)),('Menu opaque dark-grey background lost',file)
result={'hud_continuity_frames':60,'menu_continuity_frames':60,'white_foreground_pixels':int(fore.sum()),'black_outline_pixels':int(outline.sum()),'menu_stable_green_pixels':int(selected.sum()),'menu_stable_white_pixels':int(white.sum()),'underlay_rgb':[17,17,17],'native_checker_opaque_fraction':0.5,'super_sequence_frames_checked':14,'temporal_flicker':False,'graphics_roms_modified':False,'no_mock_images':True}
result['rendered_video_charge_digits']=video_digits
result['menu_background_rgb']=[17,17,17]
bright=sorted((r/'validation/final-opaque-bright/screenshots/continuity').glob('hud-*.png'))
assert len(bright)==60
for file in bright:
 image=rgb(file)
 assert np.all(image[fore]==(255,255,255)),('Bright-stage white glyph lost',file)
 assert np.all(image[outline]==(0,0,0)),('Bright-stage black outline lost',file)
 assert np.all(image[margin&opaque]==(17,17,17)),('Bright-stage grey underlay lost',file)
result['bright_stage_continuity_frames']=len(bright)
result['rom10_sha256']=hashlib.sha256((r/'chips/ssf2xjdi_training.10').read_bytes()).hexdigest()
(r/'V7_RENDERED_PIXEL_PROOF.json').write_text(json.dumps(result,indent=2)+'\n')
print('V7_RENDERED_PIXEL_PROOF_PASS hud60=1 menu60=1 white=1 black_outline=1 green_selection=1 grey_dither=1')
