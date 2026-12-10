#!/bin/bash
# V51: print REAL do jogo rodando no sandbox (Xvfb + -video soft + ffmpeg x11grab).
# O truque veio do .bat do Massao: -noreadconfig (o mame.ini do pacote forza
# video=opengl e o boot nunca terminava).
# Uso: bash tools/v51_shot.sh <sufixo_da_pasta>   (env V51_HUD V51_HIT V51_ROMPATH)
set -u
cd /home/ubuntu/work/ssf2x_analysis/qa_v20_tree || exit 1
SUF="${1:-v51shot}"
D="/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/$SUF"
ROMP="${V51_ROMPATH:-roms_v51gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR}"
rm -f /tmp/v51_fight.flag /tmp/v51_ready.flag
mkdir -p "$D"; rm -f "$D"/*.png
true
Xvfb :77 -screen 0 1024x768x24 -nolisten tcp >/tmp/xvfb77.log 2>&1 &
XP=$!
sleep 2
export DISPLAY=:77
V51_HUD="${V51_HUD:-1}" V51_HIT="${V51_HIT:-1}" timeout 900 /usr/games/mame ssf2xjr1d \
  -noreadconfig -rompath "$ROMP" \
  -autoboot_script ../reversal_impl/mame_v51_shot.lua -autoboot_delay 0 -nothrottle \
  -video soft -sound none -skip_gameinfo -window -resolution 640x480 \
  -cfg_directory /tmp/cfg51 -nvram_directory /tmp/nvram51 \
  </dev/null >/tmp/mame51shot.log 2>&1 &
MP=$!
echo "Xvfb=$XP mame=$MP rompath=$ROMP"
for i in $(seq 1 600); do
  [ -f /tmp/v51_ready.flag ] && break
  kill -0 $MP 2>/dev/null || { echo "MAME morreu antes da luta"; break; }
  sleep 1
done
[ -f /tmp/v51_ready.flag ] || { echo "FALTA LUTA"; tail -8 /tmp/mame51shot.log; tail -5 /home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/v51shot.log 2>/dev/null; kill $MP $XP 2>/dev/null; exit 1; }
echo "luta atingida em ${i}s de mundo real"
for n in 1 2 3 4 5 6 7 8; do
  if ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i :77 -frames:v 1 -y "$D/shot$n.png" 2>/tmp/ff.log; then
    echo "shot$n ok $(stat -c%s "$D/shot$n.png")"
  else
    echo "shot$n FALHOU $(tail -2 /tmp/ff.log)"
  fi
  sleep 1
done
wait $MP 2>/dev/null
kill $XP 2>/dev/null
echo "--- log da luta ---"; cat /home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/v51shot.log
ls -la "$D"
