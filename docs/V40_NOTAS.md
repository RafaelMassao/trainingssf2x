# V40 - LENTIDAO COM HUD+HITBOX JUNTO (pedido 01/12: prioridade maxima, jogo fluido)
## Instrumentos descobertos (fontes do MAME em /home/ubuntu/work/msrc, somente leitura)
- cps1.cpp:3912 `M68000(config, m_maincpu, XTAL(10'000'000))  /* verified on pcb */`
  -> o 68000 do ssf2xjr1d roda a 10 MHz.  Orcamento por quadro = 10 MHz / 59,94 Hz
  = **~167.000 ciclos por quadro**.
- cps1.cpp:3916 `m_maincpu->set_vblank_int("screen", FUNC(cps_state::cps1_interrupt))`
  -> o VBlank chama cps1_interrupt; portanto o contador 0xFF801C e muito provavelmente
  incrementado NA ROTINA DE INTER RUPTO: ele avanca 1 por quadro mesmo se o laco
  principal do jogo nao terminou.  Sozinho, ele NAO prova ausencia de drop.
- MAME 0.264 Lua **nao expoe ciclos nem hook por instrucao**: `cpu.total_cycles`,
  `cpu.clock`, `m.total_cycles`, `m.time_attained`, `m.current_time`, `emu.time_attained`,
  `emu.total_cycles`, `machine.primary_thread.running_emu_speed` dao todos nil;
  `emu.register_pre` / `emu.register_post` **nao existem** (nil).  Restam:
  `cpu.state` = {CURPC, rPC, IR, CURFLAGS, SR, D0..D7, A0..A6, USP, SP} (zerados sem
  debugger) e o `Average speed` impresso pelo MAME ao sair (proxy de custo no host).

## Tick do jogo (sonda mame_v40_tickscan.lua = rodada v68scanb)
Varredura de 0xFF6000..0xFF8FFF, 300 quadros de luta com inputs:
- 0xFF801C: +1 em **300/300** quadros  <- contador de quadro do jogo (relogio)
- 0xFF801D: +1 em 266/300 | 0xFF796D e 0xFF796F: +1 em 265/300 (animacao)
- 0xFF8709 / 0xFF8B09: +1 em 239/300 | 0xFF8701 / 0xFF8B01: +1 em 40/300
- candidatos de relogio-de-round (-1 devagar): 0xFF8FE7 dn=16, 0xFF8FE3 dn=14,
  0xFF8A13 dn=16, 0xFF8A0B dn=12, 0xFF8DCE dn=8

## v70 (mame_v40_engine.lua) - tick por quadro emulado, 6 janelas de 300 quadros
00 nada 0.9967 (1 salto, logo apos o poke) | 10 so HUD 1.0000 | 01 so HITBOX 1.0000
11 HUD+HITBOX 1.0000 | 00 volta 1.0000 | 11 de novo 1.0000 ; lut-fora=0 em todas.
=> o laco de logica do jogo continua sendo chamado 1x por quadro.  NAO ha perda de
tick; se ha engasgo, ele e no desenho/orcamento de objetos ou em custo que o tick
(IRQ) nao enxerga.

## v71 (mame_v40_frameskip.lua) - hash de um banco so: CONTAMINADO
repetidas 49..69% ate no baseline '00 nada' porque o jogo escreve o quadro no outro
banco a cada quadro (double-buffering 0x700000 / 0x708000).  Precisam hashir os
DOIS bancos por quadro; senao o numero nao significa nada.
ANDOU-COM-TABELA-IGUAL por janela: 00=139/240 10=127 01=157 11=78 11=64 00=141
(a janela 11 aparece MELHOR justamente porque so olhou o banco parado naquele quadro).

## v72..v75 (mame_v40_cost.lua) - custo no host, mesma cena deterministica
Average speed (72 s emulados, -nothrottle, roteiro de inputs identico, so muda o byte
da opcao):
  00 nada ......... 834,87%   PREV=0   PLOW=0
  10 so HUD ....... 838,96%   PREV=113 PLOW=0
  01 so HITBOX .... 839,95%   PREV=0   PLOW=150
  11 HUD+HITBOX ... 808,89%   PREV=113 PLOW=150
=> sozinho nenhum dos dois custa nada (dentro do ruido); JUNTO custa **~3,1%** do
orçamento.  3,1% de 167k ciclos = **~5.200 ciclos/quadro extras** quando os dois
estao ligados - ou seja, o custo nao e linear: e o cruzamento painel(113)+caixas(150)
na fila de objetos.  Hipoteses a testar:
 (a) os 263 registros gravados por quadro nao cabem no teto da fila e o alocador do
     jogo passa o quadro garimpando espaco / reescrevendo;
 (b) os nossos MOVEM grandes (.v38_pal salva %d0-%d7/%a0-%a5 = 14 registradores =
     112 B de pilha por quadro) + o trim, que agora roda nos DOIS caminhos;
 (c) escrever nos DOIS bancos quando so um e exibido (o trim limpa os dois tambem);
 (d) varrer os 224 registros do pool BAIXO no trim todo quadro (GH_V38_LOWN) enquanto
     PREV=0 => 224x2 leituras/escritas uteis para nada quando o HUD esta ligado?

# PARTE 2 (rodadas v76..v82) - PROVA DO CUSTO E CAUSA
## Correção de um número antigo
O set ssf2xjr1d é CPS-2 (cps2.cpp:9452 ROM_START), NÃO CPS-1. 时钟 errado acima:
- cps2.cpp:1740 `M68000(config, m_maincpu, 16_MHz_XTAL)` -> orcamento do quadro
  = 16 MHz / 59,94 Hz = **~267.000 ciclos de 68000 por quadro** (não 167k).
## Arquitetura do Object RAM (cps2.cpp)
- :1280 `map(0x700000,0x701fff).w(cps2_objram_w<0>).share(m_objram[0])  /* Object RAM, no game seems to use it directly */`
- :1281 `map(0x708000,0x709fff).mirror(0x006000).rw(cps2_objram_r<1>, cps2_objram_w<1>).share(m_objram[1])`
- :1291 `map(0x8040e0,0x8040e1).w(cps2_objram_bank_w)  // bit 0 = Object ram bank swap`
- :807-822  objram_bank_w guarda BIT(data,0);  objram_r/w = `m_objram[m_objram_bank ^ Xor]`
- :825-838  cps2_objbase(): baseptr=0x7000; se BIT(m_objram_bank,0) ^=0x0080 -> m_objram[0 ou 1]
- :1066-1071 cps2_objram_latch(): no VBlank (:1761 screen_vblank) faz
  `memcpy(m_cps2_buffered_obj, cps2_objbase(), m_cps2_obj_size)` = foto do quadro.
- :841 find_last_sprite / :885 cps2_render_sprites andam do fim ate 0 na copia.
## Métrica que funciona (a mesma da V19)
DURAÇÃO DO PULO DO P1 EM QUADROS EMULADOS.  Saudavel = 36-40; na V19 o slow down
do ghost apareceu como 44.  Rodada v78 (mame_v40_engine2.lua, 6 fases de 900
quadros de LUTA, mesmos inputs em todas, -nothrottle):
  00 nada ..... pulo 40,39,39   PREV=0   PLOW=0
  10 so HUD ... pulo 44,44,43   PREV=113 PLOW=0
  01 so HITBOX  pulo 47,47,49   PREV=0   PLOW=136
  11 junto ..... pulo 59,59,59  PREV=113 PLOW=136   <-- o engasgo do usuario
  11 de novo ... pulo 59,59,60  (repetivel)
  00 de novo ... pulo 40,40,40  (volta ao normal, sem histerese)
Metricas DESCARTADAS: tick 0xFF801C (nasce no VBlank, nao prova nada - v70),
Average speed do host (v72: 00=834,87 11=808,89 - subestima porque ciclo extra
vira quadro de logico a menos, nao host mais lento), deslocamento ao andar
(v76/v77 saturam no limite da camera), hash de um banco so (v71, double-buffering).
## v81 - o cursor do jogo nunca muda de banco
mame_v40_bank.lua, HUD+HITBOX ligados, 51 quadros: GH_V38_SAVE (%a1 salvo pela ROM)
= 0x7016F0 com bit15=0 em **51/51** quadros.  OBJ_FIRST+113 registros = 0x7016F0.
Ou seja: o jogo escreve sempre na janela 0x700000; a janela 0x708000 so e usada
se o JOGO virar 0x8040e0, o que ele nao faz no nosso cenario.  (Consequencia:
todo espelho nosso em +0x8000 e trabalho para o banco que nao aparece.)
## v82 - teste direto do espelho (mame_v40_mir.lua + tools/v40_build.sh)
Variante MIR no modulo (.equ GH_V40_MIR): 2 = dois bancos (V39), 0 = so banco A,
1 = so banco B.  Mesma cena, pulo + 24 snapshots:
  MIR=2 (controle) pulo=[60,...]  pixels por quadro: R=120 G=512 B=630 A=1728 (24/24)
  MIR=0 (so A)     pulo=[55,...]  pixels por quadro: R=120 G=512 B=630 A=1728 (24/24)
=> escrever so no banco A mostra as caixas IGUAIS em todos os 24 quadros e corta
5 quadros de 60 -> 55.  MIR=1 nao foi montado (o banco B e que e lixo).
Chips: /tmp/chip_mir0.bin md5 2910d5ba4e477fa8218b2658996f003f CRC32 048708F6
       /tmp/chip_mir2.bin = /tmp/chip_v39final.bin (entrega, md5 cff7fc2b...)
