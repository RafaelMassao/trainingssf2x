#!/usr/bin/env python3
"""tools/v50_free.py - mapa do espaco livre REAL para a V50.

O censo do gfx_bake le o set PRISTINO, entao ele conta como livres os ~90 codigos
que o atlas da V45/V46 ja ocupou.  Este script faz a diferenca: livres = vazios no
pristino MENOS os codigos que o atlas (tools/v45_atlas.json) ja usa, e depois
procura exatamente as duas formas que a V50 precisa:

  * RUN = N codigos CONSECUTIVOS  -> serve um bloco nx=N,ny=1 (linha horizontal)
  * STRIP = coluna fixa, M linhas -> serve um bloco nx=1,ny=M (linha vertical)

So grupo C (sfx.21m/23m/25m/27m) entra: sao as EPROMs que o Massao ja regrava para
a V45/V46/V47, entao a V50 nao pede chip novo.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gfx_bake as gb   # noqa: E402
import gfx_cps2 as gc   # noqa: E402

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def atlas_codes():
    """Todos os codigos que o atlas atual ocupa (inclui as correias de nx/ny)."""
    a = json.load(open(os.path.join(BASE, "tools", "v45_atlas.json")))
    used = set()

    def add(c, n=1):
        for k in range(n):
            used.add(int(c) + k)

    for key in ("body", "hl", "dots"):
        for e in a.get(key, []):
            add(e[0], e[1] if key != "dots" else 1)
            if key == "dots":
                add(e[1], e[2] if len(e) > 2 else 1)
    for c in a.get("vcol", []):
        add(c, 6)                      # vcol = 6 linhas da MESMA coluna (ny ate 6)
    for e in a.get("lab", []):
        add(e[0], e[1])                # etiqueta = bloco nx=largura
    add(a["blank"]); add(a["v1"])
    return used


def main():
    dec = np.frombuffer(gb.load_decoded(), dtype=np.uint8).reshape(gb.NTILES, 128)
    empty = np.nonzero((dec == 0).all(axis=1))[0]
    used = atlas_codes()
    free = [int(c) for c in empty if int(c) not in used
            and 0xC00000 <= int(c) * 128 < 0x1000000]   # so grupo C
    print(f"vazios no pristino: {len(empty)}   atlas: {len(used)}   livres no grupo C: {len(free)}")
    fs = set(free)

    runs, s, p = [], None, None
    for i in sorted(fs):
        if s is None:
            s = p = i
        elif i == p + 1:
            p = i
        else:
            runs.append((s, p)); s = p = i
    if s is not None:
        runs.append((s, p))
    runs = [r for r in runs if r[1] - r[0] + 1 >= 4]
    runs.sort(key=lambda r: r[1] - r[0], reverse=True)
    print("runs (bloco horizontal nx=N):")
    for s, e in runs[:10]:
        print(f"   0x{s:05X}..0x{e:05X}  nx<={e - s + 1}  ({(e - s + 1) * 16} px)")

    print("strips (bloco vertical ny=M, coluna fixa):")
    best = []
    for c in sorted(fs):
        col = c % 16
        m = 0
        while (c + 16 * m) in fs:
            m += 1
        if m >= 4:
            best.append((m, c, col))
    best.sort(reverse=True)
    seen = set()
    for m, c, col in best:
        if (c // 16, col) in seen:
            continue
        seen.add((c // 16, col))
        print(f"   base 0x{c:05X} col {col:X}  ny<={m}  ({m * 16} px)  "
              + " ".join(f"0x{c + 16 * k:05X}" for k in range(m)))
        if len(seen) >= 6:
            break


if __name__ == "__main__":
    main()
