#!/usr/bin/env python3
"""Apply validated 68000 training hooks to the user's Avalaunch chips, without encryption."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v3'
INPUT = Path('/home/ubuntu/upload/ssf2xjdi.zip')
ORIGINAL = Path('/home/ubuntu/upload/ssf2xj.zip')
SOURCE = ROOT / 'prototypes/ssf2xjr1/training_menu_v3_validated/ssf2x_training_wrapper.s'
OUT.mkdir(parents=True, exist_ok=True)
(OUT / 'chips').mkdir(exist_ok=True)
(OUT / 'screenshots/continuity').mkdir(parents=True, exist_ok=True)
(OUT / 'romset').mkdir(exist_ok=True)

def swapped(raw):
    assert len(raw) % 2 == 0
    output = bytearray(len(raw))
    output[0::2], output[1::2] = raw[1::2], raw[0::2]
    return output

def sha(data):
    return hashlib.sha256(data).hexdigest()

shutil.copy2(SOURCE, OUT / 'ssf2x_training_avalaunch.s')
subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', str(OUT / 'payload.o'), str(OUT / 'ssf2x_training_avalaunch.s')], check=True)
subprocess.run(['m68k-linux-gnu-ld', '-Ttext=0x380000', '-e', 'training_wrapper', '-o', str(OUT / 'payload.elf'), str(OUT / 'payload.o')], check=True)
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', str(OUT / 'payload.elf'), str(OUT / 'payload.bin')], check=True)
payload = (OUT / 'payload.bin').read_bytes()
assert payload == (ROOT / 'prototypes/ssf2xjr1/training_menu_v3_validated/ssf2x_training_wrapper.bin').read_bytes()
assert len(payload) == 3188
symbols = {}
for line in subprocess.check_output(['m68k-linux-gnu-nm', '--defined-only', str(OUT / 'payload.elf')], text=True).splitlines():
    parts = line.split()
    if len(parts) == 3:
        symbols[parts[2]] = int(parts[0], 16)

names = ['sfxjdi.03c', 'sfxjdi.04a', 'sfxjdi.05', 'sfxjdi.06a', 'sfxjdi.07', 'sfxjdi.08']
base = bytearray(b'\xff' * 0x400000)
original_raw = {}
with zipfile.ZipFile(INPUT) as archive, zipfile.ZipFile(ORIGINAL) as original:
    assert set(archive.namelist()) == set(names), 'Unexpected Avalaunch ZIP contents'
    for i, name in enumerate(names):
        raw = archive.read(name)
        assert len(raw) == 0x80000
        original_raw[name] = raw
        base[i * 0x80000:(i + 1) * 0x80000] = swapped(raw)
    rom9 = original.read('sfx.09')
    assert len(rom9) == 0x80000
    base[0x300000:0x380000] = swapped(rom9)
    original_files = {name: original.read(name) for name in original.namelist()}

(OUT / 'ssf2xjdi_base_cpu.bin').write_bytes(base)
image = bytearray(base)
hooks = []
for address in (0x19a8, 0x19de):
    expected = bytes.fromhex('4eb900010efc')
    assert image[address:address + 6] == expected, f'IRQ hook mismatch {address:06x}'
    replacement = bytes.fromhex('4eb900380000')
    image[address:address + 6] = replacement
    hooks.append({'address': hex(address), 'original': expected.hex(), 'patch': replacement.hex(), 'symbol': 'training_wrapper'})
for symbol, address, expected in [
    ('training_stun_gate', 0x7f06e, bytes.fromhex('4a6e01f26702')),
    ('training_input_gate', 0x1c12, bytes.fromhex('303900804000')),
    ('training_aux_input_gate', 0x1c26, bytes.fromhex('303900804010')),
    ('training_core_input_gate', 0xe9972, bytes.fromhex('303900804000')),
    ('training_core_aux_input_gate', 0xe9986, bytes.fromhex('303900804010')),
]:
    assert image[address:address + 6] == expected, f'Hook mismatch {address:06x}'
    target = symbols[symbol]
    assert 0x380000 <= target < 0x380000 + len(payload)
    replacement = bytes.fromhex('4ef9') + target.to_bytes(4, 'big')
    image[address:address + 6] = replacement
    hooks.append({'address': hex(address), 'original': expected.hex(), 'patch': replacement.hex(), 'symbol': symbol})
image[0x380000:0x380000 + len(payload)] = payload
allowed = {i for h in hooks for i in range(int(h['address'], 16), int(h['address'], 16) + 6)}
allowed.update(range(0x380000, 0x380000 + len(payload)))
changed = {i for i, (a, b) in enumerate(zip(base, image)) if a != b}
assert changed <= allowed, 'Unexpected image changes'
assert image[0x19a2:0x19a8] == base[0x19a2:0x19a8]
assert image[0x19d8:0x19de] == base[0x19d8:0x19de]
assert image[0x100000:0x380000] == base[0x100000:0x380000]
(OUT / 'ssf2xjdi_training_cpu.bin').write_bytes(image)
new_raw = {}
for i, name in enumerate(names):
    raw = bytes(swapped(image[i * 0x80000:(i + 1) * 0x80000]))
    new_raw[name] = raw
    if i < 2:
        assert raw != original_raw[name]
        (OUT / 'chips' / name).write_bytes(raw)
    else:
        assert raw == original_raw[name], 'Unexpected change to Avalaunch chip ' + name
new_raw['ssf2xjdi_training.10'] = bytes(swapped(image[0x380000:0x400000]))
(OUT / 'chips/ssf2xjdi_training.10').write_bytes(new_raw['ssf2xjdi_training.10'])

# Partial user-facing ZIP: only chips changed relative to the supplied Avalaunch board.
with zipfile.ZipFile(OUT / 'SSF2X_AVALAUNCH_TREINO_V3_CHIPS.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
    for name in ['sfxjdi.03c', 'sfxjdi.04a', 'ssf2xjdi_training.10']:
        archive.writestr(name, new_raw[name])

# Complete MAME sets use the native dead-board/Phoenix driver, never normal decryption.
# The canonical Phoenix key is FF*20 and only instructs MAME to skip program decryption.
# ROM9 was not supplied in the new ZIP: use the user's original sfx.09 for this test,
# preserve it exactly, and do not substitute a downloaded Phoenix ROM9.
main_names = {name.replace('sfxjdi', 'sfxj') for name in names} | {'sfx.09'}
common = {name: raw for name, raw in original_files.items() if name not in main_names}
common['phoenix.key'] = bytes([255]) * 20
for directory, chip_source in [('baseline_romset', original_raw), ('romset', new_raw)]:
    (OUT / directory).mkdir(exist_ok=True)
    files = dict(common)
    for name in names:
        files[name.replace('sfxjdi', 'sfxjd')] = chip_source[name]
    files['sfxd.09'] = rom9
    if directory == 'romset':
        files['ssf2xjdi_training.10'] = new_raw['ssf2xjdi_training.10']
    with zipfile.ZipFile(OUT / directory / 'ssf2xjr1d.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for name, raw in files.items():
            archive.writestr(name, raw)

manifest = {
    'input_zip_sha256': sha(INPUT.read_bytes()),
    'original_zip_sha256': sha(ORIGINAL.read_bytes()),
    'payload_bytes': len(payload), 'payload_address': '0x380000',
    'encryption_used': False, 'word_swap': True,
    'hooks': hooks, 'changed_cpu_bytes': len(changed),
    'changed_existing_chips': names[:2],
    'unchanged_avalaunch_chips': names[2:],
    'rom9_unchanged': True,
    'rom9_source': 'Original user dump /home/ubuntu/upload/ssf2xj.zip, not supplied in Avalaunch ZIP',
    'mame_driver': 'ssf2xjr1d/dead_cps2',
    'input_chip_sha256': {n: sha(b) for n, b in original_raw.items()},
    'output_chip_sha256': {n: sha(b) for n, b in new_raw.items()},
}
(OUT / 'PATCH_MANIFEST.json').write_text(json.dumps(manifest, indent=2) + '\n')
files = [OUT / 'SSF2X_AVALAUNCH_TREINO_V3_CHIPS.zip', OUT / 'ssf2xjdi_training_cpu.bin',
         OUT / 'chips/sfxjdi.03c', OUT / 'chips/sfxjdi.04a', OUT / 'chips/ssf2xjdi_training.10']
(OUT / 'SHA256SUMS.txt').write_text(''.join(sha(p.read_bytes()) + '  ' + p.relative_to(OUT).as_posix() + '\n' for p in files))
print('BUILD_AVALAUNCH_OK', OUT)
print('ENCRYPTION_USED=0 PAYLOAD_BYTES=' + str(len(payload)))
for h in hooks:
    print('HOOK', h['address'], h['original'], '->', h['patch'])
print('PRESERVED_AVALAUNCH_CHIPS=' + ','.join(names[2:]))
print('PRESERVED_ROM9=1 ALLOWED_DIFF_ONLY=1')
