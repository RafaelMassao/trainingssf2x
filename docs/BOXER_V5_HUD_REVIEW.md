# SSF2X Boxer HUD v5 review (read-only)

Date: 2026-11-21  
Scope: `ssf2xjr1` / ROM10 Avalaunch v4 only. No ROM, prototype, or existing script was modified. The only workspace artifact added by this review is this note.

## Verdict

The v4 HUD reads are correct. All six counters are **single-byte raw reads**; there is no word-width, byte-order, address, or clamp bug in `draw_boxer_hud`. The missing-looking `10`/`12` is caused by the Crazy Buffalo input sequence being too short/too quickly punched, plus the fact that those states are transient. The current decimal renderer intentionally displays three digits, so states 10 and 12 appear as `010` and `012`, not as two-character `10` and `12`.

The current validation script proves only the charged values (and only checks the first three counters): `mame_avalaunch_input_validate.lua:76-79` reads all six with `read_u8`-equivalent `b()`, but asserts only `GS/GU/BH == 4`. It never drives or asserts Crazy Buffalo states `0x0A` and `0x0C`.

## Exact six reads

For P1, the actor base is `0xFF844E`; the six fields are:

| HUD label | Address | Actor-base offset | v4 source read |
|---|---:|---:|---|
| Ground Straight | `0xFF84CE` | `+0x80` | `lea 0x00CE(%a2),%a0` |
| Ground Upper | `0xFF84D6` | `+0x88` | `lea 0x00D6(%a2),%a0` |
| Buffalo Headbutt | `0xFF850E` | `+0xC0` | `lea 0x010E(%a2),%a0` |
| Straight | `0xFF852B` | `+0xDD` | `lea 0x012B(%a2),%a0` |
| Upper Dash | `0xFF8524` | `+0xD6` | `lea 0x0124(%a2),%a0` |
| Crazy Buffalo | `0xFF8522` | `+0xD4` | `lea 0x0122(%a2),%a0` |

`draw_boxer_hud` selects `a2 = 0xFF8400` for P1 and `a2 = 0xFF8800` for P2 (`ssf2x_training_avalaunch_v4.s:592-609`), so P2 is exactly P1 `+0x400`: `FF88CE`, `FF88D6`, `FF890E`, `FF892B`, `FF8924`, `FF8922`.

The v4 source reads each field with `move.b (%a0),%d2` in `draw_decimal_byte` (`ssf2x_training_avalaunch_v4.s:701-705`). Therefore the correct implementation is a byte read (`read_u8`/`rb`), not `read_u16`, and no endian swap or masking is needed. Pof's direct HUD code independently uses `memory.readbyte` at exactly these six P1 addresses (`pof-ssf2x-training2020.lua:211-216`) and the same addresses plus `p2` for P2 (`:349-354`).

The v4 visual order is `GS, GU, BH, ST, UD, CB`; Pof's visual order is `GS, GU, ST, UD, BH, CB`. That ordering difference is cosmetic only; the address-to-label mapping above is correct. Do not reorder reads to fix the 10/12 issue.

## Decimal transformation and rendering

`draw_decimal_byte` performs an ordinary unsigned decimal conversion:

1. `DIVU #100` obtains the hundreds quotient and remainder.
2. `DIVU #10` obtains the tens quotient and ones remainder.
3. It emits all three digits through `emit_char` (`ssf2x_training_avalaunch_v4.s:701-723`).

There is no clamp at 8, no signed interpretation, and no byte-order operation. For example:

```text
raw 2  -> 002
raw 4  -> 004
raw 8  -> 008
raw 10 -> 010
raw 12 -> 012
```

Thus, if the intended visual is literally `10`/`12` without a leading zero, that would be a separate cosmetic formatter change; it is not necessary to make states 10/12 readable and is not an address/read fix.

## ROM/state evidence

The decrypted ROM disassembly contains the Crazy Buffalo command-state dispatch around `0x787E6-0x78846`:

- `0x787F2`: `moveb #12,%fp@(295)` followed by a state test;
- `0x78810`: `moveb #6,%fp@(295)`;
- `0x7881C`: `moveb #8,%fp@(295)`;
- `0x78836`: `moveb #10,%fp@(295)` followed by a state test.

So the ROM does explicitly use state values `0x0A` and `0x0C`; they are not FBNeo-only labels. The live MAME run below confirms that the per-player Crazy Buffalo byte at `0xFF8522` receives those values in the intended command sequence.

## Input-only MAME reproduction

Tested against the preserved v4 ROM10 loader with MAME 0.264. The probe used only physical P1 coin/start/direction/LP inputs and read RAM; it did not write gameplay RAM or ROM.

Assume Boxer is P1 on the left and therefore `Left = back`, `Right = forward`. Reverse the directions if Boxer is facing the other way.

1. Select Boxer and enter a live fight.
2. Hold **Back** until the charged counters are at `04` (the test held it for 76 frames; a normal charge hold is sufficient).
3. Hold **Forward** for about 4 frames. Crazy Buffalo progresses through `06` and `08`.
4. Hold **Back** for about 4 frames. The Crazy Buffalo byte reaches `0A`.
5. Hold **Forward** for one frame **without pressing punch**. On the next game frame it reaches `0C`.
6. While still holding Forward, press **LP** on the following frame. The move activates; release inputs after a few frames.

Observed P1 `FF8522` timeline from the clean run:

```text
charged:       04
forward phase: 06 -> 08
back phase:    0A
final forward: 0C
LP:            activation/reset follows
```

More precisely, the run logged `CB=0A` at probe frame 2521, `CB=0C` at frame 2525, and activation/reset beginning on the next frame after LP. The `0A` and `0C` windows are short; a normal-speed screenshot can easily miss them. To inspect them reliably, use MAME frame advance/slow motion or log the bytes every frame. Pressing LP simultaneously with the first final Forward frame can activate directly and skip the visible `0C` sample.

The standard Pof/FBNeo walk-super addon describes the same state meanings: `4` ready, `6/8` part 1, `10` part 2/back, and `12` part 3/forward (`walkSuper.lua:75-130` and `:163-209`).

## Actionable conclusion

No HUD address/read/width/endianness fix is required. Preserve the six v4 reads exactly as currently implemented. For a validation update, add a frame-by-frame readback test for `FF8522` that asserts the sequence `04 -> 06/08 -> 0A -> 0C`, using the input timing above and LP only after the one-frame final-forward gap. If desired later, change only the formatter to suppress the hundreds digit when the value is below 100; that would change `004`/`010`/`012` to `4`/`10`/`12`, but it is unrelated to the missing state values.

Integrity check during this review: the preserved validated v4 source and candidate v4 source retained the same SHA-256 (`b72f2b70ff338b09c8df68dcd1849273b019338343300c2ac08bafb14796c12b`); the preserved ROM10 chip was not edited.
