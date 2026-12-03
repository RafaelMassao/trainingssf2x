#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT=$PWD
R="$ROOT/prototypes/ssf2xjr1/training_candidate_avalaunch_v9"
ROMPATH="$R/romset;$ROOT/windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR"
ROM10="$R/chips/ssf2xjdi_training.10"
MAME=/usr/games/mame

# This runner is intentionally candidate-only. It never writes to any V8
# prototype or output directory and does not perform ROM/backend modifications.
for required in \
  "$MAME" \
  "$ROM10" \
  "$R/mame_avalaunch_loader.lua" \
  "$R/mame_v8_palette_monitor.lua" \
  "$R/mame_v8_super_hud_validate.lua" \
  "$R/mame_v8_position_stun_validate.lua" \
  "$ROOT/tools/mame_v8_native_combo_validate.lua" \
  "$ROOT/tools/mame_v8_charge_timing_probe.lua" \
  "$ROOT/tools/mame_v8_hud_off_restore_validate.lua"; do
  if [ ! -e "$required" ]; then
    echo "V9_PREFLIGHT_FAILURE missing=$required" >&2
    exit 1
  fi
done

if [ "$(stat -c '%s' "$ROM10")" -ne 524288 ]; then
  echo "V9_PREFLIGHT_FAILURE ROM10_size=$(stat -c '%s' "$ROM10") expected=524288" >&2
  exit 1
fi

mkdir -p "$R/validation"
started_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
rom10_sha256=$(sha256sum "$ROM10" | awk '{print $1}')

RESULT_SUPER_HUD=NOT_RUN
RESULT_POSITION_STUN=NOT_RUN
RESULT_COMBO_NORMAL_DOWN_FULL=NOT_RUN
RESULT_COMBO_NEVER_DOWN_FULL=NOT_RUN
RESULT_TIMING_HUD_ON=NOT_RUN
RESULT_HUD_OFF_RESTORE=NOT_RUN
failed=0

run_mame() {
  local name=$1
  local script=$2
  local out=$3
  local marker=$4
  local log="$R/${name}.log"
  local rc=0

  mkdir -p "$out/cfg-final-start" "$out/nvram-final-start"
  echo "QA_BEGIN $name"
  set +e
  "$MAME" ssf2xjr1d \
    -rompath "$ROMPATH" \
    -cfg_directory "$out/cfg-final-start" \
    -nvram_directory "$out/nvram-final-start" \
    -autoboot_script "$script" \
    -autoboot_delay 0 \
    -nothrottle \
    -video none \
    -sound none \
    -skip_gameinfo \
    -seconds_to_run 120 >"$log" 2>&1
  rc=$?
  set -e

  if [ "$rc" -ne 0 ]; then
    echo "QA_DONE $name status=FAIL reason=mame_exit_$rc log=$log"
    tail -20 "$log" || true
    return 1
  fi
  if grep -Eq 'VALIDATION_FAILURE|Error running autoboot|Error in execute' "$log"; then
    echo "QA_DONE $name status=FAIL reason=validation_error log=$log"
    tail -20 "$log" || true
    return 1
  fi
  if ! grep -Fq "$marker" "$log"; then
    echo "QA_DONE $name status=FAIL reason=missing_marker marker=$marker log=$log"
    tail -20 "$log" || true
    return 1
  fi

  tail -5 "$log" || true
  echo "QA_DONE $name status=PASS log=$log"
  return 0
}

export V8_ROOT="$R/"
if run_mame \
    SUPER_HUD_V9 \
    "$R/mame_v8_super_hud_validate.lua" \
    "$R/validation/super-start" \
    SUPER_HUD_V8_COMPLETE; then
  RESULT_SUPER_HUD=PASS
else
  RESULT_SUPER_HUD=FAIL
  failed=1
fi

export V8_ROOT="$R/"
if run_mame \
    POSITION_STUN_V9 \
    "$R/mame_v8_position_stun_validate.lua" \
    "$R/validation/gameplay" \
    V4_POSITION_STUN_COMPLETE; then
  RESULT_POSITION_STUN=PASS
else
  RESULT_POSITION_STUN=FAIL
  failed=1
fi

for case in normal-down-full never-down-full; do
  export REACTION_ROOT="$R/"
  export REACTION_OUT="$R/validation/combo-$case/"
  export REACTION_CASE="$case"
  export REACTION_CHAIN_STEP=6
  mkdir -p "$REACTION_OUT"
  if run_mame \
      "COMBO_V9_${case}" \
      "$ROOT/tools/mame_v8_native_combo_validate.lua" \
      "$REACTION_OUT" \
      "REACTION_RESULT case=$case"; then
    if [ "$case" = normal-down-full ]; then
      RESULT_COMBO_NORMAL_DOWN_FULL=PASS
    else
      RESULT_COMBO_NEVER_DOWN_FULL=PASS
    fi
  else
    if [ "$case" = normal-down-full ]; then
      RESULT_COMBO_NORMAL_DOWN_FULL=FAIL
    else
      RESULT_COMBO_NEVER_DOWN_FULL=FAIL
    fi
    failed=1
  fi
done

export TIMING_ROOT="$R/"
export TIMING_OUT="$R/validation/timing/"
export TIMING_HUD_OFF=0
export TIMING_CHARGE_AGE=300
mkdir -p "$TIMING_OUT"
if run_mame \
    TIMING_HUD_ON_V9 \
    "$ROOT/tools/mame_v8_charge_timing_probe.lua" \
    "$TIMING_OUT" \
    TIMING_PROBE_COMPLETE; then
  RESULT_TIMING_HUD_ON=PASS
else
  RESULT_TIMING_HUD_ON=FAIL
  failed=1
fi

export TIMING_ROOT="$R/"
export TIMING_OUT="$R/validation/restore/"
export TIMING_HUD_OFF=1
mkdir -p "$TIMING_OUT"
if run_mame \
    HUD_OFF_RESTORE_V9 \
    "$ROOT/tools/mame_v8_hud_off_restore_validate.lua" \
    "$TIMING_OUT" \
    V8_HUD_OFF_WHITE_GREEN_RESTORE_PASS; then
  RESULT_HUD_OFF_RESTORE=PASS
else
  RESULT_HUD_OFF_RESTORE=FAIL
  failed=1
fi

completed_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
overall=PASS
if [ "$failed" -ne 0 ]; then overall=FAIL; fi

cat > "$R/V9_REGRESSION_PROOF.json" <<EOF
{
  "candidate": "$R",
  "rom10_source": "$ROM10",
  "rom10_size": 524288,
  "rom10_sha256": "$rom10_sha256",
  "started_at": "$started_at",
  "completed_at": "$completed_at",
  "mame": "$MAME",
  "tests": {
    "superHUD": "$RESULT_SUPER_HUD",
    "positionSTUN": "$RESULT_POSITION_STUN",
    "nativeCombo_normal-down-full": "$RESULT_COMBO_NORMAL_DOWN_FULL",
    "nativeCombo_never-down-full": "$RESULT_COMBO_NEVER_DOWN_FULL",
    "timingHUDON": "$RESULT_TIMING_HUD_ON",
    "HUDOFF_restore": "$RESULT_HUD_OFF_RESTORE"
  },
  "overall": "$overall"
}
EOF

if [ "$failed" -ne 0 ]; then
  echo "V9_REGRESSION_FAIL proof=$R/V9_REGRESSION_PROOF.json"
  exit 1
fi

echo "V9_REGRESSION_PASS proof=$R/V9_REGRESSION_PROOF.json"
