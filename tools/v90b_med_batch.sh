#!/bin/bash
# tools/v90b_med_batch.sh — MED emparelhada do gate da V90b.
# Controle na mesma janela (V89 04208527) e candidato 6F04A141.
# NUNCA rodar junto com foto/bateria: sonda e MAME no mesmo X se embolam.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CAND=/tmp/chip_v90b.bin
CTRL=/tmp/chip_v89c.bin          # 04208527 (mesma V89 entregue)
cd "$A" || exit 2
FASES="0000,1000,0100,1100"
ROMPATH="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"

run(){ local chip=$1 char=$2 tag=$3
  echo "@@@ $tag chip=$(basename $chip) char=$char $(date +%T)"
  V51_CHIP=$chip V51_CHAR=$char V54_FASES="$FASES" \
    timeout 1800 bash tools/v54_med.sh "v55#$tag" 2>&1 | grep -E "RES|FEITO" | tail -8
  echo "@@@ $tag done $(date +%T)"
}

# rodada 1 e 2: Boxer (o personagem da ROM entregue) candidato x controle
for r in 1 2; do
  run $CAND 10 v90b10r$r
  run $CTRL 10 v89x10r$r
done
# confirmacao 1000=41 por personagem (candidato) + controle em Ryu e Cammy
for c in 0 3 4 6 12; do
  run $CAND $c v90bc${c}r1
done
for c in 0 12; do
  run $CTRL $c v89xc${c}r1
done
echo MEDBATCH_FIM $(date +%T)
