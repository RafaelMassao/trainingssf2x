#!/bin/bash
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree; L=$A/reversal_impl/qa/v48
r(){ local tag=$1 chip=$2 romset=$3
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag"
  ( cd "$Q" && env V37_CHIP="$chip" V38_TAG="$tag" V38_FASES="00,10,01,11" V38_NF=600 V38_CHAR=10 \
    timeout 900 /usr/games/mame ssf2xjr1d -rompath "$romset;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" -autoboot_script ../reversal_impl/mame_v48_engine4.lua \
    -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 420 \
    </dev/null > "$L/$tag.mame.log" 2>&1 )
  echo "FEITO $tag"
}
r az47 /tmp/chip_v47.bin roms_v45gfx
r az44 /tmp/chip_v44fix.bin roms
echo PRONTO
