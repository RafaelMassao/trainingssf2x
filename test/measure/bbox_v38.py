#!/usr/bin/env python3
"""Onde cada grupo de azulejos cai na tela (V38).

cor_v38.py diz QUE cor aparece; este script diz ONDE estao os azulejos de cada
attr (bbox + retangulos por caixa) e desenha um mapa ASCII com a cor observada
em cada pixel da area, para comparar com a geometria do contrato POF.

Uso: python3 bbox_v38.py TAG QUADRO [x0 y0 x1 y1]
"""
import sys, os, re, collections
from PIL import Image

OUT = os.path.dirname(os.path.abspath(__file__)) + '/'
CORES = {(255, 0, 0): 'R', (0, 0, 255): 'B', (0, 255, 0): 'G',
         (255, 255, 255): 'W', (34, 34, 34): 'K', (255, 255, 0): 'Y'}


def linhas_do_quadro(tag, nm):
    txt = open(OUT + tag + '.log').read().split('\n')
    try:
        i = next(n for n, l in enumerate(txt) if l.startswith(f'{tag} {nm} '))
    except StopIteration:
        sys.exit(f'quadro {nm} nao esta no log de {tag}')
    return txt[i], [l.strip() for l in txt[i + 1:i + 9] if l.startswith('   ')]


def tiles(diaglines):
    for l in diaglines:
        if l.startswith('POOLLST'):
            return l[8:].split()
    return []


def rects(tlist):
    """Agrupa azulejos por attr e por objeto contiguo (mesma origem x ou y)."""
    g = collections.defaultdict(list)
    for e in tlist:
        m = re.match(r'(\d+):([0-9A-F]{4}),([0-9A-F]{4}),([HV]),([0-9A-F]{4})', e)
        if not m:
            continue
        ox = int(m.group(2), 16) & 0x0fff
        oy = int(m.group(3), 16) & 0x0fff
        attr = int(m.group(5), 16) & 0x1f
        sx = ox - 64
        x0, y0, x1, y1 = (sx, oy - 1, sx + 15, oy - 1) if m.group(4) == 'H' \
            else (sx, oy - 16, sx, oy - 1)
        g[attr].append((m.group(4), x0, y0, x1, y1))
    return g


def main():
    tag, nm = sys.argv[1], sys.argv[2]
    head, bl = linhas_do_quadro(tag, nm)
    m = re.search(r'usados_lua=\{([^}]*)\}', head)
    print(head[:210])
    g = rects(tiles(bl))
    for attr in sorted(g):
        v = g[attr]
        xs = [c[1] for c in v] + [c[3] for c in v]
        ys = [c[2] for c in v] + [c[4] for c in v]
        print(f'  attr {attr:2d}: {len(v):3d} azulejos  bbox x {min(xs)}..{max(xs)} '
              f'y {min(ys)}..{max(ys)}')
    if len(sys.argv) > 3:
        x0, y0, x1, y1 = map(int, sys.argv[3:7])
        im = Image.open(OUT + f'{tag}-{nm}.png').convert('RGB')
        px = im.load()
        print('  mapa %d..%d x %d..%d (. = fundo)' % (x0, x1, y0, y1))
        print('     ' + ''.join(str((x // 10) % 10) for x in range(x0, x1 + 1)))
        for y in range(y0, y1 + 1):
            row = ''.join(CORES.get(px[x, y], '.') for x in range(x0, x1 + 1))
            print(f'  {y:3d} {row}')


main()
