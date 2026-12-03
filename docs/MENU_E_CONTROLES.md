# Menu e controles do reversal — proposta

A sombra permanece a mesma da V9S aprovada na placa: 27 blocos pequenos quadriculados, paleta 9, atributo `1109`, retângulo de 288×96 pixels. Não usar fundo opaco gigante, apagar objetos nativos ou desativar CPS-B. Nenhum renderer foi alterado nesta etapa.

## Entrada pela guia DUMMY

Manter as guias TREINO, DUMMY e BOXER. Acrescentar REV como quarta opção lógica da DUMMY, mas mostrar somente três linhas de cada vez. A janela começa com STUN/POS/DIR; ao descer até REV, passa a POS/DIR/REV. Não criar uma quarta guia nem uma quarta linha simultânea.

Na linha REV da DUMMY, mostrar apenas S/N: S quando houver modo ativo, seleção não vazia e, em UMA, o latch rearmado; N nos demais casos. MODO completo aparece somente no submenu. Esse indicador de uma letra conserva o orçamento: substituir STUN de quatro letras e SIM/NAO de três por REV de três e S/N de uma reduz três objetos em relação ao pior caso antigo de 81.

Start P1 continua sendo a entrada/saída conforme o comportamento existente de segurar e soltar. Coin continua apenas para crédito. Manche para cima/baixo move o cursor. Esquerda/direita troca guia no menu principal. B1 sobre REV abre sua configuração; B2 volta um nível.

## Configuração

O cabeçalho compacto identifica `REV`, personagem P2 e variante N/O. Os aliases de personagem têm no máximo seis letras: BLANKA, BOXER, CAMMY, CHUN, CLAW, DEEJAY, DHAL, DICT, FEI, GUILE, HONDA, HAWK, KEN, RYU, SAGAT e GIEF.

Mostrar quatro linhas: MODO, EVENTO, LISTA e ARMAR. Os valores de MODO são OFF/FIXO/ALEAT. EVENTO usa SEMPRE/QUEDA/EMPE/UMA. LISTA mostra a quantidade selecionada em dois dígitos e abre o catálogo. ARMAR usa SIM/NAO e só tem efeito em UMA.

Dentro dessa configuração, esquerda/direita muda o valor e B1 avança a opção ou entra em LISTA. B1 em ARMAR rearma UMA; B2 retorna à DUMMY. Não trocar de guia enquanto estiver no submenu. Mudanças de modo/evento invalidam uma intenção pendente; não executam golpe enquanto o menu estiver aberto.

## Catálogo paginado

Mostrar três opções por página. Cada linha usa alias do movimento com até oito letras, força com até dois caracteres e S/N para seleção. NADA tem tipo próprio, sem ID ou força nativos. Exemplos de aliases propostos: HEADBUTT, GSTRAIG, GUPPER e SHORYU. As forças LP/MP/HP ou LK/MK/HK continuam separadas do nome.

Cima/baixo percorre a lista e muda automaticamente a página ao ultrapassar a primeira ou última linha. O cursor não dá a volta na lista inteira. Esquerda/direita fica sem função no catálogo, evitando conflito com guias. B1 marca/desmarca; B2 retorna à configuração, conservando as escolhas. Nenhum novo botão é necessário para paginação.

Em FIXO, marcar uma entrada substitui a anterior. Em ALEAT, permitir várias entradas. Seleção vazia não gera pedidos, mesmo que o modo tenha sido escolhido. Throws e CUSTOM não entram na lista executável do núcleo inicial. Entradas com contrato especial ainda pendente não podem ser anunciadas como funcionais apenas porque constam dos dados.

A numeração de página ocupa dois dígitos no cabeçalho. O maior catálogo inicial tem 25 slots, incluindo NADA, portanto nove páginas de três linhas são suficientes. Ao mudar o personagem P2 ou New/Old, cancelar pendente, invalidar a seleção anterior, carregar o catálogo correspondente e voltar a OFF.

## Orçamento de objetos

O overlay existente reserva 81 objetos. A sombra usa 27, restando 54 para texto e cursor. A DUMMY antiga usa 81; o viewport POS/DIR/REV está orçado em 78. Não há margem para acrescentar livremente novos textos na primeira janela.

A configuração foi dimensionada no pior caso em 81 objetos: 27 de sombra, 13 para cabeçalho/página, 20 para rótulos, 16 para valores, um cursor e quatro para o rodapé B1/B2. O catálogo usa no máximo 78: 27 de sombra, 13 de cabeçalho/página, 33 nas três linhas, um cursor e quatro no rodapé.

Esses números são orçamento de layout, não prova de renderização de uma implementação. Espaços devem posicionar colunas sem emitir objetos vazios. A configuração não tem reserva para outra mensagem ou decoração; um texto de status futuro precisará substituir conteúdo, não se somar ao total.

## Relação com o combate

Abrir menu suspende novas solicitações e cancela somente o pedido pendente pertencente ao módulo. Fechar menu não dispara um reversal atrasado. OFF e NADA não desligam a direção forçada já configurada nem congelam o dummy: NADA significa não injetar uma resposta automática.

O input P1, os créditos e o controle físico P2 quando em LIVRE continuam intactos. Este documento não adiciona um novo mecanismo de input; define apenas o comportamento futuro esperado.
