#!/usr/bin/env python3
"""Verify overlay bytes and run its bundled validator with Linux MAME0.264.
This does NOT execute Windows mame.exe or claim Windows/board validation.
"""
from pathlib import Path
import hashlib, json, shutil, subprocess, zipfile
ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/'delivery/avalaunch_v7/SSF2X_AVALAUNCH_V7_ATUALIZACAO_MAME0264.zip'
BASE=ROOT/'windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS'
TEST=Path('/tmp/SSF2X v7 validacao Windows com espacos')
SHA='f95d10635b2ab03a23a62b052cee9234ed367e491d3987427025a36a353a1f5d'
assert ARCHIVE.is_file() and not TEST.exists()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def configs():return {str(p.relative_to(TEST)):digest(p) for p in (TEST/'config').rglob('*') if p.is_file()}
shutil.copytree(BASE,TEST)
real_config_fixture=ROOT/'windows_v4_build/teste extraido com espacos/SSF2X_AVALAUNCH_V4_WINDOWS/config'
shutil.copytree(real_config_fixture,TEST/'config',dirs_exist_ok=True)
before=configs()
assert len(before)>=3
with zipfile.ZipFile(ARCHIVE)as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('treino/chips/ssf2xjdi_training.10')).hexdigest()==SHA
    assert all(not Path(n).is_absolute() and '..' not in Path(n).parts for n in z.namelist())
    z.extractall(TEST)
assert configs()==before
assert digest(TEST/'treino/chips/ssf2xjdi_training.10')==SHA
assert (TEST/'treino/mame_v7_palette_monitor.lua').is_file()
launcher=(TEST/'INICIAR_TREINO.bat').read_text()
assert 'Avalaunch v7' in launcher and '-sound none' in launcher
qa=TEST/'_qa_v7_linux';qa.mkdir()
(qa/'cfg').mkdir();(qa/'nvram').mkdir()
(TEST/'treino/screenshots/continuity').mkdir(parents=True,exist_ok=True)
command=['/usr/games/mame','ssf2xjr1d','-rompath',str(TEST/'roms')+';'+str(TEST/'dependencia_HLE_SEM_SOM_NAO_GRAVAR'),
         '-cfg_directory',str(qa/'cfg'),'-nvram_directory',str(qa/'nvram'),
         '-autoboot_script',str(TEST/'treino/validar_controles.lua'),'-autoboot_delay','0',
         '-nothrottle','-video','none','-sound','none','-skip_gameinfo','-seconds_to_run','120']
print('ZIP_CRC_HASH_AND_EXISTING_CONFIG_PRESERVATION_PASS',flush=True)
with (qa/'packaged-validator.log').open('w')as log:
    result=subprocess.run(command,cwd=TEST,stdout=log,stderr=subprocess.STDOUT,timeout=180)
text=(qa/'packaged-validator.log').read_text()
assert result.returncode==0 and 'INPUT_VALIDATION_COMPLETE failures=0' in text
assert not any(x in text for x in ('LUA ERROR','VALIDATION_FAILURE','NATIVE_PALETTE_CONFLICT','NATIVE_PREFIX_INVARIANT_FAILURE','\nFAIL '))
assert configs()==before
proof={'rom10_sha256':SHA,'archive_sha256':digest(ARCHIVE),'zip_crc_pass':True,
       'extracted_over_existing_windows_package':True,'path_with_spaces':str(TEST),
       'existing_config_files_preserved':len(before),'bundled_validator_passed':True,
       'config_fixture_source':'three real cfg/eeprom files from previous MAME QA, not user controller files',
       'both_physical_bank_monitor_loaded':True,'execution_platform':'Linux ARM64 MAME0.264',
       'windows_executable_tested':False,'board_tested':False}
out=ROOT/'delivery/avalaunch_v7/V7_EXTRACTED_PACKAGE_PROOF.json'
out.write_text(json.dumps(proof,indent=2)+'\n')
print('V7_EXTRACTED_PACKAGE_PASS '+json.dumps(proof),flush=True)
print(text[-1800:],flush=True)
