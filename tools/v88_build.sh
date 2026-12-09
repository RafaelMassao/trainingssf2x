#!/bin/bash
# tools/v88_build.sh <modo> <saida>
#   modo = gate     -> build default do fonte, ESPERA D5AF5DF5
#   modo = v86      -> so cache de pose nas caixas, ESPERA 255D11D3 (controle)
#   modo = v87      -> so HUD por bloco (knobs GH_V87_*), sem cache de pose
#   modo = combo    -> HUD por bloco + cache de pose das caixas (entrega V88)
#   modo = <extra>  -> combo com knobs extras no ENV
#
# CONVENCAO V89: se o PRIMEIRO argumento for CAMINHO de saida (tem '/' ou
# termina em .bin), ele vira <saida> e o modo passa a ser `v89`, o default da
# entrega.  Assim `bash tools/v88_build.sh /tmp/chip_v89_base.bin` (sem knob
# exotico) reproduce o chip entregue.
#   modo = v89      -> entrega V89: painel PELO CAMINHO CERTO (V83/V86, sem
#                      GH_V87_HUD, que esta corrompendo o painel; ver
#                      docs/V89_HUD_REGRESSAO.md secao 6) + cache de pose.
#                      GH_V87_CHAR=0: sem painel para nao-Boxer (o caminho
#                      generico ainda desenha escalonado; ver secao 6.4).
#   modo = v90      -> entrega V90: painel por personagem para os 16 lutadores
#                      (GH_V90_CHAR=1: tabelas geradas por tools/v90_hud_chars.py,
#                      portao por faixa de id 0..15, laco de rotulos com as oito
#                      voltas certas, numero por familia armada no canal).

# Todo knob GH_V86_* e aplicado por sed no tools/v37_boxes.inc ANTES do build
# (o trap de restauracao do v49_build.sh copia o arquivo como ele estava quando
# o build comecou, entao o sed tem de viver num wrapper proprio -- e aqui).
set -u
A=/home/ubuntu/work/ssf2x_analysis
MODE=${1:-combo}
OUT=${2:-/tmp/chip_v88.bin}
case "$MODE" in
  */*|*.bin) OUT="$MODE"; MODE=v89 ;;
esac
cd "$A" || exit 2
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }

case "$MODE" in
  gate)  bash tools/v49_build.sh 0 "$OUT" 1 1 0; RC=$? ;;
  v86)   bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  v89)   GH_V87_HUD=1 GH_V87_CHAR=0 bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  v90)   GH_V87_HUD=1 GH_V90_CHAR=1 bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  v87)   GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v49_build.sh 0 "$OUT" 1 1 0; RC=$? ;;
  combo) GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v86_build.sh 1 "$OUT"; RC=$? ;;
  *)     GH_V87_HUD=1 GH_V87_CHAR=1 bash tools/v86_build.sh "${MODE}" "$OUT"; RC=$? ;;
esac
echo "MODO=$MODE SAIDA=$OUT RC=$RC CRC=$(crc "$OUT" 2>/dev/null)"
exit $RC
