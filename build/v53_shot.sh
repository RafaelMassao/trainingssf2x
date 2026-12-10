#!/bin/bash
# V53: roda o jogo com um chip e uma ROMpath dados, entra em luta, dispara um
# comando de sonda e devolve a foto em /tmp/<saida>.png.  Uso:
#   bash tools/v53_shot.sh <chip> <rompath> <saida> [cmd1,cmd2] [hud] [hit]
set -u
cd /home/ubuntu/work/ssf2x_analysis || exit 1
CHIP="$1"; RPATH="$2"; SAID="$3"; CMDS="${4:-}"; HUDN="${5:-1}"; HITN="${6:-0}"
bash tools/jogo.sh parar >/dev/null 2>&1
sleep 2
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key
cd qa_v20_tree || exit 1
V51_ROMPATH="$RPATH" V51_CHIP="$CHIP" V51_SPEED=300 nohup bash \
  /home/ubuntu/work/ssf2x_analysis/tools/jogo.sh start 400 "$HUDN" "$HITN" \
  > "/tmp/v53shot_$SAID.log" 2>&1 &
cd /home/ubuntu/work/ssf2x_analysis || exit 1
for i in $(seq 1 90); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 2; done
if [ ! -f /tmp/ssf2x_fight.flag ]; then echo "FALHA: nao entrou em luta ($SAID)"; exit 2; fi
echo "luta ok ($SAID)"
if [ -n "$CMDS" ]; then
  printf '%s\n' "$(echo "$CMDS" | tr ',' '\n')" > /tmp/ssf2x.key
  sleep 6
fi
bash tools/jogo.sh estado 2>&1 | tail -1
bash tools/jogo.sh foto 2>&1 | tail -1
cp "$(ls -t reversal_impl/qa/v37/jogo/foto_*.png | head -1)" "/tmp/$SAID.png"
echo "foto=/tmp/$SAID.png"
