# SSF2X Super Afterimage Transparency Review

**Scope:** read-only review of the original SSF2X Japan 940223 disassembly and the packaged MAME 0.264 CPS-2 renderer. No ROM, prototype, or existing source was changed.

## Bottom line

The blue Super afterimages do **not** establish that CPS2 has a fractional-alpha sprite mode. The native CPS2 sprite path demonstrated here is an indexed, transparent-pen/priority renderer, not an RGB alpha-compositing path. A blue, dark, or sparse indexed sprite can therefore look translucent in a screenshot or during motion without being produced by real per-pixel alpha.

That does **not** prove the exact Super afterimage effect is palette-only, dithered, or frame-flickered. The state-specific afterimage object creation was not fully traced. The safe conclusion is narrower: the normal CPS2 sprite renderer supplies palette-indexed pixels and transparent-pen handling; it does not blend a sprite pixel with the destination through a fractional-alpha operation in the path examined.

## Confirmed MAME renderer evidence

The MAME 0.264 symbol table contains:

- `cps2_state::screen_update_cps2`: symbol address `0x009F8EF0`.
- `cps2_state::render_layers`: symbol address `0x009F9170`.
- `gfx_element::prio_transpen(bitmap_ind16&, ...)`: symbol address `0x051B09A0`.
- Separate RGB paths exist, including `gfx_element::alpha(bitmap_rgb32&, ...)` at `0x051AAFB0` and `gfx_element::prio_alpha(bitmap_rgb32&, ...)` at `0x051B45B0`.

The saved disassembly of `render_layers` resolves the CPS-2 layer/sprite path through the indexed `prio_transpen(bitmap_ind16&, ...)` primitive. The examined primitive performs the relevant operations as follows:

1. Reads the source graphic as an indexed byte.
2. Compares that source index with the transparent-pen argument; in the CPS-2 path this is the normal pen-15 transparent-pixel convention.
3. Applies the priority-mask test.
4. Writes a palette-indexed word to the indexed destination bitmap (`mov word ptr [...]` in the inner loop).
5. Does not read the destination RGB value and calculate an alpha-weighted mixture.

The separate `alpha`/`prio_alpha` symbols are not evidence that the CPS2 sprite path uses them. They are distinct renderer entry points, while the CPS2 sprite path observed in `render_layers` resolves to `prio_transpen`.

Therefore the native path can account for:

- transparent pen 15 holes;
- palette selection/recoloring, including dark blue afterimage colors;
- priority ordering and masking;
- ordinary indexed sprite pixels.

It does not, in the demonstrated path, account for a true 25%/50%/75% RGB blend of sprite and background.

## Confirmed ROM evidence and limitation

`0x787E6` is not itself a palette-alpha routine or a complete afterimage allocator. It is a command/state gate. It writes candidate command values to local field `fp+0x127` (`2`, `12`, `4`, then `6`/`8` or `8`/`10` depending on `fp+0x188`), calls the helper predicates around `0x7AFFE`, `0x7B008`, `0x7B01C`, `0x7B032`, and `0x7B332`, and returns `D0=1` or `D0=0`.

The routine is called from these actor-state handlers:

- `0x8053A`: calls `0x787E6`; on the accepted branch dispatches to `0x7884A`; the alternate branch increments the object/effect counter at `A5+0x0DE2`, clears the current object flag at `object+0x4A`, and calls `0x7CBA`.
- `0x8167C`: calls `0x787E6`; accepted state goes to `0x7884A`, while the alternate branch updates the current object and animation/frame selection.
- `0x8453A`: calls `0x787E6`; accepted state goes to `0x7884A`, while the alternate branch updates the current object, selects frame/animation value `0x40`, and calls `0x7CBA`.

The nearby native object/effect path is visible at `0x8061E`: it marks an object active (`object+0x00=1`), sets type/control fields (`object+0x20=8`, `object+0x21=fp+0xA3`), copies position to `object+0x06`/`+0x0A`, copies `fp+0x12` to `object+0x12`, then uses `0x7D24` and the `0x7A72` queue writer. `0x7A72` writes three longwords into the 16-byte ring records at `A5-0x8A7E`, advancing the ring pointer modulo `0x0FF0`.

These addresses establish the command/object plumbing, but I did **not** prove which exact record is the Super afterimage record, nor identify a dedicated afterimage palette table/bit. In particular, `0x787E6` should not be described as “the alpha routine,” and the nearby object writes should not be relabeled as the afterimage spawn without a frame-by-frame object-RAM trace.

## Interpretation of the blue “transparent” appearance

The strongest supported interpretation is that the afterimage uses ordinary indexed sprite rendering with a blue/dark palette selection and transparent pen 15 for the sprite’s empty pixels. Its apparent translucency may be visual perception from sparse/dark indexed pixels, motion, or display/capture persistence. A palette recolor is consistent with the renderer proof; actual fractional alpha, deliberate dithering, and deliberate frame flicker remain unconfirmed here.

Do not claim that the effect is impossible to make visually translucent. Claim only that it is not evidence for a reusable CPS2 fractional-alpha primitive. A decisive visual test is frame stepping: capture each frame of the Super afterimage at native scale, then compare a fixed shadow pixel with the background. A pixel that alternates between discrete palette colors/absence across frames is not proof of alpha. A stable intermediate RGB value on one frame would require a separate alpha/blend explanation, which the examined native sprite path does not provide.

## Menu decision

Keep the existing v5 black-menu decision. The original afterimage renderer does not provide a general “dark translucent rectangle” operation that can be reused by selecting an alpha value. With ROM10-only code and existing GFX, a menu window can be opaque black, or it can use a preexisting graphic/pattern if one is intentionally selected; it cannot be assumed to become a uniform dark translucent panel merely because the game’s blue afterimages look transparent. The already validated black screen/menu implementation is therefore not contradicted by the afterimage appearance.

## Practical MAME screenshot verification

1. Use the existing Boxer Super input sequence and stop on the first afterimage.
2. Use frame advance or one screenshot per frame rather than a normal-speed screenshot.
3. Inspect a fixed afterimage pixel over the gameplay background and compare its RGB value with the indexed palette entries visible in the same frame.
4. Repeat with the emulator’s normal display and with screenshots taken at native scale. If the apparent transparency changes with stepping, scaling, or display persistence while the sprite pixels remain discrete, that is a visual/temporal artifact rather than proof of alpha.

No new engineering change to v5 is warranted by the blue afterimages alone.
