#!/bin/bash
# tools/v96_build.sh <saida> [ZD2] [PALDIV] [SLIM] [SPIN]
#   Build das sondas V96 ("nao escrever" com prova de destino).  Com ZD2=0 tem de
#   montar 063E2518 (gate).  docs/V96_ZD_HONESTO.md.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v96.bin}
ZD2=${2:-0}
PALDIV=${3:-0}
SLIM=${4:-0}
SPIN=${5:-${V94_SPIN:-0}}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-f]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF \
                        GH_V94_SLIM GH_V94_ZD GH_V95_PALDIV GH_V96_ZD2; do setsed "$s" 0; done; }
python3 tools/v92_patch.py >/dev/null 2>&1
python3 tools/v93_patch.py >/dev/null 2>&1
python3 tools/v94_patch.py >/dev/null 2>&1 || true
python3 tools/v95_patch.py >/dev/null 2>&1 || true
python3 tools/v96_patch.py >/dev/null 2>&1 || true
grep -q GH_V96_ZD2 "$BK" || { echo "ERRO: patch V96 nao aplicado"; exit 9; }
setzero
bash tools/v91_build.sh /tmp/chip_v96_gate.bin 0 0 "$SPIN" 104 1 9 >/tmp/v96_gate.log 2>&1
G=$(crc /tmp/chip_v96_gate.bin)
echo "GATE zero CRC=$G (esperado 063E2518)"
[ "$G" = "063E2518" ] || { echo ">>> GATE REPROVADO <<<"; tail -25 /tmp/v96_gate.log; setzero; exit 8; }
setzero
[ "$ZD2" = "1" ] && setsed GH_V96_ZD2 1
[ "$SLIM" = "1" ] && setsed GH_V94_SLIM 1
[ "$PALDIV" != "0" ] && setsed GH_V95_PALDIV "$PALDIV"
bash tools/v91_build.sh "$OUT" 0 0 "$SPIN" 104 1 9 >/tmp/v96_build.log 2>&1 || { tail -25 /tmp/v96_build.log; setzero; exit 7; }
setzero
echo "V96 ZD2=$ZD2 PALDIV=$PALDIV SLIM=$SLIM SPIN=$SPIN CRC=$(crc "$OUT") saida=$OUT"
