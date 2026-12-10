#!/bin/bash
# tools/v90b_char_shot.sh <chip> <id> <tag> [espera]
#   Sobe o jogo com o chip na ROM10, forca o personagem <id> nos dois lados,
#   espera a luta, e despeja: foto (original + zoom do painel), qdump da fila
#   de objetos (3 tiros) e a RAM do bloco (ff7800..ff7860) + da chave
#   (ff78e0..ff78ff).  Saem em /tmp/v90b_<tag>.*.
#
#   NUNCA roda junto com MED/bateria: foto e medicao no mesmo X se embolam e
#   o huofs pendura (load 0,00).  Aqui so foto + despejo de RAM.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP="${1:?uso: v90b_char_shot.sh <chip> <id> <tag> [espera]}"
ID="${2:-10}"
TAG="${3:-t$ID}"
W="${4:-25}"
ROMP="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -9 -f "mame ssf2xjr1d" >/dev/null 2>&1
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
sleep 3
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key \
      /tmp/ssf2x.rr.txt "/tmp/qdump_p$TAG"*.txt "/tmp/v90b_$TAG".*
echo "chip=$CHIP id=$ID huofs=$(pgrep -c -f 'mame ssf2xjr1d')"
( cd "$A/qa_v20_tree" && V51_CHIP="$CHIP" V51_CHAR="$ID" V51_ROMPATH="$ROMP" \
    V51_SPEED=300 nohup bash "$A/tools/jogo.sh" start 300 1 0 \
    > "/tmp/v90b_$TAG.run.log" 2>&1 & )
ok=0
for i in $(seq 1 75); do
  if [ -f /tmp/ssf2x_fight.flag ]; then ok=1; break; fi
  sleep 2
done
[ "$ok" = 1 ] || { echo "FALHA: nao entrou em luta"; bash tools/jogo.sh parar; exit 2; }
echo "luta em $((i*2))s: $(cat /tmp/ssf2x.state 2>/dev/null | head -1)"
sleep "$W"
bash tools/jogo.sh key "rr ff7800 ff7860" >/dev/null; sleep 2
cp /tmp/ssf2x.rr.txt "/tmp/v90b_$TAG.r3.txt"
bash tools/jogo.sh key "rr ff78e0 ff7900" >/dev/null; sleep 2
cp /tmp/ssf2x.rr.txt "/tmp/v90b_$TAG.snap.txt"
bash tools/jogo.sh key "rr ff8400 ff8620" >/dev/null; sleep 2
cp /tmp/ssf2x.rr.txt "/tmp/v90b_$TAG.ator.txt"
for k in 1 2 3; do
  bash tools/jogo.sh key "qdump p${TAG}_$k" >/dev/null; sleep 3
done
cat /tmp/qdump_p${TAG}_1.txt /tmp/qdump_p${TAG}_2.txt /tmp/qdump_p${TAG}_3.txt \
  > "/tmp/v90b_$TAG.dump.txt" 2>/dev/null
bash tools/jogo.sh foto >/dev/null 2>&1
FOTO=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png 2>/dev/null | head -1)
[ -n "$FOTO" ] && cp "$FOTO" "/tmp/v90b_$TAG.png"
bash tools/jogo.sh parar >/dev/null 2>&1
sleep 1
if [ -f "/tmp/v90b_$TAG.png" ]; then
  python3 - "/tmp/v90b_${TAG}.png" "/tmp/v90b_${TAG}_zoom.png" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
c = im.crop((100, 110, 1024, 290))
c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
c.save(sys.argv[2])
print('zoom', sys.argv[2], c.size)
PY
fi
echo "PAINEL id=$ID tag=$TAG"
python3 tools/v89_hud_print.py "/tmp/v90b_$TAG.dump.txt" 2>/dev/null | tail -8
echo "SHOT_DONE $TAG"
