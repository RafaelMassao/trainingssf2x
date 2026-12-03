#!/usr/bin/env python3
"""Preserve the validated v5 and build a small overlay for the existing Windows v4 bundle."""
from pathlib import Path
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v5'
V4 = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated'
FINAL = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v5_validated'
WINDOWS = ROOT / 'windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS'
DELIVERY = ROOT / 'delivery/avalaunch_v5'
STAGING = ROOT / 'windows_v5_update_build'
SHA = '9321808cea199ae061d92567f096c7021a30309b24b8acd2f59d50c1faf4a0bb'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


assert not FINAL.exists(), 'Never overwrite a validated snapshot.'
rom10 = CANDIDATE / 'chips/ssf2xjdi_training.10'
assert rom10.stat().st_size == 524288 and digest(rom10) == SHA
for name in ('sfxjdi.03c', 'sfxjdi.04a'):
    assert (CANDIDATE / 'chips' / name).read_bytes() == (V4 / 'chips' / name).read_bytes()
assert (CANDIDATE / 'mame_avalaunch_loader.lua').read_bytes() == (WINDOWS / 'treino/mame_avalaunch_loader.lua').read_bytes()
with zipfile.ZipFile(CANDIDATE / 'romset/ssf2xjr1d.zip') as new, zipfile.ZipFile(V4 / 'romset/ssf2xjr1d.zip') as old:
    assert new.testzip() is None and set(new.namelist()) == set(old.namelist())
    changed = [name for name in old.namelist() if new.read(name) != old.read(name)]
    assert changed == ['ssf2xjdi_training.10'], changed

checks = {
    'UI_V5.log': ['PASS_BLACK_MENU_CONTROL_AND_12PX_ROWS', 'PASS_NATIVE_VIDEO_RESTORED_THREE_FRAMES', 'INPUT_VALIDATION_COMPLETE failures=0 attacks_open=0 jumps_open=0 position_pin_used=0'],
    'SUPER_HUD_V5.log': ['SUPER_HUD_V5_COMPLETE'],
    'TABS_V5.log': ['VALIDATION_COMPLETE checkpoints=24'],
    'CONTINUITY_V5.log': ['116/116'],
    'GAMEPLAY_V5.log': ['POSITION'],
}
for name, markers in checks.items():
    text = (CANDIDATE / name).read_text()
    assert 'LUA ERROR' not in text and '\nFAIL ' not in text, name
    for marker in markers:
        assert marker in text, (name, marker)
proof = {
    'version': 5,
    'rom10_sha256': SHA,
    'payload_bytes': 4048,
    'romset_changed_entries': changed,
    'rom3_rom4_unchanged': True,
    'mame_tested': '0.264 Linux ARM64; Windows binary not run by agent',
    'v4_windows_user_confirmation': 'User reports v4 works very well on Windows 10',
    'menu_line_step_pixels': 12,
    'black_menu_visible': json.loads((CANDIDATE / 'V5_BLACK_PIXEL_PROOF.json').read_text()),
    'native_video_restored_three_frames': True,
    'true_combos': json.loads((CANDIDATE / 'V5_TRUE_COMBO_PROOFS.json').read_text()),
    'super_hud': 'Native 4/6/8/10/12 observed, 10 and 12 captured in native video; no latching or forced states',
    'v5_windows_user_confirmation': False,
    'v5_board_tested': False,
    'audio': 'No audio test; existing package remains sound-none',
    'qa_note': 'Initial incorrect write-only/VRAM/PC-tap assertions are retained in candidate history, not final evidence. ROM unchanged while final instrumentation was corrected.',
}

FINAL.mkdir(parents=True)
for path in CANDIDATE.rglob('*'):
    rel = path.relative_to(CANDIDATE)
    if path.is_file() and 'INITIAL_' not in path.name:
        target = FINAL / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, target)
for source in (ROOT / 'tools/build_training_avalaunch_v5.py', ROOT / 'tools/avalaunch_v5_verified_helpers.s', ROOT / 'tools/create_mame_v5_ui_validator.py'):
    target = FINAL / 'tools' / source.name
    target.parent.mkdir(exist_ok=True)
    shutil.copy2(source, target)
