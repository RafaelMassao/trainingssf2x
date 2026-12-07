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

## Adendo 4 (rodada V61/V62) - banner ocioso, V58 validado, e o que o +3 realmente é

### Determinismo reconfirmado nesta rodada
Chip baseline reconstruído do zero: CRC `22A1D459`, medidas `00=41 10=44 01=46 11=53` - identicas
as tres corridas anteriores. Chip V58 largo: `C12CEDCC`, reproduzido byte a byte. Nao ha ruido:
qualquer diferenca de 1 quadro entre chips e real e vem do layout (andaime), nao da medicao.

### PATCH 61 (guarda da varredura do banner) - NEGATIVO, revertido
Hipotese: em regime ocioso `gh_v18_banner_v18` cai em `.gh_bn_off` e varre
`[GH_BN_BLOCK, OBJ_END)` = 0x701830..0x701900 = 26 registros x 8 bytes x 2 bancos por quadro.
Com HUD ligado e caixas desligadas esse bloco so e usado pelo banner, entao a cauda do painel
(`gh_v49_tail_v49`) ja cobre a mesma regiao e a varredura do banner e trabalho duplicado.

Implementado como troca de exatamente 6 bytes (`jsr clear_overlay_tail` -> `jsr gh_v61_bnclr`),
com a rotina no fim de `tools/v50_ablate.inc` (depois do apendice), para nao mover o hook.
ROM3 ficou `CBD630E9` em todas as tentativas (hook intacto).

Medidas:

| variante | 00 | 10 | 01 | 11 |
|---|---|---|---|---|
| baseline (revertida) | 41 | 44 | 46 | 53 |
| guarda HUD-ligado (`C9FA59D2`, inline) | 41 | **43** | 47 | 53 |
| guarda no apendice (`6F6BEBA7`) | 41 | **43** | 47 | 53 |
| guarda + condicao caixas desligadas (`44C4DFF7`) | 41 | **43** | 47 | **54** |

Resultado: -1 quadro no HUD puro, +1 no de caixas puras, 0 a +1 no combinado. Revertido.
A guarda funcionou no alvo (leu `0xff7f06`/`0xff7f37`, pulou a varredura), mas o saldo liquido
no cenario que importa (HUD + HIT juntos, o caso que o Massao usa) nao melhorou.

Duas tentativas anteriores de pular a varredura sem a condicao de caixas deram `MED=-1` /
`MED=9` / `MED=-151`: `GH_BN_BLOCK` e o comeco do pool das caixas (registro 800), entao a
varredura NAO e redundante em geral - sem ela sobra objeto na tela e a cena da medida quebra.
Registro aqui para ninguem repetir o engano.

Tambem nao deu para reaproveitar `gh_v49_tail_v49` no lugar de `clear_overlay_tail`: a rotina
mantem uma marca de baixo nível compartilhada (`GH_V49_TAILPC`), e dois donos para a mesma
marca (painel e banner) estragam a fila. Mesma tentativa, mesmo `MED=-1`.

### PATCH 58 (underlay largo assado) - VALIDADO VISUALMENTE
Nunca tinha sido fotografado. Foto desta rodada, chip `C12CEDCC` com a arvore de graficos
`roms_v55gfx` (4 EPROMs com o xadrez largo em 0x1C0C2..0x1C0C9 / 0x1C0D2..0x1C0D9):

![V58 underlay largo, HUD ligado](prints/v67hud.png)
![V58 underlay largo, HUD + caixas](prints/v67both.png)

Padrao quadriculado continuo, sem emenda no meio, sem lixo no canto direito, texto do painel
legivel por cima. O xadrez assado na ROM de graficos funciona em placa-real (mesmo caminho de
decode do MAME). Continua com `rec` 186 -> 179 (7 objetos a menos) e `MED` 44: sem ganho de
quadro, porque 7 registros = 0,28 quadro, abaixo da resolucao do oraculo. Mantido por ser
estritamente melhor em objetos e neutro em tempo, e agora com prova visual.

### Onde o +3 do HUD esta, depois desta rodada
- bit7 (`corpo fora`) devolve 41 e a fila volta a 153 registros: o custo todo esta dentro de
  `draw_boxer_hud_fast_v7`, nada fora (hook, despacho, banner, cauda) custa nada em regime ocioso.
- Ablacoes de componentes dentro do corpo (banner, barras, numeros, painel, caixas, fonte) todas
  caem dentro de 1 quadro e o andaime desloca o resultado: nenhuma isolada foi confiavel.
