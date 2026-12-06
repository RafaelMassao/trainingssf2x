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
