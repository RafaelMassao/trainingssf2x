#!/usr/bin/env python3
"""V21: reempacota o kit Windows com o HUD retrabalhado.

O texto desta rodada e montado por TOKENS (@C10@, @CEN@...), nunca por % de
formatacao: o proprio texto fala de registradores (%a4, %d0) e o % estrangulava
o string-format da versao anterior.

Saidas:
  windows_v21_build/SSF2X_TREINO_V21_KIT_COMPLETO/
  delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V21_KIT_COMPLETO.zip
"""
from pathlib import Path
import shutil
import subprocess
import zipfile
import zlib

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
SRC_KIT = ROOT / 'windows_v20_build/SSF2X_TREINO_V20_KIT_COMPLETO'
DST_ROOT = ROOT / 'windows_v21_build'
DST = DST_ROOT / 'SSF2X_TREINO_V21_KIT_COMPLETO'
DEL = ROOT / 'delivery/avalaunch_v11_reversal_pilot'
CHIP = DEL / 'ssf2xjdi_training.10'
CHIPS = ('ssf2xjdi_training.10', 'sfxjd.03c', 'sfxjd.04a')
CRC = {c: format(zlib.crc32((DEL / c).read_bytes()), '08X') for c in CHIPS}

# 1) arvore a partir do kit V20 (MAME, BATs, ferramentas ja la dentro) ------
if DST.exists():
    shutil.rmtree(DST)
DST_ROOT.mkdir(exist_ok=True)
def _ignora(base, nomes):
    return {n for n in nomes if n.startswith(('cfg', 'nvram')) or n in ('config', 'logs')}
shutil.copytree(SRC_KIT, DST, ignore=_ignora)
(DST / 'config' / 'valid_cfg').mkdir(parents=True, exist_ok=True)
(DST / 'config' / 'valid_nvram').mkdir(parents=True, exist_ok=True)
(DST / 'logs').mkdir(exist_ok=True)
for lixo in ('MANIFESTO_V20.txt',):
    if (DST / lixo).exists():
        (DST / lixo).unlink()

# 2) chips -----------------------------------------------------------------
for f in CHIPS:
    shutil.copy2(DEL / f, DST / 'paraEPROM' / f)
shutil.copy2(CHIP, DST / 'chips' / 'ssf2xjdi_training.10')

# 3) romset com os chips desta rodada --------------------------------------
with zipfile.ZipFile(DEL / 'romset/ssf2xjr1d.zip') as zin:
    nomes = zin.namelist()
    tmp = Path('/tmp/_romset_v21.zip')
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as zout:
        for n in nomes:
            data = (DEL / n).read_bytes() if n in CHIPS else zin.read(n)
            zi = zipfile.ZipInfo(n, date_time=(2024, 1, 1, 0, 0, 0))
            zi.external_attr = 0o644 << 16
            zout.writestr(zi, data)
    shutil.move(str(tmp), DST / 'roms' / 'ssf2xjr1d.zip')
shutil.copy2(DST / 'roms' / 'ssf2xjr1d.zip', DEL / 'romset/ssf2xjr1d.zip')

# 4) texto da rodada -------------------------------------------------------
CEN = """   foto p41 (partida com o HUD ligado, medidor 8/30 e cronometro 40/128):
     trilha vazia ........... 292 px por linha, com dithering (semi-transparente)
     medidor vermelho ....... 120 px de (255,34,68), 8 px de altura
     cronometro azul ........ 120 px de (85,136,204), 8 px de altura
     numeros ................ na paleta da fonte (branco); nao saiu preto de novo
   invasao de tela, medido na faixa dos lutadores (y = 88..128):
     V21 .................... 193 px escuros NO TOTAL (media 4,7 por linha, max 12)
     V20 (rejeitada) ........ ~288..312 px escuros POR LINHA
     as unicas linhas tocadas pelo HUD sao y = 44..79, acima da cabeca"""

LIN = """   A/B com a MESMA sonda de luta (sonda 33), chip V20 (CCEC037E) e chip V21
   (0DC08E2A), 120 s emulados nos dois, -video none -sound none -nothrottle:
     quadro em que a luta comeca ....... 3457 nos dois chips
     progresso ate t = 3600 ............ identico nos dois chips
     pico do medidor na serra de stun ... 29 nos dois (limite da tabela = 30)
   O painel condensado e as 31 escritas de objeto por quadro das barras nao
   mudaram o tempo de nada.  O caminho do ghost (gravar/tocar), que e onde o
   slow down aparecia na reclamacao original, nao foi mexido nesta rodada e
   vinha medindo vivo 35,61 / gravando 35,95 / tocando 35,91 / parado 35,56
   quadros por tique do relogio do round - diferenca dentro do ruido."""

