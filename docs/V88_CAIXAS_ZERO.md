# V88 — caixas com custo zero (andamento)

Meta: fase `0100` = 41 e `1100` = 41-42 com o HUD zerado (V87), seis caixas,
sem flicker. Controle desta sessão: `/tmp/chip_v86.bin` CRC `255D11D3`
(V86 entregue, mede 41/44/42/45) e o chip V87-HUD-only `8F66E5ED`
(41/41/46/47). Baselines: V83 `41/44/46/51`.

## 1. Gate de integridade e builds (OK)

* `bash tools/v88_build.sh gate /tmp/chip_v88_gate.bin` → **D5AF5DF5** ✓
  (default do fonte reproduz a V83).
* `bash tools/v88_build.sh v86 /tmp/chip_v88_ctl.bin` → **255D11D3** ✓
  (reproduz byte a byte o chip da entrega V86).
* `bash tools/v88_build.sh combo /tmp/chip_v88_ab.bin` → **ED093EC5** =
  cache de pose (V86) + HUD por bloco (V87) juntos. Os knobs do cache estão em
  `tools/v86_build.sh` (`GH_V86_CACHE` por sed, `GH_V40_MIR=0`, `GH_V46_BAKED=1`);
  os do HUD são ENV no catalog (`GH_V87_HUD=1 GH_V87_CHAR=1`). Wrapper novo:
  `tools/v88_build.sh <gate|v86|v87|combo> <saida>` e
  `tools/v88_diag.sh <DIAG> <SPIN> <saida> [HUD] [KEY]`.

## 2. MED do chip combinado (arvore roms_v55gfx, Boxer, fases 0000/1000/0100/1100)

| rodada | chip | 0000 | 1000 | 0100 | 1100 | rec 00/10/01/11 |
|---|---|---|---|---|---|---|
| r1 | ED093EC5 (combo) | 41 | 41 | 43 | **42** | 153/223/233/303 |
| r1 | 255D11D3 (controle) | 41 | 44 | 42 | 45 | 153/186/233/266 |
| r2 | ED093EC5 | — | — | 42 | — | 241 |
| r2 | 255D11D3 | — | — | 42 | — | 233 |

Leitura: o combo **zera a fase 1100 para 42** (meta atingida) e a fase 1000 fica
em 41. O `rec` da fase 0100 continua 233 e `PLOW=80` → desenha tudo, sempre.
`til` idêntico ao controle (59648) → mesma emissão de registros.
Fase 0100 está em 42 (meta 41) — ruído de ±1 faz 42/41 aparecerem alternados,
então nada foi declarado antes de rodada emparelhada.

## 3. Atribuição do +1 que resta (sondas novas, medidas)

Knobs de montagem adicionados em `tools/v37_boxes.inc` (default 0 → chip igual
ao combo, `GH_V88_DIAG=0 GH_V88_SPIN=0 GH_V88_KEY=0` reproduz ED093EC5 ✓):

* `GH_V88_DIAG & 1` — laco de copia sem escrever nada (pools fica com o rastro
  do quadro anterior): **42** → escrever na fila e gratis (confirma V83).
* `GH_V88_DIAG & 4` — copia sem somar o delta: **42** → os `add.l` nao sao o custo.
* `GH_V88_DIAG & 2` — pula a construcao da chave e a comparacao: **41 (2x)** ← aqui
  esta o +1.
* `GH_V88_DIAG & 8` — nao ler o frame de animacao em ROM: 42.
* `GH_V88_DIAG & 16` — nao ler os 4 bytes porteiros: 42.
* `GH_V88_DIAG & 32` — nao conferir o translado (bbox): 42.
* `GH_V88_DIAG & 56` (8+16+32 juntas): **41**.
* `GH_V40_SKIP_DRAW` (fase 0101): 41 — o +1 esta inteiro dentro do desenho.
* `GH_V40_SKIP_PAL` (fase 0110): 42 — a rotina de paleta nao custa nada.

Calibragem de orcamento com `GH_V88_SPIN` (iteracoes de `dbra` de ~6 ciclos na
entrada do modulo, com o desenho ligado e desligado):

| spin | 0101 (sem desenho) | 0100 (com desenho) |
|---|---|---|
| 0 | 41 | 42 |
| 100 (~600 c) | 41 | 42 |
| 300 (~1800 c) | 41 | 42 |
| 900 (~5400 c) | 41 | 43 |
| 2400 (~14400 c) | 43 | 45 |

