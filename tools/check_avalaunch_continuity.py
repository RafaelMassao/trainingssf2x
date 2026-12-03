#!/usr/bin/env python3
from pathlib import Path
from PIL import Image
import os
ROOT=Path(os.environ.get('AVALAUNCH_VALIDATION_ROOT',str(Path(__file__).resolve().parents[1]/'prototypes/ssf2xjr1/training_candidate_avalaunch_v3')))
files=sorted((ROOT/'screenshots/continuity').glob('f*.png'))
assert len(files)==60, f'Expected 60 frames, found {len(files)}'
box=(56,48,104,56)
base=Image.open(files[0]).convert('RGB').crop(box)
pixels=list(base.get_flattened_data())
font_colors={(0,0,136),(255,255,255)}
mask=[i for i,p in enumerate(pixels) if p in font_colors]
assert len(mask)>80, f'Insufficient title glyph mask: {len(mask)}'
lines=[]
for path in files:
    current=list(Image.open(path).convert('RGB').crop(box).get_flattened_data())
    count=sum(current[i]==pixels[i] for i in mask)
    lines.append(f'{path.name}: glyph pixels {count}/{len(mask)}')
    assert count==len(mask), f'Title missing or corrupted in {path.name}: {count}/{len(mask)}'
lines.append('PASS: 60 consecutive Avalaunch rendered frames preserve TREINO glyph pixels.')
text='\n'.join(lines)+'\n'
(ROOT/'MAME_AVALAUNCH_CONTINUITY.log').write_text(text)
print(text)