## Sitios de espelho a remover (grep 0x8000)
- v37_boxes.inc: .v37_put (4 palavras por azulejo no banco B)  -> resolvido por MIR
- v37_boxes.inc:1153 no gh_v37_trim_v37 (area ALTA limpa os dois bancos)
- v21_hud_stun.inc:463 gh_v21_solid_full (painel do Boxer, +0x8000)
- v21_hud_stun.inc:597 espelho do banner "GRAVANDO/TOCANDO" (%a3+0x8000)
## Custo que ainda sobra (a cortar)
11 = 59 vs 00 = 40 -> faltam ~19 quadros por pulo, isto e, o painel + as caixas
custam ~35% do orcamento do quadro numa cena de Boxer x Boxer.
Campos de batalha: trim reescreve o que vai ser reescrito (deixa de limpar o que
o proprio quadro pinta), aritmetica do HUD (v21_hud_stun.inc:354 mulu+divu,
:399-400 mulu+divu, :436 divu.w #10 - divu.w no 68000 e ~160-300 ciclos).

# PARTE 3 (rodadas v83..v90) - O QUE JA FOI CORTADO E O QUE NAO ADIANTOU
## Números (pulo do P1 em quadros emulados, MEDiana; 00 = ~40-41 = sano)
chip                      | 00 | 10 HUD | 01 HIT | 11 junto
V39 entregue (mir2)       | 41 |   45   |   49   | 60-61
MIR=0 (so banco A)        | 41 |   44   |   49   | 55
V40a = MIR=0 + trim delta | 41 |   44   |   46   | 55
V40b = + espelho do PAINEL fora | 41 | 44  |   46   | 54-56
V40b com MIR=2 (controle) | 41 |   44   |   48-49| 55-56
ODD (desenha so quadro par)| 41 |   -    |  43-44 | 48-50  <-- REJEITADO
## CORREÇÃO da Parte 2 sobre os bancos (importante)
cps2.cpp:807-822: `cps2_objram_w<Xor>` escreve `m_objram[m_objram_bank ^ Xor]`;
cps2_objbase() devolve `m_objram[m_objram_bank]`.  Janela 0x700000 = Xor 0,
janela 0x708000 (mirror 0x6000) = Xor 1, e a 0x700000 NAO TEM handler de LEITURA
por isso ler 0x701900 no Lua devolve sempre zero (v85a: A=0 em 100% dos quadros
e B=148..152, que e o MESNO array visto pelo outro lado do bank).  O banco vira
a cada quadro, entao as duas janelas apontam para os dois arrays alternadamente.
Consequencia prática: (a) escrever numa janela so basta para aparecer; (b) o
espelho nao e "invisivel para sempre", ele e o array do quadro ANTERIOR; (c) a
v86 (escrevendo so no banco B) mostrou as caixas em 100/100 quadros com 1 quadro
de atraso, e nao prova que o banco B seja exibido.
## Por que ODD foi rejeitado
Com GH_V40_ODD=1 (desenhar so em quadro par), no quadro pulado o array sendo
montado traz os azulejos do quadro ANTERIOR-ANTERIOR: as caixas ficam 2 quadros
atrasadas.  O usuario exige precisao de 1 px "da borda real para dentro" para
decidir corte de golpe, entao atraso de 2 quadros = informacao errada.  O knob
ficou no codigo (padrao 0) porque e util para experimentos.
## O que ainda nao rendeu
- Tirar o espelho do PAINEL (v21_hud_stun.inc .gh_v21_solid e gh_v28_painel):
  11 foi de 55 para 54-56, ou seja, DENTRO DO RUIDO.  As escritas do painel nao
  sao o gargalo.  Mantido (codigo mais enxuto), mas sem ganho medido.
- Trim delta do pool baixo: 01 caiu de 49 para 46 (-3) e nao mudou o 11.
## Estado atual do orcamento
O quadro do Boxer x Boxer ja chega perto do teto (~267k ciclos a 16 MHz/59,94).
Nos acrescentamos algo entre 15k e 40k ciclos/quadro e isso empurra uma fracao
dos quadros para alem do limite: cada quadro de logica estourado vira +1 no
pulo (40 -> 55).  Precisamos cortar o trabalho POR AZULEJO, nao o espelho:
1. unir trechos colineares usando OBJETOS BLOCADOS (cps2.cpp:905-975: se o byte
   alto do attr != 0, o registro vale nx*ny blocos de 16px, com os tiles em
   code+nxs+0x10*nys).  O painel ja usa isso (0xf270 com attr 0x0109 = nx2 ny1 e
   0x1109 = nx2 ny2), enta o mecanismo esta provado no nosso proprio codigo.
   Para as caixas precisariamos de RUNS de tiles de linha: 0xf273 (nossa H) e
   vizinhos 0xf272/0xf274/0xf275 sao OUTROS desenhos (nota da V28 no build),
   entao a busca e por outra linha da folha onde tiles consecutivos sejam a
   MESMA linha de 1 px.  Ferramenta: tools/decode_cps2_sprite_tiles.py.
2. inline do .v37_put nos lacos .v37_hline/.v37_vline (hoje cada azulejo paga
   jsr+rts ~ 34 ciclos de 100).
3. carimbo de estado: pular o redesenho do lutador cujo frame de animacao,
   hbox, tabelas, flip e posicao NAO mudaram (sem atraso nenhum, so ajuda quando
   a posicao esta igual: attack startup/active/recovery no chao).
## Instruments
- tools/v40_build.sh agora seda GH_V40_MIR em v37_boxes.inc E v21_hud_stun.inc e
  ABORTA se o sed nao aplicar (o sed antigo matchava so o valor 2 e virou no-op:
  os chips mir0/mir1/mir2 da rodada v82 eram todos IGUAIS por causa disso).
- reversal_impl/mame_v40_engine3.lua: metrica do pulo com o lutador no chao
  (w(0xff8458) estavel por 6 quadros) + mediana + re-afirma as flags a cada 15
  quadros + le chamadas/azulejos por quadro quando o chip tem GH_V40_PROF=1.
- reversal_impl/mame_v40_delta.lua: roteiro com snapshots por etapa.
- reversal_impl/mame_v40_bankb.lua: snapshots em serie (V38_STEP / V38_NSHOT /
  V38_HUD); atentar que as fotos comecam em n=1, ANTES do poke de n=60.
- reversal_impl/qa/v37/pens_v40.py DIR [PREF]: conta pixels das canetas com numpy.
# PARTE 4 (rodadas v91/v92 + V40c + V40d) - ESCRITA RAPIDA, BLOCO E ATRIBUICAO
## V40c: escrita barata de registro
- WREC (tools/v37_boxes.inc, antes de .v37_hline): um registro [x,y,code,attr]
  agora sao DOIS move.l com auto-incremento em vez de quatro move.w + jsr/rts +
  cmpa.l do teto.  ~196 -> ~72 ciclos por registro.  O teto nao e checado por
  registro porque .v37_rect ja conta o custo do retangulo inteiro (guarda
  atomica da V37b) e porque o teto baixo (GH_V38_LOWM-GH_V38_LOW = 224 registros)
  nunca deixa o contador de byte virar.  WREC so usa %d7 (por isso %d2 continua
  livre no laco vertical).
- WREC2 (tools/v21_hud_stun.inc, definido depois de `.equ V33_DIV_ATTR` para
  existir antes do primeiro uso): mesma ideia, registradores do HUD
  (%d0=x %d1=y %d2=code %a4=attr %d3=arranho).  Os 7 `jsr .gh_v21_solid` viraram
  WREC2; .gh_v21_solid continua no arquivo (e o caminho com GH_V40_MIR != 0).
- GH_V40_BLK: desenha arestas como SPRITE BLOCADO.  nx = ((attr>>8)&0xF)+1 e
  ny = ((attr>>12)&0xF)+1 (cps2.cpp:905-975), com os azulejos em code+nxs (o
  nibble baixo volta dentro do grupo de 16: `(code & ~0xf) + ((code+nxs)&0xf)`)
  e +0x10*nys.  Padrao 1 = sem bloco.
## Numeros (pulo do P1; 00 = 40-41 = sano, mediana de 3 saltos)
chip                          | 10 HUD | 01 HIT | 11 junto | PLOW
V39                           |   45   |   49   | 60-61    | 136
V40b (MIR=0, trim delta)      |   44   |   46   | 54-56    | 136
f1 = WREC + BLK=1             |   45   |   44   | **51**   | 136
f2 = WREC + BLK=2             |   45   |   45   |   51     | **100**
f2h = + WREC2 no painel       |   45   |   45   |   51     |   100
## Dois achados importantes
1. **Sprite blocado e visualmente identico.** Bater as 48 imagens do
   mame_v40_delta: BLK=1 (v92) G=25464 B=44123 W=171090 vs BLK=2 (v91)
   G=25078 B=42812 W=173514 - diferenca de pose, nao de desenho.  Entao
   code+1 dos nossos tiles de traco e a MESMA linha: 26% menos registros sem
   mudar um pixel.  BLK=4 nao pega porque as arestas tipicas tem < 64 px.
2. **Cortar a escrita nao deu nada.**  f1 -> f2 -> f2h cortou ~2/3 dos ciclos
   de escrita e o 11 nao saiu de 51.  O gargalo NAO e o numero de registros
   nem o custo por registro: tem de haver um trabalho por quadro que nao toca
   na fila.  Por isso nasceram GH_V40_SKIP_PAL (0xff7f3c: pula .v38_pal) e
   GH_V40_SKIP_DRAW (0xff7f3d: pula geometria+escrita e sai por .v37_saida,
   com %a1 ainda no cursor do jogo - NAO usar .v37_saida_keep, que so devolve
   %a1 quando GH_V40_ODD esta ligado).  Os dois bytes sao zerados na 1a
   passada, entao na entrega ficam 0 e o custo de teste e 2 instrucoes.
   A sonda agora le fases de 3-4 digitos: "011" = HITBOX sem paleta,
   "0101" = HITBOX so paleta, "111"/"1101" idem com HUD.
## Armadilhas desta rodada (nao repetir)
- O `edit` (patch v4a) DESLOCOU um label para o fim de v37_boxes.inc e escreveu
  texto de rascunho dentro do arquivo.  Nestes .inc longos, mexer com python.
- m68k-linux-gnu-as NAO aceita label local `\f$` dentro de macro: use `wf\@`.
- NAO use `.if SOMBRA` dentro de uma macro definida antes de SOMBRA existir
  (GH_V40_MIR e definido no meio de v21_hud_stun.inc): deu "non-constant
  expression in .if".  WREC2 por isso nao tem o ramo do espelho.
- **A folha de azulejos nao e confiavel**: decode_cps2_sprite_tiles.py /
  scan_line_runs.py mostram 0xF273 como bloco SOLIDO (256 px nao transparentes)
  e 0xF2A8 quase solido, mas na tela e UM TRACO de 1 px (medido: G/B = perimetro,
  e os retangulos fecham).  Logo o interleave do region nao e o que o MAME ve;
  enquanto isso, NADA de decidir azulejo por decodificacao - decidir por
  caneta/screenshot no emulador.
## ATRIBUICAO MEDIDA (rodada att1, chip /tmp/chip_att.bin = f2h + knobs SKIP)
fase                 | pulo | leitura
00 nada              | 40-41| sano
01 HITBOX            | 45   | caixas = +4/5
011 HITBOX sem pal.  | 45   | .v38_pal NAO CUSTA NADA
0101 HITBOX s/ desen | 41   | todo o custo das caixas e geometria+escrita
10 HUD               | 44   | painel = +3/4
11 junto             | 50-51| 10 = 025 (3+4 = 7, nao 10: sublinear)
111 junto sem pal.   | 51   | idem
1101 junto s/ desen  | 45   | igual a so HUD (44) dentro do ruido
CONCLUSAO: nao existe trabalho escondido (paleta menu, ghost, scan) - sao
MESMO as ~100 escritas das caixas + ~113 do painel.  Como 100 registros a ~72
ciclos = 7k ciclos = 1,2 quadro e o medido e +4, o custo REAL por registro e
~250-350 ciclos (matematico: o laco de .v37_rect refez (R-L) e (B-T) e
ceil/>>4 duas vezes por lado, e .v37_lutador rel as tabelas por quadro).
PROXIMO PASSO (projeto fechado, nao implementado):
1) CARIMBO por caixa: guardar no canto livre da RAM (0xA4..0xAF nao chega;
   usar GH_V38_LOWn? melhor: 512 bytes apos 0xff8020 se estiverem livres) a
   geometria desenhada por caixa no ultimo quadro daquele BANCO (A e B:
   double-shadow, porque escrevemos no array que sera exibido daqui a 2 quadros).
   Se a forma (w,h dos 4 lados + flip + slot de cor) e igual e so posx/posy
   mudaram: NAO refazer .v37_rect - andar na faixa de registros daquela caixa
   e escrever so a palavra x (e/ou y), ~40 ciclos por registro em vez de ~300.
   O cursor do pool e deterministico (reinicia no mesmo ponto todo quadro),
   entao o registro k de uma caixa cai sempre no MESMO offset - nao precisa
   guardar offset por azulejo, só o inicio e a contagem por caixa.
2) O painel (113 registros, estaticos em ~90%) idem: guardar o ultimo valor
   pintado por celula de digito/barra e so regravar a celula que mudou.
3) So depois disso: BLK=2 ja esta validado (manter), e considerar BLK=2 tambem
   no painel (nx dos digitos).
Build do candidato: bash tools/v40_build.sh 0 /tmp/chip_X.bin 2   (BLK=2!)
Regressao minima: engine3 V38_FASES=00,10,01,11,11,00 (meta 11 <= 45) e
mame_v40_delta + pens_v40 (G~25k B~43k W~172k em 48 imagens, hit-off com G=B=0).

## PARTE 5 (rodada de 02/dez) — a causa real do xadrez + carimbo implementado

**O xadrez da V40c NAO era BLK nem a guarda do teto.** Era o refactor do WREC:
`.v37_rect` so carregava o azulejo em `%d5` antes da 1a horizontal e da 1a
vertical.  Como o laco passou a usar `%d5` para o ATTR (`move.w %a4,%d5`), a 2a
horizontal (base) e a 2a vertical (direita) gravavam o ATTR como CODE -> o tile
quadriculado do painel saia no lugar do traco.  Consequencia: o diagnostico
"code+1 nao e linha" estava errado, o BLK=2 nunca foi o culpado.
Conserto: recarregar `#GH_V37_TH,%d5` / `#GH_V37_TV,%d5` antes das bordas 2 e 4.
Medido depois do conserto (chip /tmp/chip_g2.bin, CRC32 6ED2B7F1):
00=40/41 | 10=44 | 01=45 | 11=51-52 (V39 entregue: 11=60-61).
Canetas voltaram aos valores bons: G=512 B=630 (no chip quebrado eram 678/1147).
Prints abertos a olho em reversal_impl/qa/v37/g2b/ -> linhas finas, cores certas.

**Custo por azulejo medido:** ~160 ciclos efetivos (136 registros de HITBOX = +4
quadros; 113 do painel = +3).  267.000 ciclos/frame.  Dai a ideia do carimbo.

