#!/usr/bin/env python3
"""Assemble a self-contained MAME0.264 Windows x64 test bundle from the user dumps."""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'windows_v4_build'
OUT = BUILD / 'SSF2X_AVALAUNCH_V4_WINDOWS'
V4 = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated'
DELIVERY = ROOT / 'delivery/avalaunch_v4'
for folder in ['roms','treino/chips','treino/screenshots','dependencia_HLE_SEM_SOM_NAO_GRAVAR',
               'audio_original','ferramentas','logs','config/cfg','config/nvram','config/states','capturas','fontes']:
    (OUT / folder).mkdir(parents=True, exist_ok=True)
files = [
 (BUILD/'downloads/mame0264b_64bit.exe', OUT/'mame0264b_64bit.exe'),
 (BUILD/'downloads/SHA256SUMS_official.txt', OUT/'fontes/SHA256SUMS_MAME_OFICIAL.txt'),
 (BUILD/'mame_official/COPYING', OUT/'fontes/LICENCA_MAME.txt'),
 (V4/'romset/ssf2xjr1d.zip', OUT/'roms/ssf2xjr1d.zip'),
 (V4/'mame_avalaunch_loader.lua', OUT/'treino/mame_avalaunch_loader.lua'),
 (V4/'chips/ssf2xjdi_training.10', OUT/'treino/chips/ssf2xjdi_training.10'),
 (V4/'PATCH_MANIFEST_V4.json', OUT/'fontes/PATCH_MANIFEST_V4.json'),
 (V4/'TRUE_COMBO_PROOFS_V4.json', OUT/'fontes/TRUE_COMBO_PROOFS_V4.json'),
 (ROOT/'prototypes/ssf2xjr1/roundtrip_roms/qsound_hle.zip', OUT/'dependencia_HLE_SEM_SOM_NAO_GRAVAR/qsound_hle.zip'),
]
for source, target in files:
    shutil.copy2(source, target)
validation = (V4/'mame_avalaunch_input_validate.lua').read_text().replace("root..'screenshots/'", "root..'screenshots/'")
(OUT/'treino/validar_controles.lua').write_text(validation)

