#!/usr/bin/env python3
"""tools/v90b_r3_view.py <tag> [<tag> ...]

Mostra o bloco GH_V87_R3 (os 12 registros dos seis numeros), a chave
GH_V87_SNAP e as fontes do ator gravadas nos despejos de
tools/v90b_char_shot.sh (/tmp/v90b_<tag>.r3.txt, .snap.txt, .ator.txt).
Serve para separar "o codigo 68k escreveu lixo" de "o ator tinha outro valor".
"""
import sys


def load(p):
    d = {}
    for line in open(p):
        f = line.split()
        if len(f) == 2:
            d[int(f[0], 16)] = int(f[1], 16)
    return d


def lng(d, a):
    return sum(d.get(a + i, 0) << (8 * (3 - i)) for i in range(4))


def main():
    for t in sys.argv[1:]:
        print('===== %s =====' % t)
        try:
            r3 = load('/tmp/v90b_%s.r3.txt' % t)
        except OSError as e:
            print('  sem r3:', e)
            r3 = {}
        for i in range(12):
            o = 0xff7800 + i * 8
            q = [r3.get(o + j, 0) for j in range(8)]
            print('  rec%2d x=%02x y=%02x code=%02x%02x pen=%02x%02x'
                  % (i, q[1], q[3], q[4], q[5], q[6], q[7]))
        try:
            sn = load('/tmp/v90b_%s.snap.txt' % t)
            print('  KCHAR=%08x KSA=%08x KSB=%08x KLIM=%08x KGLOB=%08x'
                  % (lng(sn, 0xff78e0), lng(sn, 0xff78ec), lng(sn, 0xff78f0),
                     lng(sn, 0xff78f8), lng(sn, 0xff78fc)))
        except OSError as e:
            print('  sem snap:', e)
        try:
            at = load('/tmp/v90b_%s.ator.txt' % t)
            b = 0xff8400
            for nm, off in [('canal+0x169', 0x169), ('fam+0x16A', 0x16a),
                             ('forca+0x16B', 0x16b), ('super+0x20A', 0x20a),
                             ('dizzy+0x123', 0x123), ('stun+0x5F', 0x5f),
                             ('id+0x3DF', 0x3df), ('box0ce', 0xce),
                             ('box0d6', 0xd6), ('box10e', 0x10e),
                             ('box12b', 0x12b), ('box124', 0x124),
                             ('box122', 0x122)]:
                print('    %-13s = %02x' % (nm, at.get(b + off, -1)))
        except OSError as e:
            print('  sem ator:', e)
    return 0


sys.exit(main())
