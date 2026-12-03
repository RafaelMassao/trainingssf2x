#!/usr/bin/env python3
"""Consolidate real SSF2X Avalaunch v8 QA evidence.

This script only derives proofs from files produced by the real MAME runs.  It
never fabricates a direction result, image, CSV row, or timing baseline.  The
v8 direction proof is deliberately a hard gate: the validator JSON must report
all requested checks as passed before the wrapper is written.
"""
from __future__ import annotations

import csv
import hashlib
import json
import shutil
from pathlib import Path
from typing import Any, Iterable

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / "prototypes/ssf2xjr1/training_candidate_avalaunch_v8"
V7_FINAL = ROOT / "prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated"
V7_CANDIDATE = ROOT / "prototypes/ssf2xjr1/training_candidate_avalaunch_v7"
MANIFEST = CANDIDATE / "PATCH_MANIFEST_V8.json"
ROM10 = CANDIDATE / "chips/ssf2xjdi_training.10"

BAD_LOG_TOKENS = (
    "LUA ERROR",
    "VALIDATION_FAILURE",
    "NATIVE_PALETTE_CONFLICT",
    "NATIVE_PREFIX_INVARIANT_FAILURE",
)
DIRECTION_FIELDS = (
    "manual_release",
    "menu_block",
    "movement_not_pinned",
    "p1_preserved",
    "p2_buttons",
    "capture_confirm",
    "capture_cancel",
)
DIRECTION_INPUT_GATES = ("capture_neutral", "coin_credit_only")


def fail(message: str) -> None:
    raise AssertionError(message)


def require_file(path: Path) -> Path:
    if not path.is_file():
        fail(f"missing required file: {path}")
    return path


def load_json(path: Path) -> Any:
    require_file(path)
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        fail(f"invalid JSON in {path}: {exc}")
    raise AssertionError("unreachable")


def save_json(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(value, indent=2, ensure_ascii=False, sort_keys=False) + "\n",
        encoding="utf-8",
    )


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    return sha256_bytes(require_file(path).read_bytes())


def read_csv(path: Path) -> list[dict[str, str]]:
    require_file(path)
    with path.open(newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    if not rows:
        fail(f"CSV has no data rows: {path}")
    return rows


def log_check(path: Path, marker: str) -> str:
    text = require_file(path).read_text(encoding="utf-8", errors="replace")
    if marker not in text:
        fail(f"required marker missing from {path}: {marker}")
    bad = [token for token in BAD_LOG_TOKENS if token in text]
    if "\nFAIL " in text or text.startswith("FAIL "):
        bad.append("FAIL ")
    if bad:
        fail(f"forbidden QA token(s) in {path}: {bad}")
    return text


def copy_file(source: Path, destination: Path) -> None:
    require_file(source)
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)


def current_rom_sha() -> str:
    manifest = load_json(MANIFEST)
    if not isinstance(manifest, dict):
        fail("PATCH_MANIFEST_V8.json must contain an object")
    manifest_sha = str(manifest.get("rom10_sha256", "")).lower()
    if len(manifest_sha) != 64 or any(c not in "0123456789abcdef" for c in manifest_sha):
        fail("PATCH_MANIFEST_V8.json has no valid rom10_sha256")
    payload = require_file(CANDIDATE / "payload.bin")
    if int(manifest.get("payload_bytes", -1)) != payload.stat().st_size:
        fail("PATCH_MANIFEST_V8.json payload_bytes does not match payload.bin")
    actual = sha256_file(ROM10)
    if actual != manifest_sha:
        fail(f"ROM10 SHA256 differs from manifest: actual={actual} manifest={manifest_sha}")
    return actual