**RAM livre verificada** (sonda mame_v40_freeram.lua, 1500 quadros de luta com a
ROM entregue, janela 0xFF7FD0..0xFF9000, teste de grava/degravacao):
0xFF808A..0xFF82BB (562 B), 0xFF83A6..0xFF844F, 0xFF84AA..0xFF85CD,
0xFF8622..0xFF8707, 0xFF870A..0xFF87DF, 0xFF886C..0xFF89D1, 0xFF8B0A..0xFF8DCD...
Usado: sombra em 0xFF8100 (16 slots x 16 B) + contador de slot em 0xFF8200
(nenhum modulo nosso tocava ali; 0xFF808A/8B eram usados, por isso避开).

**Carimbo (V40f, em tools/v37_boxes.inc):** slot = ordem da chamada de rect no
quadro (clr em .v37_passo).  Sombra por rect: +4 W +6 H +8 attr +10 nrec
+12 start.  Se W/H/attr batem E %a1 == start gravado, reescreve so o longword de
coordenada nos mesmos offsets (macro SRUNX/SRUNY: move.l, adda 8, addi 0x100000
ou 16, dbra %d4) em ~36 ciclos.  Rejeicao/qualquer diferenca cai no caminho
cheio.  A saida .v37_rect_out sempre revalida a sombra (serve pros dois
caminhos e pro rect rejeitado, onde nrec=0 desliga o carimbo do slot).
Knob GH_V40_NOST (0xff7f3e, 1 = desliga) para A/B no MESMO binario.

**Armadilhas novas desta rodada:**
- GAS m68k nao aceita `dbra %a2,label` (operands mismatch) -> contador em %d4,
  que nenhum codigo le de verdade (so incrementa e compara 255 no caminho put).
- Imediato hexadecimal e `0x...`; `$100000` virou simbolo indefinido no ld.
- Branches `.s` para labels depois de macro inline estouram 127 B -> `.w`.
- Macro precisa estar DEFINIDO antes do 1o uso: SRUNX/SRUNY foram movidos para
  antes de `.v37_rect` (nao junto do WREC, que fica antes de .v37_hline).
- tools/v40_build.sh NAO apaga a saida quando o ld falha: /tmp/chip_*.bin pode
  ficar sendo copia velha.  Conferir md5 sempre depois de build com erro.

## PARTE 6 (02/dez, 22h) — carimbo validado, métrica ruidosa, próximo alvo = painel

Chips desta rodada (todos MIR=0 BLK=1 payload 524288 B; entrega segue V39 intocada):
- /tmp/chip_g1.bin md5 f0b86207 CRC32 212323F3 = WREC + guarda de teto (SEM conserto
  do azulejo) -> VISUAL QUEBRADO (xadrez nas 2as bordas) 00=40 10=44 01=45 11=51-52
- /tmp/chip_g2.bin md5 f9cbc2ce CRC32 6ED2B7F1 = g1 + recarrega TH/TV antes das
  bordas 2 e 4 -> **VALIDADO A OLHO** (g2b/: linhas finas, cores certas) 11=51-52
  canetas boas de volta: G=512 B=630 (quebrado dava G=678 B=1147)
- /tmp/chip_s1.bin md5 c3df16d4 = g2 + carimbo (sem marcador) 01=44 11=50
- /tmp/chip_s2.bin md5 2a410f34 CRC32 31F38247 = s1 + marcador 0xa5a5 na sombra
  (sombra vale só com +14==0xa5a5; escrito em .v37_rect_out) 01=45 11=53-54

**Validação do carimbo (A/B no MESMO binário via knob 0xff7f3e):**
sonda reversal_impl/mame_v40_stamp.lua + run_stamp_ab.sh, rajada de 55 PNGs com
inputs roteirizados, carimbo LIGADO (st_nost0) vs DESLIGADO (st_nost1):
- contagem de canetas G e B IDÊNTICA nos 55/55 pares
- máscara de diferença (55 px divergentes no pior par, 6,4%): só o CORPO do P1
  (os dois runs divergiram de fase do pulo, porque P1 está em alturas diferentes
  nos dois PNGs) e a faixa da plateia/"SUPER" piscando; área do P2 e TODAS as
  caixas pixel-idênticas
- abri os dois frames e conferi: caixas coladas no boneco nos dois casos
=> carimbo desenha a mesma geometria em movimento.  NÃO entregado ainda.

**RUÍDO DA MÉTRICA (importante):** delta 11-00 deu +9 (s1), +13 (s2), +10/11 (g2)
com o MESMO código de caixas.  O pulo do P1 dura 40 quadros e durante eles a IA
do dummy muda a quantidade de registros/formas -> o custo medido oscila ±3
quadros.  Não dá para afirmar ganho de 1-2 quadros com essa sonda.  Conserto
anotado: engine3 já calcula st.dec[] (decrementos do cronômetro 0xff8fe3/0xff8fe7)
mas NÃO imprime; imprimir dec/900 dá uma medida de *throughput* estável, e medir
com o dummy parado (sem apanhar) reduz a variância.  ref: mame_v40_engine3.lua
linhas 108-112 (calcula) e 75-77 (printf sem dec).

**Por que o carimbo quase não ajuda no PULO:** durante o pulo a ANIMAÇÃO muda a
cada quadro, então W/H mudam e o caminho cheio roda de novo (o carimbo só pega
quando a forma fica igual e só muda posx/posy: parado, andando, defendendo,
segurando carga — que é a maior parte do treino real, mas não é o que a sonda
mede).  Prova disso: 01 quase igual (44 vs 45).

**ALVO SEGUINTE = painel do Boxer (113 registros/quadro, custo +3 mesmo com o
conteúdo parado).**  Em tools/v21_hud_stun.inc: emissão via macro WREC2 (linha
169) usado em 344, 449, 904, 916, 926, 936, 944; rotinas .gh_v21_solid (491) e
gh_v28_painel (634); entrada dos valores lidos em V21_P2_STEP (0xff8aff, linha
70/357) e nos medidores de stun (divu.w em ~354/380/399/425/436).  Plano:
assinatura de 8..12 words das ENTRADAS (cargas dos golpes, stun cheio/link,
bandeira TOCANDO/GRAVANDO, estado do banner) + cursor inicial salvo; se a
assinatura e o cursor batem com o último quadro, NÃO emite nada (0 registros).
Sombra em 0xFF8210..0xFF824F (dentro do bloco verificado livre 0xFF808A..0xFF82BB;
GH_V40_SHA ocupa 0xFF8100..0xFF81FF e GH_V40_SLOT=0xFF8200).
Justificativa de persistência: 621..799 (OBJ_FIRST 0x701368..OBJ_END 0x701900) é
região que o jogo não reescreve — por isso o trim por PREV existe — então pular a
re-escrita mantém os azulejos na tela; só precisa reescrever quando o CONTEÚDO
muda (e o trim continua cuidando da sobra).

**RAM verificada LIVRE e escrevível** (mame_v40_freeram.lua, 1500 quadros de luta,
janela 0xFF7FD0..0xFF9000, teste de grava/degravação): 0xFF808A..0xFF82BB (562B),
0xFF83A6..0xFF844F, 0xFF84AA..0xFF85CD, 0xFF8622..0xFF8707, 0xFF870A..0xFF87DF,
0xFF87F8..0xFF8861, 0xFF886C..0xFF89D1, 0xFF89E6..0xFF8B07, 0xFF8B0A..0xFF8DCD,
0xFF8DF2..0xFF8E71, 0xFF8E74..0xFF8ED7, 0xFF8F74..0xFF8FD7.
Ressalva: a varredura rodou com botões que não existem na porta IN0 (nomes
'P1 Medium Punch' etc. deram nil -> luta meio parada).  Para basilear direito,
usar só campos que existem: conferir `campos IN0:` no log stn0.log.

**Armadilhas novas (02/dez):**
- `-video opengl` neste sandbox AGORA trava: 11 min de CPU e a máquina nem
  chegou a ligar (sem stn0.log, fd do script nunca aberto).  Com `-video none`
  o `scr:snapshot()` funciona e é rápido (5 PNGs em ~40s) -> **usar -video none
  para screenshots** ✓✓
- prefixo `VAR=x func_name` em bash NÃO exporta para os filhos (função ≠ comando
  externo): exportar antes de chamar MAME
- GAS m68k: `dbra %a2,label` é rejeitado (operands mismatch) -> usar %d4 (que
  nenhum código lê de verdade)
- imediato hex é `0x...`; `$100000` virou símbolo indefinido no ld
- macros precisam existir ANTES do primeiro uso: SRUNX/SRUNY movidos para antes
  de `.v37_rect` (não junto do WREC, que fica antes de `.v37_hline`)
- branches para labels depois de macro inline estouram 127 B -> `.w`
- v40_build.sh não apaga a saída quando o ld falha: conferir md5 sempre
- o `.if GH_V40_MIR == 0` protege o bloco do carimbo (com MIR!=0 o espelho
  usaria %a2 que o carimbo toma como contador)


## PARTE 7 (02/dez, 22h29) - o CARIMBO NAO ACERTA

Medicoes (sonda engine3, duracao do pulo do P1 em quadros; saudavel = 40-41):
  chip (o que muda)          00     10    01    11
  g2 (sem carimbo)           40/41  44    45    51-52
  s1/s2 (com carimbo)        41     44    44-45 50-54
  tp0/tp1 (s2, dois runs)    41     44/46 45    54 e 54   <- reprodutivel a 1 quadro
  s6 (carimbo DESLIGADO)     41     44    45    53

Contadores no codigo (GH_V40_CNT = 0xFF8210 hit, 0xFF8212 caminho cheio):
- fase de PULO (01000): hit=0, cheio=8850..9000 em 900 quadros (~10 rect/quadro)
- roteiro calmo da sonda de rajada (s3b): hit=0, cheio ~1000 em 160 quadros
=> o carimbo NUNCA e aceito.  Nao e registrador destruido: %a0 (sombra) e %a5
(start) sobrevivem porque .v38_pal/.v37_put usam movem %d0-%d7/%a0-%a5 (linhas
1240 e 1382 de tools/v37_boxes.inc).  Causa: a FORMA nunca se repete de um quadro
para o outro (o dummy se mexe; caixa de golpe depende do frame da animacao),
entao o cmp de W/H falha.  Confirmar qual teste falha refazendo o patch dos
contadores de motivo com ancoragem DENTRO da secao entre ".v37_rect:" e
".v40f_full:" (o assert pegou um "cmp.w 8(%a0),%d7" de outro lugar e o chip_s4/s5
saiu identico ao s3, md5 733849307b26 - o arquivo nao foi gravado).

Pratico: com o carimbo ligado ele so GASTA ~6 comparacoes por rect (+1 quadro:
54 vs 53).  Entao GH_V40_NOST agora inicia com 1 (carimbo desligado; o codigo
fica no binario para experimentos via poke 0xff7f3e).  O passo 2 da estrategia
(carimbo) NAO entrega ganho real - esta encerrado.

O que sobe de prioridade:
 (A) painel do Boxer: 113 registros/quadro numa regiao que o jogo nao reescreve
     (621..799) -> pular por assinatura de entrada; custo medido do HUD = +3
 (B) o grosso (+12: 41 -> 53) e o NUMERO DE REGISTROS por caixa: borda de 100 px
     com azulejo de 16 px = 7 registros; com BLOCKED SPRITES (nx/ny no word de
     attr, cps2.cpp:905-975, code = base[i+2] + ((y & 0x6000) << 3)) uma borda
     inteira vira 1-2 registros => 136 para ~25-40 registros/quadro.  Limites: o
     run precisa cair no mesmo grupo de 16 codes e a objram nao pode ser lida
     (map devolve 0), entao a coordenada e recomposta de L/R/T/B - ja sabemos.
 (C) sada imediata e barata: ligar/desligar cada tipo de caixa no menu
     (hitbox/hurtbox/colide/agarravel chao/agarravel ar/alcance) para o usuario
     pagar so o que usa; alcance + agarravel sao os mais caros.

Chip desta rodada: delivery/v40g_intermediaria.bin (md5 3b6236bd, CRC32 69D28E6D)
= g2 (azulejo consertado, visual validado em qa/v37/g2b/) + contadores + carimbo
desligado.  NAO e ROM10 de entrega.  A entrega segue a V39
(md5 cff7fc2b7a2efda5fa82ea4ebf785ee9, CRC32 do arquivo A3D0B23B, 524288 B).
Com tudo ligado ainda medimos 53 contra 41 do original: ainda NAO esta fluido,
entao nada de gravar EPROM com esse build.


## PARTE 8 (02/dez, 22h50) - para onde vai o custo (medido com knobs)

Medidas novas com chip_s6 (md5 3b6236bd; carimbo desligado; pulo do P1):
  00000 = 41   |  01000 = 45   |  01010 (HITBOX sem desenhar) = 42
  10000 = 44   |  10010 (HUD + caixas sem desenhar) = 45   |  11000 = 51..54
  11010 (HUD + caixas sem desenhar) = 45
