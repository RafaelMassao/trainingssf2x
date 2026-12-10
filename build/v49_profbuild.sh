#!/bin/bash
# V49: build de DIAGNOSTICO so (nao e entrega): liga GH_V40_PROF para contar
# quantas vezes por quadro a rotina das caixas roda.  Se for 2 com HUD ligado,
# o "custo 11 = 4 + 6 + mais 1" tem explicacao e e ganho facil.
set -e
cd /home/ubuntu/work/ssf2x_analysis
cp tools/v37_boxes.inc /tmp/v37_boxes.keep2.inc
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_PROF,[[:space:]]+)0/\11/" tools/v37_boxes.inc
if ! grep -Eq "GH_V40_PROF,[[:space:]]+1" tools/v37_boxes.inc; then echo "ERRO: PROF nao aplicou"; exit 9; fi
python3 tools/build_training_avalaunch_v11_catalog.py | tail -4
cp delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10 /tmp/chip_v49prof.bin
cp /tmp/v37_boxes.keep2.inc tools/v37_boxes.inc
cp -a /tmp/delivery_v39_backup/. delivery/avalaunch_v11_reversal_pilot/
echo -n "chip_v49prof CRC32="; crc32 /tmp/chip_v49prof.bin
