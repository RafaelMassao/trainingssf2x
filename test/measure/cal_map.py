#!/usr/bin/env python3
"""Le a foto da sonda de calibracao e devolve o mapa attr -> pagina de paleta.

Uso: python3 cal_map.py [TAG]   (padrao v38cal)

A sonda escreve, para cada pagina p, um traco horizontal com attr = p em
x de tela 340 e y de tela 30+4*p, e a caneta 1 de cada pagina recebe uma cor
unica.  Aqui refazemos a conta da cor (formato 0xIBGR da CPS-2, brilho I no
nibble 15-12), lemos o pixel de cada linha da escada e procuramos em QUAL
pagina aquela cor esta na paleta real lida pelo Lua (CALPAL).  Linha com cor
da propria pagina = identidade; linha com cor de outra pagina = a maquina
usa outra pagina para aquele attr.
"""
import re, sys
from PIL import Image

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
tag = sys.argv[1] if len(sys.argv) > 1 else 'v38cal'
txt = open(OUT + tag + '.log').read()

mp = re.search(r'CALPAL (.*)', txt)
me = re.search(r'ESCADA (.*)', txt)
if not mp or not me:
    sys.exit('log sem CALPAL/ESCADA:\n' + txt[:400])

pal = {int(k): '0f' + v for k, v in re.findall(r'(\d+):([0-9A-F]{3})', mp.group(1))}
def rgb(h):
    v = int(h, 16)
    I, B, G, R = (v >> 12) & 15, (v >> 8) & 15, (v >> 4) & 15, v & 15
    k = (0x0f + (I << 1)) * 17 // 45 if I else 0
    return (R * 17, G * 17, B * 17) if I == 15 else (R * k, G * k, B * k)
c2p = {}
for p, c in pal.items():
    c2p.setdefault(rgb(c), []).append(p)

esc = {}
for k, x, y, t, a in re.findall(r'(\d+):([0-9A-F]{4}),([0-9A-F]{4}),([0-9A-F]{4}),([0-9A-F]{4})', me.group(1)):
    esc[int(a, 16)] = (int(x, 16), int(y, 16))
print(f'{len(esc)} linhas de escada lidas; DBG={re.search(rb"DBG agora=(\d+)", txt.encode()).group(1).decode() if "DBG agora" in txt else "?"}')

im = Image.open(OUT + tag + '.png').convert('RGB')
px, W, H = im.load(), *im.size
ok = trocas = descon = 0
rel = []
for attr in sorted(esc):
    ox, oy = esc[attr]
    sx, sy = ox - 64, oy - 1
    if not (0 <= sx and 0 <= sy < H):
        continue
    cores = {}
    for xx in range(sx, min(sx + 16, W)):
        c = px[xx, sy]
        cores[c] = cores.get(c, 0) + 1
    dom = max(cores, key=lambda c: cores[c])
    pages = c2p.get(dom, [])
    if pages == [attr]:
        ok += 1; st = 'identidade'
    elif pages:
        trocas += 1; st = f'TROCA attr{attr}->pag{pages}'
    else:
        descon += 1; st = f'cor {dom} fora da paleta (n={cores[dom]})'
    rel.append(f'  attr {attr:2d} y={sy:3d} visto={dom} n={cores[dom]:2d} pag={pages} {st}')
print(f'identidade={ok} trocas={trocas} nao-reconhecidas={descon}')
print('\n'.join(rel))
