#!/bin/bash
# tools/v94_diag.sh <DIAG> <saida>
#   Reabre as ablacoes da chave com os knobs V92/V93/V94 zerados, para medir no
#   cinto CORRIDO (tag por fase -- tools/v93_med.sh).  Motivo: as ablações da
#   sessao anterior (e a "curva de custo" desta) foram medidas com tag herdada e
#   cairam quando a tag foi isolada por fase.
#
#   Semantica dos bits (tools/v37_boxes.inc):
#     1  roda o laco de copia SEM escrever nada   (isola as ESCRITAS)
#     2  pula .v86_key + os sete cmp.l            (isola a CHAVE)
#     4  só o add.l do delta sai                  (isola a translacao)
#     8  pula a conferencia dos ids               (dentro da chave)
#     16 pula os quatro porteiros                 (dentro da chave)
#     32 pula a conta do delta e as 4 conferencias de bbox
#     63 tudo desligado = piso do modulo
#   DIAG=0 tem de montar 063E2518 (gate).
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
DIAG=${1:-0}
OUT=${2:-/tmp/chip_v94_d$DIAG.bin}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
          grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-f]|$)" "$BK" \
            || { echo "ERRO sed $1=$2"; exit 9; }; }
python3 tools/v92_patch.py >/dev/null 2>&1
python3 tools/v93_patch.py >/dev/null 2>&1
python3 tools/v94_patch.py >/dev/null 2>&1 || true
grep -q GH_V94_SLIM "$BK" || { echo "ERRO: patch V94 ausente"; exit 9; }
for s in GH_V92_MEMO GH_V92_HIT GH_V92_RAW GH_V93_FORCE GH_V93_HALFSH GH_V93_OFF GH_V94_SLIM GH_V94_ZD; do setsed "$s" 0; done
bash tools/v91_build.sh "$OUT" 0 "$DIAG" 0 104 1 9 >/tmp/v94_diag_$DIAG.log 2>&1 \
  || { echo "build falhou (DIAG=$DIAG)"; tail -12 /tmp/v94_diag_$DIAG.log; exit 7; }
C=$(crc "$OUT")
if [ "$DIAG" = 0 ]; then
  [ "$C" = "063E2518" ] && echo "GATE DIAG=0 CRC=$C OK" || { echo "GATE REPROVADO CRC=$C"; exit 8; }
fi
echo "DIAG=$DIAG CRC=$C saida=$OUT"
