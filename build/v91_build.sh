#!/bin/bash
# tools/v91_build.sh <saida> [KEY] [DIAG] [SPIN] [NREC] [CACHE] [LN]
#   LN (7o argumento) = glifos por rotulo de rotulo no painel: 8 = V90
#   reproduzivel, 9 ou 10 = nomes inteiros (missao 2).
#   Build da familia V91: mesmo caminho da entrega V90 (GH_V87_HUD=1,
#   GH_V90_CHAR=1) com os knobs do cache de pose aplicados por sed ANTES do
#   build e devolvidos no fim.
#
#   Diferenca para tools/v88_diag.sh: o v88_diag usa GH_V87_CHAR=1 (o painel
#   generico velho da V87/V88, que varre a fila inteira).  Aqui usamos
#   GH_V90_CHAR=1, exatamente o caminho do chip entregue (6F04A141), para que a
#   MEDida da chave seja comparavel com a entrega.
#
#   NREC default 100: com GH_V88_KEY=1 o cabecalho pasa de 48 para 68 bytes e
#   BLK = 68 + 104*8 = 900 => o bloco do P2 terminaria em 0xFF7808, ONDE MORA
#   GH_V87_R3 (0xFF7800..0xFF78DF), a janela dos numeros do painel.  Com 100 o
#   bloco do P2 fecha em 0xFF77C8.  Documentado em docs/V91_CAIXAS_ZERO.md.
#
#   QUAL COMBINACAO E A ENTREGA (grade medida em 2026-12-10, KEY=0 DIAG=0 SPIN=0
#   CACHE=1 sempre):
#     nrec=104 ln=8  -> 6F04A141  (V90)
#     nrec=104 ln=9  -> 063E2518  (V91, a ROM recomendada)
#     nrec=104 ln=10 -> E8F6A266
#     nrec=100 ln=8  -> AAAEA508   (o default antigo: NAO era a entrega)
#   Os defaults abaixo foram entao corrigidos para 104/9: `bash
#   tools/v91_build.sh <saida>` reproduce 063E2518 byte a byte.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
HK=$A/tools/v87_hud_zero.inc
OUT=${1:-/tmp/chip_v91.bin}
KEY=${2:-0}
DIAG=${3:-0}
SPIN=${4:-0}
NREC=${5:-104}
CACHE=${6:-1}
LN=${7:-${LN:-9}}
cd "$A" || exit 2
cp "$BK" /tmp/v91_pristine.inc
cp "$HK" /tmp/v91_pristine_hud.inc
restaura(){ cp /tmp/v91_pristine.inc "$BK"; cp /tmp/v91_pristine_hud.inc "$HK"; }
trap restaura EXIT INT TERM
knob(){ local k=$1 v=$2
  sed -Ei "s/(\.equ[[:space:]]+$k,[[:space:]]+)[0-9]+/\1$v/" "$BK"
  grep -Eq "\.equ[[:space:]]+$k,[[:space:]]+$v([[:space:]]|[^0-9]|$)" "$BK" \
    || { echo "ERRO: sed nao aplicou $k=$v"; exit 9; }
}
knob_hud(){ local k=$1 v=$2
  sed -Ei "s/(\.equ[[:space:]]+$k,[[:space:]]+)[0-9]+/\1$v/" "$HK"
  grep -Eq "\.equ[[:space:]]+$k,[[:space:]]+$v([[:space:]]|[^0-9]|$)" "$HK" \
    || { echo "ERRO: sed nao aplicou $k=$v em v87_hud_zero.inc"; exit 9; }
}
knob GH_V86_CACHE "$CACHE"
knob GH_V86_NREC  "$NREC"
knob GH_V88_DIAG "$DIAG"
knob GH_V88_SPIN "$SPIN"
knob GH_V88_KEY "$KEY"
knob_hud GH_V91_LN "$LN"
GH_V87_HUD=1 GH_V90_CHAR=1 bash tools/v49_build.sh 0 "$OUT" 1 1 0 > /tmp/v91_build.log 2>&1 || {
  echo "ERRO: build falhou"; tail -20 /tmp/v91_build.log; exit 8; }
echo -n "v91 key=$KEY diag=$DIAG spin=$SPIN nrec=$NREC cache=$CACHE ln=$LN saida=$OUT CRC="
python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$OUT"
