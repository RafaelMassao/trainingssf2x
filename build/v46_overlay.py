#!/usr/bin/env python3
# Overlay: desenha a caixa ESPERADA (tabelas do jogo) em cima da foto e amplia.
# O traco assado tem de cair exatamente sobre o retangulo magenta; nada pode
# aparecer fora dele e todos os cantos tem de fechar.
#
# Uso: python3 tools/v46_overlay.py p46 saida.png [shots separados por virgula]
import sys
from PIL import Image, ImageDraw

BASE = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
TAG, OUTP = sys.argv[1], sys.argv[2]
SEL = [int(x) for x in sys.argv[3].split(',')] if len(sys.argv) > 3 else None

rects = {}
for ln in open(BASE + TAG + '.csv'):
    p = ln.strip().split(',')
    if len(p) == 8:
        s, pl, nm, slot, L, R, T, B = p
        rects.setdefault(int(s), []).append((pl, nm, int(slot), int(L), int(R), int(T), int(B)))
shots = sorted(rects) if SEL is None else [s for s in SEL if s in rects]

COR = {0: (255, 0, 255), 1: (0, 255, 255), 2: (255, 255, 0),
       3: (255, 255, 255), 4: (128, 0, 255), 5: (255, 128, 0)}
Z = 4
tiles = []
for k in shots[:6]:
    A = np_A = Image.open(f'{BASE}{TAG}/p{k:03d}.png').convert('RGB')
    rs = rects[k]
    x0 = max(min(r[3] for r in rs) - 14, 0)
    x1 = min(max(r[4] for r in rs) + 14, 383)
    y0 = max(min(r[5] for r in rs) - 14, 0)
    y1 = min(max(r[6] for r in rs) + 14, 223)
    im = A.crop((x0, y0, x1 + 1, y1 + 1)).resize(((x1 - x0 + 1) * Z, (y1 - y0 + 1) * Z),
                                                 Image.NEAREST)
    d = ImageDraw.Draw(im)
    for (pl, nm, slot, L, R, T, B) in rs:
        c = COR.get(slot, (255, 0, 255))
        d.rectangle([(L - x0) * Z, (T - y0) * Z, (R - x0) * Z + Z - 1, (B - y0) * Z + Z - 1],
                    outline=c, width=2)
        d.text(((L - x0) * Z + 2, (T - y0) * Z - 12), f'{nm}{pl}', fill=c)
    tiles.append((k, im))

if not tiles:
    print('sem fotos')
    sys.exit(1)
W = max(t.width for _, t in tiles) + 10
H = sum(t.height + 24 for _, t in tiles) + 10
sheet = Image.new('RGB', (W, H), (18, 18, 22))
dr = ImageDraw.Draw(sheet)
y = 4
for k, t in tiles:
    sheet.paste(t, (5, y + 20))
    dr.text((7, y + 4),
            f'{TAG} q{k}: magenta=HIT  ciano=VULNERO  amarelo=EMPURRAO  '
            f'branco=GRAB chao  violeta=GRAB ar  laranja=ALCANCE',
            fill=(255, 255, 255))
    y += t.height + 24
sheet.save(OUTP)
print(f'{OUTP} {sheet.size} shots={[k for k, _ in tiles]}')
