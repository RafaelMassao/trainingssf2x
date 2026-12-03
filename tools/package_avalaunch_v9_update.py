#!/usr/bin/env python3
"""Deliver one MAME-checked V9 candidate. Physical-board success is NOT claimed."""
from pathlib import Path
import csv
import hashlib
import json
import re
import shutil
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
R = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9'
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated'
D = ROOT / 'delivery/avalaunch_v9'
SNAP = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked'
EXPECTED = '6c6bed5f4ea8c6af41af6edae30700ce32a1b13df64062014a591b503f7f4292'
V8 = '7dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10'

def sha(data):
    return hashlib.sha256(data).hexdigest()

def load(name):
    return json.loads((R / name).read_text())

def save(name, data):
    (R / name).write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n')

raw = (R / 'chips/ssf2xjdi_training.10').read_bytes()
assert len(raw) == 524288 and sha(raw) == EXPECTED
assert sha((BASE / 'chips/ssf2xjdi_training.10').read_bytes()) == V8
manifest = load('PATCH_MANIFEST_V9.json')
assert manifest['rom10_sha256'] == EXPECTED and manifest['changed_payload_bytes'] == 136
regression = load('V9_REGRESSION_PROOF.json')
assert regression['rom10_sha256'] == EXPECTED and regression['overall'] == 'PASS'
assert len(regression['tests']) == 6 and all(v == 'PASS' for v in regression['tests'].values())
pixels = load('V9_RENDERED_PIXEL_PROOF.json')
assert pixels['rom10_sha256'] == EXPECTED and pixels['hud_continuity_frames'] == pixels['menu_continuity_frames'] == 60
assert all(pixels['rendered_video_charge_digits'].values())
direction = load('validation/direction/v8_direction_validation.json')
assert direction['passed'] and direction['tested8'] == 8
for key in ('manual_release', 'menu_block', 'p1_preserved', 'p2_buttons', 'capture_confirm', 'capture_cancel', 'capture_neutral', 'coin_credit_only'):
    assert direction[key] == 1, key
ui = (R / 'UI_OVERLAY_V9.log').read_text()
assert 'INPUT_VALIDATION_COMPLETE failures=0' in ui
match = re.search(r'V9_VIDEO_PRESERVATION_PASS readback_frames=(\d+) native_bank1_min=(\d+) native_bank2_min=(\d+) marker702_unchanged=1 disabled_video_opcodes_verified=1', ui)
assert match and int(match[1]) >= 60 and int(match[2]) > 0 and int(match[3]) > 0
for name in ('UI_OVERLAY_V9.log', 'DIRECTION_V9.log', 'SUPER_HUD_V9.log', 'POSITION_STUN_V9.log', 'TIMING_HUD_ON_V9.log', 'HUD_OFF_RESTORE_V9.log'):
    text = (R / name).read_text()
    assert not re.search(r'VALIDATION_FAILURE|NATIVE_PALETTE_CONFLICT|NATIVE_PREFIX_INVARIANT_FAILURE|FAIL |Error running autoboot|Error in execute', text), name

