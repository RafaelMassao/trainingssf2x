#!/bin/bash
# tools/v90b_med_batch.sh — MED emparelhada do gate da V90b.
#   candidato = /tmp/chip_v90b.bin (6F04A141)
#   controle  = /tmp/chip_v89c.bin (04208527, a ROM entregue)
# Cada linha roda candidato e controle AO MESMO TEMPO (mesma janela de fato),
# com a sonda calibrada (duracao do pulo do P1 em quadros emulados), 600
# quadros por fase, fases 0000/1000/0100/1100 e o personagem em V51_CHAR.
# NUNCA sobrepor com foto (Xvfb :83) nem com bateria: huofs + medicao = hang.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CAND=/tmp/chip_v90b.bin
CTRL=/tmp/chip_v89c.bin
cd "$A" || exit 2
FASES="0000,1000,0100,1100"

run(){ local chip=$1 char=$2 tag=$3
  echo "@@@ $tag chip=$(basename $chip) char=$char $(date +%T)"
  V51_CHIP=$chip V51_CHAR=$char V54_FASES="$FASES" \
    timeout 1700 bash tools/v54_med.sh "v55#$tag" 2>&1 | grep -E "RES|FEITO|V51MED" | tail -10
  echo "@@@ $tag done $(date +%T)"
}

# Boxer (o personagem da ROM entregue): 2 rodadas
for r in 1 2; do
  run $CAND 10 v90b10r$r > "/tmp/med_v90b10r$r.log" 2>&1 &
  run $CTRL 10 v89x10r$r > "/tmp/med_v89x10r$r.log" 2>&1 &
  wait
done
# um personagem por linha, candidato e controle juntos
for c in 0 3 4 6 12; do
  run $CAND $c v90bc${c} > "/tmp/med_v90bc${c}.log" 2>&1 &
  run $CTRL $c v89xc${c} > "/tmp/med_v89xc${c}.log" 2>&1 &
  wait
done
echo MEDBATCH_FIM $(date +%T)
