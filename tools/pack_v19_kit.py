#!/usr/bin/env python3
"""V19: reempacota o kit Windows com os chips novos e o medidor de velocidade.

Saidas:
  windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO/          (arvore)
  delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V19_KIT_COMPLETO.zip
"""
from pathlib import Path
import shutil
import subprocess
import zipfile
import zlib

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
SRC_KIT = ROOT / 'windows_v18i_build/SSF2X_TREINO_V18I_KIT_COMPLETO'
DST_ROOT = ROOT / 'windows_v19_build'
DST = DST_ROOT / 'SSF2X_TREINO_V19_KIT_COMPLETO'
DEL = ROOT / 'delivery/avalaunch_v11_reversal_pilot'

MANIFEST_CRC = {}
for name, chip in (('ssf2xjdi_training.10', 'ssf2xjdi_training.10'),
                   ('sfxjd.03c', 'sfxjd.03c'), ('sfxjd.04a', 'sfxjd.04a')):
    MANIFEST_CRC[name] = format(zlib.crc32((DEL / chip).read_bytes()), '08X')

# 1) arvore nova a partir da anterior ----------------------------------------
if DST.exists():
    shutil.rmtree(DST)
DST_ROOT.mkdir(exist_ok=True)
shutil.copytree(SRC_KIT, DST, ignore=shutil.ignore_patterns('config', 'logs'))
(DST / 'config' / 'valid_cfg').mkdir(parents=True, exist_ok=True)
(DST / 'config' / 'valid_nvram').mkdir(parents=True, exist_ok=True)
(DST / 'logs').mkdir(exist_ok=True)

# 2) chips e romset da V19 ----------------------------------------------------
for f in ('ssf2xjdi_training.10',):
    shutil.copy2(DEL / f, DST / 'chips' / f)
    shutil.copy2(DEL / f, DST / 'paraEPROM' / f)
shutil.copy2(DEL / 'sfxjd.03c', DST / 'paraEPROM' / 'sfxjd.03c')
shutil.copy2(DEL / 'sfxjd.04a', DST / 'paraEPROM' / 'sfxjd.04a')
shutil.copy2(DEL / 'romset/ssf2xjr1d.zip', DST / 'roms' / 'ssf2xjr1d.zip')

# 3) medidor de velocidade do motor ------------------------------------------
shutil.copy2(ROOT / 'reversal_impl/ferramentas_v19_medidor.lua',
             DST / 'ferramentas' / 'v19_medidor_slowdown.lua')

bat = ('@echo off\r\n'
       'rem V19: mede a velocidade do MOTOR do jogo (nao o fps do MAME).\r\n'
       'rem 22,5 VBlanks por decremento do relogio = velocidade cheia.\r\n'
       'rem Grave/toca o ghost e veja se o numero se move.\r\n'
       'cd /d "%~dp0"\r\n'
       'if exist mame0264b_64bit.exe goto run\r\n'
       'echo MAME nao esta extraido ainda. Rode primeiro o INICIAR_TREINO_V18I.bat\r\n'
       'pause\r\n'
       'exit /b 1\r\n'
       ':run\r\n'
       'mame0264b_64bit.exe ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" '
       '-cfg_directory "config\\valid_cfg" -nvram_directory "config\\valid_nvram" '
       '-autoboot_script "ferramentas\\v19_medidor_slowdown.lua" -autoboot_delay 0 '
       '-nocoin_lockout -skip_gameinfo\r\n')
(DST / 'MEDIR_SLOWDOWN.bat').write_text(bat, encoding='ascii', newline='')

# 4) LEIA_ME_WINDOWS --------------------------------------------------------
txt = (DST / 'LEIA_ME_WINDOWS.txt').read_text(encoding='utf-8')


def sub_once(text, old, new, tag):
    n = text.count(old)
    assert n == 1, (tag, 'occorrencias', n)
    return text.replace(old, new, 1)


txt = sub_once(
    txt,
    "CRCs desta copia: ROM10 F2F18566 / ROM3 6956863B / ROM4 9D58118E\n"
    "(payload 16931 bytes; hook da ROM3 em 0x782A0 = jmp 0x3827A6).\n"
    "O romset\\ssf2xjr1d.zip tem exatamente os mesmos bytes do conteudo de\n"
    "SSF2X_V11_REVERSAL_PILOT.zip (pacote das EPROMs).\n",
    "CRCs desta copia (V19): ROM10 %s / ROM3 %s / ROM4 %s\n"
    "(payload 16947 bytes; hook da ROM3 em 0x782A0 = jmp 0x3827A6).\n"
    "A ROM4 AGORA E O ARQUIVO ORIGINAL DO DUMP (F7CD4133): o gate dela saiu do\n"
    "jogo porque era a causa do slow down. ParaEPROM\\sfxjd.04a esta ai so por\n"
    "conveniencia - na placa, o chip da V18b/V18c tambem funciona, mas ai o\n"
    "slow down volta; com o original do dump o jogo roda como se nao tivesse\n"
    "alteracao nenhuma.\n"
    "O roms\\ssf2xjr1d.zip tem exatamente os mesmos bytes do conteudo de\n"
    "SSF2X_V11_REVERSAL_PILOT.zip (pacote das EPROMs).\n"
    % (MANIFEST_CRC['ssf2xjdi_training.10'], MANIFEST_CRC['sfxjd.03c'],
       MANIFEST_CRC['sfxjd.04a']),
    'crcs')

