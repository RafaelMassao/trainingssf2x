#!/bin/bash
# tools/v40_build.sh <MIR> <nome-saida> [BLK] [PG] [ODD]
# Monta uma variante do modulo das caixas (espelho de banco) SEM deixar a
# entrega V39 alterada: faz o build, copia a ROM10 gerada e devolve o
# diretorio de entrega para o backup /tmp/delivery_v39_backup.
set -e
MIR=$1; OUT=$2; BLK=${3:-}; PG=${4:-}; OD=${5:-}; LN=${6:-}
cd /home/ubuntu/work/ssf2x_analysis
cp tools/v37_boxes.inc /tmp/v37_boxes.keep.inc
cp tools/v21_hud_stun.inc /tmp/v21_hud.keep.inc
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_MIR,[[:space:]]+)[0-9]+/\1$MIR/" tools/v37_boxes.inc
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_MIR,[[:space:]]+)[0-9]+/\1$MIR/" tools/v21_hud_stun.inc
grep -n "GH_V40_MIR," tools/v37_boxes.inc | head -2
if ! grep -q "^        .equ    GH_V40_MIR,     $MIR$" tools/v37_boxes.inc; then echo "ERRO: sed nao aplicou MIR=$MIR"; exit 9; fi
if [ -n "$BLK" ]; then
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_BLK,[[:space:]]+)[0-9]+/\1$BLK/" tools/v37_boxes.inc
if ! grep -q "GH_V40_BLK,     $BLK" tools/v37_boxes.inc; then echo "ERRO: sed nao aplicou BLK=$BLK"; exit 8; fi
grep -n "GH_V40_BLK," tools/v37_boxes.inc | head -3
fi
if [ -n "$PG" ]; then
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_PG,[[:space:]]+)[0-9]+/\1$PG/" tools/v21_hud_stun.inc
if ! grep -q "GH_V40_PG,      $PG" tools/v21_hud_stun.inc; then echo "ERRO: sed nao aplicou PG=$PG"; exit 7; fi
grep -n "GH_V40_PG," tools/v21_hud_stun.inc | head -3
fi
if [ -n "$OD" ]; then
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_ODD,[[:space:]]+)[0-9]+/\1$OD/" tools/v37_boxes.inc
if ! grep -q "GH_V40_ODD,     $OD" tools/v37_boxes.inc; then echo "ERRO: sed nao aplicou OD=$OD"; exit 6; fi
grep -n "GH_V40_ODD," tools/v37_boxes.inc | head -2
fi
if [ -n "$LN" ]; then
sed -Ei "s/^([[:space:]]*\.equ[[:space:]]+GH_V40_LEAN,[[:space:]]+)[0-9]+/\1$LN/" tools/v37_boxes.inc
if ! grep -Eq "GH_V40_LEAN,[[:space:]]+$LN" tools/v37_boxes.inc; then echo "ERRO: sed nao aplicou LN=$LN"; exit 5; fi
grep -n "GH_V40_LEAN," tools/v37_boxes.inc | head -2
fi
cat /tmp/stub.txt tools/v37_boxes.inc > /tmp/v38solo.s
m68k-linux-gnu-as -m68000 -o /tmp/v38solo.o /tmp/v38solo.s
python3 tools/build_training_avalaunch_v11_catalog.py | tail -6
cp delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10 "$OUT"
cp -a /tmp/delivery_v39_backup/. delivery/avalaunch_v11_reversal_pilot/
cp /tmp/v37_boxes.keep.inc tools/v37_boxes.inc
cp /tmp/v21_hud.keep.inc tools/v21_hud_stun.inc
md5sum "$OUT" delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10