(FINAL / 'DELIVERY_VALIDATION_V5.json').write_text(json.dumps(proof, indent=2, ensure_ascii=False) + '\n')
(FINAL / 'SHA256SUMS.txt').write_text(SHA + '  chips/ssf2xjdi_training.10\n')

readme = '''SSF2X AVALAUNCH V5 — ATUALIZAÇÃO DO PACOTE WINDOWS MAME 0.264
================================================================

Este ZIP atualiza o pacote v4 que você já testou no Windows 10.
Não contém outro MAME. Não instale em uma pasta vazia nem abra pelo seu MAME antigo.

COMO ATUALIZAR
1. Feche o MAME e faça uma cópia da pasta atual do treino para poder voltar à v4.
2. Extraia TODO o conteúdo deste ZIP DENTRO da pasta que contém INICIAR_TREINO.bat.
   Confirme a substituição dos arquivos. As pastas roms e treino devem ser mescladas
   com as existentes, sem criar uma pasta de atualização intermediária.
3. Abra INICIAR_TREINO.bat normalmente. Continua SEM SOM, como combinado.

A atualização não inclui config, nvram, emulador, audio_original nem seus bindings.
Seu controle/arcade stick configurado continua no mesmo lugar.
O VERIFICAR_PACOTE.bat que já existe continua válido e é opcional. Seu ensaio agora
também verifica o controle do fundo preto, linhas de 12 px e restauração do vídeo.

O QUE MUDOU
- Fundo preto enquanto o menu está aberto. Ao fechar, cenário, atores e HUD voltam.
- Espaçamento vertical das opções reduzido de 24 para 12 pixels.
- HUD de cargas sem zeros à esquerda: 2, 4, 6, 8, 10, 12, em vez de 002/004/etc.
- Não alterei a carga do Boxer nem inventei/segurei os estados 10 e 12.
  Eles pertencem à sequência nativa do Crazy Buffalo e duram poucos frames.
  Em um comando rápido podem passar entre as atualizações de vídeo.
- Vida, hitstun, recuo, combos, anti-dizzy e posições iniciais continuam como na v4.

SOMBRA AZUL DO SUPER
O caminho nativo de desenho CPS-2 examinado usa cores indexadas e um índice de pixel
transparente, não mistura parcial de RGB com o cenário. A criação exata da sombra
azul ainda não foi rastreada até seu registro/paleta específico. Portanto não afirmo
que o efeito usa um truque particular, nem que seja impossível simular translucidez.
Nesta v5 foi mantida a alternativa de tela preta, já validada, sem alterar paletas.

MENU E CONTROLES
Durante a luta, segure a ficha P1 (tecla 5 por padrão) por mais de 30 frames e solte.
Cima/baixo escolhe linha. Cima na primeira linha seleciona as guias.
Esquerda/direita troca guia; baixo entra nas opções. B1 muda; B2 fecha; B3 avança guia.
Padrão P1: setas, Ctrl/Alt/Espaço, Shift/Z/X. TAB configura seu controle; ESC sai.
Para dummy humano neutro, use dois jogadores. Em 1P, a CPU continua lutando.

VALIDAÇÃO
MAME 0.264 Linux: menu e isolamento de entradas; restauração em 3 frames;
24 verificações de guias; 60 frames sem perder letras, com fundo preto visível.
HUD 10 e 12 comprovados por RAM, objetos e capturas reais, sem estados forçados.
Dois combos verdadeiros de 2 hits, NORMAL-FULL e NUNCA-FULL: vida reposta só depois
da reação. Três posições, movimento livre depois do preset, 10 golpes NUNCA e 1 SEMPRE.
A v4 foi confirmada por você no Windows. A v5 ainda precisa da sua confirmação
no Windows e NÃO foi testada na placa. Não grave EPROM nesta etapa.
O loader Lua continua fazendo SOMENTE a carga da ROM10 para o driver do MAME.
Menu/HUD/gameplay são código 68000 na ROM, não desenho ou treino implementado em Lua.

INTEGRIDADE
Somente ROM10 foi alterada. ROM3/ROM4 e todos os demais chips continuam iguais.
ROM10: 524288 bytes; SHA256:
9321808cea199ae061d92567f096c7021a30309b24b8acd2f59d50c1faf4a0bb
Avisos de checksum da base Avalaunch e do preenchimento QSound são os mesmos da v4.
Não grave a chave MAME nem a dependência sintética QSound na placa.
Para voltar à v4, use a cópia da pasta que você fez antes de aplicar a atualização.
'''
(FINAL / 'README_V5.md').write_text(readme, encoding='utf-8')
DELIVERY.mkdir(parents=True, exist_ok=True)
STAGING.mkdir(parents=True, exist_ok=True)
files = {
    FINAL / 'romset/ssf2xjr1d.zip': 'roms/ssf2xjr1d.zip',
    FINAL / 'chips/ssf2xjdi_training.10': 'treino/chips/ssf2xjdi_training.10',
    FINAL / 'mame_avalaunch_loader.lua': 'treino/mame_avalaunch_loader.lua',
    FINAL / 'mame_v5_ui_validate.lua': 'treino/validar_controles.lua',
    FINAL / 'PATCH_MANIFEST_V5.json': 'fontes/PATCH_MANIFEST_V5.json',
    FINAL / 'DELIVERY_VALIDATION_V5.json': 'fontes/DELIVERY_VALIDATION_V5.json',
    FINAL / 'SHA256SUMS.txt': 'fontes/SHA256SUMS_ROM10_V5.txt',
    FINAL / 'screenshots/v5-menu-black-treino.png': 'treino/screenshots/MENU_V5_PRETO.png',
    FINAL / 'screenshots/v5-super-frame-175-raw-12-display-10.png': 'treino/screenshots/HUD_V5_10.png',
    FINAL / 'screenshots/v5-super-frame-177-raw-2-display-0.png': 'treino/screenshots/HUD_V5_12.png',
    FINAL / 'screenshots/v5-restored-frame-315.png': 'treino/screenshots/CENARIO_V5_RESTAURADO.png',
}
for source, relative in files.items():
    target = STAGING / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, target)
