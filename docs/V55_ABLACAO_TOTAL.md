# V55/V56 - ablacao total do painel (a pergunta que faltava)

## Medicao (oraculo de quadros, mesmo estagio, ROM10 de sonda)

| encaixe | o que faz | fase 00 | fase 10 (HUD) |
|---|---|---|---|
| `0000` | nada ligado | **41** | - |
| `0100` | HUD cheio (V49a) | - | **44** (+3) |
| PG=1 (V49) | guarda do painel inteiro (nao reemite) | - | **43** (+2) |
| bit7 (V56) | corpo inteiro fora, zero trabalho | - | **41** (+0) |

Registros vivos: HUD cheio = 34 no painel; PG = volta a 153 (baseline); bit7 = 153.

## Leitura

1. **O +3 do HUD esta INTEIRO dentro do corpo de `draw_boxer_hud_fast_v7`.**
   Tirando o corpo (bit7, `addq.l #4,%sp; rts` desviado no primeiro `bsr.w` da
   rotina), o cronometro volta a 41 e a fila volta a 153 registros: nao sobra
   nenhum custo de contexto, de hook, de gate ou de RAM.  Isso fecha o ciclo que
   a V50 nao fechou: as seis CHAMADAS ablacionadas individualmente custavam
   <1 quadro cada, porque o custo e a SOMA dos corpos e dos blocos `.rept`
   inline (underlay de 10 registros e etiquetas de 6).
2. **Cache/nao-reescrever NAO resolve.**  PG=1 prova o contrario do que se
   esperava: mesmo sem reemitir um unico azulejo (rec=153, igual ao baseline) o
   painel ainda custa +2.  O custo nao esta na escrita em gfxram nem na emissao
   em si - a ablacao das caixas ja tinha mostrado isso (com `MIR=0`, escrever
   14.336 azulejos a mais nao mudou nada) - mas no **calculo por registro** e na
   varredura de estado que a propria guarda faz.
3. **Consequencia de projeto.**  Chegar a 41 com HUD ligado nao e questo de
   desligar trabalho (o bit7 "desliga" e custa 41, mas apaga o painel).  E
   questo de trocar o calculo por copia: gerar o painel como um bloco unico ja
   montado na ROM de graficos (placa assada, fundos e etiquetas em runs
   contiguos livres do atlas) e deixar no 68000 apenas os digitos e as barras,
   lidos de tabela pronta, sem `mulu`/`divu` e sem varredura.

## Como o PATCH 56 foi encaixado sem quebrar a ROM3

`rev_object_hook_v11` mora no apendice V11, montado depois do codigo base: o
alvo fixo gravado na ROM3 e `0x382794`, e qualquer byte acrescentado antes dele
desloca o hook (medido: ia para `0x3827ba`).  A sonda entao foi feita como
**substituicao de tamanho identico**: os 4 bytes de `bsr.w gh_v50_d_fontc`
viraram os 4 bytes de `bsr.w gh_v56_entry`, e o despachante novo vive no fim de
`tools/v50_ablate.inc`, depois do apendice, onde nao empurra endereco nenhum.
A ROM3 das sondas continuou `CBD630E9` (igual a V55), entao nada do que foi
medido acima e artefato de ligacao.

Chips de sonda (nao sao entregavel): `/tmp/chip_v56abl.bin` CRC `71231585`,
`/tmp/chip_v56pg.bin` CRC `9A16AC65`.  Entregavel vigente segue sendo a V49a
intacta em `delivery/v49a_rom10_cauda_delta/` (ROM10 `881EF4A0`, ROM3 `4314153A`).

## Proximo passo (implementacao, nao mais medida)

Reescrever a emissao do painel em modo copia:
- fundo xadrez + moldura + etiquetas como **1 bloco assado** na ROM de graficos
  (runs livres medidos: `0x1C094..0x1C09F`, `0x1C0A5..0x1C0AF`, `0x1C0B4`,
  `0x1C0C2..0x1C0CF`, `0x1C0D1..0x1C0DF`, blank `0x1C0E2`), ocupando no maximo
  11 registros fixos;
- carga 2/4/6/8/10/12 e barras de stun por **tabela pronta** (selecao de code por
  linha, sem aritmetica);
- meta: `10 = 41` e `01 = 41` (caixas: cachear a varredura de paleta, que custa
  1 quadro, e cortar o calculo por azulejo com `MIR=0`+`LEAN=1`).

## Adendo (mesma tacada) - dois negativos que fecham rotas

1. **Persistencia morta por outro caminho.** Escrevi um registro no slot 630 com
   `hud 0` (nossa cauda nem roda) e ele desapareceu em ~180 quadros, nos dois
   bancos.  Quem apaga alem do alcance do jogo nao e a nossa `clear_overlay_tail`:
   e o proprio reconstrutor de objetos.  Portanto "escrever uma vez e esquecer"
   esta enterrado duas vezes - no teste da V54 (com HUD) e agora sem HUD.
