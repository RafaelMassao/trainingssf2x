#!/usr/bin/env python3
"""V9 candidate: menu follows the working HUD object-overlay path.
All original entrypoints and all bytes outside three video-only spans stay fixed.
No font, HUD, input, combat, ROM3/4, graphics or sound changes. V8 is immutable.
"""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated'
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9'
ORIGIN = 0x380000
BASE_HASH = '7dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10'

def sha(data):
    return hashlib.sha256(data).hexdigest()

def symbols(path):
    result = {}
    for line in subprocess.check_output(['m68k-linux-gnu-nm', '--defined-only', str(path)], text=True).splitlines():
        parts = line.split()
        if len(parts) == 3:
            result[parts[2]] = int(parts[0], 16)
    return result

base_chip = (BASE / 'chips/ssf2xjdi_training.10').read_bytes()
assert sha(base_chip) == BASE_HASH, 'Wrong V8 FINAL base'
old = symbols(BASE / 'payload.elf')
previous = (BASE / 'payload.bin').read_bytes()
s = (BASE / 'ssf2x_training_avalaunch_v8.s').read_text()
s = s.replace('68000 training v5: compact legible menu and live unpadded charge states.',
              '68000 training v9 candidate: HUD-style menu overlay, no full-screen video takeover.', 1)
s = s.replace('Coin hold >30f opens; Coin hold >=10f closes, following current FBNeo training-mode defaults.',
              'P1 Start hold >30 native ticks and release opens; hold >=10 and release closes.', 1)

# Disable the old native-object erase and CPS-B layer-control write. Preserve even
# the old local label addresses; unreachable padding cannot affect gameplay.
lo = s.index('training_menu_background_v5:\n')
hi = s.index('training_poll_ui_v5:\n', lo)
first_pad = (old['.black_hide_native_objects'] - old['training_menu_background_v5'] - 2) // 2
last_pad = (old['training_poll_ui_v5'] - old['.black_hide_native_objects']) // 2
s = s[:lo] + f'''training_menu_background_v5:
        /* V9: never blank native tilemaps or native object records. */
        rts
        .rept {first_pad}
        nop
        .endr
.black_hide_native_objects:
        .rept {last_pad}
        nop
        .endr

''' + s[hi:]

# The original menu input policy remains untouched. Retire only the obsolete
# black-presentation flag and restore write: no write to 804166 at open/close.
lo = s.index('training_poll_ui_v5:\n')
hi = s.index('        .align 2\n', lo)
pad = (old['.black_poll_done'] - old['training_poll_ui_v5'] - 12) // 2
s = s[:lo] + f'''training_poll_ui_v5:
        bsr.w   poll_training_menu
        clr.b   0x00ff7f15       /* obsolete full-screen-presentation flag */
        bra.s   .black_poll_done
        .rept {pad}
        nop
        .endr
.black_poll_done:
        rts

''' + s[hi:]

# Skip only the two oversized opaque object records; preserve all following
# addresses with padding. The native font preparation and all text stay intact.
menu_start = s.index('draw_training_menu_v7:\n')
lo = s.index('        /* Two opaque native blocks', menu_start)
hi = s.index('        move.l  #0x54524549,MENU_BUF\n', lo)
needle = bytes.fromhex('23fc5452454900ff7f20')
start_address = old['draw_training_menu_v7'] + 4
header_offset = previous.index(needle, old['draw_training_menu_v7'] - ORIGIN)
end_address = ORIGIN + header_offset
size = end_address - start_address
assert size == 56, 'Unexpected V8 background span'
s = s[:lo] + f'''        /* V9: same font/sprite path as HUD; keep the native scene visible.
         * No oversized background, no native-object clear, no layer disable.
         */
        bra.w   .v9_menu_text
        .rept {(size - 4) // 2}
        nop
        .endr
.v9_menu_text:
''' + s[hi:]

for folder in ('chips', 'romset', 'screenshots/continuity', 'validation'):
    (OUT / folder).mkdir(parents=True, exist_ok=True)
assembly = OUT / 'ssf2x_training_avalaunch_v9.s'
assembly.write_text(s)
subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', str(OUT / 'payload.o'), str(assembly)], check=True)
subprocess.run(['m68k-linux-gnu-ld', '-Ttext=0x380000', '-e', 'training_wrapper', '-o', str(OUT / 'payload.elf'), str(OUT / 'payload.o')], check=True)
new = symbols(OUT / 'payload.elf')
for key, value in old.items():
    assert key in new and new[key] == value, ('fixed-symbol', key, hex(value), new.get(key))
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', str(OUT / 'payload.elf'), str(OUT / 'payload.bin')], check=True)
payload = (OUT / 'payload.bin').read_bytes()
assert len(payload) == len(previous) == 9812
spans = [
    (old['training_menu_background_v5'], old['training_poll_ui_v5'], 'remove-native-layer-disable-and-native-object-erase'),
    (old['training_poll_ui_v5'], old['.black_poll_done'] + 2, 'retire-full-screen-restore-only-preserve-original-input-policy'),
    (start_address, end_address, 'remove-two-oversized-opaque-backplates'),
]
allowed = set()
for lo, hi, _ in spans:
    allowed.update(range(lo - ORIGIN, hi - ORIGIN))
