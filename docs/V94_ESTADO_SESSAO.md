# Estado da sessão 2026-12-11 (V94) — para não perder nada se o contexto fechar

## Números medidos (cinto correto: tag por (chip,rodada,fase), Boxer id 10, pulo neutral)

Defeito A do cinto (cfg/nvram herdados) já estava consertado em `tools/v54_med.sh`.
Defeito B, descoberto hoje: `tools/v93_med.sh` rodava várias fases na MESMA tag ->
refeito com uma tag por fase. Consequências:

| chip | CRC32 | knobs | 0000 | 1000 | 0100 | 1100 |
|---|---|---|---|---|---|---|
| entrega V91 | `063E2518` | — | 41 | 41 | 42 | 43 |
| régua HALFSH (10 rec) | `2F57D1B1` | HALFSH=3 | 41 | 41 | **42** (era "41") | 42 |
| copia magra | `B213C510` | SLIM=1 | 41 | 41 | 42 | **42** (3/3) |
| **delta zero** | **`DBCFF43F`** | **ZD=1** | 41 | 41 | **41 (3/3)** | 43 |
| SLIM+ZD | `D5B4595D` | ambos | 41 | 41 | 42 | 43 |

Também mortos hoje (todos com o cinto A, reconfirmados estruturalmente): RAW
`13A1933C`=42, FORCE `75922F16`=42, OFF `4B78AC75`=42, realocação do pool p/ 736
`CD7F30E1`=42 e p/ 640 `5C9A3600`=42 (hi 879->719, nz 233->170), DIAG=2 `B9658F65`=42,
DIAG=56 `21DAE5FE`=42 (esses dois com cinto A; régua nova com cinto B em andamento:
d1 FDFFC0D7, d2 B9658F65, d32 21DAE5FE, d63 64AE02B4).

## Gráfica: a rota do sprite blocado está MORTA por espaço

Varredura das 131072 células endereçáveis (`tools/gfx_bake.load_decoded`, mesma fonte
do `tools/gfx_atlas.py`): 130823 usadas, **249 livres**, maior corrida 15,
**zero grupos de 16 alinhados livres** (0 de 2048 em 0x18000-0x1FFFF). Como o bloco
CPS-2 consome um grupo de 16 códigos por linha de azulejos, não há onde assar as 16
variantes de "célula de início parcial" que dariam 1 registro por borda.
=> Nada de EPROM de gráfica para zerar as caixas.

## O que é ZD e por que é legítimo

`.v86_t_vivo` recebe `%d6 = (dx<<16)|dy` (translado acumulado desde o último rebuild).
`V86_STATS=1` na fase 0100/600 quadros: `exato=1118 desloca=72 miss=8` -> 93% dos
quadros têm delta zero e mesmo assim o laço copiava os ~80 registros idênticos.
O pool baixo NÃO é varrido por quadro (V40 limpa só a sobra `old > new`,
`tools/v37_boxes.inc:903`; a saída sem desenho documenta que 0x701900+ continua
valendo), então pular a escrita é seguro. ZD avança `%a1` de `n*8` e pula para
`.v94_zfim` (depois do laço, antes de `add.w %d3,%d4` para a contabilidade fechar).

Riscos a cobrir antes de entregar:
1. Prova visual no MESMO quadro contra `063E2518` (pool dump `V86_DUMP`/`poolhash` +
   foto), conferindo as 6 caixas na borda exata e fechadas.
2. Colisão com o cursor do jogo (`GH_V40_QGUARD`/`GH_V40_COLL`): se o jogo pisar o
   pool, o ZD deixaria registros podres -> forçar rebuild quando COLL contar.
3. Troca de personagem/round/pose: rebuild escreve os dois longs, então refaz ✓.

## Próximo passo imediato

Explicar a não-aditividade: 1000=41 e (com ZD) 0100=41 mas 1100=43. Rodar
`V93_STATS=1 V93_RODADAS=2 V93_FASES="0100,1000,1100" bash tools/v93_med.sh
/tmp/chk_def.bin ctrl /tmp/chip_v94_zd.bin zd` e comparar `exato/desloca/miss`,
`nrec`, `PLOW`, `mk/hi/nz`. Hipóteses: com painel ligado o delta deixa de ser zero
(o cursor/limites mudam) ou o laço de sobra passa a rodar (PLOW oscila).

## Comandos

```
bash tools/v94_build.sh <saida> [SLIM] [ZD] [SPIN]   # gate: 0 0 -> 063E2518
bash tools/v94_diag.sh <DIAG> <saida>                # 1 2 4 8 16 32 63
V93_RODADAS=3 V93_FASES="0100,1100" bash tools/v93_med.sh <chip> <lbl> ...
bash tools/v91_rodada_real.sh <chip> rodada_x        # foto <rodada_x>.png (relativo!)
cp /home/ubuntu/trainingssf2x/src/asm/modules/v37_boxes.inc tools/v37_boxes.inc  # limpar knobs
```

Git da sessão: commit `fc45947` (fix do cinto A + retratações) já pushado em
`RafaelMassao/trainingssf2x` main. Faltam commitar: `tools/v93_med.sh` (tag por
fase), `tools/v94_patch.py`, `tools/v94_build.sh`, `tools/v94_diag.sh`,
`tools/v93_base.sh`, `docs/V93_FILA_E_CURVA.md`, `docs/V94_ESTADO_SESSAO.md` e os
ajustes em V91/V92/CHANGELOG.

ROM recomendada ao usuário continua **`063E2518`** (nenhuma sonda é entregue).