- O custo nao e o numero de objetos escritos (V58 provou: -7 objetos, 0 tempo), e ciclos de CPU
  no corpo: conversao glifo->azulejo e os 6 contadores decimais, que rodam por tile na CPU.
  Ou seja, o proximo passo precisa trocar trabalho por tabela/ROM, nao por menos registros.

### Instrumento novo (V62): amplificacao de custo, e a primeira v itima
A ablasao componente-a-componente nao resolve: chips diferentes divergem +/-1 quadro
so de layout (medicoes dentro do mesmo chip sao deterministicas). Entao em vez de medir
o degrau, medimos a INCLINACAO: chamar a mesma rotina 16x por quadro, pelo apendice de
V50, sem deslocar payload (hook 0x382794, ROM3 CBD630E9, so cuidando de virar `bne.s`
internos do apendice para `.w`).

Amplificacao #1 - `training_prepare_font_v7` x16 (chip `5C691A13`):

| chip | 00 | 10 | 01 |
|---|---|---|---|
| controle `22A1D459` | 41 | 44 | 46 |
| fonte x16 `5C691A13` | 41 | 44 | 46 |

**A preparacao de fonte nao custa nada.** 16 chamadas extras por quadro nao moveram meio
quadro. Isso inocenta de vez a linha de trabalho da fonte (PATCH 55 cache do bitmap de
paleta, V59 cache por tick, bit0 da ablasao): elas mediram "sem ganho" porque nao havia
o que ganhar. O +3 do HUD esta nos trechos inline do corpo - underlay (`.rept 10`),
etiquetas (`.rept FAST_HUD_LABEL_COUNT_V7`), os 6 `fast_decimal_state_v7` e a cauda -
e o caminho pra mexer neles e reduzir trabalho por registro escrito, nao por registros
escritos (a V58 tirou 7 registros e nao mudou tempo: 7 x 0,04 = 0,3 quadro).

## Adendo 5 (V63/V71) - o fundo do HUD NAO custa nada: mapa de ablação num unico chip

Pedido do Massao: "tire todas essas partes e mantenha apenas o texto, ... pra ver se
ganharemos quadros ou nao".

Dois encaixes para isso:

1. Knob de build `GH_V63_TXT=1` (em `tools/build_training_avalaunch_v11_catalog.py`): todas
   as 10 entradas de `fast_hud_underlay_v7` viram `.word 0,0,0,0`. A grade quadriculada
   desaparece e o binario nao muda de tamanho (sao dados da mesma largura), entao o hook segue
   0x382794 e o ROM3 segue CBD630E9. Chip resultante: `42AF14E7`.
2. `GH_V50_ABLK=1` liga os seis despachantes do apendice; variando apenas o byte de runtime
   `GH_V50_ABL` (0xFF7A20) obtemos o mapa inteiro DENTRO do mesmo layout. Chip: `AAC44B4B`.

Medidas do chip `AAC44B4B` (mesmo binario, so o byte muda - unica comparacao honesta que temos):

| GH_V50_ABL | o que sai do ar | 1000 (HUD) | 1100 (HUD+HIT) |
|---|---|---|---|
| 0  | nada | 44 | 54 |
| 2  | gh_v28_painel (faixa de baixo + coluna do topo) | 44 | 54 |
| 4  | os 6 numeros das cargas | 44 | 54 |
| 8  | as duas barras de stun | 44 | **53** |
| 32 | GRAVANDO/TOCANDO (banner) | **43** | 54 |
| 40 | barras + banner | **43** | 53 |
| 1  | preparacao de fonte | MED=-1 / 9 | (cena quebra: o HUD precisa dos glifos) |
| 128| corpo inteiro | **41** | **41** |

E o chip `42AF14E7` (grade do underlay inteira zerada, 10 registros a menos na fila):
`00=41 10=44 01=46 11=53` - **identico ao baseline**.

Conclusao, e ela que manda no projeto: **tirar o fundo nao devolve quadro**. A grade
quadriculada inteira custa 0, a faixa do painel custa 0, os 6 numeros custam 0. O que custa
uma unidade mensuravel e o banner (1 quadro) e as barras de stun no cenario combinado
(1 quadro). O corpo inteiro custa 3, entao sobram ~1-2 quadros na infraestrutura do corpo
(varredura de cauda e no caminho que so existe quando o HUD esta de pe), nao no desenho.