BLOCO = """
V21 - HUD RETRABALHADO: PAINEL SO DO P1 E DUAS BARRAS FINAS SO DO BONECO
------------------------------------------------------------------------
A V20 foi rejeitada com razao: duas tarjas pretas na altura dos lutadores
comiam a tela e os blocos laranjas das barras nao existiam em lugar nenhum.
Nesta rodada as duas coisas saem e nada novo e inventado.

1) PAINEL DO BOXER CONDENSADO NO LADO DO P1.  Tudo que ficava na segunda
   coluna (STRAIGHT / UPPER DASH / CRAZY BUFFALO e os seis numeros) desceu
   72 px para a esquerda.  O painel inteiro passa a viver em x = 24..263 nas
   mesmas tres linhas, encostado no canto do P1.  NAO EXISTE HUD DO P2: nada
   foi desenhado para o boneco alem das duas barras, e nao existe barra de
   stun do P1.

2) AS DUAS BARRAS, SO DO BONECO, no espaco livre a direita (x 264..335):
   * linha de CIMA = MEDIDOR de stun (vermelho).  Soma a cada golpe que acerta
     o boneco; cheia e o ponto em que o tonto vai sair.
   * linha de BAIXO = CRONOMETRO (azul), a janela que mantem o medidor vivo.
     Cada golpe reabastece; se ele chegar a zero antes do proximo golpe, o
     MEDIDOR E ZERADO JUNTO - exatamente a regra da sua marcacao.
   * logo abaixo, em texto: "medidor/limite" e o valor do cronometro.
   Cada barra tem 12 pastilhas com passo de 8 px (96 px) e 8 px de altura.
   Nada de quadrado de 16 px e nada de bloco colorido estilo Tetris.

3) O DESENHO USA PECA DO PROPRIO JOGO.  Tile 0xF270 - a mesma tira que faz o
   fundo do painel do Boxer - que e uma banda 16x8 com semi-transparencia por
   dithering.  Cores medidas no emulador, nao escolhidas a olho: trilha vazia
   attr 0x0009 = (17,17,17) semi; medidor attr 0x0000 = (255,34,68);
   cronometro attr 0x0007 = (85,136,204).  Com o atributo da caixa do painel
   (0x1109) a trilha NAO pintava nada neste tile - foi medido duas vezes
   (sonda 27 e serie 38/39) e entao corrigido.  Os numeros voltaram a usar a
   paleta da fonte porque o laco das barras troca essa paleta e nao devolvia:
   por isso a rodada anterior saiu com texto preto sobre preto.

4) O LIMITE E LIDO DO CHIP, NAO CHUTADO.  A maquina de stun esta em
   0x007F0AC..0x007F25C:
     0x007F1EE  add.w d0,$5e(a6)        soma no medidor da vitima
     0x007F1F2  lea $7f1c6(pc),a0
     0x007F1F8  move.b $2b1(a6),d0      indice do lutador na tabela
     0x007F1FC  move.w (a0,d0.w),d0     <- o limite vem DA TABELA
     0x007F200  move.w $5e(a6),d1 / cmp.w d0,d1 / bcs continua
     0x007F20A  addq.b #2,$2b1(a6) / andi.b #1e        avanca o limite
     0x007F218  move.b #1,$123(a6)      <- liga o dizzy do jogo
     0x0077EDC  subq.w #1,$5c(a6) ... clr.w $5e(a6)    janela expira, zera
   Tabela em 0x007F1C6 (words): 30, 34, 35, 35, ...  O "34" do script do POF e
   o limite do SEGUNDO dizzy (o primeiro e 30); a barra mostra sempre o valor
   corrente da tabela, lido na hora.
   Base do objeto do boneco = 0xFF884E (o gate compara a6 com 0xffff884e):
   medidor = 0xFF88AC (+0x5E), cronometro = 0xFF88AA (+0x5C), indice =
   0xFF8AFF (+0x2B1), flag do dizzy = 0xFF8871 (+0x123).
   Confirmado em LUTA REAL, sem escrever em campo nenhum.  Na sonda 29 o
   medidor subiu em degraus (13, 25, 31) e foi ZERADO 10 vezes pelo
   cronometro expirando.  Na sonda 33, com o chip desta copia, a serra foi:
   8 -> 10 (cronometro 60) -> 0 -> 8 -> 11 -> 0 -> 16 -> 0 -> 18 -> 0, com o
   medidor caindo a zero SEMPRE que o cronometro chegava a zero antes do
   proximo golpe.  Pico de medidor 29 e de cronometro 63: golpe isolado no
   Boxer soma ~1 por acerto e a janela fecha antes de juntar 30 - por isso o
   dizzy真实 só vem com combo, igual na sua descricao.  Injetar 250 no
   medidor nao liga dizzy de proposito: a comparacao so roda dentro do
   caminho de dano, entao sem golpe o campo e simplesmente refeito.

5) TELA LIVRE, MEDIDA QUADRO A QUADRO.
@CEN@

6) CUSTO POR QUADRO.
@LIN@

7) CONTINUA DA V20, INTACTO (o codigo nao foi tocado nesta rodada): "GRAVANDO"
   e "TOCANDO" aparecem com o HUD do Boxer ligado OU desligado, as etiquetas
   de golpe continuam na tela durante a gravacao e a reproducao, e o aviso nao
   pisca (16/16 quadros nas rajadas do build anterior).  O bloco reservado do
   aviso (0x00701830 / 0x00709830) fica fora da regiao que esta rodada
   remanejou, entao as coordenadas do banner nao mudaram de lugar.

CRCs desta copia (V21): ROM10 @C10@ / ROM3 @C03@ / ROM4 @C04@
Na placa a V21 regrava ROM10 e ROM3; a ROM4 continua o arquivo original do dump.
O roms\\ssf2xjr1d.zip tem exatamente os mesmos bytes do pacote das EPROMs.
""".replace('@CEN@', CEN).replace('@LIN@', LIN)
BLOCO = BLOCO.replace('@C10@', CRC['ssf2xjdi_training.10'])
BLOCO = BLOCO.replace('@C03@', CRC['sfxjd.03c']).replace('@C04@', CRC['sfxjd.04a'])
BLOCO = BLOCO.replace('dizzy真实', 'dizzy de verdade')

