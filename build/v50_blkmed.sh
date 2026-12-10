#!/bin/bash
# tools/v50_blkmed.sh - mede MED para os chips de bloco (GH_V40_BLK = 1, 4, 8)
# com a MESMA sonda e o MESMO estagio da tabela V48/V49 (mame_v48_engine4.lua,
# 600 quadros por fase, fases 00=nada 10=HUD 01=HITBOX 11=os dois).
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree; L=$A/reversal_impl/qa/v50
mkdir -p "$L"
med(){ local tag=$1 chip=$2
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag"
  ( cd "$Q" && env V37_CHIP="$chip" V38_TAG="$tag" V38_FASES=00,10,01,11 V38_NF=600 V38_CHAR=10 \
    timeout 1500 /usr/games/mame ssf2xjr1d -rompath "roms_v45gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" -autoboot_script ../reversal_impl/mame_v48_engine4.lua \
    -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 1500 \
    </dev/null > "$L/$tag.mame.log" 2>&1 )
  echo "FEITO $tag $(date +%T)"
}
for B in 1 4 8; do med v50blk$B /tmp/chip_v50blk$B.bin; done
echo BLK_MED_PRONTO
