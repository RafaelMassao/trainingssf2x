#!/usr/bin/env python3
"""Procura, na folha de objetos CPS-2, tiles consecutivos que sejam A MESMA linha
de 1 ou 2 px.  Motivo: um objeto pode ser BLOCADO (cps2.cpp:905-975: se o byte
alto do attr for != 0, o registro cobre nx*ny blocos de 16x16, com os tiles em
code+nxs+0x10*nys).  Com um run de k tiles de linha iguais, uma borda de 16*k px
passa a custar UM registro em vez de k.  Saída: runs de H (mesma linha y) e de V
(mesma coluna x, stepping de +0x10 no code).
"""
import sys, zipfile
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
from decode_scroll1_tiles import ROM_LAYOUT, REGION_SIZE

def load_gfx(zip_path):
    region = np.zeros(REGION_SIZE, dtype=np.uint8)
    with zipfile.ZipFile(zip_path) as zf:
        names = set(zf.namelist())
        for name, base in ROM_LAYOUT:
            if name not in names:
                raise FileNotFoundError(name)
            data = np.frombuffer(zf.read(name), dtype=np.uint8)
            idx = base + (np.arange(len(data) // 2) * 8)
            region[idx] = data[0::2]
            region[idx + 1] = data[1::2]
    return region

def tiles(region, c0, n):
    """Devolve (n,16,16) com o indice de cor de cada pixel dos tiles c0..c0+n."""
    buf = region[c0 * 128:(c0 + n) * 128]
    bits = np.unpackbits(buf).reshape(n, 16, 64)
    x = np.arange(16)
    xo = np.where(x < 8, x, 32 + x - 8)
    val = (bits[:, :, 24 + xo].astype(np.uint16) * 1 +
           bits[:, :, 16 + xo].astype(np.uint16) * 2 +
           bits[:, :, 8 + xo].astype(np.uint16) * 4 +
           bits[:, :, xo].astype(np.uint16) * 8)
    return val

def main():
    zp = Path(sys.argv[1])
    reg = load_gfx(zp)
    nt = REGION_SIZE // 128
    H = []   # (code, y, espessura)
    V = []   # (code, x, espessura)
    for c0 in range(0, nt, 4096):
        n = min(4096, nt - c0)
        val = tiles(reg, c0, n)
        nz = val > 0
        tot = nz.sum(axis=(1, 2))
        rows = nz.sum(axis=2)          # px por linha y
        cols = nz.sum(axis=1)          # px por coluna x
        fullrows = (rows == 16)
        fullcols = (cols == 16)
        nrow = fullrows.sum(axis=1)
        ncol = fullcols.sum(axis=1)
        # H: 1 ou 2 linhas cheias, tudo o resto zero (total = 16*esp)
        for esp in (1, 2):
            cand = np.nonzero((nrow == esp) & (tot == 16 * esp))[0]
            for i in cand:
                ys = np.nonzero(fullrows[i])[0]
                if esp == 2 and ys[1] - ys[0] != 1:
                    continue
                H.append((int(c0 + i), int(ys[0]), esp))
            cand = np.nonzero((ncol == esp) & (tot == 16 * esp))[0]
            for i in cand:
                xs = np.nonzero(fullcols[i])[0]
                if esp == 2 and xs[1] - xs[0] != 1:
                    continue
                V.append((int(c0 + i), int(xs[0]), esp))
    print('tiles H(1px/2px):', len(H), ' V:', len(V))
    def runs(lst, stride, nome):
        d = {}
        for code, pos, esp in lst:
            d.setdefault((pos, esp), []).append(code)
        achados = []
        for (pos, esp), codes in sorted(d.items()):
            codes = sorted(codes)
            st = 1
            for i in range(1, len(codes)):
                if codes[i] - codes[i - 1] == stride:
                    st += 1
                else:
                    if st >= 2:
                        achados.append((codes[i - st], st, pos, esp))
                    st = 1
            if st >= 2:
                achados.append((codes[-st], st, pos, esp))
        achados.sort(key=lambda a: -a[1])
        print('--- runs %s (code, comprimento, pos, esp) ---' % nome)
        for a in achados[:25]:
            print('  0x%04x  len=%d  pos=%d  esp=%d' % a)
        return achados
    rh = runs(H, 1, 'H (passo +1 no code = +16 px em x)')
    rv = runs(V, 0x10, 'V (passo +0x10 no code = +16 px em y)')
    for alvo in (0xf273, 0xf2a8, 0xf270, 0xf271, 0xf272, 0xf274, 0xf275):
        hb = [h for h in H if h[0] == alvo]
        vb = [v for v in V if v[0] == alvo]
        print('tile 0x%04x: H=%s V=%s' % (alvo, hb, vb))

main()
