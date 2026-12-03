#!/usr/bin/env python3
from pathlib import Path
import csv
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
C = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v6'
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v5_validated'
FINAL = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated'
STAGE = ROOT / 'windows_v6_update_build'
DELIVERY = ROOT / 'delivery/avalaunch_v6'
SHA = 'eeaac85e969b73a8c71bfdb88bd9aace0e097175fbdee07837f5f71a500f0ffb'
assert not FINAL.exists(), 'Validated snapshots must never be overwritten.'
assert hashlib.sha256((C / 'chips/ssf2xjdi_training.10').read_bytes()).hexdigest() == SHA
with zipfile.ZipFile(C / 'romset/ssf2xjr1d.zip') as new, zipfile.ZipFile(BASE / 'romset/ssf2xjr1d.zip') as old:
    assert new.testzip() is None and set(new.namelist()) == set(old.namelist())
    assert [n for n in old.namelist() if new.read(n) != old.read(n)] == ['ssf2xjdi_training.10']
for name, marker in (('UI_V6.log', 'INPUT_VALIDATION_COMPLETE failures=0'),
                     ('SUPER_HUD_V6.log', 'SUPER_HUD_V6_COMPLETE'),
                     ('GAMEPLAY_V6.log', 'V4_POSITION_STUN_COMPLETE'),
                     ('HUD_PIXELS_V6.log', 'V6_HUD_PIXEL_PROOF_PASS')):
    text = (C / name).read_text()
    assert marker in text and 'LUA ERROR' not in text and '\nFAIL ' not in text, name
combos = []
for folder in sorted((C / 'validation').glob('combos-*')):
    case = folder.name.removeprefix('combos-')
    rows = list(csv.DictReader((folder / (case + '.csv')).open()))
    previous = 0x7fff
    damage, refill = [], []
    for row in rows:
        hp, frame = int(row['hp']), int(row['relative'])
        if hp < previous:
            damage.append(frame)
        if hp > previous:
            refill.append(frame)
            assert int(row['state']) in (0, 2) and int(row['p1_state']) in (0, 2) and int(row['hitfreeze']) == 0
        previous = hp
    assert len(damage) == 2 and len(refill) == 1 and previous == 0x7fff
    assert all(int(row['state']) == 14 for row in rows if damage[0] < int(row['relative']) <= damage[1])
    assert 'LUA ERROR' not in (folder / (case + '.log')).read_text()
    combos.append({'case': case, 'damage_frames': damage, 'refill_frames': refill, 'true_combo_hits': 2})
assert len(combos) == 2
(C / 'V6_TRUE_COMBO_PROOFS.json').write_text(json.dumps(combos, indent=2) + '\n')
FINAL.mkdir(parents=True)
for file in C.rglob('*'):
    if file.is_file() and 'INITIAL_' not in file.name:
        target = FINAL / file.relative_to(C)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(file, target)
for name in ('build_training_avalaunch_v6.py', 'create_mame_v6_validators.py', 'check_avalaunch_v6_hud_pixels.py', 'inspect_cps2_native_patterns_v6.py'):
    (FINAL / 'tools').mkdir(exist_ok=True)
    shutil.copy2(ROOT / 'tools' / name, FINAL / 'tools' / name)