Ou seja: nao vale sacrificar o enquadramento visual que o Massao pediu e validou por foto.
Mantem-se o fundo. As alavancas reais que sobraram sao duas, e ambas trocam calculo por ROM:
o banner (que ja foi atacado em V61: a varredura do bloco reservado) e as barras
(os 4 pares `mulu/divu` das barras de stun, que no 1100 pagam 1 quadro).

## Adendo 6 (V65/V66) - DIAGNOSTICO FECHADO: quem paga e o jogo, nao o nosso codigo

Sondas novas desta rodada, todas com o hook vigiado pelo assert do build:

| sonda | encaixe | resultado |
|---|---|---|
| fonte x16 por quadro | apendice, sem deslocar | 10=44 01=46 -> **fonte nao custa nada** |
| varredura do pool x4 | `gh_v65_amp`, troca de rotulo | 10=44 11=53 -> **a varredura nao custa nada** |
| dados do fundo zerados (10 blocos) | `GH_V63_TXT=1` | 41/44/46/53 -> **fundo nao custa nada** |
| dados das 53 etiquetas zerados | `GH_V64_LAB=1` | 41/44/46/53 -> **o CONTEUDO do texto nao custa nada** |
| painel / numeros / barras / banner | bits 1/2/3/5 do `GH_V50_ABL` | 0 / 0 / 1 / 1 |
| corpo inteiro fora | bit 7 | **41 e 41**, fila volta a 153 registros |

Fechamento: todo o NOSSO trabalho medido custa zero (inclusive varrendo 4x o pool
e preparando a fonte 16x). O unico fato que move o cronometro e a FILA CRESCER:
153 registros sem HUD, ~186 com HUD (+33), 41 quadros sem HUD, 44 com HUD.
+33 registros = +3 quadros, ou ~0,09 quadro por registro. E +50..60 registros das
caixas = +5 quadros (01=46), bate com a mesma taxa. O corpo fora devolve os 41
exatamente porque e ele que mete os registros na fila -- nao e o nosso laco, e o
laco do JOGO, que percorre a fila dele no tempo dele e a gente nao pode ablacionar.

Consequencia pratica, e a unica arquitetura que zera o payload:
**parar de meter objeto na fila.** Nao existe otimizacao de ciclo que resolva,
porque ciclo nao e o problema.

1. ASSAR O PAINEL NA ROM DE GRAFICOS. O fundo quadriculado + os rotulos estaticos
   (G.STRAIGHT, G.UPPER, HEADBUTT, SUPER, as legendas) viram azulejos do proprio
   palco do treino, escritos na EPROM de graficos -- e o mesmo truco ja validado
   da V58 (xadrez largo em 0x1C0C2..0x1C0D9, foto aprovada). Custo por quadro:
   ZERO objetos, ZERO ciclo. Sobem para a fila apenas os valores que mudam:
   6 cargas (2 digitos cada) e as 2 barras. De 33 registros para ~14.
2. REDUZIR AS CAIXAS COM BLOCO LARGO, o mesmo principio. Uma linha de 2 px hoje
   come 1 registro por azulejo; com nx=8 vira um registro para 128 px. Borda de
   1-2 px continua, geometria nao muda. E o caminho do 01=46.
3. Para o texto estatico nao nascer na ROM de graficos a toa: cada rotulo precisa
   virar uma CORRENDE CONTINUA de azulejos (o bloco CPS-2 le code, code+1, ...
   em x, e pula 0x16 tiles em y), e os glifos da fonte nativa NAO sao contiguos
   (0x8041..0x805A espalhados) -- por isso a V58 assou tile a tile copiando do
   mural. `tools/gfx_bake.py` (funcao bake_tiles) ja faz exatamente isso.

Sondas que precisam de ROM3 regravada (hook se move): a V66 corta 47 escritas e
paga com NOPs -- o payload cresce 1880 bytes, hook vai para 0x383644 e a ROM3
muda. O build agora so aceita isso com `GH_V66_ALLOWHOOK=1` e grava o jmp com o
endereco calculado, entao o par ROM3+ROM10 continua coerente. A medida dessa sonda
nao fechou nesta rodada: a fixture `qa_v20_tree/roms_v55gfx` e o `delivery/...`
sao restaurados ao hook velho pelo trap do `v49_build.sh` na saida, entao o chip
novo foi medido com o ROM3 velho (fases=0). Fica anotado: para medir sondas que
movem o hook, tem que chamar o construtor diretamente e instalar ROM3+ROM10 no
par, sem o trap por cima. Nada da arvore ficou sujo: build padrao volta a
reproduzir `22A1D459` e as medidas 41/44/46/53.