Leitura: geometria+paleta das caixas custa +1 quadro; a ESCRITA dos 136 registros
custa +3; o painel custa +3; os dois juntos = +10..13 (o metric e um joelho:
frames que estouram o orcamento viram um quadro inteiro a mais, e a variacao de
uma execucao para outra e de +/-2 quadros).  11010 = 45 prova que, se sumirmos
com a ESCRITA, o resto e quase invisivel.

Blocked sprites (a ideia do usuario de 'deixar o tile ja pronto pra nao escrever
toda hora'): o driver cps2.cpp:906-985 tem mesmo o modo - bits 8-11 = nx-1 e
12-15 = ny-1 no word de attr, e os azulejos do run vem do MESMO grupo de 16
codes: `(code & ~0xf) + ((code + nxs) & 0xf) + 0x10*nys`.  Ja existe caminho no
nosso codigo (GH_V40_BLK > 1 em .v37_hline, ori.w #((BLK-1)*256),%d5).  Teste
BLK=8 (chip_b8, md5 a9390aa6): 01000 = 46 e 11000 = 53, ou seja NENHUM ganho, e
PLOW seguiu em 136 (o laço continua emitindo um registro por passo de 16 px - o
BLK so empurra nx no attr, nao reduz o numero de registros).  E para reduzir de
verdade seria preciso que os 16 codes do grupo fossem azulejos IDENTICOS (senao
a borda vira arte do cenario), o que exige mexer nas ROMs de grafico - fora de
cogitacao, porque a entrega e so ROM10.  Conclusao: esse caminho morre aqui.

Sonda Lua de objram (reversal_impl/mame_v40_block.lua) FALHOU: com -video none o
scr:snapshot sai 100% preto (488 B) porque a sequencia de coins/start do arquivo
nao chega em luta (luta=0 ate 9000 quadros) - a engine3 faz isso direito, entao
nao vale depurar: a prova pelo ROM (knob BLK) ja respondeu.

Contadores de motivo do carimbo: o patch falhou DE NOVO no assert do attr
(entre 'cmp.w 8(%a0),%d7' e o bne existe uma linha de comentario/outra
instrucao, entao meu 'proximo-proximo \n' nao vale).  Fazer assim: localizar o
intervalo entre '.v37_rect:' e '.v40f_full:' e inserir logo ANTES da linha que
comeca com '        bne.w   .v40f_full' mais proxima de cada cmp, incrementando
um contador por numero de teste (incrementar no ramo da recusa exige um brasa no
lugar - mais simples: contar quantos testes cada rect CONSEGUIU passar,
colocando o addq depois do bne, que e o que ja faziam os contadores antigos).

Ordem real de ataque (nada disso precisa de engenharia reversa do jogo):
 1. painel por assinatura (+3): sombra em 0xFF8210..0xFF824F; hash das entradas
    (cargas, stun cheio/link, banner, cursor) igual ao quadro anterior -> nao
    emitir os 113 registros.
 2. toggles por tipo de caixa no menu (hitbox/hurtbox/colide/agarravel chao/
    agarravel ar/alcance) - pedido explicito do usuario de 'desligar recurso
    inutel': assim o usuario paga so o que usa, e o pior caso cai de 136 para
    ~60 registros.
 3. so depois, se ainda passar de ~45: cortar trabalho do proprio jogo (animação
    de cenario / redraw do HUD do jogo), que e o unico caminho para ficar
    literalmente identico ao original com as seis caixas ligadas.
Entrega continua V39 (md5 cff7fc2b / arquivo CRC A3D0B23B). Chips desta rodada:
/tmp/chip_s6.bin (=delivery/v40g_intermediaria.bin), /tmp/chip_b8.bin,
/tmp/chip_r1.bin (identico ao s6).


## PARTE 9 (02/dez, 22h58) - varredura por personagem/estagio + lista de cortes

engine3 com V38_CHAR (poke 0xff87df/0xff8bdf) e V38_NF=700, fases 00000/11000,
chip_s6.  Logs em qa/v37/ch0..ch13.log  (MED = pulo em quadros; 00 = nada, 11 = HUD+HITBOX):
 idx  00  11  delta        idx  00  11  delta
   0  39  43  +4            7  54  60  +6   <- estagio pesado: PERDE quadro sozinho
   1  43  48  +5            8  43  48  +5
   2  39  43  +4            9  40  45  +5
   3  42  47  +5           10  39  51  +12  <- BOXER (painel das cargas+stun)
   4  40  43  +3           11  35  39  +4   (pulo mais curto: valor absoluto nao
   5  42  47  +5           12  41  48  +7    e comparavel entre personagens)
   6  41  46  +5           13  36  41  +5
Conclusoes:
 - O DELTA do overlay e +3..+6 em geral; no Boxer e +12.  A diferenca e o PAINEL
   DO BOXER (113 registros: cargas por golpe + duas barras de stun), que nos
   outros personagens nao existe.  Prioridade entao e cortar o painel, nao as
   caixas.
 - O baseline do JOGO PURO varia 35..54, e o idx 7 (estagio pesado) ja perde
   quadro sem nada ligado: o 'igual ao original' e por estagio, e o estagio do
   Boxer (idx 10 = 39) esta entre os mais baratos => nao ha ganho grande em
   cortar cenario aqui, o buraco e o nosso painel.
 - Nao da para comparar MED entre personagens (arco de pulo difere); comparar
   sempre delta dentro da mesma linha.

Lista de cortes, por valor e custo de implementacao (nada aqui exige mexer em
ROM de grafico):
 A) FUNDO ESTATICO DO PAINEL: e padrao de azulejo fixo (gh_v28_painel, linha 634
    de v21_hud_stun.inc).  Hoje e reescrito todo quadro.  Marcar 'sujo' quando o
    painel aparece / quando o trim limpou a regiao / quando HUD foi desligado, e
    nos outros quadros APENAS avancar %a1 com o mesmo contador (o trim/PREV
    continua certo).  Zero efeito visual.  Estimativa: -60 registros => painel
    cai de +3 para ~+1,5.
 B) TOGGLES POR TIPO DE CAIXA no MISC (hitbox/hurtbox/colide/agarravel chao/
    agarravel ar/alcance).  Ja ha dispatch por tipo no .v37_e_loop (7(%a0) =
    tipo).  Permite ao usuario pagar so o que usa; no treino de safe jump bastam
    hitbox+hurtbox+colide (~60 registros).
 C) PAINEL EM MEIA TAXA (atualiza 1 a cada 2 quadros) - numero de carga/stun a
    30 Hz, imperceptiveil; -50% do resto do painel.  Ficar como opcao se A+B
    nao bastarem.
 D) COSIA DO JOGO (so se ainda passar de ~45 com A+B):
    - attract/demo (title) - nao pesa na luta, mas pesa no menu;
    - redraw da barra de vida/super do proprio jogo quando o valor nao mudou;
    - animacao de cenario do estagio pesado (idx 7) - exige achar a rotina;
    - 'SUPER' piscando / faiscas de impacto - visual util no treino, nao cortar.
 E) JA DESCARTADO COM MEDICAO: blocked sprites/runs (BLK=8 nao mudou nada: 46/53
    vs 45/53, e os 16 codes do grupo nem sao azulejos identicos), e o carimbo por
    caixa (nunca acerta com o dummy vivo; so gasta comparacoes; knob ficou em 1).
Proximo passo concreto: implementar A (flag suja + avanco de cursor) e medir
10000/11000 no idx 10, com print aberto do painel antes/depois.


## PARTE 10 (02/dez, 23h10) - o que e nativo e muda por quadro (varredura real)

Sonda nova: reversal_impl/mame_v40_ablate.lua (copia de engine3 com V38_SCAN=1
para mapear e V38_WIN=addr:len para congelar).  Log da varredura: qa/v37/sc3.log
(luta abre no quadro 3454; contagem = quantos quadros a palavra mudou, max 1745).
Regioes que o JOGO mexe TODO quadro (fora o que e nosso):
  ff801c ff8b08 ff8866 ff802e ff8ff2 ff89e0 ff8dce ff82d0/cc/c4 ff8708 ff83a4
  ff8466 ff85e0 ff833e ff82bc ff9588 ff9550 ff82be/c0 ff8364 ff838c ff846a
  ff886a ff9584/4e ff8462 ff8618 ff848c ff8608
Ou seja: os blocos de objeto ficam em 0xFF8200..0xFF86FF (estadores dos
lutadores e animacao), 0xFF8700..0xFF8DFF (objetos de cenario/efeitos/som) e
0xFF95xx (algo do estagio).  O 0xFF8Fxx (cronometro/estado de round) so aparece
como ff8ff2.

ABLACAO POR ZERO NAO PRECO: congelando ff8300:200 e ff8500:200 o pulo virou 36
contra 38 do controle - mas isso nao e ganho de tempo: essas janelas CONTEM o
estado de animacao dos lutadores, entao zerar muda a propria luta (o pulo fica
mais curto de verdade).  Preco certo so com metrica de throughput (decrementos
do relogio por quadro de tela), e o DEC da sonda esta 0/700: o relogio do round
nao avanca no estado em que a sonda mede (enderecos 0xff8fe3/0xff8fe7), entao o
DEC precisa ser consertado ANTES de precificar corte nativo.  NAO vou chutar
corte de jogo sem numero.

O que a varredura por personagem ja prova sem chutar: baseline nativo varia de 35
a 54 (idx 7 = 54 com NADA ligado: la o jogo sozinho perde quadro, e o corte de
animacao de cenario teria valor real), e no Boxer (idx 10) o baseline e 39 - o
mais barato do lote - enquanto o delta do overlay la e +12 (nosso painel).  Para
o caso do usuario, entao: o corte que da folga AGORA e o do nosso painel; o corte
nativo so paga bem nos estagios pesados.

## PARTE 11 - resultado do corte do painel e da caada de folga nativa (V40j)

**Guarda de assinatura do painel (GH_V40_PG=1)** implemented em tools/v21_hud_stun.inc:
`gh_v40_sig` compara uma sombra de 4 longs em 0xFF8220 com as ENTRADAS do painel
(os 6 bytes de carga do bloco do P1 em 0xFF84CE/D6/10E/122/124/12B, medidor e
link do stun em GH20_P2M/GH20_P2L, passo do dizzy V21_P2_STEP, GH_STATE,
HUD_ON 0xFF7F06, MENU_OPEN 0xFF7F07 e o estado da luta 0xFF8008).  Igual =>
`gh_v28_painel` e `gh_v21_bars_v21` nao emitem nada e devolvem %a1 exatamente
onde o ultimo quadro desenhado deixou (cursor salvo em 0xFF8234; o painel, que e
fixo, soma 96 bytes).  Redesenhos forcados 1 a cada 8 quadros cobrem a fila ter
sido reocupada por outro sistema.  Se o painel estiver sendo montado pelo bloco
do P2 (0xFF87DF != 0x0A) o guarda desliga sozinho, porque a assinatura so le o
bloco do P1.  Knob: `bash tools/v40_build.sh <MIR> <saida> [BLK] [PG]`.

Medicao (sonda engine3, 8 fases 00/10/01/11/11/01/10/00, N=700, Boxer idx 10,
mesmo estagio nas duas execucoes):

| chip | 00 nada | 10 so HUD | 01 so HITBOX | 11 junto |
|------|---------|-----------|--------------|----------|
| s7z  PG=0 | 38 | 38 | 43 | 42-43 |
| s7   PG=1 | 38 | 38 | 42-43 | 42-43 |

Leituras:
1. **O painel nao e mais o gargalo neste estagio** - HUD sozinho sai de graca
   (38 = controle) e HUD+HITBOX nao e mais superlinear (42-43 contra 43 do
   HITBOX sozinho).  Na V39 a mesma dupla dava 60-61 contra 41 => a diferenca
   que sobrou e o **desenho das caixas (+4/+5 quadros)**, nao o painel.
2. Guarda e neutro em tempo (mesmo MED nos dois chips) e **visualmente seguro**:
   rajada de prints com -video none (qa/v37/avis/, 20 quadros do K.O. congelado,
   estado portanto estavel = guarda disparando 7 de 8 quadros) mostra painel
   quadriculado inteiro, etiquetas, numeros, as duas barras de stun com 0/34 e a
   divisa, sem residuo, sem xadrez quebrado e sem linha grossa.
