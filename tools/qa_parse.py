#!/usr/bin/env python3
"""Summariza blocos do summary/qa (V12K) de um arquivo de texto."""
import re
import sys

FIELDS = ('fz2nz', 'armed', 'fired', 'epis', 'agarroes', 'dano_evt', 'hp2dano',
          'xmove_max', 'desde_acordar', 'ffora', 'cruz')


def num(line, key):
    m = re.search(key + r'=([0-9na]+)', line)
    return m.group(1) if m else '?'


def hist(line, key='armedhist['):
    if key not in line:
        return '-'
    return line[line.find(key):line.find(']', line.find(key)) + 1]


def main(path):
    txt = open(path, 'rb').read().decode('utf8', 'replace')
    for blk in re.split(r'(?m)^== ', txt):
        if not blk.strip():
            continue
        spec = blk.splitlines()[0].split(' rc=')[0]
        rc = re.search(r'rc=(\d+)', blk.splitlines()[0])
        cands = [x for x in blk.splitlines()
                 if 'V12K' in x and re.search(r'(FIM_OK|NOFIRE|FAIL)', x)]
        if not cands:
            print('%-18s rc=%s SEM VEREDITO' % (spec, rc.group(1) if rc else '?'))
            continue
        line = max(cands, key=len)
        verdict = ','.join(x.split()[2] for x in cands if len(x) < 60) or '?'
        cols = ' '.join('%s=%s' % (f, num(line, f)) for f in FIELDS)
        extra = ''
        if 'sorteios[' in line and 'forcas[' in line:
            extra = ' ' + line[line.find('sorteios['):line.find(']', line.find('forcas[')) + 1]
        st08 = re.search(r'st08=(\d+)', line)
        print('%-18s rc=%-3s %-13s %s hist=%s%s' % (
            spec, rc.group(1) if rc else '?', verdict, cols,
            hist(line), (' st08=' + st08.group(1)) if st08 else extra))


if __name__ == '__main__':
    main(sys.argv[1])
