#!/usr/bin/env python3
"""V20: reempacota o kit Windows com os chips da rodada do HUD (barras de stun).

Saidas:
  windows_v20_build/SSF2X_TREINO_V20_KIT_COMPLETO/          (arvore)
  delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V20_KIT_COMPLETO.zip

Partimos do kit V19 (MAME dentro, BATs, ferramentas) e trocamos os chips.
"""
from pathlib import Path
import shutil
import subprocess
import zipfile
import zlib

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
SRC_KIT = ROOT / 'windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO'
DST_ROOT = ROOT / 'windows_v20_build'
DST = DST_ROOT / 'SSF2X_TREINO_V20_KIT_COMPLETO'
DEL = ROOT / 'delivery/avalaunch_v11_reversal_pilot'

CRC = {}
for chip in ('ssf2xjdi_training.10', 'sfxjd.03c', 'sfxjd.04a'):
    CRC[chip] = format(zlib.crc32((DEL / chip).read_bytes()), '08X')

# 1) arvore nova a partir do kit V19 ----------------------------------------
if DST.exists():
    shutil.rmtree(DST)
DST_ROOT.mkdir(exist_ok=True)
# Nao levamos o lixo de QA do kit V19: pastas cfg*/nvram* criadas pelas sondas.
def _ignora(base, nomes):
    return {n for n in nomes
            if n.startswith(('cfg', 'nvram')) or n in ('config', 'logs')}
shutil.copytree(SRC_KIT, DST, ignore=_ignora)
(DST / 'config' / 'valid_cfg').mkdir(parents=True, exist_ok=True)
(DST / 'config' / 'valid_nvram').mkdir(parents=True, exist_ok=True)
(DST / 'logs').mkdir(exist_ok=True)

# 2) chips e romset da V20 --------------------------------------------------
for f in ('ssf2xjdi_training.10',):
    shutil.copy2(DEL / f, DST / 'chips' / f)
    shutil.copy2(DEL / f, DST / 'paraEPROM' / f)
shutil.copy2(DEL / 'sfxjd.03c', DST / 'paraEPROM' / 'sfxjd.03c')
shutil.copy2(DEL / 'sfxjd.04a', DST / 'paraEPROM' / 'sfxjd.04a')
shutil.copy2(DEL / 'romset/ssf2xjr1d.zip', DST / 'roms' / 'ssf2xjr1d.zip')

# 3) LEIA_ME ---------------------------------------------------------------
txt = (DST / 'LEIA_ME_WINDOWS.txt').read_text(encoding='utf-8')

velho_topo = "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V18i"
assert velho_topo in txt, 'topo do LEIA_ME mudou'
txt = txt.replace(velho_topo,
                  "SSF2X X (japones, 940223, dump Avalaunch) - MODO TREINO V20", 1)
nome_zip = "SSF2X_TREINO_V18I_KIT_COMPLETO.zip"
assert nome_zip in txt, 'nome do zip no LEIA_ME mudou'
txt = txt.replace(nome_zip, "SSF2X_TREINO_V20_KIT_COMPLETO.zip")