3. **Corte nativo nao compra folga.** Ablacao congelando janelas vivas do
   cenario (mame_v40_ablate.lua, V38_WIN, MED do pulo, controle valido agora):
   ff8708:200 -> 40 | ff8900:200 -> 40 | ff8b00:200 -> 39 | ff8d00:200 -> 39 |
   ff8fe0:32 (relogio do round) -> 41, tudo dentro do ruido de +-2.  Congelar
   blocos maiores (ff9500:400, ff8700:800, ff8a00:800) **quebra a luta** (MED=-1,
   o pulo nao completa): essa RAM nao e so animacao de fundo, o jogo guarda ai
   fisica/chao.  Conclusao registrada: cronometro e animacao de cenario **nao dao
   folga mensuravel** e nao ha corte nativo seguro que feche os +5 das caixas.
4. Regua densiva (quadros logicos por quadro de tela via TICK/CALLS) foi tentada
   e **abandonada**: no chip atual CALLS (0xFF7FAC) marca 0 e TICK (0xFF801C)
   decrementa 5,9-6,9 por quadro sem relacao limpa com a carga.  A metrica boa
   continua sendo MED do pulo, com a ressalva de que o estagio sorteia e 38 e 40
   sao estagios diferentes - comparar sempre dentro da mesma execucao.

Proximo passo tecnico (ainda nao feito): cortar os +5 das caixas.  Como elas
precisam ser redesenhadas a cada quadro (a geometria muda), o unico caminho e
**menos registros por quadro**: toggles por tipo de caixa no MISC (dispatch por
`7(%a0)` ja existe em .v37_e_loop) e/ou passo de 32 px nas linhas horizontais.
Delta-cache por retangulo foi avaliada e descartada por ora: o PLOW delta limpa
o que nao entrou na trilha nova, entao pular a emissao apagaria a caixa da tela.

Chip de bancada desta rodada: delivery/v40j_teste/ssf2xjdi_training.10
(CRC32 2846A505, md5 61916a03da2fa2087a69122f919fa908).  A entrega oficial
continua a V39 (md5 cff7fc2b...), ROM3 CBD630E9 e ROM4 F7CD4133 intactas.

## PARTE 12 - V40k: laço magro rejeitado por medida, e duas armadilhas da régua

### 12.1 O que foi feito
GH_V40_LEAN em `tools/v37_boxes.inc`: em `.v37_hline`/`.v37_vline` o par
`(code,attr)` virou um long montado UMA vez por linha (`%d5 = (code<<16)|attr`,
com o word de baixo ainda sendo o attr - entao o rabo, que usa WREC, continua
valido), a coordenada virou `%d7` somando 16 por passo, o teto virou imediato
(`cmpa.l #GH_V38_LOWM,%a1`) e o teste `x+15<=R` virou `dbra` com n=(R-x+1)>>4.
Custo por azulejo: ~106 -> ~58 ciclos. `LEAN=0` reproduziu o chip s7 byte a byte
(md5 61916a03), provando que o caminho antigo nao foi tocado.
Chips: `/tmp/chip_k1.bin` (LEAN=1, CRC32 181BA2C5) e `/tmp/chip_k0.bin`
(LEAN=0, CRC32 2846A505 = s7).

### 12.2 Por que rejeitei (medido)
- Duracao do pulo (engine3, mesma execucao, mesmo estagio): k1 e k0 deram o
  MESMO resultado dentro do ruido. Nenhum ganho.
- Throughput bruto (`Average speed` do MAME, -nothrottle): fase 11 k1=874,05%
  k0=871,77% (+0,26%); fase 00 k1=769,78% k0=789,80% (-2,53%). Na fase 00 nosso
  codigo praticamente nao roda, entao a diferenca de 2,5% ali e ruido de ESTADO,
  nao de codigo - a metrica nao separa as duas coisas.
- Motivo fisico: uma linha de caixa tem 2 a 8 azulejos. A montagem que o laco
  magro faz fora do laco custa ~20 instrucoes (~150 ciclos). Para linhas curtas
  isso come todo o desconto por azulejo. So valeria em linhas longas, e o
  medidor nao mostrou vantagem liquida.
Decisao: `GH_V40_LEAN` fica **0** (default no arquivo). Codigo mantido no
repositorio atras do knob, documentado, para o caso de um futuro desenho com
linhas longas.

### 12.3 Armadilha nova: nao da para ler a RAM de objetos
O dump comparativo (0x701368..0x702000) saiu **todo zero** nos dois chips e o
`DUMP n=` era identico. Nao porque as caixas nao estao sendo desenhadas: em
`msrc/cps2.cpp:1280` o mapa `map(0x700000,0x701fff)` nao tem handler de leitura,
entao `prog:read_u16` devolve 0. Conclusao: **validacao de pixels da ROM de
objetos so por screenshot** (`mame_v40_stamp.lua`), nunca por leitura de RAM.
Isso invalida a ideia de "diff do pool" como teste de fidelidade.

### 12.4 Armadilha nova: a regula do pulo apodrece quando o P1 apanha
`mame_v40_engine3.lua` pulsa UP nos quadros 150/420/690 e conta o pulo quando o
Y volta ao valor inicial. Se o P2 derruba o P1, o UP nao decola, o Y nunca sai do
lugar e o detector registra "pulo" de 9 ou 21 quadros - que e exatamente o
`MED=9 / PREV=179 / y=[86,86]` que apareceu em todas as fases com HUD desta vez
inclusive no chip s7, que antes deu 38. Tentei consertar com `mame_v40_engine5.lua`
(zera todo campo de P2 a cada quadro + exige subida real de >=10 no Y): a amostra
caiu para zero (o P1 nao chegou a decolar no estado degenerado) e a metrica
`Average speed` passou a ser dominada pelo estado da partida, nao pelo codigo.
Regras para a proxima medicao:
1. Confirmar que o P1 esta vivo e no chao ANTES de confiar no MED (olhar o range
   do Y; y constante = medicao lixo).
2. Medir DELTA dentro da mesma execucao, nunca absoluto entre execucoes.
3. Regenerar o round (ou usar `V38_NF` curto) antes que o P1 seja nocauteado.

### 12.5 O que fica de verdade
Chip valido e visualmente validado continua o **s7** (`GH_V40_PG=1`, MIR=0,
BLK=1, LEAN=0): HUD deixou de custar caro e a superlinearidade sumiu
(V39: 11=60-61 -> s7: 11=42-43 com 00=38-40). O que sobra e o desenho das
caixas (+4/+5). Proximo passo com chance real: guarda de "caixa imovel" por
passada (reemitter so o terminador quando nenhum parametro mudou - no boneco
parado isso zera o custo) e toggles por tipo de caixa no MISC, para o proprio
usuario escolher o que quer pagar.

## PARTE 13 - V40l: o congelamento da V40j, causa e conserto; ODD resgatado

### 13.1 O bug (o usuario achou antes de mim)
`assim que comeca a luta trava` = o guarda do painel (GH_V40_PG=1) pulava o
redesenho e devolvia `%a1 = GH_V40_SIGB+20`, a sombra do cursor do pool.  A
sombra morava em 0xFF8220 - RAM QUE O JOGO ESCREVE: a area voltava zerada todo
quadro (medido: SENT/assinatura = 0, `SIGC=000000`).  Cursor zero + HUD
escrevendo na TABELA DE VETORES em 0x000000 = excecao em loop = jogo congelado.
Teste de vida (`mame_v40_live.lua`, olha o relogio de animacao 0xFF801C):
  s7 (PG=1) fase 10/11: `tick_parou_ha=579` >>> CONGELADO <<<
  s7z/s6 (PG=0) fase 11: `tick_parou_ha=0`   >>> VIVO <<<
  s8 (PG=1 + sombra em 0xFF7F60 + validacao de cursor): VIVO, `SIGC=7016f0`
Consequencia honesta: as medidas da tarde (00=38, 10=38, 11=42-43) foram feitas
com o jogo congelado e NAO valem.  `MED=9` + `PREV=179` + Y parado = assinatura
de congelamento, nao de "P1 apanhando".

### 13.2 Conserto
1. Sombra do guarda mudou para 0xFF7F60..0xFF7F7F (dentro do nosso bloco de
   knobs; sentinela 0xBEEF7777 escrita la sobreviveu 600 quadros - RAM livre).
2. Cinto e suspensao nos dois caminhos de pulo (guarda do painel E ODD): so
   pulam se o cursor salvo estiver em [0x701368, 0x702000).  Fora disso, desenha.
   Regua: nunca devolver um %a1 que nao tenha sido validado nesta execucao.

### 13.3 ODD resgatado (a grande vitoria)
`GH_V40_ODD=1` (desenhar caixas so em VBlank par) tinha sido descartado por ter
dado `11=9` - que agora se sabe era o MESMO congelamento.  Re-medido com o jogo
vivo, na mesma execucao e mesmo estagio:

| chip | knobs | 00 nada | 10 so HUD | 01 so HITBOX | 11 junto |
|---|---|---|---|---|---|
| s6  | MIR0 BLK1 PG0 ODD0 | 40 | 44 | 45 | 53 |
| s8  | PG1 ODD0 | 40 | 44 | 45 | 51 |
| s9b | ODD1 PG0 | 40 | 46 | 42-43 | **47** |
| s9c | ODD1 PG1 | 40 | 45 | 42-43 | 46-47 |
| V39 | (referencia antiga) | 41 | 45 | 49 | 60-61 |

O pool 0x701900.. fica DEPOIS do OBJ_END: o `clear_overlay_tail` do jogo nunca o
alcanca, entao o que foi escrito continua valendo no quadro seguinte e pular o
redesenho custa metade.  O guarda do painel compra 1-2 quadros (em luta de
verdade os numeros mudam toda hora, entao quase nunca pula) - ficou de fora da
entrega para manter o delta minimo sobre o chip que o usuario ja rodou.

### 13.4 Validação visual da entrega
`mame_v40_stamp.lua` com STEP=1 (quadros consecutivos, paridades opostas): s063 e
s064 mostram as caixas nos DOIS quadros - azul, verde, amarela e a branca do
chao, painel quadriculado, etiquetas, barras 0/34 e divisora inteiros.  Sem
residuo, sem xadrez quebrado, sem caixa sumica.  Chips:
`/tmp/chip_s9b.bin` md5 57b2b5ba crc32 4C0A2467 (ENTREGUE),
`/tmp/chip_s9c.bin` d40bff67 FF4D9A68, `/tmp/chip_s8.bin` b2c2f2e8 F85B3CE2.
Build: `bash tools/v40_build.sh 0 <saida> 1 0 1 0` (MIR0 BLK1 PG0 ODD1 LEAN0).

### 13.5 Proximo passo
Sobra +7 no quadro (47 contra 40).  O HUD sozinho ainda custa ~+5 e o guarda nao
resolve porque as cargas mudam.  Caminho certo: dividir a assinatura em
ESTATICA (quadriculado, etiquetas, divisora, nomes - depende de personagem,
vitorias e estado do menu) e DINAMICA (6 cargas + barras + KO), reemitindo a
parte dinamica e pulando a estatica.  A parte estatica e a maior parte dos 178
registros do painel, entao o HUD cairia de +5 para ~+1.  Depois: toggles por
tipo de caixa no MISC.

=============================================================================
PARTE 14 - V40m: volta atras obrigatoria, GH_V40_ODD esta falsificado
=============================================================================

TRAVEZA DE V40m, PASSO A PASSO

A terceira ROM rejeitada (v40l, CRC32 4C0A2467) era chip_s6 + GH_V40_ODD=1.
Reproduzi a travessura na minha propria bancada, sem precisar do seu relato:

  gu10_s6   fase 10 (so HUD, HITBOX desligada)  tick_parou_ha=0     VIVO
  gu10_s9b  fase 10 (so HUD, HITBOX desligada)  tick_parou_ha=579   CONGELADO
  gu11_s6   fase 11 (HUD + HITBOX)              tick_parou_ha=0     VIVO
  gu11_s9b  fase 11 (HUD + HITBOX)              tick_parou_ha=0     VIVO

Repare no detalhe que destroi a hipotese: o congelamento apareceu na fase 10,
com a HITBOX DESLIGADA.  O ODD nao tinha nada a ver com o conteudo das caixas;
o que ele faz e sair pela porta dos fundos (.v37_saida_keep) em quadro impar,
e essa porta restaura %a1 a partir da contabilidade do rastro.  Essa
contabilidade nao e idempotente quando o redesenho e pulado:

  PREV (0xff7f19, registros do rastro) = 113 com ODD=0
  PREV (0xff7f19, registros do rastro) = 144 com ODD=1

