#!/bin/bash
# tools/v91_final_gates.sh <chip> [sufixo]
# Gates que faltaram na V91 antes de recomendar o chip ao usuario:
#   1) bateria completa (sondas st/rp/gh/mf/mc/dk/fk/p/rec/med), vereditos LIDOS
#   2) rodada real com P2 atacando + caixas + HUD, foto conferida depois
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:-$A/delivery/v91_rom10_caixas_zero/ssf2xjdi_training.10}
SUF=${2:-92}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
echo "CHIP=$CHIP CRC=$(crc "$CHIP")"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
echo "huofs=$(pgrep -c -f 'mame ssf2xjr1d')"

echo "--- bateria (sufixo $SUF) ---"
bash tools/qa_v47_battery.sh all "$CHIP" roms_v55gfx "$SUF" > "/tmp/v91_bateria_$SUF.log" 2>&1
echo "lancada rc=$?"
for i in $(seq 1 160); do
  n=$(pgrep -c -f 'mame ssf2xjr1d')
  [ "$n" = "0" ] && break
  sleep 15
done
echo "mame_restantes=$(pgrep -c -f 'mame ssf2xjr1d') espera=$((i*15))s"
for s in st rp gh mf mc dk fk p rec med; do
  f="reversal_impl/qa/v37/${s}${SUF}.log"
  if [ -f "$f" ]; then
    echo "== $s"; grep -aE "VEREDITO|VIVO|MORTO|GHOST|resets|maxstuck|fora=|estado=|escurec|PLOW|FALHA" "$f" | tail -4
  else
    echo "== $s SEM LOG"
  fi
done

echo "--- rodada real com P2 atacando (HUD=1 HIT=1) ---"
timeout 900 bash tools/v53_shot.sh "$CHIP" "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v91real "soco,forte,p2soco,p2chute,p2socofrente,p2pulosoco" 1 1 > /tmp/v91_shot.log 2>&1
echo "shot rc=$?"; tail -3 /tmp/v91_shot.log
[ -f /tmp/v91real.png ] && cp /tmp/v91real.png /home/ubuntu/trainingssf2x/logs/V91_RODADA_REAL.png && echo "foto=/home/ubuntu/trainingssf2x/logs/V91_RODADA_REAL.png"
echo "FINAL_GATES_DONE"
