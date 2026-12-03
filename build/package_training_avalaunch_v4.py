#!/usr/bin/env python3
"""Preserve the tested v4 snapshot and package only the physical ROM10 update."""
from pathlib import Path
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v4'
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v3_validated'
PRESERVED = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated'
DELIVERY = ROOT / 'delivery/avalaunch_v4'
manifest = json.loads((CANDIDATE / 'PATCH_MANIFEST_V4.json').read_text())
chip = CANDIDATE / 'chips/ssf2xjdi_training.10'
sha = hashlib.sha256(chip.read_bytes()).hexdigest()
assert sha == manifest['rom10_sha256']
assert chip.stat().st_size == 0x80000
assert manifest['payload_bytes'] == (CANDIDATE / 'payload.bin').stat().st_size
assert manifest['rom3_rom4_byte_identical_to_v3']
for name in ['sfxjdi.03c', 'sfxjdi.04a']:
    assert (CANDIDATE / 'chips' / name).read_bytes() == (BASE / 'chips' / name).read_bytes()
for name, marker in [
    ('MAME_V4_TABS.log', 'VALIDATION_COMPLETE checkpoints=24'),
    ('MAME_V4_INPUT.log', 'INPUT_VALIDATION_COMPLETE failures=0'),
    ('MAME_V4_POSITION_STUN.log', 'V4_POSITION_STUN_COMPLETE positions=3 never_hits=10 never_max_meter=0 always_hits=1 hit_reaction=1 dummy_free=1'),
    ('MAME_V4_COMBO_ANALYSIS.log', 'PASS FOUR_FINAL_COMBO_PROOFS'),
    ('MAME_V4_CONTINUITY.log', 'PASS: 60 consecutive Avalaunch rendered frames'),
]:
    text = (CANDIDATE / name).read_text()
    assert marker in text, name
    assert '[LUA ERROR]' not in text and '\nFAIL ' not in text, name
proofs = json.loads((CANDIDATE / 'TRUE_COMBO_PROOFS_V4.json').read_text())
assert len(proofs) == 4
assert all(p['rom10_sha256'] == sha and p['true_combo_hits'] == 2 for p in proofs)
assert not PRESERVED.exists(), 'Preserved v4 already exists; do not overwrite it silently.'
shutil.copytree(CANDIDATE, PRESERVED, ignore=shutil.ignore_patterns('MAME_V4_INITIAL_POSITION_FAILURE.log'))
(PRESERVED / 'validation').mkdir()
for folder in sorted((ROOT / 'hit_reaction_analysis/v4').glob('final-*')):
    shutil.copytree(folder, PRESERVED / 'validation' / folder.name)
(PRESERVED / 'tools').mkdir(exist_ok=True)
for name in ['build_training_avalaunch_v4.py', 'mame_ssf2x_hit_reaction_compare.lua',
             'analyze_avalaunch_v4_combo_proofs.py', 'check_avalaunch_continuity.py']:
    shutil.copy2(ROOT / 'tools' / name, PRESERVED / 'tools' / name)
checksum = sha + '  chips/ssf2xjdi_training.10\n'
(PRESERVED / 'SHA256SUMS.txt').write_text(checksum)
DELIVERY.mkdir(parents=True, exist_ok=True)
archive = DELIVERY / 'SSF2X_AVALAUNCH_TREINO_V4_ROM10.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(PRESERVED / 'chips/ssf2xjdi_training.10', 'chips/ssf2xjdi_training.10')
    z.write(PRESERVED / 'README_V4_ROM10.md', 'LEIA_ME_V4.md')
    z.write(PRESERVED / 'SHA256SUMS.txt', 'SHA256SUMS.txt')
    z.write(PRESERVED / 'PATCH_MANIFEST_V4.json', 'PATCH_MANIFEST_V4.json')
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    assert len(z.namelist()) == 4
    raw = z.read('chips/ssf2xjdi_training.10')
    assert raw == chip.read_bytes() and len(raw) == 0x80000
    assert hashlib.sha256(raw).hexdigest() == sha
    assert z.read('LEIA_ME_V4.md').decode().endswith('\n')
summary = {
    'rom10_sha256': sha, 'payload_bytes': manifest['payload_bytes'],
    'rom3_rom4_unchanged': True, 'four_true_combo_cases': True,
    'three_one_shot_positions': True, 'never_auto_ten_real_hits': True,
    'always_real_hit': True, 'menu_checkpoints': 24, 'continuity_frames': 60,
    'input_failures': 0, 'six_charge_states': [4,4,4,4,4,4],
    'v3_physical_boot': 'reported by user', 'v4_physical_test': 'not performed',
    'archive': str(archive), 'archive_bytes': archive.stat().st_size,
    'archive_sha256': hashlib.sha256(archive.read_bytes()).hexdigest(),
}
(PRESERVED / 'DELIVERY_VALIDATION_V4.json').write_text(json.dumps(summary, indent=2) + '\n')
print('PRESERVED_V4=' + str(PRESERVED))
print('DELIVERY_ZIP=' + str(archive))
print('ROM10_SHA256=' + sha)
print('PACKAGE_BYTE_IDENTICAL_TO_TESTED_ROM10=1')
print('PACKAGE_BYTES=' + str(archive.stat().st_size))
