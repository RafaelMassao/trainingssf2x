#!/bin/bash
# tools/v97_build.sh <saida> [FMISS] [PALDIV] [KEY] [SPIN]
#   Build das sondas V97 (bypass honesto do cache).  Com FMISS=0 PALDIV=0 KEY=0
#   tem de montar 063E2518 (gate).  docs/V94_ESTADO_SESSAO.md (secao V96/V97).
#   KEY=1 = chave crua v2 (.v88_ck); nesse modo o cabecalho vira 68 B e o NREC
#   cai para 100 (regra do v91_build.sh) para nao pisar GH_V87_R3.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
OUT=${1:-/tmp/chip_v97.bin}
FMISS=${2:-0}
PALDIV=${3:-0}
KEY=${4:-0}
SPIN=${5:-${V94_SPIN:-0}}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-f]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
setzero(){ for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF \
                        GH_V94_SLIM GH_V94_ZD GH_V95_PALDIV GH_V96_ZD2 GH_V97_FMISS; do setsed "$s" 0; done; }
python3 tools/v92_patch.py >/dev/null 2>&1
python3 tools/v93_patch.py >/dev/null 2>&1
python3 tools/v94_patch.py >/dev/null 2>&1 || true
python3 tools/v95_patch.py >/dev/null 2>&1 || true
python3 tools/v96_patch.py >/dev/null 2>&1 || true
python3 tools/v97_patch.py >/dev/null 2>&1 || true
grep -q GH_V97_FMISS "$BK" || { echo "ERRO: patch V97 nao aplicado"; exit 9; }
setzero
NREC=104
[ "$KEY" != "0" ] && NREC=100
bash tools/v91_build.sh /tmp/chip_v97_gate.bin 0 0 "$SPIN" "$NREC" 1 9 >/tmp/v97_gate.log 2>&1
G=$(crc /tmp/chip_v97_gate.bin)
if [ "$KEY" = "0" ]; then
  echo "GATE zero CRC=$G (esperado 063E2518)"
  [ "$G" = "063E2518" ] || { echo ">>> GATE REPROVADO <<<"; tail -25 /tmp/v97_gate.log; setzero; exit 8; }
else
  echo "GATE pulado (KEY=$KEY, NREC=$NREC, CRC gate=$G)"
fi
setzero
[ "$FMISS" != "0" ] && setsed GH_V97_FMISS "$FMISS"
[ "$PALDIV" != "0" ] && setsed GH_V95_PALDIV "$PALDIV"
bash tools/v91_build.sh "$OUT" "$KEY" 0 "$SPIN" "$NREC" 1 9 >/tmp/v97_build.log 2>&1 || { tail -25 /tmp/v97_build.log; setzero; exit 7; }
setzero
echo "V97 FMISS=$FMISS PALDIV=$PALDIV KEY=$KEY SPIN=$SPIN CRC=$(crc "$OUT") saida=$OUT"