bloco = """
V20 - HUD: AVISO DO GHOST FORA DO HUD, ETIQUETAS PRESERVADAS, BARRAS DE STUN
-----------------------------------------------------------------------------
Tres coisas pedidas nesta rodada, todas conferidas no emulador:

1) "GRAVANDO" e "TOCANDO" agora aparecem com o HUD do Boxer LIGADO ou
   DESLIGADO.  Antes o aviso era desenhado dentro do corpo do HUD, entao com
   HUD = NAO ele sumia junto.  Agora existe um caminho proprio: quando o HUD
   esta desligado so sai o aviso (sem etiquetas e sem barras); quando o Boxer
   nao esta em campo o aviso tambem sai.

2) As etiquetas de golpe (S STRAIGHT, G UPPER, E. HEADBUTT, CRAZY BUFFALO) e as
   linhas ST / CN continuam na tela durante a gravacao e durante a reproducao.
   Antes, com o ghost ativo, o desenho do HUD era substituido pelo painel do
   replay e o texto sumia (so ficavam os numeros).

3) DUAS BARRAS DE STUN para cada lado, como no script do POF:
   * ST (medidor) = quanto falta para o tonto.  Enche a cada golpe recebido e
     fica cheia quando o dizzy vai sair.  Calibrado com o valor real do jogo:
     3 unidades por segmento, barra cheia em 24 - o dizzy apareceu nos testes
     entre 24 e 28 unidades do campo nativo.
   * CN (contador / "link") = a janela entre os golpes.  Da um salto a cada
     golpe e cai uma unidade por quadro; quando chega a zero o medidor e
     zerado junto (e por isso que o combo "esfria" se voce demorar).  Cheia em
     88 unidades (pico medido no campo: 84; um golpe forte da ~45).
   Os campos lidos sao as mesmos do script do POF: +0x5F (medidor) e +0x5D
   (contador) do objeto do lutador - P1 em 0xFF84AD/0xFF84AB e P2 em
   0xFF88AD/0xFF88AB.
   Com STUN = NUNCA o jogo zera esses campos todo quadro, entao a barra do
   boneco vem de uma sombra interna: o modo de treino conta os golpes que
   teriam entrado (mesma escala) e mostra o stun que estaria acumulado.  Com
   STUN = NORMAL a barra e o valor vivo do jogo.
   Os seis numeros dos golpes ficaram mais proximos dos nomes (encostados no
   rotulo, sem o buraco de antes).
   Conferido pixel a pixel no teste com STUN = NUNCA: sombra com 21 (medidor)
   e 64 (janela) acendeu exatamente 7 segmentos em ST e 5 em CN, e a trilha
   escura fechou as 8 posicoes (1 e 3 vazios) - geometria certa nos dois lados.
4) O AVISO DEIXOU DE PISCAR.  Com o HUD do Boxer ligado, "GRAVANDO/TOCANDO"
   sumia 1 quadro a cada 7 (medido na rodada anterior: 263 -> 14 -> 263 pixels
   de texto).  Causa: os registros do aviso eram escritos no meio da passagem do
   HUD e outro escritor da mesma faixa da fila de objetos os derrubava.  Agora o
   aviso vive num bloco reservado (20 registros no topo da janela do overlay,
   enderecos 0x00701830 / 0x00709830), desenhado DEPOIS da varredura que limpa o
   resto da fila, e e apagado quando a gravacao termina.  Rajadas de 16 quadros
   no build final: gravando com HUD 16/16, tocando com HUD 16/16, gravando sem
   HUD 12/12, tocando sem HUD 8/8, tocando sem Boxer em campo 8/8 (baseline sem
   ghost = 14 px de texto, com aviso = 232..264 px em TODOS os quadros).

Como os segmentos foram desenhados: nenhuma celula da fonte do jogo e um
quadrado cheio (a primeira tentativa saiu cheia de "?" porque 0xBF na pagina da
fonte e o glifo de interrogacao).  Varremos a folha de UI do jogo EM EXECUCAO,
por dentro da geometria das barras, e medimos o RGB real de cada bloco: o tile
0xF25C muda de cara conforme o atributo - com a paleta da fonte (attr 0x000D)
vira laranja (255,170,34 ate 255,238,170) e vai virando o preenchimento; com a
paleta da caixa (attr 0x1109) vira solido opaco (17,17,17, desvio 0.0) e vira a
trilha vazia.  Cada barra tem 8 segmentos de 16 px (128 px), P1 comecando na
tela x=48 e P2 em x=208; ST em y=86..101 e CN em y=104..119.
A tarja escura atras do "GRAVANDO/TOCANDO" foi testada e RETIRADA: cada bloco
de fundo custa um registro na fila de objetos e, no quadro cheio, e o rabo da
fila que e descartado - o texto e que sumia primeiro.  O aviso foi movido para a
faixa y=32..40 (livre: o checker do HUD comeca em 48 e as barras em 86), onde o
fundo do cenario ja da contraste suficiente.

CRCs desta copia (V20): ROM10 %s / ROM3 %s / ROM4 %s
Na placa V20 regrava ROM10 e ROM3; a ROM4 continua o arquivo original do dump.
O roms\\ssf2xjr1d.zip tem exatamente os mesmos bytes do conteudo de
SSF2X_V11_REVERSAL_PILOT.zip (pacote das EPROMs).

Custo por quadro.  As barras sao desenhadas uma vez por quadro dentro do HUD que
ja existia e a sombra decai uma vez por VBlank no tick do ghost: nenhum gate
novo na ROM4, nenhum laco extra por quadro.  Medido no build final (ROM10 CCEC037E) com o relogio do
round como regua (mesma metodologia do MEDIR_SLOWDOWN.bat, HUD do Boxer ligado e
golpe conectado a cada 34 quadros nas quatro fases):
   vivo      35,61 quadros por tique do relogio
   gravando  35,95  (razao 1,010)
   tocando   35,91  (razao 1,008)
   parado    35,56  (razao 0,998)
Ou seja: gravando e tocando custam o mesmo que o jogo limpo, dentro do ruido da
medicao - nao ha slow down.  Use MEDIR_SLOWDOWN.bat na sua maquina se quiser
conferir: la o numero de referencia da V19 era ~22,6 por tique.
""" % (CRC['ssf2xjdi_training.10'], CRC['sfxjd.03c'], CRC['sfxjd.04a'])

marc = "INICIAR_TREINO_V18I.bat              o lancador (abra este)\n"
assert marc in txt
txt = txt.replace(marc, bloco + "\n" + marc, 1)
(DST / 'LEIA_ME_WINDOWS.txt').write_text(txt, encoding='utf-8', newline='\r\n')

# 4) manifesto -------------------------------------------------------------
(DST / 'MANIFESTO_V20.txt').write_text(
    "SSF2X TREINO V20 - arquivos desta copia\n\n"
    "ROM10 ssf2xjdi_training.10  CRC32 %s  (524288 bytes, gravar)\n"
    "ROM3  sfxjd.03c             CRC32 %s  (524288 bytes, gravar)\n"
    "ROM4  sfxjd.04a             CRC32 %s  (524288 bytes, original do dump)\n\n"
    "Payload do apendice: %d bytes em 0x380000..\n"
    "Romset do MAME: roms\\ssf2xjr1d.zip (mesmos bytes do pacote das EPROMs).\n"
    % (CRC['ssf2xjdi_training.10'], CRC['sfxjd.03c'], CRC['sfxjd.04a'],
       (DEL / 'ssf2xjdi_training.10').stat().st_size),
    encoding='utf-8', newline='\r\n')

# 5) zip ------------------------------------------------------------------
zpath = DEL / 'SSF2X_TREINO_V20_KIT_COMPLETO.zip'
if zpath.exists():
    zpath.unlink()
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for item in sorted(DST.rglob('*')):
        z.write(item, arcname=str(Path('SSF2X_TREINO_V20_KIT_COMPLETO') / item.relative_to(DST)))
print('KIT', zpath, zpath.stat().st_size, 'bytes')
print('CRCs', CRC)
print('md5', subprocess.run(['md5sum', str(zpath)], capture_output=True, text=True).stdout.split()[0])
