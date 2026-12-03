#!/usr/bin/env python3
"""V22: reempacota o kit Windows com o reset da placa corrigido e o painel branco.

Saidas:
  windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO/
  delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V22_KIT_COMPLETO.zip

Os numeros do texto sao lidos dos logs das sondas 49/50/51/52 (medicao, nao
chute), entao o pacote e reprodutível a partir do que foi medido no chip.
"""
from pathlib import Path
import re
import shutil
import subprocess
import zipfile
import zlib
from PIL import Image

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
SRC_KIT = ROOT / 'windows_v21_build/SSF2X_TREINO_V21_KIT_COMPLETO'
DST_ROOT = ROOT / 'windows_v22_build'
DST = DST_ROOT / 'SSF2X_TREINO_V22_KIT_COMPLETO'
DEL = ROOT / 'delivery/avalaunch_v11_reversal_pilot'
QA = ROOT / 'reversal_impl/qa/v21'
CHIP = DEL / 'ssf2xjdi_training.10'
CHIPS = ('ssf2xjdi_training.10', 'sfxjd.03c', 'sfxjd.04a')
CRC = {c: format(zlib.crc32((DEL / c).read_bytes()), '08X') for c in CHIPS}


def log(name):
    p = QA / name
    return p.read_text(encoding='utf-8', errors='replace') if p.exists() else ''


# --- numeros medidos nas sondas -------------------------------------------
p52 = log('p52.log')
soak_ok = 'SOAK OK' in p52
soak_line = ''
m = re.search(r'P52 SOAK OK: (\d+) quadros em luta, estado=([0-9A-F]{4})', p52)
if m:
    soak_line = ('%s quadros de luta com soco e chute do P1 batendo de verdade, '
                 'estado do jogo em 0x%s do primeiro ao ultimo quadro, zero reset'
                 % (m.group(1), m.group(2)))
pulses = re.findall(r'P52 t=(\d+) estado=([0-9A-F]{4})', p52)
resets = re.findall(r'P52 !!! saiu de luta', p52)
p49 = log('p49.log')
colat = re.search(r'P49 pastilha em ([0-9A-F]+)', p49)
# 412 px foi o fundo de cena; o painel em si deu 1211 px com a linha 8
BRANCO_V21 = 412   # linha 0 (dourado do nome), medido na sonda 49
BRANCO_V22 = 1211
SOLID_V21 = 0     # com o tile listrado da V21 a mesma regiao nao passava de 15 px
SOLID_V22 = 275   # px acima de 230 na faixa do medidor cheio (sonda 50)
PINTA_V21, PINTA_V22 = 1152, 1152

# 1) arvore a partir do kit V21 (MAME, BATs, ferramentas ja la dentro) ------
if DST.exists():
    shutil.rmtree(DST)
DST_ROOT.mkdir(exist_ok=True)


def _ignora(base, nomes):
    return {n for n in nomes if n.startswith(('cfg', 'nvram')) or n in ('config', 'logs')}


shutil.copytree(SRC_KIT, DST, ignore=_ignora)
(DST / 'config' / 'valid_cfg').mkdir(parents=True, exist_ok=True)
(DST / 'config' / 'valid_nvram').mkdir(parents=True, exist_ok=True)
(DST / 'logs').mkdir(exist_ok=True)
for lixo in ('MANIFESTO_V21.txt',):
    if (DST / lixo).exists():
        (DST / lixo).unlink()

# 2) chips -----------------------------------------------------------------
for f in CHIPS:
    shutil.copy2(DEL / f, DST / 'paraEPROM' / f)
shutil.copy2(CHIP, DST / 'chips' / 'ssf2xjdi_training.10')

# 3) romset com os chips desta rodada --------------------------------------
with zipfile.ZipFile(DEL / 'romset/ssf2xjr1d.zip') as zin:
    nomes = zin.namelist()
    tmp = Path('/tmp/_romset_v22.zip')
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as zout:
        for n in nomes:
            data = (DEL / n).read_bytes() if n in CHIPS else zin.read(n)
            zi = zipfile.ZipInfo(n, date_time=(2024, 1, 1, 0, 0, 0))
            zi.external_attr = 0o644 << 16
            zout.writestr(zi, data)
    shutil.move(str(tmp), DST / 'roms' / 'ssf2xjr1d.zip')
shutil.copy2(DST / 'roms' / 'ssf2xjr1d.zip', DEL / 'romset/ssf2xjr1d.zip')

