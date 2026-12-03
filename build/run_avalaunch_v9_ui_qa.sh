#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
R="$ROOT/prototypes/ssf2xjr1/training_candidate_avalaunch_v9"
ROMPATH="$R/romset;$ROOT/windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR"
run_mame() {
  local name=$1 script=$2 out=$3 marker=$4
  mkdir -p "$out/cfg-v9" "$out/nvram-v9" "$out/screenshots"
  echo "QA_BEGIN $name"
  /usr/games/mame ssf2xjr1d -rompath "$ROMPATH" -cfg_directory "$out/cfg-v9" -nvram_directory "$out/nvram-v9" -autoboot_script "$script" -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 120 > "$R/$name.log" 2>&1
  if grep -Eq 'VALIDATION_FAILURE|Error running autoboot|Error in execute|NATIVE_PALETTE_CONFLICT|NATIVE_PREFIX_INVARIANT_FAILURE|FAIL ' "$R/$name.log"; then tail -25 "$R/$name.log"; return 1; fi
  if ! grep -Fq "$marker" "$R/$name.log"; then tail -25 "$R/$name.log"; return 1; fi
  tail -8 "$R/$name.log"
  echo "QA_DONE $name status=PASS"
}
run_mame UI_OVERLAY_V9 "$R/mame_v9_ui_validate.lua" "$R/validation/ui" V9_VIDEO_PRESERVATION_PASS
export V8_ROOT="$R/" V8_OUT="$R/validation/direction/"
mkdir -p "$V8_OUT/screenshots"
run_mame DIRECTION_V9 "$ROOT/tools/mame_v8_direction_validate.lua" "$V8_OUT" V8_DIRECTION_VALIDATION_COMPLETE
python3 - <<'PY'
from pathlib import Path
import json
r=Path('prototypes/ssf2xjr1/training_candidate_avalaunch_v9')
d=json.loads((r/'validation/direction/v8_direction_validation.json').read_text())
assert d['passed'] and d['tested8']==8 and d['capture_confirm']==1 and d['capture_cancel']==1 and d['capture_neutral']==1
assert len(list((r/'screenshots/continuity').glob('menu-*.png')))==60
assert 'INPUT_VALIDATION_COMPLETE failures=0' in (r/'UI_OVERLAY_V9.log').read_text()
print('V9_MENU_DIRECTION_QA_PASS menu_continuity=60 tested8=8 capture_confirm_cancel_neutral=PASS')
PY
