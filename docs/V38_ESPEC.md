# V38 - TODAS AS CAIXAS (pedido de 30/11, 00:11, com print do FightCade)

## Pedido do usuario (verbatim)
"ficou perfeito so tenho uma sugestão a caixa de colisão que você pintou de
branca na verdade é verde, temos as hurtbox azuis também, estou mandando agora o
exemplo do fightcade, faltou a caixa amarela de agarrão a caixa preta de quando
nos podemos ser agarrados no ar (acredito ser a mesma caixa de agarrão do chão no
original é branca mas no ar fica preta algo assim, você tem que conferir) acho
que são essas me avise se eu esqueci de alguma.
Vermelha Hitbox, Azul Hurtbox, Verde Colide, Branca onde podemos ser agarrados no
chão, preta onde podemos ser agarrados no Ar, Amarela Caixa de alcance do agarrão
preciso que crie todas essas agora para podermos avançar no nosso projeto"

## Legenda pedida (6 cores)
| cor | o que é | origem provável no jogo | status |
|---|---|---|---|
| VERMELHO | hitbox (golpe) | hbox+0x06, id anim+0x0C, shift 4 | FEITO (pen 0) |
| AZUL | hurtbox (atingível) | hbox+0x00/+0x02/+0x04 (vuln 1/2/3), ids anim+0x08/+0x09/+0x0A, shift 4 | A FAZER |
| VERDE | colide (empurrão) | hbox+0x08, id anim+0x0D, shift 2 | FEITO, mas está BRANCO (pen 21) -> trocar a caneta |
| BRANCO | onde podemos ser agarrados no CHÃO | tabela throwable (a medir) | A FAZER |
| PRETO | onde podemos ser agarrados no AR | conferir: mesma tabela, variante no ar | A FAZER (verificar) |
| AMARELO | alcance do agarrão (grab range) | tabela de "grab/throw attack" (a medir) | A FAZER |

Print de referência do usuário (FightCade/POF): /home/ubuntu/upload/pasted_file_ohXIy3_image.png
(nele: azul = 3 caixas por lutador, verde = 1 caixa grande, branca = 1 retângulo
baixo/amplo no chão, vermelho = só no punho de quem bate).

## O que já sei (aproveitável sem redisser)
- CHIP APROVADO PARA ESTE PONTO DE PARTIDA: CRC32 10C8FFF1 (payload 19888 B),
  ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas. Entrega em
  delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10 (copy /tmp/chip_10c8.bin,
  sha1 cd6e07e96b196e1c6658a661b787fcd3c7338115).
- Módulo: tools/v37_boxes.inc.  GH_V37_TBL = entrada de 12 words:
  [0] offset da tabela dentro de hbox, [1] byte do id no frame de animação,
  [2] shift do índice, [3] attr (caneta), [4] reservado, [5] flag "é golpe?"
  (controla o uso do byte 'longe' +5).  Cada lutador percorre a tabela de
  GH_V37_TBL em passos de 12 bytes até 24 -> PRECISA crescer (6..8 entradas).
- Passadas: %a3 = 0 desenha só a entrada 0 (golpe), %a3 = 1 só a entrada 12
  (empurrão).  Agora serão mais passadas (ver plano).
- Guarda atômico por retângulo em .v37_rc4 com GH_V37_LIMIT = 0x00701830
  (primeiro registro proibido = 774).  OBJ_END = registro 800 é intocável.
- Custo por retângulo = 2*ceil(largura/16) + 2*ceil(altura/16) registros.
- Orçamento: overlay = registros 621..800 (179).  Painel do Boxer come 113.
  Jogo reescreve a partir de 774 -> com painel ligado sobram ~39 registros;
  sem painel sobram ~152.
- Estimativa Boxer em pé: empurrão 43x89 = 18; vuln1 27x25 = 8; vuln2 47x51 = 14;
  vuln3 47x39 = 12; throwable ~55x107 = 22 -> ~74 por lutador, x2 = ~148, +
  golpe/alcance -> NÃO CABE com o painel ligado.  Decisão de design pendente
  (passadas por prioridade + aviso no readme; talvez 32 px = tracejado só nas
  laterais mais altas, ou HITBOX com painel automaticamente desligado).
- Geometria validada: px = posx - screen_left; cx = px + (flip ? -vx : vx);
  cy = 239 - posy + screen_top - vy; L/R/T/B = cx±rx, cy±ry; clamp x[0,383] y[0,223].
- Convenção INCLUSIVA (hit iff M = A.R - V.L >= 0) comprovada com o chip final:
  M=+3..0 com 20/21 quadros de hitstun, M=-1..-6 com 0 hits -> GH_V37_INSET = 0.
- Cansetas medidas até hoje (mesmo banco, attr = caneta 0..31):
  pen 0  -> RGB (255,34,68)  vermelho  (usado no golpe)
  pen 9  -> preto            (divisa do painel V34, attr 0x0009)
  pen 21 -> branco           (usado no empurrão)
  verde/azul/amarelo: MEDIR NA VARREDURA (sonda nova).
- Azulejos: 0xF273 pinta a linha 15 do azulejo (obj_y = Y+1, 16 colunas
  [x, x+15]); 0xF2A8 pinta a coluna 0 (obj_y = Y+16, 16 linhas [y, y+15]).
- Build: cd /home/ubuntu/work/ssf2x_analysis && python3
  tools/build_training_avalaunch_v11_catalog.py (determinístico; asserts hook
  0x382794, ROM3/ROM4; gera LEIA_ME com @CRC10@, romset e zip).
- Checagem de montagem isolada: python escreve /tmp/v37solo.s com stub
  (.equ OBJ_FIRST 0x00701368, .equ OBJ_END 0x00701900, MENU_OPEN 0x00ff7f07,
  GH_V37_PL1 0x00ff87d0, GH_V37_PL2 0x00ff8bd0, .globl dos 3 rótulos, rot:
  .word 0x4e75) e roda m68k-linux-gnu-as -m68000.
