#!/usr/bin/env python3
# V18i - evidencia do fluxo de ficha do ghost do dummy, desenhada a partir das
# trilhas por quadro das 7 execucoes de aceitacao (qa/v18i/trace_Sx.csv).
# Cada linha e um cenario: a faixa colorida e o estado da maquina da ficha
# (cinza = parado, vermelho = GRAVANDO, verde = TOCANDO), as marcas amarelas sao
# os toques de ficha planejados e conferidos, e o texto diz LEN / metade do
# buffer.  E o painel que prova os dois bugs sanados:
#   * 1 toque em PARADO = TOCA (e em TOCANDO = PARA);
#   * 2 toques = REGRAVA na outra metade sem apagar a anterior;
#   * gravacao abortada com < 45 frames (GH_MINREC) DEVOLVE a anterior;
#   * trinico do mesmo clique (2 flancos em < 3 frames) = 1 toque so, mas o
#     par RAPIDO (PLIM-PLIM, 8 frames entre as descidas) ABRE a gravacao (V18j).
from PIL import Image, ImageDraw, ImageFont
import csv
import os
import sys

QA = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v18i/'
DEL = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/'
OUT = DEL + 'EVIDENCIA_GHOST_V18J_FICHA.png'
FB = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 24)
FM = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 17)
FS = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
FT = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
WHT = (236, 238, 242)
YEL = (255, 216, 110)
GRN = (120, 214, 132)
RED = (226, 108, 108)
BLU = (112, 158, 226)
GRY = (74, 78, 88)
BG = (18, 20, 26)
DKG = (30, 33, 41)

SCENS = [('S1', 'grava "anda + soco", para, 3 tocadas'),
         ('S2', 'grava "abaixado + pula", para, 2 tocadas'),
         ('S3', 'grava "pula para tras + chute fraco", para, 2 tocadas'),
         ('S4', 'grava A, abre B e aborta com ~37 frames (<45) -> A volta e toca'),
         ('S5', 'CADENCIA: re-borda em 2 frames = nada; PLIM-PLIM (8) GRAVA; par de 45 GRAVA'),
         ('S6', 'LOOP=SIM: enrola, 1 ficha para, 1 ficha retoma, 1 ficha para'),
         ('S7', 'LOOP=SIM: para o loop e regravar por cima, B enrola'),
         ('S8', 'SESSAO LONGA sem loop: 5 replays diferentes, 2 tocadas cada'),
         ('S9', 'SESSAO LONGA em loop: 4 replays diferentes, parando no meio')]


def crc10():
    path = DEL + 'ssf2xjdi_training.10'
    if not os.path.exists(path):
        return '-----'
    import zlib
    return '%08X' % (zlib.crc32(open(path, 'rb').read()) & 0xffffffff)


def load(sc):
    tp, kp = QA + 'trace_%s.csv' % sc, QA + 'taps_%s.csv' % sc
    if not (os.path.exists(tp) and os.path.exists(kp)):
        return None
    rows = []
    with open(tp) as fh:
        for r in csv.DictReader(fh):
            # 'porta' e 'in2w' sao a palavra crua do IN2 em hexadecimal
            rows.append({k: (int(v, 16) if k in ('porta', 'in2w') else int(v))
                         for k, v in r.items()})
    taps = []
    with open(kp) as fh:
        for r in csv.DictReader(fh):
            taps.append(int(r['f']))
    if not rows:
        return None
    f0 = rows[0]['f']
    return rows, [t - f0 for t in taps], [r['f'] - f0 for r in rows]


def verdict_lines():
    p = QA + 'aceitacao_total.log'
    if not os.path.exists(p):
        return ['(sem log de agregacao)']
    out = []
    with open(p) as fh:
        txt = fh.read()
    for ln in txt.splitlines():
        if ln.startswith('V18I ACEITACAO') or ln.strip().startswith('LOOP=') \
           or ln.strip().startswith('REBOTE=') \
           or ln.strip().startswith('V18J CADENCIA') \
           or ln.strip().startswith('SESSAO_LONGA'):
            out.append(ln.strip())
    return out or ['(nada no log)']


def segments(rows):
    """([(ini,fim,estado)], len_final, base_trocas)"""
    seg, st0, out = None, 0, []
    for i, r in enumerate(rows):
        if seg is None or r['state'] != seg[2]:
            if seg:
                out.append(seg)
            seg = (i, i, r['state'])
        else:
            seg = (seg[0], i, seg[2])
    if seg:
        out.append(seg)
    return out


