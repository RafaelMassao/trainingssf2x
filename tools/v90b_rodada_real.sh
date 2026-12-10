#!/bin/bash
# tools/v90b_rodada_real.sh <chip> <id> <tag>
#   Rodada REAL de janela: P1 e P2 trocando golpe, golpes que derrubam, round 2,
#   menu do Start abrindo/fechando e caixas ligadas (HIT=1).  Tira fotos em
#   momentos chave e despeja o estado.  NAO rodar junto com MED nem bateria.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP="${1:?uso: v90b_rodada_real.sh <chip> <id> <tag>}"
ID="${2:-10}"
TAG="${3:-real}"
cd "$A" || exit 2
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -9 -f "mame ssf2xjr1d" >/dev/null 2>&1
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
sleep 3
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key \
      "/tmp/v90b_$TAG.real"*.png
( cd "$A/qa_v20_tree" && V51_CHIP="$CHIP" V51_CHAR="$ID" \
    V51_ROMPATH="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" V51_SPEED=300 \
    nohup bash "$A/tools/jogo.sh" start 240 1 1 > "/tmp/v90b_$TAG.realrun.log" 2>&1 & )
for i in $(seq 1 90); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 2; done
[ -f /tmp/ssf2x_fight.flag ] || { echo "FALHA: sem luta"; exit 2; }
echo "luta: $(cat /tmp/ssf2x.state | head -1)"
shot(){ bash tools/jogo.sh foto >/dev/null 2>&1
        F=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png | head -1)
        cp "$F" "/tmp/v90b_$TAG.real_$1.png"
        echo "[$1] $(cat /tmp/ssf2x.state | head -1)"
        python3 - "$F" "/tmp/v90b_$TAG.real_$1-zoom.png" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
c = im.crop((100, 110, 1024, 290))
c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
c.save(sys.argv[2])
PY
}
# golpeia: P1 e P2 alternando, com socos fortes (derrubam) e agarrao
for k in media forte hk p2media p2forte cmedia mk p2hk jk p2fraca; do
  echo "$k" > /tmp/ssf2x.key; sleep 3
done
shot A_ataque
for k in forte hk p2forte p2hk cforte mk; do
  echo "$k" > /tmp/ssf2x.key; sleep 3
done
shot B_derruba
# abre e fecha o menu do Start (F5 = Start no harness) segurando
echo "start 30" > /tmp/ssf2x.key; sleep 5; shot C_menu
echo "start 5"  > /tmp/ssf2x.key; sleep 6; shot D_pos_menu
# deixa o round acabar / comecar o round 2
for k in media p2media forte p2forte hk p2hk; do
  echo "$k" > /tmp/ssf2x.key; sleep 4
done
shot E_round2
bash tools/jogo.sh key "qdump real$TAG" >/dev/null; sleep 3
cp /tmp/qdump_real$TAG.txt "/tmp/v90b_$TAG.real.dump.txt" 2>/dev/null
bash tools/jogo.sh parar >/dev/null 2>&1
echo "PAINEL da rodada real:"
python3 tools/v89_hud_print.py "/tmp/v90b_$TAG.real.dump.txt" 2>/dev/null | sed -n '/sequencia/,$p' | cut -c1-260
echo "RODADA_FIM $TAG"
