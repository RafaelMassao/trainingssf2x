#!/bin/bash
# tools/v92_build.sh <memo> <saida> [hit]
#   Aplica o patch V92 (idempotente), builda com os knobs no caminho da entrega
#   V91 e DEVOLVE os dois para 0 no fim, para o fonte continuar gerando a V91.
#
#   Gate obrigatorio antes de medir qualquer coisa: MEMO=0 HIT=0 tem de dar
#   063E2518 (o chip entregue).  Se der outro CRC, o patch nao e inerte.
#
#   ATENCAO (medido em 2026-12-10, grade 96/100/104 x LN 8/9/10): o chip
#   entregue 063E2518 e NREC=104 com LN=9, NAO o default que estava escrito:
#     nrec=104 ln=8  -> 6F04A141 (V90)
#     nrec=104 ln=9  -> 063E2518 (V91, a entrega)
#     nrec=104 ln=10 -> E8F6A266
#     nrec=100 ln=8  -> AAAEA508
#   Os defaults do tools/v91_build.sh ja foram corrigidos para 104/9; os
#   argumentos continuam explicitos aqui para o script ficar autoexplicativo.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
MEMO=${1:-1}
OUT=${2:-/tmp/chip_v92.bin}
HIT=${3:-0}
RAW=${4:-0}
V91_ARGS="0 0 0 104 1 9"
cd "$A" || exit 2
python3 tools/v92_patch.py || exit 9
setsed(){ # <simbolo> <valor>
  sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
  grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9]|$)" "$BK" \
    || { echo "ERRO sed $1=$2"; exit 9; }
}
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed GH_V92_MEMO 0; setsed GH_V92_HIT 0; setsed GH_V92_RAW 0
bash tools/v91_build.sh /tmp/chip_v92_g0.bin $V91_ARGS > /tmp/v92_g0.log 2>&1
G=$(crc /tmp/chip_v92_g0.bin)
echo "GATE MEMO=0 HIT=0 CRC=$G  (esperado 063E2518)"
[ "$G" = "063E2518" ] || echo ">>> GATE REPROVADO: o patch nao e inerte, nao medir <<<"
setsed GH_V92_MEMO "$MEMO"; setsed GH_V92_HIT "$HIT"; setsed GH_V92_RAW "$RAW"
bash tools/v91_build.sh "$OUT" $V91_ARGS > /tmp/v92_build.log 2>&1
R=$?
setsed GH_V92_MEMO 0; setsed GH_V92_HIT 0; setsed GH_V92_RAW 0
echo "MEMO=$MEMO HIT=$HIT CRC=$(crc "$OUT") RC=$R  saida=$OUT"
