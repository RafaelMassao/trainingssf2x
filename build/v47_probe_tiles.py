#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""v47_probe_tiles.py -- compara os azulejos da familia do xadrez e das bolinhas.

Objetivo (V47): descobrir se existe no grafico ORIGINAL uma cadeia contigua de
tiles de malha (para o fundo do painel sair com nx grande, sem gastar codigo no
atlas) e medir a bolinha 0xF08A..0xF08F (posicao da tinta e caneta) para montar
os digrafos de 2 bolinhas num azulejo.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gfx_bake as gb


def bbox(t):
    ink = t != 15
    if not ink.any():
        return None
    xs = np.where(ink.any(0))[0]
    ys = np.where(ink.any(1))[0]
    return (int(xs[0]), int(xs[-1]), int(ys[0]), int(ys[-1]), sorted(set(int(p) for p in t[ink])))


def main():
    dec = gb.load_decoded()
    lo, hi = 0xF260, 0xF2C0
    tiles = gb.decode_tiles(dec, lo, hi)
    ref = {lo: tiles[lo - lo], lo + 0x10: tiles[0x20]}
    print('== familia do xadrez (0x%04x..0x%04x) ==' % (lo, hi - 1))
    for c in range(lo, hi):
        t = tiles[c - lo]
        b = bbox(t)
        same = [k for k, v in ref.items() if np.array_equal(t, v)]
        print(' 0x%04x  ink=%s  identico a %s' % (c, b, [hex(x) for x in same] if b else 'VAZIO'))
    print('== bolinhas 0xF08A..0xF08F + vizinhos ==')
    ts = gb.decode_tiles(dec, 0xF086, 0xF092)
    for i, c in enumerate(range(0xF086, 0xF093)):
        print(' 0x%04x  ink=%s' % (c, bbox(ts[i])))


if __name__ == '__main__':
    main()