bat = r'''@echo off
setlocal
cd /d "%~dp0"
title SSF2X Avalaunch v4 - MAME 0.264
if not exist "logs" mkdir "logs"
if not exist "emulador\mame.exe" (
    echo Preparando o MAME oficial 0.264. A primeira abertura pode demorar.
    echo Reserve aproximadamente 1 GB livre. Nao e necessario instalar como administrador.
    "mame0264b_64bit.exe" -y -o"emulador" > "logs\extracao_mame.log" 2>&1
    if not exist "emulador\mame.exe" (
        echo Falha ao extrair o MAME. Consulte logs\extracao_mame.log.
        pause
        exit /b 1
    )
)
set "SOM=-sound none"
set "ROMS=roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
if exist "audio_original\qsound_hle.zip" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "ferramentas\verificar_qsound.ps1"
    if not errorlevel 1 (
        set "SOM=-sound dsound"
        set "ROMS=audio_original;roms"
    ) else (
        echo QSound nao corresponde ao arquivo esperado. Continuando SEM SOM.
    )
) else (
    echo Modo de teste SEM SOM: QSound autentico nao fornecido.
)
if /I "%~1"=="VALIDAR" goto validar
set "ARG_VIDEO=-video gdi -window -nomaximize -resolution 960x720"
echo Abrindo SSF2X Avalaunch v4. ESC fecha; TAB configura os controles.
echo Ficha P1: tecla 5. Segure 5 e solte durante a luta para abrir o treino.
"emulador\mame.exe" ssf2xjr1d -noreadconfig -rompath "%ROMS%" -autoboot_script "treino\mame_avalaunch_loader.lua" -autoboot_delay 0 -skip_gameinfo %ARG_VIDEO% %SOM% -joystick -cfg_directory "config\cfg" -nvram_directory "config\nvram" -state_directory "config\states" -snapshot_directory "capturas" -pluginspath "emulador\plugins" -languagepath "emulador\language" > "logs\mame_ultima_execucao.log" 2>&1
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo O MAME retornou erro %RC%. Veja logs\mame_ultima_execucao.log.
    pause
)
exit /b %RC%
:validar
echo Verificando abertura, menu, controles e HUD automaticamente. Aguarde.
"emulador\mame.exe" ssf2xjr1d -noreadconfig -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" -autoboot_script "treino\validar_controles.lua" -autoboot_delay 0 -seconds_to_run 75 -nothrottle -video none -sound none -skip_gameinfo -cfg_directory "config\validacao_cfg" -nvram_directory "config\validacao_nvram" -pluginspath "emulador\plugins" > "logs\verificacao_automatica.log" 2>&1
findstr /L /C:"INPUT_VALIDATION_COMPLETE failures=0 attacks_open=0 jumps_open=0 position_pin_used=0" "logs\verificacao_automatica.log" >nul
if errorlevel 1 goto falha
findstr /L /C:"[LUA ERROR]" "logs\verificacao_automatica.log" >nul
if not errorlevel 1 goto falha
echo VERIFICACAO AUTOMATICA PASSOU. Menu, saida segura e seis cargas conferidos.
exit /b 0
:falha
echo VERIFICACAO NAO CONFIRMADA. Envie logs\verificacao_automatica.log para analise.
exit /b 1
'''
(OUT/'INICIAR_TREINO.bat').write_bytes(bat.replace('\n','\r\n').encode('ascii'))
(OUT/'VERIFICAR_PACOTE.bat').write_bytes(b'@echo off\r\ncd /d "%~dp0"\r\ncall INICIAR_TREINO.bat VALIDAR\r\npause\r\n')
ps = r'''# Read-only integrity check: never downloads a BIOS or modifies the ROM.
$ErrorActionPreference = "Stop"
try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $path = Join-Path (Split-Path $PSScriptRoot -Parent) "audio_original\qsound_hle.zip"
    $zip = [System.IO.Compression.ZipFile]::OpenRead($path)
    $entry = $zip.Entries | Where-Object { $_.Name -ieq "dl-1425.bin" } | Select-Object -First 1
    if ($null -eq $entry -or $entry.Length -ne 24576) { throw "Arquivo dl-1425.bin ausente ou tamanho incorreto." }
    $stream = $entry.Open()
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    $hash = ([BitConverter]::ToString($sha1.ComputeHash($stream))).Replace("-", "").ToLowerInvariant()
    $stream.Dispose(); $sha1.Dispose(); $zip.Dispose()
    if ($hash -ne "555f50fe5cdf127619da7d854c03f4a244a0c501") { throw "Checksum QSound diferente do esperado pelo MAME 0.264." }
    Write-Host "QSound autentico correspondente ao MAME 0.264: audio habilitado."
    exit 0
} catch {
    Write-Host $_.Exception.Message
    exit 1
}
'''
(OUT/'ferramentas/verificar_qsound.ps1').write_bytes(ps.replace('\n','\r\n').encode('ascii'))
(OUT/'dependencia_HLE_SEM_SOM_NAO_GRAVAR/LEIA_ME.txt').write_text(
    'DEPENDENCIA SINTETICA PARA BOOT DE TESTE SEM SOM.\n'
    'Este qsound_hle.zip contem somente preenchimento de zeros. NAO e BIOS autentica.\n'
    'O MAME HLE usa dados do DSP em execucao; este preenchimento nao reproduz audio correto.\n'
    'O launcher usa -sound none com este arquivo. NUNCA gravar na placa.\n'
    'Para audio, forneca seu qsound_hle.zip autentico na pasta audio_original.\n')
(OUT/'audio_original/COLOQUE_SEU_QSOUND_AQUI.txt').write_text(
    'Se voce possui o qsound_hle.zip autentico usado no seu MAME, copie-o aqui.\n'
    'Nao copie o preenchimento da pasta dependencia_HLE_SEM_SOM_NAO_GRAVAR.\n'
    'O launcher compara o SHA1 de dl-1425.bin antes de habilitar audio.\n')