txt = sub_once(
    txt,
    "INICIAR_TREINO_V18I.bat              o lancador (abra este)\n",
    "INICIAR_TREINO_V18I.bat              o lancador (abra este)\n"
    "MEDIR_SLOWDOWN.bat                   mostra a velocidade do MOTOR a cada 2 s\n"
    "                                     (22,5 = cheia; 26 = slow down)\n",
    'bat-medidor')

txt = sub_once(
    txt,
    "ferramentas\\v18i_boot_ok.lua         teste funcional (2 fichas gravam / ficha toca)\n",
    "ferramentas\\v18i_boot_ok.lua         teste funcional (2 fichas gravam / ficha toca)\n"
    "ferramentas\\v19_medidor_slowdown.lua  medidor de slow down (MEDIR_SLOWDOWN.bat)\n",
    'ferramentas')

txt = txt.replace('- 1 ficha durante a gravacao com menos de ~0,75 s = DESFAZ', '''V19 - O SLOW DOWN DO RECORD/REPLAY (acabou)
---------------------------------------
Voce mediu certo: o fps do MAME nao caia, e mesmo assim o jogo ficava lento.
O que caia era o numero de ticks que o motor do jogo consegue processar por
quadro. Duas metricas no mesmo chip, sem nenhum golpe acertar o P1 (vida
127 -> 127 em todas as fases):
  relogio do round (0xFF8DCE):  sem ghost 22,6 VBlanks por segundo de jogo;
                               gravando 26,9; tocando em loop 25,9; parou 22,3.
  tempo de voo do pulo do P1:   sem ghost 36-37 quadros; gravando/tocando 44;
                               parou 36-39; religou 44. Pico identico em todos
                               os casos - o voo durava mais quadros, exatamente
                               o "atinge o chao mais lento" que voce descreveu.
Causa: o gate de 6 bytes que haviamos posto na ROM4 em 0x0E9962. Ele nao esta
no poller da luta, e sim num poller secundario de UI, chamado muitas vezes
dentro do mesmo quadro; cada visita chamava o passo do ghost com movem de 6
registradores. Isso comia ~19% do tempo de maquina do 68000, que no SSF2X ja
roda no talo: o jogo estourava o deadline do quadro e perdia tick (o
comportamento classico de placa CPS2 sem folego).
Conferido por bisect em tempo de execucao (sem rebuild): desativar os gates
IN0/IN1/IN2b = nada; restaurar o stub da ROM3 = nada; forcar os valores
injetados em "tudo solto" = nada; RESTAURAR O SITIO DA ROM4 = 23,1 e pulo de
36-37. Entao era custo de codigo, nao de dados.
Conserto na V19:
  * ROM4 voltou a ser o arquivo original do dump (CRC F7CD4133) - nao e mais
    um chip para gravar;
  * o chute forte do record continua chegando, porque quem escreve o espelho
    dos chutes (0xFF808A) e o poller da LUTA em ROM3 0x1BB4;
  * o stub da ROM3 agora testa GH_STATE e GH_SEEN antes de chamar o passo,
    entao uma visita repetida no mesmo quadro custa ~8 instrucoes.
Prova de que o boneco continua chutando sem o gate da ROM4: gravamos 12 pressoes
de chute forte e reproduzimos duas vezes, com e sem o gate (poke em tempo de
execucao). Nos dois casos o objeto do P2 roda os MESMOS scripts de animacao de
ataque (0x14F4, 0x150C, 0x1524, 0x153C, 0x1554, 0x156C) na mesma proporcao, e o
P1 entra em hitstun. O que mudou foi so o custo: com o gate, o ghost avancava
0,70 frame de gravacao por quadro de tela (motor a 70%); sem o gate, 1,00.
Medicao no chip novo: gravando 22,6 e tocando 22,6 VBlanks por decremento e
pulo de 36-38 com a tocada em loop = velocidade cheia, dentro do ruido da
referencia sem ghost. Use MEDIR_SLOWDOWN.bat para conferir ai.

- 1 ficha durante a gravacao com menos de ~0,75 s = DESFAZ''', 1)
(DST / 'LEIA_ME_WINDOWS.txt').write_text(txt, encoding='utf-8', newline='\r\n')

# 5) zip --------------------------------------------------------------------
zpath = DEL / 'SSF2X_TREINO_V19_KIT_COMPLETO.zip'
if zpath.exists():
    zpath.unlink()
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for item in sorted(DST.rglob('*')):
        z.write(item, arcname=str(Path('SSF2X_TREINO_V19_KIT_COMPLETO') / item.relative_to(DST)))
print('KIT', zpath, zpath.stat().st_size, 'bytes')
print('CRCs', MANIFEST_CRC)
print('md5', subprocess.run(['md5sum', str(zpath)], capture_output=True, text=True).stdout.split()[0])
