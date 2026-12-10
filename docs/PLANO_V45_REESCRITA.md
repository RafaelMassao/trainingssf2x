# V45 — Reescrever pensando em custo (documento de estratégia, sem código)

Pedido do Massao (03/12 05h55): pensar fora da caixa, com acesso irrestrito a todas as
memorias, em como reduzir o custo para HUD + HITBOX rodarem juntos sem engasgo.

## 0. Respostas diretas as tres perguntas dele

- **"Da pra criar as hitbox fixas e so fazer uma call?"** — em parte. A *arte* e a *rotina*
  podem virar uma chamada com tabela, mas a **geometria nao e fixa**: tamanho e posicao vem
  das tabelas nativas de caixa e mudam a cada frame de animacao. O ganho real nao esta em
  "uma call", esta em **reduzir o numero de registros por caixa** (bloco 32x32 em vez de
  16x16 + azulejo de contorno assado). Caixa de ~20 registros pode cair para 4-6 registros
  mantendo precisao de pixel.
- **"Da pra editar os sprites e ja inserir as box neles?"** — assar azulejos novos na ROM de
  graficos: sim, e a ideia mais forte desta lista (ve Secao D). Mas **nao** da para assar
  dentro dos sprites dos lutadores: a caixa nao acompanha o sprite (mesmo frame de animacao,
  hitbox em offset diferente do desenho) e os sprites sao compartilhados entre golpes.
- **"Pensar em outra logica?"** — sim, e a logica nova e: **parar de pagar duas vezes**
  (espelho manual) e **parar de calcular o que so precisa ser copiado**. Isso e A + B abaixo.

## 1. Modelo de custo — o que realmente pagamos por frame

Tres termos, e so o primeiro e "nosso codigo":

1. **Ciclos de CPU das nossas rotinas.** Medido na bancada: caminho antigo ~170 ciclos por
   registro; `WREC2` ~64 ciclos por registro **x 2** (espelho nos dois bancos). Com tudo
   ligado passamos de ~113-138 registros proprios do jogo para **~136 registros nossos por
   frame** (`PLOW 82-88` so com caixas, `PREV` 113-138 do jogo).
2. **Esperas de barramento (o termo que ninguem contou).** Fato de hardware confirmado hoje:
   os chips de video dividem a RAM com o 68000 e **haltam a CPU** para ler parametros de
   objeto/tile. Traduzindo: **cada objeto extra que criamos custa ciclo de CPU do jogo, nao
   só do nosso hook**. E a explicacao natural do custo ser superlinear — HUD +4, caixas +5,
   os dois juntos +13 (`MED 41/45/46/54`).
   Consequencia pratica numero 1 do projeto: **registrar menos vale mais do que codigo mais
   rapido.** Reduzir 136 registros para ~50 deve derrubar o MED mais do que qualquer
   micro-otimizacao de instrucoes.
3. **O orcamento do proprio motor.** O jogo ja gasta (base `MED 41` sem nada nosso) com
   animacao de fundo, IA, timer, paleta, etc. Cortar aicois inuteis no modo treino e a unica
   forma de baixar o *piso* (Secao D item 6).

## 2. Fatos de hardware verificados nesta rodada (fonte: driver `cps1_v.cpp` do MAME 0.264
## e estudo publico do CPS-1; aplicavel a CPS-2, que e "idntica, com RAM de sprite dedicada")

- **Nao existe escala/zoom de objeto.** Nenhuma ocorrencia de campo de magnificacao no
  formato do registro de objeto. Sonho de "esticar um contorno" morreu ai.
- **Base da OBJ RAM e fixa** (`0x7000`), mesmo escrevendo `0x7080` no registrador
  `CPS2_OBJ_BASE` (testado em hardware real por quem documentou); o que esse registrador
  faz de provavel e **selecionar o banco** exibido. Isto e a chave do item A.
- **Terminador da lista = byte alto de cor `0xff00`** (o chip varre ate o marcador, com teto
  de ~256 registros por janela lida no emulador; no hardware a varredura e por framebuffer,
  com capacidade de centenas de objetos por frame). Nada de limite "32 por linha" como NES.
- **Paleta e copiada por DMA 1x por frame** da RAM de video: cor nao custa registro (ja
  explorado: 1 azulejo branco serve as 6 cores de caixa), mas efeito raster de paleta nao rola.
- **Camadas:** SCROLL1 8x8, SCROLL2 16x16 (com rowscroll por linha, usado em SF2), SCROLL3
  32x32, OBJ, 2 starfields. **Na CPS-2 os starfields nao tem ROM** -> inuteis. Nao existe
  "text layer" na CPS-2 (era CPS-1 e assim mesmo via tilemap).
- **Priority mask**: tiles da camada logo abaixo dos objetos podem ter pens com prioridade
  sobre sprites. Vale lembrar se um dia quisermos que o menu "fure" o fundo sem objeto extra.

## 3. As alavancas, ordenadas por (ganho / risco)

