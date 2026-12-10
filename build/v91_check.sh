#!/bin/bash
# tools/v91_check.sh <chip> [sufixo] — validação do painel da família V91.
#   1) gate estrutural do Boxer (v89_hud_check, golden V89/V90)
#   2) gate por personagem (v90_hud_check) para 0, 3, 6, 12
#   3) fotos ao vivo (v90b_char_shot) para 10, 0, 3, 12, 6
# Tudo sequencial: o runner não pode dividir CPU com MED/bateria.
set -u
A=/home/ubuntu/work/ssf2x_analysis
CHIP=${1:?uso: v91_check.sh <chip> [sufixo]}
SUF=${2:-v91}
cd "$A" || exit 2
LOG=$A/reversal_impl/qa/v37/v91check_$SUF.log
: > "$LOG"
say(){ echo "[$(date +%T)] $*" | tee -a "$LOG"; }
bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2

say "== gate Boxer (v89_hud_check) =="
bash tools/v89_hud_check.sh "$CHIP" "$SUF" 2>&1 | tail -8 | tee -a "$LOG"

for id in 0 3 6 12; do
  say "== gate id=$id (v90_hud_check) =="
  bash tools/v90_hud_check.sh "$CHIP" "$id" 2>&1 | tail -6 | tee -a "$LOG"
  bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2
done

for id in 10 0 3 12 6; do
  say "== foto id=$id =="
  bash tools/v90b_char_shot.sh "$CHIP" "$id" "v91_$SUF" 2>&1 | tail -4 | tee -a "$LOG"
  bash tools/jogo.sh parar >/dev/null 2>&1; sleep 3
done
say "== fotos =="
ls -t reversal_impl/qa/v37/jogo/foto_*.png 2>/dev/null | head -8 | tee -a "$LOG"
say V91CHECK_FEITO