def required_rendered_proof(rom_sha: str) -> dict[str, Any]:
    proof = load_json(CANDIDATE / "V8_RENDERED_PIXEL_PROOF.json")
    if not isinstance(proof, dict):
        fail("V8_RENDERED_PIXEL_PROOF.json must contain an object")
    if proof.get("rom10_sha256") != rom_sha:
        fail("V8_RENDERED_PIXEL_PROOF.json does not identify the current ROM10")
    if proof.get("no_mock_images") is not True:
        fail("rendered pixel proof is not marked no_mock_images=true")
    if proof.get("temporal_flicker") is not False:
        fail("rendered pixel proof is not marked temporal_flicker=false")
    if proof.get("hud_continuity_frames") != 60 or proof.get("menu_continuity_frames") != 60:
        fail("rendered pixel proof must contain 60 HUD and 60 menu frames")
    if proof.get("bright_stage_continuity_frames") != 60:
        fail("rendered pixel proof must contain 60 bright-stage frames")
    digits = proof.get("rendered_video_charge_digits")
    if not isinstance(digits, dict) or not digits.get("10") or not digits.get("12"):
        fail("rendered pixel proof lacks real 10/12 charge frame ages")
    age = int(digits["12"][0])
    frames = sorted((CANDIDATE / "screenshots").glob(f"v8-super-frame-{age}-*.png"))
    if not frames:
        fail(f"no real v8-super frame found for charge-12 age {age}")
    require_file(CANDIDATE / "screenshots/v8-hud-white-grey.png")
    require_file(CANDIDATE / "screenshots/v8-menu-black-treino.png")
    require_file(CANDIDATE / "screenshots/bright/v8-hud-white-grey.png")
    return proof


def consolidate_direction(rom_sha: str) -> dict[str, Any]:
    """Require and envelope the real direction validator output.

    The validator writes its JSON under validation/directions.  Its stdout log
    is expected at the candidate root so the packager can treat it as a final
    QA log.  A copy is also placed beside the raw JSON as evidence.
    """
    folder = CANDIDATE / "validation/directions"
    proof_path = require_file(folder / "v8_direction_validation.json")
    log_path = require_file(CANDIDATE / "DIRECTION_V8.log")
    raw = load_json(proof_path)
    if not isinstance(raw, dict):
        fail("v8_direction_validation.json must contain an object")
    if raw.get("passed") is not True:
        fail("direction validator did not report passed=true")
    if int(raw.get("tested8", -1)) != 8:
        fail("direction validator did not report tested8=8")
    if int(raw.get("hold_input_only", -1)) != 1:
        fail("direction validator did not report hold_input_only=1")
    for field in DIRECTION_FIELDS:
        if int(raw.get(field, -1)) != 1:
            fail(f"direction validator did not report {field}=1")
    for field in DIRECTION_INPUT_GATES:
        if int(raw.get(field, -1)) != 1:
            fail(f"direction validator did not report {field}=1")

    log_text = log_check(log_path, "V8_DIRECTION_VALIDATION_COMPLETE")
    # Do not accept a truncated or contradictory completion line.
    if "tested8=8" not in log_text:
        fail("DIRECTION_V8.log completion line does not report tested8=8")
    stdout_names = {"p1_preserved": "p1preserved", "p2_buttons": "p2buttons"}
    if any(f"{stdout_names.get(field, field)}=1" not in log_text for field in DIRECTION_FIELDS):
        fail("DIRECTION_V8.log completion line is missing a required pass field")

    screenshot_dir = folder / "screenshots"
    screenshots = sorted(p for p in screenshot_dir.glob("*.png") if p.is_file())
    if not screenshots:
        fail(f"no real direction screenshots found under {screenshot_dir}")

    wrapper: dict[str, Any] = {
        "currentROMhash": rom_sha,
        "rom10_sha256": rom_sha,
        "source": "validation/directions/v8_direction_validation.json",
        "validation": raw,
    }
    # Keep the key gates flat as well as in validation for simple downstream
    # consumers and for an auditable one-file release proof.
    for key in ("passed", "tested8", "hold_input_only", *DIRECTION_FIELDS, *DIRECTION_INPUT_GATES):
        wrapper[key] = raw[key]
    wrapper["direction_log_sha256"] = sha256_bytes(log_text.encode("utf-8"))
    wrapper["screenshots"] = [
        {
            "path": str(path.relative_to(CANDIDATE)).replace("\\", "/"),
            "sha256": sha256_file(path),
        }
        for path in screenshots
    ]

    save_json(CANDIDATE / "V8_DIRECTION_PROOF.json", wrapper)
    copy_file(log_path, folder / "DIRECTION_V8.log")
    save_json(
        folder / "QA_RUN_PROVENANCE.json",
        {
            "rom10_sha256": rom_sha,
            "currentROMhash": rom_sha,
            "mame_version": "0.264 Linux ARM64",
            "completion_marker": "V8_DIRECTION_VALIDATION_COMPLETE",
            "source_json": str(proof_path.relative_to(CANDIDATE)).replace("\\", "/"),
            "source_json_sha256": sha256_file(proof_path),
            "direction_log_sha256": wrapper["direction_log_sha256"],
            "screenshots": wrapper["screenshots"],
            "qa_nvram_shipped": False,
            "windows_tested": False,
            "board_tested": False,
        },
    )
    return wrapper


