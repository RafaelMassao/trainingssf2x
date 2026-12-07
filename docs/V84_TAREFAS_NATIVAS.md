# V84 - tirar trabalho do JOGO ORIGINAL: varredura das 16 tarefas nativas

Pergunta do Massao: o que da para cortar do jogo original para liberar quadro?
Medido uma por uma, no oraculo de sempre (mesmo estagio, chip PG=0 entregue
D5AF5DF5, fase 11 = 51 quadros, rec 266).

## A descoberta que invalida a ablatcao anterior (V80)
A V80 zerava REGISTROS DA FILA ja montados, dentro de `register_frame_done` -- ou
seja, depois do 68000 ter gasto o ciclo. Isso nunca poderia liberar quadro, e por
isso os 7 modos (topo/hud/cod7/meio/chao/codeE) deram 41/55 identicos. A alavanca
certa e impedir o CODIGO nativo de rodar.

## Onde mora o trabalho nativo
A ROM3 tem o escalonador do jogo: tabela de 16 tarefas de 32 bytes em `0xFF0000`.
Prova estatica: init em `0x78140` (`lea %a5@(-32768),%fp`, 16 vezes, long escrito em
`+12`; `+4` = vetor de codigo, medido `0x0009d6` para quase todas); laco principal em
`0x78230` (`move.b (a0),%d1; cmpi.b #4,%d1; bcc sair` -- so roda tarefa com byte+0 < 4).
Sonda nova: `V38_TASKS` (mask hex) + `V38_TMODE` no `reversal_impl/mame_v48_engine4.lua`
(TMODE 0 = escreve 4 no byte+0; TMODE 3 = escreve o `rts` de `0x7826e` no vetor `+4`).
Script: `tools/v84b_tasks.sh <chip> <modo> <fases> <timeout> <de> <ate>`.

## Resultado (TMODE=3, uma tarefa morta por vez, fase 11)
| tarefa | resultado | leitura |
|---|---|---|
| t0, t1, t6, t8, t9, t10 | **sem RES** (a luta nao chega a acontecer) | essenciais: cena/luta/entrada |
| t2 | MED=-151, rec 231 | estado corrompido, sem sinal |
| t3, t4 | MED=9, DEC=107/600 (normal e DEC=0/600) | sao a logica de round/relogio; matar delas nao e corte util, e a fisica do pulo muda entao o MED deixa de valer |
| t5, t7, t11, t12, t13, t14, t15 | **MED=51, rec=266, til=68096, PREV=34, PLOW=80 -- identicos ao baseline** | **inerentes: nao gastam nada** |

Com TMODE=0 (park via byte+0) t0/t1/t2 tambem quebram antes da luta: as tarefas do
opcao mais alta da tabela sao as unicas com trabalho de verdade por quadro.

## Conclusao
1. Nao existe gordura cortavel no escalonador do jogo original: as 7 tarefas que
   sobrevivem sao as que nao fazem nada neste cenario, e as 6 que fazem algo sao as
   que sustentam a luta. Cortar "coisas do jogo" por aqui libera **zero** quadros.
2. A plateia animada, o relogio e os sprites de HUD do jogo nao sao tarefas
   separadas -- estao dentro das tarefas essenciais (t0/t1/t6/...), entao para
   remove-los seria preciso reescrever o laco de objetos da cena (RE pesado, com
   risco de travar o jogo) e o ganho esperado e pequeno: 51 = 41 (jogo) + 10 (nosso
   calculo), e o jogo sozinho ja mede 41 com folga zero -- o +10 e tudo nosso.
3. Alavanca viva continua sendo a do `PROXIMA ETAPA` em `V81_ESTADO_ABLACAO.md`:
   reduzir o calculo por retangulo dentro de `gh_v37_boxes_v37` (5 passadas por
   lutador, tabelas de hit/hurt, aritmetica nx/ny). A escrita ja esta provada gratis
   (sonda PWRITE), entao da para gastar mais registros em troca de menos aritmetica.

## Higiene
Nada do kit mudou: `chip_blk1.bin` (D5AF5DF5) e o que o usuario tem na placa. As
sondas V84 so mexem em RAM do jogo durante a medicao (`0xFF0000`) e so com
`V38_TASKS` definido; sem a ENV o oraculo se comporta como antes (conferido:
`v55_tk0` fase 00 = 41, rec 153).
