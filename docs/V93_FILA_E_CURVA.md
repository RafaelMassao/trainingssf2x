# V93/V94 — oráculo consertado duas vezes, teorias mortas e o primeiro ganho real (ZD)

Chip recomendado enquanto isto não vira entrega: **`063E2518`** (V91,
`delivery/v91_rom10_caixas_zero/`).

## 1. O cinto tinha DOIS defeitos, não um

**Defeito A (2026-12-10).** `tools/v54_med.sh` reaproveitava `cfg$tag`/`nvram$tag`
de execuções anteriores. Dois chips byte-idênticos (`063E2518`) deram
`40/41/42/42` com tag herdada e `41/41/42/42` com tag nova: o estado da placa
desloca a fase `0000` em 1 MED e o `rec` em +8. Corrigido com `rm -rf` por
execução (backup `/tmp/v54_med.sh.bak`).

**Defeito B (2026-11, descoberto logo depois).** Corrigido o A, ainda sobrava
contaminação: o `tools/v93_med.sh` rodava **todas as fases dentro da mesma tag**,
então a fase anterior deixava estado na seguinte. Prova, mesmo chip:

| execução | ordem das fases | 0100 | 1100 |
|---|---|---|---|
| 1 | `0000,0100,1100` | **41** (sonda `2F57D1B1`) | 43 |
| 2 | `0000,1000,0100,1100` | **42** | 43 |

Refazer o cinto com **uma tag por (chip, rodada, fase)** — `tools/v93_med.sh`
reescrito, `V93_STATS=1` liga a leitura dos contadores `V86` na mesma passada —
derrubou as conclusões que a versão do defeito A ainda sustentava.

## 2. Tabela de tudo que caiu e o que no lugar

Medido com o cinto correto, 2 ou 3 rodadas,Boxer id 10, pulo neutral, fases
isoladas:

| afirmação (desta sessão, cinto A) | cinto correto (B) |
|---|---|
| "10 registros = 41, 20/40/80 = 42" → curva de custo com joelho em ~10 | **42 em todas as contagens** (`h10 2F57D1B1` = 42): **não existe joelho de contagem** |
| "descolar o pool para registro 640/736 não muda nada" | mantém 42 ✓ (teoria do comprimento da fila morta por outro caminho) |
| "RAW / FORCE / OFF = 42" | 42 ✓ (questão de contagem e de pixel seguem mortas) |
| "DIAG=2 e DIAG=56 = 41" (sessão anterior) | reaberto em §3 |

## 3. Ablações da chave reabertas (cinto B)

`tools/v94_diag.sh <DIAG> <saída>` (gate: `DIAG=0` → `063E2518`). Bits:
1 = roda o laço de cópia sem escrever, 2 = pula `.v86_key`+7 `cmp.l`,
4 = só o `add.l` do delta fora, 8 = pula a conferência dos ids, 16 = pula os
porteiros, 32 = pula conta do delta e as 4 conferências de bbox, 63 = tudo fora.

    (preencher após a régua: FDFFC0D7 d1 | B9658F65 d2 | 21DAE5FE d32 | 64AE02B4 d63)

Régua feita (`V93_RODADAS=3 V93_FASES="0100,1100"`, 3/3 rodadas idênticas):

| chip | CRC32 | 0100 | 1100 |
|---|---|---|---|
| controle `063E2518` | `063E2518` | 42 | 43 |
| d1 (laço roda, não escreve) | `FDFFC0D7` | 42 | 43 |
| **d2 (pula `.v86_key`+7 `cmp.l`)** | `B9658F65` | **41** | 43 |
| d32 (pula conta do delta + 4 bbox) | `21DAE5FE` | 42 | 43 |
| **d63 (módulo todo fora)** | `64AE02B4` | **41** | **42** |

Leitura:

- Em `0100` o quadro que falta está **dentro da chave**: tirar `.v86_key` + os 7
  `cmp.l` (d2) baixa para 41, exatamente como o `GH_V94_ZD` baixa. d1 (só as
  escritas fora) **não** baixa ⇒ o laço de cópia em si não é o gargalo ali, o
  caminho inteiro do acerto é.
- Em `1100` **nenhuma** ablação parcial mexe: 43 com d1, d2 e d32; só d63 (tudo
  fora) baja para 42. E 42 ainda é **pior que os 41 do `1000`** com o mesmo
  `1100`... ou seja, com o painel ligado existe um quadro que não está nem na
  chave nem no laço de cópia — está no caminho que d63 não cobre: as 5 passadas
  `.v37_lutador` + `.v86_store` do **rebuild** (miss).

Isso inverte a prioridade: em `1100` o inimigo é o rebuild, não a chave. E o ZD
por definição só serve onde o rebuild **não** acontece.

## 4. O GANHO: `GH_V94_ZD` — não reescrever o que não se moveu