def consolidate_combos(rom_sha: str) -> list[dict[str, Any]]:
    proofs: list[dict[str, Any]] = []
    for case in ("normal-down-full", "never-down-full"):
        folder = CANDIDATE / "validation" / f"combo-{case}"
        rows = read_csv(folder / f"{case}.csv")
        required = {"relative", "hp", "hp_backup", "state", "hitfreeze", "x", "menu", "pin", "combo", "p1_state", "stun_meter", "dizzy_flag", "dizzy_duration"}
        missing = sorted(required - set(rows[0]))
        if missing:
            fail(f"{case}.csv lacks required fields: {missing}")
        log_candidates = (
            CANDIDATE / f"V8_COMBO_{case}.log",
            folder / f"V8_COMBO_{case}.log",
            folder / f"{case}.log",
        )
        log_path = next((path for path in log_candidates if path.is_file()), None)
        if log_path is None:
            fail(f"missing final combo log for {case}; expected V8_COMBO_{case}.log")
        log_text = log_check(log_path, f"REACTION_RESULT case={case} hits=2")
        # Canonicalize only the selected current-run log into the evidence
        # directory.  This prevents stale pre-START logs from entering output.
        copy_file(log_path, folder / f"{case}.log")

        # CSV begins at the connected hit, after the game already updates both
        # HP and HP backup. Initial life must be measured BEFORE attack input.
        if f"PRE_HIT_HP case={case} hp=7FFF dir_mode=2" not in log_text:
            fail(f"{case}: missing full HP and held DOWN proof before attack")
        initial_hp = 0x7FFF
        previous = initial_hp
        damage: list[int] = []
        refill: list[int] = []
        for row in rows:
            hp = int(row["hp"])
            relative = int(row["relative"])
            if hp < previous:
                damage.append(relative)
            if hp > previous:
                refill.append(relative)
                if int(row["state"]) not in (0, 2) or int(row["p1_state"]) not in (0, 2):
                    fail(f"{case}: refill occurred while an actor was not safe")
                if int(row["hitfreeze"]) != 0:
                    fail(f"{case}: refill occurred during hitfreeze")
            if int(row["pin"]) != 0 or int(row["menu"]) != 0:
                fail(f"{case}: pin/menu was nonzero at relative={relative}")
            previous = hp

        if len(damage) != 2 or damage[0] != 0 or damage[1] <= damage[0]:
            fail(f"{case}: expected two HP drops starting at relative 0, got {damage}")
        if len(refill) != 1 or refill[0] <= damage[1] or int(rows[-1]["hp"]) != initial_hp:
            fail(f"{case}: expected one later safe refill to full HP, got {refill}")
        between = [row for row in rows if 0 <= int(row["relative"]) <= damage[1]]
        if not between or not all(int(row["state"]) == 0x0E for row in between):
            fail(f"{case}: victim state was not continuously 0x0E between drops")
        recoil = max(abs(int(row["x"]) - int(rows[0]["x"])) for row in rows)
        if recoil <= 0:
            fail(f"{case}: victim did not recoil from connected hits")
        max_combo = max(int(row["combo"]) for row in rows)
        if max_combo < 1:
            fail(f"{case}: no native combo was observed")
        if case == "never-down-full":
            for row in rows:
                if any(int(row[field]) != 0 for field in ("stun_meter", "dizzy_flag", "dizzy_duration")):
                    fail(f"{case}: NEVER state/meter was nonzero at relative={row['relative']}")

        proof: dict[str, Any] = {
            "case": case,
            "rom10_sha256": rom_sha,
            "initial_hp": initial_hp,
            "damage_frames": damage,
            "refill_frames": refill,
            "true_combo_hits": 2,
            "continuous_victim_state_between_hits": "0x0e",
            "victim_state_between_hits": len(between),
            "max_native_combo": max_combo,
            "max_displacement_pixels": recoil,
            "recoil_pixels": recoil,
            "refill_only_when_both_actors_safe_and_hitfreeze_zero": True,
            "one_shot_position_pin_zero": True,
            "menu_zero": True,
            "never_stun_zero": case == "never-down-full",
            "reaction_log_sha256": sha256_bytes(log_text.encode("utf-8")),
        }
        proofs.append(proof)
        save_json(folder / "QA_RUN_PROVENANCE.json", proof)
    save_json(CANDIDATE / "V8_TRUE_COMBO_PROOFS.json", proofs)
    return proofs


