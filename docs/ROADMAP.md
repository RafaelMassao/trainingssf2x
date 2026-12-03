# ROADMAP — o que está anotado e ainda não foi feito

## Prioridade máxima (regra do Massao): o jogo tem de rodar sem engasgo

**V44 — menos registros por quadro, nunca menos reemissão.** A V43 provou por medida que a fila
de objetos é limpa a cada quadro, então a única alavanca honesta é emitir menos registros:

1. **Pool das caixas** (o maior consumidor: `PLOW` = 136 registros/quadro; fase 01 = 46 contra
   40 do cenário limpo). Traços horizontais/verticais com `nx=2` e runs colineares unidos.
2. **Moldura do painel**: 22 registros → ~17 com blocos 32×32 (`attr` nx=2/ny=2, tiles
   consecutivos verificados por foto antes de usar).
3. **Pastilhas das barras de stun** (24 registros = 2 barras × 12 segmentos): menos segmentos ou
   segmentos bloco.
4. Revisitar `divu.w` no caminho do HUD (aritmética de carga/stun: `v21_hud_stun.inc` ~354,
   399-400, 436) — `divu.w` no 68000 custa ~160-300 ciclos, e parte disso pode virar tabela.

Gate de aceite de qualquer V44: `docs/VALIDACAO.md` seção 3, com **MED ≤ 40/43/45/50**, FLICK
0/140, stress 4000 com soco real `VIVO`/`fora=0`, `PLOW>0`, palco ≥ ~118, e painel idêntico à
V42 nos mesmos frames.

## Backlog de produto (não começar sem pedido)

- **Mais variedades de reversal** e cobertura por personagem além do catálogo atual.
- **Painel sólido sem emendas** visuais entre os blocos do xadrez.
- Itens do script de treino de referência que ainda não entraram (o que o Massao usar de verdade).
- **Moldura de 2 px** como opção de menu.
- **Caixas não desenham no modo 1P vs CPU** (`PLOW = 0` nessa configuração): descobrir se é o gate
  de estado do P2 ou a tabela de lutador ausente, e decidir se vale a pena.

## Dívida técnica / disciplina de bancada

- Guardar cópia **versionada** dos `.inc` antes de experimento arriscado (o build sobrescreve
  `/tmp/v21_hud.keep.inc`, e isso quase custou a V42).
- Baterias de teste hoje dependem de variáveis de ambiente soltas (`V37_CHIP`, `V38_TAG`,
  `V38_CAM`, `V38_FASES`, `V38_NF`, `V38_CHAR`); consolidar em um runner só.
- Nomes de input do MAME são frágeis entre versões (o `P1 Strong Punch` fantasma): validar os
  campos no início de cada cinto e falhar alto.
- Métricas de host (`Average speed`) estão documentadas como fracas; manter MED como primária.
