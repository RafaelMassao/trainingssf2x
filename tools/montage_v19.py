#!/usr/bin/env python3
"""Painel V19 (sem slow down no record/replay) - 1660x1900, PNG."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import re
import zlib

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
DEL = ROOT / 'delivery/avalaunch_v11_reversal_pilot'
QA = ROOT / 'reversal_impl/qa/v19'


def font(size, bold=False):
    p = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf' if bold else '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
    return ImageFont.truetype(p, size)


W, H = 1660, 1900
BG = (16, 18, 24)
FG = (232, 236, 244)
DIM = (150, 160, 178)
CY = (96, 176, 255)
GR = (120, 224, 140)
RD = (240, 128, 120)
YL = (240, 208, 96)

img = Image.new('RGB', (W, H), BG)
d = ImageDraw.Draw(img)

# cabecalho
d.rectangle([0, 0, W, 108], fill=(24, 28, 38))
d.text((36, 20), 'SSF2X JAPONES 940223 (CPS-2) - MODO TREINO NATIVO', font=font(30, True), fill=FG)
d.text((36, 60), 'V19  ·  SEM SLOW DOWN NO RECORD/REPLAY  ·  ROM4 VOLTOU AO ORIGINAL DO DUMP',
       font=font(24, True), fill=CY)

y = 132


def title(txt, color=FG, size=25):
    global y
    d.text((36, y), txt, font=font(size, True), fill=color)
    y += size + 10


def row(txt, x=52, color=FG, size=21):
    d.text((x, y), txt, font=font(size), fill=color)


def rows(lines, color=FG, size=21, x=52):
    global y
    for ln in lines:
        row(ln, x=x, color=color if not ln.startswith('!') else DIM, size=size)
        y += size + 7
    y += 8


def table(headers, data, widths, x=52, size=20, colors=None):
    global y
    cx = x
    for i, h in enumerate(headers):
        d.text((cx, y), h, font=font(size, True), fill=CY)
        cx += widths[i]
    y += size + 9
    for r, line in enumerate(data):
        cx = x
        for i, cell in enumerate(line):
            c = FG
            if colors and (r, i) in colors:
                c = colors[(r, i)]
            d.text((cx, y), str(cell), font=font(size, i == 0 and c == FG), fill=c)
            cx += widths[i]
        y += size + 7
    y += 12


title('1)  A MEDICAO DO SEU RELATO  -  duas metricas independentes, sem nenhum golpe acertar o P1')
table(
    ['fase', 'VBlanks por decremento do relogio do round', 'tempo de voo do pulo (VBlanks)', 'vida P1'],
    [['sem ghost (referencia)', '22,6', '36 - 37', '127'],
     ['GRAVANDO', '26,9   (-19% de motor)', '44', '127 (sem contato)'],
     ['TOCANDO em loop', '25,9   (-19% de motor)', '44', '127 (sem contato)'],
     ['PAROU de tocar', '22,3   (recupera)', '36 - 39', '127'],
     ['RELIGOUL a tocada', '25,6', '44', '127']],
    [330, 520, 400, 260],
    colors={(1, 1): RD, (2, 1): RD, (3, 1): GR, (4, 1): RD,
            (1, 2): RD, (2, 2): RD, (3, 2): GR, (4, 2): RD})
rows(['! O fps de VBlank do emulador NAO caia (7,49 -> 7,42 maq/s de host, ~1%) - bate com o seu script Lua.',
      '! O que caia era o tick do MOTOR do jogo: mesmo pico de pulo, voo durando mais quadros = "atinge o chao mais lento".'],
     size=19)

title('2)  BISECT EM TEMPO DE EXECUCAO (poke de ROM/payload, sem rebuild)')
table(
    ['o que foi desligado', 'VBlanks/decremento', 'voo do pulo', 'veredito'],
    [['gates IN0 / IN1 / IN2b inertes', '27,3', '44', 'nao e a injecao'],
     ['stub vivo da ROM3 (0x1BB4) restaurado', '27,3', '44', 'nao e o poller da luta'],
     ['valores injetados forcados em "tudo solto"', '27,3', '44', 'nao e questao de dado'],
     ['tick + passo + banner mortos', '27,3', '44', 'nao e o codigo do ghost'],
     ['GATE DA ROM4 (0x0E9962) RESTAURADO', '23,1', '36 - 37', 'O CULPADO']],
    [520, 300, 240, 400],
    colors={(4, 1): GR, (4, 2): GR, (4, 3): YL,
            (0, 1): RD, (1, 1): RD, (2, 1): RD, (3, 1): RD})

title('3)  CAUSA')
rows(['O gate de 6 bytes na ROM4 nao estava no poller da LUTA e sim num poller secundario de UI,',
      'visitado muitas vezes dentro do mesmo quadro.  Cada visita chamava o passo do ghost com',
      'movem de 6 registradores + 3 testes.  O SSF2X ja roda no talo no 68000: esse imposto estourava',
      'o deadline do quadro e o motor deixava de processar ~1 tick em 5 - o comportamento classico',
      'de placa CPS2 sem folego (tela a 60 Hz, jogo lento).'], size=20)

title('4)  O QUE MUDOU NA V19')
rows(['* ROM4 voltou a ser o arquivo original do dump  ->  nao e mais chip para gravar (ROM3 + ROM10).',
      '* O chute forte do record continua chegando: quem escreve o espelho dos chutes (0xFF808A) e o',
      '  poller da LUTA em ROM3 0x1BB4, nao o da ROM4.',
      '* O stub da ROM3 agora testa GH_STATE e GH_SEEN ANTES de chamar o passo: visita repetida no',
      '  mesmo quadro custa ~8 instrucoes em vez de movem + chamada.',
      '* Kit Windows ganhou MEDIR_SLOWDOWN.bat (ferramentas\\v19_medidor_slowdown.lua) para voce',
      '  conferir a velocidade do motor ai: ate 24 = cheia; 25-27 = slow down.'], size=20)

title('5)  RESULTADO NO CHIP NOVO (mesma sonda, mesma maquina)')
table(
    ['fase', 'antes (V18j)', 'agora (V19)', 'voo do pulo antes -> agora'],
    [['GRAVANDO', '26,9', '22,6', '44  ->  36 - 37'],
     ['TOCANDO em loop', '25,9', '22,6', '44  ->  37 - 38'],
     ['variante de controle (900 quadros)', '27,3', '22,5', '44  ->  36 - 37']],
    [420, 300, 300, 500],
    colors={(0, 1): RD, (1, 1): RD, (2, 1): RD, (0, 2): GR, (1, 2): GR, (2, 2): GR})

title('6)  PROVA DE EQUIVALENCIA  -  o boneco continua executando o que foi gravado')
rows(['A gravacao e a mesma (12 pressoes de chute forte) e e reproduzida duas vezes: sem o gate da',
      'ROM4 (chip V19) e com o gate de volta (poke em tempo de execucao).  A assinatura usada e o',
      'ponteiro de animacao do objeto do P2 (0xFF886A), que nao depende de distancia nem de dano.'], size=20)
table(
    ['fase', 'frames de ghost por quadro de tela', 'frames de ataque por 100 frames', 'scripts de ataque vistos'],
    [['GRAVANDO (P1 de verdade)', '0,97', '62', '14F4 150C 1524 153C 1554 156C ...'],
     ['TOCANDO sem o gate  (V19)', '1,00', '54', '14F4 150C 1524 153C 1554 156C ...'],
     ['TOCANDO com o gate  (V18j)', '0,70', '63', '14F4 150C 1524 153C 1554 156C ...']],
    [440, 380, 400, 440],
    colors={(0, 1): GR, (1, 1): GR, (2, 1): RD})
rows(['! Mesmos scripts de ataque nos tres casos: o chute gravado chega ao boneco.  O que o gate da ROM4',
      '! comprava era tempo de maquina: com ele, o motor so conseguia 0,70 frame de jogo por quadro.',
      '! O P1 tambem entrou em hitstun (estado 0x0E) nas duas tocadas, entao os golpes acertaram.'], size=19)

# rodape com chips e vereditos
chips = {}
for name in ('sfxjd.03c', 'sfxjd.04a', 'ssf2xjdi_training.10'):
    chips[name] = format(zlib.crc32((DEL / name).read_bytes()), '08X')

ghost_rerun = []
gp = QA / 'qa_ghost_v19b.log'
if gp.exists():
    for ln in gp.read_text(errors='replace').splitlines():
        if 'VEREDITO' in ln or 'PRESSOES' in ln:
            ghost_rerun.append(ln.strip()[:150])
unit_lines = []
up = QA / 'unit.log'
if up.exists():
    for ln in up.read_text(errors='replace').splitlines():
        if ln.startswith('V19UNIT'):
            unit_lines.append(ln.strip())

cycle_lines = []
cp = QA / 'qa_cycle2_v19.log'
if cp.exists():
    for ln in cp.read_text(errors='replace').splitlines():
        if 'RESULTADO' in ln or 'RESUMO' in ln:
            cycle_lines.append(ln.strip())

verdicts = []
for tag, path in (('gate', QA / 'v19_gate_build.log'),):
    if path.exists():
        for ln in path.read_text(errors='replace').splitlines():
            if 'VBlank/drop=' in ln:
                m = re.search(r'(W\d_\S+)\s+vblank=\d+\s+timer_drops=\d+\s+VBlank/drop=([\d.]+)\s+airs=\[([^\]]*)\]', ln)
                if m:
                    verdicts.append('  %s  %.2f VBlank/decremento   airs=%s' % (m.group(1), float(m.group(2)), m.group(3)))

val = QA / 'v19_validacao.log'
linhas_val = []
if val.exists():
    for ln in val.read_text(errors='replace').splitlines():
        if re.search(r'VEREDITO|PASS|FAIL|fiel|cycle2|TOQUES|AGARRAES|sem_contato|len=.*dbnc|VEREDITO=True', ln, re.I):
            linhas_val.append(ln.strip()[:150])
        if len(linhas_val) >= 16:
            break

d.rectangle([0, H - 470, W, H], fill=(22, 26, 34))
yy = H - 452
d.text((36, yy), 'CHIPS DESTA VERSAO', font=font(23, True), fill=FG)
yy += 32
for name in ('ssf2xjdi_training.10', 'sfxjd.03c', 'sfxjd.04a'):
    extra = '  (ROM10: payload 16947 B)' if name.startswith('ssf2xjdi') else ('  (gate removido: chip = dump original do usuario)' if name == 'sfxjd.04a' else '  (hook 0x782A0 + stubs 0x1BB4 / 0x1C26)')
    d.text((52, yy), '%-24s CRC32 %s%s' % (name, chips[name], extra), font=font(20), fill=GR)
    yy += 27
yy += 6
d.text((36, yy), 'SONDA DE VELICIDADE NO CHIP NOVO (qa/v19/v19_gate_build.log)', font=font(21, True), fill=FG)
yy += 28
for ln in verdicts:
    d.text((52, yy), ln, font=font(18), fill=FG)
    yy += 22
yy += 4
d.text((36, yy), 'BATERIA NO CHIP NOVO, DEPOIS DO GATE SAIR DA ROM4', font=font(21, True), fill=FG)
yy += 28
for ln in (ghost_rerun + cycle_lines + unit_lines[-1:] + linhas_val[:3]):
    d.text((52, yy), ln[:132], font=font(16), fill=DIM)
    yy += 20

out = DEL / 'EVIDENCIA_V19_SEM_SLOW_DOWN.png'
img.save(out)
print('PAINEL', out, img.size)
