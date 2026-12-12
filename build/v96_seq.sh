#!/bin/bash
# tools/v96_seq.sh <fase> <chip> <lbl> [<chip> <lbl> ...]
# Igual ao v94_dump.sh mas NAO mata o mame dos outros (roda junto com medições) e
# imprime o hash POR QUADRO (V86_SEQ=1) para diff quadro a quadro:
#   V86S <fase> f=<n> h=<hash> nzB=<registros nao-zero>
# Uso: bash tools/v96_seq.sh 0100 /tmp/chk_def.bin def /tmp/chip_v96_zd2b.bin zd2
set -u
A=/home/ubuntu/work/ssf2x_analysis
cd "$A" || exit 2
[ $# -ge 3 ] || { echo "uso: v96_seq.sh <fase> <chip> <lbl> [...]"; exit 2; }
FASE=$1; shift
ID="sq$(date +%s)"
OUT=/tmp/v96_seq.log
exec > "$OUT" 2>&1
echo "fase=$FASE id=$ID"
while [ $# -ge 2 ]; do
  chip=$1; lbl=$2; shift 2
  tag="v55#i${ID}_${lbl}_${FASE}"
  log="$A/reversal_impl/qa/v37/v55_i${ID}_${lbl}_${FASE}.log"
  V86_DUMP=1 V86_SEQ=1 V86_STATS=1 V96_STATS=1 V100_STATS=${V100_STATS:-0} V51_CHIP="$chip" V51_CHAR=10 \
    V54_FASES="$FASE" timeout 900 bash tools/v54_med.sh "$tag" >/dev/null 2>&1
  echo "== $lbl  ($chip) log=$log"
  grep -h -E "V86HASH|V86NZ|V86ACC|V96ST| RES " "$log" 2>/dev/null | sed 's/^[^ ]* //'
  grep -h "V86S " "$log" 2>/dev/null | sed "s/^[^ ]* //" | awk '{print $4, $5}' \
    > "/tmp/v96_seq_${lbl}.txt"
  echo "   linhas_por_quadro=$(wc -l < /tmp/v96_seq_${lbl}.txt)"
done
echo "TERMINEI"