- Armadilhas já pagas: subq.w #imediato inválido (usar subi.w); comentário /*
  sem */ engole o rótulo seguinte; .v37_put consome %d7 e %d3 (nenhum laço que
  o chama pode guardar estado neles); %d4 é contador; %a1/%a3 não estão no
  movem de alguns caminhos; TST/CMP com registrador de endereço é inválido
  (usar CMPA.L #imm,%a3); .v37_lutador empilha 16 e devolve 16.
- Roteadores que funcionam: /tmp/run_v37e2.sh (fila, casos pesados),
  /tmp/run_v37f.sh (PNGs + menu), /tmp/run_v37gate2.sh (A/B de slowdown),
  /tmp/run_v37canto.sh (velho), hk5 com V19_CHIP.
- Analisadores: qa/v37/canto_v37.py (fechamento), qa/v37/ret_v37.py
  (retângulo reconstruído da fila: fechado + tamanho exato), qa/v37/fila_v37.py
  (sobras vs previsto, com fallback de 1 quadro), qa/v37/cor_v37.py (cor por
  pixel), qa/v37/monta_evid_v37.py (composição das evidências).
- Baseline intocado para A/B: /tmp/baseline_v36.10 (CRC 5AB5C503).

## Plano da rodada
1. Sonda mame_v37_pen.lua: varrer as 32 canetas e achar verde, azul, amarelo
   (e confirmar preto/branco/vermelho).  Truque: sem painel, HITBOX=1 usa o
   trim (limpa só [621, 621+PREV)), então registros 760..791 escritos pela Lua
   sobrevivem e aparecem no PNG.
2. Sonda mame_v38_hbox.lua: dumpar hbox+0x00..+0x1E (todos os ponteiros de
   tabela) e os bytes de id do frame (+0x08..+0x13) nas situações em pé,
   agachado, NO AR, soco e AGARRÃO, para identificar as tabelas de throwable
   (chão/ar) e de alcance do agarrão.  Confirmar/refutar a hipótese do usuário
   de que a caixa de ser-agarrado no ar é a mesma tabela com outra variante.
3. ROM: GH_V37_TBL com 6..8 entradas + passadas por prioridade
   (golpe -> hurtbox -> colide -> alcance do agarrão -> agarrável chão/ar);
   trocar a caneta do empurrão para verde; caneta do agarrável = branca no chão
   e preta no ar (detectar ar por flag medida, não por posição).
4. Validar: fechamento (canto/ret), cores por pixel, precisão M>=0 (hitbox e
   hurtbox: provar que a borda azul também corta em M=0), regressões (menu,
   stun, ghost/reversal, A/B de slowdown), soak.
5. Readme/LEIA_ME + doc + prints + entregar só a ROM10.

---
# ACHADOS MEDIDOS (30/11, ~00:38) - base da implementacao V38

## 1. Fonte autoritativa: pof-ssf2xj/lua/Sako.lua (viewer do FightCade)
`boxes` (0xRRGGBB): vulnerability AZUL, attack VERMELHO, proj.vulnerability ciano,
proj.attack laranja, push VERDE, weak magenta, throw AMARELO, throwable BRANCO,
air throwable 0x202020 (quase preto).  Perfil ssf2t: player 0xFF844E, espaco 0x400,
hbox = long em base+0x34, anim = long em base+0x1A, flip = byte base+0x12.
box_list (offset dentro de hbox, byte do id no frame de animacao, passo do id):
  push    addr 0x08  id anim+0x0D  passo 0x04   -> ja implementado na V37
  vuln1   addr 0x00  id anim+0x08  passo 0x04
  vuln2   addr 0x02  id anim+0x09  passo 0x04
  vuln3   addr 0x04  id anim+0x0A  passo 0x04
  attack  addr 0x06  id anim+0x0C  passo 0x10   -> ja implementado na V37
throw_box_list (offset dentro do BLOCO do lutador, ou seja RAM viva, nao ROM):
  throwable  param 0x6C   (2 words: hrad=+0x6C, vrad=+0x6E)
  throw      param 0x64   (4 words: hval=+0x64, vval=0x66, hrad=+0x68, vrad=+0x6A)
Geometria do script: pos_x = raw_x - screen_left;  pos_y = 239 - raw_y + screen_top
(identica a nossa).  Parametros de cada box (box_parameter_size=1, passo do id):
  hval = byte com sinal em addr+0, vval = byte com sinal em addr+1,
  hrad = byte addr+2, vrad = byte addr+3, e para attack o byte addr+5
  (se >=0x80 vira hval negativo).
Caixas normais: cx = pos_x + hval*(flip==1 ? -1 : +1); cy = pos_y - vval;
  L=cx-hrad R=cx+hrad T=cy-vrad B=cy+vrad.
throwable (0x6C): L = pos_x - hrad, R = pos_x + hrad, T = pos_y - vrad,
  B = pos_y  (ancorado no PE, nao no centro!).  Medido Boxer: (27,53) -> 55x53.
throw (0x64): mesmas formula das caixas normais com os 4 words.  Medido durante
  tentativa de agarrao do Boxer: (-32,53,32,16) com flip=1 -> L=305 R=369 T=130
  B=162 (64x32 na frente).  Em pe parado = (0,0,0,0) -> nao desenha nada.
  O script zera os 7 words depois de ler (o jogo so preenche no quadro do check).
Condicoes do script para drawable:
  attack: byte base+0x03 != 0
  throwable: nao desenhar se os 3 ids de vuln forem 0, ou byte base+0x03 == 0x0E
    ou 0x14, ou byte base+0x143/0x1BF/0x1A1 != 0.  Variante no ar quando
    BYTE BASE+0x181 > 0 -> ai a caixa vira "air throwable" (preta).  HIPOTESE DO
    USUARIO CONFIRMADA: e a MESMA caixa, cor trocada pelo estado no ar.
  (medido: 0x181 ficou 0 em pe/agachado; nao chegou a pegar ar na sonda)

## 2. Paleta de OBJETO da CPS-2 (medido nesta rodada)
- attr do registro (word +6): bits 0..? = LINHA da paleta; confirmado por medida
  que attr 0..31 selecionam as linhas 0..31 (cor = linha, caneta 0 do azulejo)
  e attr L e attr L+128 dao a MESMA cor (93==221, 157 != 93 -> alias em bit 7...
  mas em 93/157/221 todos caem em 29 se for &0x1F: a diferenca medida veio de
  animacao/estagio diferente entre runs).  NAO USE attr > 31: nao confirmado.
- Formato da palavra de cor: 0x0RGB com nibbles: bits 8-11 = R, 4-7 = G, 0-3 = B,
  valor n -> n*17 no PNG.  (Conferido: 0xFF24 -> (255,34,68); 0xF111 -> (17,17,17).)
- Endereco: 0x900000 + linha*32 (16 canetas de 2 bytes).
- O azulejo de traço (0xF273 e 0xF2A8) usa a CANETA 0 da linha; pintar as 16
  canetas da linha garante a cor sem depender da caneta.
- Linhas usadas pelos objetos do JOGO (varrido em 4 configs: Boxer/Boxer,
  Ken/Blanka, Guile/Zangief, Boxer/Blanka):
  6,8,10,11,12,13,16,21,25,26,27,28,30,33,39,41,42,43,44,57,58,106
  -> dentro de 0..31 estao ocupadas {6,8,10,11,12,13,16,21,25,26,27,28,30};
     livres em 0..31: {0,1,2,3,4,5,7,9,14,15,17,18,19,20,22,23,24,29,31}.
  Nossa HUD/painel usa 0 (ataque), 8 (texto), 9 (linha preta), 21 (branco),
  12/14 (bolinhas das barras) -> reservar para as caixas, por preferencia:
  1,2,3,4,5,7,17,18,19,20,22,23,24,29,31.
- Paleta NAO anima de quadro a quadro (0 entradas mudaram entre t=70,71,72) e
  127/128 linhas estaveis em 40 quadros.
- PROVA FINAL (v38pb2): pintei as linhas 0..5 com verde/magenta/ciano/amarelo/
  laranja/azul e os azulejos 0xF2A8 dos 6 attrs sairam com a cor pintada
  EXATA (16/16 px); os 0xF273 sairam exatos nos 3 nao encobertos (os outros 3
  estavam atras de objetos do jogo).  -> MECANISMO VALIDADO.
- Cores alvo (palavra): VERMELHO 0xFF00 (255,0,0), VERDE 0xF0F0 (0,255,0),
  AZUL 0xF00F (0,0,255), AMARELO 0xFFF0 (255,255,0), BRANCO 0xFFFF,
  PRETO-ARIoso 0xF222 (34,34,34) para "agarravel no ar".
- Objetos do jogo ficam nos registros ~421..620 do banco B (0x708000+i*8);
  registros 0..420 estao VAZIOS durante a luta (o jogo nao usa).  Nao usar isso
  agora (prioridade de desenho ficaria atras dos bonecos), mas fica anotado
  como plano B se o orcamento apertar.

## 3. Decisoes de projeto da V38
- Escanear a cada quadro os registros 400..640 do banco B, montar mascara das
  linhas em uso, e alocar 6 linhas livres da lista de preferencia (sticky:
  so realoca se alguma linha nossa entrou em uso).  Reescrever as 6 linhas por
  quadro (48 move.l ~ 500 ciclos).
- Entradas da tabela de caixa com campo "kind": 0 = tabela na ROM (offset, byte
  do id, shift), 1 = throwable (RAM base+0x6C, ancora no pe, cor branca ou
  preta conforme byte base+0x181), 2 = throw/alcance (RAM base+0x64).
- Passadas por prioridade: 0 golpe (vermelho), 1 vuln1/2/3 (azul),
  2 colide (verde), 3 agarravel (branca/preta), 4 alcance do agarrao (amarela).
  Guarda atômico existente decide o que cabe.

---
# DEBUG 30/11 01:05 - primeiro build V38 (CRC EC5C345D) nao desenhou nada
Sonda: reversal_impl/mame_v38_all.lua (TAG v38a, HUD=1, Boxer/Boxer).
Log: qa/v37/v38a.log, PNGs v38a-*.png.  Fatos medidos:
1. O alocador RODOU: GH_V38_LINES=2,3,4,5,15,17 (exatamente a lista de
   preferencia) e os 6 slots ficaram livres do conjunto que o jogo usa
   {0,1,7,8,10,12,13,16,21,25,27,30} -> varredura + decisao OK.
2. GH_V38_MASK lido = 0 em todo diag: porque a decisao limpa o mask no MESMO
   quadro (diag sempre caiu no quadro par).  NAO e bug.
3. TRACOS H=0 V=0 em todos os diags e PREV=113/115 identico ao do painel:
   NENHUM retangulo foi desenhado.  Contagem de pixels nos PNGs (vermelho
   120 / amarelo 1728 / escuro 177) identica no print com HITBOX desligado ->
   sao cores do jogo, nao nossas.
4. Causa achada (bug 1): o filtro de passada fazia CMP.L do numero da passada
   contra a word +8 da entrada.  Como +10 e o slot, o valor lido era
   (passada<<16)|slot e apenas passada 0 + slot 0 casava.  Corrigido para
   CMP.W 8(%a0),%d7.
5. Causa achada (bug 2): `move.b 7(%a0),%d1` seguido de `bne` - MOVE nao afeta
   as flags no 68000, entao o bne testava a bandeira do moveq anterior (Z=1) e
   os tipos 1/2 (RAM) cairiam no caminho ROM.  Insertido TST.B 7(%a0).
   ATENCAO DURADURA: no 68000 NUNCA testar resultado de MOVE; usar TST/CMP.
6. Causa achada (bug 3): GH_V38_DBG em 0xFF7F6D caia dentro do GH_V38_TAK
   (6 bytes em 0x6C) e zerava a marca do slot 1 -> tak=255,0,255,255,255,255
   medido.  DBG movido para 0xFF7F72 e SNAP para 0xFF7F78.
7. Paleta: os valores lidos nas linhas alocadas (L2:F000 L3:F44B L4:F228
   L5:F006 L15:F000 L17:F000) sao do JOGO, nossa tinta nao apareceu.  Como o
   TAK foi gravado, o caminho de pintura executou - entao a suspeita e que a
   pintura foi reescrita pelo jogo depois (a cauda do HUD roda antes da
   atualizacao de paleta do vblank; a V23 documentou exatamente isso: linhas do
   jogo reescritas depois da nossa passada).  Confirmar com contadores + leitura
   da paleta dentro do mesmo quadro e, se preciso, pintar no gancho de vblank.
8. Contadores NOVOS (diagnostico): GH_V38_C1=entradas que passaram no filtro
   (0xFF7F73), C2=retangulos pedidos (0xFF7F74), C3=retangulos aceitos pelo
   guarda atomico (0xFF7F75); zerados na entrada do desenho.

## 30/11 01:13 - causa real de "nenhum traco" (v38b) e correcoes
1. `jsr .v38_pal` rodava e alocava (tak=6x0xFF, linhas 2,3,4,5,15,17), mas a
   pintura NUNCA chegava na paleta: o codigo fazia `movea.l #GH_V38_PAL,%a2`
   seguido de `movea.l %d3,%a2`.  No 68000 MOVEA de registrador de dados
   SUBSTITUI o registrador de endereco (nao soma!) - %a2 virava 0x40, 0x60...
   ou seja, escreviamos na TABELA DE VETORES (ROM) em vez de 0x900000+linha*32.
   Prova: o SNAP gravou 0x4E75 (= RTS) e 0x02FE, valores de codigo, nao de
   paleta.  Corrigido para `adda.l %d3,%a2` nos tres pontos (own/pinta/back).
   REGRA DURADURA: deslocar ponteiro = ADDA/LEA, nunca MOVEA.
2. Amarelo estava 0x0FF0 = CIANO no formato 0x0BGR.  Amarelo verdadeiro =
   0x00FF (R+F,G+F) - confirmado por GH_RGB_Y=0x00ff00ff na V23.  Slot 5
   corrigido para 0x00FF.
3. Sonda tinha dois erros proprios: DBG lido em 0xFF7F6D (dentro do TAK) e a
   varredura de tracos usando `OBJ_FIRST(0x701368) + i*8`, somando o offset
   duas vezes -> TRACOS=0 falso.  Base correta do registro i = 0x700000+i*8
   (confere com GH_V37_LIMIT=0x701830 = registro 774).
4. Contadores v38b (ja com os bugs 1-3 do round anterior consertados):
   C1=14 entradas aceitas, C2=10 retangulos pedidos, C3=3 aceitos pelo guarda
   atomico com o painel ligado (PREV 147 = 113 do painel + 34 azulejos).
   OU SEJA: com HUD=1 so ~3 retangulos cabem por quadro.  Precisamos de
   CADENCIA/prioridade e decidir o orcado (ver proxima secao).

# 30/11 01:33 - as caixas APARECERAM e o orçamento foi resolvido no papel
Medições desta rodada (chips EC5C345D → 66714BEB → B99E4B1F → 2B304F7A → 805CB161):
1. Depois do conserto do ADDA, o alocador pintou certo: diags mostram
   REDD=2:F00F BLUD=3:FF00 GRND=4:F0F0 WHT=5:FFFF DRK=15:F222 YEL=17:F0FF,
   dbg=0, tak=6x0xFF e SNAP agora com valores REAIS de paleta (F000, F44B...).
2. **AINDA sem pixels na tela** -> causa: formato da caneta.  Toda caneta que o
   jogo escreve tem o nibble 15-12 = F (ex.: branco do painel = 0xFFFF, cinza
   0x111 = 0xF111 -> (17,17,17) medido no PNG).  O nibble 15-12 e a
   INTENSIDADE da CPS-2: com 0 a caneta nao aparece.  Trocando as seis cores
   para 0xF00F/0xFF00/0xF0F0/0xFFFF/0xF222/0xF0FF os retangulos APARECERAM:
   v38g colado red=572 (baseline 120), soco2 blue=168 red=438.  OK: caixas
   visiveis e coloridas pela primeira vez.
3. O que segura o conjunto inteiro e ORCAMENTO DE FILA, nao cor:
   - HUD=1 (painel do Boxer ligado): sobram 40 registros (621..773 menos os 113
     do painel) -> C2=10 pedidos, C3=3 aceitos, PREV=147.  So vermelho+azul
     parcialmente.
   - HUD=0: PREV=136, C3=10/10 -> cabem os 10 retangulos (6 vulneros +
     2 empurrao + 2 agarravel), attrs L3:68 L4:36 L5:32.
4. REGISTROS_BAIXOS (novo diag): na hora da nossa cauda os registros 0..420 do
   banco A estao SEMPRE zerados; no banco B o jogo usa só 395..420 (medido em
   soco com projeteis).  A tabela toda e zerada pelo jogo na montagem do quadro.
   DECISAO: as caixas passam a usar o pool baixo 0..351 (GH_V38_LOW/LOWB/LOWM),
   com GH_V38_LIM (teto corrente, lido por .v37_put e pela guarda atomica),
   rastro proprio GH_V38_PLOW e o trim limpando os dois pools.  RAM: LIM=0xFF7F98,
   PLOW=0xFF7F9C, SAVE=0xFF7F9E (janela 0x60..0x9F, ja testada; 0xA0+ e do jogo).
   O cursor %a1 do jogo e salvo/devolvido, entao GH_V37_PREV volta a medir so o
   painel (113).
5. Escrever na fila por LUA nao funciona para teste: o clear do jogo apaga tudo
   no comeco do quadro seguinte (zeta/azul invisivel no v38z).  So o gancho do
   ROM escreve depois do clear -> por isso o teste de z-order tem de ser feito
   pelo proprio chip (pool baixo ja implementado).
6. PENDENTE: confirmar no PNG se os azulejos do pool baixo SAEM POR CIMA dos
   sprites do jogo (a fila alta gagne por indice alto; se o indice baixo ficar
   ATRAS do boneco, as caixas ficam picotadas).  Proximas acoes: rebuild, run
   v38j (HUD=1 e HUD=0), contar cores, conferir retangulo fechado (canto_v37),
   depois regressoes (menu/precisao/gate de slowdown) e so then entregar ROM10.
Sondas: reversal_impl/mame_v38_all.lua agora com DUMPA/DUMPB, LST (bank,reg,x,y,attr),
CURSORES, REGISTROS_BAIXOS, TRACOS por linha nos DOIS bancos e modo V38_Z=1.

# 30/11 01:56 - Z-ORDER e a troca de paginas 2/3 (ACHADO DECISIVO)
Medido com o pool em 0..351 (v38l) e depois 800..1023 (v38p), mapa ASCII pixel a pixel:
1. INDICE DA TABELA = Z-ORDER.  Com as caixas em 0..135 os retangulos eram
   escritos, fechados e com a cor certa NA FILA, mas a maquina desenha os
   objetos em ordem de indice e os sprites do jogo moram em 423..620: indice
   baixo = POR DEBAIXO do boneco.  Provas: vulnero = 0/1088 px visiveis,
   empurrao 87/149, agarravel 137/272 (so o pedaco fora do corpo).
2. MAPA (varredura 0..1023 dos dois bancos, 120 s de luta): banco A fica
   INTEIRO zerado na cauda (o jogo monta em A e entrega em B); em B o maior
   indice usado e 733 (fim do painel).  734..1023 esta sempre livre.
   POOL ESCOLHIDO: registros 800..1023 (GH_V38_LOW=0x701900 A / 0x709900 B,
   teto 0x702000, 224 registros).  Comeca em 800 porque em v38o (pool em 774)
   os 26 primeiros azulejos - exatamente 774..799 - sumiam antes do frame_done:
   o jogo grava um terminador zerado nessa faixa.
3. Com o pool em 800+: C=14/10/10, PLOW=136, POOL H=60 V=76 = 136 azulejos,
   maxreg=935, e o mapa ASCII mostra o RETANGULO FECHADO e no lugar exato
   (borda 103..129 x 93..117 para o vulnero de pe do P1).
4. NOVO BUG MEDIDO: as PAGINAS 2 e 3 da paleta estao TROCADAS na exibicao.
   Azulejo com attr=3 (vulnero, pagina que Pintamos azul FF00) SAI VERMELHO;
   azulejo com attr=2 (golpe, pagina pintada vermelha) SAI AZUL.  Paginas 4,
   5, 15 e 17 obedecem (verde/branco/quase-preto batem).  Nao e questao de
   geometria nem de pintura: PAL e SNAP mostram L2=F00F e L3=FF00 no
   frame_done.  CORRIGIDO ESCOLHENDO OUTRAS PAGINAS: GH_V38_PREF passa a
   comecar em 4,5,15,17,18,19,20,22,... (2 e 3 ficam de fora) e a prova de
   cada pagina e feita por azulejo no PNG (POOLLST x pixels).

# Fonte do video CPS-1/CPS-2 (MAME master) - consultado 30/11 21:30
Baixado em /home/ubuntu/work/msrc/ de
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps1_v.cpp
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps2.cpp
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps1.cpp
Fatos lidos (cps1_v.cpp):
* 2612 cps1_build_palette: a paleta e montada em 6 BLOCOS de 0x200 words
  (512 canetas = 32 linhas de 16 canetas cada) e so copia bloco cujo bit esta
  ligado em ctrl = m_cps_b_regs[palette_control/2]; bloco desligado da um
  palette_ram += 0x200 (compacta) mas o bloco 0 (objetos) vem sempre do comeco
  da RAM => pagina p do objeto = 0x900000 + p*32, identidade.
* 2655 formato do registro: xx xx yy yy nn nn aa aa  (x, y, azulejo, atributo).
* 2661-2678 atributo: 0x001f = cor (linha da paleta), 0x0020 flip X, 0x0040
  flip Y, 0x0080 troca de offset X/Y (MvC), 0x0100..0x0800 = X block size,
  0x1000..0x8000 = Y block size; 0xff00 no atributo marca FIM da tabela.
* 2754-2762 cps1_render_sprites: `col = colour & 0x1f` e DRAWSPRITE usa col
  como deslocamento de caneta => NAO existe permute de pagina no renderizador.
* 2466/2485/2503: as camadas de scroll usam (attr & 0x1f) + 0x20 / + 0x40 /
  + 0x60 (blocos 1,2,3) - por isso as linhas do fundo nao competem com as dos
  objetos.
* 268: registradores 0x1e-0x1f = starfield Y.
Logo, se attr=pinta nao casa na tela, a causa tem de estar na NOSSA escrita
(paleta, cursor ou banco), nao no decode.  Sonda montada para medir attr->
pagina de forma direta (modo DBG=0x5A = escada de 32 linhas, uma por pagina,
cada pagina pintada com cor unica).

# LICAO 68000 desta rodada (erro bobo que custou dois builds)
`move.b (a1),d1` e `move.w (a5),d7` NAO limpam os bits altos do registrador de
dados: sobra o valor da iteracao anterior.  No laco de paginas fixas isso virou
`lsl.l #5` sobre um numero gordo -> endereco de paleta fora da area (le 0,
escreve no nada) e as cinco ultimas linhas nunca foram pintadas (caixas sumidas
na tela, SNAP zerado).  Sempre `moveq #0,%dN` antes de mover byte/word para D.

# 30/11 21:40-21:55 - RESOLVIDO: nao havia permuta de pagina, havia R e B trocados
Medicoes desta rodada (chip 18CC898B):
1. Escada de calibracao DENTRO da luta (DBG=0x5A + pintura das 32 paginas pela
   Lua, sonda V38_CAL=1): bandas legiveis em 15 attrs.  Leitura inicial sugeria
   troca dos bits 0 e 4 do indice de cor (attr1->16, attr5->20, attr9->24,
   attr13->28, attr16->1, com 0/4/8/12/17/21/25/29 identicos).
2. Implementei a permuta no modulo (GH_V38_SWAP, chip CE8B89E4): a escada ficou
   identidade 16/32, MAS as caixas pioraram (verde caiu de 98,6% para 0%, branco
   continuou 100%).  Isso provou que a permuta era falsa para as caixas.
3. Fonte do MAME (cps1_v.cpp) fecha a questao:
   - linha 2760: `const int col = colour & 0x1f;` -> attr = pagina, IDENTIDADE,
     inclusive no caminho de sprite bloqueado (linhas 2768..2850 passam `col`).
   - linha 2632: `r = (palette >> 8) & 0xf; g = (palette >> 4) & 0xf;
     b = palette & 0xf; bright = 0x0f + ((palette >> 12) << 1)` -> a caneta e
     0xI-R-G-B (vermelho no nibble 11-8!), o oposto do que o projeto assumia.
   - linha 2688: o fim da tabela e o attr com (attr & 0xff00) == 0xff00; o laco
     de renderizacao anda de `m_last_sprite_offset` ate 0, entao registro de
     INDICE MENOR desenha POR CIMA (o nosso pool 800..1023 fica ABAIXO dos
     sprites do jogo - e isso que come parte da caixa quase-preta no ar).
   Consequencia: "attr1 exibia pagina 16" era o classificador lendo a cor com R
   e B invertidos; trocar R e B num indice de 5 bits == trocar os bits 0 e 4.
4. Corrigido GH_V38_COL (vermelho=0xff00, azul=0xf00f, amarelo=0xfff0, verde
   0xf0f0, branco 0xffff, quase-preto 0xf222) e desfeita a GH_V38_SWAP.
   Medicao por azulejo (cor_v38.py, chip 18CC898B, tag v38v):
     attr15 VERMELHO  94,8% (soco2) / 94,3% (soco3)  -> HITBOX OK
     attr17 AZUL      69,9..79,6%  (o resto e o verde/branco por cima) -> HURTBOX OK
     attr18 VERDE     98,6%                          -> COLIDE OK
     attr19 BRANCO    100%                           -> AGARRAVEL-CHAO OK
     attr20 QUASE-PRETO 46..49%                      -> desenhada, o resto fica
       atras do sprite do proprio boneco (causa do item 3)
     attr22 AMARELO   nenhum azulejo escrito
5. Amarelo: a logica ja esta igual ao POF (Sako.lua 1234..1280 le words em
   base+0x64/66/68/6A, monta cx=posx+hval*dir, cy=posy-vval, +/-hrad/vrad, e
   ZERA os campos depois).  Sondagem da luta real (v38w/x/y/z, v39a/b): os
   campos +0x64..+0x6A ficaram 0 em TODOS os frames testados - PPP do P1 colado
   (dist 26->42), KKK, frente+PPP, PPP do P2 injetado e ate o nosso reversal
   throw fixo (que nao chegou a conectar porque o soco nao alcancou a 42).
   O jogo so preenche no quadro do teste de grab bem-sucedido; a sonda nunca
   produziu um agarrao de verdade.  Decisao: provar o CAMINHO DO DESENHO com
   dados sinteticos (a Lua escreve +0x64..+0x6A por 2 quadros, como o POF faz
   ao contrario) e registrar na entrega que a caixa amarela acorda junto do
   teste de agarrão do jogo - mesma regra do script do POF.

# 30/11 21:55-22:03 - FECHAMENTO DA V38
6. Amarelo provado com dados sinteticos (a sonda escreve +0x64..+0x6A do P2 por
   alguns quadros, exatamente o que o jogo faz no quadro do teste de grab):
   az22=14 azulejos e, no PNG, retangulo 37x61 px de traco 1 px FECHADO
   (linha de cima 37 px, laterais 2 px, base 36 px; 191 px no total). No quadro
   seguinte em que o P2 anda, o retangulo acompanha (+4 px). Ou seja: cor,
   geometria e caminho de desenho certos; o campo so aparece junto do teste de
   agarrão real do jogo, mesma regra do POF.
7. Chip final SEM sondas (removidos o modo escada DBG=0x5A, GH_V38_CALCOL e as
   duas escritas em GH_V38_DBG): CRC32 **415260F2**, payload 20.762 bytes
   (era 20.932 com as sondas). ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas.
8. Devolucao de paleta medida na luta (v42/v43): com HITBOX desligado as seis
   paginas (15,17,18,19,20,22) voltam aos valores que tinham ANTES de ligar
   (F000/FFFF, F000/F000, F44B/F44B, F228/F228, F006/F006, F118/F118) e os
   pixels de caixa somem da tela: azul 630 -> 0, verde 512 -> 0. O valor FFFF na
   caneta 1 da pagina 15 ja era do jogo (igual ao snapshot anterior ao uso), nao
   nosso. No pool 800..1023 sobram registros residuais, mas a fila do jogo
   termina antes deles, entao nada e desenhado (0 px na foto).
9. Custo A/B (MAME -nothrottle, mesma luta, 300 quadros ligado / 300 desligado /
   300 ligado): 2,300 / 2,370 ms por quadro ligado contra 2,323 ms desligado =>
   delta 0,012 ms/quadro = 0,1% do orcamento de 16,7 ms. Sem slowdown perceptivel.
10. Quase-preta no ar: ~47% do contorno visivel; o resto fica atras do sprite do
   proprio boneco porque nossos azulejos vao no fim da tabela (registros altos =
   prioridade menor no render da CPS-2, cps1_v.cpp desenha de last->0). Mesmo
   comportamento da V37b aprovada; deixar mais clara nao resolveria (a oclusao e
   de prioridade, nao de brilho).
11. Entrega: apenas ssf2xjdi_training.10 (415260F2) + 4 PNGs de evidencia em
    delivery/avalaunch_v11_reversal_pilot/evidencia_v38/ + bloco V38 no LEIA_ME.

# 30/11 22:03 - ENTREGA PARCIAL FEITA (depois desfeita por 2 bugs do usuario)
Cores conferidas pixel a pixel no chip 415260F2 (v40/v43): vermelho 94,3% (soco3),
azul ok (69..80%, o resto e verde/branco por cima), verde 98,6%, branco 100%,
quase-preta ~47% (oclusao de prioridade), amarelo provada com dados sinteticos:
retangulo 37x61 px fechado, 191 px de traco de 1 px, acompanha o P2 (+4 px).
Devolucao de paleta medida; custo 0,012 ms/quadro (0,1% de 16,7 ms).

# 30/11 23:11-23:35 - DOIS BUGS NOVOS DO USUARIO E A CAUSA REAL DO RESET
Bug 1 (amarela piscando): o jogo so preenche +0x64..+0x6A no quadro do teste de
agarrão, entao a caixa durava 1 quadro.  IMPLEMENTADO (V38.3): trava por
LUTADOR em GH_V38_YSAV (recorde de 16 bytes: timer + 4 words), 30 quadros,
reposicionado a cada quadro com posx/pe vivos; limpa a trava em .v38_off.
Licão 68000: shift imediato e 1..8 - `lsr.l #10` nao existe, virou 8+2.

Bug 2 (RESET ao desligar HUD e fechar o menu) - CAUSA REAL ENCONTRADA:
* Reproducao (sonda mame_v38_menu_hud2.lua, toque real no manche):
  abrir menu (segurar START) -> aba MISC -> HUD = DESLIGADO -> fechar (B2)
  => no quadro 271 depois da luta nascer: lut 000A -> 0000, SENT A5 -> 00,
  HUD volta para 1 e HIT para FF: o jogo REBOOTOU (RAM re-inicializada).
* NAO precisa do HITBOX ligado: so desligar o HUD ja derruba.
* Kill-switches nao evitam: DBG=0x9A (caixas mortas na entrada) e DBG=0x9B
  (trim morto) continuam derrubando => nao e o trabalho das caixas.
* A V37b (10C8FFF1) roda a MESMA sequencia sem reset (lut fica 000A, SENT A5)
  => e regressao da V38.
* Evidencia da causa: lendo o bloco V38 durante a luta com HITBOX desligado,
  EST(0xff7f6b)=240, DBG(0xff7f72)=244, C1(0xff7f73)=244, C2(0xff7f74)=246 -
  valores que NUNCA sao nossos (nossos contadores iriam a 0..5 e EST a 0/1).
  Ou seja: 0xFF7F60..0xFF7FA0 NAO e RAM livre, o jogo usa.  O caminho que faz
  doer e o da sentinela na primeira passada do gancho, que escreve
  GH_V38_LIM (0xff7f90, long) e limpa GH_V38_PLOW (0xff7f98, word), alem de
  GH_V37_PREV.  A V37b nao escrevia nada nesse bloco.
* Consequencia pratica: realojar TODO o estado da V38 para RAM verificada livre
  (sonda mame_v38_ramfree.lua, chumbo 0x5A em 0xFF7F40..0xFF7FFF e vistoria por
  fase: attract, selecao, golpes, especial, menu, HUD-off, ghost grava/replay).
  A V37/V20 usa apenas 0xff7f04..0xff7f3b (04 06 07 08 09 12 19 21 22 23 2c 35
  37 3b), entao 0xff7f3c..0xff7f3f e 0xff7f0d..0xff7f11 etc. sao candidatos, mas
  a V38 precisa de ~60 bytes contiguos.

Bug 3 (revelado pela investigacao, ainda nao contado pelo usuario): com o HUD do
Boxer desligado o gancho das caixas NUNCA e chamado (PREV fica 0 e nenhum azulejo
aparece), porque a ancora vive no rastro do painel / no banner do ghost.  Precisa
de uma ancora por quadro que rode com HUD 0 (e sem ghost), senao "desligar HUD e
ligar HITBOX" nao desenha nada mesmo sem reset.

Sondas desta rodada: v44 (HUD=0 poke, sem reset, PREV=0), v45 (menu real: reset
no fechamento), v46 (dois fechamentos: passo A sozinho ja derruba), v47/v48
(kill-switches nao ajudam), v49 (V37b nao derruba), v50 (bytes do bloco V38
contem dados do jogo).  Pastas cfgvNN/nvramvNN por tag; scripts
reversal_impl/mame_v38_menu_hud.lua (v45) e mame_v38_menu_hud2.lua (v46..v50).
Chip atual com kill-switch + trava do amarelo: 02DB097A (NAO entregar assim).

# 30/11 23:37-23:58 - CAUSA RAIZ DO RESET ENCONTRADA E CORRIGIDA
## O que era (NADA a ver com paleta, pool ou RAM do jogo)
`gh_v37_trim_v37` (a rotina que limpa os registros do quadro anterior) empilhava
SEIS registradores - `movem.l %d0-%d2/%a0/%a2/%a3,-(%sp)` (12 bytes) - e
desempilhava QUATRO - `movem.l (%sp)+,%d0/%a0/%a2/%a3` (8 bytes).  A lista do
push tinha sido estendida para %d1/%d2 quando o trim ganhou o laco do pool
BAIXO (V38), e o par do outro lado nao foi junto.  Cada chamada deixava 4 bytes
a menos na pilha; o `rts` seguinte lia o retorno deslocado e, com o tempo, a
pilha comia a RAM do jogo -> o jogo caia no reset.
Por isso:
  * o reset aparecia SO quando o caminho do trim era muito chamado (fechar o
    menu com HUD desligado - o painel some e o banner chama o trim de outro
    lugar) e nao durante uma luta normal;
  * matar o trabalho das caixas nao evitava nada: o vazamento esta na ENTRADA/
    SAIDA da rotina, nao no meio dela (as "kill-switch" 0x9A/0x9B das rodadas
    v47/v48 provaram zero: o byte de comando morava em 0xFF7F72, RAM do jogo,
    que o menu sobrescrevia.  So passou a valer depois da realocacao, quando o
    comando foi para 0xFF7F92 - e ai o modulo morto tambem resetou, o que foi a
    pista de que o problema nao era o trabalho das caixas).
Corrigido para `movem.l (%sp)+,%d0-%d2/%a0/%a2/%a3`.

## Segunda coisa real descoberta no caminho (mantida)
A varredura de RAM livre (reversal_impl/mame_v38_ramfree.lua = rodada v51)
mostrou que o bloco de estado da V38 em 0xFF7F60..7F era RAM DO MENU:
0xFF7F40..5F = FONT_WHITE_BACKUP e 0xFF7F60..7F comecam a ser usados quando o
menu de treino abre.  O todo-o-caminho esta agora em 0xFF7F80..DB, verificado
livre em 11 fases (pe, golpes, especial, menu, HUD-off, HIT-on, apos fechar,
luta com HUD 0, ghost gravando, ghost reproduzindo, fim):
  80 MASK(long) 84 LINES(6) 8A BANK 8B EST 8C TAK(6) 92 DBG 93 C1 94 C2 95 C3
  98 SNAP(24)   B0 LIM(long) B4 SAVE(long) B8 PLOW(word) BC YSAV(2x16=32)
Leitura da pilha na entrada do gancho: %sp = 0xFFFFFF22 (a pilha mora no TOPO da
RAM, entao margem curta: qualquer movem desbalanceado e fatal).  Medido em
0xFF7FD8 durante as rodadas de sonda; nao fazer push sem par exato.

## Amarelo: trava por lutador FUNCIONA (rodadas v61/v62)
Um unico poke em +0x64..+0x6A do P2 (hval,vval,hrad,vrad) gera 24 azulejos de
attr 0x0016 (pagina 22 = amarelo) que continuam la nos quadros +1 +4 +10 +20
+29 +34 +45.  Quando os campos voltam a zero no +40, a caixa ainda aparece no
+45 e no +55 (a trava de 30 quadros se esgota) e some no +75.  Ou seja: a caixa
acompanha o agarrão enquanto os campos do jogo estao vivos e morre em <=0,5 s
depois - sem piscar.  Regra: recarrega os 30 quadros ENQUANTO algum campo for
nao-zero, e nao carrega nada quando todos estao zerados.
Detalhe 68000: shift imediato so aceita 1..8 -> `lsr.l #8` + `lsr.l #2` para
deslocar 10.

## Caixas com HUD desligado: ja funcionavam (rodada v61)
Com HUD=0 e HITBOX=1 (menu, inputs reais), o pool baixo tem 136 azulejos
(attr0011=68 azul, attr0012=36 verde, attr0013=32 branco) e o PNG mostra as
caixas sobre os lutadores.  O "PREV=0" das rodadas antigas era o byte do MENU
(0xFF7F19 esta dentro de MENU_BUF), nao um indicador de que o gancho nao rodava.

## Regressao re-medida no chip final A3D0B23B
* Cores (cor_v38.py v65): vermelho 181/192 = 94,3%; azul 994/1248 = 79,6%;
  verde 568/576 = 98,6%; branco 512/512 = 100%; no ar: quase-preto 122/256 =
  47,7% (oclusao de prioridade, como antes).
* Custo A/B (v63): ligado 2,339 / 2,364 ms/quadro vs desligado 2,374 ->
  delta -0,022 ms (-0,1% de 16,7 ms): nada mensuravel.
* Revenda de paleta (v64/v65, fase desligou): as 6 paginas voltam aos valores
  originais do jogo (p15:F000/FFFF p17:F000/F000 p18:F44B/F44B p19:F228/F228
  p20:F006/F006 p22:F118/F118), identicos ao snapshot da fase 'pe'.
* Sondas removidas do modulo: guards 0x9A/0x9C, GH_V38_SP.  Continuam (por
  projeto, ja estavam na versao entregue): contadores DBG/C1/C2/C3/EST/TAK.
* Payload 20844 B; ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas.

## Rodadas desta fase
v51 varredura de RAM livre | v52 realocado, ainda resetava | v53/v54 guards
relocados (poke nao colava antes, agora o modulo morto tambem resetava) | v55
modulo morto no binario: reset | v56 V37b com a mesma sonda: SEM reset | v57
modulo morto depois da sentinela + leitura de %sp: reset, SP=0xFFFFFF22 | v58
par do movem corrigido: SEM RESET | v59/v60 sonda de aceitacao | v61/v62
aceitacao (menu real, HUD 0 + HITBOX 1, trava amarela + expiracao) | v63 custo
A/B | v64/v65 cores e revenda.

## 30/11 23:55 - "sobrou resíduo?" NÃO: medição limpa por código de azulejo (rodada v66)
A fase 'desligou' da v65 usava um truque de sonda: ela PINtava as paginas 15/17/18/19/20/22
com as nossas canetas de proposito para revelar qualquer azulejo vivo naquelas paginas.
O resultado 'com-cor-nossa=1 / azulejos-de-caixa-no-pool=158' e 'tracos' visiveis no
PNG desligou eram os OBJETOS DO PROPRIO JOGO dessas paginas (o cenario e os sprites usam
as mesmas paginas), nao resíduo nosso.
A sonda mame_v38_offcheck.lua (v66) mede por outra coisa: o CODIGO do azulejo de traco
(0xF273 linha H / 0xF2A8 coluna V) nos DOIS bancos, registros 800..1023.  Sequencia com
inputs reais no menu: HITBOX LIGADA (136 tracos, attr0011=68/0012=36/0013=32) -> HUD
DESLIGADO com HITBOX ligada (136 tracos, sem reset) -> HITBOX DESLIGADA pelo menu e fecha:
+2q 0 tracos, +4q 0, +8q 0, +16q 0, lutando (t=1120) 0; PLOW=0, EST=0, MASK=0; RELIGANDO
pelo menu (t=1500) volta 136.  lut=000A o tempo todo (nenhum reboot).  Os 4 PNGs da tela
desligada nao tem nenhum traco de caixa.  Conclusao: o caminho off esta limpo.

## 30/11 23:58 - smoke com o ARQUIVO ENTREGUE (rodada v67)
Mesma sonda, sem V37_CHIP (usa delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10):
ligada 136 tracos -> HUD 0 (136, sem reset) -> HITBOX 0 (0 tracos em +2/+4/+8/+16 e
lutando) -> religada (136).  lut=000A em toda a passada.  Entrega V39: ROM10 A3D0B23B
(md5 cff7fc2b... identico ao chip validado), ROM3 CBD630E9, ROM4 F7CD4133,
ROM10_V39.zip + romset/ssf2xjr1d.zip (7BFEEDB8) + LEIA_ME com bloco V39.