combos = []
for case in ('normal-down-full', 'never-down-full'):
    log = (R / f'COMBO_SETTLED_V9_{case}.log').read_text()
    assert f'PRE_HIT_HP case={case} hp=7FFF dir_mode=2' in log
    assert f'REACTION_RESULT case={case} hits=2' in log
    delay = re.search(r'FIRST_HIT_STATE_SETTLED sample_delta=(\d+) physical_attack_timing_unchanged=1', log)
    assert delay and int(delay[1]) <= 1
    rows = list(csv.DictReader((R / 'validation' / f'combo-settled-{case}' / f'{case}.csv').open()))
    damage, refill = [], []
    last = 0x7fff
    for row in rows:
        hp, age = int(row['hp']), int(row['relative'])
        if hp < last:
            damage.append(age)
        if hp > last:
            refill.append(age)
            assert int(row['state']) in (0, 2) and int(row['p1_state']) in (0, 2)
            assert int(row['hitfreeze']) == int(row['p1_hitfreeze']) == 0
        assert int(row['menu']) == int(row['pin']) == 0
        last = hp
    assert len(damage) == 2 and damage[0] == 0 and damage[1] > 0
    assert len(refill) == 1 and refill[0] > damage[1] and last == 0x7fff
    between = [row for row in rows if 0 <= int(row['relative']) <= damage[1]]
    assert between and all(int(row['state']) == 0x0e for row in between)
    displacement = max(abs(int(row['x']) - int(rows[0]['x'])) for row in rows)
    combo = max(int(row['combo']) for row in rows)
    assert displacement > 0 and combo >= 1
    if case.startswith('never'):
        assert all(all(int(row[k]) == 0 for k in ('stun_meter', 'dizzy_flag', 'dizzy_duration')) for row in rows)
    combos.append({'case': case, 'rom10_sha256': EXPECTED, 'damage_frames_from_settled_first_hit': damage, 'safe_refill_frames': refill,
                   'native_state_continuous_between_hits': '0x0e', 'native_combo_counter': combo, 'recoil_pixels': displacement,
                   'both_actors_hitfreeze_zero_and_state_safe_at_refill': True,
                   'initial_hardware_callback_sample_delay_frames': int(delay[1]), 'physical_inputs_and_attack_timing_unchanged': True})
save('V9_TRUE_COMBO_PROOFS.json', combos)
swaps = list(csv.DictReader((R / 'validation/timing/bank_swaps.csv').open()))
assert swaps and all(int(row['latch_crossed']) == 0 and row['restored'] == row['native_shadow'] for row in swaps)
charges = list(csv.DictReader((R / 'validation/timing/charges.csv').open()))
proof = {'version': 9, 'status': 'MAME_QA_PASS_PHYSICAL_BOARD_PENDING', 'rom10_sha256': EXPECTED,
         'rom10_crc32': f'{zlib.crc32(raw) & 0xffffffff:08X}', 'rom10_bytes': len(raw),
         'base_v8_final_unchanged': True, 'only_rom10_changed': True, 'changed_video_bytes': 136,
         'ui_input_validation': 'PASS', 'native_share_readback_frames': int(match[1]),
         'native_active_objects_min_per_bank': [int(match[2]), int(match[3])], 'native_marker702_preserved': True,
         'video_write_proof_method': 'Exact instruction/byte whitelist plus physical-share and framebuffer readback; remapped write taps are not used as proof',
         'all_eight_directions_and_capture': 'PASS', 'hud_and_menu_pixel_continuity': '60 frames each',
         'rendered_hud_10_and_12': 'PASS', 'original_six_regression_tests': 'PASS', 'true_native_combos_with_safe_refill': 'PASS',
         'bank_swaps': len(swaps), 'bank_latch_crossings': 0,
         'max_bank_swap_scanlines': max(int(row['duration_lines']) for row in swaps),
         'native_ticks_per_100_video_frames_in_hud_timing_probe': int(charges[-1]['native_ticks']),
         'emulator': 'MAME 0.264 Linux ARM64, sound none; no Windows binary execution',
         'physical_board': 'NOT YET CONFIRMED by the user; candidate to address V8 black menu',
         'reversal_feature': 'DEFERRED / NOT IMPLEMENTED'}
save('V9_DELIVERY_PROOF.json', proof)
manifest['status'] = proof['status']
manifest['physical_board_validation'] = proof['physical_board']
save('PATCH_MANIFEST_V9.json', manifest)
for name in ('sfxjdi.03c', 'sfxjdi.04a'):
    assert (R / 'chips' / name).read_bytes() == (BASE / 'chips' / name).read_bytes()
with zipfile.ZipFile(BASE / 'romset/ssf2xjr1d.zip') as a, zipfile.ZipFile(R / 'romset/ssf2xjr1d.zip') as b:
    assert a.namelist() == b.namelist()
    assert [name for name in a.namelist() if a.read(name) != b.read(name)] == ['ssf2xjdi_training.10']

