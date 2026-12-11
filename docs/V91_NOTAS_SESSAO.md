# V91 — notas de bancada (sessão 2026-12-10)

## Ambiente confirmado nesta sessão
- Build default reproduzido: `bash tools/v88_build.sh v90 /tmp/chip_v91_base.bin` -> **CRC 6F04A141** em 3,4 s (OK).
  `v89` -> 04208527; `gate` -> D5AF5DF5.
- A árvore de trabalho `/home/ubuntu/work/ssf2x_analysis` **NÃO é repositório git**. O git
  `/home/ubuntu/trainingssf2x` é um **espelho parcial** (tools/ tem ~43 arquivos: v37_boxes.inc,
  v87_hud_zero.inc, v54_med.sh, qa_v47_battery.sh, ...; docs/ e delivery/ também). Os arquivos
  são **cópias**, não hardlinks: `cmp tools/v37_boxes.inc` entre as duas árvores deu igual em
  2026-12-10. Para commitar é preciso **copiar work -> git** e commitar no git.
- Último commit do git: `ea0b243` (seção 9 da doc V90).

## Mapa do código das caixas (tools/v37_boxes.inc)
- `GH_V86_CACHE` linha 533/534 (default 0); `GH_V88_KEY` linha 552/553 (default 0);
  `GH_V86_RAM=0xff7100` (547), `GH_V86_NREC=104` (548), `GH_V86_HDR` = 48 (KEY=0) / **68 (KEY=1)**
  => `GH_V86_BLK` = 880 (KEY=0) / **900 (KEY=1)** => com KEY=1 o bloco do P2 fica em
  `0xff7484..0xff7803` e **encosta no GH_V87_R3 (0xff7800) do HUD** — suspeita de colisão.
- Apoio: KBUF 0xff7d28 (9 longs), BB 0xff7d4c, STAT 0xff7d60 (6 longs: exato, desloca, miss,
  >64, overflow, stores), CURBLK 0xff7d78.
- Fluxo: `gh_v37_boxes_v37` (680) -> linha ~845 `movea.l #GH_V86_RAM,%a2 / jsr .v86_um` (P1) e
  `GH_V86_RAM+GH_V86_BLK` (P2). `.v86_um` (2420) -> `jsr .v86_try`; hit => rts; miss => 5x
  `.v37_lutador` + `jmp .v86_store`. `.v86_store` (2952) calcula nrec=(cursor-base-HDR)/8,
  `cmpi.l #GH_V86_NREC` -> `.v86_st_go`; com KEY= chama `bsr.w .v88_fill`; se nrec==0 cai em
  `.v86_st_off` (limpa a assinatura e **não incrementa nenhum contador**).
- `.v86_try` (2446): assinatura 0xA5xx -> `.v86_t_no` sem contar nada se nunca gravado.
- Chave boa hoje (KEY=0): `jsr .v86_key` (2835, monta 9 longs no KBUF com `lsl.l #8` e leituras
  de byte em ROM) + laço de 7 `cmp.l` + conta dx/dy com `GH_V86_X0/Y0` + 4 conferências assinadas
  de bbox + bloco da trava da amarela. Cópia: laço `move.l/add.l/move.l/move.l/dbra` (2570-2581).
- Chave v2 (KEY=1, `.v88_ck` 2594..2741): 11 comparacoes de campo, translado em duas contas sem
  sinal (RNG), trava da amarela via GH_V86_YPTR. `.v88_fill` (2744..2830) assa a chave no caminho
  cheio. **Medido: nunca entra em .v88_fill, STAT todo zero, MED 41/41/46/47 = cache desligado.**
  Hipótese nº1: nrec==0 em .v86_store (=> .v86_st_off sem contador) OU colisão de RAM com o
  GH_V87_R3 (0xff7800) do HUD. Confirmar na bancada lendo 0xff7d60..0xff7d7c e 0xff7484.

## Ablações já medidas (docs/V88_CAIXAS_ZERO.md §3) — não redescobrir
- DIAG&1 (cópia sem escrever) 42; DIAG&4 (sem add.l) 42; **DIAG&2 (pula chave+comparacao) 41**;
  DIAG&8 42; DIAG&16 42; DIAG&32 42; **DIAG&56 (8+16+32) 41**; SKIP_DRAW 41; SKIP_PAL 42.
- SPIN: +1800 ciclos -> continua 42; +5400 ciclos -> 43. Ou seja ~1 quadro = ~5,4k ciclos e a
  fase 0100 está meio quadro acima do limiar. Meta: cortar ~1000+ ciclos/quadro do caminho quente.

