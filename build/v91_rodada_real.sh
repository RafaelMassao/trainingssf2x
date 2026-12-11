#!/bin/bash
# tools/v91_rodada_real.sh <chip> <saida.png>
# Roda o jogo de verdade com HUD=1 HIT=1, faz o P2 atacar, e devolve a foto.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:-$A/delivery/v91_rom10_caixas_zero/ssf2xjdi_training.10}
SAID=${2:-v91real}
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
rm -f /tmp/ssf2x_fight.flag /tmp/ssf2x.key
cd "$A/qa_v20_tree" || exit 1
V51_CHIP="$CHIP" V51_CHAR=10 V51_ROMPATH="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
  V51_SPEED=300 nohup bash "$A/tools/jogo.sh" start 400 1 1 > /tmp/v91_real_run.log 2>&1 &
cd "$A" || exit 1
for i in $(seq 1 60); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 3; done
[ -f /tmp/ssf2x_fight.flag ] || { echo "FALHA: nao entrou em luta"; tail -3 /tmp/v91_real_run.log; exit 2; }
echo "luta ok ($(bash tools/jogo.sh estado 2>&1 | tail -1))"
for c in soco forte p2soco p2chute p2socofrente media p2pulosoco forte p2soco chute; do
  echo "$c" > /tmp/ssf2x.key; sleep 5
done
sleep 3
bash tools/jogo.sh estado 2>&1 | tail -1
bash tools/jogo.sh foto 2>&1 | tail -1
f=$(ls -t reversal_impl/qa/v37/jogo/foto_*.png | head -1)
cp "$f" "/tmp/$SAID.png" && echo "foto=/tmp/$SAID.png ($f)"
python3 - "$SAID" <<'PY'
import sys
from PIL import Image
p = "/tmp/%s.png" % sys.argv[1]
im = Image.open(p).convert("RGB")
c = im.crop((100, 110, 1024, 290))
c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
c.save("/tmp/%s_zoom.png" % sys.argv[1])
print("zoom=/tmp/%s_zoom.png" % sys.argv[1])
PY
bash tools/jogo.sh parar >/dev/null 2>&1
echo "RODADA_REAL_DONE"
