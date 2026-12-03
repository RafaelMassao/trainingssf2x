#!/usr/bin/env python3
"""Prepare the SSF2X Avalaunch v7 Windows MAME 0.264 overlay.

This file is intentionally a builder only.  It is not run by the repository
checks: the parent agent runs it only after the final v7 QA files and the six
final-opaque evidence directories are complete.
"""
from __future__ import annotations

import argparse
import binascii
import hashlib
import json
import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / "prototypes/ssf2xjr1/training_candidate_avalaunch_v7"
V6 = ROOT / "prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated"
FINAL = ROOT / "prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated"
STAGE = ROOT / "windows_v7_update_build"
DELIVERY = ROOT / "delivery/avalaunch_v7"
ARCHIVE = DELIVERY / "SSF2X_AVALAUNCH_V7_ATUALIZACAO_MAME0264.zip"
README_DRAFT = ROOT / "V7_README_DRAFT.txt"

MANIFEST_NAME = "PATCH_MANIFEST_V7.json"
ROM10_NAME = "ssf2xjdi_training.10"
ROMSET_NAME = "ssf2xjr1d.zip"
ROM10_MEMBER = ROM10_NAME

FINAL_QA_FILES = (
    "UI_V7.log",
    "SUPER_HUD_V7.log",
    "GAMEPLAY_V7.log",
    "V7_RENDERED_PIXEL_PROOF.json",
    "V7_TRUE_COMBO_PROOFS.json",
    "V7_TIMING_PROOF.json",
    "V7_RESTORE.log",
    "V7_BRIGHT.log",
)
QA_MARKERS = {
    "UI_V7.log": "INPUT_VALIDATION_COMPLETE failures=0",
    "SUPER_HUD_V7.log": "SUPER_HUD_V7_COMPLETE",
    "GAMEPLAY_V7.log": "V4_POSITION_STUN_COMPLETE",
    "V7_RESTORE.log": "V7_HUD_OFF_WHITE_GREEN_RESTORE_PASS",
    "V7_BRIGHT.log": "V7_BRIGHT_HUD_CONTRAST_COMPLETE",
}
FORBIDDEN_LOG_TOKENS = (
    "LUA ERROR",
    "VALIDATION_FAILURE",
    "NATIVE_PALETTE_CONFLICT",
    "NATIVE_PREFIX_INVARIANT_FAILURE",
)
FINAL_EVIDENCE_DIRS = (
    "final-opaque-combo-normal-full",
    "final-opaque-combo-never-full",
    "final-opaque-timing",
    "final-opaque-restore",
    "final-opaque-gameplay",
    "final-opaque-bright",
)
EVIDENCE_SUFFIXES = {".log", ".csv", ".json"}
CANDIDATE_VALIDATORS = ("mame_v7_ui_validate.lua", "mame_v7_super_hud_validate.lua", "mame_v7_position_stun_validate.lua", "mame_v7_palette_monitor.lua")
TOOL_VALIDATORS = ("mame_v7_native_combo_validate.lua", "mame_v7_charge_timing_probe.lua", "mame_v7_hud_off_restore_validate.lua", "mame_v7_bright_contrast_validate.lua")
BAD_PATH_PARTS = {
    "config",
    "cfg",
    "nvram",
    "audio",
    "audio_original",
    "bios",
    "emulador",
    "logs",
    "capturas",
    "states",
}


def fail(message: str) -> None:
    raise AssertionError(message)


def require_file(path: Path) -> Path:
    if not path.is_file():
        fail(f"missing required file: {path}")
    return path


def copy_file(source: Path, destination: Path) -> None:
    require_file(source)
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def load_json(path: Path) -> object:
    require_file(path)
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        fail(f"invalid JSON in {path}: {exc}")
    raise AssertionError("unreachable")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Prepare the v7 overlay after final QA has been concluded."
    )
    parser.add_argument(
        "--expected-sha",
        required=True,
        help=(
            "expected SHA256 of ROM10; must match the value read from "
            "PATCH_MANIFEST_V7.json"
        ),
    )
    return parser.parse_args()


