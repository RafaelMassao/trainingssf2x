#!/usr/bin/env python3
# V18g: evidencia do item "menu dummy / reversal FIXO / golpe AGARRAO nao pode
# listar FRACO". Usa os prints da sonda mame_v18g_forca.lua (fluxo real do menu:
# aba DUMMY aberta com o manche, FIXO selecionado, linha FORCA alcancada com o
# manche) e amplia a area das linhas GOLPE/FORCA, com rotulo E valor.
from PIL import Image, ImageDraw, ImageFont
import os
import sys

R = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/'
OUT = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_V18G_AGARRAO.png'
Q = R + 'qa/v18g/'

F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 21)
Fs = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
Fn = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)

M = Image.new('RGB', (8, 8)).load()
_d = ImageDraw.Draw(Image.new('RGB', (8, 8)))


def tw(s, font):
    return _d.textlength(s, font=font)


def load(p):
    if not os.path.exists(p):
        sys.exit('faltando ' + p)
    return Image.open(p).convert('RGB')


def sc(i, f):
    return i.resize((int(i.width * f), int(i.height * f)), Image.NEAREST)


# Aba/rotulos do menu: linhas REV / GOLPE / FORCA ficam em y 62..104 e os valores
# na coluna x 226..302. Uma janela so capture as duas colunas.
BOX = (58, 60, 336, 104)
ZS = 3
ZW, ZH = (BOX[2] - BOX[0]) * ZS, (BOX[3] - BOX[1]) * ZS
# Tarja do topo (nome M.Bison + abas TRAINING / DUMMY), para provar o fluxo.
TOP = (0, 26, 384, 60)
TS = 2
TW, TH = (TOP[2] - TOP[0]) * TS, (TOP[3] - TOP[1]) * TS


def zoom(img):
    return img.crop(BOX).resize((ZW, ZH), Image.NEAREST)


def topo(img):
    return img.crop(TOP).resize((TW, TH), Image.NEAREST)


agarra = load(Q + '01-fixo-agarrao-medio.png')
forte = load(Q + '02-fixo-agarrao-forte.png')
comum = load(Q + '03-fixo-comum-fraco.png')

SCF = 0.80
cells = [(sc(agarra, SCF), '1 AGARRAO, FORCA = MEDIO'),
         (sc(forte, SCF), '2 AGARRAO, FORCA = FORTE'),
         (sc(comum, SCF), '3 HADOUKEN (golpe comum), FORCA = FRACO')]

LEG = [
    'Item desta rodada: no modo FIXO, com GOLPE = AGARRAO, a linha FORCA so tem MEDIO e FORTE.',
    'Medido na sonda (RAM da FORCA: 0=FRACO, 2=MEDIO, 4=FORTE), batendo direita e esquerda no manche:',
    '   AGARRAO   ->  2, 4, 2, 4, 2, 4     antes, no build 3D7130D1:  2, 4, 0, 2, 4, 0  (FRACO aparecendo)',
    '   HADOUKEN  ->  2, 4, 0, 2           golpe comum continua com os tres valores (sem regressao)',
    'Causa: um comentario /* */ aberto em tres linhas fez o GAS montar .rev_cycle_forca_old sem o',
    'bsr.w rev_entry_v11 nem o beq.w (as instrucoes viraram texto de comentario). Sem %a1 apontando',
    'para a entrada do catalogo, o tipo agarrao nunca era reconhecido no modo FIXO. Provado na',
    'desmontagem de payload.o; nota completa em reversal_impl/V18G_NOTAS.md.',
    'Menu de novo em 10/10 e bateria completa sem regressao: ghost rec/loop/cross PASS (fiel 1,00,',
    'idle_ruim=0, x2=63/64, banner=1, err=0), thrf trav=1/0/0, blk2 TOQUES=2 BLOQUEIO=2 AGARRAES=2,',
    'def sem contato = 0 agarrao, kick len=180, 6 cenarios de reversal iguais a V18e.',
]

ZCELLS = [(zoom(agarra), 'AGARRAO: FORCA = MEDIO (cursor movido pelo manche)',
           'nessa linha nao existe FRACO'),
         (zoom(forte), 'AGARRAO: FORCA = FORTE (valor seguinte do MEDIO)',
           'voltando, FORTE devolve MEDIO - nunca FRACO'),
         (zoom(comum), 'golpe comum (HADOUKEN): FORCA = FRACO',
           'os tres valores continuam na lista do golpe comum')]

gap = 14
CW, CH = cells[0][0].width, cells[0][0].height
texts = list(LEG)
for _, cap, sub in ZCELLS:
    texts += [cap, sub]
texts += ['topo do mesmo print: P1 = M.Bison e as abas TRAINING / DUMMY',
          'V18G VEREDITO PASS agarrao_sem_fraco=true comum_com_3=1']
maxleg = int(max(tw(t, Fs) for t in texts))
TITLE = 'SSF2X japones 940223 - V18g FORCA no AGARRAO (menu FIXO) - MAME 0.264 - chips 193B2AB7 / AA1CE86D / F138CE22'
body_w = int(max(ZW + 30 + maxleg, TW + 30 + 300, 3 * CW + 2 * gap, maxleg,
                 tw(TITLE, F) + gap))
W = body_w + 2 * gap
y0 = 42
H = y0 + CH + 26 + len(LEG) * 19 + 20 + 3 * (ZH + 16) + (TH + 16) + 40
C = Image.new('RGB', (W, H), (12, 12, 16))
d = ImageDraw.Draw(C)
d.text((gap, 12), TITLE,
       fill=(255, 232, 120), font=F)

x = gap
y = y0
for i, (im, cap) in enumerate(cells, 1):
    C.paste(im, (x, y))
    d.rectangle([x - 1, y - 1, x + im.width, y + im.height], outline=(90, 90, 110))
    d.rectangle([x + 2, y + 2, x + 20, y + 20], fill=(200, 150, 20))
    d.text((x + 7, y + 3), str(i), fill=(20, 12, 4), font=Fn)
    d.text((x + 24, y + im.height + 4), cap, fill=(180, 220, 255), font=Fn)
    x += CW + gap
y += CH + 26
for line in LEG:
    d.text((gap, y), line, fill=(205, 205, 215), font=Fs)
    y += 19

zt = topo(agarra)
y += 20
C.paste(zt, (gap, y))
d.rectangle([gap - 1, y - 1, gap + zt.width, y + zt.height], outline=(90, 90, 110))
d.text((gap + zt.width + 12, y + 6), 'topo do mesmo print: P1 = M.Bison e as abas TRAINING / DUMMY',
       fill=(255, 200, 120), font=Fs)
d.text((gap + zt.width + 12, y + 26), 'menu aberto com START, aba com B3',
       fill=(150, 190, 150), font=Fs)
y += TH + 16

for z, cap, sub in ZCELLS:
    C.paste(z, (gap, y))
    d.rectangle([gap - 1, y - 1, gap + z.width, y + z.height], outline=(90, 90, 110))
    d.text((gap + z.width + 12, y + 6), cap, fill=(255, 200, 120), font=Fs)
    d.text((gap + z.width + 12, y + 26), sub, fill=(150, 190, 150), font=Fs)
    y += ZH + 16

d.text((gap, H - 26),
       'V18G VEREDITO PASS agarrao_sem_fraco=true comum_com_3=1   |   tools/audit_comments.py: 0 instrucoes dentro de comentario em todos os .inc/.s e no asm gerado',
       fill=(205, 205, 215), font=Fs)
C.save(OUT)
print('salvo', OUT, C.size, '| corpo', body_w)