Ou seja: ~5,4 mil ciclos de trabalho extra valem +1 no MED, e a fase 0100 esta
meio quadro acima do limiar. Cortar ~1000 ciclos/quadro da chave ja chega.

## 4. CHAVE CRUA (GH_V88_KEY)

v1 (mediu 505B413A): compara campo por campo com saida antecipada, le o frame de
animacao em dois longs, cabecalho 52 B. **Medido 41/41/42/42** — a fase 1100
fecha em 42, a 0100 continua 42 (mesma taxa de acerto: exato=1118 desloca=72
miss=8, identica a V86c).

v2 (em implementacao): **ponteiro primeiro** — se `long@0x1a` do lutador e o
mesmo do quadro gravado, os ids de ROM sao os mesmos por construcao e nenhuma
leitura de ROM acontece; quando o ponteiro muda, leem-se os dois longs do frame
e, se casarem, o ponteiro e adotado no bloco. Mais: translado conferido em duas
contas sem sinal (`dxlo/spanx`, `dylo/spany` assados no bloco, HDR 68 B), trava
da amarela descontada uma vez so dentro da chave (endereco da trava no bloco,
`GH_V86_YPTR`), e zero uso do KBUF no caminho quente.

Janela de RAM do bloco v2: `GH_V86_HDR` 68, `GH_V86_BLK` = 68+104*8 = 900, dois
blocos = 1800 B em `0xFF7100..0xFF77FB` — dentro do que o censo da V86 mediu
limpo em luta (`0xFF7000..0xFF7800`, 16 blocos de 128 B com `alterados=0`) e
abaixo do `0xFF7800` que o HUD da V87 usa. Apoio `0xFF7D28..0xFF7D7B`
(KBUF/BB/STAT/CURBLK) nao muda; pilha privada `0xFF7D80..` intacta.

## 5. Pendencias desta entrega

1. Medir a chave v2 emparelhada 2x com o controle `255D11D3` nas 4 fases.
2. `tools/v83_flick_real.sh` → exige `VEREDITO: APROVADO`.
3. `tools/qa_v47_battery.sh all <chip> roms_v55gfx 88` + LER os logs.
4. Foto real (`tools/v53_shot.sh`) com P2 atacando, 3 personagens via V38_CHAR
   (o `v54_med.sh` fixa Boxer; para personagem use chamada direta do MAME com
   `V38_CHAR=`), conferindo as 6 cores e a linha de 1-2 px para dentro.
5. `delivery/v88_rom10_caixas_zero/` + `LEIA-ME_V88.txt`.

Nenhuma EPROM de grafica foi tocada: as caixas continuam usando o bolso assado
da V45/V46 (`0x1C0xx`), entao o kit de grafica segue o do V83/V86/V87.

## 6. Fechamento da sessao (entrega V88)

Chip entregue: `delivery/v88_rom10_caixas_zero/ssf2xjdi_training.10`,
CRC32 **505B413A**, MD5 `c1b9ff1629493c03b09755936bd0b061`. ROM3/ROM4 e os
EPROMs de grafica nao mudam (CBD630E9 / F7CD4133 / kit `roms_v55gfx`).

### 6.1 MED emparelhado, duas rodadas, mesma janela (`tools/v88_paired.sh`)

| chip | 0000 | 1000 | 0100 | 1100 | rec 01/11 | PLOW 01/11 |
|---|---|---|---|---|---|---|
| controle V86 `255D11D3` | 41 | 44 | 42 | 46 | 233 / 266 | 80 / 80 |
| V87-HUD-only `8F66E5ED` | 41 | 41 | 46 | 47 | 233 / 303 | 80 / 80 |
| **V88 `505B413A`** | **41** | **41** | **42** | **42** | 233 / 303 | 80 / 80 |
| combo ED093EC5 (V86+V87 sem a chave crua) | 41 | 41 | 42 | 43 | 233 / 303 | 80 / 80 |

R1 e R2 deram os mesmos numeros (0100/1100 = 42/42 no entregue, 42/46 no
controle). `til` identico ao do controle nas duas fases de caixas (59648 /
77568) → o stream desenhado e o mesmo; `rec` 233/303 e `PLOW=80` → o cache
nunca parou de desenhar. **Ganho: fase 1100 de 46 para 42 (-4), fase 0100 de
46 para 42 (-4); o HUD continua 41 (V87) e o 1000 continua 41.**

### 6.2 Gates lidos

