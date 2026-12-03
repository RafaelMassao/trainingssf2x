#!/usr/bin/env python3
"""Package and preserve the tested Avalaunch branch, without modifying source dumps."""
from pathlib import Path
import hashlib
import shutil
import zipfile
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v3'
DELIVERY=OUT/'delivery'
DELIVERY.mkdir(exist_ok=True)
checks={
 'MAME_AVALAUNCH_BASE_VALIDATION.log':'AVALAUNCH_BASE_VALIDATION_COMPLETE reset_boot=1 fight=1 boxer=1 training_signature=0',
 'MAME_AVALAUNCH_INPUT_VALIDATION.log':'INPUT_VALIDATION_COMPLETE failures=0 attacks_open=0 jumps_open=0 position_pin_used=0 input_only=1',
 'MAME_AVALAUNCH_GAMEPLAY_VALIDATION.log':'GAMEPLAY_VALIDATION_COMPLETE positions=3 always_hits=1 never_hits=10 never_max_meter=0 input_only=1',
 'MAME_AVALAUNCH_TABS_VALIDATION.log':'VALIDATION_COMPLETE checkpoints=24 age=750',
 'MAME_AVALAUNCH_CONTINUITY.log':'PASS: 60 consecutive Avalaunch rendered frames preserve TREINO glyph pixels.',
}
for name,marker in checks.items():
    text=(OUT/name).read_text()
    assert marker in text,name+' lacks success marker'
    assert 'LUA ERROR' not in text and 'FAIL ' not in text and 'TIMEOUT' not in text and 'Fatal error' not in text,name+' contains failure'
assert hashlib.sha256(Path('/home/ubuntu/upload/ssf2xjdi.zip').read_bytes()).hexdigest()=='6ff77f0c4e37f5aae39b331d31f3e88a7398d9737f4768e92b20149e2882f6c0'
selected=['v3-final-treino','v3-final-boxer','v3-input-menu-blocked','v3-position-esquerda','v3-position-direita','v3-position-meio','v3-boxer-hud-charged']
for name in selected:
    image=Image.open(OUT/'screenshots'/f'{name}.png')
    image.resize((image.width*3,image.height*3),Image.Resampling.NEAREST).save(OUT/'screenshots'/f'{name}-3x.png')

chip_names=['sfxjdi.03c','sfxjdi.04a','ssf2xjdi_training.10']
chip_manifest=''.join(hashlib.sha256((OUT/'chips'/name).read_bytes()).hexdigest()+'  chips/'+name+'\n' for name in chip_names)
(OUT/'SHA256SUMS_CHIPS.txt').write_text(chip_manifest)
for name in chip_names:
    assert (OUT/'chips'/name).stat().st_size==0x80000

# Remove an unused stock-encrypted-driver ZIP left by the initial configuration probe.
(OUT/'romset/ssf2xjr1.zip').unlink(missing_ok=True)
base_files={
 'README_AVALAUNCH.md':OUT/'README_AVALAUNCH.md',
 'SHA256SUMS_CHIPS.txt':OUT/'SHA256SUMS_CHIPS.txt',
 'PATCH_MANIFEST.json':OUT/'PATCH_MANIFEST.json',
 'source/ssf2x_training_avalaunch.s':OUT/'ssf2x_training_avalaunch.s',
}
for name in chip_names:base_files['chips/'+name]=OUT/'chips'/name
for name in checks:base_files['validation/'+name]=OUT/name
for name in ['v3-final-treino-3x.png','v3-boxer-hud-charged-3x.png','v3-position-direita-3x.png']:
    base_files['screenshots/'+name]=OUT/'screenshots'/name

mame_files=dict(base_files)
mame_files['romset/ssf2xjr1d.zip']=OUT/'romset/ssf2xjr1d.zip'
for name in ['mame_avalaunch_loader.lua','mame_avalaunch_input_validate.lua','mame_avalaunch_gameplay_validate.lua','mame_avalaunch_tabs_validate.lua']:
    mame_files[name]=OUT/name
mame_files['ssf2xjdi_training_cpu.bin']=OUT/'ssf2xjdi_training_cpu.bin'
mame_files['validation/headless_dependency/qsound_hle.zip']=ROOT/'prototypes/ssf2xjr1/roundtrip_roms/qsound_hle.zip'
for output_name,top,files in [
 ('SSF2X_AVALAUNCH_TREINO_V3_CANDIDATO_CHIPS.zip','SSF2X_AVALAUNCH_V3_CHIPS',base_files),
 ('SSF2X_AVALAUNCH_TREINO_V3_MAME_VALIDADO.zip','SSF2X_AVALAUNCH_V3_MAME',mame_files),
]:
    output=DELIVERY/output_name
    with zipfile.ZipFile(output,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as archive:
        for name,path in sorted(files.items()):
            assert path.is_file() and path.stat().st_size>0
            archive.write(path,top+'/'+name)
        archive.writestr(top+'/screenshots/continuity/',b'')
    with zipfile.ZipFile(output) as archive:
        assert archive.testzip() is None
        for name in chip_names:
            assert archive.getinfo(top+'/chips/'+name).file_size==0x80000
    sha=hashlib.sha256(output.read_bytes()).hexdigest()
    output.with_suffix('.sha256').write_text(sha+'  '+output.name+'\n')
    print('DELIVERY',output,'bytes',output.stat().st_size,'sha256',sha)

snapshot=OUT.parent/'training_menu_avalaunch_v3_validated'
assert not snapshot.exists(),'Do not overwrite an existing validated snapshot'
shutil.copytree(OUT,snapshot,ignore=shutil.ignore_patterns('delivery'))
shutil.copy2(ROOT/'AVALAUNCH_WORK_STATE.md',snapshot/'AVALAUNCH_WORK_STATE.md')
shutil.copy2(ROOT/'ROM_HACK_PROGRESS.md',snapshot/'ROM_HACK_PROGRESS.md')
shutil.copytree(ROOT/'tools',snapshot/'tools')
shutil.copytree(ROOT/'prototypes/ssf2xjr1/avalaunch_analysis',snapshot/'analysis')
print('PRESERVED',snapshot)