def read_manifest(expected_sha_arg: str) -> dict:
    manifest = load_json(CANDIDATE / MANIFEST_NAME)
    if not isinstance(manifest, dict):
        fail("PATCH_MANIFEST_V7.json must contain an object")
    manifest_sha = str(manifest.get("rom10_sha256", "")).lower()
    expected_sha = expected_sha_arg.strip().lower()
    if len(manifest_sha) != 64 or any(c not in "0123456789abcdef" for c in manifest_sha):
        fail("PATCH_MANIFEST_V7.json has no valid rom10_sha256")
    if expected_sha != manifest_sha:
        fail(
            "--expected-sha must equal PATCH_MANIFEST_V7.json rom10_sha256; "
            f"expected argument={expected_sha!r}, manifest={manifest_sha!r}"
        )
    return manifest


def assert_rom10_and_romset(expected_sha: str, manifest: dict) -> dict:
    chip = require_file(CANDIDATE / "chips" / ROM10_NAME).read_bytes()
    if len(chip) != 0x80000:
        fail(f"ROM10 must be 512 KiB, got {len(chip)} bytes")
    if sha256(chip) != expected_sha:
        fail("candidate ROM10 SHA256 does not match manifest/--expected-sha")
    payload = require_file(CANDIDATE / "payload.bin").read_bytes()
    if int(manifest.get("payload_bytes", -1)) != len(payload):
        fail("payload.bin length does not match PATCH_MANIFEST_V7.json")

    candidate_zip = require_file(CANDIDATE / "romset" / ROMSET_NAME)
    v6_zip = require_file(V6 / "romset" / ROMSET_NAME)
    with zipfile.ZipFile(candidate_zip) as new, zipfile.ZipFile(v6_zip) as old:
        if new.testzip() is not None:
            fail("candidate ROMset has a CRC error")
        if set(new.namelist()) != set(old.namelist()):
            fail("v7 ROMset member set differs from v6")
        changed = [
            name
            for name in sorted(new.namelist())
            if new.read(name) != old.read(name)
        ]
        if changed != [ROM10_MEMBER]:
            fail(f"only ROM10 may differ from v6; changed members={changed!r}")
        zip_rom10 = new.read(ROM10_MEMBER)
        if sha256(zip_rom10) != expected_sha or zip_rom10 != chip:
            fail("ROM10 chip and ROMset member disagree on bytes/SHA256")
        old_rom10 = old.read(ROM10_MEMBER)

    v6_chip = require_file(V6 / "chips" / ROM10_NAME).read_bytes()
    for name in ("sfxjdi.03c", "sfxjdi.04a"):
        current = require_file(CANDIDATE / "chips" / name).read_bytes()
        previous = require_file(V6 / "chips" / name).read_bytes()
        if current != previous:
            fail(f"unchanged chip differs from v6: {name}")

    if sha256(chip) == sha256(v6_chip):
        fail("v7 ROM10 unexpectedly equals v6 ROM10")
    return {
        "rom10_sha256": expected_sha,
        "rom10_crc32": f"{binascii.crc32(chip) & 0xffffffff:08x}",
        "v6_rom10_sha256": sha256(v6_chip),
        "v6_rom10_crc32": f"{binascii.crc32(v6_chip) & 0xffffffff:08x}",
        "payload_bytes": len(payload),
    }


