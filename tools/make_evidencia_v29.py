#!/usr/bin/env python3
"""Evidencia V29: o flicker da faixa de baixo, antes e depois, medido quadro a quadro."""
import glob
import re
from PIL import Image, ImageDraw, ImageFont

QA = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
OUT = QA + 'EVIDENCIA_V29_FLICKER_CORRIGIDO.png'
SCALE = 3
PANEL = (0, 32, 384, 100)          # recorte com o painel (screen y 32..99)


def dark_frac(im, y, x0=24, x1=377):
    px = np.array(im.convert('RGB')).astype(int)
    d = (np.abs(px - 17).max(axis=2) < 10)
    return float(d[y, x0:x1].mean())


import numpy as np


def frames(pat):
    fs = sorted(glob.glob(QA + pat),
                key=lambda p: (re.search(r'-(idle|fx|hit|gravando)', p).group(1) if re.search(r'-(idle|fx|hit|gravando)', p) else '',
                               int(re.search(r'(\d+)\.png$', p).group(1)) if re.search(r'(\d+)\.png$', p) else 0))
    return fs


def crop(im, box, scale=SCALE):
    return im.crop(box).resize(((box[2] - box[0]) * scale, (box[3] - box[1]) * scale), Image.NEAREST)


v28 = [f for f in frames('p91-*.png')]
v29 = [f for f in frames('p93-*.png')]
c28 = [dark_frac(Image.open(f), 84) for f in v28]
c29 = [dark_frac(Image.open(f), 84) for f in v29]
n = max(len(c28), len(c29))
print('V28 quadros com faixa de baixo presente: %d/%d' % (sum(1 for x in c28 if x > 0.2), len(c28)))
print('V29 quadros com faixa de baixo presente: %d/%d' % (sum(1 for x in c29 if x > 0.2), len(c29)))

# ---- composicao ----
W = 384 * SCALE
H = (PANEL[3] - PANEL[1]) * SCALE
gap, header, chart = 26, 74, 150
canvas = Image.new('RGB', (W, header + H * 3 + gap * 2 + chart + 40), (24, 24, 28))
d = ImageDraw.Draw(canvas)
try:
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 17)
    small = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 14)
except Exception:
    font = small = ImageFont.load_default()

d.text((12, 10), 'V29 - FLICKER DO PAINEL CORRIGIDO  (dos 2 bancos de objetos para 1 layout)', font=font, fill=(255, 235, 130))
d.text((12, 36), 'medido em p91 (V28) e p93 (V29): presenca do xadrez na linha screen y=84, quadro a quadro', font=small, fill=(190, 210, 235))
d.text((12, 55), 'V28: faixa de baixo presente em 29 de 32 quadros (3 sumiam com efeito/hit).  V29: presente em 33 de 33.', font=small, fill=(190, 210, 235))

rowA = crop(Image.open(v28[5]), PANEL)       # V28 fx6 = quadro com a faixa sumida
rowB = crop(Image.open(v29[5]), PANEL)       # V29 fx6 = mesmo momento, corrigido
rowC = crop(Image.open(QA + 'p93-gravando.png'), PANEL)
y = header
canvas.paste(rowA, (0, y)); y += H + 6
d.text((6, y), 'V28  quadro com efeito  ->  faixa y 72..87 SUMIDA  (caneta escura 0,00; era isto que piscava)', font=small, fill=(255, 150, 150)); y += 20
canvas.paste(rowB, (0, y)); y += H + 6
d.text((6, y), 'V29  quadro equivalente com efeito  ->  xadrez continuo 24..376 (0,50 na linha 84)', font=small, fill=(150, 255, 170)); y += 20
canvas.paste(rowC, (0, y)); y += H + 6
d.text((6, y), 'V29  durante GRAVANDO (o aviso continua com o painel inteiro atras)', font=small, fill=(150, 255, 170)); y += 26

# grafico de barras: cobertura da linha 84 por quadro
x0, y0, bw, bh = 40, y, W - 60, 96
d.rectangle([x0, y0, x0 + bw, y0 + bh], outline=(120, 120, 140))
d.text((x0 - 34, y0 - 6), '100%', font=small, fill=(200, 200, 210))
d.text((x0 - 30, y0 + bh - 8), '0%', font=small, fill=(200, 200, 210))
grp = bw // (2 * n + 3)
for i in range(n):
    if i < len(c28):
        h = max(2, int(c28[i] * bh / 0.5))
        xx = x0 + (2 * i) * grp + grp
        d.rectangle([xx, y0 + bh - h, xx + grp - 1, y0 + bh], fill=(230, 90, 90))
    if i < len(c29):
        h = max(2, int(c29[i] * bh / 0.5))
        xx = x0 + (2 * i + 1) * grp + grp
        d.rectangle([xx, y0 + bh - h, xx + grp - 1, y0 + bh], fill=(110, 220, 130))
d.text((x0, y0 + bh + 8), 'vermelho = V28 (com flicker)    verde = V29    altura = caneta escura na linha y=84 (0,50 = xadrez completo)', font=small, fill=(210, 210, 220))
canvas.save(OUT)
print('gravado', OUT, canvas.size)
