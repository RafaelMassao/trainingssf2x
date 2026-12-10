#!/bin/bash
# tools/v88_diag.sh <GH_V88_DIAG> <GH_V88_SPIN> <saida> [hud]
# Monta o chip COMBINADO (cache de pose V86 + HUD por bloco V87) com os knobs de
# atribuicao da V88 aplicados por sed ANTES do build.  O arquivo volta ao
# pristine no EXIT: o trap do v49_build.sh restaura a copia que ele viu na
# entrada (que ja tem os knobs), por isso o backup tem de ser deste lado.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
D=${1:-0}
S=${2:-0}
OUT=${3:-/tmp/chip_v88_diag.bin}
HUD=${4:-1}
KEY=${5:-0}
cd "$A" || exit 2
cp "$BK" /tmp/v88_pristine.inc
restaura(){ cp /tmp/v88_pristine.inc "$BK"; }
trap restaura EXIT
knob(){ local k=$1 v=$2
  sed -Ei "s/(\.equ[[:space:]]+$k,[[:space:]]+)[0-9]+/\1$v/" "$BK"
  grep -Eq "\.equ[[:space:]]+$k,[[:space:]]+$v([[:space:]]|[^0-9]|$)" "$BK" \
    || { echo "ERRO: sed nao aplicou $k=$v"; exit 9; }
}
knob GH_V86_CACHE 1
knob GH_V88_DIAG "$D"
knob GH_V88_SPIN "$S"
knob GH_V88_KEY "$KEY"
GH_V87_HUD=$HUD GH_V87_CHAR=1 bash tools/v49_build.sh 0 "$OUT" 1 1 0 || {
  echo "ERRO: build falhou"; exit 8; }
echo -n "diag=$D spin=$S hud=$HUD key=$KEY CRC="
python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$OUT"