A chave do cache devolve `%d6 = (dx<<16)|dy`, o translado acumulado desde o último
rebuild. Com os contadores ligados (`V86_STATS=1`) a fase `0100` em 600 quadros dá
`exato=1118 desloca=72 miss=8`: **93% dos quadros têm translado ZERO** — e mesmo
assim o laço `.v86_t_vivo` ia lá copiar os 80 registros idênticos.

Isso é trabalho puro. O pool baixo (`0x701900`/`0x709900`) não é varrido por
quadro: a V40 limpa só a **sobra** (`old > new`, `tools/v37_boxes.inc:903`), e o
comentário da saída sem desenho diz por escrito que "o conteúdo de 0x701900 em
diante continua valendo porque o jogo não limpa aquela região da fila". Então os
registros do quadro anterior **já são** os deste.

`GH_V94_ZD=1` (tools/v94_patch.py): se `%d6 == 0`, avança `%a1` com `n*8` e não
escreve nada. Não escrever o par `(code,attr)` é o que a sonda `GH_V94_SLIM` faz
sozinha; com os dois ligados a variante `sz` não ganhou nada — ver §6.

Medição (3 rodadas, fases isoladas, controle na mesma janela):

| chip | knob | 0100 só caixas | 1100 HUD+caixas |
|---|---|---|---|
| `063E2518` (entrega) | — | 42 / 42 / 42 | 43 / 43 / 43 |
| `B213C510` | SLIM | 42 / 42 / 42 | **42 / 42 / 42** |
| **`DBCFF43F`** | **ZD** | **41 / 41 / 41** | 43 / 43 / 43 |
| `D5B4595D` | SLIM+ZD | 42 / 42 / 42 | 43 / 43 / 43 |

**As caixas passaram a custo zero sozinhas** (`0100 = 41 = 0000`), reproduzido três
vezes. Falta o caso combinado, que é o uso real (§5).

### RETRATAÇÃO — o ZD é TRAPAÇA, as caixas não ficaram zero

A frase acima durou uma hora. `tools/v94_dump.sh` mede o CONTEÚDO do pool no
instante em que a máquina já varreu o quadro (`register_frame_done`) e devolve
`V86HASH B=<hash>/<registros não-zero>`. Os números, 100% reproduzíveis:

| chip | `0100` B | `1100` B | MED `0100` |
|---|---|---|---|
| `063E2518` (entrega) | `141d1768/**80**` | `141d1768/**80**` | 42 |
| `DBCFF43F` (ZD) | `3c291d34/**40**` | `3c291d34/**40**` | **41** |
| `B213C510` (SLIM) | `c7bedaba/78` | `c92d0931/79` | 42 |

Com o ZD **metade dos registros desaparece da fila no quadro desenhado**: o
`MED=41` não é "caixa de graça", é **caixa ausente** — o bloco de um lutador
deixa de ser escrito nos 93% de quadros em que o translado é zero, e o pool não
segura o valor do quadro anterior como o §4 afirmava. A premissa da V40 — "o
conteúdo de 0x701900 em diante continua valendo porque o jogo não limpa aquela
região" — **não vale para a região que o overlay usa**: o que a V40 enxerga é a
sobra do cursor, não a persistência dos nossos registros. Logo:

- **ZD está morto.** Não existe ganho por "não escrever": o que não é escrito não
  aparece na tela. Isso enterra a família inteira de ideias de "cache persistente
  do pool" (RAW, FORCE, OFF, ZD) — todas as que mediram 41 mediram porque
  **deixaram de desenhar**, não porque economizaram.
- O que sobra como ganho honesto é **escrever menos por registro** (SLIM,
  78/80 registros preservados, `1100` = 42 em 3 rodadas) e **fazer menos
  trabalho por quadro fora da escrita** (§5.1).

A sonda de dump estava quebrada desde que foi escrita, e foi isso que deixou a
família ZD viver tanto: `poolhash` fazia `(k + booleano)` (o `+` amarra antes do
`and` no Lua) e o acumulador por quadro indexava `s`, que não existe dentro de
`register_frame_done` (o nome é `st`). Com `V86_DUMP=1` a sonda entrava em loop
de erro — 68 321 linhas de `V86` repetidas, nenhum `RES`, 7,8 MB de log, 1500 s
de mame queimados. Os dois bugs foram consertados em
`reversal_impl/mame_v48_engine4.lua`, e o acumulador agora varre os DOIS pools
(o banco B, onde os registros realmente moram neste build, e o A).

### 5.1 Onde está o quadro do caso combinado (medido, não teorizado)

Com os knobs de atribuição que já existem no módulo, 2 rodadas idênticas:

| fase | o que pula | `063E2518` | SLIM |
|---|---|---|---|
| `1100` | nada | 43 | **42** |
| `1101` | `SKIP_DRAW` (geometria + escrita das caixas) | **41** | **41** |
| `1110` | `SKIP_PAL` (a chamada de `.v38_pal`) | **42** | 43 |

Caem duas conclusões: (a) cortando o desenho o MED volta exatamente ao piso de
41 ⇒ não sobra custo de hook, de gate nem de fila nativa — o quadro inteiro está
em "geometria + escrita"; (b) a rotina de paleta, que desde a V38.1 não varre
mais nada (seis canetas fixas, escritas idempotentes), ainda custa **um quadro
inteiro** no caso combinado. Isso é trabalho repetido por quadro e é o alvo da
V95: chamar `.v38_pal` uma vez a cada N quadros, mas só quando HITBOX ligado,
menu fechado, luta em andamento e paleta já pintada (`GH_V38_EST=1`) — em
transição um dos gates cai e a chamada acontece no mesmo quadro, então o jogo
nunca fica com as canetas presas na gente. Sondas montadas: `60E718ED` (N=4),
`268936EA` (N=2), `EC3B44E3` (N=8), `BF4B937D` (SLIM+N=4).

Prova visual ainda pendente de registro nesta sessão: rodada real do `sz`
(`/tmp/rodada_sz.png`, `/tmp/rodada_sz_zoom.png`) mostrou painel legível
(`G STRAIGHT 2 STRAIGHT 2 / G UPPER 2 UPPER DASH 2 / HEADBUTT 0 SUPER 2 / 0/50 0`)
e caixas nas 6 cores, mas em quadro de KO — precisa do par controle/variante no
MESMO quadro antes de contar como validação (§7).

## 5. O caso combinado é não-aditivo (e é aí que está o resto)

Com o cinto correto: `0000 = 41`, `1000 (só HUD) = 41`, `0100 (só caixas) = 42`
→ `1100 = 43`. Ou seja, HUD+caixas custa **2** quadros, um a mais do que a soma.
Com ZD as caixas sozinhas ficam grátis (`0100 = 41`) mas `1100` continua 43 ⇒
**com o painel ligado o translado deixa de ser zero** (ou a limpeza de sobra passa
a rodar), e o ganho do ZD não chega no uso real. É o próximo objeto de medida:
rodar `V93_STATS=1` em `1000`/`0100`/`1100` e comparar `exato/desloca/miss`,
`nrec` e o `PLOW` (que é exatamente o indutor do laço de sobra).

## 6. Por que SLIM não ajudou e ainda assim mexeu no 1100

`GH_V94_SLIM` corta ~24 ciclos por registro (58 → ~34, laço de 4 com
deslocamento imediato, `tools/v94_patch.py`) e não mudou `0100` (42 → 42) — o que
reforça que o custo do caminho quente **não é proporcional ao número de writes**.
Mesmo assim ele baixa `1100` de 43 para 42 nas três rodadas: efeito colateral
plausível é o pool ficar com o par `(code,attr)` do rebuild anterior, o que muda
QUAIS azulejos existem em tela (menos/more pixels desenhados) — e o MED é
sensível a pixels? Não deveria, é tempo de 68000 + varredura do MAME. Fica como
pendência de explicação; **não se entrega SLIM sem entender** (registro de
comportamento visual é obrigatório).

## 7. Pendências abertas por esta sessão

1. Validar `ZD` **visualmente** no mesmo quadro contra o controle: dump do pool
   baixo (`V86_DUMP`/`poolhash`) e foto com a mesma contagem de quadros, conferindo
   que as 6 caixas seguem na borda exata e fechadas.
2. Explicar e matar o `1100 = 43` (não-aditividade) — §5.
3. Registrar o resultado das ablações DIAG (FDFFC0D7 / B9658F65 / 21DAE5FE /
   64AE02B4) e fechar a atribuição do quadro que sobra no caso combinado.
4. Só então: gates completos (v89/v90 hud_check, flick `v83_flick_real`, bateria
   `qa_v47_battery.sh`, rodada real com foto lida) e entrega `V95`.

## 8. Como reproduzir

```
bash tools/v94_build.sh <saida> [SLIM] [ZD] [SPIN]     # gate 063E2518 com 0 0
bash tools/v94_diag.sh <DIAG> <saida>                  # ablações da chave
V93_RODADAS=3 V93_FASES="0100,1100" bash tools/v93_med.sh <chip> <lbl> ...
V93_STATS=1 V93_RODADAS=2 V93_FASES="0100,1000,1100" bash tools/v93_med.sh ...
```

Arquivos: `tools/v93_med.sh` (reescrito: tag por fase), `tools/v94_patch.py`
(SLIM/ZD), `tools/v94_build.sh`, `tools/v94_diag.sh`, `tools/v93_base.sh`
(realocação do pool), `tools/v54_med.sh` (cfg/nvram por execução).
