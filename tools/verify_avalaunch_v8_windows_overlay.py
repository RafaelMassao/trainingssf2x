#!/usr/bin/env python3
"""Verify the v8 Windows overlay by extracting it over a copied v4 package.

This verifier is intentionally separate from the v8 builder/packager.  It does
not create the v8 stage, create/overwrite the v8 validated snapshot, or execute
Windows ``mame.exe``/the packaged BAT.  When the v8 ZIP exists, it validates
its CRCs and ROM10-only ROMset diff against v7, extracts it over a fresh copy
of the complete v4 Windows tree whose path contains spaces, preserves the real
QA cfg/NVRAM fixture, and runs only the packaged UI Lua with Linux MAME 0.264.
"""
from __future__ import annotations

import binascii
import hashlib
import io
import json
import shutil
import subprocess
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]

ARCHIVE = ROOT / "delivery/avalaunch_v8/SSF2X_AVALAUNCH_V8_ATUALIZACAO_MAME0264.zip"
V7_ARCHIVE = ROOT / "delivery/avalaunch_v7/SSF2X_AVALAUNCH_V7_ATUALIZACAO_MAME0264.zip"
BASE = ROOT / "windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS"
CONFIG_FIXTURE = (
    ROOT
    / "windows_v4_build/teste extraido com espacos/SSF2X_AVALAUNCH_V4_WINDOWS/config"
)

# These names intentionally do not overlap the v7 verifier's extraction path.
TEST = Path("/tmp/SSF2X v8 validacao Windows com espacos")
V7_TEST = Path("/tmp/SSF2X v7 validacao Windows com espacos")

# These are the v8 builder's stage/snapshot paths.  This verifier records them
# as build assumptions only; it never creates or writes either path.
STAGE = ROOT / "windows_v8_update_build"
FINAL = ROOT / "prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated"
PROOF = ROOT / "delivery/avalaunch_v8/V8_EXTRACTED_PACKAGE_PROOF.json"

MAME = Path("/usr/games/mame")
ROMSET_NAME = "ssf2xjr1d.zip"
ROM10_NAME = "ssf2xjdi_training.10"
ROM10_MEMBER = ROM10_NAME
ROM10_SHA256 = "7dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10"
V7_ROM10_SHA256 = "f95d10635b2ab03a23a62b052cee9234ed367e491d3987427025a36a353a1f5d"

REQUIRED_MEMBERS = {
    f"roms/{ROMSET_NAME}",
    f"treino/chips/{ROM10_NAME}",
    "treino/mame_avalaunch_loader.lua",
    "treino/mame_v8_palette_monitor.lua",
    "treino/validar_controles.lua",
    "INICIAR_TREINO.bat",
}
FORBIDDEN_ZIP_PARTS = {"config", "cfg", "nvram", "eeprom"}
FORBIDDEN_ZIP_SUFFIXES = {".cfg", ".nvram", ".nv"}
EXPECTED_FIXTURE_FILES = {
    "validacao_cfg/default.cfg",
    "validacao_cfg/ssf2xjr1d.cfg",
    "validacao_nvram/ssf2xjr1d/eeprom",
}
FORBIDDEN_LOG_TOKENS = (
    "LUA ERROR",
    "VALIDATION_FAILURE",
    "NATIVE_PALETTE_CONFLICT",
    "NATIVE_PREFIX_INVARIANT_FAILURE",
)


def fail(message: str) -> None:
    raise AssertionError(message)


def require_file(path: Path) -> Path:
    if not path.is_file():
        fail(f"missing required file: {path}")
    return path


def require_dir(path: Path) -> Path:
    if not path.is_dir():
        fail(f"missing required directory: {path}")
    return path


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def config_digests(root: Path) -> dict[str, str]:
    config = root / "config"
    return {
        str(path.relative_to(config)): digest(path)
        for path in sorted(config.rglob("*"))
        if path.is_file()
    }


def normalized_member(name: str) -> str:
    """Normalize ZIP separators for path-safety and forbidden-name checks."""
    return name.replace("\\", "/")


def member_parts(name: str) -> tuple[str, ...]:
    return PurePosixPath(normalized_member(name)).parts


