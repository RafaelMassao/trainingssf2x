#!/bin/bash
# tools/v94_dump.sh <fase> <chip> <lbl> [<chip> <lbl> ...]
# Prova de CONTEUDO no MESMO quadro, entre chips.  A sonda (V86_DUMP=1) varre os
# 448 registros dos dois pools (0x701900 e 0x709900) a cada 5 quadros e acumula um
# hash posicional de (x, y, code, attr); no fim da fase imprime:
#   V86HASH A=<hash>/<naozerou> B=...   -> estado final dos dois pools
#   V86ACC  pool_acumulado=<hash>       -> historico de TODOS os quadros
# Hash acumulado IGUAL entre dois chips == cada traco desenhado no mesmo pixel,
# com a mesma cor, em todos os quadros (registros sao pixels: prova mais forte
# que foto).  Hash DIFERENTE == o knob apagou ou mudou caixa na tela: MED melhor
# nesse chip e TRAPACA e nao se entrega.
set -u
A=/home/ubuntu/work/ssf2x_analysis
cd "$A" || exit 2
[ $# -ge 3 ] || { echo "uso: v94_dump.sh <fase> <chip> <lbl> [<chip> <lbl> ...]"; exit 2; }
FASE=$1; shift
ID="dm$(date +%s)"
exec > /tmp/v94_dump.log 2>&1
echo "fase=$FASE id=$ID"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 2
while [ $# -ge 2 ]; do
  chip=$1; lbl=$2; shift 2
  tag="v55#i${ID}_${lbl}_${FASE}"          # v54_med.sh troca '#' por '-' e '-' por '_'
  log="$A/reversal_impl/qa/v37/v55_i${ID}_${lbl}_${FASE}.log"
  V86_DUMP=1 V86_STATS=1 V96_STATS=1 V51_CHIP="$chip" V51_CHAR=10 V54_FASES="$FASE" \
    timeout 600 bash tools/v54_med.sh "$tag" >/dev/null 2>&1
  echo "== $lbl  ($chip)"
  grep -h -E " V86 |V86HASH|V86ACC|V86NZ|V86DUMP|V96ST| RES | MARK " "$log" 2>/dev/null | sed 's/^[^ ]* //'
done
echo "TERMINEI"