Ou seja: pular o redesenho em quadro impar deixa a fila contando registros que
ja nao correspondem ao que esta na memoria.  Fila desalinhada e exatamente o
mecanismo que escreve na tabela de vetores em 0x000000 e gera o laco de
excecao.  O print "parecia certo" porque as caixas do ultimo quadro desenhado
continuam la; o estrago e na contabilidade, nao no desenho, e so aparece quando
o jogo mexe na fila de verdade (round, golpe, KO, personagem diferente).

ERRO DE METODOLOGIA MEU, REGISTRADO PARA NAO REPETIR

O teste de vida usa troca de personagem no frame 1250, e nos quatro rodadas
acima CH_P2 continuou 0a: a troca nunca aconteceu.  Meu cinto estava medindo,
de novo, Boxer contra Boxer num estado mais pobre que o seu jogo real.  Uma
prova que passa num cinto mais pobre que o uso real nao e prova nenhuma.  Antes
de qualquer entrega o cinto vai (a) trocar personagem de verdade, com o padrao
de botoes do menu de selecao, ou entao (b) abandonar a troca e medir no menos
3.000 quadros com P2 atacando, e (c) rodar a HITBOX ligada e desligada e o
menu aberto no meio, porque foi a fase 10 que quebrou.

ENTREGA V40m

  delivery/v40m_rom10_estavel/ssf2xjdi_training.10
  524288 bytes, md5 3b6236bdcdef7abf9bdd5e6887f67d9c, CRC32 69D28E6D
  identico byte a byte ao v40g_intermediaria.bin (cmp sem diferenca), que e o
  ultimo chip que voce confirmou que roda na sua placa.  Nenhuma linha nova.
  GH_V40_ODD volta a 0 no fonte e esta marcado como NAO LIGAR na secao de
  knobs de tools/v37_boxes.inc.

PROXIMO CAMINHO DE FLUIDEZ, SEM PULAR QUADRO

O custo real do painel sao ~178 registros/quadro ~ 106 ciclos/azulejo ~ 19.000
ciclos de um orcamento de ~197.900 (clock scale 0,7375, cps2.cpp:10952).  A
unica economia honesta e emitir menos registros, nao pular quadros:

  1. Separar a assinatura do painel em ESTATICA (quadriculado, rótulos,
     divisoria, nomes dos golpes) e DINAMICA (cargas, barras de stun, badge
     KO).  A parte estatica so e reemitida quando o conteudo muda de verdade
     (menu aberto/fechado, personagem trocado), nao a cada quadro.
  2. Toggle por tipo de caixa no MISC (o dispatch por 7(%a0) ja existe, hooks
     1411-1451) para derrubar hitbox/hurtbox/alcance individualmente.

Nenhuma das duas depende de pool persistir entre quadros.  Cada uma sera
medida na fase 00/10/01/11 e provada em jogo real antes de virar ROM na sua
mao; se nao provar, nao sai daqui.

=============================================================================
PARTE 15 - V40n: a otimizacao da outra IA existe, e o gargalo NAO e o nosso
=============================================================================

O ARQUIVO DO USUARIO

/tmp/chip_x.bin (upload ssf2xjdi_training.10), 524288 B, CRC32 09379FCD, md5
bate com o "SSF2X_V39_FASTCLEAR_CANDIDATE" do relatorio externo.  Diff contra
o V39 verdadeiro (/tmp/chip_v39final.bin, CRC32 A3D0B23B): 1727 bytes, todos
dentro de 0x3850BA..0x385149 (mais dois tweaks de 1 byte em 0x3802EE e
0x381506, que sao ponteiros da tabela, nao codigo).  A regiao alterada e o
LACO DE LIMPEZA dos nossos buffers (pool 0x701900 com contador 0xFF7FB8 e
painel 0x701368 com contador 0xFF7F19); o resto e preenchido com 4E 71 = NOP.
Ou seja: a outra IA mexeu só na varredura de apagamento, nada em caixa.

MEDICAO NO MEU BANCO (mesmo estagio, Boxer vs Boxer, mediana do salto; maior =
mais lento).  fc_v39final.log / fc_x.log / fc_s6.log e md_b2/b4/s6r.log:

  chip                       00    10(HUD)  01(HIT)  11(junto)
  V39                        40-41   44        49-50    60
  outra IA (fastclear)       40      44        47       60-61
  s6 = v40m (nossa)          40      44        45       53-54
  b2 = s6 + BLK=2            40      44        45       52

Contra a percepcao do usuario, o chip da outra IA e MAIS LENTO que o nosso:
60-61 contra 53-54 no quadro cheio, 47 contra 45 so nas caixas.  O ganho dele
foi +2 nas caixas e 0 no conjunto, porque a varredura cheia que ele acelerou ja
nao existe no nosso chip (V40 trocou varrer tudo por aparar a sobra, entao em
regime permanente nao ha laco de apagamento para acelerar).

A DESCOBERTA QUE MUDA O PLANO: velocidade de emissao nao e o gargalo

  - V39 emite o painel com o writer LENTO (4x move.w + cmpa + jsr/rts, ~170
    ciclos/registro, PREV=113) e custa +4 quadros.
  - s6 emite os MESMOS 113 registros com WREC2 (~64 ciclos, 2.6x mais rapido)
    e custa os MESMOS +4 quadros.
  - BLK=2 derruba 36 registros do pool (PLOW 136 -> 100) e rende 1 quadro.

Ciclos de CPU economizados nao compram quadro; quantidade de objeto compra.
O orcamento que estoura e o de objetos por linha da maquina CPS-2 (o jogo
processa a lista toda), nao o nosso laco.  Corolario: a ideia de "montar o
painel estatico em RAM e copiar com move.l (An)+,(An)+" NAO vale nada aqui -
ela só acelera escrita, e escrita acelerada ja existe (WREC2).  A varredura de
RAM livre foi cancelada por esse motivo.

FLICKER: ainda nao reproduzido, nao afirmar causa

Rajada de 49 quadros consecutivos (fl_s6, fl_ix, fl_b2) com HUD+HITBOX e o
roteiro de soco/pulo/agachado: na janela parada (quadros 62..72) o recorte do
painel muda 1475 px no s6, 1634 px no ix, 1489 px no b2 - mesma ordem de
grandeza nos tres, e a cena toda muda ~8000 px por quadro por causa da
animacao.  NAO houve quadro com painel sumindo no meu cinto.  BLK1 vs BLK2 no
MESMO estado: 763 px diferentes (o rabo da linha desloca), entao BLK=2 perde
precisao e esta descartado apesar de render 1 quadro.
O "piscando HUD" do usuario precisa de cinto com P2 atacando de verdade, rounds
e KO; sem isso entrego chute.  Hipoteses em aberto, nesta ordem: (1) estouro de
objetos por linha quando HUD+HITBOX somam ~249 registros (o custo nao-linear,
4+5=9 medidos mas 13 junto, e pista disso); (2) a caixa AMARELA de alcance do
agarrao desenhada em quadro que nao tem agarrao ativo (contra o pedido explicito
do usuario na V38: 'deve aparecer somente enquanto estiver ativo') - isso e
desperdicio de objeto E bug de regra; (3) divergencia de rastro/PREV entre
caminhos de saida.

=============================================================================
PARTE 16 - V40n: TSWEEP.  O flicker e a sombra eram o trim por rastro
=============================================================================

BANCO NOVO: reversal_impl/mame_v40_repro.lua  (reproducao dos sintomas)
Roteiro: luta real (coin/start/2P), HUD+HITBOX ligados; n=320 DESLIGA o HUD
(HITBOX continua); n=720 RELIGA o HUD.  Socos fortes periodicos no dummy em
tres janelas.  Nada imobiliza o P2.  Snapshots A (ambos ligados), B (HUD off),
C (HUD religado).  Medida: mudanca de pixels no retangulo do painel
(0..270 x 20..110) entre quadros consecutivos, proporcao de preto no retangulo
e diferenca ENTRE chips no mesmo quadro.

SINTOMA 1 e 2 REPRODUZIDOS NA NOSSA ROM (s6 = v40m, trim por rastro):
  HUD off, mudanca entre quadros consecutivos: 99, 98, 234, 694 px  (deveria ~0)
  outra IA no mesmo cinto:                     0, 0, 762, 140 px    (762 = boneco)
  preto do painel com HUD ligado: nossa 17,8%  vs  deles 24,7%      (falta azulejo)
  diferenca entre as ROMs no MESMO quadro, so o painel: 700..860 px
Diagnostico: .v37_trim_hi zerava ate GH_V37_PREV (rastro do quadro anterior).
Quando o quadro novo desenha MENOS registros que o anterior, a sobra fica;
quando desenha MAIS, o azulejo novo nasce em cima de conteudo velho.  A V39
varria a janela inteira (179 registros) e por isso nao tinha nem sombra nem
piscada - o que a outra IA fez foi acelerar essa varredura, nao mudar a ideia.

CORRECAO: GH_V40_TSWEEP (tools/v37_boxes.inc, padrao 1).  Varredura completa do
painel antes de desenhar, em laco curto: move.l %d0,(%a1)+ duas vezes + um
DBRA, sem cmpa por registro, sem espelho de banco.  NAO pula desenho, NAO
presupoe pool persistente (e por isso e diferente do ODD, que continua morto).

APROVOU:
  painel idem a V39: diferenca entre chips no MESMO quadro = 0,0,3,0,762,140
  preto do painel: 24,7% (igual ao deles; antes 17,8%)
  HUD off, mudanca consecutiva: 0, 3, 0, 762  (antes 99, 98, 234, 694)
  vida: stuck=0 resets=0 estado=000a
CUSTO (me_t1.log / me_ix.log / me_s6.log, mediana do salto):
  chip             00    10    01    11
  s6 (rastro)      40    44    45    53-54
  t1 (TSWEEP)      41    44    45-46 54      <- custo do conserto: ~1 quadro
  outra IA         40    44    47    60-61   <- 6 a 7 quadros PIOR que a nossa
Conclusao: a varredura de que a outra IA acelerou custa ~0 quando feita em
laco unico num banco so.  O +7 da V39 era o laco velho (2 bancos, cmpa por
registro), nao a ideia da varredura.

CURVA DE REGISTRO (GH_V40_PCUT, teto dos NOSSOS emissores): com PCUT=20/40/60/80
o PREV parou em 86 e a MEDIANA NAO SE MOVEU (44 no 10, 54 no 11).  Ou seja,
tirar 27 registros do painel nao compra quadro: o emissor de texto e do JOGO
(emit_char) e nao respeita nosso teto, e o custo real nao e numero de registro
na faixa medida.  BLK=2 tirou 36 registros do pool e rendeu 1 quadro, mas
desloca 763 px da borda da caixa: descartado (precisagem vem antes).

CHIP: /tmp/chip_t1.bin, CRC32 182801BE, md5 b2215d27c04074c1c34dd42ff92595a5
Build: bash tools/v40_build.sh 0 <saida> 1 0 0 0  (fonte ja com TSWEEP=1)

SINTOMA 3 (reset ao bater no dummy com HUD off + HITBOX on) ainda NAO
reproduzido no meu cinto: resets=0 nas duas ROMs, inclusive porque o modo
treino segura a vida e o round nao muda.  Proximo passo: estresse longo com
alternancia de flags e socos, e forcar KO/round novo.

PARTE 17 - VALIDACAO FINAL DA V40n (t1, CRC32 182801BE)
1) ESTRESSE (mame_v40_stress.lua, 4000 quadros, HUD/HITBOX alternando a cada 30,
   menu aberto segurando start a cada 400, soco a cada 20): t1, s6 e a ROM da
   outra IA ficam VIVOS: maxstuck=0, fora-de-luta=0, nenhum reset.  O relogio do
   round nao mudou de mao (0xFF8FE7 nao e o byte do timer: timeovers=0), mas os
   cintos de caixa (mame_v40_boxes.lua) mostraram KO e round seguinte com HITBOX
   ligada e HUD desligada, sem reset.
2) CAIXAS NA t1 (bxt1 vs bxix, 57 quadros cada): contagem de azul/amarelo/verde
   idem as duas ROMs (ex.: verde 925-1479 px, amarelo ~1900-2450 px, azul das
   hurtbox visivel).  Diferenca grande quadro a quadro e so Dessincronismo de
   luta (PLOW 84/102/112/138 diferentes entre os dois processos), nao desenho.
   Imagem: reversal_impl/qa/v37/v40n_caixas_t1.png