changed = [i for i, (a, b) in enumerate(zip(previous, payload)) if a != b]
assert changed and set(changed) <= allowed, 'Non-video byte changed'
assert payload[old['draw_boxer_hud_fast_v7'] - ORIGIN:] == previous[old['draw_boxer_hud_fast_v7'] - ORIGIN:]
assert payload[0:old['training_menu_background_v5'] - ORIGIN] == previous[0:old['training_menu_background_v5'] - ORIGIN]

cpu_order = bytearray(b'\xff' * 0x80000)
cpu_order[:len(payload)] = payload
raw = bytearray(cpu_order)
raw[0::2], raw[1::2] = bytes(cpu_order[1::2]), bytes(cpu_order[0::2])
(OUT / 'chips/ssf2xjdi_training.10').write_bytes(raw)
for name in ('sfxjdi.03c', 'sfxjdi.04a'):
    shutil.copy2(BASE / 'chips' / name, OUT / 'chips' / name)
    assert (OUT / 'chips' / name).read_bytes() == (BASE / 'chips' / name).read_bytes()
image = bytearray((BASE / 'ssf2xjdi_training_cpu.bin').read_bytes())
image[ORIGIN:ORIGIN + 0x80000] = cpu_order
(OUT / 'ssf2xjdi_training_cpu.bin').write_bytes(image)
with zipfile.ZipFile(BASE / 'romset/ssf2xjr1d.zip') as src, zipfile.ZipFile(OUT / 'romset/ssf2xjr1d.zip', 'w', zipfile.ZIP_DEFLATED) as dst:
    for name in src.namelist():
        dst.writestr(name, raw if name == 'ssf2xjdi_training.10' else src.read(name))
for name in ('mame_avalaunch_loader.lua', 'mame_v8_palette_monitor.lua', 'mame_v8_super_hud_validate.lua', 'mame_v8_position_stun_validate.lua'):
    shutil.copy2(BASE / name, OUT / name)
manifest = json.loads((BASE / 'PATCH_MANIFEST_V8.json').read_text())
manifest.update({
    'version': 9,
    'status': 'CANDIDATE_PENDING_MAME_QA_AND_PHYSICAL_BOARD_CONFIRMATION',
    'payload_bytes': len(payload),
    'rom10_sha256': sha(raw),
    'rom10_crc32': f'{zlib.crc32(raw) & 0xffffffff:08X}',
    'base_v8_final_rom10_sha256': BASE_HASH,
    'signature': '0x5458 (V8 state-compatible; no new scratch/state)',
    'all_original_symbols_and_entrypoints_preserved': True,
    'non_video_bytes_byte_identical_to_v8_final': True,
    'hud_font_input_controls_combat_byte_identical_to_v8_final': True,
    'changed_payload_bytes': len(changed),
    'video_only_patch_spans': [{'start': f'{lo:06X}', 'end_exclusive': f'{hi:06X}', 'purpose': why} for lo, hi, why in spans],
    'menu_background': {
        'type': 'none: native scene remains visible behind white/green outlined menu text',
        'records': 0,
        'native_layers_disabled': False,
        'native_objects_erased': False,
        'oversized_blocks_used': False,
        'graphics_modified': False,
    },
    'physical_board_validation': 'NOT_YET_TESTED: MAME success is not hardware confirmation',
})
manifest['input_hold']['worst_case_dummy_menu_objects'] = 79
(OUT / 'PATCH_MANIFEST_V9.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + '\n')
assert sha((BASE / 'chips/ssf2xjdi_training.10').read_bytes()) == BASE_HASH
print(f'V9_BUILD_OK bytes={len(payload)} changed_video_bytes={len(changed)} fixed_symbols={len(old)}')
print('ROM10_SHA256=' + manifest['rom10_sha256'])
print('ROM10_CRC32=' + manifest['rom10_crc32'])
print('HUD_COMBAT_INPUT_FONT_UNCHANGED=1 ONLY_ROM10_DIFFERS=1 V8_FINAL_UNTOUCHED=1')