## Adendo 7 (V67) - GANHO REAL EM EXECUCAO: 53 registros de texto viram 6 blocos

### O que foi construido (tudo no arvore, reprodutivel)
* `tools/v67_apply_gfx.py` - assador novo. Le os EPROMs de graficos DA ARVORE
  (preserva o xadrez largo ja assado da V58), decodifica, escreve os azulejos de
  PAR de glifos e re-embaralha. Backup dos 4 EPROMs em /tmp/gfx_v67_bak. Idempotente:
  restaura o backup antes de reassar.
* `tools/v67_labels_bake.json` - plano (6 blocos: y, x, code, nx, chars).
* Knob de build `GH_V67_BAKE=1` - troca o CONTEUDO da tabela `fast_hud_labels_v7`:
  as 6 primeiras linhas viram blocos largos `.word 0xe0XX,0xYY,0x1cZZZ,0xNN00`
  (attr = (nx-1)<<8, ny=1, cor 0, igual as entradas atuais) e as 47 restantes
  viram `.word 0,0,0,0`. Mesmo numero de linhas -> MESMO tamanho de binario ->
  hook continua 0x382794 e ROM3 continua CBD630E9. Chip: `C9DB9060`.
* Run livre usado: 0x1C094..0x1C09F, 0x1C0A5..0x1C0AF, 0x1C0B4..0x1C0BF (30
  azulejos no total, todos verificados uniformes antes de escrever).

### BUG encontrado e consertado na primeira foto (confete colorido no lugar do texto)
O campo `code` do objeto tem 16 bits e o BIT 15 HE FLAG DE BANCO, nao parte do
indice. `0x8047` = azulejo `0x47` no banco `0x10000`, ou seja regiao linear
`0x18047`. A primeira versao do assador leu a regiao `0x8047` e copiou OUTRO
azulejo -> confete. A mesma conta explica por que o `code 0x1C0C2` da V58 funciona
com o `.word` truncado em `0xC0C2`: regiao = 0x10000 | (code & 0xFFFF). Corrigido
no assador; re-assado com os EPROMs restaurados do backup primeiro.

### MEDIDA DO BAKE (antes da correcao visual, mas com a fila ja reduzida em conteudo)
| fase | baseline | V67 bake | rec |
|---|---|---|---|
| 0000 | 41 | 41 | 153 |
| 1000 | 44 | **44** | 186 |
| 0100 | 46 | 46 | 289 |
| 1100 | 53 | 53 | 322 |

NAO devolveu quadro, e a explicacao e importante e fecha o modelo: zerar o CONTEUDO
das 47 entradas nao encurta a FILEIRA - o laco `.rept 53` continua escrevendo 53
slots, e o que o jogo percorre e o ALCANCE da fila, nao o numero de registros nao
zerados. `rec` ficou 186 exatamente igual. Ou seja, para transformar o bake em
ganho tem que cortar o PROPRIO LACO (menos escritas, menos alcance).

Isso e a sonda `GH_V66_LAB=<n>` (corta as voltas e paga com NOP). Ela existe e
funciona, porem muda o tamanho do payload: o apendice desloca e o hook vai para
`0x383644`, entao a ROM3 MUDA (CRC A87F406A no par testado) e precisa ser
regravada junto. O build agora so aceita isso com `GH_V66_ALLOWHOOK=1` e escreve
o jmp com o endereco calculado, entao o par ROM3+ROM10 continua coerente.
Como medir esse par: `v49_build.sh` tem um trap que RESTAURA a ROM3 velha na
saida, entao a medicao tem que chamar o construtor diretamente e instalar
ROM10+ROM3 no par em `qa_v20_tree/roms_v55gfx/` (backup em /tmp/rom3_cbd.bak,
CRC CBD630E9), senao o oracao roda com hook velho e da `fases=0`.

### Numeros de referencia desta rodada (para nao perder)
* `rec` por fase no baseline: 00=153, 10=186 (+33 HUD), 01=289 (+136 caixas!),
  11=322. As caixas custam muito mais registros do que se pensava: 136 slots.
* Chips desta sessao: baseline `A46CA172` (com o codigo morto da V65 no apendice,
  medidas 41/44/46/53 identicas), V58 largo `C12CEDCC`, ablk `AAC44B4B`,
  fonte x16 `5C691A13`, varredura x4 `A46CA172`, underlay zerado `42AF14E7`,
  etiquetas zeradas `A5BA8BFA`, V67 bake `C9DB9060`, V66 lab6 `8400FAE0` (+ROM3
  `A87F406A`, hook movido).
