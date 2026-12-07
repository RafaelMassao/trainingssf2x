#!/usr/bin/env bash
# Varre classes nativas da fila: para cada classe, liga HUD+caixas e mede.
# Baseline esperado 53 quadros (V49a, arvore do kit). Tambem mede o 0000 para
# provar que a ablabao nao quebrou o jogo parado.
set -u
cd "$(dirname "$0")/.."
OUT=/tmp/v80_ablate.txt; : > "$OUT"
for m in off topo hud cod7 meio chao codeE; do
  if [ "$m" = off ]; then rm -f /tmp/ssf2x.abl; else echo "$m" > /tmp/ssf2x.abl; fi
  echo "--- modo=$m" | tee -a "$OUT"
  V51_CHIP=/tmp/chip_v49a.bin V54_FASES="0000,1100" timeout 700 bash tools/v54_med.sh "v55#abl$m" 2>&1 | grep -E "FEITO" | tee -a "$OUT"
done
rm -f /tmp/ssf2x.abl
echo V80_PRONTO | tee -a "$OUT"