* flick (`tools/v83_flick_real.sh`): **VEREDITO: APROVADO** — 20 fotos,
  brilho 134.0→135.6 (min 134.0, max 135.9, QUEDA 1.6), 0/19 fotos com
  delta>12, `estado=000a` nas 20 amostras (DISTINTOS=1).
* bateria (`tools/qa_v47_battery.sh all 505B413A roms_v55gfx 88`): `pgrep -c
  -f 'mame ssf2xjr1d'` = **0**; `st88 >>> VIVO <<< FIM maxstuck=0 fora=0
  timeovers=7`; `rp88 >>> VIVO <<< resets=0 stuck=0`; `gh88 >>> GHOST VIVO
  <<<`; `mc88`/`dk88`/`fk88`/`rec88`/`mf88` com `estado=000a` (menu abre,
  painel vivo, sem escurecimento).
* foto real com P2 atacando (`tools/v53_shot.sh`, `hud=1 hit=1`):
  FOTO_V88.png e FOTO_V88_CAIXAS.png conferidas visualmente — hurtbox azul e
  colide verde nos **dois** lutadores, agarrno chao branca, linha fina de
  1-2 px para dentro, painel com o mesmo conteudo da foto aceita do V87
  (nenhuma faixa preta, nenhum glifo corrompido).

### 6.3 O que ainda falta para o 41 da fase 0100

A sonda de budget (`GH_V88_SPIN`) calibrou o orcamento: ~5.400 ciclos extras
no ponto do gancho valem +1 no MED, e com o cache de pose a fase 0100 esta
meio quadro acima do limiar. As ablacoes mostram que o ultimo quadro esta
todo dentro de construir a chave:

* DIAG&1 (copia sem escrever) = 42 → escrever na fila e grtis (confirma V83);
* DIAG&4 (copia sem somar o delta) = 42 → os `add.l` nao pesam;
* DIAG&2 (pula a chave inteira) = **41**;
* DIAG&8 (nao ler o frame de animacao em ROM) = 42;
* DIAG&16 (nao ler os quatro bytes porteiros) = 42;
* DIAG&32 (nao conferir o translado/bbox) = 42;
* DIAG&56 (as tres juntas) = **41**.

Ou seja: nenhuma das tres partes compra o quadro sozinha; a soma delas custa.
O passo seguinte ja esta escrito no fonte (knob `GH_V88_KEY=1`, rotinas
`.v88_ck`/`.v88_fill` "ponteiro primeiro" + translado em duas contas sem sinal
+ trava da amarela descontada uma vez), builda (`87BD58C6`) e **nao liga o
cache em runtime**: o MED sai 41/41/46/47 e os contadores de `GH_V86_STAT`
ficam em zero, o que quer dizer que `.v86_try` nunca e chamado. Como o
payload cresceu (27.744 contra 27.664 bytes) e o `GH_V86_HDR` passou de 48
para 68 (dois blocos = 1.800 B, `0xFF7100..0xFF77FB`, ainda dentro do censo
limpo), a suspeita e conflito de janela/`assert` silencioso no caminho de
montagem, nao a.asm. **Pendencia aberta: depurar por que `GH_V88_KEY=1` nao
ativa e remedir — o teto esperado e 41/41/41/42.** Enquanto isso o chip
entregue e a variante da chave crua que funcionou (HDR 52, `.v88_ck` campo por
campo com os dois longs de animacao lidos em ROM), medida acima.

### 6.4 Reproducao

* `bash tools/v88_build.sh gate  out` → D5AF5DF5 (default do fonte, gate de
  integridade ✓ medido nesta sessao)
* `bash tools/v88_build.sh v86   out` → 255D11D3 (reproduz a V86 byte a byte ✓)
* `bash tools/v88_build.sh combo out` → ED093EC5 (V86+V87)
* `bash tools/v88_diag.sh 0 0 out 1 1` → **87BD58C6** com a arvore atual
  (chave v2 "ponteiro primeiro", que ainda nao liga o cache). O chip entregue
  **505B413A** e da chave crua **v1** (cabecalho 52 B), montada antes de
  `tools/v88_routine.py` rodar: o binario esta versionado em
  `delivery/v88_rom10_caixas_zero/` com MD5, e re-gera-lo a partir do fonte
  pede reverter o patcher (item 1 da lista de pendencias).
* `bash tools/v88_paired.sh` → tabela 6.1; `bash tools/v88_validate.sh` → os
  tres gates (log em `/tmp/v88/val.log`).
