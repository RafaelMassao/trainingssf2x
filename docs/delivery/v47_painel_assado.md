# V47 — entrega (03/12)

Arquivos que o Massao precisa (laboratório: `delivery/v47_rom10_painel_assado/`):

| arquivo | tamanho | CRC32 | para onde |
|---|---|---|---|
| `ssf2xjdi_training.10` | 524.288 B | `59FAA84E` | EPROM 10, soquete 10 / `chips\` do kit |
| `sfx.21m` | 1.048.576 B | `B2146802` | EPROM de gráfico, soquete 21M |
| `sfx.23m` | 1.048.576 B | `0C755DA1` | soquete 23M |
| `sfx.25m` | 1.048.576 B | `2E40BD33` | soquete 25M |
| `sfx.27m` | 1.048.576 B | `F51C5F19` | soquete 27M |
| `ssf2xjr1d.zip` | 11.781.646 B | `7862FD45` | `roms\` do kit (zip fechado com tudo) |

**ROM3 `CBD630E9` e ROM4 `F7CD4133` inalteradas.** As outras 8 EPROMs de gráfico
(`sfx.11m`…`sfx.20m`) também não mudam.

No Windows: trocar `roms\ssf2xjr1d.zip` **e** `chips\ssf2xjdi_training.10` (é esse arquivo
que o `INICIAR_TREINO_*.bat` injeta em `0x380000` — o driver do MAME não conhece o soquete 10).

## Validação do pacote (estrutura exata do kit)

`V18I_ROM10_LOADED bytes=524288 endereco=0x380000 hook_rom3=0x782a0` · `LUTA 3457` ·
`PREV=34` · flicker `0/140` · banda do painel **100 % igual pixel a pixel** à corrida de
bancada (`docs/evidence/v47-kit-vs-injetado.png`).

## Validação HUD + HITBOX juntos no caminho do kit

`kt47-hud-hitbox.log`: `LUTA 3457`, `FIM shots=60 HUD=1 HIT=1`, `PREV=34`, `PLOW=80`
(duas lutas com as seis caixas desenhadas) — screenshot em `docs/evidence/v47-kit-hud-hitbox.png`.
Nota: o driver do MAME só mantém `HIT_ON` (0xff7f37) ligado se o roteiro re-escreve o flag a
cada quadro; escrito uma vez só, o próprio jogo o zera na transição de round.
