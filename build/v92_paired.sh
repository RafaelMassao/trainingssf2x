#!/bin/bash
# tools/v92_paired.sh [controlado] [controle]
#   Medicao emparelhada do memo da chave (V92).  Duas rodadas, quatro fases,
#   Boxer (id 10), controle e candidato SEMPRE na mesma janela: o oraculo da
#   MED tem ruido de +-1, entao numero solto nao vale.
#   Meta: fase 0100 (so caixas) cair de 42 para 41 sem mexer em 0000/1000
#   (41/41) e sem alterar rec / til / PLOW (prova de que as caixas continuam
#   desenhando).
set -u
cd /home/ubuntu/work/ssf2x_analysis || exit 2
CAND=${1:-/tmp/chip_v92_m1.bin}
RUNID="$(date +%s)"   # V93: tag nunca reaproveitada => cfg/nvram novos
CTRL=${2:-/tmp/chk_def.bin}
crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
echo "candidato=$CAND CRC=$(crc "$CAND")  controle=$CTRL CRC=$(crc "$CTRL")"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 3
echo "huofs=$(pgrep -c -f 'mame ssf2xjr1d')"
exec > /tmp/v92_paired.log 2>&1
for r in 1 2; do
  for c in "$CTRL" "$CAND"; do
    t=$(basename "$c" .bin)
    out=$(V51_CHIP="$c" V51_CHAR=10 V54_FASES="0000,1000,0100,1100" \
          timeout 1800 bash tools/v54_med.sh "v55#z${RUNID}m${r}${t}" 2>/dev/null | grep FEITO)
    echo "R$r $(basename "$c") :: $out"
  done
done
echo "TERMINEI"