## Campos do ator que a chave cobre hoje (fonte: .v88_ck/.v88_fill)
0x03 modo | 0x06 posx | 0x0a base_y | 0x12 flip_x | 0x1a ponteiro do frame de animacao
0x34 tabelas de caixa | 0x64 hval/vval | 0x68 hrad/vrad | 0x6c raio agarravel
0x143/0x181/0x1a1/0x1bf porteiros | byte 0x26 do bloco = amarela viva.
Delta: obj_x = posx-ESQ; obj_y = 239-base_y+TOP. dx/dy podem ser calculados SOBRe OS CAMPOS
CRUS (dx = posx_now - posx_salvo; dy = base_y_salvo - base_y_now) -> economiza sub.w ESQ,
addi.w #239 e add.w TOP do bake e do hot.

## Mapa do HUD (tools/v87_hud_zero.inc) — MISSION 2
- `GH_V87_LN=8` (109) glifos/rotulo; `GH_V87_NREC=92` (93) registros do bloco copiado todo quadro.
- `gh_v87_ldst` (196): LAB0, LAB0+64, R2, R2+64, R2+128, R2+192 -> 8 registros por rotulo.
  LAB0=0xff7000 (16 reg), R2=0xff7b00 (32 reg) => 48 registros de rotulo.
- `gh_v87_lxy` (206): x=0x66 (col A, 3 linhas y=40/4c/58) e x=0xce (col B). `gh_v87_nxy` (214):
  numeros em x=0xbe e x=0x124. Espaco entre 0x66+8*8=0xa6 e 0xbe = 3 glifos; col B 0xce+64=0x10e
  vs 0x124 = 3 glifos. **Com celula de 12 glifos (96 px) a col A iria a 0x66+96=0xc6 > 0xbe
  (colide com o numero)** -> precisa mexer x dos numeros/rotulos OU usar 10 glifos (0x66+80=0xb6
  < 0xbe, ok; col B 0xce+80=0x11e < 0x124, ok). **10 glifos cabe sem mover nada.**
- `gh_v87_copia` (842): 4 laços movem (16+16+32+28 = 92 registros) para os dois bancos.
  Aumentar rotulos de 8->10 = +12 registros/quadro (92->104).
- Caminhos: `gh_v87_blab` (266) ramo `.gh_v87_baked` (354) para Boxer (digrafos assados,
  1 registro por rotulo = `fast_hud_labels_v7`) e o laço de glifo por caractere para os outros.
  `gh_v87_bnum` (392): `.gh_v90_*` (nao-Boxer) e `.gh_v87_nstart` (517, corpo V89 = Boxer).
- Rótulos truncados hoje: TATSUMAK, SHINKHAD, SONICBOO, FLASHKIC, DBLSOMER, BEARSRAA, PUNALATM,
  CANNONSP, SPINDRLY, SPIRALAR, SPINKNUK, LARIAT.

## Receitas
- MED: `V51_CHIP=<chip> V54_FASES="0000,1000,0100,1100" V51_CHAR=<id> timeout 1800 bash tools/v54_med.sh "v55#tag"`
  (roda ~1-2 min por chip com 4 fases; SEMPRE controle na mesma janela, 2 rodadas).
- Gate: `bash tools/v89_hud_check.sh <chip>` (Boxer) / `tools/v90_hud_check.sh <chip> <id>`.
- Foto: `bash tools/v90b_char_shot.sh <chip> <id> <tag>` (não rodar junto com MED/bateria).
- Flick: `bash tools/v83_flick_real.sh <chip>`. Bateria: `bash tools/qa_v47_battery.sh all <chip> roms_v55gfx 91`.

---

# ANEXO (2026-12-10, 01:27) — resultados medidos depois do snapshot ea0b243

## A1. Chave v2 LIGA no caminho da V90 (a leitura "nunca entra em .v88_fill" era artefato)

`tools/v88_diag.sh` sobe o runner com `jogo.sh start 300 1 0` = **HITBOX 0**, e sem
hitbox o módulo `.v86_um` nunca é chamado ⇒ `GH_V86_STAT` todo zero. Novo cinto:
`tools/v91_build.sh` (build `GH_V90_CHAR=1` + sed dos knobs do cache, NREC default
**100**, porque com `GH_V88_KEY=1` o cabeçalho vira 68 B e o bloco do P2 fecharia em
`0xFF7808` **em cima do `GH_V87_R3`** do painel) e `tools/v91_probe.sh` (mesma subida,
**com HIT=1**, mexendo os dois lutadores antes de ler os contadores).

