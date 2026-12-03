#!/usr/bin/env bash
set -euo pipefail

ROOT=/home/ubuntu/work/ssf2x_analysis
EXP="$ROOT/prototypes/ssf2xjr1/experimental"
OUT="${TRAINING_OUT:-$ROOT/prototypes/ssf2xjr1/training_candidate_v2}"
SOURCE="${TRAINING_SOURCE:-$EXP/ssf2x_training_wrapper.s}"
BASE_BIN="$ROOT/ssf2xjr1_decrypted.bin"
BASE_ZIP="$ROOT/prototypes/ssf2xjr1/training_candidate/ssf2xjr1.zip"

mkdir -p "$OUT"
cp "$SOURCE" "$OUT/ssf2x_training_wrapper.s"
m68k-linux-gnu-as -m68000 -o "$OUT/ssf2x_training_wrapper.o" "$OUT/ssf2x_training_wrapper.s"
m68k-linux-gnu-ld -Ttext=0x380000 -e training_wrapper -o "$OUT/ssf2x_training_wrapper.elf" "$OUT/ssf2x_training_wrapper.o"
m68k-linux-gnu-objcopy -O binary "$OUT/ssf2x_training_wrapper.elf" "$OUT/ssf2x_training_wrapper.bin"

python3 - "$BASE_BIN" "$OUT/ssf2x_training_wrapper.bin" "$OUT/ssf2xjr1_training_decrypted.bin" "$OUT/ssf2x_training_wrapper.elf" <<'PY'
from pathlib import Path
import sys, subprocess
base_path, payload_path, out_path, elf_path = map(Path, sys.argv[1:])
image = bytearray(base_path.read_bytes())
payload = payload_path.read_bytes()
if len(image) != 0x400000:
    raise SystemExit(f'expected 4 MiB decoded image, got {len(image):#x}')
if len(payload) > 0x80000:
    raise SystemExit(f'payload does not fit 512 KiB ROM10: {len(payload):#x}')
old_call = bytes.fromhex('4eb900010efc')
new_call = bytes.fromhex('4eb900380000')
# Hook the second call in each branch so the original helper finishes before training writes.
for address in (0x19a8, 0x19de):
    actual = bytes(image[address:address + 6])
    if actual != old_call:
        raise SystemExit(f'unexpected callsite at {address:#x}: {actual.hex()}')
    image[address:address + 6] = new_call
symbols = {}
for line in subprocess.check_output(['m68k-linux-gnu-nm', '--defined-only', str(elf_path)], text=True).splitlines():
    parts = line.split()
    if len(parts) == 3:
        symbols[parts[2]] = int(parts[0], 16)
for name, address, original in (
    ('training_stun_gate', 0x7f06e, bytes.fromhex('4a6e01f26702')),
    ('training_input_gate', 0x1c12, bytes.fromhex('303900804000')),
    ('training_aux_input_gate', 0x1c26, bytes.fromhex('303900804010')),
    ('training_core_input_gate', 0xe9972, bytes.fromhex('303900804000')),
    ('training_core_aux_input_gate', 0xe9986, bytes.fromhex('303900804010')),
):
    if name not in symbols:
        continue
    target = symbols[name]
    if not 0x380000 <= target < 0x380000 + len(payload):
        raise SystemExit(f'{name} outside payload: {target:#x}')
    if bytes(image[address:address+len(original)]) != original:
        raise SystemExit(f'unexpected original instruction at {address:#x}')
    patch = bytes.fromhex('4ef9') + target.to_bytes(4, 'big')
    patch += bytes.fromhex('4e71') * ((len(original)-6)//2)
    image[address:address+len(original)] = patch
    print(f'additional verified hook {address:#x} -> {name} {target:#x}')
image[0x380000:0x380000 + len(payload)] = payload
out_path.write_bytes(image)
print(f'IRQ callsites 0x19A8/0x19DE; payload {len(payload)} bytes at 0x380000')
PY

(
  cd "$OUT"
  rm -f ssf2xjr1.zip ssf2xjr1_roundtrip.bin ssf2xjr1_decrypted.bin
  "$ROOT/mbdcps2_training" -e -b "$OUT/ssf2xjr1_training_decrypted.bin" -z "$BASE_ZIP" -n ssf2xjr1 -o ssf2xjr1.zip
  "$ROOT/mbdcps2_training" -d -z ssf2xjr1.zip -n ssf2xjr1 -o ssf2xjr1_roundtrip.bin
  if [[ ! -f ssf2xjr1_roundtrip.bin && -f ssf2xjr1_decrypted.bin ]]; then
    mv ssf2xjr1_decrypted.bin ssf2xjr1_roundtrip.bin
  fi
  cmp -s ssf2xjr1_training_decrypted.bin ssf2xjr1_roundtrip.bin || {
    echo 'round-trip mismatch' >&2
    exit 1
  }
  unzip -p ssf2xjr1.zip sfxj.03c > ssf2xjr1_training_ROM3.bin
  unzip -p ssf2xjr1.zip sfxj.04a > ssf2xjr1_training_ROM4.bin
  unzip -p ssf2xjr1.zip ssf2xtrain.10 > ssf2xjr1_training_ROM10.bin
  sha256sum ssf2xjr1.zip ssf2xjr1_training_decrypted.bin ssf2xjr1_training_ROM3.bin ssf2xjr1_training_ROM4.bin ssf2xjr1_training_ROM10.bin > SHA256SUMS.txt
)

echo "Candidate written to: $OUT"
