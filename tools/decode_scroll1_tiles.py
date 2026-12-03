#!/usr/bin/env python3
"""Decode CPS-2 Scroll 1 8x8 tiles from the user's ssf2xj ZIP.

ROM interleaving and graphics layouts follow the MAME cps1.cpp / cps1_v.cpp
CPS driver. The user's ZIP is read-only; only PNG contact sheets are written.
"""
from __future__ import annotations
import argparse
import zipfile
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROM_LAYOUT = [
    ("sfx.13m", 0x000000), ("sfx.15m", 0x000002),
    ("sfx.17m", 0x000004), ("sfx.19m", 0x000006),
    ("sfx.14m", 0x800000), ("sfx.16m", 0x800002),
    ("sfx.18m", 0x800004), ("sfx.20m", 0x800006),
    ("sfx.21m", 0xC00000), ("sfx.23m", 0xC00002),
    ("sfx.25m", 0xC00004), ("sfx.27m", 0xC00006),
]
REGION_SIZE = 0x1000000
SCROLL1_BANK_BASE = 0x20000  # CPS-2 mapper bank 1, measured in 8x8 tile codes
BYTES_PER_TILE = 64          # MAME cps1_layout8x8 char increment


def load_gfx_region(zip_path: Path) -> bytearray:
    region = bytearray(REGION_SIZE)
    with zipfile.ZipFile(zip_path) as zf:
        names = set(zf.namelist())
        for name, base in ROM_LAYOUT:
            if name not in names:
                raise FileNotFoundError(f"ROM member missing from ZIP: {name}")
            data = zf.read(name)
            if len(data) % 2:
                raise ValueError(f"Word-interleaved ROM has odd byte length: {name}")
            # MAME ROM_LOAD64_WORD: write each source word, then skip 6 bytes.
            for src in range(0, len(data), 2):
                dst = base + (src // 2) * 8
                region[dst:dst + 2] = data[src:src + 2]
    return region


def bit_at(region: bytearray, bit_offset: int) -> int:
    byte = region[bit_offset >> 3]
    return (byte >> (7 - (bit_offset & 7))) & 1


def decode_tile(region: bytearray, tile_code: int, half: int) -> Image.Image:
    # MAME gfx layout: planes {24,16,8,0}; X {0..7} or {32..39};
    # Y stride 64 bits; char increment 512 bits (64 bytes).
    code = SCROLL1_BANK_BASE + tile_code
    base_bit = code * BYTES_PER_TILE * 8
    x_start = 0 if half == 0 else 32
    plane_offsets = (24, 16, 8, 0)
    image = Image.new("L", (8, 8), 0)
    px = image.load()
    for y in range(8):
        for x in range(8):
            value = 0
            for plane, plane_offset in enumerate(plane_offsets):
                value |= bit_at(region, base_bit + y * 64 + plane_offset + x_start + x) << plane
            px[x, y] = value * 17
    return image


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("rom_zip", type=Path, help="Original ssf2xj.zip; read-only")
    ap.add_argument("output_dir", type=Path)
    ap.add_argument("--start", type=lambda x: int(x, 0), default=0x05A0)
    ap.add_argument("--end", type=lambda x: int(x, 0), default=0x067F)
    ap.add_argument("--columns", type=int, default=16)
    args = ap.parse_args()
    if args.end < args.start:
        ap.error("--end must be >= --start")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    region = load_gfx_region(args.rom_zip)
    codes = list(range(args.start, args.end + 1))
    cell_w, cell_h, scale = 40, 48, 4
    rows = (len(codes) + args.columns - 1) // args.columns
    font = ImageFont.load_default()
    for half in (0, 1):
        sheet = Image.new("RGB", (args.columns * cell_w, rows * cell_h), (24, 27, 34))
        draw = ImageDraw.Draw(sheet)
        for i, code in enumerate(codes):
            col, row = i % args.columns, i // args.columns
            x, y = col * cell_w, row * cell_h
            draw.text((x + 1, y + 1), f"{code:04X}", font=font, fill=(230, 230, 230))
            tile = decode_tile(region, code, half).resize((8 * scale, 8 * scale), Image.Resampling.NEAREST)
            # Keep the bitplane values visible without assuming the in-game palette.
            rgb = Image.new("RGB", tile.size)
            pix = rgb.load()
            for ty in range(tile.height):
                for tx in range(tile.width):
                    v = tile.getpixel((tx, ty))
                    pix[tx, ty] = (v, v, v)
            sheet.paste(rgb, (x + 1, y + 13))
        out = args.output_dir / f"scroll1-8x8-half{half}-{args.start:04x}-{args.end:04x}.png"
        sheet.save(out)
        print(out)

if __name__ == "__main__":
    main()
