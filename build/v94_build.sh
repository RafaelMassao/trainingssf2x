#!/bin/bash
# tools/v94_build.sh <saida> [SLIM] [ZD] [SPIN]
#   Build das sondas V94 (copia magra / delta zero).  Com SLIM=0 ZD=0 tem de
#   montar 063E2518 (gate).  SPIN via V94_SPIN para a régua de ciclos.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v94.bin}
SLIM=${2:-1}
ZD=${3:-0}
SPIN=${4:-${V94_SPIN:-0}}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-f]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF GH_V94_SLIM GH_V94_ZD; do setsed "$s" 0; done; }
python3 tools/v92_patch.py >/dev/null 2>&1
python3 tools/v93_patch.py >/dev/null 2>&1
python3 tools/v94_patch.py >/dev/null 2>&1 || true
grep -q GH_V94_SLIM "$BK" || { echo "ERRO: patch V94 nao aplicado"; exit 9; }
# gate: tudo zero
setzero
bash tools/v91_build.sh /tmp/chip_v94_gate.bin 0 0 "$SPIN" 104 1 9 >/tmp/v94_gate.log 2>&1
G=$(crc /tmp/chip_v94_gate.bin)
echo "GATE zero CRC=$G (esperado 063E2518)"
[ "$G" = "063E2518" ] || { echo ">>> GATE REPROVADO <<<"; tail -20 /tmp/v94_gate.log; exit 8; }
# variante pedida
setzero
[ "$SLIM" = "1" ] && setsed GH_V94_SLIM 1
[ "$ZD" = "1" ] && setsed GH_V94_ZD 1
bash tools/v91_build.sh "$OUT" 0 0 "$SPIN" 104 1 9 >/tmp/v94_build.log 2>&1 || { tail -25 /tmp/v94_build.log; setzero; exit 7; }
setzero
echo "V94 SLIM=$SLIM ZD=$ZD SPIN=$SPIN CRC=$(crc "$OUT") saida=$OUT"