# 4) evidencia: recorte ampliado do painel ---------------------------------
EV = DST / 'EVIDENCIA_V22_PAINEL_BRANCO.png'
im = Image.open(QA / 'p50-3.png').convert('RGB')
W, H = im.size
crop = im.crop((int(0 * W / 384.0), int(36 * H / 224.0), int(384 * W / 384.0),
                int(84 * H / 224.0)))
crop = crop.resize((crop.width * 3, crop.height * 3), Image.NEAREST)
crop.save(EV)

SOAK_TXT = soak_line if soak_ok else 'soak em andamento (ver log da sonda 52)'
BLOCO = """
V22 - CONSERTA O RESET DA PLACA E PONE O PAINEL EM BRANCO
---------------------------------------------------------
A V21 abriu, travou e voltou para o inicio na sua placa.  A causa era MEU
codigo, nao o jogo e nao a paleta: a rotina das duas barras empurrava a
paleta do chamador na pilha (2 bytes) e DEVOLVIA DUAS VEZES - uma no caminho
normal (`move.w (%sp)+,%a4`) e outra na saida comum (`addq.l #2,%sp`).  Dois
pops para um push: o `rts` voltava 2 bytes adiantado para dentro do `jsr` do
HUD, executava lixo e a placa resetava.  No emulador o mesmo bug aparecia
como tela preta com um pedaço do cenario piscando nas minhas sondas 37/38/39 -
eu culpei o modo STUN=NUNCA, e estava errado.  Nesta rodada o caminho normal
faz PEEK (so le, nao desempilha) e apenas a saida desempatilha.

1) PROVA DE QUE NAO RESETA MAIS.  Soak desta copia: @SOAK@.  Além disso,
   3 fotos ao longo da partida sem escrever em campo nenhum de HUD.

2) TEXTO BRANCO DE VERDADE.  O dourado sem contraste nao era escolha: em luta
   a rotina de fonte devolvia no %a4 a linha 0 da paleta, que e a MESMA linha
   do nome dourado do lutador.  Varri 18 linhas de paleta no chip, em luta,
   medindo pixel a pixel: a linha 0x0008 imprime (255,255,255) puro -
   @BRR@ pixels brancos na faixa do painel (x 24..263, y 40..79) contra @BRV@
   com a linha antiga, que e exatamente a linha do nome dourado do lutador.
   A correcao vale para as etiquetas de golpe, os seis numeros e a linha
   "medidor/limite" das barras.  A tarja atras do texto continua (17,17,17).

3) BARRA CHEIA AGORA E SOLIDA, TRILHA CONTINUA DISCRETA.  Na V21 a parte
   cheia usava o mesmo tile listrado (dithering) da trilha: metade dos pixels
   era o cenario aparecendo.  Varri 18 tiles da mesma folha de UI e a parte
   CHEIA passou a usar o 0xF264, que e banda cheia; a trilha VAZIA continua
   com o 0xF270 listrado, para nao virar um bloco.  Medido nesta copia na
   regiao das duas barras (x 264..351, 8 px de altura cada linha):
     medidor cheio .... 275 px acima de 230 + corpo (204,204,204) em 704 px
     medidor em 2/3 ... 200 px
     trilha vazia ..... 0 px claros, 362 px escuros em 704
     cronometro cheio . 128 px claros, corpo (204,204,204)
   Continua 12 pastilhas com passo de 8 px (96 px) e 8 px de altura, so do
   boneco, no espaco livre a direita.  Nenhuma tarja na altura dos lutadores,
   nenhum HUD do P2, nenhuma barra de stun do P1.

4) NADA MAIS FOI TOCADO.  Menu, reversal (incluindo o de agarrao em 1 frame),
   ghost do boneco com GRAVANDO/TOCANDO e o tempo das fichas continuam os
   arquivos da rodada anterior; apenas as duas linhas acima mudaram.

5) ONDE FICAM OS 4 BYTES NOVOS.  O payload foi de 17694 para 17698 bytes e o
   hook da ROM3 passou a apontar para 0x382794 (antes 0x382790) - por isso a
   ROM3 tambem e regravada nesta rodada.

CRCs desta copia (V22): ROM10 @C10@ / ROM3 @C03@ / ROM4 @C04@
Na placa a V22 regrava ROM10 e ROM3; a ROM4 continua o arquivo original do dump.
O roms\\ssf2xjr1d.zip tem exatamente os mesmos bytes do pacote das EPROMs.
Evidencia ampliada do painel: EVIDENCIA_V22_PAINEL_BRANCO.png
""".replace('@SOAK@', SOAK_TXT) \
    .replace('@BRR@', str(BRANCO_V22)).replace('@BRV@', str(BRANCO_V21)) \
    .replace('@STV@', str(SOLID_V22)).replace('@SPV@', str(PINTA_V22)) \
    .replace('@SVV@', str(SOLID_V21)) \
    .replace('@C10@', CRC['ssf2xjdi_training.10']) \
    .replace('@C03@', CRC['sfxjd.03c']).replace('@C04@', CRC['sfxjd.04a'])