def assert_safe_members(names: list[str]) -> None:
    for name in names:
        normalized = normalized_member(name)
        parts = member_parts(name)
        if normalized.startswith("/") or ".." in parts:
            fail(f"unsafe absolute/traversal ZIP member: {name!r}")
        if parts and ":" in parts[0]:
            fail(f"unsafe drive-qualified ZIP member: {name!r}")


def assert_no_config_or_eeprom_members(names: list[str], where: str) -> None:
    for name in names:
        parts = {part.casefold() for part in member_parts(name)}
        suffix = PurePosixPath(normalized_member(name)).suffix.casefold()
        if parts & FORBIDDEN_ZIP_PARTS or suffix in FORBIDDEN_ZIP_SUFFIXES:
            fail(f"forbidden cfg/NVRAM/EEPROM member in {where}: {name}")


def nested_romset_diff(v8_outer: zipfile.ZipFile, v7_outer: zipfile.ZipFile) -> dict[str, object]:
    """Require the nested ROMsets to differ from v7 in ROM10 only."""
    nested_name = f"roms/{ROMSET_NAME}"
    try:
        v8_bytes = v8_outer.read(nested_name)
        v7_bytes = v7_outer.read(nested_name)
    except KeyError as exc:
        fail(f"missing nested ROMset member: {exc}")

    with zipfile.ZipFile(io.BytesIO(v8_bytes)) as v8_romset, zipfile.ZipFile(
        io.BytesIO(v7_bytes)
    ) as v7_romset:
        if v8_romset.testzip() is not None:
            fail("v8 nested ROMset has a CRC error")
        if v7_romset.testzip() is not None:
            fail("v7 nested ROMset has a CRC error")
        assert_safe_members(v8_romset.namelist())
        assert_safe_members(v7_romset.namelist())
        assert_no_config_or_eeprom_members(v8_romset.namelist(), "v8 nested ROMset")
        assert_no_config_or_eeprom_members(v7_romset.namelist(), "v7 nested ROMset")

        if set(v8_romset.namelist()) != set(v7_romset.namelist()):
            fail("v8 nested ROMset member set differs from v7")
        changed = [
            name
            for name in sorted(v8_romset.namelist())
            if v8_romset.read(name) != v7_romset.read(name)
        ]
        if changed != [ROM10_MEMBER]:
            fail(f"only ROM10 may differ from v7; changed members={changed!r}")

        rom10 = v8_romset.read(ROM10_MEMBER)
        old_rom10 = v7_romset.read(ROM10_MEMBER)
        if sha256(rom10) != ROM10_SHA256:
            fail("v8 nested ROMset ROM10 SHA256 does not match the current V8 hash")
        if sha256(old_rom10) != V7_ROM10_SHA256:
            fail("v7 nested ROMset ROM10 SHA256 does not match the V7 baseline hash")
        if rom10 == old_rom10:
            fail("v8 nested ROMset ROM10 unexpectedly equals v7 ROM10")

        return {
            "romset_changed_members_vs_v7": changed,
            "rom10_sha256": sha256(rom10),
            "v7_rom10_sha256": sha256(old_rom10),
            "rom10_crc32": f"{binascii.crc32(rom10) & 0xffffffff:08x}",
            "v7_rom10_crc32": f"{binascii.crc32(old_rom10) & 0xffffffff:08x}",
        }