3) HITT_ON: ninguem limpa durante a luta.  O clr.b em .v37_boxes.inc:345 so roda
   na primeira passada (sentinela 0xA5) porque a RAM sobe em 0xFF.  O valor 0 no
   fim do estresse era o meu proprio roteiro alternando a flag.
ENTREGA: delivery/v40n_rom10_flicker/ssf2xjdi_training.10  (CRC32 182801BE,
md5 b2215d27c04074c1c34dd42ff92595a5).  So ROM10; ROM3 CBD630E9 e ROM4 F7CD4133
intactas.  MED: 00=41 10=44 01=45-46 11=54  (outra IA: 40/44/47/60-61).

=============================================================================
PARTE 18 - O video do Massao: o reset E REAL.  V40p endurecida.
=============================================================================

VIDEO (23,2 s, 698 quadros @60 fps => ~30 quadros de jogo por segundo):
  ate o quadro 596 (~19,9 s): luta normal, HITBOX desenhada, painel do Boxer
  desligado SEM sombra de menu (o TSWEEP funcionou no cinto dele)
  599..638 (~1,3 s): TELA 100% PRETA (media 0,01) - 25 quadros identicos
  641 em diante: tela de boot da placa ("SUPER STREET FIGHTER 2 X 940223 JAPAN AM")
  => o 68000 caiu e a placa reiniciou.  Nao e efeito visual: e crash.
  Medida propria: preto retangulo do painel com HUD desligado = 0 px (antes,
  na v40m, haviam azulejos velhos mudando de 99 a 694 px por quadro).

TESES MATADAS COM NUMERO (corridas de 4000 a 6000 quadros cada):
 1) COLISAO COM A FILA DO JOGO: sonda GH_V40_COLL/GH_V40_CMAX.  O cursor do
    jogo no momento em que o hook roda e SEMPRE 0x701368 (CMAX=701368, 10.000+
    quadros, COLL=0).  Logo o nosso pool em 0x701900 nunca foi sobrescrito pelo
    jogo NA ENTRADA.  A guarda (GH_V40_QGUARD) fica no codigo como seguro de
    graca, mas a tese nao e a causa.
 2) VARREDURA DE PALETA: nao existe mais desde a V38.1 (paginas fixas 15,17,18,
    19,20,22).  Nao ha laco longo ali.
 3) HIT_ON SE AUTOLIMPA: o clr.b em gh_v37_boxes_v37 so roda na 1a passada
    (sentinela 0xA5), porque a RAM sobe em 0xFF.  Nada limpa a flag na luta.
 4) MODO 1P CONTRA A CPU: as caixas NAO desenham (PLOW=0).  O modulo le os
    blocos de lutador do modo 2 jogadores.  Entao o cinto "1P vs CPU" que eu
    fiz nao testava o recurso e a ausencia de crash ali nao provava nada.
    ANOTADO PARA CORRIGIR: suporte a 1P vs CPU nas caixas.

TESSE QUE RESTA (e a que melhor bate com "chega uma hora ao bater no dummy"):
  PROFUNDIDADE DE PILHA.  O hook roda dentro da montagem da fila, no ponto em
  que a pilha do jogo ja esta mais funda (golpe/super/agarrao).  Empilhamos 64B
  do movem + jsr .v38_pal (mais 64B do movem dela) + blocos de 16B por lutador.
  Se a pilha encosta na area de variaveis, o estrago e aleatorio e aparece
  depois de um tempo batendo.  CORTE: GH_V40_PSTK=1 roda o modulo inteiro numa
  pilha privada em 0xFF7C00..0xFF7EF0 (area que nenhum codigo nossos usa; as
  flags vao de 0xFF7F06 a 0xFF7FF4, a pilha nao encosta nelas).  O %sp do jogo e
  salvo em GH_V40_SVSP e restaurado antes do RTS.  Medidores: GH_V40_SMIN (menor
  %sp do jogo na entrada) e GH_V40_SUSE (bytes usados da nossa pilha).

V40p = t1 + pilha privada + guarda de colisao + sondas + migalhas de pao.
  CRC32 BADBE6D3  md5 9270754953d471df5cd5331658c86b2a
  MED (me_p3.log, 600 quadros/fase): 00=41  10=45  01=45  11=53
       (t1 era 41/44/45-46/54; outra IA 40/44/47/60-61) => custo zero
  REPRO (rpp4.log): VIVO, stuck=0, resets=0, PREV=113, caixas desenhadas
       (PLOW=136 em me_p3 fase 01/11)
  FLICKER (rpp4, retangulo 0..270 x 20..110, mudanca entre quadros):
       B(HUD off): 7712(switch) 0 598 0 0 762   <- v40m tinha 99/98/234/694
       C(HUD on) : 7620(switch) 0 434 0
  1P vs CPU 6000 quadros: sem crash (mas sem caixas, entao nao conta como prova)

PENDENCIA COM O USUARIO (para fechar o sintoma 3): se a V40p ainda cair, a
proxima bisseccao e: (a) reset tambem acontece com HITBOX DESLIGADA? (b) com o
reversal DESLIGADO? (c) com o ghost parado? (d) era 1 jogador ou 2 jogadores?
(e) o que estava SIM na pagina DUMMY (vida/super/stun)?

=============================================================================
PARTE 19 - V40q: A SOMBRA DO CARIMBO MORAVA DENTRO DO RAM DO JOGO
=============================================================================
RELATO NOVO DO MASSAO (10:49, print anexo):
  * com HUD OFF + HITBOX ON: a queda continua igual (V40p nao resolveu)
  * com SO HUD ON: a tela ESCURECE AOS POUCOS, vai ficando quase preta
  * com TUDO OFF: a tela continua escura (o dano persiste)
  * cenario: colocar o adversario no canto e ir batendo nele
  * preferencia declarada: a versao da OUTRA IA (base V39) - sem flicker no HUD
    e sem flicker no menu; ele quer manter as caracteristicas da V39 e otimizar
    depois.  Esta quase migrando de IA.  => PROVAR que a nossa fica boa.
PRINT: sprites normais, barras de vida/nome/KO visiveis, FUNDO DO PALCO PRETO.
Achado: GH_V40_SHA em 0xFF8100..0xFF81FF + SLOT 0xFF8200 + CNT 0xFF8210 - ou
seja, NOSSA tabela de写 dentro do work RAM do jogo (0xFF8000+), na area do
buffer de paleta/estado.  Nosso comentario da V40f ja alertava que 0xFF8220 nao
era livre (o jogo zerava).  A V39 NAO tinha essa area: e regressao da V40.
CORRIGIDO em tools/v37_boxes.inc: SHA=0xFF7C00 (256B), SLOT=0xFF7D00,
CNT=0xFF7D08, pilha privada 0xFF7D80..0xFF7EF0 (SBOT mudou de 0xFF7C00).
Teste armado: reversal_impl/mame_v40_dark.lua (luta 2P, HUD ON, HITBOX OFF,
2400 quadros, snapshot a cada 120 + amostra 0xFF8100..0xFF8170) => comparar
brilho medio por foto em (a) V40p antes, (b) V40q depois, (c) chip_x da outra
IA como controle, (d) V39.  Se V40p escurecer e V40q nao, causa provada.
CHIP NOVO: /tmp/chip_q2.bin (build 0 <saida> 1 0 0 0).

PARTE 20 - FLASH DO PAINEL (medido quadro a quadro, 140 snapshots consecutivos)
  Cinto novo: reversal_impl/mame_v40_flick.lua (V38_NOST opcional), metrica =
  pixels da faixa y66..94 x0..272 diferentes da mediana.
    V39 (A3D0B23B) .......... 0/140   brilho max 109,1
    chip_x outra IA ......... 0/140   brilho max 109,1
    V40n t1 / V40p p1 / q2 ... 13/140 (quadros 1,44,51,58,65,72,79,99..134 =>
                            periodo ~7-8) brilho max 140,8  => o FUNDO do painel
                            some 1 quadro, o palco aparece atras = o "pisca" do
                            Massao.
    q2 com NOST=1 ........... 13/140 (carimbo nao e a causa)
    q3 com TSWEEP=0 ......... 13/140 (varredura nao e a causa; MED 40/44/46/52)
    q4 com redraw 8->64 ..... 13/140 nos MESMOS indices (guarda de assinatura
                            tambem nao e a causa - ou o redraw nao muda nada)
  ESCURECIMENTO: curado. PALCO dk_p1 cai 134->89->79 (últimos 3 snapshots);
  dk_q2/dk_q3/dk_q4 ficam 122..134 até o fim; dk_v39/dk_ix 122..133.  Causa:
  GH_V40_SHA/SLOT/CNT dentro do RAM do jogo (0xFF8100..0xFF8217).
  Estresse q2/q4b: 4001 quadros, HUD/HIT alternando, menu, socos => VIVO,
  maxstuck=0, fora=0.  MED q2/q4b = 41/45/45/53 (V39 = 40/44/49..50/60).
  DECISAO DE ENTREGA (pedido explicito do Massao: manter caracteristicas da
  V39): entregar ROM10 = V39 (CRC A3D0B23B) em delivery/v40q_volta_a_v39/.
  A linha V40 (chip_q2, CRC 6AE46031) NAO vai para a placa enquanto piscar o
  painel 13/140; o trabalho fica guardado com a causa do escurecimento corrigida.

=============================================================================
PARTE 21 - V41 (2026-12-02): A TECNICA DA OUTRA IA, IMPLEMENTADA POR NOS
=============================================================================
LEITURA DA ROM DA OUTRA IA (CRC 09379FCD) vs NOSSA V39 (CRC A3D0B23B):
131 bytes diferentes, TODOS num grupo so: 0x50BE..0x5148 = o corpo da rotina
de limpeza da fila (gh_v37_trim).  Desmontada:
  V39: move.w PLOW,%d1 / beq / clr / move+d2=8*n / movea fim / laco com
       cmpa+bls, 4 clr.l com deslocamento, 2 addq.l #8 e dbra  (~10 instr/registro)
  IA : laco com 4x move.l %d0,(An)+ e dbra (auto-incremento faz o passo)
       e o mesmo para GH_V37_PREV em 0x701368/0x709368.  Resto = NOP (4E71).
  Nada mais mudou: menu (0x514A) e hook permanecem identicos.  Por isso a ROM
  deles tem 0 flicker: e a V39, so com o laco curto.
IMPLEMENTACAO NOSSA: tools/v41_trim.s (nomes/constantes proprios) +
tools/v41_build.py (costura em 0x50BA, 144 bytes, resto NOP; confere prologo
48E7E0B0 e a rotina do menu em 0x514A antes de gravar).  Acrescimo nosso que a
outra IA nao tem: TRAVA do laco do pool em 224 registros (PLOW corrompido nao
escreve fora de 0x701900..0x702000 - foi esse tipo de escrita fora que
escureceu a tela na V40).
Build: python3 tools/v41_build.py /tmp/chip_v41.bin
  104 bytes de codigo + 40 de NOP; CRC32 5D0ABC8B; md5 e6dc1f6131d70658ba73de9b36a6a1ca
  134 bytes != V39; 79 bytes != ROM da outra IA
VALIDACAO (mesmos cintos das outras ROMs, Boxer vs Boxer, 2P):
  FLICKER painel  : V41 0/140   (V39 0/140, chip_x 0/140, V40q 13/140)
  MED duracao pulo: V41 40/44/47/59  (V39 40/44/49..50/60, chip_x 40/44/47/60-61,
                      V40q 41/45/45/53 - a V40q e mais rapida, mas pisca)
  ESCURECIMENTO   : impossivel por construcao (V41 = V39: nenhuma tabela nossa
                    em RAM do jogo; so escreve em 0x701368+/0x701900+ objram)
  STRESS 4001 q.  : VIVO, maxstuck=0, fora=0 (HUD/HIT alternando, menu, socos)
  CAIXAS          : PLOW 84-88 desenhando, 57 snapshots ok
ENTREGA: delivery/v41_rom10_limpeza_curta/ssf2xjdi_training.10 (slot 10)
         sfxjd.03c CBD630E9 / sfxjd.04a F7CD4133 = nao precisam ser regravadas
PENDENTE DE CAUSA: o FLASH de 1 em 7 quadros do painel na linha V40 (13/140)
  nao veio de TSWEEP, nem do carimbo (NOST=1), nem da guarda de assinatura
  (redraw 8->64); a causa provavel restante e a emissao do fundo do painel com
  MIR=0 (um banco so): o quadro em que redesenha mostra o outro banco vazio.