def first_ready(rows: list[dict[str, str]], field: str) -> dict[str, str]:
    for row in rows:
        if int(row[field]) == 4:
            return row
    fail(f"timing CSV has no ready sample for {field}")


def timing_reference(path: Path) -> list[dict[str, str]]:
    return read_csv(path)


def consolidate_timing(rom_sha: str) -> dict[str, Any]:
    folder = CANDIDATE / "validation/timing"
    timing_log = log_check(folder / "timing.log", "TIMING_PROBE_COMPLETE")
    current = read_csv(folder / "charges.csv")
    swaps = read_csv(folder / "bank_swaps.csv")
    v7 = timing_reference(V7_FINAL / "validation/final-opaque-timing/charges.csv")
    v6 = timing_reference(V7_CANDIDATE / "validation/timing-native-ticks-v6-on/charges.csv")
    original = timing_reference(V7_CANDIDATE / "validation/native-original-reference/charges.csv")

    expected_ticks = {"gu": 61, "st": 62, "bh": 67, "gs": 70, "ud": 70, "cb": 70}
    charges: dict[str, Any] = {}
    for field, expected in expected_ticks.items():
        first = first_ready(current, field)
        v7_first = first_ready(v7, field)
        v6_first = first_ready(v6, field)
        original_first = first_ready(original, field)
        ticks = int(first["native_ticks"])
        if ticks != expected:
            fail(f"v8 timing {field} expected {expected} native ticks, got {ticks}")
        held = int(first["age"]) - int(current[0]["age"])
        v7_held = int(v7_first["age"]) - int(v7[0]["age"])
        v6_held = int(v6_first["age"]) - int(v6[0]["age"])
        original_held = int(original_first["age"]) - int(original[0]["age"])
        if held > v7_held + 1:
            fail(f"v8 timing {field} regressed beyond one sampled video frame versus v7")
        charges[field] = {
            "native_ticks_sampled": ticks,
            "video_frames_held": held,
            "v7_video_frames_held": v7_held,
            "v6_video_frames_held": v6_held,
            "original_no_hud_video_frames_held": original_held,
            "video_frame_difference_vs_original_no_hud": held - original_held,
        }

    throughput = int(current[-1]["native_ticks"]) - int(current[0]["native_ticks"])
    v7_throughput = int(v7[-1]["native_ticks"]) - int(v7[0]["native_ticks"])
    v6_throughput = int(v6[-1]["native_ticks"]) - int(v6[0]["native_ticks"])
    original_throughput = int(original[-1]["native_ticks"]) - int(original[0]["native_ticks"])
    if (throughput, v7_throughput, v6_throughput, original_throughput) != (121, 122, 120, 127):
        fail(
            "unexpected comparable timing throughput: "
            f"v8={throughput}, v7={v7_throughput}, v6={v6_throughput}, original={original_throughput}"
        )

    if len(swaps) != 345:
        fail(f"expected 345 physical bank swap pairs, got {len(swaps)}")
    if any(int(row["latch_crossed"]) != 0 for row in swaps):
        fail("a v8 bank swap crossed the native latch")
    if any(int(row["restored"]) != int(row["native_shadow"]) for row in swaps):
        fail("a v8 bank swap failed to restore the actual bank")
    max_duration = max(int(row["duration_lines"]) for row in swaps)
    if max_duration != 17:
        fail(f"expected maximum swap duration 17 scanlines, got {max_duration}")

    # Keep the comparison inputs as QA-only references.  They are never used as
    # a claim that v8 equals the original renderer or that CPU overhead is zero.
    copy_file(V7_FINAL / "validation/final-opaque-timing/charges.csv", folder / "v7_reference_charges.csv")
    copy_file(V7_CANDIDATE / "validation/timing-native-ticks-v6-on/charges.csv", folder / "v6_reference_charges.csv")
    copy_file(V7_CANDIDATE / "validation/native-original-reference/charges.csv", folder / "original_reference_charges.csv")
    original_log = require_file(V7_CANDIDATE / "validation/native-original-reference/timing.log")
    original_log_text = log_check(original_log, "AVALAUNCH_ORIGINAL_NATIVE_REFERENCE no_training_hooks=1")
    (folder / "original_reference_timing.log").write_text(original_log_text, encoding="utf-8")

    proof: dict[str, Any] = {
        "rom10_sha256": rom_sha,
        "charges": charges,
        "native_ticks_per_100_video_frames": throughput,
        "v7_native_ticks_per_100_video_frames": v7_throughput,
        "v6_native_ticks_per_100_video_frames": v6_throughput,
        "original_no_hud_native_ticks_per_100_video_frames": original_throughput,
        "hud_cpu_overhead_not_zero": True,
        "no_throughput_regression_against_v6": throughput >= v6_throughput,
        "physical_bank_swap_pairs": len(swaps),
        "maximum_swap_duration_scanlines": max_duration,
        "native_latch_scanline_mame0264": 240,
        "swaps_crossing_latch": 0,
        "all_swaps_restore_actual_bank": True,
        "actual_bank_formula": "(FF82C4 & 1) xor (FF82C8 != 0)",
        "csv_note": "bank_swaps native_shadow column records calculated actual bank, not future shadow",
        "baseline_scope": "v7 warm age300, Turbo1, input-only same native frame counter FF801D",
        "original_and_v6_scope": "strictly comparable QA references only; not a v8 equality claim",
        "latch_source": "https://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps2.cpp",
        "timing_log_sha256": sha256_bytes(timing_log.encode("utf-8")),
    }
    save_json(CANDIDATE / "V8_TIMING_PROOF.json", proof)
    save_json(folder / "QA_RUN_PROVENANCE.json", proof)
    return proof