* Entregavel vigente: V49a intacta, ROM10 `881EF4A0`.

## Adendo 8 (V68) - sonda do corte de laco: GANHO REAL DE 2 QUADROS no combinado

### O que foi corrigido nesta rodada
1. **Pagamento de NOP da V66 estava errado**: cada `nop` monta 2 bytes e a volta
   cortada custa 40 bytes; o codigo gerava (53-n)*40 linhas de NOP = o dobro. Isso
   e que deslocava o hook para 0x382eec/0x383644 e fazia a ROM3 mudar. Com o
   pagamento DESLIGADO (GH_V66_PAD != 1) o payload encolhe, mas o hook continua
   **0x382794** e a ROM3 continua **CBD630E9** - medido duas vezes. Ou seja:
   cortar o laco das etiquetas NAO exige regravar a EPROM 3.
2. **O MAME le os EPROMs de dentro do zip** e ignora os arquivos soltos do mesmo
   diretorio. Tres bakes seguidos deram fotos pixel-identicas por isso. O assador
   agora regravada as entradas do `ssf2xjr1d.zip` tambem.
3. **A origem do glifo**: medido com criterio objetivo (3 codes amostrados,
   contando cores, tinta e tinta na metade direita). A variante de banco
   (0x10000|code) devolve arte suja; a identidade devolve 8 cores e ~35 px de
   tinta - mas o fundo desse azulejo he pen 15, e nos objetos da CPS-2 pen 15 he
   OPAICA (bloco branco). Esse he o bloqueio visual atual do bake.
4. **Banda enderecel**: regiao 0x1F53A (942 azulejos livres no pristine) he
   colocada no lugar certo porem com conteudo ampliado -> objetos nao alcancam
   acima de ~0x1C200. A banda util he 0x1C000..0x1C200, onde o censo no set
   PRISTINE confirma runs livres de 13, 13, 11 e 12 azulejos.

### Medicoes (mesmo estagio, mesmo oraculo, 4 fases)
| build | 00 | 10 (HUD) | 01 (HIT) | 11 | rec 01 | rec 11 |
|---|---|---|---|---|---|---|
| baseline V49a na arvore v55 | 41 | 44 | 46 | 53 | 289 | 322 |
| **V68e = laco 6 + 6 blocos** | 41 | 44 | 46 | **51** | 233 | 266 |
| V49a na arvore restaurada pristine | 41 | 44 | 45 | 55 | 233 | 244 |

Ganho real: **-2 quadros no caso combinado** (53 -> 51), com ROM3 intacta.
O custo do HUD sozinho (44) nao mexeu: as 53 etiquetas NAO eram o payload do HUD
sozinho - `rec` do modo HUD continua 186 mesmo escrevendo 6 em vez de 53 registros.
Ele so pesa quando as caixas tambem estao ligadas (disputa de espaco na fila).

### Efeito colateral importante (nao esconder)
Para assar em banda livre eu restaurei os EPROMs de graficos da arvore
`qa_v20_tree/roms_v55gfx` para o set pristine da `baseline_romset`. Isso **apagou o
xadrez largo assado da V58** naquela arvore (o bake nunca foi versionado). Nao afeta
a entrega (V49a nao usa o knob GH_V58_WIDE), mas para repetir o visual da V58 e
preciso reassar a partir do azulejo nativo do xadrez, que esta em 0xF270. Na arvore
pristine tambem mudou a medicoes do HIT (46 -> 45) e do combinado (53 -> 55), o que
confirma que conteudo de azulejo altera o custo do caminho das caixas.

### Proximo passo real para o bake zerar o payload
Escrever os azulejos de par com **pen 0 no fundo** (transparente) em vez de copiar
a fonte nativa com pen 15, mantendo a tinta nos pens originais. Isso he troca de uma
linha no `np.zeros((nt,16,16))+15` do assador.

## Adendo 9 (V68g) - diagnostico final do confete: BANCO do azulejo muda a paleta

Medicoes desta rodada (arvore = estado exato do kit, CRCs conferidos):
* chip `636AE033` (laço 6 + 6 blocos em runs livres do kit, fundo pen 0), hook
  0x382794, ROM3 CBD630E9 intacta. Visual: sem as tarjas brancas (pen 0 resolveu a
  opacidade), mas o texto ainda sai como arte de faísca colorida.
