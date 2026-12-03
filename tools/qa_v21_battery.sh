#!/usr/bin/env bash
# Executada para a V21 (ROM10 CRC32 0DC08E2A): mesmos cenarios, chip novo.
# Bateria de nao-regressao da V20 (roda as sondas uma de cada vez: MAME nao pode
# haver dois ao mesmo tempo neste sandbox).
set -uo pipefail
R=/home/ubuntu/work/ssf2x_analysis
cd "$R"
ROM10=$R/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10
SHOTS=$R/reversal_impl/qa/v20/shots
SUM=$SHOTS/bateria.txt
: > "$SUM"
barra() { echo "===== $1  $(date +%H:%M:%S)" | tee -a "$SUM"; }

# 1) QA visual dos 7 cenarios no build final.  V23: sonda ancorada na luta +
#    rajadas em A..G; video "none" porque com SDL_VIDEODRIVER=dummy e "-video soft"
#    a maquina nao concluia o start e o autoboot nem rodava (V20_NOTAS 14c).
barra "HUD QA (7 cenarios + rajadas)"
( cd "$R/qa_v20_tree" && V20_TAG=v23 V20_CHIP="$ROM10" timeout 420 \
  /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
  -cfg_directory cfgV23b -nvram_directory nvramV23b \
  -autoboot_script "$R/reversal_impl/mame_v20_hud2.lua" -autoboot_delay 0 \
  -nocoin_lockout -nothrottle -video none -sound none -skip_gameinfo \
  -seconds_to_run 240 </dev/null > "$SHOTS/v23.out" 2>&1 )
echo "rc=$?" | tee -a "$SUM"
grep -a "MAXIMOS" "$SHOTS/v23.log" 2>/dev/null | tail -2 | tee -a "$SUM"
python3 "$R/reversal_impl/analyze_v23.py" v23 2>/dev/null | grep -aE '^Ax|^Bx|^Cx|^Dx|^Ex|^Fx|^Gx' | sed 's/, PosixPath[^)]*)//g' | tee -a "$SUM"

# 2) custo no motor: VBlanks por decremento do relogio do round
barra "SLOWDOWN (vivo / gravando / tocando / parado)"
( cd "$R/qa_v20_tree" && V20_TAG=v23spd V20_CHIP="$ROM10" timeout 420 \
  /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
  -cfg_directory cfgSPD -nvram_directory nvramSPD \
  -autoboot_script "$R/reversal_impl/mame_v20_speed2.lua" -autoboot_delay 0 \
  -nocoin_lockout -nothrottle -video none -sound none -skip_gameinfo \
  -seconds_to_run 240 </dev/null > "$SHOTS/v23spd.out" 2>&1 )
echo "rc=$?" | tee -a "$SUM"
grep -aE "V2S (vivo|gravando|tocando|parado) " "$SHOTS/v23spd.log" 2>/dev/null | tail -6 | tee -a "$SUM"

# 3) ghost: gravar/tocar/loop/cross-up
for m in rec loop cross; do
  barra "GHOST $m"
  bash "$R/reversal_impl/run_v18_ghost.sh" "$m" 2>&1 | tail -13 | tee -a "$SUM"
done

# 4) sondas funcionais herdadas (ciclo, agarrao, chute, sem boxer, defesa)
for s in v18_cycle2 v18_thrf v18_nobox v18_kick v17_blk2 v17_def v18i_flow2 v18g_forca v14_menu; do
  barra "SONDA $s"
  if [ -f "$R/reversal_impl/run_$s.sh" ]; then
    timeout 700 bash "$R/reversal_impl/run_$s.sh" > "/tmp/bat_$s.log" 2>&1
    echo "rc=$?" | tee -a "$SUM"
    tr -d '\000' < "/tmp/bat_$s.log" | grep -aiE "OK|FAIL|ERR|PASS|ERRO|bug" | tail -10 | tee -a "$SUM"
  else
    echo "sem wrapper" | tee -a "$SUM"
  fi
done

barra "FIM DA BATERIA"
