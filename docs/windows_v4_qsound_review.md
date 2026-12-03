# MAME 0.264 QSound HLE review for the Windows v4 bundle

## Conclusion

`dl-1425.bin` is **runtime audio data**, not an audit-only ROM declaration. MAME 0.264’s QSound HLE is implemented in C++, but it reads the DSP ROM region while generating samples. The zero-filled `dl-1425.bin` in the existing `qsound_hle.zip` therefore cannot support an audio-verified result. Keep it only as a clearly labelled headless-smoke-test dependency, if it is retained at all; require the user’s genuine `qsound_hle.zip` for any audio claim, and do not distribute or imply that the zero file is an authentic BIOS.

## Source trace

1. **The CPS2 path really instantiates the HLE device.** In `qsound.h`, unless `QSOUND_LLE` is enabled, MAME aliases `qsound_device` to `qsound_hle_device` and `QSOUND` to `QSOUND_HLE` [1]. The CPS2 machine configuration calls `QSOUND(config, m_qsound)` and routes its two outputs to the speakers [2]. The `dead_cps2` configuration used by `ssf2xjr1d` first calls `cps2(config)` and only changes the main-CPU address map [3]; it does not remove QSound. The ROM block for `ssf2xjr1d` separately declares the Z80 `audiocpu` region and the `qsound` sample region [4]. The driver entry identifies this set as the Japan 940223 Phoenix Edition bootleg [5].

2. **The HLE declares an internal DSP ROM with a specific dump identity.** `qsoundhle.cpp` defines a `dsp` region of `0x2000` bytes and loads `dl-1425.bin` with `CRC(d6cf5ef5)` and `SHA1(555f50fe5cdf127619da7d854c03f4a244a0c501)`; the `ROM_IGNORE(0x4000)` is part of the tagged MAME load definition [6]. `device_rom_region()` returns this device ROM definition [7]. The official checksum is not the placeholder’s `CRC(6ebed2ee)`.

3. **The HLE holds and reads the DSP region at runtime.** The header declares `required_region_ptr<uint16_t> m_dsp_rom` and defines `read_dsp_rom(addr)` as `m_dsp_rom[addr & 0xfff]` [8]. The implementation reads that data when refreshing both FIR filter modes [9], while updating ADPCM step size [10], and while applying the dry/wet pan tables for the normal audio path [11]. Thus, the HLE does not execute the dumped DSP program as a CPU; it emulates the algorithm in C++, with compiled-in state/table addresses, but the coefficient and lookup-table contents come from `dl-1425.bin`.

4. **The game’s QSound samples are a different region.** `read_sample()` obtains sample bytes through the device ROM interface [12]. In the `ssf2xjr1d` ROM definition, the separate `qsound` region contains `sfx.11m` and `sfx.12m` [4]. The internal `dsp` region used by the HLE is therefore distinct from the game’s QSound sample ROMs and from the Z80 audio program.

## Bundle and test decision

- **Audio-verified bundle:** require the genuine MAME-matching `qsound_hle.zip` supplied by the user or obtained by the user through a lawful personal dump/source. Do not label audio as verified when the startup log reports the placeholder checksum.
- **Headless-only smoke tests:** a zero placeholder may be isolated and labelled as an invalid test dependency solely to reproduce non-audio boot/input tests. It must be described as synthetic, not as a BIOS dump, and must never be written to a physical board. Those tests remain “audio not validated.”
- **Windows portability:** the official Windows MAME build should use the same HLE logic and ROM hash rules, so a correct `rompath` and matching `qsound_hle.zip` are the relevant software portability requirements. This does not validate a physical CPS2 board, its actual DL-1425 device, clock/electrical behavior, DAC/analog chain, or cabinet output. It is also worth retaining the source’s classification: `ssf2xjr1d` is a Phoenix Edition bootleg driver, not a claim of original-board equivalence.

## Practical MAME flags

For non-audio headless boot/input checks, use the existing pattern, for example:

```text
mame.exe ssf2xjr1d -rompath "C:\path\to\roms" -seconds_to_run 75 -nothrottle -video none -sound none -skip_gameinfo
```

MAME documents that `-sound none` disables sound **output** while sound hardware remains emulated [13]. It is suitable for headless logic/input tests, but it is not an audio test. Do not treat a WAV produced alongside `-sound none` as proof of valid QSound output.

For an audio capture, use the authentic dependency and an actual Windows sound subsystem, for example:

```text
mame.exe ssf2xjr1d -rompath "C:\path\to\roms;C:\path\to\authentic-roms" -sound dsound -wavwrite "C:\path\to\artifacts\ssf2xjr1d_qsound.wav" -seconds_to_run 30 -skip_gameinfo
```

`-wavwrite` records the final mixer output [14]; MAME lists `dsound` as the Windows default sound subsystem [13]. A non-empty WAV is not sufficient by itself: retain the startup log, confirm that `dl-1425.bin` matches the official hash, and only then treat the capture as an HLE audio test.

## References

[1]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsound.h#L68-L74 "MAME 0.264 QSound device alias"
[2]: https://github.com/mamedev/mame/blob/mame0264/src/mame/capcom/cps2.cpp#L1905-L1911 "MAME 0.264 CPS2 QSound machine configuration"
[3]: https://github.com/mamedev/mame/blob/mame0264/src/mame/capcom/cps2.cpp#L1924-L1929 "MAME 0.264 dead_cps2 configuration"
[4]: https://github.com/mamedev/mame/blob/mame0264/src/mame/capcom/cps2.cpp#L11978-L12013 "MAME 0.264 ssf2xjr1d ROM definition"
[5]: https://github.com/mamedev/mame/blob/mame0264/src/mame/capcom/cps2.cpp#L12814-L12817 "MAME 0.264 ssf2xjr1d driver entry"
[6]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L24-L32 "MAME 0.264 QSound HLE DSP ROM declaration"
[7]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L140-L147 "MAME 0.264 QSound HLE device ROM region"
[8]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.h#L124-L155 "MAME 0.264 QSound HLE DSP ROM pointer and reader"
[9]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L370-L401 "MAME 0.264 QSound HLE filter-table reads"
[10]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L433-L473 "MAME 0.264 QSound HLE ADPCM table reads"
[11]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L525-L535 "MAME 0.264 QSound HLE pan-table reads"
[12]: https://github.com/mamedev/mame/blob/mame0264/src/devices/sound/qsoundhle.cpp#L266-L271 "MAME 0.264 QSound HLE sample-ROM reads"
[13]: https://github.com/mamedev/mame/blob/mame0264/docs/source/commandline/commandline-all.rst#L1887-L1902 "MAME 0.264 bounded runtime and sound options"
[14]: https://github.com/mamedev/mame/blob/mame0264/docs/source/commandline/commandline-all.rst#L1665-L1677 "MAME 0.264 WAV output option"
