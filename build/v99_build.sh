#!/bin/bash
# tools/v99_build.sh <saida> [INLINE] [PALDIV] [SPIN] [SKIP]
#   Sonda V99: chave fusa da no caminho do acerto. INLINE liga GH_V99_INLINE e
#   GH_V92_RAW juntos (o packing do inline e o do ramo RAW).  Com INLINE=0
#   PALDIV=0 tem de montar 063E2518 (gate).
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v99.bin}
INLINE=${2:-0}
PALDIV=${3:-0}
SPIN=${4:-${V94_SPIN:-0}}
SKIP=${5:-0}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-fA]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF \
                        GH_V94_SLIM GH_V94_ZD GH_V95_PALDIV GH_V96_ZD2 GH_V97_FMISS \
                        GH_V98_UNRL GH_V99_INLINE GH_V99_SKIP GH_V100_P GH_V100_PROBE GH_V100_SK234; do setsed "$s" 0; done; }
for p in 92 93 94 95 96 97 98 99; do python3 tools/v${p}_patch.py >/dev/null 2>&1 || true; done
python3 tools/v99_skip_patch.py >/dev/null 2>&1 || true
grep -q GH_V99_INLINE "$BK" || { echo "ERRO: patch V99 nao aplicado"; exit 9; }
setzero
bash tools/v91_build.sh /tmp/chip_v99_gate.bin 0 0 "$SPIN" 104 1 9 >/tmp/v99_gate.log 2>&1
G=$(crc /tmp/chip_v99_gate.bin)
echo "GATE zero CRC=$G (esperado 063E2518)"
[ "$G" = "063E2518" ] || { echo ">>> GATE REPROVADO <<<"; tail -25 /tmp/v99_gate.log; setzero; exit 8; }
setzero
if [ "$INLINE" != "0" ]; then setsed GH_V99_INLINE 1; setsed GH_V92_RAW 1; fi
[ "$SKIP" != "0" ] && setsed GH_V99_SKIP "$SKIP"
[ "$PALDIV" != "0" ] && setsed GH_V95_PALDIV "$PALDIV"
bash tools/v91_build.sh "$OUT" 0 0 "$SPIN" 104 1 9 >/tmp/v99_build.log 2>&1 || { tail -25 /tmp/v99_build.log; setzero; exit 7; }
setzero
echo "V99 INLINE=$INLINE PALDIV=$PALDIV SPIN=$SPIN SKIP=$SKIP CRC=$(crc "$OUT") saida=$OUT"
