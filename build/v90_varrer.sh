#!/bin/bash
# tools/v90_varrer.sh <chip> <ids...>
# Roda o gate estrutural do painel (tools/v90_hud_check.sh) para cada id pedido
# e imprime uma linha de veredito por personagem.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:-/tmp/chip_v90a.bin}
shift || true
IDS=${*:-"10 0 3 6 12 15"}
cd "$A" || exit 2
for id in $IDS; do
  out=/tmp/v90run_id$id.log
  timeout 900 bash tools/v90_hud_check.sh "$CHIP" "$id" "id$id" > "$out" 2>&1
  rc=$?
  ver=$(grep -aE "VEREDITO|FALHA" "$out" | tail -2 | tr '\n' ' ')
  dif=$(grep -acE "DIVIRG|divergente|DIVERG" "$out")
  echo "id=$id rc=$rc $ver (linhas_dif=$dif)"
done
echo "VARREDURA_DONE"
