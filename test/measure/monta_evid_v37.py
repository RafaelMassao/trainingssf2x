#!/usr/bin/env python3
"""Monta as provas visuais da V37 final (chip 10C8FFF1).

1) EVIDENCIA_V37_ANTES_DEPOIS.png : mesmo frame, mesmo personagem, chip velho
   (E62508A0, com rabinho de ate 16 px por lado e lateral cortada) vs chip novo.
   Zoom 3x na area das caixas.
2) EVIDENCIA_V37_HITBOX_TODOS.png : 4 situacoes com o chip novo, tela cheia.
3) EVIDENCIA_V37_MENU_MISC.png    : aba MISC do menu (HUD + HITBOX).
"""
import os
from PIL import Image, ImageDraw, ImageFont

Q = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
D = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/'
F = ImageFont.load_default()
try:
    F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 13)
    FS = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 11)
except Exception:
    pass
Z = 3                       # aumento do zoom
CAIXA = (150, 92, 300, 215)  # recorte onde ficam as caixas (x0,y0,x1,y1)


def rotulo(img, txt, cor=(255, 255, 255), fundo=(0, 0, 0)):
    d = ImageDraw.Draw(img)
    w = max(6, int(d.textlength(txt, font=F)) + 10)
    d.rectangle([2, 2, 2 + w, 20], fill=fundo)
    d.text((7, 4), txt, fill=cor, font=F)
    return img


def grade(painel, itens, cols, rot=38, marg=6):
    ims = [it for it, _ in itens]
    w, h = ims[0].size
    lin = (len(ims) + cols - 1) // cols
    out = Image.new('RGB', (marg + cols * (w + marg) + marg,
                            marg + lin * (rot + h + marg) + marg), (20, 20, 24))
    d = ImageDraw.Draw(out)
    for i, (im, txt) in enumerate(itens):
        c, r = i % cols, i // cols
        x = marg + c * (w + marg)
        y = marg + r * (rot + h + marg)
        d.rectangle([x, y, x + w - 1, y + rot - 3], fill=(0, 0, 0))
        d.text((x + 5, y + 4), txt, fill=(255, 255, 255), font=FS)
        out.paste(im, (x, y + rot))
    return out


def zoom(nome):
    im = Image.open(Q + nome).convert('RGB').crop(CAIXA)
    return im.resize((im.width * Z, im.height * Z), Image.NEAREST)


def cheio(nome, esc=1):
    im = Image.open(Q + nome).convert('RGB')
    if esc != 1:
        im = im.resize((im.width * esc, im.height * esc), Image.NEAREST)
    return rotulo(im, nome.split('-')[-1].replace('.png', ''))


# ---- 1) antes x depois (zoom) -------------------------------------------------
itens = [
    (zoom('v37h1-stand.png'), 'ANTES  chip E62508A0 - empurrao em pe (Boxer/Boxer, HUD ligado)'),
    (zoom('v37f1-stand.png'), 'DEPOIS chip 10C8FFF1 - mesmo frame, mesmo golpe'),
    (zoom('v37h1-soco1.png'), 'ANTES  chip E62508A0 - jab: linha passava do canto'),
    (zoom('v37f1-soco1.png'), 'DEPOIS chip 10C8FFF1 - jab: retangulo fechado'),
]
g = grade(None, itens, 2)
g.save(D + 'EVIDENCIA_V37_ANTES_DEPOIS.png')
print('EVIDENCIA_V37_ANTES_DEPOIS.png', g.size)

# ---- 2) todos os personagens -------------------------------------------------
itens2 = [
    (cheio('v37f1-soco1.png'), 'Boxer x Boxer, painel LIGADO - branco = empurrao, vermelho = golpe'),
    (cheio('v37f2-soco1.png'), 'Boxer x Boxer, painel DESLIGADO - cabem as quatro caixas'),
    (cheio('v37f3-soco1.png'), 'Ken x Blanka - mesmas rotinas, nenhuma tabela por personagem'),
    (cheio('v37f4-soco1.png'), 'Guile x char 12 - idem'),
]
g2 = grade(None, itens2, 2)
g2.save(D + 'EVIDENCIA_V37_HITBOX_TODOS.png')
print('EVIDENCIA_V37_HITBOX_TODOS.png', g2.size)

# ---- 3) menu MISC -------------------------------------------------------------
m = Image.open(Q + 'v37m-aba2-misc.png').convert('RGB')
m = m.resize((m.width * 2, m.height * 2), Image.NEAREST)
rotulo(m, 'ABA MISC - HUD + HITBOX (seta na linha HITBOX)')
m.save(D + 'EVIDENCIA_V37_MENU_MISC.png')
print('EVIDENCIA_V37_MENU_MISC.png', m.size)
