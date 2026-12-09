#!/bin/bash
# V88 - medicao emparelhada, 2 rodadas: chave crua v1 (505B413A), combo
# ED093EC5 e o controle V86 (255D11D3).  Fases que decidem a entrega:
# 0100 (so caixas) e 1100 (caixas + HUD).  0000/1000 ja estao em 41/41 nos
# tres chips medidos, entao nao entram aqui.
cd /home/ubuntu/work/ssf2x_analysis || exit 2
exec > /tmp/v88/paired.log 2>&1
for r in 1 2; do
  for c in /tmp/v88/key1.bin /tmp/chip_v88_ab.bin /tmp/chip_v86.bin; do
    t=$(basename "$c" .bin)
    out=$(V51_CHIP="$c" V54_FASES="0100,1100" timeout 600 bash tools/v54_med.sh "v55#p${r}${t}" 2>/dev/null | grep FEITO)
    echo "R$r $t :: $(echo "$out" | sed 's/FEITO [^ ]* [0-9:]* fases=[0-9]* //;s/DEC=[0-9]*\/600//g;s/AZU//g;s/  */ /g')"
  done
done
echo "TERMINEI"