def consolidate_log_evidence(
    rom_sha: str,
    folder_name: str,
    source_name: str,
    marker: str,
) -> None:
    source = CANDIDATE / source_name
    text = log_check(source, marker)
    folder = CANDIDATE / "validation" / folder_name
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / source_name
    target.write_text(text, encoding="utf-8")
    events = [
        line
        for line in text.splitlines()
        if marker in line
        or line.startswith(("POSITION ", "PASS_", "HUD_LAYOUT_", "NATIVE_EMPTY_PREFIX_", "PHYSICAL_SHARE_"))
    ]
    save_json(
        folder / "QA_RUN_PROVENANCE.json",
        {
            "rom10_sha256": rom_sha,
            "mame_version": "0.264 Linux ARM64",
            "native_input_only": True,
            "physical_palette_prefix_monitor_both_banks": True,
            "completion_marker": marker,
            "events": events,
            "log_sha256": sha256_bytes(text.encode("utf-8")),
            "qa_nvram_shipped": False,
            "windows_tested": False,
            "board_tested": False,
        },
    )


def main() -> None:
    rom_sha = current_rom_sha()
    required_rendered_proof(rom_sha)

    # These are final top-level logs.  No output below is written until the
    # current ROM, rendered proof, and all existing QA logs have been checked.
    for name, marker in (
        ("UI_V8.log", "INPUT_VALIDATION_COMPLETE failures=0"),
        ("SUPER_HUD_V8.log", "SUPER_HUD_V8_COMPLETE"),
    ):
        log_check(CANDIDATE / name, marker)

    consolidate_combos(rom_sha)
    consolidate_timing(rom_sha)
    consolidate_log_evidence(rom_sha, "restore", "V8_RESTORE.log", "V8_HUD_OFF_WHITE_GREEN_RESTORE_PASS")
    consolidate_log_evidence(rom_sha, "gameplay", "GAMEPLAY_V8.log", "V4_POSITION_STUN_COMPLETE")
    consolidate_log_evidence(rom_sha, "bright", "V8_BRIGHT.log", "V8_BRIGHT_HUD_CONTRAST_COMPLETE")
    direction = consolidate_direction(rom_sha)

    pixels = load_json(CANDIDATE / "V8_RENDERED_PIXEL_PROOF.json")
    save_json(
        CANDIDATE / "QA_RUN_PROVENANCE_V8.json",
        {
            "rom10_sha256": rom_sha,
            "currentROMhash": rom_sha,
            "direction_proof": "V8_DIRECTION_PROOF.json",
            "direction_passed": direction["passed"],
            "direction_tested8": direction["tested8"],
            "rendered_pixel_proof": "V8_RENDERED_PIXEL_PROOF.json",
            "rendered_pixel_proof_sha256": sha256_file(CANDIDATE / "V8_RENDERED_PIXEL_PROOF.json"),
            "no_mock_images": pixels["no_mock_images"],
            "qa_nvram_shipped": False,
            "windows_tested": False,
            "board_tested": False,
        },
    )
    print(f"V8_ALL_FINAL_QA_CONSOLIDATED rom10_sha256={rom_sha}")
    print("DIRECTION_PROOF=" + json.dumps(direction, ensure_ascii=False, sort_keys=True))


if __name__ == "__main__":
    main()
