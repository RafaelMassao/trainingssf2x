#!/bin/bash
# V40n: curva de custo do painel.  Constroi o chip com GH_V40_PCUT = N e mede
# a mediana do salto nas fases 10 (so HUD) e 11 (HUD + HITBOX).  O controle
# N=0 tem que sair identico ao s6 (md5 3b6236bdcdef7abf9bdd5e6887f67d9c), o
# que prova que o knob nao mexe em nada quando esta desligado.
set -u
cd /home/ubuntu/work/ssf2x_analysis
L=/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37

build_cut () {
  local n=$1
  sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_PCUT,[[:space:]]+)[0-9]+/\1$n/" tools/v21_hud_stun.inc
  grep -q "GH_V40_PCUT,    $n" tools/v21_hud_stun.inc || { echo "ERRO sed PCUT=$n"; exit 9; }
  bash tools/v40_build.sh 0 /tmp/chip_c$n.bin 1 0 0 0 >/tmp/bb_c$n.log 2>&1 || { echo "ERRO build $n"; tail -3 /tmp/bb_c$n.log; exit 8; }
  echo "built c$n $(md5sum /tmp/chip_c$n.bin | cut -c1-12)"
}

for n in 0 20 40 80 113; do build_cut $n; done
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_PCUT,[[:space:]]+)[0-9]+/\10/" tools/v21_hud_stun.inc
echo "fonte restaurada PCUT=0: $(grep -m1 'GH_V40_PCUT,    ' tools/v21_hud_stun.inc)"

med () {
  local n=$1
  cd /home/ubuntu/work/ssf2x_analysis/qa_v20_tree
  export V37_CHIP=/tmp/chip_c$n.bin V38_TAG=cut$n V38_FASES="10,11,10,11" V38_NF=600 V38_CHAR=10
  timeout 700 /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory cut$n -nvram_directory nvramcut$n \
    -autoboot_script ../reversal_impl/mame_v40_engine3.lua -autoboot_delay 0 \
    -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 690 </dev/null >/dev/null 2>&1
  echo "MED $n ok"
}
for n in 0 20 40 60 80 113; do med $n & done
wait
echo "### CURVA PRONTA"
for n in 0 20 40 60 80 113; do
  echo "--- PCUT=$n"; grep -E "RES " $L/cut$n.log 2>/dev/null | sed 's/^/  /'
done
