#!/usr/bin/env python3
"""Recorta e amplia regioes dos PNGs da V37 para inspecao visual."""
import sys
from PIL import Image

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
# (tag, foto, box de corte)  box = (x0, y0, x1, y1)
ALVOS = eval(sys.argv[1])
FATOR = int(sys.argv[2]) if len(sys.argv) > 2 else 3
paineis = []
for tag, nm, box in ALVOS:
    im = Image.open(OUT + f'{tag}-{nm}.png').convert('RGB')
    cr = im.crop(box)
    cr = cr.resize((cr.width * FATOR, cr.height * FATOR), Image.NEAREST)
    paineis.append((f'{tag}-{nm}', cr))
larga = max(p.width for _, p in paineis)
alta = sum(p.height + 18 for _, p in paineis)
folha = Image.new('RGB', (larga, alta), (20, 20, 20))
from PIL import ImageDraw
d = ImageDraw.Draw(folha)
y = 0
for nm, p in paineis:
    d.text((3, y + 3), nm, fill=(255, 255, 0))
    folha.paste(p, (0, y + 18))
    y += p.height + 18
nome = OUT + 'zoom_' + '_'.join(a[1] for a in ALVOS) + '.png'
folha.save(nome)
print(nome, folha.size)