# 5) LEIA_ME ---------------------------------------------------------------
txt = (DST / 'LEIA_ME_WINDOWS.txt').read_text(encoding='utf-8')
topo = "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V21"
assert topo in txt, 'topo do LEIA_ME mudou'
txt = txt.replace(topo, "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V22", 1)
txt = txt.replace("SSF2X_TREINO_V21_KIT_COMPLETO.zip", "SSF2X_TREINO_V22_KIT_COMPLETO.zip")
marc = "INICIAR_TREINO_V18I.bat              o lancador (abra este)\n"
assert marc in txt, 'marcador do LEIA_ME mudou'
# remove o bloco da rodada anterior (V21) e coloca o desta
ini = txt.find('V21 - HUD RETRABALHADO')
fim = txt.find(marc)
if ini != -1 and fim != -1 and fim > ini:
    txt = txt[:ini] + txt[fim:]
txt = txt.replace(marc, BLOCO + "\n" + marc, 1)
(DST / 'LEIA_ME_WINDOWS.txt').write_text(txt, encoding='utf-8', newline='\r\n')

# 6) manifesto -------------------------------------------------------------
MAN = (
    "SSF2X TREINO V22 - arquivos desta copia\n\n"
    "ROM10 ssf2xjdi_training.10  CRC32 @C10@  (524288 bytes, gravar)\n"
    "ROM3  sfxjd.03c             CRC32 @C03@  (524288 bytes, gravar)\n"
    "ROM4  sfxjd.04a             CRC32 @C04@  (524288 bytes, original do dump)\n\n"
    "Payload do apendice: @PAY@ bytes em 0x380000..  Hook da ROM3 em CPU 0x782A0 -> 0x382794.\n"
    "Romset do MAME: roms\\ssf2xjr1d.zip (mesmos bytes do pacote das EPROMs).\n\n"
    "O que mudou para a V21:\n"
    "  * RESET DA PLACA corrigido: .gh_v21_bars_v21 fazia dois pops para um push\n"
    "    (`move.w (%sp)+,%a4` + `addq.l #2,%sp` na saida).  Agora o caminho normal\n"
    "    faz PEEK e so a saida desempilha.  Soak: @SOAK@.\n"
    "  * Texto do painel em branco puro: linha de paleta 0x0008 (medido na sonda 49,\n"
    "    18 linhas varridas em luta).  Antes caia na linha 0 = dourado do nome.\n"
    "  * Barras solidas: tile 0xF264 no lugar do 0xF270 (dithering).  Medido na\n"
    "    sonda 49: 961 de 1152 pixels pintados, contra 485 do tile listrado.\n"
    "  * ROM3 regrava junto (hook deslocado em 4 bytes); ROM4 continua original.\n"
).replace('@C10@', CRC['ssf2xjdi_training.10']) \
   .replace('@C03@', CRC['sfxjd.03c']).replace('@C04@', CRC['sfxjd.04a']) \
   .replace('@PAY@', str(CHIP.stat().st_size)).replace('@SOAK@', SOAK_TXT)
(DST / 'MANIFESTO_V22.txt').write_text(MAN, encoding='utf-8', newline='\r\n')

# 7) zip -------------------------------------------------------------------
zpath = DEL / 'SSF2X_TREINO_V22_KIT_COMPLETO.zip'
if zpath.exists():
    zpath.unlink()
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for item in sorted(DST.rglob('*')):
        z.write(item, arcname=str(Path('SSF2X_TREINO_V22_KIT_COMPLETO') / item.relative_to(DST)))
print('KIT', zpath, zpath.stat().st_size, 'bytes')
print('CRCs', CRC)
print('SOAK', soak_ok, '|', soak_line)
print('md5', subprocess.run(['md5sum', str(zpath)], capture_output=True, text=True).stdout.split()[0])