### A. Espelho gratis: deixar o motor fazer a copia A->B — ganho ate 50%, risco medio
Hoje escrevemos cada registro duas vezes porque provamos (sonda `mame_v44_mprobe.lua`) que o
fundo do menu nao existia no banco espelhado. **Ainda nao sabemos quem propaga o banco A para
o banco B.** Tres possibilidades, cada uma com um ganho diferente:
- **A1. O jogo faz um loop de copia no IRQ com contador = tamanho da lista dele.** Nosso overlay
  mora *depois* desse contador (registros 621..800), entao nunca e copiado. Se for isso:
  colocar nossos registros **dentro** do intervalo copiado (logo apos o terminador do jogo)
  ou estender o contador no ROM3 -> espelho de graca, escrevemos 1 vez. Custo zero extra,
  ganho imediato de ~2x em painel, barras, caixas e menu.
- **A2. O hardware alterna os bancos via registrador `CPS2_OBJ_BASE`.** Se o jogo escolhe o
  banco "a ser preparado" por software, entao nosso hook pode **ler o banco alvo** e escrever
  so nele. Metade do custo, mas exige descobrir onde o jogo mexe nesse registrador.
- **A3. O jogo realmente escreve nos dois bancos (build duplo).** Entao nada a explorar;
  ficamos com B e C.
**Experimento decisivo (antes de qualquer codigo):** watchpoint de escrita em `0x709368`
durante a IRQ e rastrear o PC; desmontar ao redor; ver se existe `move.l (a0)+,(a1)+` com
contador em registro/RAM. Nosso ferramental de watchpoint ja resolve isso em ~1 hora.
**Rede de seguranca:** manter o modo espelhado atras de uma flag de build, para poder medir
A/B e reverter em 1 comando se aparecer flicker na placa real.

### B. Copiar em vez de calcular (template em ROM + memcpy) — ganho 2-3x, risco baixo
O erro da V43 nao foi "bloco estatico", foi **escrever uma so vez e esperar persistencia** (o
motor limpa a regio a cada frame). Copiar **todo frame** um bloco ja montado na ROM10 custa
~2-4 ciclos por long, contra ~16 do `WREC2` por campo. Como a ROM10 tem 512 KB e usamos 22 KB,
o espaco e gratuito. Formato: para cada regiao (grade do painel, moldura, rotulos de texto,
abas do menu, fundo do menu) uma tabela de registros prontos + um laco reto de `move.l`.
**Hibrido obrigatorio:** o que muda (numeros de carga, agulhas das barras, valor das opcoes)
continua calculado; o que e fixo (746 bytes de rotulos do painel, 91 registros do menu) vira
copia. Combinado com A, da para chegar a ~1/5 do custo atual nas partes estaticas.

### C. Geometria: menos registros por pixel — ganho ~40%, risco baixo
- Blocos **32x32** (nx=2/ny=2) na grade de fundo e na moldura: metade a um quarto dos registros
  para a mesma area. (Backlog ja anotava "moldura 22 -> 17 registros"; com 32x32 e menor ainda.)
- **Barras de stun como azulejos de nivel**: hoje a barra e desenhada agulha por agulha. Um
  azulejo por faixa (cheio/meio/vazio, nas 4 cores que o jogo ja tem) reduz cada barra a 1-3
  registros em vez de ~34. Perde resolucao de 1 ponto; compensa com o contador numerico que ja
  existe no painel. Precisamos escolher: resolucao vs. custo (pergunta ao Massao, Secao 6).
- **Rodape/laterais do menu** em segmentos de 32 px: 18 escritas -> 9.
- **Teto rigido de registros por frame** com politica de degradacao: hoje o que passa do teto
  (`OBJ_END`) e descartado na ordem do laco; com prioridade explicita (painel > barras >
  caixas ativas > menu) a queda de orcamento fica previsivel em vez de aleatoria.

### D. Assar azulejos de contorno na ROM de graficos — o salto quantico das caixas, risco alto
Um azulejo 32x32 (ou 16x32/32x16) cujo desenho **ja e o contorno de 1 px com centro
transparente**, e mais 2 ou 3 variantes de canto/borda, faz uma caixa inteira virar
**4-6 registros com precisao de pixel**, em qualquer cor (cor vem do campo de paleta, de graca).
Custo das caixas cairia de ~136 registros para algo como 25-35 por frame — o maior ganho
isolado do projeto e a resposta certa para "editar os sprites".
Pre-condicoes a verificar (sao o motivo do risco alto):
1. As ROMs de graficos deste set estao em layout plano ou embaralhadas? A placa e uma conversao
   Avalaunch/Phoenix rodando **sem a criptografia CPS-2**, entao o grafico provavelmente esta no
   formato cru que o driver des-embaralha — precisamos confirmar que podemos reembaralhar
   identicamente antes de prometer nada. Se nao der, a alternativa e **regravar uma EPROM de
   grafico a mais** com tiles novos (o Massao tem gravador, mas deixa de ser "so a ROM10").
