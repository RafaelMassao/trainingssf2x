#!/bin/bash
# tools/v93_base.sh <indice> <saida> [nrec]
#   Build com o pool baixo das CAIXAS descolado para outro registro da fila de
#   objetos, medindo a tese "o que custa e o COMPRIMENTO da varredura da fila
#   (ate o ultimo registro escrito), nao o nosso codigo".
#
#   Mapa medido (docs em tools/v37_boxes.inc:330): o jogo usa ate o registro 620
#   e o painel ate 733; 734..1023 estao sempre livres.  A entrega V91 escreve as
#   caixas em 800..879, ou seja, deixa um vao de 67 registros vazios (734..800)
#   entre o fim do painel e o começo das caixas -- e a fila passa a varrer ate
#   879.  Com 736 o vao some quando o painel esta ligado.
#
#   Gate: indice 800 tem de montar 063E2518.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
IDX=${1:-736}
OUT=${2:-/tmp/chip_v93_base.bin}
NREC=${3:-224}
cd "$A" || exit 2
python3 tools/v92_patch.py >/dev/null || exit 9
python3 tools/v93_patch.py >/dev/null || exit 9
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
setlow(){ # <simbolo> <valor>
  sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)0x[0-9a-fA-F]+/\1$2/" "$BK"
  grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9a-fA-F]|$)" "$BK" \
    || { echo "ERRO sed $1=$2"; exit 9; }
}
A_BASE=$(printf '0x%08x' $((0x700000 + IDX*8)))
B_BASE=$(printf '0x%08x' $((0x708000 + IDX*8)))
setlow GH_V38_LOW 0x00701900; setlow GH_V38_LOWB 0x00709900
setsed(){ sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"; }
setsed GH_V92_MEMO 0; setsed GH_V92_HIT 0; setsed GH_V92_RAW 0
setsed GH_V93_FORCE 0; setsed GH_V93_HALFSH 0; setsed GH_V93_OFF 0
bash tools/v91_build.sh /tmp/chip_v93_b800.bin 0 0 0 104 1 9 >/tmp/v93_b800.log 2>&1
G=$(crc /tmp/chip_v93_b800.bin)
echo "GATE base=800 CRC=$G  (esperado 063E2518)"
[ "$G" = "063E2518" ] || echo ">>> GATE REPROVADO: base 800 nao reproduz a entrega <<<"
setlow GH_V38_LOW "$A_BASE"; setlow GH_V38_LOWB "$B_BASE"
setsed GH_V38_LOWN "$NREC"
bash tools/v91_build.sh "$OUT" 0 0 0 104 1 9 >/tmp/v93_base.log 2>&1
R=$?
setlow GH_V38_LOW 0x00701900; setlow GH_V38_LOWB 0x00709900; setsed GH_V38_LOWN 224
echo "BASE=$IDX ($A_BASE/$B_BASE) NREC=$NREC CRC=$(crc "$OUT") RC=$R saida=$OUT"
