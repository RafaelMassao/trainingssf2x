#!/bin/bash
# BATERIA V47 -- roda as sondas de sempre contra um chip com o painel ASSADO.
#
# Uso:  bash tools/qa_v47_battery.sh <grup> <chip> <rompath> <sufixo>
#   grup   = 1 (painel/caixas/menu) | 2 (menu em luta/MED/dark) | 3 (stress/repro/ghost/mrec) | all
#   chip   = /tmp/chip_v47.bin
#   romset = roms_v45gfx            (zip com os azulejos assados)  | roms (controle V44)
#   sufixo = 47                     (nome das pastas de saida: fk47, p47, ...)
#
# Tudo em paralelo dentro do grupo (6 nucleos) e com -video none: o MAME roda a
# ~8x tempo real, entao cada grupo leva ~1-3 minutos.
set -u
A=/home/ubuntu/work/ssf2x_analysis
Q=$A/qa_v20_tree
O=$A/reversal_impl/qa/v37
GRUP=${1:-1}
CHIP=${2:-/tmp/chip_v47.bin}
ROMSET=${3:-roms_v45gfx}
SUF=${4:-47}

mame_run() {                      # $1=tag $2=script $3=segundos [rest=ENV=val...]
  local tag=$1 script=$2 secs=$3; shift 3
  local envs="$*"
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag" "$O/$tag"
  ( cd "$Q" && env V37_CHIP="$CHIP" V20_CHIP="$CHIP" V38_TAG="$tag" V38_CAM="$O/$tag" \
      $envs timeout 420 /usr/games/mame ssf2xjr1d \
      -rompath "$ROMSET;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
      -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" \
      -autoboot_script "../reversal_impl/$script" -autoboot_delay 0 \
      -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run "$secs" \
      </dev/null > "$O/${tag}.mame.log" 2>&1 ) &
  echo "LANCADO $tag ($script, $secs s)"
}

if [ "$GRUP" = 1 ] || [ "$GRUP" = all ]; then
  mame_run "fk$SUF"  mame_v40_flick.lua   200
  mame_run "p$SUF"   mame_v46_prec.lua    220 V38_NSHOT=45
  mame_run "mf$SUF"  mame_v44_mflick.lua  220 V38_TAB=0 V38_NSHOT=60
  wait
fi
if [ "$GRUP" = 2 ] || [ "$GRUP" = all ]; then
  mame_run "mf${SUF}b" mame_v44_mflick.lua 220 V38_TAB=1 V38_NSHOT=60
  mame_run "mf${SUF}c" mame_v44_mflick.lua 220 V38_TAB=2 V38_NSHOT=60
  mame_run "mc$SUF"  mame_v44_mcombat.lua 260 V38_NSHOT=60
  mame_run "med$SUF" mame_v40_engine3.lua 260 V38_NF=900
  mame_run "dk$SUF"  mame_v40_dark.lua    240
  wait
fi
if [ "$GRUP" = 3 ] || [ "$GRUP" = all ]; then
  mame_run "st$SUF"  mame_v40_stress.lua  400
  mame_run "rp$SUF"  mame_v40_repro.lua   240
  # V49: a sonda antiga (v21_ghost43) estourava em campo inexistente e devolvia
  # st=0/len=0 para qualquer chip; a que vale e a v47_ghost, que fala direto com
  # as portas e fotografa os tres estados do ghost.
  mame_run "gh$SUF"  mame_v47_ghost.lua  300 V38_TAG=gh$SUF
  mame_run "rec$SUF" mame_v45_mrec.lua    200 V38_NF=90
  wait
fi
echo FIM-BATERIA-$GRUP
