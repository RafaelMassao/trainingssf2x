#!/usr/bin/env python3
"""Read-only CPS2 graphics inspection; include MAME's 2 MiB uint64 unshuffle."""
from pathlib import Path
import sys
import json
import numpy as np
from PIL import Image
from decode_scroll1_tiles import load_gfx_region

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'v6_gfx_analysis'
OUT.mkdir(exist_ok=True)


def decode():
    r = load_gfx_region(Path('/home/ubuntu/upload/ssf2xj.zip'))
    # Recursive MAME unshuffle produces the even uint64 words then the odd ones.
    a = np.frombuffer(r, dtype=np.uint64).reshape(-1, 0x200000 // 8)
    a = np.concatenate((a[:, ::2], a[:, 1::2]), axis=1)
    raw = a.view(np.uint8).reshape(-1, 16, 2, 4)
    # Each scanline has two 8-pixel groups of four plane bytes.
    bits = np.unpackbits(raw, axis=-1).reshape(-1, 16, 2, 4, 8)
    # MAME planes {24,16,8,0} have weights {8,4,2,1} respectively.
    pixels = (bits * np.array([1, 2, 4, 8], dtype=np.uint8)[None, None, None, :, None]).sum(axis=3).reshape(-1, 16, 16).astype(np.uint8)
    return pixels


if __name__ == '__main__':
    pix = decode()
    np.save(OUT / 'cps2_tiles.npy', pix)
    Image.fromarray(pix[0x8047] * 17).save(OUT / 'native_font_G.png')
    counts = np.stack([(pix == i).sum(axis=(1, 2)) for i in range(16)], axis=1)
    # Pattern candidates use just one opaque pen plus pen 15; no palette edits needed
    # if that pen is an existing blue/black color in native font palette D.
    entries = []
    for code in range(0x10000):
        pens = np.flatnonzero(counts[code]).tolist()
        if len(pens) <= 2 and 15 in pens and 96 <= 256 - int(counts[code, 15]) <= 192:
            opaque = [p for p in pens if p != 15]
            if not opaque:
                continue
            mask = pix[code] != 15
            transition = int(np.count_nonzero(mask[:, 1:] != mask[:, :-1]) + np.count_nonzero(mask[1:] != mask[:-1]))
            entries.append({'code': code, 'pen': opaque[0], 'opaque': int(mask.sum()), 'transitions': transition})
    entries.sort(key=lambda v: -v['transitions'])
    (OUT / 'one_pen_patterns.json').write_text(json.dumps(entries[:200], indent=2) + '\n')
    print('FONT_G_PENS', np.unique(pix[0x8047]).tolist())
    print('PATTERNS', len(entries), entries[:20])
    print('SOLID_TILES', int((counts[:, 15] == 0).sum()))
