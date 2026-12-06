#!/usr/bin/env python3
"""tools/v51_crop.py - recorta a area do JOGO (384x224 escalada) dos prints
capturados por x11grab (1024x768) e salva tambem uma versao ampliada 3x para
ler o HUD de olhos nus.  Uso: python3 tools/v51_crop.py <pasta_com_shots>"""
import sys, os
from PIL import Image

d = sys.argv[1]
os.makedirs(d + "/crop", exist_ok=True)
for n in sorted(os.listdir(d)):
    if not (n.endswith(".png") and ("shot" in n or "probe" in n)):
        continue
    im = Image.open(os.path.join(d, n)).convert("RGB")
    # borda preta do MAME: acha a caixa nao-preta com limiar baixo
    g = im.convert("L")
    bb = g.point(lambda p: 255 if p > 12 else 0).getbbox()
    if not bb:
        print("%-14s TODO PRETO" % n); continue
    c = im.crop(bb)
    if c.width < 200:
        print("%-14s caixa pequena %s" % (n, c.size)); continue
    # proporcao do jogo CPS-2 = 384:224 = 12:7; corta para bater
    tw, th = c.width, int(round(c.width * 224 / 384))
    if th > c.height:
        th = c.height; tw = int(round(th * 384 / 224))
    x0 = (c.width - tw) // 2; y0 = (c.height - th) // 2
    c = c.crop((x0, y0, x0 + tw, y0 + th))
    base = os.path.splitext(n)[0]
    c.save(d + "/crop/%s_game.png" % base)
    c.resize((384 * 3, 224 * 3), Image.NEAREST).save(d + "/crop/%s_3x.png" % base)
    print("%-14s bbox=%s -> %dx%d  (3x salvo)" % (n, bb, tw, th))
