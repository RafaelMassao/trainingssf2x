#!/usr/bin/env python3
"""Actual MAME framebuffer tests only; never generate/composite a mock image."""
from pathlib import Path
import csv
import hashlib
import json
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
r = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9'
tiles = np.load(ROOT / 'v6_gfx_analysis/cps2_tiles.npy')
block = np.block([[tiles[0xf270], tiles[0xf271]], [tiles[0xf280], tiles[0xf281]]])
checker = np.tile(block == 0, (1, 5))
assert checker.shape == (32, 160) and int(checker.sum()) * 2 == checker.size
opaque = np.zeros((224, 384), dtype=bool)
for x in (24, 200):
    opaque[48:80, x:x + 160] = checker
margin = np.zeros_like(opaque)
margin[48:80, 26:32] = True
margin[48:80, 354:360] = True
hud_white = np.zeros_like(opaque)
hud_black = np.zeros_like(opaque)

def glyphs(text, x, y, foreground, outline):
    for index, char in enumerate(text):
        if char == ' ':
            continue
        tile = tiles[0x8000 + (int(char) if char.isdigit() else ord(char))]
        xx = x + index * 8
        foreground[y:y + 16, xx:xx + 16] |= (tile >= 8) & (tile <= 14)
        outline[y:y + 16, xx:xx + 16] |= tile == 7

def rgb(path):
    return np.array(Image.open(path).convert('RGB'))

glyphs('G STRAIGHT', 32, 48, hud_white, hud_black)
huds = sorted((r / 'screenshots/continuity').glob('hud-*.png'))
assert len(huds) == 60
for path in huds:
    image = rgb(path)
    assert np.all(image[hud_white] == (255, 255, 255)), ('HUD white lost', path)
    assert np.all(image[hud_black] == (0, 0, 0)), ('HUD outline lost', path)
    assert np.all(image[margin & opaque] == (17, 17, 17)), ('HUD checker flicker', path)

rows = {int(row['age']): row for row in csv.DictReader((r / 'SUPER_HUD_V8.csv').open())}
digit_proof = {'10': [], '12': []}
for age in range(167, 181):
    row = rows[age]
    image = rgb(r / 'screenshots' / f"v8-super-frame-{age}-raw-{row['raw_cb']}-display-{row['rendered_digits']}.png")
    for text in digit_proof:
        matches = True
        for index, digit in enumerate(text):
            tile = tiles[0x8000 + int(digit)]
            part = image[72:88, 336 + index * 8:352 + index * 8]
            white, black = (tile >= 8) & (tile <= 14), tile == 7
            matches = matches and np.all(part[white] == (255, 255, 255)) and np.all(part[black] == (0, 0, 0))
        if matches:
            digit_proof[text].append(age)
assert all(digit_proof.values()), ('Actual 10/12 video proof absent', digit_proof)

menu_green, menu_white, menu_black = np.zeros_like(opaque), np.zeros_like(opaque), np.zeros_like(opaque)
glyphs('TREINO', 56, 48, menu_green, menu_black)
glyphs('>', 48, 48, menu_green, menu_black)
glyphs('DUMMY', 152, 48, menu_white, menu_black)
glyphs('BOXER', 240, 48, menu_white, menu_black)
menus = sorted((r / 'screenshots/continuity').glob('menu-*.png'))
assert len(menus) == 60
reference = rgb(r / 'screenshots/continuity/menu-60.png')
green_rgb = np.unique(reference[menu_green], axis=0)
assert len(green_rgb) >= 1, 'No native green foreground'
assert np.all(green_rgb[:, 1] > green_rgb[:, 0]) and np.all(green_rgb[:, 1] > green_rgb[:, 2]), ('Native green glyph mismatch', green_rgb.tolist())
scene_counts = []
for path in menus:
    image = rgb(path)
    assert np.all(image[menu_white] == (255, 255, 255)), ('Menu white lost', path)
    assert np.all(image[menu_black] == (0, 0, 0)), ('Menu black outline lost', path)
    assert np.array_equal(image[menu_green], reference[menu_green]), ('Menu green flicker', path)
    scene = image[160:224].reshape(-1, 3)
    colours = len(np.unique(scene, axis=0))
    assert colours > 16, ('Native scene blank/opaque', path, colours)
    scene_counts.append(colours)
result = {
    'rom10_sha256': hashlib.sha256((r / 'chips/ssf2xjdi_training.10').read_bytes()).hexdigest(),
    'hud_continuity_frames': len(huds),
    'menu_continuity_frames': len(menus),
    'menu_white_foreground_pixels': int(menu_white.sum()),
    'menu_green_foreground_pixels': int(menu_green.sum()),
    'menu_black_outline_pixels': int(menu_black.sum()),
    'menu_green_foreground_rgb_colours': green_rgb.tolist(),
    'native_scene_min_distinct_colours_below_menu': min(scene_counts),
    'menu_full_screen_background': False,
    'native_scene_visible_during_menu': True,
    'hud_checker_opaque_fraction': 0.5,
    'hud_checker_rgb': [17, 17, 17],
    'rendered_video_charge_digits': digit_proof,
    'menu_text_temporal_flicker_in_60_mame_frames': False,
    'no_mock_images': True,
    'graphics_roms_modified': False,
    'hardware_video_validation': 'Pending user physical-board test; MAME only',
}
(r / 'V9_RENDERED_PIXEL_PROOF.json').write_text(json.dumps(result, indent=2) + '\n')
print('V9_RENDERED_PIXEL_PROOF_PASS hud60=1 menu60=1 menu_white_green_outline=1 native_scene_visible=1 digits10_12=1')
