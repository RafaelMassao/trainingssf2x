# Matriz V11 — quais ids revertem de verdade (MAME 0.264, romset da V11)

Método: 2 jogadores, P2 sem humano no manche; o P1 (script) anda e bate. Para cada
candidata do catálogo, `golpe=i` é escrito na RAM e a janela de 420 frames observa
`dano_p1` (o dummy só pode ter agido pelo reversal) e `fired`/`spid` (motor: estado 0C com
`+0x86`/`+0x88` igual ao id pedido). Limites conhecidos: `fired` não conta golpes que saem
em 0A (multipunch/multikick) nem agarrão (14); `dano_p1` escapa quando o golpe erra a
distância ou quando a barra de vida do P1 é recheada no mesmo frame.

## 00 Ryu — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | HADOUKEN | não | sim | +0x86 | +7 | 7 |
| 1 | 2 | HURRICAN | não | sim | +0x88 | +4 | 15 |
| 2 | 4 | SHORYUKE | sim | sim | +0x88 | +2 | 17 |
| 3 | 6 | RED HADO | sim | sim | +0x88 | +6 | 23 |
| 4 | 8 | SHINKU H | sim | sim | +0x88 | +2 | 25 |

## 01 E. Honda — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 2 | HUNDRED | não | sim | +0x88 | +7 | 7 |
| 1 | 8 | OICHIO T | não | não | - | +0 | 12 |
| 2 | 0 | FLYING H | não | não | +0x86 | +0 | 12 |
| 3 | 4 | BUTT DRO | não | não | - | +0 | 12 |
| 4 | 6 | DOUBLE H | não | não | - | +0 | 12 |

## 02 Blanka — 7 candidatas (7 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 2 | ELECTRIC | não | sim | +0x86 | +3 | 3 |
| 1 | 8 | GROUND S | sim | sim | +0x86 | +1 | 4 |
| 2 | 10 | FORWARD | não | não | - | +0 | 4 |
| 3 | 12 | BACKWARD | não | não | - | +0 | 4 |
| 4 | 0 | NORMAL R | não | não | - | +0 | 4 |
| 5 | 4 | VERTICAL | não | não | - | +0 | 4 |
| 6 | 6 | RAINBOW | não | não | - | +0 | 4 |

## 03 Guile — 3 candidatas (3 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | SONIC BO | não | sim | - | +6 | 6 |
| 1 | 2 | FLASH KI | sim | sim | +0x86 | +2 | 8 |
| 2 | 4 | DOUBLE S | sim | não | - | +0 | 10 |

## 04 Ken — 6 candidatas (6 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | HADOUKEN | não | sim | +0x86 | +7 | 7 |
| 1 | 2 | HURRICAN | sim | sim | +0x88 | +3 | 12 |
| 2 | 4 | SHORYUKE | não | sim | +0x88 | +1 | 14 |
| 3 | 8 | CRAZY KI | sim | sim | +0x88 | +6 | 20 |
| 4 | 10 | CRAZY KI | não | sim | +0x88 | +15 | 35 |
| 5 | 12 | CRAZY KI | não | sim | +0x88 | +15 | 50 |

## 05 Chun-Li — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | SPINNING | não | sim | +0x86 | +3 | 7 |
| 1 | 2 | HYAKURET | sim | sim | +0x86 | +3 | 9 |
| 2 | 6 | UP KICKS | sim | sim | +0x86 | +3 | 13 |
| 3 | 8 | SENRETSU | sim | sim | +0x86 | +2 | 15 |
| 4 | 4 | KIKOUKEN | sim | sim | +0x86 | +2 | 17 |

## 06 Zangief — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | LARIAT P | não | sim | +0x86 | +2 | 2 |
| 1 | 2 | SPINNING | sim | não | - | +0 | 3 |
| 2 | 4 | BEAR GRA | sim | não | - | +0 | 4 |
| 3 | 8 | FINAL AT | não | não | - | +0 | 16 |
| 4 | 10 | BANISHIN | sim | não | - | +0 | 21 |

## 07 Dhalsim — 4 candidatas (4 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | YOGA FIR | não | sim | +0x86 | +2 | 2 |
| 1 | 2 | YOGA FLA | sim | não | - | +0 | 3 |
| 2 | 4 | YOGA TEL | não | não | - | +0 | 8 |
| 3 | 8 | YOGA BLA | não | não | - | +0 | 14 |

## 08 Dictator — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | PSYCHO C | não | não | - | +0 | 4 |
| 1 | 2 | SCISSOR | não | sim | +0x86 | +4 | 13 |
| 2 | 4 | HEAD STO | não | sim | - | +1 | 19 |
| 3 | 6 | DEVILS R | não | não | - | +0 | 24 |
| 4 | 8 | KNEE PRE | não | não | - | +0 | 24 |