def assert_final_qa() -> tuple[dict[str, Path], dict[str, list[Path]]]:
    qa_paths: dict[str, Path] = {}
    for name in FINAL_QA_FILES:
        qa_paths[name] = require_file(CANDIDATE / name)

    for name, marker in QA_MARKERS.items():
        text = qa_paths[name].read_text(encoding="utf-8", errors="replace")
        if marker not in text:
            fail(f"required QA marker missing from {name}: {marker}")

    rendered = load_json(qa_paths["V7_RENDERED_PIXEL_PROOF.json"])
    if not isinstance(rendered, dict):
        fail("V7_RENDERED_PIXEL_PROOF.json must contain an object")
    if rendered.get("no_mock_images") is not True:
        fail("rendered pixel proof is not marked no_mock_images=true")
    if rendered.get("temporal_flicker") is not False:
        fail("rendered pixel proof is not marked temporal_flicker=false")
    rendered_digits = rendered.get("rendered_video_charge_digits")
    if not isinstance(rendered_digits, dict):
        fail("rendered pixel proof has no rendered_video_charge_digits object")
    ages = rendered_digits.get("12")
    if not isinstance(ages, list) or not ages:
        fail("rendered pixel proof has no real 12-charge frame age")
    age = int(ages[0])
    frame_candidates = sorted(
        (CANDIDATE / "screenshots").glob(f"v7-super-frame-{age}-*.png")
    )
    if not frame_candidates:
        fail(f"no v7-super-frame-{age}-*.png found for rendered 12 proof")

    combo_proofs = load_json(qa_paths["V7_TRUE_COMBO_PROOFS.json"])
    if not isinstance(combo_proofs, list) or len(combo_proofs) != 2:
        fail("V7_TRUE_COMBO_PROOFS.json must contain the two final combo proofs")
    combo_cases = {str(row.get("case")) for row in combo_proofs if isinstance(row, dict)}
    if not {"normal-full", "never-full"}.issubset(combo_cases):
        fail("V7_TRUE_COMBO_PROOFS.json lacks normal-full and never-full")
    load_json(qa_paths["V7_TIMING_PROOF.json"])

    evidence: dict[str, list[Path]] = {}
    for directory in FINAL_EVIDENCE_DIRS:
        folder = CANDIDATE / "validation" / directory
        if not folder.is_dir():
            fail(f"missing final evidence directory: {folder}")
        # Runs have private cfg/nvram/screenshots subdirectories. Never descend
        # into them: only explicitly permitted top-level evidence is copied.
        files = sorted(
            p for p in folder.iterdir() if p.is_file() and p.suffix.lower() in EVIDENCE_SUFFIXES
        )
        if not files:
            fail(f"final evidence directory has no permitted raw evidence: {folder}")
        if not any(p.suffix.lower() in {".csv", ".json"} for p in files):
            fail(f"final evidence directory has no CSV/JSON proof: {folder}")
        evidence[directory] = files

    log_paths = [qa_paths[name] for name in QA_MARKERS]
    for files in evidence.values():
        log_paths.extend(p for p in files if p.suffix.lower() == ".log")
    for path in log_paths:
        text = path.read_text(encoding="utf-8", errors="replace")
        bad = [token for token in FORBIDDEN_LOG_TOKENS if token in text]
        if "\nFAIL " in text or text.startswith("FAIL "):
            bad.append("\\nFAIL ")
        if bad:
            fail(f"forbidden QA token(s) in {path}: {bad}")

    return qa_paths, evidence


def selected_v7_screenshots(rendered_proof: Path) -> dict[str, Path]:
    rendered = load_json(rendered_proof)
    age = int(rendered["rendered_video_charge_digits"]["12"][0])
    normal = sorted((CANDIDATE / "screenshots").glob(f"v7-super-frame-{age}-*.png"))
    if not normal:
        fail(f"no normal v7 super frame for age {age}")
    return {
        "HUD_V7.png": require_file(CANDIDATE / "screenshots" / "v7-hud-white-grey.png"),
        "MENU_V7.png": require_file(CANDIDATE / "screenshots" / "v7-menu-black-treino.png"),
        "HUD_V7_12.png": normal[0],
        "HUD_V7_CENARIO_CLARO.png": require_file(
            CANDIDATE / "screenshots" / "bright" / "v7-hud-white-grey.png"
        ),
    }


def assert_fresh_outputs() -> None:
    if FINAL.exists():
        fail(f"validated snapshot must never be overwritten: {FINAL}")
    if STAGE.exists():
        fail(f"stage directory already exists; refusing stale overlay build: {STAGE}")
    if ARCHIVE.exists():
        fail(f"delivery ZIP already exists; refusing overwrite: {ARCHIVE}")


