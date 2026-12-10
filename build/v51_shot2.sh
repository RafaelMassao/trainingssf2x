#!/bin/bash
# tools/v51_shot2.sh - print REAL do jogo (Xvfb + -video soft + ffmpeg x11grab).
# Diferenca para v51_shot.sh: caminho ABSOLUTO do autoboot (com caminho relativo
# o MAME nao carregava o script), stdbuf para ver erro de Lua na hora, e sai
# sozinho por -seconds_to_run.  Uso: bash tools/v51_shot2.sh <pasta> [rompath]
set -u
A=/home/ubuntu/work/ssf2x_analysis
cd "$A/qa_v20_tree" || exit 1
SUF="${1:-v51shot2}"
ROMP="${2:-roms_v51gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR}"
D="$A/reversal_impl/qa/v37/$SUF"
rm -f /tmp/v51_fight.flag /tmp/v51_ready.flag "$A/reversal_impl/qa/v37/v51shot.log"
mkdir -p "$D"; rm -f "$D"/*.png
X=:81
Xvfb $X -screen 0 1024x768x24 -nolisten tcp >/tmp/xvfb81.log 2>&1 &
XP=$!
sleep 2
DISPLAY=$X V51_HUD="${V51_HUD:-1}" V51_HIT="${V51_HIT:-1}" \
  stdbuf -oE -eE timeout 240 /usr/games/mame ssf2xjr1d -noreadconfig -rompath "$ROMP" \
  -autoboot_script "$A/reversal_impl/mame_v51_shot.lua" -autoboot_delay 0 -nothrottle \
  -video soft -sound none -skip_gameinfo -window -resolution 1024x768 \
  -cfg_directory /tmp/cfg51c -nvram_directory /tmp/nvram51c \
  </dev/null >/tmp/mame51c.log 2>&1 &
MP=$!
echo "Xvfb=$XP mame=$MP rompath=$ROMP"
for i in $(seq 1 120); do
  [ -f /tmp/v51_ready.flag ] && break
  kill -0 $MP 2>/dev/null || { echo "MAME morreu no passo $i"; break; }
  sleep 1
done
echo "pronto apos ${i}s  fight=$(ls /tmp/v51_fight.flag 2>/dev/null) ready=$(ls /tmp/v51_ready.flag 2>/dev/null)"
for n in 1 2 3 4 5 6; do
  if ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i $X -frames:v 1 -y "$D/shot$n.png" 2>/tmp/ff.log; then
    echo "shot$n ok $(stat -c%s "$D/shot$n.png")"
  else
    echo "shot$n FALHOU $(tail -2 /tmp/ff.log)"
  fi
  sleep 2
done
kill -9 $MP $XP 2>/dev/null
echo "--- lua log ---"; cat "$A/reversal_impl/qa/v37/v51shot.log" 2>&1 | head -12
echo "--- mame log ---"; grep -vE "EXPECTED:|FOUND:|WRONG CHECKSUMS|^ *$" /tmp/mame51c.log | tail -12
ls -la "$D" | head
