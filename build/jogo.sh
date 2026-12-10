#!/bin/bash
# tools/jogo.sh - MODO DE RODAR O JOGO AQUI NO SANDBOX com janela de verdade.
# Ideia copiada do INICIAR_TREINO_V18I.bat do Massao (mesmo MAME 0.264, mesmo
# ROMPATH com a dependencia HLE, mesmo autoboot instalando a ROM10).  Ajustes
# para Linux sem GPU: Xvfb + -video soft, e Enter via xdotool para fechar o
# aviso de CRC (sem isso a maquina fica pausada e nada acontece).
#
# Uso:
#   bash tools/jogo.sh start [segundos] [HUD] [HIT] [rompath]   (padrao 120 1 1)
#   echo media > /tmp/ssf2x.key                                  # aperta soco medio
#   echo "forte 10" > /tmp/ssf2x.key                             # 10 quadros
#   bash tools/jogo.sh foto                                      # pega um print
#   bash tools/jogo.sh estado                                    # le RAM do jogo
#   bash tools/jogo.sh parar
#
# Comandos validos no /tmp/ssf2x.key: fraca media forte jk mk hk cfraca cmedia
# cforte frente tras cima baixo p2fraca p2media p2forte p2jk p2mk p2hk p2frente
# p2tras p2cima p2baixo coin start start2 soltar hud<N> hit<N> print
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree
D=$A/reversal_impl/qa/v37/jogo
X=${DISPLAY_SHOT:-:83}
ROMP="${V51_ROMPATH:-roms_v51gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR}"
mkdir -p "$D"

case "${1:-start}" in
  foto)
    ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i $X -frames:v 1 -y \
      "$D/foto_$(date +%H%M%S).png" && ls -t "$D" | head -3; exit 0 ;;
  estado) cat /tmp/ssf2x.state 2>/dev/null; exit 0 ;;
  key) shift; printf '%s\n' "$*" > /tmp/ssf2x.key; exit 0 ;;
  parar)
    # 'pkill -f mame_v51_play.lua' nao pegava o wrapper 'timeout ... mame': sobravam
    # duas maquinas no mesmo X e no mesmo log, e a medicao ficava ambigua.
    pkill -9 -f "mame ssf2xjr1d" 2>/dev/null; pkill -9 -f "timeout .*mame ssf2xjr1d" 2>/dev/null
    pkill -9 -f mame_v51_play.lua 2>/dev/null; sleep 1
    rm -f /tmp/ssf2x_fight.flag /tmp/ssf2x_ready.flag
    echo parado; exit 0 ;;
esac

SEG="${2:-120}"; HUD="${3:-1}"; HIT="${4:-1}"; [ -n "${5:-}" ] && ROMP="$5"
SPD="${V51_SPEED:-100}"   # spike visual roda em 300% para chegar na luta rapido
cd "$Q" || exit 1
bash "$0" parar >/dev/null 2>&1
Xvfb $X -screen 0 1024x768x24 -nolisten tcp >/tmp/xvfb${X#:}.log 2>&1 &
XP=$!; sleep 2
rm -f /tmp/ssf2x.key /tmp/ssf2x.state /tmp/ssf2x.snap.flag \
      /tmp/ssf2x_fight.flag /tmp/ssf2x_ready.flag "$D"/*.png
mkdir -p "cfgjogo" "nvramjogo"
DISPLAY=$X V51_CHIP=${V51_CHIP:-/tmp/chip_v49a.bin} V51_HUD=$HUD V51_HIT=$HIT V51_AUTO=1 V51_CHAR=${V51_CHAR:-10} \
  timeout $((SEG+90)) /usr/games/mame ssf2xjr1d -skip_gameinfo -nocoin_lockout -rompath "$ROMP" \
  -cfg_directory cfgjogo -nvram_directory nvramjogo \
  -autoboot_script "$A/reversal_impl/mame_v51_play.lua" -autoboot_delay 0 \
  -throttle -speed $SPD -video soft -sound none -window -resolution 1024x768 \
  </dev/null >/tmp/mamejogo.$$.log 2>&1 &
  ln -sf /tmp/mamejogo.$$.log /tmp/mamejogo.log
MP=$!
echo "jogo: Xvfb=$XP mame=$MP $SEG s  HUD=$HUD HIT=$HIT  rompath=$ROMP"
for i in $(seq 1 $SEG); do
  if [ -f /tmp/ssf2x_ready.flag ]; then
    echo "LUTA pronta em ${i}s (estado: $(cat /tmp/ssf2x.state 2>/dev/null | head -1))"
    break
  fi
  if [ $i -le 45 ] && [ $((i % 3)) -eq 0 ]; then
    W=$(DISPLAY=$X xdotool search --class mame 2>/dev/null | tail -1)
    [ -n "$W" ] && DISPLAY=$X xdotool key --window $W Return >/dev/null 2>&1
  fi
  kill -0 $MP 2>/dev/null || { echo "MAME morreu"; tail -6 /tmp/mamejogo.log; exit 1; }
  sleep 1
done
[ -f /tmp/ssf2x_ready.flag ] || echo "AVISO: luta nao apareceu; segue rodando"
echo "comandos:  echo media > /tmp/ssf2x.key   |  bash tools/jogo.sh foto  |  bash tools/jogo.sh parar"
wait $MP 2>/dev/null
kill $XP 2>/dev/null
echo "terminou $(date +%T)"
grep -E "V51_PLAY|Error" /tmp/mamejogo.log | tail -4
SPD="${V51_SPEED:-100}"   # spike visual roda em 300% para chegar na luta rapido
