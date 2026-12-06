#!/usr/bin/env python3
"""V51: renderiza fora do emulador a camada de scroll de 16x16 da CPS-2.

Sandbox sem video (-video soft trava no start, -video none devolve preto), entao
refazemos o calculo do MAME em Python a partir do despejo da VRAM:

  celula (col,row) -> idx = (row&0x0f) + ((col&0x3f)<<4) + ((row&0x30)<<6)
  byte = BASE + idx*4 ; code = w0 & 0x3fff ; linha = (attr & 0x1f) + 0x60
  mapper CPS-2 p/ scroll (shift=1 no SC2): code -> 0x10000 + code -> byte *128
  paleta: bright = 0x0f + ((w>>12)<<1); cor = ((w>>8|4|0)&0xf)*0x11*bright//0x2d

Uso: python3 tools/v51_render.py <dump.bin> <saida> [base_hex]
"""
import struct, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from gfx_bake import decode_tiles


def load_decoded_from(caminho):
    """Regiao gfx desfazida a partir de um diretorio de chips ou de um .zip."""
    import tempfile, zipfile, shutil
    from gfx_cps2 import load_region, unshuffle_region
    if os.path.isdir(caminho):
        return unshuffle_region(load_region(caminho))
    tmp = tempfile.mkdtemp(prefix='gfx')
    with zipfile.ZipFile(caminho) as z:
        for n in z.namelist():
            if n.startswith('sfx.') and n[4:7] in ('13m', '15m', '17m', '19m', '14m', '16m',
                                                   '18m', '20m', '21m', '23m', '25m', '27m'):
                with open(os.path.join(tmp, n), 'wb') as f:
                    f.write(z.read(n))
    reg = unshuffle_region(load_region(tmp))
    shutil.rmtree(tmp, ignore_errors=True)
    return reg


GFX = os.environ.get('V51_GFX', '/home/ubuntu/work/ssf2x_analysis/qa_v20_tree/roms/ssf2xjr1d.zip')
PALOFF = int(os.environ.get('V51_PALOFF', '0x40'), 0)   # SC2 soma 0x40; SC3 soma 0x60

TAMX, TAMY = 384, 224

def main():
    dump = sys.argv[1]
    saida = sys.argv[2]
    bases = [int(sys.argv[3], 16)] if len(sys.argv) > 3 else [0x2000 * i for i in range(1, 24)]
    with open(dump, 'rb') as f:
        vr = struct.unpack('>%dH' % 98304, f.read(196608))
    pal = []
    for i in range(4096):
        w = vr[i]
        br = 0x0f + ((w >> 12) << 1)
        pal.append((min(255, ((w >> 8) & 0xf) * 0x11 * br // 0x2d),
                    min(255, ((w >> 4) & 0xf) * 0x11 * br // 0x2d),
                    min(255, (w & 0xf) * 0x11 * br // 0x2d)))
    pal.insert(0, (0, 0, 0))
    dec = load_decoded_from(GFX)
    print('gfx decodificada %d bytes' % len(dec))
    cache = {}
    def tile(code):
        if code not in cache:
            cache[code] = decode_tiles(dec, 0x10000 + code, 0x10001 + code)[0]
        return cache[code]
    for base in bases:
        img = Image.new('RGB', (TAMX, TAMY), (0, 0, 0))
        px = img.load()
        ativas = 0
        for col in range(TAMX // 16 + 1):
            for row in range(TAMY // 16 + 1):
                idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
                o = (base + idx * 4) // 2
                if o + 1 >= 98304:
                    continue
                w0, w1 = vr[o], vr[o + 1]
                code = w0 & 0x3fff
                if code == 0:
                    continue
                ativas += 1
                lp = ((w1 & 0x1f) + PALOFF) * 16
                t = tile(code)
                for y in range(16):
                    for x in range(16):
                        pen = int(t[y][x])
                        if pen == 0:
                            continue
                        xx, yy = col * 16 + x, row * 16 + y
                        if xx < TAMX and yy < TAMY:
                            px[xx, yy] = pal[min(lp + pen, 4095)]
        ncor = len(img.getcolors(1 << 22) or [])
        img.save('%s_b%05x.png' % (saida, base))
        print('base 0x%05x celulas=%d cores=%d tiles=%d' % (base, ativas, ncor, len(cache)))
        cache.clear()

main()
