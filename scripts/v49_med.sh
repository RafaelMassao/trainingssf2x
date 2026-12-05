#!/bin/bash
# tools/v49_med.sh - measure a velocidade (MED = quadros de pulo) das variantes
# da V49 com a MESMA sonda e o MESMO estagio da tabela V48 (mame_v48_engine4.lua,
# 600 quadros por fase, fases 00=nada 10=HUD 01=HITBOX 11=os dois).
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree; L=$A/reversal_impl/qa/v49
mkdir -p "$L"
med(){ local tag=$1 chip=$2 fases=${3:-00,10,01,11}
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag"
  ( cd "$Q" && env V37_CHIP="$chip" V38_TAG="$tag" V38_FASES="$fases" V38_NF=600 V38_CHAR=10 \
    timeout 1200 /usr/games/mame ssf2xjr1d -rompath "roms_v45gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" -autoboot_script ../reversal_impl/mame_v48_engine4.lua \
    -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 900 \
    </dev/null > "$L/$tag.mame.log" 2>&1 )
  echo "FEITO $tag $(date +%T)"
}
med v47ref /tmp/chip_v47.bin
med v49ctl /tmp/chip_v49ctl.bin
med v49a   /tmp/chip_v49a.bin
med v49b   /tmp/chip_v49b.bin
echo MEDICOES_PRONTAS