# 5) LEIA_ME ---------------------------------------------------------------
txt = (DST / 'LEIA_ME_WINDOWS.txt').read_text(encoding='utf-8')
topo = "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V20"
assert topo in txt, 'topo do LEIA_ME mudou'
txt = txt.replace(topo, "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V21", 1)
assert "SSF2X_TREINO_V20_KIT_COMPLETO.zip" in txt
txt = txt.replace("SSF2X_TREINO_V20_KIT_COMPLETO.zip", "SSF2X_TREINO_V21_KIT_COMPLETO.zip")
marc = "INICIAR_TREINO_V18I.bat              o lancador (abra este)\n"
assert marc in txt, 'marcador do LEIA_ME mudou'
txt = txt.replace(marc, BLOCO + "\n" + marc, 1)
(DST / 'LEIA_ME_WINDOWS.txt').write_text(txt, encoding='utf-8', newline='\r\n')

# 6) manifesto -------------------------------------------------------------
MAN = (
    "SSF2X TREINO V21 - arquivos desta copia\n\n"
    "ROM10 ssf2xjdi_training.10  CRC32 @C10@  (524288 bytes, gravar)\n"
    "ROM3  sfxjd.03c             CRC32 @C03@  (524288 bytes, gravar)\n"
    "ROM4  sfxjd.04a             CRC32 @C04@  (524288 bytes, original do dump)\n\n"
    "Payload do apendice: @PAY@ bytes em 0x380000..  Hook da ROM3 em CPU 0x782A0.\n"
    "Romset do MAME: roms\\ssf2xjr1d.zip (mesmos bytes do pacote das EPROMs).\n\n"
    "O que mudou para a V20: painel do Boxer condensado no lado do P1 (segunda\n"
    "coluna 72 px para a esquerda), duas barras finas e semi-transparentes SO do\n"
    "boneco no lado direito (tile 0xF270, 12 pastilhas de 8 px, medidor vermelho\n"
    "/ cronometro azul), limite lido da tabela real do chip em 0x007F1C6\n"
    "(30 / 34 / 35...), numeros com a paleta da fonte restaurada, nenhuma tarja\n"
    "na altura dos lutadores (193 px escuros no total em y88..128 contra ~290 POR\n"
    "LINHA na V20), nenhum HUD do P2 e nenhuma barra de stun do P1.\n"
).replace('@C10@', CRC['ssf2xjdi_training.10']) \
   .replace('@C03@', CRC['sfxjd.03c']).replace('@C04@', CRC['sfxjd.04a']) \
   .replace('@PAY@', str(CHIP.stat().st_size))
(DST / 'MANIFESTO_V21.txt').write_text(MAN, encoding='utf-8', newline='\r\n')

# 7) zip -------------------------------------------------------------------
zpath = DEL / 'SSF2X_TREINO_V21_KIT_COMPLETO.zip'
if zpath.exists():
    zpath.unlink()
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for item in sorted(DST.rglob('*')):
        z.write(item, arcname=str(Path('SSF2X_TREINO_V21_KIT_COMPLETO') / item.relative_to(DST)))
print('KIT', zpath, zpath.stat().st_size, 'bytes')
print('CRCs', CRC)
print('md5', subprocess.run(['md5sum', str(zpath)], capture_output=True, text=True).stdout.split()[0])
