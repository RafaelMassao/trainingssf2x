# V85 - HUD com payload zero: tentativa medida (resultado: -1, nao entregue)

Objetivo pedido: `1000` (so HUD) cair de 44 para 41-42 com o painel na tela.
Caminho escolhido, seguindo a conclusao da V55 ("trocar calculo por copia"):
o modulo `tools/v85_hud_img.inc` mantem em `GH_V85_IMG` (janela `0xFF7B00`,
medida LIVRE) os registros dinamicos do HUD ja resolvidos.  Todo quadro o
guarda compara uma assinatura de 5 longs das FONTES com a sombra e, se igual,
so COPIA (4 `movem` do painel/underlay, o laco das etiquetas com 6 registros,
6 `movem` do bloco).  Nenhum `mulu`/`divu`/varredura por quadro, e a reemissao
continua integral -- o que desaparece e a aritmetica, nao o numero de escritas
(isso e o que diferencia de `GH_V49_PG=1`, que reemitia menos e piscava).

## Medicao (oraculo de sempre, mesmo estagio, chip entregue como controle)
rodada A (`v55_hud1` vs `v55_ctrlA`) e rodadas B/C com nvram limpo
(`v55_novo1796652679` / `v55_novo1796652712` vs o controle na mesma hora):

| chip | 00 | 10 (HUD) | 01 (caixas) | 11 (jogado) | rec fase 11 |
|---|---|---|---|---|---|
| controle `D5AF5DF5` (V83 entregue) | 41 | **44** | 46 | **51** | 266 |
| V85 `46A94EDE` (HUD por copia) | 41 | **43** | 46 | **51** | 262 |

Repetido 2x emparelhado com nvram limpo: mesmo par 44/43 e 51/51 (houve uma
rodada em que os dois chips deram 40/43 -- ruizo de +/-1 da medicao, nao ganho).

## Veredito
1. Trocar calculo por copia devolve **um** quadro no HUD (44 -> 43) e **zero** no
   cenario jogado (11 continua 51).  Ou seja: dos +3 do HUD, ~1 era aritmetica do
   painel e os ~2 restantes estao no que o HUD provoca FORA do proprio corpo
   (o `PREV` do payload sobe de 34 para 47 registros com a copia, ou seja, emitimos
   MAIS registros e ainda assim o MED cai -- a escrita mesmo segue de graca, como a
   sonda PWRITE ja tinha provado).
2. **Nao entregue.** Um quadro na fase que o Massao nao usa, nenhum no que ele usa,
   e o caminho novo ainda desloca o payload: o assert de hook fixo pegou
   `0x382788` contra `0x382794` (12 bytes = 6 NOPs a menos no sled, justamente a
   conta do `GH_V85_PF` que estava sendo ajustada quando o trabalho parou).  Antes
   de qualquer entrega esse assert teria de voltar a bater, mais a bateria V47 e a
   sonda de flicker real.
3. Arvore consertada e fechada no seguro: o gerador mestre tinha ficado com uma
   linha truncada em `tools/build_training_avalaunch_v11_catalog.py:1262`
   (SyntaxError, nenhum build passava) -- reparado, `GH_V85_PF` definido, e o
   default de `GH_V85_IMG` agora e **0**, entao `bash tools/v49_build.sh 0 out 1 1 0`
   reproduz byte a byte o chip entregue (`D5AF5DF5`, conferido nesta sessao).
   O ramo V85 fica no fonte atras da ENV para ser retomado.

## Proximos passos que a medicao sugere (necessarios para chegar a 41 com HUD)
- Fechar a conta dos ~2 quadros que sobraram: o corpo do HUD nao e o unico
  consumidor -- a assinatura/estado que ele le e o que faz o `PREV` subir.  Sondar
  o caminho do painel que roda mesmo quando o bloco ja esta pronto.
- A alavanca maior continua sendo a aritmetica das CAIXAS (fase 01 = 46, +5):
  5 passadas por lutador, tabelas de hit/hurt e nx/ny.  Roteiro em
  `docs/V81_ESTADO_ABLACAO.md` (secao PROXIMA ETAPA).