launcher = (WINDOWS / 'INICIAR_TREINO.bat').read_bytes().decode('ascii').replace('Avalaunch v4', 'Avalaunch v5')
(STAGING / 'INICIAR_TREINO.bat').write_bytes(launcher.encode('ascii'))
(STAGING / 'LEIA_ME_PRIMEIRO.txt').write_bytes(readme.replace('\n', '\r\n').encode('utf-8'))
archive = DELIVERY / 'SSF2X_AVALAUNCH_V5_ATUALIZACAO_MAME0264.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for path in sorted(STAGING.rglob('*')):
        if path.is_file():
            z.write(path, str(path.relative_to(STAGING)), compress_type=zipfile.ZIP_STORED if path.suffix == '.zip' else zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('treino/chips/ssf2xjdi_training.10')).hexdigest() == SHA
    assert z.read('treino/mame_avalaunch_loader.lua') == (WINDOWS / 'treino/mame_avalaunch_loader.lua').read_bytes()
    assert not any(n.startswith(('config/', 'emulador/', 'audio_original/', 'dependencia_')) for n in z.namelist())
for source, name in ((FINAL / 'screenshots/v5-menu-black-treino.png', 'MENU_V5_PRETO.png'), (FINAL / 'screenshots/v5-super-frame-177-raw-2-display-0.png', 'HUD_V5_12.png')):
    shutil.copy2(source, DELIVERY / name)
(DELIVERY / 'SHA256SUMS.txt').write_text(digest(archive) + '  ' + archive.name + '\n' + SHA + '  treino/chips/ssf2xjdi_training.10\n')
print('UPDATE_ZIP=' + str(archive))
print('UPDATE_BYTES=' + str(archive.stat().st_size))
print('UPDATE_SHA256=' + digest(archive))
print('VALIDATED_SNAPSHOT=' + str(FINAL))