Contadores lidos em bancada (`rr ff7d60..ff7d7c`):

| chip | exato | desloca | miss | >64 | overflow | stores |
|---|---|---|---|---|---|---|
| `9A618905` KEY=1, LN=8, NREC=100 | 0x10eb=4331 | 0xfab=4011 | 0x50=80 | 0 | 0 | 0x52=82 |
| `6F04A141` V90 entregue (1ª/2ª leitura, +30 s) | 2256 / 4404 | 1681 / 3829 | 57 | 0 | 0 | 59 |

## A2. MED emparelhada — rodada 1 (Boxer id 10, 600 quadros por fase, 4 chips na MESMA janela)

| chip | o que é | 0000 | 1000 | 0100 | 1100 |
|---|---|---|---|---|---|
| `6F04A141` | V90 entregue (controle) | 41 | 41 | **42** | **43** |
| `9A618905` | + chave v2 (KEY=1), rótulos 8 | 41 | 41 | **43** | 44 |
| `E8F6A266` | + rótulos de 10 glifos (KEY=0) | 41 | 41 | 42 | **44** |
| `6D45B803` | + rótulos 10 + chave v2 | 41 | 41 | **44** | 44 |

`rec` = 153/187/233/267, `til` = 39168/47872/59648/68352 e `PLOW` = 0/0/80/80
**idênticos ao controle nos quatro chips** ⇒ as caixas continuam desenhando de verdade.

Conclusões:
- **Rota "ponteiro primeiro" (a) está MORTA por medida**: 0100 piorou 42 → 43. O
  ponteiro de animação muda quase todo quadro no pulo, então o caminho quente cai no
  ramo lento (ler os 2 longs da ROM + adotar o ponteiro novo) em vez do `cmp.l`
  direto.
- **Rótulo de 10 glifos**: DELTA 1000−0000 = 0 (41) e 0100 inalterado (42), mas
  **1100 foi de 43 para 44** — os +12 registros empurraram a fase combinada, que já
  estava no limiar. Confirmar na rodada 2; se confirmar, testar 9 glifos (+6 registros).
- Ruído: o controle repetiu exatamente a tabela entregue (41/41/42/43).

## A3. Knob `GH_V91_LN` implementado (missão 2)

`tools/v87_hud_zero.inc`: `.equ GH_V91_LN, 8` (default ⇒ V90 reproduzível byte a byte).
Com 9 ou 10 a célula vira `GH_V91_LN` registros de 8 B e o layout fica simétrico
(rótulos 0,1,2 em LAB0 e 3,4,5 em R2); `gh_v87_ldst`, os contadores do `.gh_v87_baked`
e os laços de cópia têm ramos para 8 / 9 / 10.

| LN | LAB0 | R2 | NREC |
|---|---|---|---|
| 8 | 16 reg (0xFF7000..7F) | 32 reg (0xFF7B00..) | 92 |
| 9 | 27 reg (0xFF7000..D7) | 27 reg (0xFF7B00..) | 98 |
| 10 | 30 reg (0xFF7000..DF) | 30 reg (0xFF7B00..8F) | 104 |

`tools/v90_hud_chars.py` gera **as duas tabelas** (`PAINEL8` = V90 congelada,
`PAINEL10` = nomes inteiros) sob `.if GH_V91_LN == 8` / `.else`, com assert cruzado de
que as famílias são as mesmas.

## A4. Próximo passo da missão 1 (o único que a medição deixou de pé)

DIAG&56 = 41 prova que o quadro inteiro está em **ler a ROM + ler os 4 porteiros +
conferir o translado** dentro da chave. Reduzir comparações não adiantou (A2). Então:
- **ROM**: pré-combinar os ids da pose em RAM (rotas b/c) para o caminho quente não
  ler a EPROM de programa — chave = 1 long da RAM do ator + no máximo 2 `cmp.l`.
- **Porteiros**: os 4 bytes só mandam em 2 registros (grab chão/ar). Ler uma vez por
  rebuild e guardar no cabeçalho; no caminho quente conferir só esse long.
- **Translado**: em vez das 4 conferências assinadas do bbox, assar a margem assinada
  no `.v88_fill` e aplicar o delta sempre (2 comparações no quente).