def copy_final_snapshot(qa_paths: dict[str, Path], evidence: dict[str, list[Path]], screenshots: dict[str, Path], readme: str) -> None:
    FINAL.mkdir(parents=True)
    root_files = (
        MANIFEST_NAME,
        "payload.bin",
        "payload.elf",
        "payload.o",
        "ssf2xjdi_training_cpu.bin",
        "ssf2x_training_avalaunch_v7.s",
        "romset/ssf2xjr1d.zip",
        "chips/sfxjdi.03c",
        "chips/sfxjdi.04a",
        "chips/ssf2xjdi_training.10",
        "mame_avalaunch_loader.lua",
        "V7_PALETTE_FRAME_PROOF.csv",
        "SUPER_HUD_V7.csv",
        *FINAL_QA_FILES,
    )
    for relative in root_files:
        copy_file(CANDIDATE / relative, FINAL / relative)

    # Keep candidate-side validator/loader sources, but never copy INITIAL_* logs
    # or any validation cfg/nvram/snapshot artifacts.
    for name in CANDIDATE_VALIDATORS:
        source = CANDIDATE / name
        copy_file(source, FINAL / source.name)

    for directory, files in evidence.items():
        for source in files:
            copy_file(source, FINAL / "validation" / directory / source.relative_to(CANDIDATE / "validation" / directory))

    for output_name, source in screenshots.items():
        copy_file(source, FINAL / "screenshots" / output_name)

    tools_out = FINAL / "tools"
    for name in (
        "build_training_avalaunch_v7.py",
        "check_avalaunch_v7_pixels.py",
        "create_mame_v7_validators.py",
        "v7_palette_reuse_helpers.s",
        "v7_fast_hud_helpers.s",
        "package_avalaunch_v7_update.py",
        "consolidate_avalaunch_v7_qa.py",
        "v7_menu_opaque_asset.json",
    ):
        copy_file(ROOT / "tools" / name, tools_out / name)
    for name in TOOL_VALIDATORS:
        source = ROOT / "tools" / name
        copy_file(source, tools_out / source.name)

    (FINAL / "README_V7.txt").write_text(readme, encoding="utf-8")
    assert_clean_tree(FINAL)


def launcher_text() -> str:
    # This is an overlay launcher: it never downloads/unpacks a new MAME and
    # never ships the user's cfg/nvram/audio/BIOS/control files.
    return """@echo off
setlocal
cd /d "%~dp0"
title SSF2X Avalaunch v7 - MAME 0.264
if not exist "emulador\\mame.exe" (
    echo Este overlay precisa do MAME 0.264 que ja existe no pacote.
    echo Nenhum MAME novo e instalado por este arquivo.
    pause
    exit /b 2
)
set "SOM=-sound none"
set "ROMS=roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
if /I "%~1"=="VALIDAR" goto validar
set "ARG_VIDEO=-video gdi -window -nomaximize -resolution 960x720"
echo Abrindo SSF2X Avalaunch v7. ESC fecha; TAB configura os controles.
echo Ficha P1: tecla 5. Segure 5 e solte durante a luta para abrir o treino.
echo Modo SEM SOM. Controles e configuracoes do pacote existente sao preservados.
"emulador\\mame.exe" ssf2xjr1d -noreadconfig -rompath "%ROMS%" -autoboot_script "treino\\mame_avalaunch_loader.lua" -autoboot_delay 0 -skip_gameinfo %ARG_VIDEO% %SOM% -joystick -cfg_directory "config\\cfg" -nvram_directory "config\\nvram" -state_directory "config\\states" -snapshot_directory "capturas" -pluginspath "emulador\\plugins" -languagepath "emulador\\language" > "logs\\mame_ultima_execucao.log" 2>&1
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo O MAME retornou erro %RC%. Veja logs\\mame_ultima_execucao.log.
    pause
)
exit /b %RC%
:validar
echo Verificando abertura, menu, controles e HUD automaticamente. Aguarde.
"emulador\\mame.exe" ssf2xjr1d -noreadconfig -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" -autoboot_script "treino\\validar_controles.lua" -autoboot_delay 0 -seconds_to_run 75 -nothrottle -video none -sound none -skip_gameinfo -cfg_directory "config\\validacao_cfg" -nvram_directory "config\\validacao_nvram" -pluginspath "emulador\\plugins" > "logs\\verificacao_automatica.log" 2>&1
findstr /L /C:"INPUT_VALIDATION_COMPLETE failures=0" "logs\\verificacao_automatica.log" >nul
if errorlevel 1 goto falha
for %%M in ("[LUA ERROR]" "VALIDATION_FAILURE" "NATIVE_PALETTE_CONFLICT" "NATIVE_PREFIX_INVARIANT_FAILURE") do (
    findstr /L /C:"%%~M" "logs\\verificacao_automatica.log" >nul
    if not errorlevel 1 goto falha
)
findstr /L /C:"FAIL " "logs\\verificacao_automatica.log" >nul
if not errorlevel 1 goto falha
echo VERIFICACAO AUTOMATICA PASSOU. Menu, saida segura e seis cargas conferidos.
exit /b 0
:falha
echo VERIFICACAO NAO CONFIRMADA. Envie logs\\verificacao_automatica.log para analise.
exit /b 1
"""


