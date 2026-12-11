#!/bin/bash
# tools/v93_build.sh <force> <saida> [halfsh] [never] [off]
#   Builds das SONDA V93 (atribuicao do quadro da fase 0100).  Mesmos argumentos
#   do chip entregue (NREC=104, LN=9) e gate obrigatorio: com todos os knobs em
#   0 o chip tem de reproduzir 063E2518 byte a byte.
#     force  = conferencia da chave nunca manda refazer
#     halfsh = emite 2^-n dos registros do bloco
#     never  = nenhum dos cinco caminhos de miss refaz
#     off    = registros vao para fora da tela (existem na lista, nao aparecem)
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
FORCE=${1:-0}
OUT=${2:-/tmp/chip_v93.bin}
HALFSH=${3:-0}
NEVER=${4:-0}
OFF=${5:-0}
V91_ARGS="0 0 ${V93_SPIN:-0} 104 1 9"
cd "$A" || exit 2
python3 tools/v92_patch.py >/dev/null || exit 9   # knobs inertes, mesma base
python3 tools/v93_patch.py || exit 9
setsed(){
  sed -Ei "s/(\.equ[[:space:]]+$1,[[:space:]]+)[0-9]+/\1$2/" "$BK"
  grep -Eq "\.equ[[:space:]]+$1,[[:space:]]+$2([^0-9]|$)" "$BK" \
    || { echo "ERRO sed $1=$2"; exit 9; }
}
zero(){ setsed GH_V92_MEMO 0; setsed GH_V92_HIT 0; setsed GH_V92_RAW 0
        setsed GH_V93_OFF 0; }
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
zero
bash tools/v91_build.sh /tmp/chip_v93_g0.bin $V91_ARGS > /tmp/v93_g0.log 2>&1
G=$(crc /tmp/chip_v93_g0.bin)
echo "GATE knobs=0 CRC=$G  (esperado 063E2518)"
[ "$G" = "063E2518" ] || echo ">>> GATE REPROVADO: o patch nao e inerte, nao medir <<<"
setsed GH_V93_FORCE "$FORCE"; setsed GH_V93_HALFSH "$HALFSH"
bash tools/v91_build.sh "$OUT" $V91_ARGS > /tmp/v93_build.log 2>&1
R=$?
zero
echo "FORCE=$FORCE HALFSH=$HALFSH NEVER=$NEVER OFF=$OFF CRC=$(crc "$OUT") RC=$R  saida=$OUT"
