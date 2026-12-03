#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
gfx_atlas.py -- monta os tiles ASSADOS do overlay no bolso livre do grupo C
                (EPROMs sfx.21m/23m/25m/27m) e entrega:

  * zip com o set completo patcheado      (padrao: qa_v20_tree/roms_v45gfx/...)
  * tools/v45_tiles.inc                    (.equ para a assembly 68000)
  * tools/v45_atlas.json                     maquina legivel por tool
  * reversal_impl/qa/v37/v45_atlas.png        contato visual dos tiles
  * reversal_impl/qa/v37/v45_preview.png  preview do menu montado com os blocos

Por que este formato (tudo medido/provado na jornada, ver V45_NOTAS_GFX.md):
  - o campo nx/ny do atributo NAO replica azulejo: um bloco (nx+1)x(ny+1) consome
    os codigos  base + s + 0x10*t.  Entao:
       * faixa HORIZONTAL de k tiles  -> k codigos CONTIGUOS;
       * coluna VERTICAL   de k tiles -> k codigos com stride 0x10.
    O alocador respeita exatamente isso (horiz()/vert()).
  - caneta 15 = vazado (deixa o fundo aparecer), caneta 0 = traco preto do painel
    na linha de paleta 09.  Nada e sintetizado: os tiles sao copiados 1:1 de
    0xF270/0xF271 (malha), 0xF273 (traco horizontal) e 0xF2A8 (traco vertical),
    entao a cor resultante e a mesma que ja foi aprovada, sem escrita de paleta.
  - com BODY/HL/VCOL uma caixa retangular inteira (borda de 1 px) custa 4-6
    registros em vez de ~20, e o fundo+molldura do menu custa ~16 em vez de 91.
