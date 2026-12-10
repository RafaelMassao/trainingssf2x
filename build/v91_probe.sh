#!/bin/bash
# tools/v91_probe.sh <chip> <id> <tag> [espera]
#   Sobe a luta com o chip com HUD=1 e HITBOX=1 (com HIT=0 o modulo das caixas
#   nao roda e os contadores ficam todos zerados -- foi assim que a sessao
#   anterior leu "cache nao liga" na variante GH_V88_KEY=1) e despeja, SEM
#   parar o runner:
#     /tmp/v91p_<tag>.stat.txt  = 0xFF7D60..0xFF7D7C (contadores do cache)
#     /tmp/v91p_<tag>.hdr.txt   = cabecalho do bloco P1 e P2 (0xFF7100 e a base do P2)
#     /tmp/v91p_<tag>.png/_zoom.png = foto da luta
#   Leitura dos contadores (GH_V86_STAT):
#     +00 hit exato   +04 hit desloca   +08 miss   +12 nrec>64   +16 overflow   +20 stores
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP="${1:?uso: v91_probe.sh <chip> <id> <tag> [espera]}"
ID="${2:-10}"
TAG="${3:-p$ID}"
W="${4:-20}"
NREC="${5:-100}"
ROMP="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
BLK=$((0xFF7100 + 68 + NREC*8))
printf -v BLKHEX '%x' "$BLK"
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -9 -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key /tmp/ssf2x.rr.txt \
      "/tmp/v91p_$TAG".*
echo "chip=$CHIP id=$ID p2=0x$BLKHEX huofs=$(pgrep -c -f 'mame ssf2xjr1d')"
( cd "$A/qa_v20_tree" && V51_CHIP="$CHIP" V51_CHAR="$ID" V51_ROMPATH="$ROMP" \
    V51_SPEED=300 nohup bash "$A/tools/jogo.sh" start 300 1 1 \
    > "/tmp/v91p_$TAG.run.log" 2>&1 & )
ok=0
for i in $(seq 1 75); do
  if [ -f /tmp/ssf2x_fight.flag ]; then ok=1; break; fi
  sleep 2
done
[ "$ok" = 1 ] || { echo "FALHA: nao entrou em luta"; tail -5 "/tmp/v91p_$TAG.run.log"; bash tools/jogo.sh parar; exit 2; }
echo "luta em $((i*2))s: $(bash tools/jogo.sh estado 2>/dev/null | tail -1)"
# poe os dois para se mexerem: sem pose mudando o cache so marca acerto bobo
for k in media forte cforte cima media p2forte p2media p2cima frente tras p2frente hk mk; do
  echo "$k" > /tmp/ssf2x.key; sleep 1
done
sleep "$W"
echo "== $(date +%T) ==" > "/tmp/v91p_$TAG.stat.txt"
bash tools/jogo.sh key "rr ff7d60 ff7d7c" >/dev/null; sleep 2
cat /tmp/ssf2x.rr.txt >> "/tmp/v91p_$TAG.stat.txt" 2>/dev/null
echo "-- hdr P1/P2 --" >> "/tmp/v91p_$TAG.stat.txt"
bash tools/jogo.sh key "rr ff7100 ff7150" >/dev/null; sleep 2
cat /tmp/ssf2x.rr.txt >> "/tmp/v91p_$TAG.stat.txt" 2>/dev/null
bash tools/jogo.sh key "rr ${BLKHEX} $(printf '%x' $((BLK+0x50)))" >/dev/null; sleep 2
cat /tmp/ssf2x.rr.txt >> "/tmp/v91p_$TAG.stat.txt" 2>/dev/null
echo "-- segunda leitura dos contadores (30s depois) --" >> "/tmp/v91p_$TAG.stat.txt"
sleep 30
bash tools/jogo.sh key "rr ff7d60 ff7d7c" >/dev/null; sleep 2
cat /tmp/ssf2x.rr.txt >> "/tmp/v91p_$TAG.stat.txt" 2>/dev/null
bash tools/jogo.sh foto >/dev/null 2>&1
FOTO=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png 2>/dev/null | head -1)
[ -n "$FOTO" ] && cp "$FOTO" "/tmp/v91p_$TAG.png"
if [ -f "/tmp/v91p_$TAG.png" ]; then
  python3 - "/tmp/v91p_$TAG.png" "/tmp/v91p_${TAG}_zoom.png" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
c = im.crop((100, 110, 1024, 290))
c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
c.save(sys.argv[2])
print('zoom', sys.argv[2], c.size)
PY
fi
echo "PROBE_DONE $TAG"; cat "/tmp/v91p_$TAG.stat.txt"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -9 -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 2
echo "runner parado: huofs=$(pgrep -c -f 'mame ssf2xjr1d')"