## 09 Sagat — 4 candidatas (4 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | TIGER SH | não | sim | +0x86 | +8 | 9 |
| 1 | 2 | TIGER UP | sim | sim | - | +1 | 10 |
| 2 | 4 | TIGER SH | sim | não | - | +0 | 13 |
| 3 | 6 | TIGER KN | sim | não | - | +0 | 16 |

## 0A Boxer — 7 candidatas (7 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 4 | TAP | não | não | - | +0 | 11 |
| 1 | 0 | STRAIGHT | não | não | - | +0 | 23 |
| 2 | 2 | UPPER DA | não | não | - | +0 | 35 |
| 3 | 6 | BUFFALO | não | não | - | +0 | 47 |
| 4 | 8 | CRAZY BU | não | não | - | +0 | 59 |
| 5 | 10 | GROUND S | não | não | - | +0 | 71 |
| 6 | 12 | GROUND U | não | não | - | +0 | 82 |

## 0B Claw — 7 candidatas (7 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 4 | BACK FLI | não | não | - | +0 | 3 |
| 1 | 8 | BACK FLI | não | não | - | +0 | 8 |
| 2 | 0 | CRYSTAL | sim | sim | +0x86 | +5 | 15 |
| 3 | 2 | WALL DIV | não | não | - | +0 | 19 |
| 4 | 6 | WALL DIV | não | não | - | +0 | 23 |
| 5 | 10 | ROLLING | não | não | - | +0 | 25 |
| 6 | 12 | FLIP KIC | não | não | - | +0 | 25 |

## 0C Cammy — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | CANNON S | não | sim | +0x86 | +2 | 2 |
| 1 | 2 | SPIRAL A | não | sim | +0x88 | +2 | 4 |
| 2 | 4 | SPIN KNU | não | não | - | +0 | 8 |
| 3 | 6 | SPIN DRI | sim | não | - | +0 | 10 |
| 4 | 8 | HOOLIGAN | sim | não | - | +0 | 13 |

## 0D Thawk — 3 candidatas (3 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | TOMAHAWK | não | sim | +0x86 | +2 | 2 |
| 1 | 4 | MEXICAN | sim | não | - | +0 | 4 |
| 2 | 6 | DOUBLE T | sim | não | - | +0 | 5 |

## 0E Feilong — 4 candidatas (4 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | REKKA | não | sim | +0x86 | +6 | 6 |
| 1 | 2 | FLAME KI | sim | não | - | +0 | 8 |
| 2 | 4 | REKKA SI | sim | não | - | +0 | 10 |
| 3 | 6 | CHICKEN | não | não | - | +0 | 13 |

## 0F Dee Jay — 5 candidatas (5 golpes testados)

| golpe | id | nome | dano no P1 | motor | spid | Δfired | epis |
|---|---|---|---|---|---|---|---|
| 0 | 0 | SOBAT KI | não | sim | +0x86 | +4 | 8 |
| 1 | 2 | MACHINE | sim | não | - | +0 | 14 |
| 2 | 4 | AIR SLAS | sim | não | - | +0 | 17 |
| 3 | 6 | JACK KNI | sim | não | - | +0 | 19 |
| 4 | 8 | SOBAT CA | sim | não | - | +0 | 21 |

## Resumo por personagem

| id | personagem | candidatas | ids com evidência de reversal |
|---|---|---|---|
| 00 | Ryu | 5 | 0, 2, 4, 6, 8 |
| 01 | E. Honda | 5 | 2 |
| 02 | Blanka | 7 | 2, 8 |
| 03 | Guile | 3 | 0, 2, 4 |
| 04 | Ken | 6 | 0, 2, 4, 8, 10, 12 |
| 05 | Chun-Li | 5 | 0, 2, 6, 8, 4 |
| 06 | Zangief | 5 | 0, 2, 4, 10 |
| 07 | Dhalsim | 4 | 0, 2 |
| 08 | Dictator | 5 | 2, 4 |
| 09 | Sagat | 4 | 0, 2, 4, 6 |
| 0A | Boxer | 7 | - |
| 0B | Claw | 7 | 0 |
| 0C | Cammy | 5 | 0, 2, 6, 8 |
| 0D | Thawk | 3 | 0, 4, 6 |
| 0E | Feilong | 4 | 0, 2, 4 |
| 0F | Dee Jay | 5 | 0, 2, 4, 6, 8 |

## Leitura

* Ken (04), Ryu (00), Chun-Li (05): todas as candidatas revertem.
* Guile (03, carga) reverte Sonic Boom e Flash Kick -> carga não bloqueia o canal.
* Boxer (0A): 7 candidatas, ~82 episódios armados, nada saiu (flag +0x16D limpa no cabeçalho
  dos manipuladores dele). Pendente na V12 (segundo trampoline em 0x8E94E ou injeção em +0x392).
* Zangief (06), Dhalsim (07), Sagat (09): evidência parcial (janela de dano curta); o padrão
  do FIXO ficou no id com melhor evidência.