"""
import argparse, json, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gfx_bake as gb
from PIL import Image

SRC = dict(checkerA=0xF270, checkerB=0xF271, hline=0xF273, vline=0xF2A8)

# Corridas 100% zeros dentro do grupo C, medidas em 03/12 (16 MB decodificados).
RUNS = [(0x1C0D1, 15), (0x1C0C2, 14), (0x1C0B4, 12), (0x1C094, 12),
        (0x1C0A5, 11), (0x1C085, 11), (0x1C170, 6), (0x1C160, 6), (0x1C07A, 6),
        (0x1C06B, 5), (0x1C130, 5), (0x1C120, 4), (0x1C140, 4), (0x1C150, 4),
        (0x1DEF7, 6), (0x1DF01, 6), (0x1DF08, 4)]

GEOM = dict(
    # menu V34: caixa em screen x 48..335 (288 px = 18 tiles) e N fileiras de 16 px
    MENU_X0=0x70, MENU_Y0=0x40, MENU_WT=18, MENU_ATTR=0x0109,
    # traco: obj_y = screen_y + 1 (linha 15 do azulejo) / obj_x = screen_x + 64
)


class Pool:
    def __init__(self, dec):
        a = np.frombuffer(dec, dtype=np.uint8)
        self.used = (a != 0).reshape(-1, 128).any(1)
        self.runs = sorted(RUNS, key=lambda r: -r[1])
        self.taken, self.log = set(), []

    def free(self, c):
        return 0x18000 <= c < 0x20000 and not self.used[c] and c not in self.taken

    def horiz(self, name, need):
        """`need` codigos contiguos; pode sair de mais de uma corrida."""
        segs, left = [], need
        for base, n in self.runs:
            if left == 0:
                break
            take = 0
            while take < n and self.free(base + take):
                take += 1
            take = min(take, left)
            if take <= 0:
                continue
            for c in range(base, base + take):
                self.taken.add(c)
            segs.append((base, take))
            left -= take
        if left:
            raise SystemExit('falta espaco contiguo para %s (%d)' % (name, left))
        self.log.append((name, 'H', segs))
        return segs

    def vert(self, name, need):
        """`need` codigos com stride 0x10 (para ny).  `prefer` sao bases
        tentadas primeiro: a cadeia 0x1C120->0x1C170 e feita de seis corridas
        curtas, entao ela e sacrificada ANTES de picotar as corridas grandes de
        0x1C0xx, que o corpo/hairline precisam inteiras."""
        for base, n in sorted(self.runs, key=lambda r: 0 if r[0] >= 0x1C100 else 1):
            for off in range(n):
                p = base + off
                cand = [p + 16 * k for k in range(need)]
                if all(self.free(c) for c in cand):
                    for c in cand:
                        self.taken.add(c)
                    self.log.append((name, 'V', [(c, 1) for c in cand]))
                    return cand
        raise SystemExit('sem coluna stride-16 para %s x%d' % (name, need))

    def one(self, name):
        # do menor para o maior: um codigo solo nao deve custar uma corrida boa
        for base, n in sorted(self.runs, key=lambda r: r[1]):
            for c in range(base, base + n):
                if self.free(c):
                    self.taken.add(c)
                    self.log.append((name, '1', [(c, 1)]))
                    return c
        raise SystemExit('sem codigo livre para ' + name)


def src(dec, key):
    c = SRC[key]
    return gb.decode_tiles(dec, c, c)[0].copy()


def build(dec):
    pool = Pool(dec)
    A, B = src(dec, 'checkerA'), src(dec, 'checkerB')
    HL, VL = src(dec, 'hline'), src(dec, 'vline')
    tiles = {}

    # 0) coluna vertical com stride 0x16=16: primeiro, porque e o mais
    #    constrained.  As corridas 0x1C120/130/140/150/160/170 vao juntas, e
    #    assim NAO estouramos as corridas grandes de 0x1C0xx (que o corpo e o
    #    hairline horizontal precisam inteiras).
    vcol = pool.vert('V45_VCOL', 6)
    for c in vcol:
        tiles[c] = VL.copy()

    # 1) traco horizontal (fileira 15): moldura do menu, divisoria do HUD e
    #    borda superior/inferior das caixas.  18 tiles = a largura do menu.
    hl = pool.horiz('V45_HL', GEOM['MENU_WT'])
    for base, n in hl:
        for k in range(n):
            tiles[base + k] = HL.copy()

    # 2) corpo do fundo: 18 tiles de malha 1 px, fase alternada por coluna, com
    #    as bordas verticais ESCADAS dentro dos tiles das pontas (tile 0 pinta a
    #    coluna 0 e o ultimo pinta a coluna 15) -> a moldura lateral sai de
    #    graca no mesmo registro do fundo.
    body = pool.horiz('V45_BODY', GEOM['MENU_WT'])
    allc = [base + k for base, n in body for k in range(n)]
    for i, c in enumerate(allc):
        t = (A if i % 2 == 0 else B).copy()
        if i == 0:
            t[:, 0] = 0
        if i == len(allc) - 1:
            t[:, 15] = 0
        tiles[c] = t

    # 3) um tile de traco vertical solto (bordas mais altas que o stride) e um
    #    azulejo todo vazado (limpeza/ocupacao sem pintar nada)
    v1 = pool.one('V45_V1')
    tiles[v1] = VL.copy()
    b0 = pool.one('V45_BLANK')   # sobra das corridas grandes, nao pinta nada
    tiles[b0] = np.full((16, 16), 15, dtype=np.uint8)

    meta = dict(body=[list(s) for s in body], hl=[list(s) for s in hl],
                vcol=[int(c) for c in vcol], blank=int(b0), v1=int(v1))
    return pool, tiles, meta


def emit_inc(path, meta, pool):
    L = ['/* V45 - azulejos ASSADOS nas EPROMs graficas (grupo C: 21m/23m/25m/27m). */',
         '/* gerado por tools/gfx_atlas.py -- NAO editar a mao.                    */',
         '/* malha/tracos copiados 1:1 de 0xF270/0xF271/0xF273/0xF2A8: mesma cor,  */',
         '/* zero escrita de paleta.  caneta 15 = vazado, caneta 0 = traco (09).   */',
         '']
    # -- constantes de trabalho: codigo de 16 bits + extensao no bit 13 do y.
    #    (cps2.cpp: code = word2 + ((y & 0x6000) << 3); bolso = 0x1C0xx -> bit16)
    L.append('        .equ    V45_YEXT,    0x2000   /* bit13 do y: vale o bit16 do code */')
    L.append('        .equ    V45_PEN,     0x09     /* linha de paleta do painel (09) */')
    L.append('')
    for tag, segs, x0 in (('B', meta['body'], GEOM['MENU_X0']),
                          ('H', meta['hl'], GEOM['MENU_X0'])):
        x = x0
        prev = 0
        for i, (b, n) in enumerate(segs):
            # attr = (nx-1)<<8 | linha; o MENU_ATTR da V34 carrega nx=1, entao
            # so o byte BAIXO (a linha de paleta) pode ser reaproveitado aqui.
            attr = ((n - 1) << 8) | (GEOM['MENU_ATTR'] & 0xFF)
            L.append('/* segmento %d de %s: %d tiles (%d px), cod. 0x%05x */'
                     % (i, tag, n, n * 16, b))
            L.append('        .equ    V45_%s%d_CODE, 0x%04x' % (tag, i, b & 0xFFFF))
            L.append('        .equ    V45_%s%d_ATTR, 0x%04x' % (tag, i, attr))
            L.append('        .equ    V45_%s%d_L1,   0x%08x' % (tag, i, ((b & 0xFFFF) << 16) | attr))
            L.append('        .equ    V45_%s%d_XW,   0x%04x' % (tag, i, 0xE000 | x))
            L.append('        .equ    V45_%s%d_XB,   0x%08x   /* long0 sem o y */'
                     % (tag, i, (0xE000 | x) << 16))
            L.append('        .equ    V45_%s%d_NT,   %d' % (tag, i, n))
            x += n * 16
            prev += n
        L.append('        .equ    V45_%sTOT,   %d      /* tiles da faixa inteira */' % (tag, prev))
        L.append('        .equ    V45_%sSEG,   %d      /* registros por faixa */' % (tag, len(segs)))
        L.append('')
    L.append('        .equ    V45_VCOL,    0x%04x   /* traco vertical, stride 0x10 x%d */'
             % (meta['vcol'][0] & 0xFFFF, len(meta['vcol'])))
    L.append('        .equ    V45_VCOLN,   %d' % len(meta['vcol']))
    # teto de azulejos numa faixa horizontal: a cadeia comeca SEMPRE em H0, entao
    # o limite e o comprimento do primeiro segmento do hairline.
    L.append('        .equ    V45_HNT,     %d      /* teto de tiles numa faixa H */'
             % meta['hl'][0][1])
    L.append('        .equ    V45_V1,      0x%04x' % (meta['v1'] & 0xFFFF))
    L.append('        .equ    V45_BLANK,   0x%04x' % (meta['blank'] & 0xFFFF))
    L.append('        .equ    V45_MX0,     0x%04x   /* obj x do corpo (screen 48) */' % GEOM['MENU_X0'])
    L.append('        .equ    V45_MY0,     0x%04x   /* obj y da 1a fileira (screen 48) */' % GEOM['MENU_Y0'])
    L.append('        .equ    V45_HLTOP,   0x%04x   /* obj y do hairline de cima */' % (GEOM['MENU_Y0'] - 16))
    L.append('        .equ    V45_MRECMAX, %d      /* (2*5 fileiras) + 2 molduras */'
             % (2 * 5 + 2 * len(meta['hl'])))
    L.append('')
    open(path, 'w').write('\n'.join(L) + '\n')


BEGIN = '/* <<<V45TILES BEGIN (gerado por tools/gfx_atlas.py - nao editar a mao)>>> */'
END = '/* <<<V45TILES END>>> */'


def splice(target, incpath):
    """Coloca (ou renova) os .equ do atlas dentro do .inc vivo da montagem.

    O builder so anexa tools/v21_hud_stun.inc e tools/v37_boxes.inc ao fonte;
    um '.include "v45_tiles.inc"' solto nao chegaria ate o montador.  Sem
    sentinelas no alvo, o bloco entra no TOPO (garante-se precedente ao 1o uso).
    """
    body = open(incpath).read().rstrip('\n')
    txt = open(target).read()
    # .ifndef: o builder monta v37_boxes.inc SOZINHO num round de conferencia,
    # entao o bloco entra nos dois .inc -- sem guarda a 2a definicao daria erro.
    block = BEGIN + '\n.ifndef V45_YEXT\n' + body + '\n.endif\n' + END
    if BEGIN in txt and END in txt:
        a = txt.index(BEGIN)
        b = txt.index(END) + len(END)
        new = txt[:a] + block + txt[b:]
    else:
        new = block + '\n' + txt
    open(target, 'w').write(new)
    return len(body.split('\n'))


def contact(tiles, path):
    codes = sorted(tiles)
    cols = 18
    rows = (len(codes) + cols - 1) // cols
    sh = np.zeros((rows * 17, cols * 17), dtype=np.uint8)
    for i, c in enumerate(codes):
        r, k = divmod(i, cols)
        sh[r * 17:r * 17 + 16, k * 17:k * 17 + 16] = tiles[c]
    # caneta 0 = preto (traco), 15 = claro (vazado), resto = medios
    pal = [0, 0, 0]
    for p in range(1, 15):
        pal += [min(255, 30 + 14 * p)] * 3
    pal += [200, 200, 200]
    img = Image.fromarray(sh, 'P')
    img.putpalette(pal)
    img = img.resize((sh.shape[1] * 3, sh.shape[0] * 3), Image.NEAREST)
    img.save(path)
    return len(codes)


def preview(tiles, meta, path, N=5):
    """compoe o menu como os blocos vao aparecer: corpo N fileiras + moldura.
    0 = preto do painel, 15 = vazado (deixa o "fundo do jogo" aparecer)."""
    W = GEOM['MENU_WT'] * 16
    H = N * 16
    cv = np.full((H + 48, W + 32), 15, dtype=np.uint8)    # 15 = fundo do jogo
    def blit(code, x, y):
        if y < 0 or x < 0 or y + 16 > cv.shape[0] or x + 16 > cv.shape[1]:
            return
        t = tiles[code]
        m = (t != 15)
        cv[y:y + 16, x:x + 16][m] = 0                    # 0 = preto do painel
    # corpo: N fileiras, cada fileira = segmentos de BODY
    for r in range(N):
        x = 8
        for base, n in meta['body']:
            for k in range(n):
                blit(base + k, x, r * 16 + 8)
                x += 16
    # moldura: hairline em cima e embaixo, vcol nas laterais
    y0 = 8 - 1
    x = 8
    for base, n in meta['hl']:
        for k in range(n):
            blit(base + k, x, y0)
            blit(base + k, x, y0 + N * 16)
            x += 16
    # (as bordas verticais ja estao escadas nos tiles das pontas do BODY)
    img = Image.fromarray(cv, 'P')
    pp = [0, 0, 0] * 14 + [40, 30, 20] + [200, 200, 200]
    img.putpalette(pp)
    img = img.resize((cv.shape[1] * 3, cv.shape[0] * 3), Image.NEAREST)
    img.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['plan', 'emitinc', 'build'])
    ap.add_argument('--zip', default='qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip')
    ap.add_argument('--inc', default='tools/v45_tiles.inc')
    ap.add_argument('--splice', default='tools/v21_hud_stun.inc',
                    help='arquivo .inc vivo onde os .equ vao morar (o builder so '
                         'anexa v21_hud_stun.inc / v37_boxes.inc, entao um .include '
                         'solto nao chegaria ate a montagem)')
    ap.add_argument('--json', default='tools/v45_atlas.json')
    ap.add_argument('--png', default='reversal_impl/qa/v37/v45_atlas.png')
    ap.add_argument('--preview', default='reversal_impl/qa/v37/v45_preview.png')
    a = ap.parse_args()

    dec = gb.load_decoded()
    pool, tiles, meta = build(dec)
    print('codigos alocados: %d' % len(tiles))
    for name, kind, segs in pool.log:
        print('  %-10s %s n=%2d  %s' % (name, kind, len(segs),
              ' '.join('0x%05x' % b for b, _ in segs[:6])))
    print('  body segments:', meta['body'])
    print('  hl   segments:', meta['hl'])
    print('  vcol stride16 :', [hex(c) for c in meta['vcol']])
    print('  v1 / blank    : %s / %s' % (hex(meta['v1']), hex(meta['blank'])))
    if a.cmd == 'plan':
        return
    emit_inc(a.inc, meta, pool)
    splice(a.splice, a.inc)
    json.dump(meta, open(a.json, 'w'), indent=1)
    if a.cmd == 'emitinc':
        print('inc: %s (+spliced em %s)' % (a.inc, a.splice))
        return
    print('contato(%d): %s' % (contact(tiles, a.png), a.png))
    preview(tiles, meta, a.preview)
    print('preview: %s' % a.preview)
    gb.bake_tiles(tiles, a.zip)
    print('zip: %s' % a.zip)


if __name__ == '__main__':
    main()
