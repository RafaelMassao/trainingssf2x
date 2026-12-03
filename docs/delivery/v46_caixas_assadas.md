# V46 — entrega parcial (emulação), nada gravado ainda

Chip: `tools/v40_build.sh 0 /tmp/chip_v46.bin 1 0 0 0` (MIR BLK PG ODD LEAN = 0 1 0 0 0).

| arquivo | CRC32 | onde vai |
|---|---|---|
| `ssf2xjdi_training.10` | `9A72BB6E` | **slot 10** da placa (Avalaunch/Phoenix, base 93646B-6) |
| `sfx.21m` `sfx.23m` `sfx.25m` `sfx.27m` | `9a94e4da` `0fb39952` `25ea8bb3` `c317c9b4` | grupo C das EPROMs de gráfico (as mesmas posições do set) |
| `sf2xjd.03c` (ROM3) | `CBD630E9` | inalterada |
| ROM4 | `F7CD4133` | inalterada desde a V44 |

Para MAME no Windows: usar o set `qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip` (é o set original com
só 21m/23m/25m/27m trocadas) **junto** com a ROM10 acima. Sem as 4 EPROMs de gráfico novas o
menu e as caixas saem como ruído, porque os códigos `0x1c094..0x1c170` precisam existir nelas.

Estado: validado em emulação (menu, caixas, bateria completa). Faltam assar as barras de stun e
o texto; por isso ainda **não** é a versão para gravar a mask.
