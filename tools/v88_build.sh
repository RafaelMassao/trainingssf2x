#!/bin/bash
# tools/v88_build.sh <modo> <saida>
#   modo = gate     -> build default do fonte, ESPERA D5AF5DF5
#   modo = v86      -> so cache de pose nas caixas, ESPERA 255D11D3 (controle)
#   modo = v87      -> so HUD por bloco (knobs GH_V87_*), sem cache de pose
#   modo = combo    -> HUD por bloco + cache de pose das caixas (entrega V88)
#   modo = <extra>  -> combo com knobs extras no ENV
# Todo knob GH_V86_* e aplicado por sed no tools/v37_boxes.inc ANTES do build
# (o trap de restauracao do v49_build.sh copia o arquivo como ele estava quando
# o build comecou, entao o sed tem de viver num wrapper proprio -- e aqui).
set -u
A=/home/ubuntu/work/ssf2x_analysis
MODE=${1:-combo}
OUT=${2:-/tmp/chip_v88.bin}
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }

case "$MODE" in
  gate)  bash tools/v49_build.sh 0 "$OUT" 1 1 0; RC=$? ;;
  v86)   bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  v87)   GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v49_build.sh 0 "$OUT" 1 1 0; RC=$? ;;
  combo) GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  *)     GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v86_build.sh "${MODE}" "$OUT"; RC=$? ;;
esac
echo "MODO=$MODE SAIDA=$OUT RC=$RC CRC=$(crc "$OUT" 2>/dev/null)"
exit $RC