2. **Aritmetica nao e o gargalo do painel.**  No caminho inteiro so existem
   quatro pares `mulu.w`+`divu.w` (v21_hud_stun.inc:400, 408, 695, 740 - barras
   de stun) e um `divu #10` (linha 777).  Isso vale ~1.000 ciclos, cerca de 1/3
   de quadro.  `fast_decimal_state_v7` ja e tabela (nenhuma divisao).  Trocar as
   quatro contas por tabela nao devolve os 3 quadros.

Resta, coerente com a ablation das caixas, o volume de EMISSAO: 33 registros por
quadro gravados em dois bancos.  O unico caminho com ganho do tamanho
necessario e reduzir o numero de registros com blocos multi-tile (attr nx/ny),
o que exige assar o xadrez na ROM de graficos: runs livres de 14 e 15 codigos
contiguos por linha ja medidos (0x1C0C2..0x1C0CF e 0x1C0D1..0x1C0DF), com passo
de linha 0x10 - exatamente o formato que o bloco de 14x2 consome.

## Adendo 2 - mapa completo do +3 (rodada V58/V59)

Encaixes neutros novos: cauda do HUD desviada por `bsr.w gh_v56_tail` (padrao
`bsr.w clear_overlay_tail` + `rts`, univoco; a do menu e seguida de
`bra.w restore_context`) e alias global `gh_v56_after_labels` instalado no fim
do catalogo (o rotulo local so nasce de patches anteriores).  Segundo byte de
knobs em 0xFF7A24 (`V38_ABL2` no probe) com bit0 = cache da fonte por tick (4).

Medido na fase 1000 (HUD), baseline 41, corpo inteiro fora = 41:

| o que sai | MED |
|---|---|
| nada (cheio) | 43-44 |
| cauda fora | 43 (nao muda) |
| banner fora | 43 |
| barras fora | 43 |
| numeros fora | 45 |
| painel fora | 44 |
| caixas fora (HIT=0) | 44 |
| fonte cacheada (1 a cada 4) | 44 (nao muda) |
| underlay+etiquetas fora | 46 e PREV=179 (confunde: mexe no rastro da cauda) |
| guarda do painel (PG) | 43 com rec=153 (nenhum registro) |
| corpo inteiro fora | 41 |
| MIR=0 | HUD 44, 11 melhora 54 para 51 |

Conclusoes: (a) nem a cauda, nem o banner, nem as barras, nem a fonte, nem o
espelhamento explicam os 2-3 quadros; (b) com o guarda ligado nao ha registro
nenhum de painel (rec=153 = baseline) e mesmo assim continuam os +2, o que junto
com "corpo fora = 41" so deixa uma leitura honesta: o custo e o AGRUPADO de
executar o corpo, nao ha um ponto unico; (c) por isso a rota de micro-otimizacao
esta encerrada - o proximo passo e estrutural (menos registros por quadro com
bloco multi-tile assado na ROM de graficos), que e a unica coisa que muda a
conta em 3 quadros de uma vez.

Alerta de build: com PATCH 55 ligado por padrao, `v49_build.sh 1` nao reproduz
mais o CRC da V49a (sai 22A1D459 contra 881EF4A0 entregue).  A entrega vigente
continua a copia em delivery/v49a_rom10_cauda_delta, nao um build do HEAD.

## Adendo 3 - a rota "menos objetos" tambem saiu neutra (V60)

Xadrez largo assado com sucesso na ROM de graficos (`qa_v20_tree/roms_v55gfx`,
4 EPROMs mudadas, tile 0x1C0C5 conferido como xadrez continuo) e PATCH 58 em
forma estritamente neutra: laço de 10 voltas mantido, 3 entradas viram blocos
nx=8/ny=2 (attr 0x1709, code 0x1C0C2) e as 7 restantes viram registro zero
(marcador de fim de fila).  Build OK, hook em 0x382794, ROM3 `CBD630E9`.

Medido: `rec` caiu de 186 para 179 (sete objetos a menos por quadro, como
projetado) e o MED da fase 1000 continuou **44**.  Ou seja, o numero de objetos
tambem nao e a variavel.  Somando com o resto da sessao: cauda 0, banner 0,
barras 0, fonte 0, espelhamento 0, guarda sem registro 0, objetos a menos 0 --
e mesmo assim `corpo inteiro fora` = 41.  A unica leitura que sobra e que o
cronometro desta sonda nao reage ao trabalho do HUD, e sim a algo que so o ato
de chamar o corpo muda (estado/paleta/ram).  A medicao esta errada em algum
ponto, nao o HUD.
