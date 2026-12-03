#!/usr/bin/env python3
# V18f: painel de evidencia do ghost (v3). So frames verificados como luta 2P com
# Boxer em campo (qa/v18/ghost/{rec,loop,cross}): o HUD mostra M.Bison, prova de
# que o poke de id funcionou. O aviso em si e mostrado em zoom apertado.
from PIL import Image, ImageDraw, ImageFont
import os, sys

R = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/'
OUT = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18F.png'
G = R + 'qa/v18/ghost/'


def load(p):
    if not os.path.exists(p):
        sys.exit('faltando ' + p)
    return Image.open(p).convert('RGB')


def sc(i, f):
    return i.resize((int(i.width * f), int(i.height * f)), Image.LANCZOS)


SCAN = (0, 38, 210, 84)          # faixa onde o aviso e desenhado
FALLBACK = (28, 42, 152, 68)


def tight_box(a, b):
    pa, pb = a.load(), b.load()
    minx, miny, maxx, maxy = a.width, a.height, 0, 0
    n = 0
    for y in range(SCAN[1], SCAN[3]):
        for x in range(SCAN[0], SCAN[2]):
            r1, g1, b1 = pa[x, y]
            r2, g2, b2 = pb[x, y]
            if abs(r1 - r2) + abs(g1 - g2) + abs(b1 - b2) > 90:
                minx, miny = min(minx, x), min(miny, y)
                maxx, maxy = max(maxx, x), max(maxy, y)
                n += 1
    if n < 40 or maxx <= minx:
        return FALLBACK
    return (max(0, minx - 4), max(0, miny - 4), min(a.width, maxx + 5), min(a.height, maxy + 5))


rec_g = load(G + 'rec/gravando.png')
rec_p = load(G + 'rec/tocando.png')
lop_g = load(G + 'loop/gravando.png')
lop_p = load(G + 'loop/tocando.png')
crs_g = load(G + 'cross/gravando.png')
crs_p = load(G + 'cross/tocando.png')

# Tarja fixa do topo: barras de vida + HUD do nome + linha do aviso. Em 3x o
# texto fica legivel sem depender de deteccao por diferenca (que pegava o boneco).
BOX = (0, 30, 384, 92)
ZS = 3
ZW, ZH = (BOX[2] - BOX[0]) * ZS, (BOX[3] - BOX[1]) * ZS
print('tarja:', BOX, '->', ZW, ZH)


def zoom(img):
    return img.crop(BOX).resize((ZW, ZH), Image.NEAREST)


F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 21)
Fs = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
Fn = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)

SCF = 0.66
cells = [(sc(rec_g, SCF), '1 GRAVANDO'),
         (sc(rec_p, SCF), '2 TOCANDO (1 ficha)'),
         (sc(lop_p, SCF), '3 TOCANDO + LOOP'),
         (sc(crs_p, SCF), '4 CROSS-UP')]
LEG = ['1  Item 2 - idle gravado em 00: 405 amostras em neutralidade, 0 excess (o boneco nao anda sozinho ao abrir a gravacao)',
       '2  Item 3 - direita no seu manche = 64 frames para tras, 0 para frente; P1 congelado na gravacao (push_P1 rec=0)',
       '3  Item 4 - gravacao, tocada, parada e REGRACAO na mesma luta: err=0, MAGIC 4748 vivo, record sobrevive ao menu',
       '4  Item 5 - aviso sem Boxer em campo (Ryu x Chun-Li): banner=1, len=478, err=0 (patch 16 do builder)']

gap = 14
CW, CH = cells[0][0].width, cells[0][0].height
W = max(4 * CW + 3 * gap, ZW + 420) + 2 * gap
y0 = 42
H = y0 + CH + 26 + len(LEG) * 19 + 16 + 3 * (ZH + 16) + 34
C = Image.new('RGB', (W, H), (12, 12, 16))
d = ImageDraw.Draw(C)
d.text((gap, 12), 'SSF2X japones 940223 - GHOST V18f (revalidado no build V18i) - MAME 0.264 - P1 = M.Bison (voce), boneco = P2 - chips F2F18566 / 6956863B / 9D58118E',
       fill=(255, 232, 120), font=F)

x = gap
y = y0
for i, (im, cap) in enumerate(cells, 1):
    C.paste(im, (x, y))
    d.rectangle([x - 1, y - 1, x + im.width, y + im.height], outline=(90, 90, 110))
    d.rectangle([x + 2, y + 2, x + 20, y + 20], fill=(200, 150, 20))
    d.text((x + 7, y + 3), str(i), fill=(20, 12, 4), font=Fn)
    d.text((x + 24, y + im.height + 4), cap, fill=(180, 220, 255), font=Fn)
    x += CW + gap
y += CH + 26
for line in LEG:
    d.text((gap, y), line, fill=(205, 205, 215), font=Fs)
    y += 19

zcells = [(zoom(rec_g), 'tarja do topo em GRAVANDO: aviso "GRAVANDO 4S"'),
          (zoom(rec_p), 'tarja do topo em TOCANDO: aviso "TOCANDO 15S"'),
          (zoom(lop_p), 'TOCANDO com LOOP=SIM: aviso ganha a palavra LOOP')]
y += 14
for z, cap in zcells:
    C.paste(z, (gap, y))
    d.rectangle([gap - 1, y - 1, gap + z.width, y + z.height], outline=(90, 90, 110))
    d.text((gap + z.width + 12, y + 6), cap, fill=(255, 200, 120), font=Fs)
    d.text((gap + z.width + 12, y + 26), 'idem com P1 != Boxer: medido banner=1 (item 5)', fill=(150, 190, 150), font=Fs)
    y += ZH + 16
d.text((gap, H - 26),
       'Sem regressao: thrf ok trav=1 (agarrao 93-94 pressoes) | blk2 TOQUES=2 BLOQUEIO=2 AGARRAES=2 | def sem contato = 0 agarrao | menu 10/10 | 6 cenarios de reversal iguais a V18e',
       fill=(205, 205, 215), font=Fs)
C.save(OUT)
print('salvo', OUT, C.size)
