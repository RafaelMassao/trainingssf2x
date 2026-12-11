#!/bin/bash
# tools/v93_med.sh <chip> <rotulo> [<chip> <rotulo> ...]
#   MED emparelhada com o harness CORRIDO.  Duas lições desta jornada:
#     2026-12-10: cfg/nvram precisam ser apagados por execucao (v54_med.sh);
#     2026-12-11: a tag tem de ser POR FASE tambem -- rodar 1000 antes de 0100 na
#       mesma tag mudou o 0100 de um chip de 41 para 42 entre duas execucoes do
#       cinto.  Estado de placa (round, vida, dificuldade, creditos) nao pode
#       vazar de uma fase para a outra, senao o DELTA mede o jogo, nao o chip.
#   Uso:
#     V93_RODADAS=2 V93_FASES="0000,1000,0100,1100" bash tools/v93_med.sh \
#        /tmp/a.bin rotuloA /tmp/b.bin rotuloB
#   Saida: /tmp/v93_med.log com linhas  R<rodada> <rotulo> <fase> MED=..  e,
#   com V93_STATS=1, a linha V86 de cada execucao.
set -u
A=/home/ubuntu/work/ssf2x_analysis
cd "$A" || exit 2
[ $# -ge 2 ] && [ $(( $# % 2 )) -eq 0 ] || { echo "uso: v93_med.sh <chip> <rotulo> [...]"; exit 2; }
R=${V93_RODADAS:-2}
IFS=, read -r -a PH <<< "${V93_FASES:-0000,1000,0100,1100}"
ID="$(date +%s)"
ST=${V93_STATS:-0}
exec > /tmp/v93_med.log 2>&1
echo "rodadas=$R fases=${PH[*]} id=$ID stats=$ST"
bash tools/jogo.sh parar >/dev/null 2>&1
pkill -f "mame ssf2xjr1d" >/dev/null 2>&1
sleep 2
for r in $(seq 1 "$R"); do
  i=1
  while [ $i -le $# ]; do
    chip=${!i}; i=$((i+1)); lbl=${!i}; i=$((i+1))
    for ph in "${PH[@]}"; do
      tag="v55#i${ID}r${r}_${lbl}_${ph}"
      if [ "$ST" = 1 ]; then
        o=$(V86_STATS=1 V51_CHIP="$chip" V51_CHAR=10 V54_FASES="$ph" \
            timeout 1800 bash tools/v54_med.sh "$tag" 2>&1)
        s=$(printf '%s\n' "$o" | grep -o 'V86 [^|]*' | tail -1)
        m=$(printf '%s\n' "$o" | grep -oE 'MED=[0-9]+' | tail -1)
      else
        m=$(V51_CHIP="$chip" V51_CHAR=10 V54_FASES="$ph" \
            timeout 1800 bash tools/v54_med.sh "$tag" 2>/dev/null | grep -oE 'MED=[0-9]+' | tail -1)
        s=""
      fi
      echo "R$r $lbl $ph $m $s"
    done
  done
done
echo "TERMINEI"
