#!/bin/bash
# tools/v93_med.sh <r1> <c1> [<r2> <c2> ...]
#   MED emparelhada com o harness corrigido (cfg/nvram ZERADOS por execucao,
#   tag nunca reaproveitada) e N rodadas por chip.  Uso:
#     bash tools/v93_med.sh /tmp/a.bin rotuloA /tmp/b.bin rotuloB
#   Saída: /tmp/v93_med.log com uma linha FEITO por (rodada, chip).
set -u
A=/home/ubuntu/work/ssf2x_analysis
cd "$A" || exit 2
[ $# -ge 2 ] || { echo "uso: v93_med.sh <chip> <rotulo> [...]" ; exit 2; }
R=${V93_RODADAS:-2}
FASES=${V93_FASES:-0000,1000,0100,1100}
ID="$(date +%s)"
exec > /tmp/v93_med.log 2>&1
echo "rodadas=$R fases=$FASES id=$ID"
for f in "$@"; do :; done
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 2
for r in $(seq 1 "$R"); do
  i=1
  while [ $i -le $# ]; do
    chip=${!i}; i=$((i+1)); lbl=${!i}; i=$((i+1))
    out=$(V51_CHIP="$chip" V51_CHAR=10 V54_FASES="$FASES" \
          timeout 1800 bash tools/v54_med.sh "v55#i${ID}r${r}${lbl}" 2>/dev/null | grep FEITO)
    echo "R$r $lbl :: $out"
  done
done
echo "TERMINEI"
