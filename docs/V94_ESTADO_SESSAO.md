# Estado da sessao 2026-12-11 (V94/V95) — registro para nao perder nada

Entrega vigente continua **V91 `063E2518`**
(`delivery/v91_rom10_caixas_zero/ssf2xjdi_training.10`). Nenhuma sonda desta
sessao foi entregue.

## 1. Cinto de medicao

* `tools/v93_med.sh <chip> <lbl> [...]` — uma tag por (chip,rodada,fase);
  `V93_RODADAS`, `V93_FASES`, `V93_STATS=1` (anexa a linha `V86` no log da fase).
* `tools/v94_dump.sh <fase> <chip> <lbl> [...]` — prova de CONTEUDO do pool no
  instante do desenho (`V86_DUMP=1`), ~30 s por chip, saida `/tmp/v94_dump.log`.
* As linhas `V86` / `RES` / `MARK` ficam em
  `reversal_impl/qa/v37/<tag_sanitizada>.log`; sanitizacao de `v54_med.sh` corta a
  tag em `#`, vira o sufixo em `-` e depois `-`->`_`
  (ex.: `v55#i123_ctrl_0100` -> `v55_i123_ctrl_0100.log`).
* **SEMPRE** olhar `reversal_impl/qa/v51med/<tag>.mame.log` atras de `[LUA ERROR]`
  antes de confiar numa medicao.

## 2. Ablacoes DIAG na fase (3 rodadas identicas, `/tmp/v93_diag_fase.log`)

| ablate | 0100 | 1100 |
|---|---|---|
| ctrl | 42 | 43 |
| d1 (laco sem escrever) | 42 | 43 |
| d2 (pula `.v86_key` + 7 `cmp.l`) | **41** | 43 |
| d32 | 42 | 43 |
| d63 (modulo todo fora) | **41** | **42** |

Leitura: em 0100 o quadro extra esta na CHAVE; em 1100 nenhuma ablate parcial mexe
— so d63 (43->42), ou seja o resto esta no caminho que d63 nao cobre.

## 3. Regua V93_STATS (3 rodadas, fases isoladas)

* ctrl: 0100 = 42 (`exato=1088 desloca=72 miss=8 stores=10`, nrec 40/40,
  rec=233 til=59648); 1000 = 41 (rec=187 til=47872); 1100 = 43 (rec=267 til=68352)
* zd: 0100 = 41 (rec=195); 1000 = 41; 1100 = 43 (rec=229)
* slim: 0100 = 42; 1100 = 42 (3/3)
* piso 0000 = 41, rec=153, til=39168

A cache NAO piora com o painel ligado (miss=8 em todas as fases). O ganho do ZD nao
aparece no 1100 porque la faltam ~2 degraus, nao 1.

## 4. RETRATACAO: o ZD e truque (pool nao persiste)

`tools/v94_dump.sh` mede o conteudo do pool em `register_frame_done`
(instante do desenho). Banco B: def `141d1768/80`, **zd `3c291d34/40`**,
slim `c7bedaba/78` (0100) e `c92d0931/79` (1100); `MARK hi=879` (def) vs
`hi=839` (zd). Com ZD metade dos registros desaparece da fila => as caixas de um
lutador param de ser desenhadas.

**Consequencia geral:** toda a familia "nao escrever" (RAW, FORCE, OFF, ZD) mediu 41
porque parou de desenhar, nao porque economizou. **ZD esta morto.**

## 5. Atribuicao de custo por fase (2 rodadas)

* `1101` (pula geometria + escrita) = **41** no ctrl e no slim => todo o custo das
  caixas esta em geometria+escrita; hook, gate e fila nativa nao custam nada.
* `1110` (pula `.v38_pal`) = **42** no ctrl => a chamada da paleta custa um quadro
  no caso combinado.

## 6. V95 `GH_V95_PALDIV` (paleta periodica) e a grade do 1100

`tools/v95_patch.py` + `tools/v95_build.sh <saida> [SLIM] [ZD] [PALDIV] [SPIN]`
(gate `063E2518` OK). Chama `.v38_pal` 1 a cada N quadros, so com HITBOX ligado,
menu fechado, luta (`0xff8008==0x000a`) e `GH_V38_EST != 0`; semente
`move.b #1,GH_V95_PALCNT` (RAM `0xff7a3c`) no bloco de 1a passada.

Chips: p2 `268936EA`, p4 `60E718ED`, p8 `EC3B44E3`, p16 `2EF2FABE`, p32 `70108045`,
sp8 (SLIM+8) `3397CF73`, sp16 `F15E712E`, slimp4 `BF4B937D`.

Grade fase 1100 (2 rodadas, identicas): ctrl 43 | **slim 42** | **p4 42** |
**p8 42** | **p16 42** | p32 43 | **sp8 42** | sp16 43. Em 0100 todos = 42.
Tres rotas independentes para 42 no combinado; nenhuma chegou a 41; os cortes NAO
somam.

## 7. Layout real verificado

* `BANCOS = {0x700000, 0x708000}`; no build entregue a fila inteira do jogo mora no
  **banco 1** (`MARK b0 nz=0 | b1 hi=879`); os registros do overlay estao em
  **0x709900** (V86HASH "B"); **0x701900 ("A") fica zerado sempre**.
* Cache geometrico em RAM `0xFF7100` / `0xFF7470` (+44 nrec, +46 assinatura a5xx).
* `azulejos()` varre os 1024 registros dos dois bancos somando nao-zero de `attr`
  (+6) e pixels `(nx+1)*(ny+1)`.

## 8. Pendencias desta perna

1. `tools/v95_foto.sh` (escrito, **nunca executado**): captura deterministica com
   `-aviwrite` + ffmpeg em quadro exato. Validar `-video soft -window` sob Xvfb
   `:83` nao travar no start.
2. Validar IMAGEM dos candidatos a 42 no 1100: **slim** (por que 78/80 registros?) e
   **p8/p16** (conferir as 6 cores; risco = canetas velhas durante fade/KO).
3. Se nao houver 41 honesto no 1100: atacar ciclo no caminho quente na ordem —
   (a) encolher os `movem` da entrada e de `.v38_pal`; (b) `.v86_t_cp` com
   autoincremento puro / `movem`; (c) assinatura crua de 8 longs antes de `.v86_key`
   com fallback integral quando a amarela estiver no cache.
4. Antes de qualquer outra medicao: snapshot + commit + push.

## 9. Comandos

```
bash tools/v95_build.sh <saida> [SLIM] [ZD] [PALDIV] [SPIN]   # gate 063E2518
bash tools/v93_build.sh <force> <saida> [halfsh] [never] [off]
bash tools/v94_diag.sh <DIAG> <saida>
V93_RODADAS=3 V93_FASES="0100,1100" V93_STATS=1 bash tools/v93_med.sh <chip> <lbl> ...
bash tools/v94_dump.sh <fase> <chip> <lbl> [<chip> <lbl> ...]
bash tools/v95_foto.sh <chip> <lbl> [nfase]
bash tools/v91_rodada_real.sh <chip> nome              # relativo, nao absoluto
cp /home/ubuntu/trainingssf2x/src/asm/modules/v37_boxes.inc tools/v37_boxes.inc
```

Chips em `/tmp`: `chk_def.bin` `063E2518`, `chip_v94_slim.bin` `B213C510`,
`chip_v94_zd.bin` `DBCFF43F` (morto), `chip_v94_sz.bin` `D5B4595D`,
`chip_v93_h10.bin` `2F57D1B1`, `chip_v93_h10.bin` e os 8 chips V95 da secao 6.
