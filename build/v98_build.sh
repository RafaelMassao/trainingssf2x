#!/bin/bash
# tools/v98_build.sh <saida> [UNRL] [RAW] [PALDIV] [SPIN]
#   Build das sondas V98 (acerto magro: packing cru GH_V92_RAW + conferencia
#   destacada GH_V98_UNRL).  Com UNRL=0 RAW=0 PALDIV=0 tem de montar 063E2518.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v98.bin}
UNRL=${2:-0}
RAW=${3:-0}
PALDIV=${4:-0}
SPIN=${5:-${V94_SPIN:-0}}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-f]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF \
                        GH_V94_SLIM GH_V94_ZD GH_V95_PALDIV GH_V96_ZD2 GH_V97_FMISS GH_V98_UNRL; do setsed "$s" 0; done; }
for p in 92 93 94 95 96 97 98; do python3 tools/v${p}_patch.py >/dev/null 2>&1 || true; done
grep -q GH_V98_UNRL "$BK" || { echo "ERRO: patch V98 nao aplicado"; exit 9; }
setzero
bash tools/v91_build.sh /tmp/chip_v98_gate.bin 0 0 "$SPIN" 104 1 9 >/tmp/v98_gate.log 2>&1
G=$(crc /tmp/chip_v98_gate.bin)
echo "GATE zero CRC=$G (esperado 063E2518)"
[ "$G" = "063E2518" ] || { echo ">>> GATE REPROVADO <<<"; tail -25 /tmp/v98_gate.log; setzero; exit 8; }
setzero
[ "$UNRL" != "0" ] && setsed GH_V98_UNRL "$UNRL"
[ "$RAW" != "0" ] && setsed GH_V92_RAW "$RAW"
[ "$PALDIV" != "0" ] && setsed GH_V95_PALDIV "$PALDIV"
bash tools/v91_build.sh "$OUT" 0 0 "$SPIN" 104 1 9 >/tmp/v98_build.log 2>&1 || { tail -25 /tmp/v98_build.log; setzero; exit 7; }
setzero
echo "V98 UNRL=$UNRL RAW=$RAW PALDIV=$PALDIV SPIN=$SPIN CRC=$(crc "$OUT") saida=$OUT"
