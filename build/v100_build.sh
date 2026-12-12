#!/bin/bash
# tools/v100_build.sh <saida> [PROBE] [INLINE] [PALDIV] [SPIN] [P] [SK] [PS]
#   ABL=mascara LSB das passadas nao desenhadas (sonda de custo).
#   Sonda V100: composicao dos misses da chave (md/mfr/pp) no RAM buraco 77xx.
#   PROBE=1 escreve so quando o caminho da conferencia roda (INLINE=0 = ctrl).
#   Com PROBE=0 INLINE=0 tem de montar D4D106E5 (gate).
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v100.bin}
PROBE=${2:-1}
P=${6:-0}
SK=${7:-0}
PS=${8:-0}
ABL=${9:-0}
ZCP=${10:-0}
DEADK=${11:-0}
NOTAIL=${12:-0}
NOUM=${13:-0}
FAST=${14:-0}
INLINE=${3:-0}
PALDIV=${4:-0}
SPIN=${5:-${V94_SPIN:-0}}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-fA]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF \
                        GH_V94_SLIM GH_V94_ZD GH_V95_PALDIV GH_V96_ZD2 GH_V97_FMISS \
                        GH_V98_UNRL GH_V99_INLINE GH_V99_SKIP GH_V100_P GH_V100_PROBE GH_V100_SK234 GH_V100_PS GH_V100_ABL GH_V100_ZCP GH_V100_DEADK GH_V100_NOTAIL GH_V100_NOUM GH_V102_FAST; do setsed "$s" 0; done; }
for p in 92 93 94 95 96 97 98 99; do python3 tools/v${p}_patch.py >/dev/null 2>&1 || true; done
python3 tools/v99_skip_patch.py >/dev/null 2>&1 || true
python3 tools/v100_ps_patch.py >/dev/null || { echo "ERRO: ps_patch"; exit 9; }
grep -q GH_V100_PROBE "$BK" || { echo "ERRO: probe V100 nao aplicado"; exit 9; }
setzero
bash tools/v91_build.sh /tmp/chip_v100_gate.bin 0 0 "$SPIN" 104 1 9 >/tmp/v100_gate.log 2>&1
G=$(crc /tmp/chip_v100_gate.bin)
echo "GATE zero CRC=$G (esperado D4D106E5 = zero com sondas V100)"
[ "$G" = "D4D106E5" ] || { echo ">>> GATE REPROVADO <<<"; tail -25 /tmp/v100_gate.log; setzero; exit 8; }
setzero
[ "$PROBE" != "0" ] && setsed GH_V100_PROBE "$PROBE"
[ "$P" != "0" ] && setsed GH_V100_P "$P"
[ "$SK" != "0" ] && setsed GH_V100_SK234 "$SK"
[ "$PS" != "0" ] && setsed GH_V100_PS "$PS"
[ "$ABL" != "0" ] && setsed GH_V100_ABL "$ABL"
[ "$ZCP" != "0" ] && setsed GH_V100_ZCP "$ZCP"
[ "$DEADK" != "0" ] && setsed GH_V100_DEADK "$DEADK"
[ "$NOTAIL" != "0" ] && setsed GH_V100_NOTAIL "$NOTAIL"
[ "$NOUM" != "0" ] && setsed GH_V100_NOUM "$NOUM"
[ "$FAST" != "0" ] && setsed GH_V102_FAST "$FAST"
if [ "$INLINE" != "0" ]; then setsed GH_V99_INLINE 1; setsed GH_V92_RAW 1; fi
[ "$PALDIV" != "0" ] && setsed GH_V95_PALDIV "$PALDIV"
bash tools/v91_build.sh "$OUT" 0 0 "$SPIN" 104 1 9 >/tmp/v100_build.log 2>&1 || { tail -25 /tmp/v100_build.log; setzero; exit 7; }
setzero
echo "V100 FAST=$FAST NOUM=$NOUM NOTAIL=$NOTAIL DEADK=$DEADK ZCP=$ZCP ABL=$ABL PROBE=$PROBE P=$P SK=$SK PS=$PS INLINE=$INLINE PALDIV=$PALDIV SPIN=$SPIN CRC=$(crc "$OUT") saida=$OUT"
