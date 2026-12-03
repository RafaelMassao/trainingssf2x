import sys, glob
from PIL import Image
import numpy as np

def load(p):
    return np.array(Image.open(p).convert('RGB')).astype(int)

def metric(img, box):
    x0,y0,x1,y1 = box
    g = img[y0:y1, x0:x1]
    lum = g.sum(2)
    # transicoes horizontais adjacentes (mesma linha, coluna i vs i+1)
    dh = (lum[:, :-1] != lum[:, 1:]).mean()
    # transicoes em blocos de 4: compara amostra no inicio de cada bloco de 4 px
    b = lum[:, ::4]
    db = (b[:, :-1] != b[:, 1:]).mean()
    return dh, db, lum

BOX = (120, 56, 320, 118)   # regiao interna do painel/menu (dentro da moldura)

ref = sorted(glob.glob('reversal_impl/qa/v37/ref44/m*.png'))
gfx = sorted(glob.glob('reversal_impl/qa/v37/gfx44b/m*.png'))
print('shots ref=%d gfx=%d' % (len(ref), len(gfx)))

for name, files in (('REF', ref), ('GFX', gfx)):
    vals = []
    for p in files[:60]:
        im = load(p)
        if im.shape[0] < 200: continue
        dh, db, _ = metric(im, BOX)
        vals.append((dh, db))
    a = np.array(vals)
    print('%s  n=%d  trans_1px=%.4f  trans_4px=%.4f' % (name, len(a), a[:,0].mean(), a[:,1].mean()))

# diferenca pixel a pixel no mesmo indice de foto
i = 30
A, B = load(ref[i]), load(gfx[i])
d = (np.abs(A-B).sum(2) > 24)
ys, xs = np.nonzero(d)
print('fotos m%03d: pixels diferentes=%d' % (i, d.sum()))
if len(xs):
    print('  bbox diff x=%d..%d y=%d..%d' % (xs.min(), xs.max(), ys.min(), ys.max()))
    # em quantas linhas/colunas o padrao mudou
    print('  linhas afetadas=%d colunas afetadas=%d' % (len(set(ys.tolist())), len(set(xs.tolist()))))
# amostra de textura: primeira linha da caixa, 32 pixels
print('REF linha amostra:', A[60, 120:152, :].sum(1) // 3)
print('GFX linha amostra:', B[60, 120:152, :].sum(1) // 3)
Image.fromarray((d*255).astype('uint8')).save('/tmp/gfx_diff.png')
