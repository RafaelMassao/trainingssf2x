#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
R="$ROOT/prototypes/ssf2xjr1/training_candidate_avalaunch_v8"
ROMPATH="$R/romset;$ROOT/windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR"
run_mame() {
  local name=$1 script=$2 out=$3
  mkdir -p "$out/cfg-final-start" "$out/nvram-final-start"
  echo "QA_BEGIN $name"
  /usr/games/mame ssf2xjr1d -rompath "$ROMPATH" -cfg_directory "$out/cfg-final-start" -nvram_directory "$out/nvram-final-start" -autoboot_script "$script" -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 120 > "$R/$name.log" 2>&1
  if grep -q 'VALIDATION_FAILURE\|Error running autoboot\|Error in execute' "$R/$name.log"; then tail -20 "$R/$name.log"; return 1; fi
  tail -5 "$R/$name.log"
}
export V8_ROOT="$R/"
run_mame SUPER_HUD_V8 "$R/mame_v8_super_hud_validate.lua" "$R/validation/super-start"
run_mame GAMEPLAY_V8 "$R/mame_v8_position_stun_validate.lua" "$R/validation/gameplay"
for case in normal-down-full never-down-full; do
  export REACTION_ROOT="$R/" REACTION_OUT="$R/validation/combo-$case/" REACTION_CASE="$case" REACTION_CHAIN_STEP=6
  mkdir -p "$REACTION_OUT"
  run_mame "V8_COMBO_${case}" "$ROOT/tools/mame_v8_native_combo_validate.lua" "$REACTION_OUT"
done
export TIMING_ROOT="$R/" TIMING_OUT="$R/validation/timing/" TIMING_HUD_OFF=0 TIMING_CHARGE_AGE=300
mkdir -p "$TIMING_OUT"
run_mame V8_TIMING "$ROOT/tools/mame_v8_charge_timing_probe.lua" "$TIMING_OUT"
export TIMING_OUT="$R/validation/restore/" TIMING_HUD_OFF=1
mkdir -p "$TIMING_OUT"
run_mame V8_RESTORE "$ROOT/tools/mame_v8_hud_off_restore_validate.lua" "$TIMING_OUT"
O="$R/validation/bright"
mkdir -p "$O/cfg-final-start" "$O/nvram-final-start/ssf2xjr1d" "$O/screenshots/continuity"
cp /tmp/ssf2x-v6-super/nvram/ssf2xjr1d/eeprom "$O/nvram-final-start/ssf2xjr1d/"
cp "$R/mame_avalaunch_loader.lua" "$R/mame_v8_super_hud_validate.lua" "$R/mame_v8_palette_monitor.lua" "$O/"
if [ ! -e "$O/chips" ]; then ln -s "$R/chips" "$O/chips"; fi
export V8_ROOT="$O/"
run_mame V8_BRIGHT "$ROOT/tools/mame_v8_bright_contrast_validate.lua" "$O"
mkdir -p "$R/screenshots/bright"
cp "$O/screenshots/v8-hud-white-grey.png" "$R/screenshots/bright/v8-hud-white-grey.png"
python3 "$ROOT/tools/check_avalaunch_v8_pixels.py"
echo V8_FINAL_QA_BATCH_COMPLETE
