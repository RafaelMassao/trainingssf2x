#!/bin/bash
# tools/v90_gate_boxer.sh [chip]
#   0) limpa huoves de MAME/Xvfb de varreduras mortas
#   1) gate V89 do painel do Boxer (golden glifo a glifo, digrafos assados)
#   2) MED emparelhada 0000/1000/0100/1100: candidato vs V89 entregue vs V86
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:-/tmp/chip_v90a.bin}
V89=$A/delivery/v89_rom10_hud_ok/ssf2xjdi_training.10
V86=/tmp/chip_v86.bin
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
echo "huofs=$(pgrep -c -f 'mame ssf2xjr1d')"
echo "### CHIP=$CHIP"
echo "--- gate V89 (Boxer) ---"
timeout 1500 bash tools/v89_hud_check.sh "$CHIP" > /tmp/v90_gate_boxer.log 2>&1
echo "rc=$?"
grep -aE "VEREDITO|FALHA|SOBRANDO|ESPERANDO|diverg|letras|glifo" /tmp/v90_gate_boxer.log | tail -10
echo "--- MED emparelhada ---"
for c in "$CHIP" "$V89" "$V86"; do
  [ -f "$c" ] || { echo "SEM $c"; continue; }
  echo "== $(basename "$c")"
  V51_CHIP="$c" V54_FASES="0000,1000,0100,1100" timeout 1800 bash tools/v54_med.sh "v55#gb$(basename "$c" | tr -c 'a-z0-9' '_')" 2>&1 | grep -aE "^FEITO" | tail -8
done
echo "GATE_BOXER_DONE"
