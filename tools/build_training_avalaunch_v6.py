#!/usr/bin/env python3
"""ROM10-only v6: compact HUD, no header, native checkerboard blue underlay."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import zipfile
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v5_validated'
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v6'
for name in ('chips', 'romset', 'screenshots/continuity'):
    (OUT / name).mkdir(parents=True, exist_ok=True)


def symbols(path):
    result = {}
    for line in subprocess.check_output(['m68k-linux-gnu-nm', '--defined-only', str(path)], text=True).splitlines():
        parts = line.split()
        if len(parts) == 3:
            result[parts[2]] = int(parts[0], 16)
    return result


old = symbols(BASE / 'payload.elf')
source = (BASE / 'ssf2x_training_avalaunch_v5.s').read_text()
start = source.index('draw_boxer_hud:\n')
end = source.index('/* Reads a NUL-terminated', start)
body = source[start:end]
body_start = body.index('.hud_p1:\n')
labels_start = body.index('        move.l  #0x47205354,MENU_BUF\n')
body = body[:body_start] + '''.hud_p1:
        movea.l #0x00ff8400,%a2
        bra.s   .hud_all_six
.hud_p2:
        movea.l #0x00ff8800,%a2
.hud_all_six:
        lea     OBJ_FIRST,%a1
        bsr.w   draw_hud_bar_v6
''' + body[labels_start:]
for original, compact in (('0x0050', '0x0040'), ('0x0060,%d1', '0x004c,%d1'), ('0x0070', '0x0058')):
    # Only Y operands; X labels remain unchanged.
    if ',%d1' in original:
        body = body.replace('#' + original, '#' + compact)
    else:
        body = body.replace('#' + original + ',%d1', '#' + compact + ',%d1')
helper = '''
/* Native 2x2 tile block: each tile has 128 pen0 pixels and 128 transparent15.
 * Palette22 pen0 is the game's existing dark blue. Never write a palette.
 * 10 records cover two160x32 panels; font records follow for native priority.
 */
draw_hud_bar_v6:
        move.w  #0x0058,%d0
        moveq   #1,%d6
.bar_column:
        moveq   #4,%d5
.bar_block:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .bar_done
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  #0x0040,2(%a1)
        move.w  #0xf270,4(%a1)
        move.w  #0x1116,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  #0x0040,2(%a3)
        move.w  #0xf270,4(%a3)
        move.w  #0x1116,6(%a3)
        adda.l  #8,%a1
        addi.w  #32,%d0
        dbra    %d5,.bar_block
        move.w  #0x0108,%d0
        dbra    %d6,.bar_column
.bar_done:
        rts
        .align 2
        .ascii "SSF2X_AVALAUNCH_V6_COMPACT_DITHER_HUD"
        .byte 0
        .align 2
'''
newsource = source[:start] + body + source[end:] + helper
assembly = OUT / 'ssf2x_training_avalaunch_v6.s'


def assemble(text):
    assembly.write_text(text)
    subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', str(OUT / 'payload.o'), str(assembly)], check=True)
    subprocess.run(['m68k-linux-gnu-ld', '-Ttext=0x380000', '-e', 'training_wrapper', '-o', str(OUT / 'payload.elf'), str(OUT / 'payload.o')], check=True)
    return symbols(OUT / 'payload.elf')


first = assemble(newsource)
pad = old['draw_text'] - first['draw_text']
assert pad >= 0 and pad % 2 == 0
body += f'        .rept {pad // 2}\n        nop\n        .endr\n\n'
newsource = source[:start] + body + source[end:] + helper
new = assemble(newsource)
for key in old:
    if key.startswith('training_') or key in ('draw_text', 'draw_boxer_hud', 'draw_decimal_byte', 'emit_char', 'apply_training_options', 'apply_dummy_position', 'clear_training_overlay', 'draw_training_menu', 'draw_training_menu_v5', 'draw_decimal_state_v5'):
        assert new[key] == old[key], (key, old[key], new[key])
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', str(OUT / 'payload.elf'), str(OUT / 'payload.bin')], check=True)
payload = (OUT / 'payload.bin').read_bytes()
previous = (BASE / 'payload.bin').read_bytes()
lo = old['draw_boxer_hud'] - 0x380000
hi = old['draw_text'] - 0x380000
assert payload[:lo] == previous[:lo]
assert payload[hi:len(previous)] == previous[hi:]
assert len(payload) < 0x80000
raw = bytearray(b'\xff' * 0x80000)
raw[:len(payload)] = payload
raw[0::2], raw[1::2] = bytes(raw[1::2]), bytes(raw[0::2])
(OUT / 'chips/ssf2xjdi_training.10').write_bytes(raw)
for name in ('sfxjdi.03c', 'sfxjdi.04a'):
    shutil.copy2(BASE / 'chips' / name, OUT / 'chips' / name)
image = bytearray((BASE / 'ssf2xjdi_training_cpu.bin').read_bytes())
image[0x380000:] = b'\xff' * 0x80000
image[0x380000:0x380000 + len(payload)] = payload
(OUT / 'ssf2xjdi_training_cpu.bin').write_bytes(image)
with zipfile.ZipFile(BASE / 'romset/ssf2xjr1d.zip') as src, zipfile.ZipFile(OUT / 'romset/ssf2xjr1d.zip', 'w', zipfile.ZIP_DEFLATED) as dst:
    for name in src.namelist():
        dst.writestr(name, bytes(raw) if name == 'ssf2xjdi_training.10' else src.read(name))
for name in ('mame_avalaunch_loader.lua', 'mame_v5_ui_validate.lua', 'mame_avalaunch_tabs_validate.lua', 'mame_v4_position_stun_validate.lua'):
    shutil.copy2(BASE / name, OUT / name)
tiles = np.load(ROOT / 'v6_gfx_analysis/cps2_tiles.npy')
for code in (0xf270, 0xf271, 0xf280, 0xf281):
    values, counts = np.unique(tiles[code], return_counts=True)
    assert values.tolist() == [0, 15] and counts.tolist() == [128, 128]
manifest = {
    'version': 6, 'payload_bytes': len(payload), 'rom10_sha256': hashlib.sha256(raw).hexdigest(),
    'rom3_rom4_unchanged': True, 'v5_bytes_unchanged_outside_hud_body_and_appended_helper': True,
    'gameplay_and_menu_byte_identical_to_v5': True,
    'hud_header_removed': True, 'hud_rows_native_y': [0x40, 0x4c, 0x58], 'hud_rows_screen_y': [48, 60, 72],
    'hud_row_step_pixels': 12,
    'background': {'type': 'static native checkerboard, no temporal flicker, not fractional alpha',
                   'existing_tile_codes': ['0xf270', '0xf271', '0xf280', '0xf281'], 'existing_palette': 22,
                   'opaque_pen': 0, 'transparent_pen': 15, 'opaque_fraction': 0.5,
                   'panel_pixels': [160, 32], 'panel_records': 10, 'palette_writes': 0,
                   'maximum_total_records_with_six_two_digit_values': 75},
}
(OUT / 'PATCH_MANIFEST_V6.json').write_text(json.dumps(manifest, indent=2) + '\n')
print('V6_BUILD_OK payload_bytes=' + str(len(payload)))
print('ROM10_SHA256=' + manifest['rom10_sha256'])
print('MENU_GAMEPLAY_V5_BYTE_IDENTICAL=1')
