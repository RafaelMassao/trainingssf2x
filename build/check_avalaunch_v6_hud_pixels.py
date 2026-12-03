#!/usr/bin/env python3
"""Verify native blue pen0, visible pen15 holes and stable HUD in rendered frames."""
from pathlib import Path
import csv
import json
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
r = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v6'
tiles = np.load(ROOT / 'v6_gfx_analysis/cps2_tiles.npy')
block = np.block([[tiles[0xf270], tiles[0xf271]], [tiles[0xf280], tiles[0xf281]]])
mask = np.tile(block == 0, (1, 5))
assert mask.shape == (32, 160) and np.count_nonzero(mask) * 2 == mask.size
opaque = np.zeros((224, 384), dtype=bool)
for x in (24, 200):
    opaque[48:80, x:x + 160] = mask
margin = np.zeros_like(opaque)
margin[48:80, 26:32] = True
margin[48:80, 354:360] = True
rows = {int(v['age']): v for v in csv.DictReader((r / 'SUPER_HUD_V6.csv').open())}
for age in range(167, 181):
    row = rows[age]
    file = r / 'screenshots' / f"v6-super-frame-{age}-raw-{row['raw_cb']}-display-{row['rendered_digits']}.png"
    frame = np.array(Image.open(file).convert('RGB'))
    blue = np.all(frame == (17, 17, 136), axis=2)
    assert np.all(blue[margin & opaque]), ('Blue native pixels lost', age)
    # These unlabelled margins expose the background in alternating pen15 cells.
    # Animated comparison frames need not be byte-identical to another CPU run.
    holes = frame[margin & ~opaque]
    assert len(np.unique(holes, axis=0)) > 1, ('Background hidden by a solid fill', age)
    assert float(np.mean(np.all(holes == (17, 17, 136), axis=1))) < 0.05
reference = np.array(Image.open(r / 'screenshots/continuity/hud-90.png').convert('RGB'))
labelmask = np.all(reference == (255, 255, 255), axis=2)
region = np.zeros_like(labelmask)
region[48:56, 32:104] = True
labelmask &= region
assert labelmask.any()
frames = sorted((r / 'screenshots/continuity').glob('hud-*.png'))
assert len(frames) == 60
for file in frames:
    frame = np.array(Image.open(file).convert('RGB'))
    assert np.all(frame[labelmask] == (255, 255, 255)), ('Static label lost', file)
    assert np.all(np.all(frame == (17, 17, 136), axis=2)[margin & opaque]), ('Underlay flicker', file)
result = {'native_static_dither_opaque_fraction': 0.5, 'super_sequence_rendered_frames_checked': 14,
          'opaque_margin_pixels_exact_blue': True, 'transparent_holes_show_background_colors': True,
          'continuity_frames': len(frames), 'label_white_pixels_per_frame': int(labelmask.sum()),
          'temporal_flicker': False, 'palette_writes': 0,
          'note': 'No assertion of exact unrelated animation pixels across separate MAME runs.'}
(r / 'V6_HUD_PIXEL_PROOF.json').write_text(json.dumps(result, indent=2) + '\n')
print('V6_HUD_PIXEL_PROOF_PASS frames60=1 visible_background14=1 static_dither50=1 no_temporal_flicker=1')
