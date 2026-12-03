#!/usr/bin/env python3
"""Prepare or finish the validated SSF2X v3 delivery without touching original ROMs."""
from pathlib import Path
import hashlib
import shutil
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / 'prototypes/ssf2xjr1/training_candidate_v3'
PACKAGE = CANDIDATE / 'delivery/SSF2X_TREINO_V3'
MODE = sys.argv[1] if len(sys.argv) > 1 else 'prepare'

if MODE == 'prepare':
    for directory in ['rom_images', 'romset', 'source', 'validation', 'screenshots']:
        (PACKAGE / directory).mkdir(parents=True, exist_ok=True)
    (PACKAGE / 'validation/headless_dependency').mkdir(exist_ok=True)
    shutil.copy2(ROOT / 'prototypes/ssf2xjr1/roundtrip_roms/qsound_hle.zip',
                 PACKAGE / 'validation/headless_dependency/qsound_hle.zip')
    shutil.copy2(CANDIDATE / 'ssf2xjr1.zip', PACKAGE / 'romset/ssf2xjr1.zip')
    for filename in ['ssf2xjr1_training_ROM3.bin', 'ssf2xjr1_training_ROM4.bin',
                     'ssf2xjr1_training_ROM10.bin', 'ssf2xjr1_training_decrypted.bin']:
        shutil.copy2(CANDIDATE / filename, PACKAGE / 'rom_images' / filename)
    for filename in ['ssf2x_training_wrapper.s', 'ssf2x_training_wrapper.bin',
                     'ssf2x_training_wrapper.elf']:
        shutil.copy2(CANDIDATE / filename, PACKAGE / 'source' / filename)
    original = (ROOT / 'tools/mame_training_input_validate.lua').read_text()
    body = original.split('local port=', 1)[1]
    body = body.replace("root..'screenshots/'..n..'.png'", "root..'screenshots/portable-'..n..'.png'")
    header = """-- Portable reproduction of the final input-only proof; no position pin.
local source=debug.getinfo(1,'S').source
local here=source:sub(2):gsub('\\\\','/'):match('^(.*[/])') or './'
local root=here..'../'
dofile(root..'mame_rom10_loader.lua')
local cpu=manager.machine.devices[':maincpu']
local p=cpu.spaces['program']
local port="""
    (PACKAGE / 'validation/mame_input_validate.lua').write_text(header + body)
    print('PREPARED', PACKAGE)
elif MODE == 'finish':
    portable_log = CANDIDATE / 'MAME_PORTABLE_LOADER_VALIDATION.log'
    log = portable_log.read_text()
    assert 'SSF2X_TREINO_V3_LOADED' in log
    assert 'INPUT_VALIDATION_COMPLETE failures=0 attacks_open=0 jumps_open=0 position_pin_used=0 input_only=1' in log
    assert 'FAIL ' not in log and 'LUA ERROR' not in log and 'INPUT_TIMEOUT' not in log
    for filename in ['BUILD.log', 'MAME_TABS_VALIDATION.log', 'MAME_TABS_CONTINUITY.log',
                     'MAME_GAMEPLAY_VALIDATION.log', 'MAME_INPUT_VALIDATION.log',
                     'MAME_PORTABLE_LOADER_VALIDATION.log']:
        shutil.copy2(CANDIDATE / filename, PACKAGE / 'validation' / filename)
    for image in (CANDIDATE / 'screenshots').glob('*.png'):
        if image.name.endswith('-3x.png') or image.name in {
            'v3-final-treino.png', 'v3-final-boxer.png', 'v3-input-menu-blocked.png',
            'v3-position-esquerda.png', 'v3-position-direita.png', 'v3-position-meio.png',
            'v3-boxer-hud-charged.png', 'v3-stun-sempre-hit.png', 'v3-stun-nunca-hit.png'}:
            shutil.copy2(image, PACKAGE / 'screenshots' / image.name)
    files = sorted(p for p in PACKAGE.rglob('*') if p.is_file() and p.name != 'SHA256SUMS.txt')
    manifest = ''.join(hashlib.sha256(p.read_bytes()).hexdigest() + '  ' + p.relative_to(PACKAGE).as_posix() + '\n' for p in files)
    (PACKAGE / 'SHA256SUMS.txt').write_text(manifest)
    destination = CANDIDATE.parent / 'training_menu_v3_validated'
    assert not destination.exists(), 'Preserved snapshot already exists; do not overwrite it'
    destination.mkdir()
    for item in CANDIDATE.iterdir():
        if item.name in {'delivery', 'tests'}:
            continue
        if item.is_dir():
            shutil.copytree(item, destination / item.name)
        else:
            shutil.copy2(item, destination / item.name)
    shutil.copy2(ROOT / 'V3_WORK_STATE.md', destination / 'V3_WORK_STATE.md')
    shutil.copy2(ROOT / 'ROM_HACK_PROGRESS.md', destination / 'ROM_HACK_PROGRESS.md')
    shutil.copytree(ROOT / 'tools', destination / 'tools')
    (destination / 'delivery_loader').mkdir()
    shutil.copy2(PACKAGE / 'mame_rom10_loader.lua', destination / 'delivery_loader/mame_rom10_loader.lua')
    shutil.copy2(PACKAGE / 'README.md', destination / 'delivery_loader/README.md')
    output = CANDIDATE / 'delivery/SSF2X_TREINO_V3_MAME_VALIDADO.zip'
    with zipfile.ZipFile(output, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for item in sorted(PACKAGE.rglob('*')):
            if item.is_file():
                archive.write(item, Path(PACKAGE.name) / item.relative_to(PACKAGE))
    with zipfile.ZipFile(output) as archive:
        assert archive.testzip() is None, 'ZIP integrity check failed'
        assert 'SSF2X_TREINO_V3/mame_rom10_loader.lua' in archive.namelist()
        assert 'SSF2X_TREINO_V3/romset/ssf2xjr1.zip' in archive.namelist()
    sha = hashlib.sha256(output.read_bytes()).hexdigest()
    output.with_suffix('.sha256').write_text(sha + '  ' + output.name + '\n')
    print('PRESERVED', destination)
    print('DELIVERY', output)
    print('BYTES', output.stat().st_size)
    print('SHA256', sha)
else:
    raise SystemExit('Use prepare or finish')
