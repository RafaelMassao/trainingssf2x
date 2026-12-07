#!/usr/bin/env bash
# V84 - varre as 16 tarefas nativas do escalonador (0xFF0000, 32 B cada) e mede o
# custo de cada uma.  Baseline do chip PG=0 (V83 entregue): fase 11 = 51 quadros.
# Se parkar uma tarefa baixar a fase 11, aquele subsistema nativo esta comendo
# quadro e pode ser cortado no modo de treino.
set -u
cd "$(dirname "$0")/.."
CHIP="${1:-/tmp/chip_blk1.bin}"
FASES="${2:-1100}"
OUT=/tmp/v84_tasks.txt; : > "$OUT"
for k in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
  m=$(printf '%04x' $((1 << k)))
  line=$(V51_CHIP="$CHIP" V54_FASES="$FASES" V38_TASKS="$m" V38_TMODE=0 \
         timeout 300 bash tools/v54_med.sh "v55#tk$k" 2>&1 | grep -h 'FEITO' | sed 's/.*FEITO //')
  echo "t$k mask=$m $line" | tee -a "$OUT"
done
echo V84_PRONTO | tee -a "$OUT"
