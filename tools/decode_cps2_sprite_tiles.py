#!/usr/bin/env python3
"""Render selected CPS-2 16x16 sprite tiles from the original ROM ZIP.

Uses the CPS gfx ROM interleave and cps1_layout16x16 bit offsets from MAME.
The input archive is read-only; only a labeled contact sheet is written.
"""
from __future__ import annotations
import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from decode_scroll1_tiles import load_gfx_region

BYTES_PER_SPRITE = 128


def decode_sprite(region: bytearray, code: int) -> Image.Image:
    # MAME cps1_layout16x16: planes {24,16,8,0}, X={0..7,32..39},
    # Y stride 64 bits, character increment 1024 bits (128 bytes).
    base_bit = code * BYTES_PER_SPRITE * 8
    image = Image.new("L", (16, 16), 0)
    px = image.load()
    for y in range(16):
        for x in range(16):
            x_offset = x if x < 8 else 32 + (x - 8)
            value = 0
            for plane, plane_offset in enumerate((24, 16, 8, 0)):
                bit_offset = base_bit + y * 64 + plane_offset + x_offset
                byte = region[bit_offset >> 3]
                bit = (byte >> (7 - (bit_offset & 7))) & 1
                value |= bit << plane
            px[x, y] = value * 17
    return image


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("rom_zip", type=Path)
    ap.add_argument("output", type=Path)
    ap.add_argument("--start", type=lambda x: int(x, 0), required=True)
    ap.add_argument("--end", type=lambda x: int(x, 0), required=True)
    ap.add_argument("--columns", type=int, default=12)
    ap.add_argument("--scale", type=int, default=3)
    args = ap.parse_args()
    if args.end < args.start:
        ap.error("--end must be >= --start")
    region = load_gfx_region(args.rom_zip)
    codes = range(args.start, args.end + 1)
    cell_w, cell_h = args.scale * 16 + 8, args.scale * 16 + 18
    rows = (len(codes) + args.columns - 1) // args.columns
    sheet = Image.new("RGB", (args.columns * cell_w, rows * cell_h), (24, 27, 34))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()
    for i, code in enumerate(codes):
        col, row = i % args.columns, i // args.columns
        x, y = col * cell_w, row * cell_h
        draw.text((x + 2, y + 1), f"{code:04X}", font=font, fill=(230, 230, 230))
        tile = decode_sprite(region, code).resize((16 * args.scale, 16 * args.scale), Image.Resampling.NEAREST)
        rgb = Image.new("RGB", tile.size)
        src, dst = tile.load(), rgb.load()
        for ty in range(tile.height):
            for tx in range(tile.width):
                v = src[tx, ty]
                dst[tx, ty] = (v, v, v)
        sheet.paste(rgb, (x + 2, y + 15))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(args.output)
    print(args.output)

if __name__ == "__main__":
    main()