readme = '''SSF2X AVALAUNCH V4 - TESTE PORTATIL NO WINDOWS 10 (64 BITS)
==========================================================

1. Extraia TODO o ZIP para uma pasta no computador, por exemplo C:\\SSF2X_Treino.
   Nao execute o BAT de dentro do ZIP e nao copie este pacote para a pasta do seu MAME antigo.
   Reserve aproximadamente 1 GB livre. A pasta inteira deve ser gravavel pelo seu usuario.

2. Abra INICIAR_TREINO.bat com dois cliques. Na primeira vez ele extrai o MAME oficial
   0.264 para emulador. Nao precisa instalar MAME/7-Zip, nem executar como administrador.
   O jogo abre em janela com renderer GDI, sem depender do DirectX 9 legado.

3. Se aparecer aviso de ROMs modificadas/incorretas, pressione uma tecla para continuar.
   Checksums diferentes em sfxjd.03c, sfxjd.04a e sfxd.09 sao conhecidos nesta base
   Avalaunch customizada. A dependencia sintetica QSound tambem gera aviso de checksum.
   Isso nao e o mesmo que arquivo AUSENTE. Se faltar um arquivo, envie o log.

4. Use 5 para ficha P1 e 1 para iniciar. Para dummy humano parado, use 6 para ficha P2
   e 2 para iniciar P2. P2 usa R/F/D/G para cima/baixo/esquerda/direita e A para
   confirmar o personagem. A CPU continua lutando no modo 1P.
   Durante a luta, segure 5 por mais de 30 frames e solte para abrir o menu de treino.

CONTROLES PADRAO
Setas: joystick P1. Ctrl esquerdo: B1/soco fraco. Alt esquerdo: B2/soco medio.
Espaco: B3/soco forte. Shift esquerdo: chute fraco. Z: chute medio. X: chute forte.
Menu de treino: cima/baixo escolhe linha; cima na primeira linha foca as guias;
esquerda/direita troca guia; baixo entra nas opcoes. B1 ou esquerda/direita altera.
B2 fecha; B3 avanca guia. Para ajustar seu controle/arcade stick, aperte TAB e
entre em Input Settings / atribuicoes de entrada deste jogo. Mapeie ficha P1,
start P1, quatro direcoes e os seis botoes. ESC sai do MAME.
Os bindings que voce ajustar ficam em config/cfg, separados do seu MAME existente.

SOM - LIMITACAO EXPLICITA DESTA ENTREGA
A ROMset de jogo esta completa, montada dos seus dumps. O arquivo de DSP QSound
nao veio nesses dumps. Portanto este pacote abre SEM SOM por padrao, com uma
dependencia sintetica isolada apenas para permitir o teste de gameplay.
Ela NAO e BIOS autentica nem serve para conferir audio. NUNCA grave esse arquivo.
Se voce fornecer seu qsound_hle.zip autentico, copie-o em audio_original e abra
o mesmo BAT: ele verifica o SHA1 do DSP e habilita DirectSound automaticamente.
O som com esse arquivo ainda depende de teste; nao foi validado nesta entrega.

VERSAO E LOADER
MAME oficial 0.264 Windows x64, driver ssf2xjr1d/dead_cps2. E a mesma versao do
MAME Linux usada nas provas de combate. Nao afirme compatibilidade de outro
MAME/MAMEZ ou FBNeo sem testar. A ROM nao e um Phoenix stock apesar do nome do set.
NAO abra a ROM diretamente pelo menu de selecao do MAME sem o BAT: o driver
padrao nao declara ROM10. treino/mame_avalaunch_loader.lua so carrega ROM10 e
seu cache de opcodes, com autoboot_delay 0. Nao desenha, nao altera gameplay RAM,
nao controla personagens e nao implementa o treino. O treino e codigo 68000 na ROM.

O QUE CONFERIR MANUALMENTE ANTES DE QUALQUER GRAVACAO
- VIDA CHEIA ligada: golpes devem ter animacao de impacto e recuo; a vida volta
  apos a sequencia. Teste seus combos reais do Boxer, nao apenas golpes separados.
- DUMMY/NUNCA: dummy nao deve entrar em dizzy, mas continua sofrendo hitstun.
- DUMMY/POSICAO: escolha meio/esquerda/direita e feche o menu; a posicao aplica
  uma vez e depois o personagem fica livre. Trocar no menu nao faz previa continua.
- Menu fecha com B2 sem soltar um golpe; controles voltam normalmente.
- HUD do Boxer tem seis estados de carga; os numeros sao estados, nao frames.

VERIFICAR_PACOTE.bat e opcional: faz um ensaio automatico sem som/sem janela,
confere menu, isolamento, saida e os seis estados de carga. Nao substitui seus
combos nem sua avaliacao no Windows. O resultado fica em logs/verificacao_automatica.log.
A ultima abertura normal registra logs/mame_ultima_execucao.log.

O QUE JA FOI VALIDADO
ROM10 v4: SHA256 18d399895f3130ebad1c167fb40512fe67ce4bb5596d81b72fd05090ce9ad182.
No MAME 0.264: quatro casos com combo verdadeiro de dois golpes; vida automatica
P1/P2 so apos a reacao; vida normal sem refill; tres posicoes one-shot; NUNCA
com dez golpes reais e stun0; SEMPRE com um golpe; 24 checks de menu; 60 frames
sem perda de texto; seis cargas em4. A v3 foi confirmada por voce na placa.
A v4 NAO foi confirmada fisicamente. O pacote foi extraido em uma pasta com
espacos e passou novamente no ensaio de menu/controles/HUD usando MAME Linux.
O binario Windows oficial foi conferido pelo SHA256 publicado pelo MAME.
O executavel/BAT NAO foi testado nativamente no Windows 10; minha sandbox e
Linux ARM64, e o Wine ARM64 nao executa esse MAME x64. Seu teste no PC e necessario.

GRAVACAO - NAO FAZER AINDA
Este pacote e para emulacao. roms/ contem nomes de driver/metadados MAME.
Nao grave os arquivos do ROMset, a chave phoenix.key ou qualquer QSound de teste.
Depois dos seus testes, a atualizacao fisica da instalacao v3 Avalaunch continua
sendo somente ROM10; ROM3 e ROM4 permanecem iguais. Use o pacote de chips
separado que foi entregue antes, nao arquivos auxiliares deste pacote Windows.

FONTES OFICIAIS
MAME 0.264: https://www.mamedev.org/?p=535
Binario: https://github.com/mamedev/mame/releases/tag/mame0264
Fonte correspondente: https://github.com/mamedev/mame/tree/mame0264
QSound HLE: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp
Teclas padrao: https://github.com/mamedev/mame/blob/mame0264/src/emu/inpttype.ipp
O instalador autoextrator oficial foi incluido intacto, com SHA256 conferido:
886b23cda98a71bf1e9a4aeb7d89d5e7cbc0d1adba2ac3f91c969ee840d90b94.
As licencas e a distribuicao oficial completa sao preservadas ao extrair.
Nenhuma ROM de jogo ou BIOS autentica de terceiros foi baixada para este pacote.
'''
(OUT/'LEIA_ME_PRIMEIRO.txt').write_bytes(readme.replace('\n','\r\n').encode('utf-8'))
manifest = {
    'mame_version':'0.264','windows_architecture':'x64','driver':'ssf2xjr1d/dead_cps2',
    'default_audio':'disabled; authentic QSound DSP missing',
    'synthetic_dependency':'dependencia_HLE_SEM_SOM_NAO_GRAVAR/qsound_hle.zip',
    'rom10_sha256':hashlib.sha256((OUT/'treino/chips/ssf2xjdi_training.10').read_bytes()).hexdigest(),
    'mame_sfx_sha256':hashlib.sha256((OUT/'mame0264b_64bit.exe').read_bytes()).hexdigest(),
    'mame_source_url':'https://github.com/mamedev/mame/tree/mame0264',
}
assert manifest['rom10_sha256']=='18d399895f3130ebad1c167fb40512fe67ce4bb5596d81b72fd05090ce9ad182'
assert manifest['mame_sfx_sha256']=='886b23cda98a71bf1e9a4aeb7d89d5e7cbc0d1adba2ac3f91c969ee840d90b94'
(OUT/'fontes/PACKAGE_MANIFEST_WINDOWS.json').write_text(json.dumps(manifest,indent=2)+'\n')
parser=argparse.ArgumentParser();parser.add_argument('--zip',action='store_true');args=parser.parse_args()
if args.zip:
    DELIVERY.mkdir(parents=True,exist_ok=True)
    archive=DELIVERY/'SSF2X_AVALAUNCH_V4_WINDOWS_MAME0264.zip'
    excluded={'emulador','logs','config','capturas'}
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for path in sorted(OUT.rglob('*')):
            rel=path.relative_to(OUT)
            if path.is_file() and rel.parts[0] not in excluded:
                # Do not waste time recompressing the official LZMA SFX and ROM ZIPs.
                compression=zipfile.ZIP_STORED if path.suffix.lower() in ('.exe','.zip') else zipfile.ZIP_DEFLATED
                z.write(path,OUT.name+'/'+str(rel),compress_type=compression)
        for folder in ['logs','config/cfg','config/nvram','config/states','capturas','treino/screenshots']:
            z.writestr(OUT.name+'/'+folder+'/',b'')
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
        assert hashlib.sha256(z.read(OUT.name+'/treino/chips/ssf2xjdi_training.10')).hexdigest()==manifest['rom10_sha256']
    print('WINDOWS_PACKAGE_ZIP='+str(archive))
    print('BYTES='+str(archive.stat().st_size))
print('WINDOWS_PACKAGE_ROOT='+str(OUT))
