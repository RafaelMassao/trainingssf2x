#!/bin/bash
# Bateria V43 (bloco estatico do painel).  Ordem pensada para nao contaminar
# metrica de tempo: tudo que e visual roda em paralelo; MED (que mede quadros de
# duracao do pulo) e o stress roem SOZINHOS, porque competicao por CPU muda o
# resultado do cronometro interno do jogo.
set -u
cd /home/ubuntu/work/ssf2x_analysis
Q=qa_v20_tree
L=/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37
CHIP=${1:-/tmp/chip_v43.bin}
mkdir -p $L

rodar () { # $1=lua $2=tag $3=segundos $4=timeout [$5=extra-env]
  cd /home/ubuntu/work/ssf2x_analysis/$Q
  export V37_CHIP=$CHIP V38_TAG=$2 V38_CAM=$L/$2
  mkdir -p $L/$2
  V38_FASES=00,10,01,11 V38_NF=600 V38_CHAR=10 V38_NOST=${5:-0} \
  timeout $4 /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory cfg$2 -nvram_directory nvram$2 \
    -autoboot_script ../reversal_impl/$1 -autoboot_delay 0 \
    -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run $3 </dev/null \
    > $L/$2-mame.log 2>&1
  echo "PRONTO $2 (rc=$?)"
  unset V38_CAM
}

echo "### grupo 1 (visual, paralelo)"
rodar mame_v43_probe.lua     fp_v43  140 260 &
rodar mame_v40_flick.lua     fk_v43  200 380 &
rodar mame_v40_repro.lua     rpp_v43 240 420 &
wait
echo "### grupo 2 (caixas + escurecimento, paralelo)"
rodar mame_v40_boxes.lua     bx_v43  200 380 &
rodar mame_v40_dark.lua      dk_v43  300 520 &
wait
echo "### grupo 3 (MED, sozinho)"
rodar mame_v40_engine3.lua   me_v43  690 900
echo "### grupo 4 (stress, sozinho)"
rodar mame_v40_stress.lua    st_v43  120 600
echo "### BATERIA V43 FEITA"
