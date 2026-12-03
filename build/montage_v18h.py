#!/usr/bin/env python3
# V18h - evidencia do fluxo de ficha no ghost do dummy.
#   "Apos a gravacao se eu apertar ficha ele para e nao grava novamente e nem
#    toca o replay anterior".
# Usa os prints congelados da sonda mame_v18h_flow.lua (qa/v18h_final/), cada um
# no momento exato em que a sonda conferiu o toque de ficha na porta 0x804020.
from PIL import Image, ImageDraw, ImageFont
import os
import sys

Q = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v18h_final/'
OUT = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18H_FICHA.png'
FB = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
FM = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 16)
FS = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 14)
YEL, WHT, GRN, RED, GRY = (255, 220, 120), (235, 235, 235), (140, 235, 150), (255, 150, 150), (150, 155, 165)


def load(p):
    if not os.path.exists(p):
        sys.exit('faltando ' + p)
    return Image.open(p).convert('RGB')


def sc(i, f):
    return i.resize((int(i.width * f), int(i.height * f)), Image.NEAREST)


def _wrap(dr, text, font, width):
    cur, lines = '', []
    for w in text.split():
        t = (cur + ' ' + w).strip()
        if dr.textlength(t, font=font) <= width:
            cur = t
        else:
            if cur:
                lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


# Tarja do banner do ghost (linha do nome/HUD), ampliada para leitura na placa.
BAN = (74, 22, 322, 44)
BS = 4


def banner(img):
    return img.crop(BAN).resize(((BAN[2] - BAN[0]) * BS, (BAN[3] - BAN[1]) * BS), Image.NEAREST)


# (arquivo, titulo, medida em uma linha, cor do titulo)
rows = [
    ('01-loop-off-tocando.png', '1) GRAVANDO -> 1 ficha: TOCA',
     'estado 1 (gravando), len=166. Um toque de ficha: estado=2 (tocando), pos=4. Banner "TOCANDO 2S".', GRN),
    ('02-loop-off-replay.png', '2) PARADO -> 1 ficha: TOCA O REPLAY DE NOVO  (era o bug)',
     'A tocada rodou UMA vez (LOOP=NAO) e parou sozinha em t=151 com pos=len. Novo toque de ficha, '
     'janela estourada sem 2o toque: estado=2, pos=24 -> o boneco voltou a tocar o MESMO record.', WHT),
    ('03-regravando.png', '3) 2 fichas (2a em ate ~1 s): REGRAVA por cima',
     'estado=1 e len caiu de 166 para 15 -> o record anterior foi apagado e comecou uma gravacao nova; '
     'da para repetir isso quantas vezes quiser. Banner "GRAVANDO 0s LOOP".', YEL),
    ('04-loop-on-tocando.png', '4) LOOP=SIM no menu: roda em loop',
     'Depois de regravar (len=146), 1 ficha tocou e o record enrolou 2 vezes em 300 frames sem resetar '
     'posicao, vida ou meter. 1 ficha para e limpa a janela do replay.', GRN),
]

FS_ = 1.72
FW, FH = int(384 * FS_), int(224 * FS_)
BW, BH = (BAN[2] - BAN[0]) * BS, (BAN[3] - BAN[1]) * BS
PAD = 14
LW = FW + PAD
RW = max(BW, 520)
W = PAD + LW + PAD + RW + PAD
H = 96 + sum(max(FH, BH + 86) + PAD for _ in rows) + 96 + PAD
img = Image.new('RGB', (W, H), (10, 11, 16))
d = ImageDraw.Draw(img)

d.text((PAD, 16), 'SSF2X japones 940223 (CPS-2) - ROM hack de treino, ghost do dummy - V18h', font=FB, fill=YEL)
d.text((PAD, 46), 'Fluxo de FICHA medido no MAME 0.264 com o romset entregue: cada toque foi conferido no registrador de entrada',
       font=FS, fill=GRY)
d.text((PAD, 64), '0x804020 (bit Coin1/Coin2, mascara 0x3000) antes de virar o proximo passo do roteiro',
       font=FS, fill=GRY)

y = 96
for fn, title, note, col in rows:
    im = load(Q + fn)
    frame = sc(im, FS_)
    img.paste(frame, (PAD, y))
    d.rectangle([PAD, y, PAD + FW, y + FH], outline=(70, 74, 90))
    b = banner(im)
    img.paste(b, (PAD + LW, y))
    d.rectangle([PAD + LW, y, PAD + LW + b.width, y + b.height], outline=(70, 74, 90))
    ty = y + b.height + 10
    d.text((PAD + LW, ty), title, font=FM, fill=col)
    ty += 24
    for line in _wrap(d, note, FS, RW):
        d.text((PAD + LW, ty), line, font=FS, fill=WHT)
        ty += 17
    y += max(FH, b.height + 86) + PAD

d.rectangle([PAD, y, W - PAD, y + 76], outline=(70, 74, 90))
d.text((PAD + 10, y + 8), 'Maquina da ficha nesta rodada: 2 fichas = grava por cima (apaga o anterior) | 1 ficha gravando = toca | '
                          '1 ficha tocando = para (e cancela o replay armado) |', font=FM, fill=YEL)
d.text((PAD + 10, y + 30), '1 ficha parado com record = TOCA DE NOVO (janela do 2o toque ampliada de 45 para 60 frames). '
                            'ROM10 D8FB43B0 / ROM3 CDE92F8E / ROM4 07457AFA', font=FM, fill=WHT)
d.text((PAD + 10, y + 52), 'VEREDITO da sonda: PASS - grava, toca, uma_vez, replay_off, para, cancela, regrava, loop (2 enroladas) | '
                            'err=0, canario MAGIC=4748 vivo', font=FS, fill=GRN)
img.save(OUT)
print('salvo', OUT, img.size)
