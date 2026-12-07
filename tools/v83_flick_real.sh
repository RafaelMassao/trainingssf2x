#!/bin/bash
# tools/v83_flick_real.sh <chip> [rompath] [n_fotos] [hud] [hit]
# Flicker/escurecimento em CENARIO REAL: janela de verdade (Xvfb + -video soft),
# P1 atacando e P2 respondendo, rajada de fotos via ffmpeg x11grab.
# Cobre o buraco da bateria V47, que roda com -video none (la as PNG saem pretas
# e o veredito de pixels nao existe).
#
# Vereditos:
#   ALTERR = fotos alternando claro/escuro na faixa do painel (flicker)
#   QUEDA  = brilho da ultimo foto menos o da primeira (escurecimento)
#   ZERADO = diferencas gigantes entre fotos seguidas (tela trocando de estado)
#   estado=000a em todas as amostras = nenhuma volta ao boot / nenhum reset
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP="${1:?uso: v83_flick_real.sh <chip> [rompath] [n] [hud] [hit]}"
RPATH="${2:-roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR}"
N="${3:-20}"; HUDN="${4:-1}"; HITN="${5:-1}"
D=$A/reversal_impl/qa/v37/jogo; S=/tmp/v83flick; OUT=$S/shot
rm -rf $S; mkdir -p $S $OUT
bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2
V51_ROMPATH="$RPATH" V51_CHIP="$CHIP" nohup bash tools/jogo.sh start 150 "$HUDN" "$HITN" > /tmp/v83flick_run.log 2>&1 &
for i in $(seq 1 60); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 1; done
[ -f /tmp/ssf2x_fight.flag ] || { echo "FALHA: nao entrou em luta"; tail -5 /tmp/v83flick_run.log; exit 2; }
echo "luta ok; rajada de $N fotos com troca de golpes"
for i in $(seq 1 $N); do
  case $((i % 4)) in
    0) printf '%s\n' media > /tmp/ssf2x.key ;;
    1) printf '%s\n' p2soco > /tmp/ssf2x.key ;;
    2) printf '%s\n' forte > /tmp/ssf2x.key ;;
    3) printf '%s\n' p2chute > /tmp/ssf2x.key ;;
  esac
  sleep 0.45
  ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i :83 -frames:v 1 -y \
    "$OUT/f$(printf %03d $i).png" 2>/dev/null
  grep -o 'estado=[0-9a-f]*' /tmp/ssf2x.state 2>/dev/null | tail -1 | tr -d '\n' >> $S/estados.txt
  echo ' ' >> $S/estados.txt
done
bash tools/jogo.sh parar >/dev/null 2>&1
python3 - "$OUT" "$S" <<'PY'
from PIL import Image, ImageChops
import glob, sys, os
out, S = sys.argv[1], sys.argv[2]
fs = sorted(glob.glob(out + '/f*.png'))
if len(fs) < 4:
    print('FALHA: fotos insuficientes', len(fs)); sys.exit(1)
# faixa do painel do Boxer (y ~ 95..280 na tela 1024x768 de 384x224 -> escala x)
def crop(im):
    return im.crop((int(24*1024/384), int(50*768/224), int(376*1024/384), int(110*768/224)))
br, diffs, alts = [], [], 0
prev = None
for f in fs:
    im = Image.open(f).convert('RGB')
    g = im.resize((48, 32))
    br.append(sum(sum(p) for p in g.getdata()) / (48*32*3.0))
    p = crop(im).resize((64, 24))
    if prev is not None:
        d = sum(sum(q) for q in ImageChops.difference(p, prev).getdata()) / (64*24*3.0)
        diffs.append(d)
    prev = p
big = sum(1 for d in diffs if d > 12)
# alternancia: tres fotos seguidas com diff alto nas duas transicoes em sentido oposto
for i in range(1, len(diffs)):
    if diffs[i] > 8 and diffs[i-1] > 8:
        alts += 1
med = sorted(diffs)[len(diffs)//2]
print('fotos=%d  brilho[inicio=%.1f fim=%.1f min=%.1f max=%.1f]  QUEDA=%.1f' % (
    len(fs), br[0], br[-1], min(br), max(br), br[-1]-br[0]))
print('diff_painel: mediana=%.2f max=%.2f  fotos com delta>12=%d/%d  ALTERR=%d' % (
    med, max(diffs), big, len(diffs), alts))
try:
    est = open(S+'/estados.txt').read().split()
    print('estados:', ' '.join(est), 'DISTINTOS=%d' % len(set(est)))
except Exception as e:
    print('sem estados', e)
print('VEREDITO: ' + ('APROVADO (sem flicker, sem escurecimento, sem reset)'
      if big == 0 and alts == 0 and abs(br[-1]-br[0]) < 6 and len(set(est or ['x'])) == 1
      else 'REPROVADO (ver deltas acima)'))
PY