def assert_archive_payload() -> tuple[dict[str, object], list[str]]:
    """Validate the V8 overlay and compare its nested ROMset with V7."""
    require_file(ARCHIVE)
    require_file(V7_ARCHIVE)
    if ARCHIVE == V7_ARCHIVE:
        fail("V8 archive path unexpectedly aliases the V7 archive")

    with zipfile.ZipFile(ARCHIVE) as archive, zipfile.ZipFile(V7_ARCHIVE) as v7_archive:
        if archive.testzip() is not None:
            fail("v8 overlay ZIP has a CRC error")
        if v7_archive.testzip() is not None:
            fail("v7 overlay ZIP has a CRC error")

        names = archive.namelist()
        v7_names = v7_archive.namelist()
        assert_safe_members(names)
        assert_safe_members(v7_names)
        assert_no_config_or_eeprom_members(names, "v8 overlay ZIP")
        assert_no_config_or_eeprom_members(v7_names, "v7 overlay ZIP")

        missing = sorted(REQUIRED_MEMBERS - set(names))
        if missing:
            fail(f"v8 overlay ZIP is missing required members: {missing}")

        outer_rom10 = archive.read(f"treino/chips/{ROM10_NAME}")
        if sha256(outer_rom10) != ROM10_SHA256:
            fail("v8 overlay ROM10 SHA256 does not match the current V8 hash")
        if sha256(v7_archive.read(f"treino/chips/{ROM10_NAME}")) != V7_ROM10_SHA256:
            fail("v7 overlay ROM10 SHA256 does not match the V7 baseline hash")

        ui = archive.read("treino/validar_controles.lua").decode("utf-8")
        if "mame_avalaunch_loader.lua" not in ui:
            fail("packaged V8 UI validator does not invoke the Avalaunch loader")
        if "mame_v8_palette_monitor.lua" not in ui:
            fail("packaged V8 UI validator does not invoke the V8 palette monitor")

        launcher = archive.read("INICIAR_TREINO.bat").decode("utf-8", errors="replace")
        if "Avalaunch v8" not in launcher or "-sound none" not in launcher:
            fail("packaged launcher is not the expected V8 silent overlay launcher")

        optional_direction_members = [
            name
            for name in names
            if PurePosixPath(normalized_member(name)).name
            == "mame_v8_direction_validate.lua"
        ]
        rom_info = nested_romset_diff(archive, v7_archive)
        if archive.read(f"roms/{ROMSET_NAME}") == v7_archive.read(f"roms/{ROMSET_NAME}"):
            fail("v8 outer ROMset unexpectedly equals v7 outer ROMset")

        # The duplicate ROM10 in the overlay and the ROMset must agree.
        with zipfile.ZipFile(io.BytesIO(archive.read(f"roms/{ROMSET_NAME}"))) as romset:
            if outer_rom10 != romset.read(ROM10_MEMBER):
                fail("overlay ROM10 and nested ROMset ROM10 disagree")

    return rom_info, optional_direction_members


def assert_fixture_preserved(before: dict[str, str], root: Path, when: str) -> None:
    after = config_digests(root)
    if after != before:
        fail(f"real QA cfg/NVRAM fixture changed {when}")


def run_bundled_ui() -> tuple[list[str], str]:
    """Run only the packaged UI script with Linux MAME 0.264."""
    require_file(MAME)
    version_probe = subprocess.run(
        [str(MAME), "-version"],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=30,
        check=False,
    )
    version_text = version_probe.stdout
    if version_probe.returncode != 0 or "0.264" not in version_text:
        fail(f"expected Linux MAME 0.264, got: {version_text.strip()!r}")

    qa = TEST / "_qa_v8_linux"
    qa.mkdir()
    (qa / "cfg").mkdir()
    (qa / "nvram").mkdir()
    (TEST / "treino/screenshots").mkdir(parents=True, exist_ok=True)

    # The UI source reaches mame_avalaunch_loader.lua and
    # mame_v8_palette_monitor.lua itself.  120 seconds is longer than the UI
    # validator's f>4200 (~70 seconds at 60 Hz) timeout; the V8 direction probe
    # is deliberately not run here because it is an optional extra validator.
    command = [
        str(MAME),
        "ssf2xjr1d",
        "-rompath",
        str(TEST / "roms") + ";" + str(TEST / "dependencia_HLE_SEM_SOM_NAO_GRAVAR"),
        "-cfg_directory",
        str(qa / "cfg"),
        "-nvram_directory",
        str(qa / "nvram"),
        "-autoboot_script",
        str(TEST / "treino/validar_controles.lua"),
        "-autoboot_delay",
        "0",
        "-nothrottle",
        "-video",
        "none",
        "-sound",
        "none",
        "-skip_gameinfo",
        "-seconds_to_run",
        "120",
    ]
    log_path = qa / "packaged-ui-validator.log"
    with log_path.open("w", encoding="utf-8") as log:
        try:
            result = subprocess.run(
                command,
                cwd=TEST,
                stdout=log,
                stderr=subprocess.STDOUT,
                timeout=180,
                check=False,
            )
        except subprocess.TimeoutExpired as exc:
            fail(f"packaged V8 UI validator timed out after 180 seconds: {exc}")

    text = log_path.read_text(encoding="utf-8", errors="replace")
    if result.returncode != 0:
        fail(f"packaged V8 UI validator returned {result.returncode}")
    if "INPUT_VALIDATION_COMPLETE failures=0" not in text:
        fail("packaged V8 UI validator did not report failures=0")
    if any(token in text for token in FORBIDDEN_LOG_TOKENS):
        fail("packaged V8 UI validator log contains a forbidden failure token")
    if "\nFAIL " in text or text.startswith("FAIL "):
        fail("packaged V8 UI validator log contains FAIL output")
    return command, text


