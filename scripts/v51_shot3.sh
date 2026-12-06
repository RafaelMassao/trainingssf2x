#!/bin/bash
# tools/v51_shot3.sh - PRINTS REAIS DO JOGO (Xvfb + MAME -video soft + ffmpeg
# x11grab).  Usa a sonda validada mame_v48_engine4.lua (alcancas LUTA 3457).
# Fotos de diagnostico durante a espera (probe*.png) e fotos mesmo sem luta,
# porque o bloqueio aqui e visual: o MAME pausa no aviso de CRC e as vezes o
# Enter do xdotool cai na UI errada.
# Uso: bash tools/v51_shot3.sh <tag> <rompath> [HUD] [HIT] [NF] [SEGUNDOS]
set -u
A=/home/ubuntu/work/ssf2x_analysis
Q=$A/qa_v20_tree
cd "$Q" || exit 1
TAG="${1:-v51shot3}"
ROMP="${2:-roms_v51gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR}"
HUD="${3:-1}"; HIT="${4:-1}"; NF="${5:-900}"; ESPERA="${6:-150}"
D="$A/reversal_impl/qa/v37/$TAG"
L="$A/reversal_impl/qa/v37/$TAG.log"
rm -f "$L"; mkdir -p "$D"; rm -f "$D"/*.png
X=${DISPLAY_SHOT:-:82}
Xvfb $X -screen 0 1024x768x24 -nolisten tcp >/tmp/xvfb${X#:}.log 2>&1 &
XP=$!
sleep 2
shot(){ ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i $X -frames:v 1 -y "$1" 2>>/tmp/ff.log \
        && echo "$(basename $1) $(stat -c%s $1)" || echo "$(basename $1) FALHOU"; }
mkdir -p "cfg$TAG" "nvram$TAG"
DISPLAY=$X V37_CHIP=/tmp/chip_v49a.bin V38_TAG="$TAG" V38_FASES="$HUD$HIT" V38_NF="$NF" \
  V38_CHAR=10 \
  timeout 600 /usr/games/mame ssf2xjr1d -skip_gameinfo -nocoin_lockout -rompath "$ROMP" \
  -cfg_directory "cfg$TAG" -nvram_directory "nvram$TAG" \
  -autoboot_script "$A/reversal_impl/mame_v48_engine4.lua" -autoboot_delay 0 \
  -throttle -speed 100 -video soft -sound none -window -resolution 1024x768 \
  </dev/null >/tmp/mame$TAG.log 2>&1 &
MP=$!
echo "Xvfb=$XP mame=$MP tag=$TAG rompath=$ROMP"
W=""
for i in $(seq 1 $ESPERA); do
  grep -q "LUTA" "$L" 2>/dev/null && break
  kill -0 $MP 2>/dev/null || { echo "MAME morreu no passo $i"; break; }
  if [ -z "$W" ]; then
    W=$(DISPLAY=$X xdotool search --class mame 2>/dev/null | tail -1)
    [ -n "$W" ] && DISPLAY=$X xdotool windowfocus $W 2>/dev/null && echo "janela MAME=$W"
  fi
  # sem gerenciador de janelas, a tecla precisa ir DIRETO na janela do MAME
  if [ -n "$W" ] && [ $((i % 2)) -eq 0 ] && [ $i -le 40 ]; then
    DISPLAY=$X xdotool keydown --window $W Return 2>/dev/null
    DISPLAY=$X xdotool keyup   --window $W Return 2>/dev/null
  fi
  if [ $((i % 15)) -eq 0 ]; then
    echo "--- i=$i janela=${W:-?} $(DISPLAY=$X xdotool getwindowname ${W:-0} 2>/dev/null)"
    shot "$D/probe$i.png"
  fi
  sleep 1
done
grep -q "LUTA" "$L" 2>/dev/null && echo "LUTA apos ${i}s reais" || echo "SEM LUTA apos ${i}s"
sleep 3
for n in 1 2 3 4 5 6; do shot "$D/shot$n.png"; sleep 2; done
kill -9 $MP $XP 2>/dev/null
echo "--- sonda ---"; tail -3 "$L" 2>/dev/null
echo "--- mame ---"; grep -vE "EXPECTED:|FOUND:|WRONG CHECKSUMS|NOT FOUND|^ *$" /tmp/mame$TAG.log | tail -4
ls -la "$D" | tail -12
