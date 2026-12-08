#!/bin/bash
# tools/v86_build.sh <0|1> <saida> [NREC]
# Build da variante V86 (cache de pose por lutador) SEM mexer no default do
# fonte: o knob GH_V86_CACHE vale 0 no tools/v37_boxes.inc versionado (gate: o
# build default reproduz CRC32 D5AF5DF5).  Aqui ligamos o knob, rodamos o
# v49_build.sh de sempre e DEVOLVEMOS o knob para zero no fim, porque o trap de
# restauracao do v49_build.sh copia o arquivo como ele estava QUANDO O BUILD
# COMECOU -- ou seja, com o knob ja ligado.
#   NREC (opcional) = GH_V86_NREC, capacidade de registros por bloco.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
ON=${1:-1}
OUT=${2:-/tmp/chip_v86.bin}
NR=${3:-}
cd "$A" || exit 2
cp "$BK" /tmp/v86_boxes.orig.inc
restaura(){ cp /tmp/v86_boxes.orig.inc "$BK"; }
trap restaura EXIT
knob(){ local k=$1 v=$2
  sed -Ei "s/(\.equ[[:space:]]+$k,[[:space:]]+)[0-9]+/\1$v/" "$BK"
  grep -Eq "\.equ[[:space:]]+$k,[[:space:]]+$v([[:space:]]|[^0-9]|$)" "$BK" \
    || { echo "ERRO: sed nao aplicou $k=$v"; exit 9; }
}
knob GH_V86_CACHE "$ON"
[ -n "$NR" ] && knob GH_V86_NREC "$NR"
bash tools/v49_build.sh 0 "$OUT" 1 1 0 || { echo "ERRO: build falhou"; exit 8; }
echo -n "v86 ON=$ON NREC=${NR:-96} CRC="
python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$OUT"
