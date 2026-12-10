#!/usr/bin/env bash
# V85 - medicao alternada controle x novo (docs/V85_HUD_ZERO.md).
#
# Cuidado aprendido na propria V85: o runner do orculo cria cfg/nvram POR TAG
# (tools/v54_med.sh: "$Q/cfg$tag" e "$Q/nvram$tag").  Reaproveitar a tag deixa o
# estado do run anterior (ghost gravado, opcoes) e isso mexe na LUTA: o mesmo
# chip de controle deu 44 numa sessao e 43 na seguinte com a tag repetida.  Por
# isso cada rodada aqui usa tag NOVA, com relogio, para os dois chips boottarem
# do mesmo nvram padrao.  Uso: bash tools/v85_ab.sh [novo] [controle] [rodadas]
set -u
cd /home/ubuntu/work/ssf2x_analysis || exit 1
NOVO=${1:-/tmp/chip_hud.bin}
CTRL=${2:-/tmp/chip_blk1.bin}
ROD=${3:-2}
LOG=logs/v85_ab_$(date +%H%M%S).log
mkdir -p logs
for r in $(seq 1 "$ROD"); do
  ts=$(date +%s)
  if [ $((r % 2)) -eq 1 ]; then ORDEM="$NOVO $CTRL"; else ORDEM="$CTRL $NOVO"; fi
  for chip in $ORDEM; do
    nome=novo
    [ "$chip" = "$CTRL" ] && nome=ctrl
    line=$(V51_CHIP=$chip V54_FASES="0000,1000,0100,1100" \
           timeout 900 bash tools/v54_med.sh "v55#${nome}${ts}" 2>&1 | grep '^FEITO' | head -1)
    echo "R${r} ${nome} $(basename "$chip") ${line#FEITO }" | tee -a "$LOG"
  done
done
echo "LOG=$LOG"
