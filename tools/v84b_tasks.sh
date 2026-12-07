#!/usr/bin/env bash
# V84b - varre as 16 tarefas nativas matando o vetor de codigo (+4) de uma por vez.
# Baseline do chip PG=0: fase 11 = 51. Corrida boa leva ~25 s; corrida quebrada e
# cortada no timeout e conta como "quebrou a luta" (nenhuma linha RES no log).
set -u
cd "$(dirname "$0")/.."
CHIP="${1:-/tmp/chip_blk1.bin}"
MODE="${2:-3}"
FASES="${3:-1100}"
TT="${4:-90}"
LO="${5:-0}"; HI="${6:-15}"
OUT=/tmp/v84b_tasks.txt; [ "$LO" = 0 ] && : > "$OUT"
for k in $(seq "$LO" "$HI"); do
  m=$(printf '%04x' $((1 << k)))
  r=$(V51_CHIP="$CHIP" V54_FASES="$FASES" V38_TASKS="$m" V38_TMODE="$MODE" \
      timeout "$TT" bash tools/v54_med.sh "v55#tb$k" 2>&1 | grep -h 'FEITO' | sed 's/.*FEITO //')
  [ -z "$r" ] && r="sem RES (quebrou ou estourou ${TT}s)"
  echo "t$k | $r" | tee -a "$OUT"
done
echo V84B_PRONTO | tee -a "$OUT"
