#!/bin/bash
# tools/v95_foto.sh <chip> <rotulo> [quadros_na_fase]
# Foto DETERMINÍSTICA: o jogo é dirigido pela sonda de medição (inputs por NUMERO
# DE QUADRO EMULADO, sem tecla de parede de tempo), entao o quadro N do chip A e o
# quadro N do chip B sao o MESMO estado do jogo.  A captura sai de um AVI do proprio
# MAME (-aviwrite) e o ffmpeg extrai o quadro exato -- nenhuma etapa depende de
# relogio.  Uso:
#   bash tools/v95_foto.sh /tmp/chk_def.bin def
#   -> /tmp/foto_<rotulo>.png (quadro alvo) + /tmp/foto_<rotulo>_<k>.png (varios)
set -u
A=/home/ubuntu/work/ssf2x_analysis
Q=$A/qa_v20_tree
CHIP=${1:-/tmp/chk_def.bin}
LBL=${2:-def}
NF=${3:-160}
ID="ft$(date +%s)"
TAG="v55#i${ID}_foto_${LBL}"
san="v55_i${ID}_foto_${LBL}"
WORK=/tmp/foto_$LBL
rm -rf "$WORK"; mkdir -p "$WORK"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 2
rm -rf "$Q/cfg$TAG" "$Q/nvram$TAG" "$Q/cfg${san}" "$Q/nvram${san}"
mkdir -p "$Q/cfg${san}" "$Q/nvram${san}"
if ! pgrep -f "Xvfb :${DISPLAY_SHOT:-83}" >/dev/null; then
  nohup Xvfb "${DISPLAY_SHOT:-:83}" -screen 0 1280x1024x24 >/tmp/xvfb_v95.log 2>&1 &
  sleep 3
fi
cd "$Q" || exit 2
DISPLAY="${DISPLAY_SHOT:-:83}" \
  V37_CHIP="$CHIP" V38_TAG="$san" V38_FASES="1100" V38_NF="$NF" V38_CHAR=10 \
  V95_FOTO_START=30 \
  timeout 900 /usr/games/mame ssf2xjr1d -rompath "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory "cfg${san}" -nvram_directory "nvram${san}" \
    -autoboot_script "$A/reversal_impl/mame_v48_engine4.lua" -autoboot_delay 0 \
    -nothrottle -video soft -sound none -skip_gameinfo -window -rows 1 -columns 1 \
    -aviwrite "$WORK/seq.avi" \
    </dev/null > "$WORK/mame.log" 2>&1
cd "$A" || exit 2
echo "sonda:"; grep -h -E " RES | V86 " "reversal_impl/qa/v37/$san.log" 2>/dev/null | sed 's/^[^ ]* //'
ls -l "$WORK/seq.avi" 2>/dev/null | awk '{print "avi="$5" bytes"}'
if [ -f "$WORK/seq.avi" ]; then
  n=$(ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames -of csv=p=0 "$WORK/seq.avi" 2>/dev/null)
  echo "frames_no_avi=$n"
  for k in $(python3 - "$n" <<'PY'
import sys
n=int(sys.argv[1] or 0)
print(' '.join(str(x) for x in (n-160, n-120, n-80, n-40, n-1) if x >= 0))
PY
); do
    ffmpeg -v error -y -i "$WORK/seq.avi" -vf "select=eq(n\,$k)" -vsync 0 -frames:v 1 "$WORK/f_$k.png"
  done
  cp "$WORK/f_$((n-1)).png" "/tmp/foto_$LBL.png" 2>/dev/null && echo "foto=/tmp/foto_$LBL.png quadro=$((n-1))"
fi
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
echo "FOTO_DONE $LBL"