* Causa agora fechada: as etiquetas nativas usam codes **0x8xxx** (banco 0) e eu
  assar nos **0xCxxx** (banco 1). Na CPS-2 o banco do code tambem desloca a linha
  de paleta aplicada aos pens, entao os mesmos pens 2,3,5,6,a..d do glifo viram
  vermelho/laranja/amarelo no banco 1. O xadrez da V58 nao contradiz isso: ele foi
  copiado de azulejo para azulejo dentro do MESMO banco, entao a paleta batia.
* Correcao para a proxima tacada (uma linha no assador): assar os pares no MESMO
  banco das etiquetas (runs livres em 0x08000..0x0C200, codes escritos como 0x8xxx)
  OU somar o deslocamento de pens que separa as duas linhas de paleta. A primeira
  opcao e a mais segura porque nao depende de descobrir o deslocamento.

Estado da entrega: **V49a continua a ROM instalavel** (ROM10 `881EF4A0`, ROM3
`CBD630E9`). `636AE033` tem o melhor numero ja medido no caso combinado (51 vs 53)
mas o texto em blocos ainda nao esta legivel, entao nao foi entregue.

## Adendo 10 (V69) - o "pedaco de personagem no HUD" explicado + MIR=0 medido

### Causa do artefato (e por que a observacao do Massao fechou o diagnostico)
1. O assador de etiquetas lia a origem do glifo em `reg = code` cru. Para os codes
   das etiquetas (0x8047, 0x8053...) isso e AZULEJO DE PERSONAGEM, nao fonte. A
   fonte real esta em `0x10000 + (code & 0x7FFF)` = 0x10047: duas canetas, caneta 0
   vazada e caneta 15 corpo do glifo. Corrigido no `tools/v67_apply_gfx.py`.
2. Pior: os runs escolhidos (0x1C094, 0x1C0A5, 0x1C0B4, 0x1C0BF) **sao justamente o
   atlas V45/V46 das caixas** - `.equ V45_B1_CODE 0xc094`, `V45_B0_CODE 0xc0b4`,
   `V45_H1_CODE 0xc0c2`, `V45_H0_CODE 0xc0d1`. Assar ali dentro pintava tiras de
   sprite por cima do painel. Os runs agora sao 0x1C000..0x1C038, fora do atlas.
   REGRA NOVA gravada no assador: jamais escrever dentro do atlas.

### As faixas assadas ja existiam em assembly e estavam desligadas
`tools/v37_boxes.inc` traz `.v46_hline` / `.v46_vline`: com `GH_V40_MIR == 0` entra
`GH_V46_BAKED = 1` e UMA borda de ate 240 px horizontal (ou 96 px vertical) custa
UM registro (nx ate 15). O baker e `tools/gfx_atlas.py`, o bolso assado mora em
`qa_v20_tree/roms_v45gfx` (o oraculo usa a prefixo de tag `v49a` para essa arvore).

### Medicao honesta, dois chips na MESMA arvore com atlas (roms_v45gfx)
| chip | 00 | 10 HUD | 01 HIT | 11 tudo | rec 00/10/01/11 |
|---|---|---|---|---|---|
| V49a (MIR=1, entrega) | 41 | 44 | 45 | 55 | 153/186/233/244 |
| **V69 D5AF5DF5 (MIR=0 + faixas)** | **40** | 43 | 46 | **51** | 161/194/241/274 |

Leitura: o pior caso (HUD+caixas) cai 55 -> 51 **sem mexer no hook** (ainda
0x382794, ROM3 ainda CBD630E9). Porem `rec` SOBE (+8 em cada fase): com faixas
longas o caminho velho gastava menos registros em caixas pequenas, e a fase sozinha
de HIT nao melhorou. Ou seja, a faixa assada so paga quando combinada com o corte
das etiquetas - o ganho vem de liberar espaco na fila, nao de reduzir a escrita.

### Estado da entrega
**Continua V49a** (ROM10 881EF4A0). Nada desta rodada foi entregue porque o texto
em blocos ainda nao foi re-fotografado com a origem certa do glifo. Proxima tacada
ja esta totalmente especificada: rodar `gfx_atlas.py` na arvore do kit, assar as
etiquetas em 0x1C000..0x1C038 com origem 0x10047-style, entao medir
`MIR=0 + GH_V66_LAB=6 + GH_V67_BAKE=1` na mesma arvore.
