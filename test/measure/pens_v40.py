import sys, glob, os
import numpy as np
from PIL import Image
PENS = { 'R':(255,0,0), 'G':(0,255,0), 'B':(0,0,255), 'A':(255,255,0), 'W':(255,255,255) }
d = sys.argv[1]
pad = sys.argv[2] if len(sys.argv) > 2 else ''
arq = sorted(glob.glob(os.path.join(d, pad + '*.png')))
if not arq:
    print('sem PNG em', d, pad); sys.exit(1)
tot = {k: 0 for k in PENS}
for f in arq:
    a = np.array(Image.open(f).convert('RGB'))
    c = {}
    for k, p in PENS.items():
        c[k] = int(((a == np.array(p, dtype=a.dtype)).all(axis=2)).sum())
        tot[k] += c[k]
    print('%-14s %s' % (os.path.basename(f)[:-4], ' '.join('%s=%d' % (k, c[k]) for k in ('R','G','B','A','W'))))
print('%-14s %s  (%d imagens)' % ('TOTAL', ' '.join('%s=%d' % (k, tot[k]) for k in ('R','G','B','A','W')), len(arq)))
