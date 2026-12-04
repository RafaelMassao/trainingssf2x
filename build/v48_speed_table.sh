#!/bin/bash
# Tabela de velocidade: STOCK x V44 x V47, medidos SEQUENCIALMENTE (sem dois MAME
# brigando por nucleo -- senao o us/quadro nao e comparavel).
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree; L=$A/reversal_impl/qa/v48; mkdir -p $L
run(){ # $1=tag $2=script $3=chip $4=romset $5..=ENV
  local tag=$1 script=$2 chip=$3 romset=$4; shift 4
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag"
  ( cd "$Q" && env V37_CHIP="$chip" V38_TAG="$tag" V38_CAM="$L/$tag" "$@" \
    timeout 900 /usr/games/mame ssf2xjr1d -rompath "$romset;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" -autoboot_script "../reversal_impl/$script" \
    -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 420 \
    </dev/null > "$L/$tag.mame.log" 2>&1 )
  echo "FEITO $tag  $(grep -o 'Average speed: [0-9.]*%' $L/$tag.mame.log | tail -1)"
}
Z=/tmp/zero512.bin
C47=/tmp/chip_v47.bin; C44=/tmp/chip_v44fix.bin
echo "--- rodada 1: custo por fase (mesmo roteiro, 5 momentos)"
run stk_cost   mame_v47_cost.lua $Z  roms_stock    V38_NF=150
run v47_cost   mame_v47_cost.lua $C47 roms_v45gfx  V38_NF=150
run v44_cost   mame_v47_cost.lua $C44 roms         V38_NF=150
echo "--- rodada 2: duracao do pulo (MED) e throughput do cronometro"
run stk_jump   mame_v40_engine3.lua $Z  roms_stock   V38_FASES=00,00 V38_NF=600 V38_CHAR=10
run v47_jump00 mame_v40_engine3.lua $C47 roms_v45gfx V38_FASES=00,00 V38_NF=600 V38_CHAR=10
run v47_jump11 mame_v40_engine3.lua $C47 roms_v45gfx V38_FASES=11,11 V38_NF=600 V38_CHAR=10
run v44_jump11 mame_v40_engine3.lua $C44 roms        V38_FASES=11,11 V38_NF=600 V38_CHAR=10
echo "TABELA_V48_PRONTO"