def main() -> None:
    if TEST == V7_TEST:
        fail("V8 extraction path aliases the V7 extraction path")
    if STAGE == ROOT / "windows_v7_update_build" or FINAL == ROOT / "prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated":
        fail("V8 stage/final path aliases a V7 path")
    if TEST.exists():
        fail(f"refusing to overwrite existing V8 extraction test tree: {TEST}")
    require_dir(BASE)
    require_dir(CONFIG_FIXTURE)

    rom_info, optional_direction_members = assert_archive_payload()

    # This is the same real fixture used by the V7 verifier: two MAME cfg
    # files plus the real ssf2xjr1d EEPROM, copied before ZIP extraction.
    shutil.copytree(BASE, TEST)
    shutil.copytree(CONFIG_FIXTURE, TEST / "config", dirs_exist_ok=True)
    before = config_digests(TEST)
    if len(before) < 3:
        fail(f"expected at least three real cfg/NVRAM fixture files, got {len(before)}")
    if not EXPECTED_FIXTURE_FILES.issubset(before):
        fail(f"required real QA fixture files are missing: {sorted(EXPECTED_FIXTURE_FILES - set(before))}")

    # No polling: archive existence was checked once by assert_archive_payload.
    with zipfile.ZipFile(ARCHIVE) as archive:
        archive.extractall(TEST)
    assert_fixture_preserved(before, TEST, "after ZIP extraction")

    command, text = run_bundled_ui()
    assert_fixture_preserved(before, TEST, "after Linux MAME UI validation")

    proof = {
        "rom10_sha256": ROM10_SHA256,
        "v7_rom10_sha256": V7_ROM10_SHA256,
        "rom10_crc32": rom_info["rom10_crc32"],
        "v7_rom10_crc32": rom_info["v7_rom10_crc32"],
        "romset_changed_members_vs_v7": rom_info["romset_changed_members_vs_v7"],
        "archive_sha256": digest(ARCHIVE),
        "zip_crc_pass": True,
        "nested_romset_crc_pass": True,
        "zip_contains_cfg_or_eeprom": False,
        "extracted_over_full_windows_v4_copy": True,
        "path_with_spaces": str(TEST),
        "existing_config_files_preserved": len(before),
        "preserved_config_files": sorted(before),
        "bundled_ui_validator_passed": True,
        "bundled_loader_invoked_by_ui": True,
        "bundled_v8_monitor_invoked_by_ui": True,
        "optional_direction_validator_members": optional_direction_members,
        "optional_direction_validator_executed": False,
        "mame_command": command,
        "execution_platform": "Linux MAME 0.264",
        "windows_executable_tested": False,
        "windows_bat_tested": False,
        "board_tested": False,
        "v8_stage_path_assumption": str(STAGE),
        "v8_final_snapshot_path_assumption": str(FINAL),
        "stage_created_by_verifier": False,
        "final_snapshot_created_by_verifier": False,
        "final_zip_created_by_verifier": False,
    }
    PROOF.parent.mkdir(parents=True, exist_ok=True)
    PROOF.write_text(json.dumps(proof, indent=2) + "\n", encoding="utf-8")
    print("V8_ZIP_CRC_ROM10_DIFF_AND_EXISTING_CONFIG_PRESERVATION_PASS", flush=True)
    print("V8_EXTRACTED_PACKAGE_PASS " + json.dumps(proof), flush=True)
    print(text[-1800:], flush=True)


if __name__ == "__main__":
    main()
