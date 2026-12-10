#!/bin/bash
# tools/v90_probe_bloco.sh - sonda de bancada: com um personagem forcado, despeja
# o BLOCO na RAM (0xff7000/0xff7800/0xff7b00) e a FILA (qdump) no mesmo instante.
# Serve para responder "o bloco esta montado e nao copiado?" sem chutar.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:?chip}
ID=${2:?id}
ROMP="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key \
      /tmp/ssf2x.rr.txt /tmp/qdump_pprobe*
cd "$A/qa_v20_tree" || exit 1
V51_CHAR="$ID" V51_ROMPATH="$ROMP" V51_CHIP="$CHIP" V51_SPEED=300 nohup bash \
  "$A/tools/jogo.sh" start 400 1 0 > "/tmp/v90_probe_$ID.log" 2>&1 &
cd "$A" || exit 1
for i in $(seq 1 90); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 2; done
[ -f /tmp/ssf2x_fight.flag ] || { echo "FALHA: sem luta"; exit 2; }
echo "luta ok id=$ID"
sleep 4
printf 'rr ff7000 ff7c00\n' > /tmp/ssf2x.key; sleep 2
printf 'qdump pprobe%s\n' "$ID" > /tmp/ssf2x.key; sleep 3
cat /tmp/ssf2x.rr.txt > "/tmp/v90_bloco_id$ID.txt" 2>/dev/null
cp "/tmp/qdump_pprobe$ID.txt" "/tmp/v90_fila_id$ID.txt" 2>/dev/null
bash tools/jogo.sh foto >/dev/null 2>&1
F=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png 2>/dev/null | head -1)
[ -n "$F" ] && cp "$F" "/tmp/v90_probe_foto_id$ID.png"
bash tools/jogo.sh parar >/dev/null 2>&1
echo "bloco=/tmp/v90_bloco_id$ID.txt fila=/tmp/v90_fila_id$ID.txt foto=/tmp/v90_probe_foto_id$ID.png"
wc -l "/tmp/v90_bloco_id$ID.txt"