shutil.copy2(ROOT / 'HUD_V6_CONTRAST_REVIEW.md', FINAL / 'HUD_V6_CONTRAST_REVIEW.md')
readme = '''SSF2X AVALAUNCH V6 — HUD COMPACTO E TARJA AZUL
================================================

Atualização para o pacote Windows MAME 0.264 que você já está usando.
Não contém outro emulador e não deve ser extraída em uma pasta vazia.

COMO APLICAR
1. Feche o MAME e guarde uma cópia da pasta atual com a v5.
2. Extraia TODO o conteúdo deste ZIP dentro da pasta que contém INICIAR_TREINO.bat.
   Confirme a substituição. As pastas roms/ e treino/ devem se juntar às existentes.
3. Abra INICIAR_TREINO.bat. Continua SEM SOM. Seus controles não são substituídos.

O HUD
- Removido o título BOXER P1/P2. Os nomes originais do jogo continuam.
- As seis cargas continuam em duas colunas, com três linhas de 12 pixels.
- Indicadores mais altos: primeira linha em y48, segunda y60, terceira y72 na tela.
- Tarja azul escura atrás de cada coluna, usando padrão nativo do próprio jogo.
- Metade dos pixels do padrão é azul; metade é transparente e deixa o cenário aparecer.
  É uma simulação por pixels vazados, não uma mistura RGB de 50%.
  O padrão é estático: não usa alternância de frames para simular transparência.
- Não alterei paletas de lutadores/cenário. A tarja reutiliza a paleta azul já existente.
- HUD continua sem zeros à esquerda e com estados reais 10/12 do Crazy Buffalo.

O QUE FICOU IGUAL
Menu preto da v5, navegação, vida/super, impactos/recuo, combos, anti-dizzy e posições
iniciais aplicadas uma única vez. Os helpers de gameplay/menu são byte idênticos à v5.
Só ROM10 mudou. ROM3/4, gráficos, áudio e todos os demais chips permanecem iguais.
O loader Lua faz somente a carga da ROM10 para o driver do MAME; o HUD/tarja são 68000.

CONTROLES
Durante a luta, segure a ficha P1 (tecla 5 por padrão) por mais de 30 frames e solte.
Cima/baixo escolhe linha; cima na primeira linha foca as guias; esquerda/direita troca
ou altera valores; B1 muda; B2 fecha; B3 avança guia. TAB configura o controle; ESC sai.
O VERIFICAR_PACOTE.bat existente permanece válido e é opcional.

VALIDAÇÃO DESTA VERSÃO
MAME 0.264 Linux: HUD/tarja visíveis; 60 frames consecutivos preservam letras e padrão;
10/12 nativos comprovados; menu e saída seguros; três posições e movimento livre;
NUNCA com dez golpes reais; SEMPRE em um golpe; dois combos verdadeiros de dois hits,
NORMAL-FULL e NUNCA-FULL, com reposição de vida apenas depois da reação.
Capturas reais em cenário normal e cenário claro incluídas na pasta treino/screenshots.
A v5 foi confirmada por você no Windows. A v6 ainda depende da sua confirmação lá.
Não foi testada na placa e NÃO é instrução para gravar EPROM agora.

ROM10: 524288 bytes; payload 4180 bytes; SHA256:
eeaac85e969b73a8c71bfdb88bd9aace0e097175fbdee07837f5f71a500f0ffb
Para voltar à v5, use a cópia da pasta que guardou antes de atualizar.
'''
(FINAL / 'README_V6.txt').write_text(readme)
DELIVERY.mkdir(parents=True, exist_ok=True)
STAGE.mkdir(parents=True, exist_ok=True)
items = {
    'romset/ssf2xjr1d.zip': 'roms/ssf2xjr1d.zip',
    'chips/ssf2xjdi_training.10': 'treino/chips/ssf2xjdi_training.10',
    'mame_avalaunch_loader.lua': 'treino/mame_avalaunch_loader.lua',
    'mame_v6_ui_validate.lua': 'treino/validar_controles.lua',
    'PATCH_MANIFEST_V6.json': 'fontes/PATCH_MANIFEST_V6.json',
    'V6_HUD_PIXEL_PROOF.json': 'fontes/V6_HUD_PIXEL_PROOF.json',
    'V6_TRUE_COMBO_PROOFS.json': 'fontes/V6_TRUE_COMBO_PROOFS.json',
    'screenshots/v6-hud-compact-blue.png': 'treino/screenshots/HUD_V6_AZUL.png',
    'screenshots/v6-hud-blue-bright-stage.png': 'treino/screenshots/HUD_V6_CENARIO_CLARO.png',
    'screenshots/v6-super-frame-177-raw-2-display-0.png': 'treino/screenshots/HUD_V6_12.png',
}
for source, target in items.items():
    p = STAGE / target
    p.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(FINAL / source, p)
launcher = (ROOT / 'windows_v5_update_build/INICIAR_TREINO.bat').read_bytes().decode('ascii').replace('Avalaunch v5', 'Avalaunch v6')
(STAGE / 'INICIAR_TREINO.bat').write_bytes(launcher.encode('ascii'))
(STAGE / 'LEIA_ME_PRIMEIRO.txt').write_bytes(readme.replace('\n', '\r\n').encode('utf-8'))
(STAGE / 'fontes/SHA256SUMS_ROM10_V6.txt').write_text(SHA + '  treino/chips/ssf2xjdi_training.10\n')
archive = DELIVERY / 'SSF2X_AVALAUNCH_V6_ATUALIZACAO_MAME0264.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(STAGE.rglob('*')):
        if file.is_file():
            z.write(file, str(file.relative_to(STAGE)), compress_type=zipfile.ZIP_STORED if file.suffix == '.zip' else zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None and hashlib.sha256(z.read('treino/chips/ssf2xjdi_training.10')).hexdigest() == SHA
    assert not any(n.startswith(('config/', 'emulador/', 'audio_original/')) for n in z.namelist())
for name in ('HUD_V6_AZUL.png', 'HUD_V6_CENARIO_CLARO.png', 'HUD_V6_12.png'):
    shutil.copy2(STAGE / 'treino/screenshots' / name, DELIVERY / name)
(FINAL / 'DELIVERY_VALIDATION_V6.json').write_text(json.dumps({'rom10_sha256': SHA, 'combos': combos, 'windows_tested_by_agent': False, 'board_tested': False, 'package_bytes': archive.stat().st_size}, indent=2) + '\n')
print('UPDATE_ZIP=' + str(archive))
print('UPDATE_BYTES=' + str(archive.stat().st_size))
print('UPDATE_MB=' + str(round(archive.stat().st_size / 1000000, 1)))
print('UPDATE_SHA256=' + hashlib.sha256(archive.read_bytes()).hexdigest())
print('COMBO_PROOFS=' + json.dumps(combos))
