#!/usr/bin/env python3
"""Prova de cor da V38, azulejo por azulejo.

Uso: python3 cor_v38.py TAG [quadro ...]
  TAG    prefixo dos arquivos (v38q)
  quadro nome do SHOT (ligado soco2 ar2 ...); padrao: todos que tiverem POOLLST

Para cada azulejo escrito no pool das caixas (POOLLST do log da Lua) o script
reconstroi os 16 pixels que aquele azulejo desenha (linha horizontal em
obj_y-1, coluna vertical em obj_x-64 entre obj_y-16 e obj_y-1), le o PNG do
mesmo quadro e conta quantes daqueles pixels estao com a COR ESPERADA da
pagina.  A pagina de cada slot vem da linha "REDD=4:F00F BLUD=5:FF00 ..." do
proximo diag.  Assim a prova nao depende de contar pixels soltos na tela:
ou o retangulo esta desenhado na cor certa, ou nao esta.
"""
import sys, os, re, collections
from PIL import Image

OUT = os.path.dirname(os.path.abspath(__file__)) + '/'
CORES = {(255, 0, 0): 'RED', (0, 0, 255): 'BLUE', (0, 255, 0): 'GREEN',
         (255, 255, 255): 'WHITE', (34, 34, 34): 'DARK', (255, 255, 0): 'YELLOW'}
NOME = {'REDD': 'RED', 'BLUD': 'BLUE', 'GRND': 'GREEN', 'WHT': 'WHITE',
        'DRK': 'DARK', 'YEL': 'YELLOW'}


def blocos(tag):
    txt = open(OUT + tag + '.log').read().split('\n')
    res, cur, head = [], None, None
    for l in txt:
        m = re.match(rf'^{tag} (\S+) ', l)
        if m:
            if cur is not None:
                res.append((head, cur))
            head, cur = m.group(1), {'diag': l, 'lines': []}
        elif cur is not None and l.startswith('   '):
            cur['lines'].append(l.strip())
    if cur is not None:
        res.append((head, cur))
    return res


def paginas(diag):
    pg = {}
    for m in re.finditer(r'(\w+)=(\d+):([0-9A-F]{4})', diag):
        if m.group(1) in NOME:
            pg[int(m.group(2), 10)] = NOME[m.group(1)]
    return pg


def sw(a):
    # V38.2: attr = pagina, sem permuta (MAME cps1_v.cpp:2760). A aparente
    # troca de paginas vinha da ordem dos canais da caneta (0xIRGB), corrigida
    # na tabela GH_V38_COL do modulo.
    return a
def tiles(lines):
    for l in lines:
        if l.startswith('POOLLST'):
            return l[8:]
    return None


def medir(tag, nm, pg, tlist):
    im = Image.open(OUT + f'{tag}-{nm}.png').convert('RGB')
    px, W, H = im.load(), *im.size
    acc = collections.defaultdict(lambda: [0, 0, collections.Counter()])
    for e in tlist.split():
        m = re.match(r'(\d+):([0-9A-F]{4}),([0-9A-F]{4}),([HV]),([0-9A-F]{4})', e)
        if not m:
            continue
        ox = int(m.group(2), 16) & 0x0fff
        oy = int(m.group(3), 16) & 0x0fff
        kind, attr = m.group(4), int(m.group(5), 16) & 0x1f
        sx = ox - 64
        pts = ([(sx + k, oy - 1) for k in range(16)] if kind == 'H'
               else [(sx, oy - 16 + k) for k in range(16)])
        pts = [p for p in pts if 0 <= p[0] < W and 0 <= p[1] < H]
        exp = pg.get(sw(attr), '?')
        for X, Y in pts:
            got = CORES.get(px[X, Y], 'outro')
            acc[attr][1] += 1
            if got == exp:
                acc[attr][0] += 1
            acc[attr][2][got] += 1
    return acc


def main():
    tag = sys.argv[1]
    want = sys.argv[2:]
    for nm, blk in blocos(tag):
        if want and nm not in want:
            continue
        tlist = tiles(blk['lines'])
        if not tlist:
            continue
        pg = paginas(blk['diag'])
        c2 = re.search(r'C=(\d+)/(\d+)/(\d+)', blk['diag'])
        print(f'--- {tag}-{nm}.png  paginas={{{", ".join(str(k)+":"+v for k,v in sorted(pg.items()))}}}  C={c2.group(0) if c2 else "?"}')
        acc = medir(tag, nm, pg, tlist)
        for attr in sorted(acc):
            hit, tot, per = acc[attr]
            print(f'    attr {attr:2d} -> pagina {sw(attr):2d} ({pg.get(sw(attr),"?"):6s}): {hit:5d}/{tot:5d} px certos '
                  f'({100*hit/tot if tot else 0:5.1f}%)  visto={dict(per)}')
        print(f'    azulejos={len(tlist.split())}')


main()