def main():
    data = [(s, d, lbl) for s, lbl in SCENS for d in [load(s)]]
    W, H = 1660, 1400
    im = Image.new('RGB', (W, H), BG)
    dr = ImageDraw.Draw(im)
    dr.rectangle([0, 0, W, 96], fill=DKG)
    dr.text((24, 14), 'GHOST DO DUMMY - V18j: PLIM-PLIM GRAVA, 1 toque TOCA, regrava sem apagar', font=FB, fill=YEL)
    dr.text((24, 50), 'Medido no MAME 0.264 com os dumps Avalaunch do usuario - ROM10 CRC='
            + crc10() + ' - 5 cenarios curtos + 2 em loop + 2 SESSOES LONGAS de 5 e 4 replays '
            '(S8/S9 usam -nocoin_lockout: sem o flag o emulador mascara a IN2 depois de ~9 fichas)',
            font=FT, fill=WHT)
    dr.text((24, 70), 'cinza = PARADO    vermelho = GRAVANDO    azul = TOCANDO    '
            'linha amarela = toque de ficha conferido na porta    barra magenta = troca de metade do buffer',
            font=FT, fill=(180, 186, 196))
    dr.text((24, 84), 'reinicios_do_replay (na linha de cada execucao) = quantas vezes o replay voltou ao comeco; '
            'no veredito, wraps conta apenas as voltas completas dentro de uma unica tocada',
            font=FT, fill=(150, 156, 166))

    top, rowh = 108, 112
    x0, x1 = 300, W - 26
    span = max([(d[0][-1]['f'] - d[0][0]['f']) for _, d, _ in data if d] or [1500])
    sx = (x1 - x0) / float(max(span, 1))
    COLOR = {0: GRY, 1: RED, 2: BLU}
    MAG = (226, 120, 226)
    for n, (s, d, lbl) in enumerate(data):
        y = top + n * rowh
        dr.rectangle([12, y, W - 12, y + rowh - 8], outline=(52, 56, 66))
        if d is None:
            dr.text((20, y + 8), s + '  SEM TRILHA', font=FM, fill=RED)
            continue
        rows, taps, frames = d
        dr.text((20, y + 4), s, font=FB, fill=YEL)
        dr.text((60, y + 6), lbl, font=FT, fill=WHT)
        # faixa de estado
        for (i0, i1, st) in segments(rows):
            xa = x0 + frames[i0] * sx
            xb = x0 + frames[i1] * sx
            dr.rectangle([xa, y + 30, max(xb, xa + 1), y + 58], fill=COLOR.get(st, GRY))
        # toques
        for t in taps:
            xa = x0 + t * sx
            dr.line([xa, y + 24, xa, y + 64], fill=YEL, width=2)
        # trocas de metade do buffer (GH_XBASE)
        for i in range(1, len(rows)):
            if rows[i]['base'] != rows[i - 1]['base']:
                xa = x0 + frames[i] * sx
                dr.line([xa, y + 20, xa, y + 68], fill=MAG, width=2)
        # uma etiqueta por GRAVACAO: len final e a metade do buffer usada
        recs = [(rows[i1]['len'], rows[i0]['base'])
                for (i0, i1, st) in segments(rows) if st == 1]
        txt = '  '.join('G%d len=%d base=%d' % (k + 1, L, B) for k, (L, B) in enumerate(recs))
        dr.text((20, y + 68), txt, font=FT, fill=(190, 196, 206))
        wr = 0
        for i in range(1, len(rows)):
            if rows[i]['state'] == 2 and rows[i]['pos'] < rows[i - 1]['pos']:
                wr += 1
        ends = sum(1 for (i0, i1, st) in segments(rows)
                   if st == 2 and i1 + 1 < len(rows) and rows[i1 + 1]['state'] == 0)
        dr.text((W - 470, y + 6), 'tocadas=%d reinicios_do_replay=%d terminos_sozinhos=%d err=%d'
                % (sum(1 for i in range(1, len(rows)) if rows[i]['state'] == 2 and rows[i - 1]['state'] != 2),
                   wr, ends, max(r['err'] for r in rows)), font=FT, fill=GRN)

    yb = top + len(data) * rowh + 6
    dr.rectangle([12, yb, W - 12, H - 12], fill=DKG, outline=(52, 56, 66))
    dr.text((24, yb + 8), 'ACEITACAO (soma dos cenarios, criterio do usuario: gravar 3, 4, 5 '
            'replays diferentes tocando varias vezes entre eles, com e sem loop)', font=FM, fill=YEL)
    for k, ln in enumerate(verdict_lines()[:12]):
        dr.text((24, yb + 38 + k * 22), ln, font=FS, fill=WHT)
    dr.text((24, H - 34), 'Cada toque de ficha e conferido quadro a quadro: a ROM aceita a borda '
            '(GH_XDBNC != 0 na janela, 3 frames em V18j) ou o cenario e marcado TOQUE PERDIDO. '
            'Nada aqui e simulacao - sao as trilhas brutas de qa/v18i/.', font=FT, fill=(160, 166, 176))
    im.save(OUT)
    print('painel:', OUT, im.size)


if __name__ == '__main__':
    main()