def assert_clean_tree(root: Path) -> None:
    for path in root.rglob("*"):
        if not path.is_file():
            continue
        relative = path.relative_to(root)
        parts = {part.casefold() for part in relative.parts}
        if parts & BAD_PATH_PARTS:
            fail(f"forbidden config/audio/BIOS path copied to output: {relative}")
        if path.suffix.casefold() in {".cfg", ".nvram", ".nv"}:
            fail(f"forbidden config artifact copied to output: {relative}")


def copy_evidence_to_stage(evidence: dict[str, list[Path]], stage_fontes: Path) -> None:
    for directory, files in evidence.items():
        for source in files:
            target = stage_fontes / "validation" / directory / source.relative_to(
                CANDIDATE / "validation" / directory
            )
            copy_file(source, target)


def assemble_stage(
    expected_sha: str,
    rom_info: dict,
    qa_paths: dict[str, Path],
    evidence: dict[str, list[Path]],
    screenshots: dict[str, Path],
    readme: str,
) -> None:
    STAGE.mkdir(parents=True)

    copy_file(CANDIDATE / "romset" / ROMSET_NAME, STAGE / "roms" / ROMSET_NAME)
    copy_file(CANDIDATE / "chips" / ROM10_NAME, STAGE / "treino" / "chips" / ROM10_NAME)
    copy_file(CANDIDATE / "mame_avalaunch_loader.lua", STAGE / "treino" / "mame_avalaunch_loader.lua")
    copy_file(CANDIDATE / "mame_v7_ui_validate.lua", STAGE / "treino" / "validar_controles.lua")
    copy_file(CANDIDATE / "mame_v7_palette_monitor.lua", STAGE / "treino" / "mame_v7_palette_monitor.lua")

    for output_name, source in screenshots.items():
        copy_file(source, STAGE / "treino" / "screenshots" / output_name)

    launcher = launcher_text().replace("\n", "\r\n").encode("ascii")
    (STAGE / "INICIAR_TREINO.bat").write_bytes(launcher)
    readme_bytes = readme.replace("\n", "\r\n").encode("utf-8")
    (STAGE / "LEIA_ME_PRIMEIRO.txt").write_bytes(readme_bytes)

    fontes = STAGE / "fontes"
    copy_file(CANDIDATE / MANIFEST_NAME, fontes / MANIFEST_NAME)
    for name in FINAL_QA_FILES:
        copy_file(qa_paths[name], fontes / name)
    for name in (
        "V7_PALETTE_FRAME_PROOF.csv",
        "SUPER_HUD_V7.csv",
    ):
        copy_file(CANDIDATE / name, fontes / name)

    for name in (
        "payload.bin",
        "payload.elf",
        "payload.o",
        "ssf2xjdi_training_cpu.bin",
        "ssf2x_training_avalaunch_v7.s",
    ):
        copy_file(CANDIDATE / name, fontes / name)
    for name in ("v7_palette_reuse_helpers.s", "v7_fast_hud_helpers.s"):
        copy_file(ROOT / "tools" / name, fontes / name)
    copy_file(ROOT / "tools" / "build_training_avalaunch_v7.py", fontes / "build_training_avalaunch_v7.py")
    copy_file(ROOT / "tools" / "package_avalaunch_v7_update.py", fontes / "package_avalaunch_v7_update.py")

    # Candidate validators are the exact scripts used by the final QA.  Root
    # v7 probes are added only when they do not collide with those copies.
    validator_dir = fontes / "validators"
    for name in CANDIDATE_VALIDATORS:
        source = CANDIDATE / name
        copy_file(source, validator_dir / source.name)
    for name in TOOL_VALIDATORS:
        source = ROOT / "tools" / name
        target = validator_dir / source.name
        if not target.exists():
            copy_file(source, target)
    for name in ("check_avalaunch_v7_pixels.py", "create_mame_v7_validators.py", "consolidate_avalaunch_v7_qa.py", "v7_menu_opaque_asset.json"):
        copy_file(ROOT / "tools" / name, validator_dir / name)

    copy_evidence_to_stage(evidence, fontes)
    (fontes / "SHA256SUMS_ROM10_V7.txt").write_text(
        f"{expected_sha}  treino/chips/{ROM10_NAME}\n"
        f"CRC32 {rom_info['rom10_crc32']}\n",
        encoding="ascii",
    )
    assert_clean_tree(STAGE)