2. Indice de tile livre que o jogo nunca use (temos mapa das regies de objetos/tiles medidos).
3. Formato de 4 bits/pixel com pen 0 transparente na area da lista de graficos correta.
**Isso e uma decisao do Massao, nao minha** (muda o que ele regrava na placa).

### E. Atualizar valores a cada 2 frames (sem flicker) — ganho ~50% da parte dinamica, risco baixo
Como ja escrevemos nos dois bancos, a imagem do frame anterior **continua valida** no outro
banco. Entao os campos lentos (numeros de carga, barras de stun, rotulos) podem ser
reemitidos a cada 2 frames sem buraco visual algum: o conteudo nao muda, so deixamos de
reescrever. Nao funciona para as caixas (mudam a cada frame e o atraso de 1 frame vira "arrasto"
visivel na frente do boneco) — mas funciona para **tudo do painel** e para o **menu parado**.
Versao mais forte: so reemitir quando o valor mudou (dirty-check em RAM); no painel do Boxer a
carga muda em talvez 1 frame em cada 10.

### F. Cortar o custo nativo do jogo (abrir orcamento) — ganho alto, risco medio
Nada disso serve para treino e cada item tem trabalho por frame: animacao de fundo/plateia,
bandeira, agua/reflexos, **cronometro** (digitos + relogio), faiscas/particulas, fades de
paleta, processamento do modo demo/attract, tratamento de fichas/creditos, poses de victoria
e, o maior de todos, **a IA do oponente** quando o dummy esta travado numa direcao (podemos
injetar input direto e desligar o cerebro). Cortar IA + animacao de palco deve valer varios
pontos de MED — e a unica alavanca que baixa o piso `41`.
Regra: um corte por vez, cada um atras de flag, medido com `MED` e com o cinto de stress
(4000 frames) + repro de rounds/transicoes. Nada entra sem os dois verdes.

### G. Nao fazer (ja medimos, nao da): escrever uma vez e esperar persistencia (V43);
varrer ate `OBJ_END` para limpar o rastro (179 escritas por frame ~ 3 mil ciclos — trocar por
limpar **so o range sujo do frame anterior**, que e um ganho facil e esquecido); desenhar texto
glifo por glifo com calculo de posicao quando a tabela resolvida cabe na ROM (voltar em B).

### H. Reescrita total ("achar um espaco adequado, editar do zero") — o que ele pede ha semanas
Um unico **compilador de overlay**: uma descricao declarativa por aba/regiao (x, y, tile, attr,
tipo estatico/dinamico, prioridade), um motor de uma passada por frame com orcamento rigido,
areas de RAM separadas por feature e dirty-checks. As alavancas A-F deixam de ser remendo e
viram parametros. Codigo: reescrita dos ~22 KB de payload (a ROM10 cabe 20x isso). Gate:
mesma bateria de cintos que ja temos + nao piorar nenhum numero da V44.

## 4. Sequencia proposta (V45 -> V48), cada etapa com numero proprio

1. **Profiler de custo por feature** (registros/frame e ciclos analiticos por regiao: painel,
   barras, texto, menu, caixas). Sem isso qualquer reescrita e chute. *Nao mexe no jogo.*
2. **Experimento A** (watchpoint da copia de banco). Resultado decide A1/A2/A3. Se A1/A2:
   remove o espelho -> mede `MED` com tudo ligado. Meta: 54 -> ~47-49.
3. **Templates (B) + fim do varredura ate OBJ_END (G)** -> meta: `MED` com tudo <= 45.
4. **Geometria 32x32 e barras por azulejo (C)** -> caixas + HUD conjuntos em `MED` <= 43.
5. **Dirty-check / 2 frames nos campos lentos (E)** -> sobra de orcamento para as caixas.
6. **Cortes nativos (F)** se ainda quiseremos folga (para ligar as 6 caixas completas, inclusive
   hurtbox/colide no modo 1P vs CPU, que hoje nem desenha porque `PLOW=0`).
7. **Decisao D** (tiles assados) so com o Massao a bordo, porque implica regravar EPROM de grafico.
8. **Reescrita H** depois que as alavancas estiverem medidas — reescrever sem o profiler seria
   repetir o ciclo de remendo que gerou a V43.

## 5. Perguntas que precisam dele (decisao de usuario, nao tecnica)

1. Topa regravar **uma EPROM de grafico** alem da 10, se isso for o que faz as caixas ficarem
   de graca? (D) Se nao, ficamos em C + B + A e o teto de qualidade das caixas e menor.
2. Nas barras de stun: prefere **resolucao de 1 ponto** (caro) ou **azulejos por faixa** (barato)?
3. Aceita que os **numeros do painel** atualizem a cada 2 frames (invisivel a olho) para
   liberar ciclo para as caixas? (E)
4. Quais caixas sao realmente uteis no treino dele, para cortar o resto: hitbox, hurtbox,
   colide, agarron (amarelo), agarron no ar (preta), pushbox? Cada tipo a menos = ~20 registros.
5. Repo GitHub publico mesmo com os cadernos citando caminhos do laboratorio?