assert not SNAP.exists(), 'Do not overwrite a checked snapshot'
shutil.copytree(R, SNAP, ignore=shutil.ignore_patterns('diagnostic-taps-invalid', 'UI_TAP_DIAGNOSTIC_V9.log'))
D.mkdir(parents=True, exist_ok=True)
package = D / 'SSF2X_AVALAUNCH_V9_MENU_OVERLAY_ATUALIZACAO.zip'
assert not package.exists(), 'Do not overwrite a delivered package'
shutil.copy2(R / 'chips/ssf2xjdi_training.10', D / 'ssf2xjdi_training.10')
for source, dest in [('v9-menu-overlay-treino.png', 'MENU_V9_TREINO.png'), ('v9-menu-overlay-dummy.png', 'MENU_V9_DUMMY.png'), ('v8-hud-white-grey.png', 'HUD_V9.png')]:
    shutil.copy2(R / 'screenshots' / source, D / dest)
readme = f'''SSF2X AVALAUNCH V9 — MENU COMO SOBREPOSIÇÃO DO HUD
CANDIDATA TESTADA NO MAME; CONFIRMAÇÃO NA PLACA AINDA PENDENTE.

PARA A SUA PLACA, JÁ EQUIPADA COM AS ROMs 3 E 4 DE TREINO:
Atualize somente a ROM 10 com EPROM_ROM10/ssf2xjdi_training.10.
As ROMs 3 e 4 continuam byte a byte iguais à v8 e à instalação v3 anterior.
Formato da ROM 10 idêntico ao usado antes: arquivo físico de 524288 bytes,
sem header, já no byte order de gravação. CRC32 {proof['rom10_crc32']}.
SHA256 {EXPECTED}

O QUE MUDOU:
Só 136 bytes no caminho gráfico do menu. Retirados o apagamento dos sprites
nativos, a desativação do cenário e os dois blocos grandes de fundo opaco.
O menu aparece sobre o cenário, com a fonte branca/verde e contorno preto
já usados pelo HUD. Nesta candidata o menu não tem fundo opaco nem checker.
HUD e sua tarja cinza permanecem iguais. Controles, opções, oito direções,
combate, recoil, stun e reposição segura de vida não foram modificados.
Reversões continuam adiadas e não foram incluídas.

CONTROLES:
Durante a luta, segure START P1 por aproximadamente 1 segundo e SOLTE.
Cima/baixo navegam; esquerda/direita alteram valores. Cima na primeira linha
vai às guias; esquerda/direita escolhem a guia, baixo retorna às opções.
B1 altera/confirma; B2 fecha; B3 avança a guia.
DUMMY > DIRECAO: B1 entra em SEGURE MANCHE; direção P1 + B1 confirma.
Manche neutro + B1 retorna a LIVRE. B2 cancela a captura sem fechar o menu.
Ficha só concede créditos.

PARA ATUALIZAR O PACOTE MAME WINDOWS QUE VOCÊ JÁ TEM:
Feche o emulador. Extraia este ZIP DENTRO da pasta do pacote existente,
no nível de INICIAR_TREINO.bat, aceitando substituir os arquivos.
Abra INICIAR_TREINO.bat. Não há emulador novo neste ZIP e nenhuma pasta
config é substituída; seus controles/configurações ficam preservados.
O loader em treino é apenas para o MAME mapear a ROM 10. A placa não usa Lua:
menu, HUD e treinamento são código nativo 68000 na ROM.

VALIDAÇÃO:
MAME 0.264 Linux ARM64, sem som: menu/saída/input neutro, 8 direções,
captura confirmar/cancelar/neutro, posições, NUNCA/SEMPRE stun, combos reais
com recuo e reposição apenas segura, HUD 10/12 e 60 frames reais de menu
sem perda do texto. O cenário ficou visível e o marcador de sprites foi
preservado em ambos os bancos. O Windows .exe não foi executado aqui.
Isso NÃO é confirmação de correção na placa; a candidata precisa do seu
retorno sobre a apresentação física. A v8 anterior foi preservada.
'''
(D / 'LEIA_ME_V9.txt').write_text(readme)
shutil.copy2(R / 'V9_DELIVERY_PROOF.json', D / 'V9_DELIVERY_PROOF.json')
launcher = (ROOT / 'v9_menu_hud_analysis/package_reference/INICIAR_TREINO_V8.bat').read_text().replace('v8', 'v9')
with zipfile.ZipFile(package, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('LEIA_ME_PRIMEIRO.txt', readme)
    z.writestr('INICIAR_TREINO.bat', launcher.replace('\n', '\r\n'))
    z.writestr('EPROM_ROM10/ssf2xjdi_training.10', raw)
    z.writestr('treino/chips/ssf2xjdi_training.10', raw)
    z.write(R / 'romset/ssf2xjr1d.zip', 'roms/ssf2xjr1d.zip')
    z.write(R / 'mame_avalaunch_loader.lua', 'treino/mame_avalaunch_loader.lua')
    z.write(R / 'mame_v8_palette_monitor.lua', 'treino/mame_v8_palette_monitor.lua')
    z.write(R / 'mame_v9_ui_validate.lua', 'treino/validar_controles.lua')
    z.writestr('treino/screenshots/continuity/', b'')
    for name in ('MENU_V9_TREINO.png', 'MENU_V9_DUMMY.png', 'HUD_V9.png'):
        z.write(D / name, 'treino/screenshots/' + name)
    for name in ('PATCH_MANIFEST_V9.json', 'V9_DELIVERY_PROOF.json', 'V9_REGRESSION_PROOF.json', 'V9_RENDERED_PIXEL_PROOF.json', 'V9_TRUE_COMBO_PROOFS.json', 'ssf2x_training_avalaunch_v9.s', 'payload.bin', 'UI_OVERLAY_V9.log', 'DIRECTION_V9.log'):
        z.write(R / name, 'fontes/' + name)
    for name in ('build_training_avalaunch_v9.py', 'prepare_avalaunch_v9_ui_qa.py', 'run_avalaunch_v9_ui_qa.sh', 'run_avalaunch_v9_regression.sh', 'check_avalaunch_v9_pixels.py', 'prepare_avalaunch_v9_combo_qa.py', 'mame_v9_native_combo_validate.lua'):
        z.write(ROOT / 'tools' / name, 'fontes/tools/' + name)
    z.write(R / 'validation/direction/v8_direction_validation.json', 'fontes/V9_DIRECTION_PROOF.json')
    z.writestr('fontes/SHA256SUMS_ROM10_V9.txt', EXPECTED + '  ssf2xjdi_training.10\n')
with zipfile.ZipFile(package) as z:
    assert z.testzip() is None
    assert sha(z.read('EPROM_ROM10/ssf2xjdi_training.10')) == sha(z.read('treino/chips/ssf2xjdi_training.10')) == EXPECTED
    assert not any(name.startswith('config/') for name in z.namelist())
assert sha((SNAP / 'chips/ssf2xjdi_training.10').read_bytes()) == sha((D / 'ssf2xjdi_training.10').read_bytes()) == EXPECTED
assert sha((BASE / 'chips/ssf2xjdi_training.10').read_bytes()) == V8
checksums = ''.join(sha(path.read_bytes()) + '  ' + path.name + '\n' for path in sorted(D.iterdir()) if path.is_file())
(D / 'SHA256SUMS_V9.txt').write_text(checksums)
print('V9_DELIVERY_READY_ONLY_ROM10_BOARD_PENDING')
print('ROM10=' + str(D / 'ssf2xjdi_training.10'))
print('ZIP=' + str(package))
print('ROM10_SHA256=' + EXPECTED)
print('ZIP_SHA256=' + sha(package.read_bytes()))
print('MAME_ALL_QA_PASS=1 PHYSICAL_BOARD_CONFIRMED=0 V8_UNTOUCHED=1')