def make_archive(expected_sha: str) -> dict:
    DELIVERY.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(
        ARCHIVE,
        "w",
        compression=zipfile.ZIP_DEFLATED,
        compresslevel=6,
    ) as archive:
        for path in sorted(STAGE.rglob("*")):
            if path.is_file():
                relative = path.relative_to(STAGE).as_posix()
                compression = zipfile.ZIP_STORED if path.suffix.casefold() == ".zip" else zipfile.ZIP_DEFLATED
                archive.write(path, relative, compress_type=compression)

    with zipfile.ZipFile(ARCHIVE) as archive:
        if archive.testzip() is not None:
            fail("final overlay ZIP has a CRC error")
        member = f"treino/chips/{ROM10_NAME}"
        if sha256(archive.read(member)) != expected_sha:
            fail("final overlay ZIP ROM10 SHA256 mismatch")
        names = archive.namelist()
        for name in names:
            parts = {part.casefold() for part in Path(name).parts}
            if parts & BAD_PATH_PARTS:
                fail(f"forbidden config/audio/BIOS path in overlay ZIP: {name}")
            if Path(name).suffix.casefold() in {".cfg", ".nvram", ".nv"}:
                fail(f"forbidden config artifact in overlay ZIP: {name}")
        required = {
            f"roms/{ROMSET_NAME}",
            f"treino/chips/{ROM10_NAME}",
            "treino/mame_avalaunch_loader.lua",
            "treino/validar_controles.lua",
            "treino/mame_v7_palette_monitor.lua",
            "treino/screenshots/HUD_V7.png",
            "treino/screenshots/MENU_V7.png",
            "treino/screenshots/HUD_V7_12.png",
            "treino/screenshots/HUD_V7_CENARIO_CLARO.png",
            "fontes/PATCH_MANIFEST_V7.json",
            "INICIAR_TREINO.bat",
        }
        if not required.issubset(names):
            fail(f"overlay ZIP missing required members: {sorted(required - set(names))}")

    return {
        "archive_bytes": ARCHIVE.stat().st_size,
        "archive_sha256": sha256(ARCHIVE.read_bytes()),
    }


def main() -> None:
    args = parse_args()
    manifest = read_manifest(args.expected_sha)
    expected_sha = str(manifest["rom10_sha256"]).lower()
    assert_fresh_outputs()
    rom_info = assert_rom10_and_romset(expected_sha, manifest)
    qa_paths, evidence = assert_final_qa()
    screenshots = selected_v7_screenshots(qa_paths["V7_RENDERED_PIXEL_PROOF.json"])
    readme = require_file(README_DRAFT).read_text(encoding="utf-8")

    copy_final_snapshot(qa_paths, evidence, screenshots, readme)
    assemble_stage(expected_sha, rom_info, qa_paths, evidence, screenshots, readme)
    archive_info = make_archive(expected_sha)

    final_validation = {
        "rom10_sha256": expected_sha,
        "rom10_crc32": rom_info["rom10_crc32"],
        "v6_rom10_sha256": rom_info["v6_rom10_sha256"],
        "payload_bytes": rom_info["payload_bytes"],
        "romset_only_changed_member": ROM10_MEMBER,
        "windows_tested_by_agent": False,
        "board_tested": False,
        "mame_version_linux_validated": "0.264",
        "mame_version_windows_validated": False,
        "board_validated": False,
        **archive_info,
    }
    (FINAL / "DELIVERY_VALIDATION_V7.json").write_text(
        json.dumps(final_validation, indent=2) + "\n", encoding="utf-8"
    )

    print("UPDATE_ZIP=" + str(ARCHIVE))
    print("UPDATE_BYTES=" + str(archive_info["archive_bytes"]))
    print("UPDATE_SHA256=" + archive_info["archive_sha256"])
    print("ROM10_SHA256=" + expected_sha)
    print("ROM10_CRC32=" + rom_info["rom10_crc32"])
    print("V6_ROM10_SHA256=" + rom_info["v6_rom10_sha256"])
    print("FINAL_SNAPSHOT=" + str(FINAL))


if __name__ == "__main__":
    main()
