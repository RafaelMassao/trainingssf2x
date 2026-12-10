#!/bin/bash
# tools/v90_boxer_shot_med.sh [chip]
#   foto real do painel do Boxer (HUD ligado, caixas desligadas) + MED emparelhada
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:-/tmp/chip_v90a.bin}
V89=$A/delivery/v89_rom10_hud_ok/ssf2xjdi_training.10
V86=/tmp/chip_v86.bin
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
echo "huofs=$(pgrep -c -f 'mame ssf2xjr1d') load=$(cut -d' ' -f1 /proc/loadavg)"
echo "--- foto Boxer HUD (candidato) ---"
timeout 700 bash tools/v53_shot.sh "$CHIP" "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v90box "soco,forte,p2soco,p2chute,p2socofrente" 1 0 2>&1 | tail -3
echo "--- foto Boxer HUD (V89 entregue, mesma receita) ---"
timeout 700 bash tools/v53_shot.sh "$V89" "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v89box "soco,forte,p2soco,p2chute,p2socofrente" 1 0 2>&1 | tail -3
echo "--- MED emparelhada ---"
for c in "$CHIP" "$V89" "$V86"; do
  [ -f "$c" ] || { echo "SEM $c"; continue; }
  tag=$(basename "$c" | tr -c 'a-zA-Z0-9' '_')
  V51_CHIP="$c" V54_FASES="0000,1000,0100,1100" timeout 1800 bash tools/v54_med.sh "v55#sm$tag" 2>&1 | grep -aE "^FEITO" | tail -8
done
echo "SHOTS_MED_DONE"