=============================================================================
PARTE 22 - V42: A REGRA QUE MATA A CLASSE INTEIRA DO BUG (e a resposta da
pergunta "por que so a parte acrescentada pisca")
=============================================================================
RESPOSTA EM LINHAS DE CODIGO (tools/v21_hud_stun.inc):
 * Texto, numeros, "GRAVANDO/TOCANDO": vao por `jsr emit_char` (linhas 343,
   496..502) = ESCRITOR NATIVO DO JOGO, que grava nos DOIS bancos de object
   RAM, todo quadro.  Por isso nunca piscaram, da primeira versao do HUD ate
   hoje.
 * O que NOS desenhamos sai de dois sitios proprios: `.gh_v21_solid` (linha
   606, pastilha da barra) e `gh_v28_painel` (linha 753).  O comentario do
   proprio gh_v28_painel (740..745) diz: "aqui entram as 11 pastilhas da
   FAIXA DE BAIXO (screen 24..376, y 72..87) e a ultima coluna do topo" - ou
   seja, EXATAMENTE o acrescento que o Massao pediu quando aumentamos a area
   do painel.  Na V40a eu tornei o espelho condicional (`.if GH_V40_MIR`,
   linhas 619/762/774/782) e escrevi no fonte "MIR=0 e o valor definitivo".
   Com MIR=0 aquelas 12 pastilhas so iam para o banco A; a CPS-2 apresenta os
   bancos alternadamente, entao no quadro em que o painel e reemitido o banco
   mostrado nao tem a tarja -> buraco de 1 quadro, periodico (~7-8 quadros).
   A area original nao piscava porque e emitida por outro caminho.
PROVA MEDIDA (cinto mame_v40_flick.lua, 140 quadros consecutivos, faixa
y66..94): V39 0/140 | ROM da outra IA 0/140 | V40q(MIR=0) 13/140 |
V40q(MIR=2) 0/140 | V41 0/140 | V42 0/140.
CORRECAO (regra, nao remendo): REMOVIDOS os `.if GH_V40_MIR` de
`.gh_v21_solid` e `gh_v28_painel` - o que e nosso vai SEMPRE para os dois
bancos.  MIR continua so para as CAIXAS (reemitidas todo quadro no rastro
novo, custo maior, banco unico nao deixa buraco).  Assim fica rapido E limpo.
V42 = linha V40 (sombra em 0xFF7C00, trim delta, pilha privada) + espelho
obrigatorio do painel.  Build: bash tools/v40_build.sh 0 /tmp/chip_v42.bin 1
0 0 0 -> CRC32 51D96FAA, md5 d255b326fb5a8d6b5bc8d0672e2b7548
VALIDACAO V42 (mesmos cintos das outras ROMs):
  FLASH painel      : 0/140  (V39 = 0, V40q = 13)
  MED pulo 00/10/01/11: 41 / 44 / 46 / 53   (V39 40/44/49/60, V41 40/44/47/59)
  ESCURECIMENTO     : PALCO min 121,6 em 2400 quadros (V40p afundou ate 79,7)
  STRESS 4001 quadros: VIVO, maxstuck=0, fora=0
  REPRO (transicoes de HUD/menu): resets=0, VIVO
  CAIXAS            : PLOW 82-88 desenhando, 57 fotos
ENTREGA: delivery/v42_rom10_painel_espelhado/ssf2xjdi_training.10 (slot 10);
ROM3 CBD630E9 / ROM4 F7CD4133 nao mudam.
REESCRITA QUE O MASSAO PEDIU (proximo degrau, V43): o painel inteiro virar um
modulo so, com um unico escritor de registro (4 move.l, dois bancos, sem jsr),
bloco de registros FIXO no rabo da fila para o que e estatico (tarja, moldura,
divisorias, etiquetas) escrito UMA vez na transicao e nunca varrido, e so os
valores dinamicos (numeros, barras, ghost) reescritos por quadro.  Isso apaga
de vez a necessidade de GH_V40_SIG/PG, do contador de redesenho e do MIR no
painel - a classe de bug morre por construcao, nao por remendo.

## PARTE 24 (03/dez, 03h35) - V43: bloco ESTATICO implementado, medido e REJEITADO pelo motor

O que foi implementado (a reescrita que o Massao pediu):
- Rotinas `gh_v43_back` (10 pastilhas) e `gh_v43_labels` (53 etiquetas) no apendice de
  `tools/v21_hud_stun.inc`; sentinela `GH_V43_CLEAN` (byte, 0xFF7D10) e `GH_V43_PAL`
  (long, 0xFF7D14 = linha de paleta %a4 capturada na primeira passada).
- `gh_v28_painel` com teste de sentinela (quando o bloco ja esta postado, so `adda.l #96,%a1`).
- Invalidadores `clr.b GH_V43_CLEAN` em `gh_v37_trim_v37`, `gh_v37_menotail_v37`, `.v40f_zero`
  e nos gates MENU_OPEN / "fora da luta".
- Builder trocou os dois `.rept` do corpo por `bsr.w` + forro de nop. Tamanhos corretos:
  **60 e 371 nops** (bsr.w = 4, nop = 2). A assercao de hook pegou a primeira tentativa
  (61/372 = +4 bytes => hook viraria 0x382798). A rede de seguranca funcionou como projetada.

Medicao de tamanho (m68k-linux-gnu-as -m68000, nao chute): `lea rotulo,%a0` sai **PC-relativo
curto = 4 bytes** (41FA + disp16). Entao `.rept 10` ocupa 4+10*12 = **124** e `.rept 53`
4+53*14 = **746** (870 somando). Chip `/tmp/chip_v43.bin` CRC **5C10D0AB**, 4435 bytes
diferentes da V42, hook ainda 0x382794.

Sonda `reversal_impl/mame_v43_probe.lua` (tags pb_v43 / pb_v42):
- Mecanismo funcionou: CLEAN=1 estavel, PREV=113, PAL=0x1d; caiu para 0 no HUD off->on e
  voltou para 1 (invalidacao correta).
- MED melhorou: 00=40, 10=43, 01=46, 11=51 (V42 = 41/44/46/53). Flicker 0/140.
- **MAS o painel sumiu**: sobraram apenas numeros e barras; moldura, tarja e etiquetas
  desaparecem. Prova visual em `vid/v43_painel_p01_v42topo.png` e `vid/v43_painel_p06_v42topo.png`
  (V42 em cima, V43 embaixo).

CAUSA, MEDIDA (nao hipotese) com `reversal_impl/mame_v43_persist.lua`, que le a fila no FIM do quadro:
- V42 (regrava tudo todo quadro): rec621 banco A (0x701368) = **00000000**, banco B (0x709368)
  = **e0580058 / f2700109** -> e o banco B que esta na tela.
- V43 (para de regravar): **os dois bancos zerados** em n=60..300.
=> **O motor limpa a area da fila a cada quadro; conteudo nao persiste entre quadros.**
   "Nao escrever hoje" == "sumir da tela no proximo quadro". Bloco fixo postado uma vez unica
   = morte do painel, nao otimizacao. **Regra permanente:** todo pixel nosso e reemitido TODO
   quadro e vai aos DOIS bancos. Alavanca de performance que resta = **menos registros por
   quadro** (blocos nx=2/ny=2), nunca pular reemissao.

## PARTE 25 (03/dez, 03h40) - reversao provada + dois consertos no laboratorio

Reversao da V43 (feita e PROVADA byte a byte):
- Builder: patch 43 virou nota explicativa (sem `sub_once`); `tools/v37_boxes.inc` e
  `tools/v21_hud_stun.inc` sem nenhuma referencia a GH_V43 (grep = 0 nos dois).
- `bash tools/v40_build.sh 0 /tmp/chip_v43rev.bin 1 0 0 0` -> CRC32 **51D96FAA**,
  md5 **d255b326fb5a8d6b5bc8d0672e2b7548**, **0 bytes diferentes** de `/tmp/chip_v42.bin`.
  Entrega continua a V42: `delivery/v42_rom10_painel_espelhado/ssf2xjdi_training.10` (slot 10),
  ROM3 CBD630E9 / ROM4 F7CD4133 inalteradas.
- Acidente registrado: na reversao usei `t[:a] + nota + t[b:]` com **b < a** e dupliquei um
  trecho do `v21_hud_stun.inc` (1122 -> 1703 linhas, `gh_v28_painel:` aparecia 2x). Nao havia
  backup limpo porque o build sobrescreve `/tmp/v21_hud.keep.inc` a cada execucao. Consertei
  cortando o duplicado pelo marcador do bloco V28 e validei por CRC+md5. **Regra nova:** antes
  de experimento arriscado, copiar fontes para `/tmp/<nome>_v<versao>.inc` com nome de versao.

Conserto no cinto de stress (`reversal_impl/mame_v40_stress.lua:70/71`):
- MAME 0.264 / set ssf2xjr1d: **`'P1 Strong Punch'` NAO EXISTE.** Campos reais: IN0 =
  `P1 Button 1..3`, `P1 Up/Down/Left/Right`, `P2 Button 1..3`, `P2 Up/Down/Left/Right`;
  IN1 = `P1 Button 4..6`, `P2 Button 4..5`; IN2 = `1 Player Start`, `2 Players Start`,
  `Coin 1`, `Coin 2`, `Service 1`, `P2 Button 6`. Strong Punch = `P1 Button 3`, HK = `P1 Button 6`.
  Com o nome errado o script dava erro no input e **o golpe nunca era apertado** - ou seja, o
  "stress com soco" das versoes anteriores nao socava. Trocado para `P1 Button 3`.
- `n>=4000` exige `-seconds_to_run >= 150`: a luta abre no frame ~3457, entao
  3457+4000 frames ~= 124 s de emulacao (mais boot). Com 120 s o log parava em n=3360.
- **Stress da ENTREGA com soco de verdade** (`qa/v37/st_v42full.log`, chip = /tmp/chip_v43rev.bin
  = V42): `FIM n=4000 maxstuck=0 fora=0 timeovers=7 estado=000a` -> **VIVO**, zero resets,
  zero travamentos, 7 TIME OVERs forcados (transicoes de round/vidas) sem quebrar o HUD.

---

## PARTE 26 (03/12, 04h40) — V44: o flicker do MENU era banco de objetos, e acabou

**Regra confirmada pela terceira vez:** tudo que a gente desenha vai nos DOIS bancos, todo
quadro. O painel (V42) e as caixas (MIR=1) já iam; o fundo/moldura do menu iam em um só —
por isso só o menu flickava. Ver `V44_NOTAS.md` para os medidores e `CHANGELOG.md ## V44`
para a tabela antes/depois.

Números da entrega: ROM10 **248E997A** / md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`,
+68 bytes de payload, hook seguem 0x382794, MED **41/45/46/54** igual ao controle V42
medido na mesma hora, stress VIVO (fora=0), repro resets=0, caixas PLOW 82-88,
painel flick 0/140, ghost identico a V42, menu parado 0/140 e menu em luta 0/140
(topo/rodape/cabecalho).

O que NOVA entrada de bancada vale ouro e nao deve se perder:
- `tools/v40_build.sh` **nao falha** se o python falhar (pipe com `| tail`). Sempre conferir
  `grep -c "Error|Traceback"` no log da build antes de acreditar em qualquer CRC.
- `tools/v44_menu_ok2.py` e `tools/v44_shift.py` + `tools/v44_corr.py` sao as reguas do menu.
  Em combate a aba TROCA sozinha (os cintos apertam botao), entao regua com N fixo mente:
  80 registros = N4 (DUMMY/MISC), 91 = N5 (TREINO).
- `addi.l #0x8000,%a3` nao existe no 68000; use `adda.l`.
- Dump de campos de input em `reversal_impl/qa/v37/ports.txt` (B6 do P2 esta em IN2!).
- Sondas: `GH_V44_*` em 0xff7d10/11/12/14 (area livre medida) com `tools/v44_probe2.py`;
  o chip delas esta em /tmp/chip_v44probe2.bin (CRC 84DD9123) e NAO e entrega.
- Fontes limpos desta versao: `/tmp/v21_hud_v44fix.inc` (com o WREC2M, sem sondas) e
  `/tmp/v21_hud_v42.inc` (V42) e `/tmp/v21_hud_v44probe.inc` (com sondas da rodada 1).

Pendencia que ficou registrada (nao mexi): abrir o menu zera `GH_V37_HIT_ON`
(`tools/v37_boxes.inc:415`), entao caixas + menu aberto nao convivem. Igual desde a V42.
