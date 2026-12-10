# V49 — como chegar a custo ZERO com HUD e HITBOX ligados

## Diagnóstico da V48 (medido)
* O que alonga o quadro (pulo 41 -> 51) e o **crescimento da lista de objetos**, não o nosso
  codigo: `SKIP_DRAW` nas caixas devolve MED ao piso (41) sem mudar o calculo.
* V44 (412 registros, 104.704 azulejos) e V47 (275 registros, 70.144 azulejos) dao o MESMO MED
  => nao e linear com azulejo; e o custo de a lista ficar maior (o chip de video disputa o bus).
* Logo "PREV 34 -> 0" nao se ganha escrevendo mais barato na lista: tem de **sair da lista**.

## Estrategia escolhida — pintar numa camada de plano (TX), nao em objetos
O CPS-2 tem 4 camadas: OBJ (lista de objetos, custo proporcional ao conteudo), SC1, SC2 e
**TX (plano de texto 64x32 de 8x8)**, varridas pelo chip de video com custo FIXO por quadro
(entre 0 azulejo desenhado e 2048 azulejos o trabalho do chip e o mesmo). Escrever o HUD/
caixas no TX:
  * **0 registros de objeto** => PREV 0, PLOW 0, lista inalterada => pulo volta ao piso;
  * painel estatico escrito UMA vez ao ligar o HUD (o jogo so re-inicializa o TX em transicao);
  * por quadro, apenas as celulas que mudam (6 numeros de carga + 2 barras) = ~20-40 word-writes;
  * caixas: contorno como celulas de linha do TX (horizontal = tile de borda repetido, vertical
    = tile de lado, cantos dedicados) => ~300-500 word-writes/quadro, sem tocar a lista;
  * cor vem da linha de paleta por celula (ja temos as 6 canetas dos baldes) => zero custo;
  * prioridade do TX sobre OBJ/SC1/SC2 se acerta no registrador de prioridade (escrever no hook
    se o jogo mexer nele).

## Riscos a conferir antes de escrever 1 byte de assembly
1. Onde fica o TX no espaco do 68k (base/stride/formato da celula) e o registrador de prioridade
   -> ler a fonte do MAME (capcom/cps2.cpp + video/cps2_v.cpp), nao chutar.
2. O TX esta em USO na luta? (KO/PERFECT/"PRESS START" podem usar). Sondar a RAM do plano e
   comparar attract x luta; se usado, escolher SC2 (ou TX so na area livre do plano).
3. Escrever no TX durante a luta nao colide com o jogo reescrevendo o plano? (se o jogo so
   escreve no attract/na transicao, o nosso re-recho de 1 quadros basta).
4. Manter invariantes: flicker 0 (banco unico do TX nao tem alternação => nao ha risco dos
   dois bancos da V43), sem escurecer, sem reset, MED de volta a 40-41.

## Criterio de aceite
PREV=0, PLOW=0, MED do piso (40-41) com HUD+HITBOX ligados, painel e caixas identicos na tela,
flicker 0/140, menu 0/60, dark/stress/repro verdes, ghost vivo, ROM3/ROM4 inalteradas.
