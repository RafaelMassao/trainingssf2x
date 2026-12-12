/* <<<V45TILES BEGIN (gerado por tools/gfx_atlas.py - nao editar a mao)>>> */
.ifndef V45_YEXT
/* V45 - azulejos ASSADOS nas EPROMs graficas (grupo C: 21m/23m/25m/27m). */
/* gerado por tools/gfx_atlas.py -- NAO editar a mao.                    */
/* malha/tracos copiados 1:1 de 0xF270/0xF271/0xF273/0xF2A8: mesma cor,  */
/* zero escrita de paleta.  caneta 15 = vazado, caneta 0 = traco (09).   */

        .equ    V45_YEXT,    0x2000   /* bit13 do y: vale o bit16 do code */
        .equ    V45_PEN,     0x09     /* linha de paleta do painel (09) */

/* segmento 0 de B: 12 tiles (192 px), cod. 0x1c0b4 */
        .equ    V45_B0_CODE, 0xc0b4
        .equ    V45_B0_ATTR, 0x0b09
        .equ    V45_B0_L1,   0xc0b40b09
        .equ    V45_B0_XW,   0xe070
        .equ    V45_B0_XB,   0xe0700000   /* long0 sem o y */
        .equ    V45_B0_NT,   12
/* segmento 1 de B: 6 tiles (96 px), cod. 0x1c094 */
        .equ    V45_B1_CODE, 0xc094
        .equ    V45_B1_ATTR, 0x0509
        .equ    V45_B1_L1,   0xc0940509
        .equ    V45_B1_XW,   0xe130
        .equ    V45_B1_XB,   0xe1300000   /* long0 sem o y */
        .equ    V45_B1_NT,   6
        .equ    V45_BTOT,   18      /* tiles da faixa inteira */
        .equ    V45_BSEG,   2      /* registros por faixa */

/* segmento 0 de H: 15 tiles (240 px), cod. 0x1c0d1 */
        .equ    V45_H0_CODE, 0xc0d1
        .equ    V45_H0_ATTR, 0x0e09
        .equ    V45_H0_L1,   0xc0d10e09
        .equ    V45_H0_XW,   0xe070
        .equ    V45_H0_XB,   0xe0700000   /* long0 sem o y */
        .equ    V45_H0_NT,   15
/* segmento 1 de H: 3 tiles (48 px), cod. 0x1c0c2 */
        .equ    V45_H1_CODE, 0xc0c2
        .equ    V45_H1_ATTR, 0x0209
        .equ    V45_H1_L1,   0xc0c20209
        .equ    V45_H1_XW,   0xe160
        .equ    V45_H1_XB,   0xe1600000   /* long0 sem o y */
        .equ    V45_H1_NT,   3
        .equ    V45_HTOT,   18      /* tiles da faixa inteira */
        .equ    V45_HSEG,   2      /* registros por faixa */

        .equ    V45_VCOL,    0xc120   /* traco vertical, stride 0x10 x6 */
        .equ    V45_VCOLN,   6
        .equ    V45_HNT,     15      /* teto de tiles numa faixa H */
        .equ    V45_V1,      0xc121
        .equ    V45_BLANK,   0xc122
        .equ    V45_MX0,     0x0070   /* obj x do corpo (screen 48) */
        .equ    V45_MY0,     0x0040   /* obj y da 1a fileira (screen 48) */
        .equ    V45_HLTOP,   0x0030   /* obj y do hairline de cima */
        .equ    V45_MRECMAX, 14      /* (2*5 fileiras) + 2 molduras */

/* V47 - rotulos do painel: 1 registro por string (digrafos de 2 letras). */
        .equ    V47_L0_CODE, 0xc06b   /* G.STRAIGHT: 5 azulejos = 80 px */
        .equ    V47_L0_NT,   5
        .equ    V47_L0_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L0_YB,   0x2040   /* obj y | V45_YEXT */
        .equ    V47_L0_L0,   0xe0662040   /* w0|w1 prontos */
        .equ    V47_L0_L1,   0xc06b0400   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L1_CODE, 0xdf08   /* G.UPPER: 4 azulejos = 64 px */
        .equ    V47_L1_NT,   4
        .equ    V47_L1_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L1_YB,   0x204c   /* obj y | V45_YEXT */
        .equ    V47_L1_L0,   0xe066204c   /* w0|w1 prontos */
        .equ    V47_L1_L1,   0xdf080300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L2_CODE, 0xc131   /* HEADBUTT: 4 azulejos = 64 px */
        .equ    V47_L2_NT,   4
        .equ    V47_L2_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L2_YB,   0x2058   /* obj y | V45_YEXT */
        .equ    V47_L2_L0,   0xe0662058   /* w0|w1 prontos */
        .equ    V47_L2_L1,   0xc1310300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L3_CODE, 0xc171   /* STRAIGHT: 4 azulejos = 64 px */
        .equ    V47_L3_NT,   4
        .equ    V47_L3_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L3_YB,   0x2040   /* obj y | V45_YEXT */
        .equ    V47_L3_L0,   0xe0ce2040   /* w0|w1 prontos */
        .equ    V47_L3_L1,   0xc1710300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L4_CODE, 0xc161   /* UPPER DASH: 5 azulejos = 80 px */
        .equ    V47_L4_NT,   5
        .equ    V47_L4_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L4_YB,   0x204c   /* obj y | V45_YEXT */
        .equ    V47_L4_L0,   0xe0ce204c   /* w0|w1 prontos */
        .equ    V47_L4_L1,   0xc1610400   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L5_CODE, 0xc141   /* SUPER: 3 azulejos = 48 px */
        .equ    V47_L5_NT,   3
        .equ    V47_L5_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L5_YB,   0x2058   /* obj y | V45_YEXT */
        .equ    V47_L5_L0,   0xe0ce2058   /* w0|w1 prontos */
        .equ    V47_L5_L1,   0xc1410200   /* code<<16 | nx=NT-1, linha 0 */

/* V47 - barras: V47_D<caneta> = cadeia de 6 azulejos de 2 bolinhas;
           V47_DH<caneta> = azulejo de 1 bolinha (rabo impar). */
        .equ    V47_D04,     0xc07a   /* cadeia de 6 pares */
        .equ    V47_DH04,    0xc123   /* bolinha na metade esquerda */
        .equ    V47_D06,     0xdef7   /* cadeia de 6 pares */
        .equ    V47_DH06,    0xc151   /* bolinha na metade esquerda */
        .equ    V47_D0A,     0xdf01   /* cadeia de 6 pares */
        .equ    V47_DH0A,    0xc152   /* bolinha na metade esquerda */
        .equ    V47_D0C,     0xc0a5   /* cadeia de 6 pares */
        .equ    V47_DH0C,    0xc153   /* bolinha na metade esquerda */
        .equ    V47_DCHAIN,  6
        .equ    V47_B0_CODE,  0xc07a   /* balde 0: caneta 4, linha 0x00 */
        .equ    V47_B0_HALF,  0xc123
        .equ    V47_B0_LINE,  0x00
        .equ    V47_B1_CODE,  0xdef7   /* balde 1: caneta 6, linha 0x0c */
        .equ    V47_B1_HALF,  0xc151
        .equ    V47_B1_LINE,  0x0c
        .equ    V47_B2_CODE,  0xdf01   /* balde 2: caneta 10, linha 0x0c */
        .equ    V47_B2_HALF,  0xc152
        .equ    V47_B2_LINE,  0x0c
        .equ    V47_B3_CODE,  0xdf01   /* balde 3: caneta 10, linha 0x0e */
        .equ    V47_B3_HALF,  0xc152
        .equ    V47_B3_LINE,  0x0e
        .equ    V47_B4_CODE,  0xdef7   /* balde 4: caneta 6, linha 0x0e */
        .equ    V47_B4_HALF,  0xc151
        .equ    V47_B4_LINE,  0x0e
        .equ    V47_B5_CODE,  0xc0a5   /* balde 5: caneta 12, linha 0x0c */
        .equ    V47_B5_HALF,  0xc153
        .equ    V47_B5_LINE,  0x0c

/* V51 - numeros de carga para a camada de scroll (SC2): 1 celula por valor. */
        .equ    V51_VALBASE, 0xc085   /* cadeia contigua: 2 4 6 8 10 12 */
        .equ    V51_VALN,    6
.endif
/* <<<V45TILES END>>> */
/* =====================================================================
   V37-LITE - VISUALIZADOR DE CAIXAS (empurrao + golpe)
   =====================================================================
   Re-escrito depois do rollback do sandbox em 29/11, com todo o conhecimento
   ja pago em reversal_impl/V37_ESPEC_E_CONHEIMENTO.md.  Cada regra abaixo
   existe porque um sintoma real foi medido; nada aqui e hipotese.

   O QUE FAZ
     Com HITBOX=LIGA desenha o contorno das caixas dos dois lutadores, de
     QUALQUER personagem, lendo as tabelas proprias do personagem em RAM
     (hbox = ponteiro no bloco do lutador).  Nao existe tabela fixa por
     personagem: o que vale para o Boxer vale para Guile, Dhalsim, etc.
     Versao enxuta (pedido 29/11): duas caixas por lutador -
       empurrao  - sempre existe
       golpe     - so existe quando ha hitbox ativa no frame
     Atingivel (azul) ficou fora desta rodada: sao 3 entradas a mais por
     lutador e a fila nao comporta painel + tudo.

   MODELO DE INTEGRACAO (o ponto importante)
     A rotina e chamada na cauda do HUD, ANTES do clear_overlay_tail (patch
     'v20-numeros-e-barras' do gerador).  Nesse ponto %a1 e o cursor da fila,
     ou seja, o primeiro registro livre depois do painel; o clear que vem
     logo depois zera a sobra ate OBJ_END.  Dai:
       - as caixas usam o SOBRAC da fila, sem estado nenhum;
       - nao precisa de marca d'agua, nem de saber onde o painel acaba, nem
         de apagar a sobra do quadro anterior (o clear faz isso);
       - desligada, nao escreve nada e nao mexe em %a1: identico a V35.
     Depois do clear, %a1 vale OBJ_END por construcao (a rotina caminha com
     %a1 ate o teto), por isso a chamada tem de entrar ANTES dele.
     Se um dia o painel crescer demais, o estouro e descartado em silencio
     pelo guarda de OBJ_END (a linha deixa de aparecer e nada mais).

   REGRAS DURAS (cada uma custou uma partida quebrada ou uma tela errada)
     1. OBJ_END (0x00701900) e o registro 800 = FIM DA TABELA DE OBJETOS DO
        JOGO.  Nunca escrever em ou acima dele e nunca mexer nesse teto: o
        limpa-overlay passaria a apagar RAM viva e mataria a luta.
     2. Nao usar 0xFF7F30..33 (FONT_NATIVE_MASK e LONG: o HUD regrava os 4
        bytes todo quadro).  Nao usar 0xFF7F3B como vizinho de variavel
        escrita em word (e a sentinela de inicializacao da ROM).
        0xFF7F19 (byte, par, dentro de MENU_BUF mas abaixo do texto do menu)
        guarda o rastro do quadro anterior - ver GH_V37_PREV: agora e
        FUNCIONAL, e o que permite ao caminho sem painel limpar so o que
        estava cheio em vez das 179 filas inteiras (correcao de slowdown).
        A area 0xFF7F40..5F NAO presta: e FONT_WHITE_BACKUP.
     3. .v37_lutador empilha 16 bytes e devolve 16.  Devolver a mais come a
        pilha a cada lutador e corrompe a luta (medido: "PONTEIRO FORA
        262/262").
     4. Os parametros da caixa ficam em (%a5).  Ler de (%a1) le o cursor da
        fila: retangulos degenerados e tinta espalhada.
     5. Cada clamp precisa do SEU tst/cmp.  Reaproveitar o flag do anterior
        zera a borda esquerda de todas as caixas (sintoma: linha correndo de
        x=0 ate o fim da tela - foi a "grade vermelha").
     6. Coluna vertical usa a coordenada CORRENTE em obj_y, nunca a final
        (sintoma: tracinhos pendurados embaixo do boneco).
     7. O byte 0 do bloco do lutador vale 00 em luta sadia: nao e flag de
        "objeto ativo" neste jogo e nao serve de portao.
     8. Num array de WORDS, campo de 1 byte fica no byte BAIXO: offset do id
        = 3(%a0) e shift = 5(%a0).  Ler o byte alto da 0 em todo frame e nao
        aparece caixa nenhuma.
     9. A tabela e lida POR REFERENCIA A hbox: o item [0] da entrada e o
        DESLOCAMENTO ONDE MORA O OFFSET da tabela (hbox+8 empurrao, hbox+6
        golpe); le-se a word ali e so depois se soma a hbox.  Pular essa
        indirection da retangulo em endereco de ROM (lixo).
    10. ATTR (word3): bits 0-4 = base de caneta, bit 5/6 = flip x/y, bit 7 =
        offset fix, bits 8-11 = nx de BLOCO, bits 12-15 = ny de BLOCO
        (cps2_render_sprites, conferido no codigo do MAME).  nx=4 = 64 px de
        azulejo por registro: foi ISSO que encheu a tela de vermelho na
        primeira tentativa.  Aqui o bloco e sempre 1x1 (16 px) e o traco sai
        tile por tile, passo 16, como no painel V34.
    11. %d4 e o contador de registros e ninguem mais o usa.  Na versao
        anterior o mesmo %d4 servia de cy/B e de limite de linha: a contagem
        saia furada.  Caixas usam %d0-%d3 e %d6; linhas usam %d6 como limite.
    12. 68000 nao aceita ori/andi/eor com immediato em (An), nem shift em
        registrador de endereco.  Toda operacao de bit em endereco passa por
        um registrador de dados (%d7 aqui).
   ===================================================================== */

        .equ    GH_V102_UNRL,   1           /* 1 = copia desenrolada x4         */
        .equ    GH_V37_HUDON,   0x00ff7f06  /* 0xff7f06: painel boxer ligado    */
        .equ    GH_V37_HIT_ON,  0x00ff7f37  /* 0 = desligado                 */
        .equ    GH_V37_SENT,    0x00ff7f3b  /* sentinela 0xA5 "ja iniciei"   */
/* V36 - rastro do QUADRO ANTERIOR: quantos registros da fila de overlay
   estavam ocupados quando este quadro acabou.  E o que permite ao caminho
   "sem painel do Boxer" limpar só o que estava cheio em vez das 179
   registros inteiras (o custo que virou slowdown).  Fica em 0xFF7F19:
   0xFF7F18 e o ultimo byte do bloco de opcoes e 0xFF7F1C..1F pertence ao
   menu de direcao, entao 19/1A/1B estao livres (conferido no mapa) e 19 e
   par.  A area 0xFF7F40..5F NAO presta: e FONT_WHITE_BACKUP. */
        .equ    GH_V37_PREV,    0x00ff7f19  /* byte: registros usados no ultimo quadro */
        .equ    GH_V37_PL1,     0x00ff844e
        .equ    GH_V37_PL2,     0x00ff884e
        .equ    GH_V37_ESQ,     0x00ff8ed4  /* screen_left  (word)           */
        .equ    GH_V37_TOP,     0x00ff8ed6  /* screen_top   (word)           */
        .equ    GH_V37_TH,      0xf273      /* traco: pinta a LINHA 15       */
        .equ    GH_V37_TV,      0xf2a8      /* traco: pinta a COLUNA 0       */
/* V46 - ARESTAS ASSADAS (0 = volta exatamente ao desenho da V37/V44).
   O azulejo ORIGINAL de traco (0xF273 / 0xF2A8) nao pode ser agrupado: nx/ny nao
   replica azulejo, ele CONSUME os codigos vizinhos, e os vizinhos do jogo sao
   outros desenhos -- foi a licao da V34 e a causa de GH_V40_BLK ter morrido em 1.
   No bolso assado (tools/gfx_atlas.py -> 21m/23m/25m/27m) os 15 codigos a partir de
   0x1C0D1 SAO tracos horizontais e os 6 codigos 0x1C120+0x10*k SAO tracos verticais,
   entao UMA borda de ate 240 px (horizontal) ou 96 px (vertical) custa UM registro.
   Medido com mame_v45_mrec.lua no quadro cheio (HUD+HITBOX, 2 lutadores):
   +128 registros por quadro para as caixas; alvo = ~1/4 disso.
   Custo pior caso de um retangulo: 2 bordas H (2+2) + 2 bordas V (3+3) = 14. */
        .if     GH_V40_MIR == 0           /* o caminho assado escreve num banco
                                             so, igual ao WREC da entrega; com
                                             MIR != 0 volta ao desenho velho */
        .equ    GH_V46_BAKED,   1
        .else
        .equ    GH_V46_BAKED,   0
        .endif
        .equ    GH_V46_COST,    14
/* V37c - TETO REAL das caixas (registro 774 = 0x00701830).  Medido com
   mame_v37_fila.lua no caso Boxer/Boxer com o painel LIGADO (v37c1): saimos do
   gancho com PREV=164, ou seja, escrevemos ate o registro 785, mas o ultimo
   azulejo de traco que CONTINUA na fila no fim do quadro e o 773 - os 11
   seguintes foram reescritos por outro desenhista do proprio jogo depois de
   nos.  Por isso a lateral do boneco distante parava no meio (V com 1 azulejo
   de 6): nao e o rabinho de 16 px, e corte por fora.  Com o painel DESLIGADO
   nada disso acontece (v37c2/v37c3: 0 cantos abertos), porque ali comecamos no
   registro 621 e terminamos antes dessa zona.
   Entao as caixas param no registro 773: o que nao couber INTEIRO nao e
   desenhado (guarda atomico de .v37_rect), entao nunca aparece meio retangulo.
   OBJ_END continua intocado: o limpa-sobra do jogo e o trim usam o teto de
   sempre; so o NOSSO limite de escrita encolheu. */
        .equ    GH_V37_LIMIT,   0x00701830  /* 1o registro FORBIDDEN = 774     */
/* V37b: quanto o traco recua POR DENTRO da borda que a tabela da.  0 = a
   caixa e INCLUSIVA (a tabela diz rx e o pixel cx+rx pertence a caixa), que e
   o que a sonda de precisao (mame_v37_prec.lua) tem de confirmar: ela varre a
   distancia em passos de 1 px e procura em que penetracao M o jogo comeca a
   registrar o acerto.  1 = exclusiva (acerto so a partir de M >= 1). */
        .equ    GH_V37_INSET,   0
/* =====================================================================
   V38 - SEIS CORES DE CAIXA (FightCade/POF): vermelho=golpe, azul=vulnero,
   verde=empurrao, branco=agarravel no chao, quase-preto=agarravel no ar,
   amarelo=alcance do agarrao.

   A cor de um azulejo de traco e a CANETA 0 da linha de paleta apontada pelo
   atributo.  A V37 fixava a linha na tabela (attr 0 = vermelho do jogo,
   attr 21 = branco do jogo) e por isso so tinha duas cores "de graca".  Na V38
   a linha e ESCOLHIDA EM TEMPO DE EXECUCAO e REPINTELADA por nos: a cor sai
   exata, nao depende do palco e nao cobre grafico do jogo.

   Como a linha e escolhida, o endereco da paleta e sempre base + linha*32
   (16 canetas de 2 bytes).  Nao importa se a maquina le 7, 8 ou 9 bits do
   atributo: para linhas 0..31 os tres interpretam igual.
   Formato da caneta (provado na V23, valores que sairam brancos/amarelos/
   cianos na placa): 0x0BGR em nibbles -> vermelho 0x000F, verde 0x00F0,
   azul 0x0F00, amarelo 0x00FF, branco 0x0FFF, "preto" 0x0222.
   Pintamos SO as canetas 0 e 1 (e o que os azulejos de traco usam) e
   guardamos o valor original: assim da para DEVOLVER a linha quando o
   HITBOX e desligado ou quando a linha passa a ser usada pelo jogo.

   Varredura: os objetos do JOGO moram nos registros 421..620 e 774..799 dos
   dois bancos (o nosso overlay fica em 621..773, entao nunca se olha).  Um
   banco por quadro (alternado) = ~226 leituras; a maquina de decisao roda no
   quadro em que o banco B fecha, ou seja, nenhuma linha e usada por duas
   partes sem que a gente veja em no maximo 2 quadros.
   ===================================================================== */
        .equ    GH_V38_PAL,     0x00900000  /* base da paleta (16 canetas x 32) */
        .equ    GH_V38_MASK,    0x00ff7f80  /* long: linhas usadas pelo jogo    */
        .equ    GH_V38_LINES,   0x00ff7f84  /* 6 bytes: linha de cada slot      */
        .equ    GH_V38_BANK,    0x00ff7f8a  /* byte: banco varrido no quadro    */
        .equ    GH_V38_EST,     0x00ff7f8b  /* byte: HITBOX estava ligado?      */
        .equ    GH_V95_PALCNT,  0x00ff7a3c  /* V95: conta quadros entre repintas */
        .equ    GH_V96_ST1,     0x00ff77f0  /* V96: long destino do ultimo write P1   */
        .equ    GH_V96_ST1N,    0x00ff77f4  /*      n daquele write                   */
        .equ    GH_V96_ST1V,    0x00ff77f5  /*      0xA5 = o destino ainda vale       */
        .equ    GH_V96_SKIPS,   0x00ff77f6  /*      word: blocos pulados na fase      */
        .equ    GH_V96_ST2,     0x00ff77f8  /*      idem, bloco do P2                 */
        .equ    GH_V96_ST2N,    0x00ff77fc
        .equ    GH_V96_ST2V,    0x00ff77fd
        .equ    GH_V96_COLL,    0x00ff77fe  /*      word: espelho de GH_V40_COLL      */
/* "esta linha e nossa" mora em UM BYTE POR SLOT, nao em bit de RAM: no 68000 a
   numeracao de bit de um operando de MEMORIA comeca no bit mais significativo e
   a de um registrador de dados comeca no menos significativo, entao BSET/BCLR
   em byte de RAM nao e interpretavel do mesmo jeito que os testes das mascaras
   (que ficam em registradores, onde a convengao e una).  As mascaras de linha
   nunca sao gravadas como bits: o GH_V38_MASK e so debug. */
        .equ    GH_V38_TAK,     0x00ff7f8c  /* 6 bytes: 0xFF = linha s e nossa  */
/* DBG e os contadores de diagnostico nao podem morar em 0xFF7F6D: isso cai
   dentro do GH_V38_TAK (seis bytes a partir de 0x6C) e o gravar o DBG apagava
   a marca do slot 1 - a linha AZUL ficava sem snapshot e nunca era devolvida. */
        .equ    GH_V38_DBG,     0x00ff7f92  /* byte: slots sem linha (0 = ok)   */
        .equ    GH_V38_C1,      0x00ff7f93  /* entradas que passaram no filtro  */
        .equ    GH_V38_C2,      0x00ff7f94  /* retangulos pedidos               */
        .equ    GH_V38_C3,      0x00ff7f95  /* retangulos aceitos pelo guarda   */
        .equ    GH_V38_SNAP,    0x00ff7f98  /* 6 x 2 words: canetas 0/1 originais*/
/* ONDE MORA (medido 30/11, sonda mame_v38_ramfree.lua = v51).  A V38 nasceu em
   0xFF7F60.. e isso QUEBRAVA O JOGO: com o menu de treino aberto (mesmo sem
   tocar em HITBOX) o jogo escreve em 0xFF7F40..7F -- 0x40..5F sao o
   FONT_WHITE_BACKUP do painel e 0x60..7F passam a ser usados quando o menu
   abre.  Como as caixas salvam ali o snapshot da paleta e o teto da fila, o
   caminho da sentinela corrompia os dados do menu e a luta resetava no
   fechamento (lut 000A -> 0000, sentinela A5 -> 00).  A sonda chumbou de 0x5A
   0xFF7F40..DF depois que a luta nasceu e vistoriou 11 fases (pe, golpes,
   especial, menu aberto, HUD-off, HIT-on, apos fechar, luta com HUD 0, ghost
   gravando, ghost reproduzindo, fim): 0x40..5F ruins ja no pe, 0x60..7F ruins
   so a partir de "menu-misc", e 0xFF7F80..DF com ZERO violacoes em todas.
   ENTAO O ESTADO INTEIRO DA V38 MORA EM 0xFF7F80..DB:
     80 MASK(long) 84 LINES(6) 8A BANK 8B EST 8C TAK(6) 92 DBG 93..95 C1..C3
     98 SNAP(24)   B0 LIM(long) B4 SAVE(long) B8 PLOW(word) BC YSAV(2x16)
   Nada acima de 0xDC: 0xE0..FF nao foram varridos. */
/* POOL DAS CAIXAS (V38) = registros 774..1023, o rabo da tabela.
   Primeiro foram para o pool BAIXO (0..351), "porque cabia".  Medido em v38l
   (mame_v38_all.lua BAIXOLST + diff de pixels ligado/desligado): la os
   retangulos SAO ESCRITOS e fechados, mas nascem ATRAS dos sprites - a maquina
   desenha a tabela em ordem de indice e os objetos do jogo moram em 423..620,
   entao indice baixo = por baixo do boneco.  Resultado: do vulnero de 68
   azulejos NENHUM pixel azul aparecia; do empurrao apareciam 87 dos 149 px (o
   pedaco fora do corpo) e do agarravel 137.  Caixa atras do personagem nao
   serve para nada (e o usuario usa a caixa justamente para ver o que encosta).
   MAPA (varredura 0..1023 dos dois bancos, 120 s de luta com projeteis, super,
   agarrao e HUD ligado): o banco A fica INTEIRO zerado na hora da cauda (o
   jogo monta em A e entrega em B - por isso DUMPA sai vazio e DUMPB cheio) e o
   banco B usa no maximo o registro 733 (maior indice visto = 733, que e o fim
   do painel; os sprites do jogo param em 620).  734..1023 = 290 registros
   livres SEMPRE.  Escolhemos 774..1023 (250) para deixar folga ate o teto
   historico do painel (GH_V37_LIMIT = registro 774): as caixas nunca tocam no
   painel e ficam POR CIMA de tudo. */
        .equ    GH_V38_LOW,     0x00701900  /* registro 800, banco A           */
        .equ    GH_V38_LOWB,    0x00709900  /* registro 800, banco B           */
        .equ    GH_V38_LOWM,    0x00702000  /* teto = fim do banco A           */
        .equ    GH_V38_LOWN,    224         /* registros no pool das caixas    */
        .equ    GH_V38_LIM,     0x00ff7fb0  /* long: teto corrente dos azulejos*/
        .equ    GH_V38_SAVE,    0x00ff7fb4  /* long: %a1 do jogo salvo         */
        .equ    GH_V38_PLOW,    0x00ff7fb8  /* word: rastro do pool baixo      */
/* V40o - SONDA DA FILA (0xff7fe0..0xff7fef: ninguem usa, conferido por grep).
   A tese do reset que o Massao ve (tela preta -> tela de boot da placa, com
   HITBOX ligada e HUD desligada, depois de bater um pouco no dummy) e que em
   quadro pesado o cursor da fila do PROPRIO jogo passa de GH_V38_LOW=0x701900,
   que e onde o nosso pool de caixas comeca: ai nossos tracos escrevem em cima
   dos objetos do jogo e sobra registro orfao.  COLL conta os quadros em que
   isso acontece; CMAX guarda o maior cursor visto na luta. */
        .equ    GH_V40_COLL,    0x00ff7fe0  /* long: quadros com cursor >= pool*/
        .equ    GH_V40_CMAX,    0x00ff7fe4  /* long: maior cursor da fila visto*/
        .equ    GH_V40_QPROBE,  1           /* 1 = medir sempre (2 instrucoes) */
/* V40o - MIGALHA DE PAO.  Um byte que marca em que ponto do nosso caminho o
   quadro estava.  Se o 68000 cair DENTRO do nosso codigo, o ultimo valor fica
   na RAM (o reset da placa nao zera a work RAM) e o Lua le depois.  Se o valor
   for 9 (saida completa), a queda nao foi dentro de nos: foi o jogo reagindo
   ao que escrevemos. */
        .equ    GH_V40_BREAD,   0x00ff7fe8
/* V40p - PILHA PRIVADA.  O hook roda dentro da montagem da fila, no ponto mais
   funda da pilha do jogo (durante golpe/super/agarrao a pilha do jogo ja esta
   cheia de camadas).  Nos empilhamos 64 bytes do movem + jsr da paleta (mais 64
   do movem dela) + os blocos de 16 bytes por lutador: somando, algo como 300 a
   400 bytes POR CIMA do que o jogo ja usou.  Se a pilha do jogo encostar na
   area de variaveis, o estrago e aleatorio e aparece "depois de bater um pouco
   no dummy, chega uma hora" - exatamente o sintoma 3.  Solucao: rodar o modulo
   inteiro numa pilha nossa, na RAM 0xFF7C00..0xFF7EF0 que nenhum codigo usa
   (conferido por grep: as flags vao de 0xFF7F06 a 0xFF7FF4 e a pilha nao
   encosta nelas).  O %sp do jogo fica guardado e e restaurado antes do RTS. */
        .equ    GH_V40_SVSP,    0x00ff7fec  /* long: %sp do jogo, salvo         */
        .equ    GH_V40_SMIN,    0x00ff7ff0  /* long: menor %sp visto na entrada */
        .equ    GH_V40_SUSE,    0x00ff7ff4  /* long: bytes usados da nossa pilha*/
        .equ    GH_V40_SSTK,    0x00ff7ef0  /* topo da pilha privada            */
        .equ    GH_V40_SBOT,    0x00ff7d80  /* fundo da pilha privada (368 B)   */
        .equ    GH_V40_PSTK,    1           /* 1 = usar pilha privada           */
        .equ    GH_V40_QGUARD,  0           /* 1 = nao desenhar se colidir     */
/* V40 - chave do ESPELHO.  A sonda v81 mediu o cursor do JOGO (salvo em
   GH_V38_SAVE) em 0x7016F0 com bit15 = 0 em 51/51 quadros: o jogo so escreve
   na janela 0x700000 (cps2.cpp:1280, m_objram[bank^0]) e nunca na 0x708000
   (cps2.cpp:1281, m_objram[bank^1]).  A cps2_objram_latch copia para exibicao
   no VBlank o banco do registro 0x8040e0 (cps2.cpp:1071/1291), entao o banco
   B so importa se o JOGO virar a chave.  MIR=2 e o comportamento da V39
   (escreve nos dois, 8 palavras por azulejo); 0 = so banco A; 1 = so banco B.
   %a1 continua sendo o cursor LOGICO em todo caso (PLOW e o guarda do teto
   continuam medindo por ele), entao trocar o MIR nao desloca nada. */
/* V40 - padrao 0 = so o banco A.  A sonda v81 mediu o cursor de escrita do JOGO
   em 0x7016F0 (janela 0x700000) com bit15=0 em 51/51 quadros e a v82 confirmou
   visual idêntico (R=120 G=512 B=630 A=1728 em 24/24 snapshots) escrevendo num
   banco so.  2 = comportamento da V39 (dois bancos, ~5 quadros a mais de pulo). */
        .ifndef GH_V40_MIR
        .equ    GH_V40_MIR,     0
        .endif
/* V40 - GH_V40_ODD: 1 = desenhar as caixas so nos quadros PARES do contador de
   VBlank (0xFF801C, incrementado no cps2_objram_latch, cps2.cpp:1761/1291).
   Motivo: o pool 0x701900..0x701FFF fica DEPOIS de OBJ_END, entao o
   clear_overlay_tail do jogo nunca o alcanga e o que foi escrito ali continua
   valido no quadro seguinte.  Se a hipotese estiver certa, as caixas ficam na
   tela em todos os quadros custando metade.  0 = desenhar todo quadro (V39).

   V40m - NAO LIGAR.  Medido com o cinto e suspensao no lugar, com HUD ligado e
   HITBOX DESLIGADO (fase 10), o chip com ODD=1 congelou a partida
   (tick_parou_ha=579) e o mesmo chip com ODD=0 ficou vivo.  Além disso o
   contador do rastro do painel (PREV) sai 144 com ODD=1 contra 113 com ODD=0:
   pular o redesenho desalinha a contabilidade da fila, e a fila desalinhada e
   justamente o que escreve na tabela de vetores.  A hipotese de que o pool
   0x701900+ continua valendo entre quadros ate parece verdade no print, mas a
   contagem de registros que a envolve nao e idempotente.  So voltar a
   experimentar isso com a fila inteira recontada a cada quadro pulado. */
        .equ    GH_V40_ODD,     0
        .equ    GH_V40_TICK,    0x00ff801c  /* long: VBlanks desde o reset      */
/* V40 - PROF=1 conta, em RAM livre, quantas vezes a rotina das caixas foi
   chamada por quadro e quantos azulejos foram escritos.  Serve para saber se o
   caminho do painel (patch 19) desenha as caixas DUAS vezes por quadro, o que
   explicaria 11 (+15) ser maior que 10 (+4) + 01 (+6).  0 = sem contadores. */
        .equ    GH_V40_PROF,    0
        .equ    GH_V40_CALLS,   0x00ff7fac  /* long: entradas em gh_v37_boxes   */
        .equ    GH_V40_TILES,   0x00ff7fa8  /* long: azulejos escritos          */
/* V40c - GH_V40_BLK: quantos AZULEJOS DE LINHA cabem num UNICO registro.
   A CPS-2 tem SPRITE BLOCADO: se o byte alto do attr != 0, o registro vale
   nx = ((attr>>8)&0xF)+1 colunas por ny = ((attr>>12)&0xF)+1 linhas de blocos
   de 16 px, e os azulejos sao code+nxs (com o nibble baixo voltando dentro do
   grupo de 16) e +0x10*nys  -- cps2.cpp:905-975.  O painel ja usa (0x0109 =
   nx2 ny1, 0x1109 = nx2 ny2), entao o mecanismo esta provado AQUI.  Cada
   registro a menos e ~176 ciclos de 68000 economizados.  BLK=4 = uma borda de
   64 px num registro so.  A condicao e que code+1..code+3 (H) e code+0x10..
   (V) sejam A MESMA linha: so a medicao na tela confirma (canetas verde/azul
   do mame_v40_delta tem que continuar com os MESMOS valores de BLK=1). */
        .ifndef GH_V40_BLK
        .equ    GH_V40_BLK,     1
        .endif
/* V40k - GH_V40_LEAN: 1 = laco MAGRO nas linhas das caixas.  Cada azulejo
   pagava ~106 ciclos: dentro do laco ia reconstruindo o par (code,attr) - que e
   CONSTANTE na linha inteira - refazendo o long de coordenada e conferindo o
   teto lido da RAM.  O par constante vai para %d5 uma vez ((code<<16)|attr; o
   word de BAIXO continua sendo o attr, entao o rabo, que ainda usa WREC, funciona
   sem mudanca nenhuma), a coordenada vai para %d7 e soma 16 por passo, e o teto
   passa a ser imediato.  O numero de azulejos inteiros sai de (R-x+1)>>4, que e
   exatamente a condicao do laco velho (x+15 <= R), e o dbra substitui o
   teste+salto por azulejo.  ~58 ciclos por azulejo. So com GH_V40_MIR==0, porque
   com espelho o caminho e .v37_put, que grava nos dois bancos. */
/* V40n - GH_V40_TSWEEP: 1 = o painel volta a ser VARRIDO INTEIRO (179
   registros) antes de desenhar, como era na V39, em vez de limpar apenas ate o
   rastro do quadro anterior (PREV).  Motivo medido: com HUD desligado no meio
   da luta, a variante de rastro deixou 700-860 pixels diferentes da V39 no
   retangulo do painel em QUADRO IGUAL, e mudava 99-694 pixels entre quadros
   consecutivos (a V39, 0-140): sobra de azulejo velho = 'sombra do menu
   piscando' e 'HUD piscando' relatados pelo usuario.  O laco novo usa
   move.l com auto-incremento e um so DBRA, sem cmpa por registro, sem
   espelho de banco (MIR=0) e sem leitura do rastro: ~50 ciclos por registro
   contra ~72 do laco de rastro e contra ~124 da V39 com dois bancos. */
        .ifndef GH_V40_TSWEEP_UNUSED
        .equ    GH_V40_TSWEEP,  1
        .endif
        .ifndef GH_V40_LEAN
        .equ    GH_V40_LEAN,    0
        .endif
/* V40d - ATTRIBUICAO DE CUSTO em tempo de execucao (sem recompilar): dois
   bytes que a sonda pode piar.  NAO sao knob de entrega - ficam 0 sempre,
   porque o modulo os zera na 1a passada (a RAM sobe 0xFF no boot).
   GH_V40_SKIP_PAL: 1 = pula .v38_pal (a varredura de paleta que so roda com
   HITBOX ligada).  GH_V40_SKIP_DRAW: 1 = pula GEOMETRIA + ESCRITA das caixas
   e sai pela mesma saida do ODD (.v37_saida_keep), que nao redesenha nada e
   devolve o cursor do jogo.  Comparando as fases 01 / 011 / 0101 com 00 e
   11 / 111 / 1101 com 10 descobrimos ONDE esta o tempo que falta. */
        .equ    GH_V40_SKIP_PAL,  0x00ff7f3c
        .equ    GH_V40_SKIP_DRAW, 0x00ff7f3d
        .equ    GH_V40_NOST,    0x00ff7f3e  /* V40f: 1 = desliga o CARIMBO      */
/* GH_V40_SHA: sombra do carimbo - 16 slots de 16 bytes em 0xFF8100..0xFF81FF e
   o byte de slot em 0xFF8200.  Os blocos foram varridos por 1500 quadros de luta
   com a sonda mame_v40_freeram.lua: nem o jogo nem nossos modulos os tocam, e
   gravam/degravam (RAM de verdade).  Formato de cada slot:
     +4 W   +6 H   +8 attr   +10 nrec   +12 start do retangulo no pool */
/* V40q - A SOMBRA SAI DO RAM DO JOGO.  Ela morava em 0xFF8100..0xFF81FF com o
   slot em 0xFF8200 e os contadores em 0xFF8210: area que o jogo usa (o nosso
   proprio aviso da V40f ja dizia que 0xFF8220 nao era livre: o jogo zerava a
   a area).  Escrever ai por cima do buffer de paleta/estado do jogo explica o
   area).  Escrever por cima do buffer de paleta/estado do jogo explica o
   escurecimento progressivo da tela, que continua depois de desligar tudo, e a
   queda aleatoria batendo no dummy.  Agora: sombra em 0xFF7C00..0xFF7CFF, slot
   0xFF7D00, contadores 0xFF7D08, pilha privada 0xFF7D80..0xFF7EF0.  Tudo na
   pagina 0xFF7xxx, que e RAM mapeada e onde nenhum codigo do jogo encosta. */
       .equ    GH_V40_SHA,     0x00ff7c00
       .equ    GH_V40_SLOT,    0x00ff7d00
       .equ    GH_V40_CNT,     0x00ff7d08  /* V40f: w+0 hit w+2 full w+4 miss  */
/* V83 - SONDA DE ATRIBUICAO.  O SKIP_DRAW antigo pulava GEOMETRIA e ESCRITA
   juntas (por isso a fase 11 caia de 51 para 44 e nao sabiamos qual das duas
   come os +7).  GH_V83_NOWRITE (0xFF7D10, janela livre em docs/ARQUITETURA.md:86)
   faz WREC avancar o cursor e contar o registro SEM gravar os dois longs:
   geometria, passadas, paleta, sombra e cauda seguem rodando identicos.  A
   diferenca de MED entre knob 0 e 1 e o preco exclusivo da escrita.
   GH_V83_PROBE=0 compila exatamente o macro da entrega (chip identico). */
        .ifndef GH_V83_PROBE
        .equ    GH_V83_PROBE,   0
        .endif
        .equ    GH_V83_NOWRITE, 0x00ff7d10
        .equ    GH_V38_YSAV,    0x00ff7fbc  /* 2x16 B: trava da caixa amarela   */
        .equ    GH_V38_YTMR,    0            /* +0 byte: quadros que restam     */
        .equ    GH_V38_YHVAL,   4            /* +4..+A hval,vval,hrad,vrad      */
/* =====================================================================
   V86 - CACHE DE GEOMETRIA POR POSE, POR LUTADOR.

   Medido (docs/V81..V85): o preco da escrita de um registro e zero e o
   numero de azulejos tambem; o que come quadro e a ARITMETICA antes da
   escrita -- as 5 passadas por lutador, a indirecao nas tabelas de
   hit/hurt da ROM do personagem, o clamp e a montagem de nx/ny.
   Entao: se a POSE do lutador nao mudou desde o quadro anterior, ninguem
   recalcula nada -- copiamos os registros ja resolvidos do quadro anterior
   para a fila, num laco de poucas instrucoes por registro, e seguimos
   EMITINDO TUDO todo quadro (regra da V40m: o que nao e escrito naquela
   tela nao existe; foi isso que deu flicker).

   Chave = o que a geometria le, nada alem disso (marcar POR ENTRADA
   piorou: GH_V46_STAMP mediu 53 contra 51).  Sete longs:
     K0 anim (0x1a)  K1 hbox (0x34)  K2..K4 RAM do agarrao (0x64,0x68,0x6c)
     K5 (amarela_viva<<16)|(flip<<8)|modo   K6 porteiros (0x143,0x181,0x1a1,0x1bf)
   Os parametros das caixas (vx,vy,rx,ry,"longe") e os ids do frame dependem
   SO de K0/K1 (dado da ROM do personagem apontado pelo script de animacao),
   entao estao cobertos; a pagina de paleta de cada slot e FIXA desde a
   V38.1 (GH_V38_FIXO) e o cache e refeito quando ela muda.

   POSICAO: posx/base_y NAO entram na chave -- viram um DELTA.  Enquanto o
   clamp nao mexe em nada (toda caixa inteira na tela) um retangulo
   transladado tem o MESMO w/h, o MESMO numero de registros e os mesmos
   x/y transladados, entao o cache vale para qualquer posicao desde que
   (a) no quadro gravado nenhum retangulo foi clampado ou rejeitado e
   (b) com o deslocamento de agora a caixa continua dentro da tela.  E o
   que faz o cache valer no pulo e no andar, nao so no parado.  O
   empacotamento (dx<<16)|dy e exato: obj_y mora no word de baixo e nunca
   transborda (0..0x21FF), entao carry nenhum contamina o x.  Fora dessas
   condicoes cai no caminho cheio, que refaz e re-assina o bloco.
   ===================================================================== */
        .ifndef GH_V86_CACHE
        .equ    GH_V86_CACHE,   0           /* KNOB DE COMPILACAO: 0 = chip igual a V83 */
        .endif
/* A dica da rodada: knob de EXECUCAO em RAM nao presta porque o jogo limpa a
   pagina na abertura do round (e o oraculo teria de reafirmar a cada 15 quadros,
   brigando com isso).  Cache entao e DECISAO DE COMPILACAO, igual a GH_V49_PG e
   GH_V40_BLK: `bash tools/v86_build.sh 1 saida` liga, default 0 no fonte =>
   `bash tools/v49_build.sh 0 out 1 1 0` continua reproduzindo D5AF5DF5 e o
   oraculo mede DOIS CHIPS FIXOS, sem poke e sem corrida de flag. */
/* JANELA DO CACHE: 0xFF7100..0xFF775F.  Censo V86 (reversal_impl/
   mame_v86_ramscan.lua, chip entregue, HUD+HITBOX ligados, luta real) na
   janela 0xFF7000..0xFF7800; a sonda historica (mame_ram_free_scan.lua,
   0xFF7800..0xFF7FFF) ja tinha declarado limpo ate 0xFF7F7F.  Os nossos
   modulos comecam em 0xFF7927 (rev_engine), entao nada colide aqui. */
        .equ    GH_V86_RAM,     0x00ff7100  /* bloco do P1 (o do P2 vem depois)    */
        .equ    GH_V86_NREC,    104          /* registros por bloco (pior caso 98)  */
/* Layout do cabecalho.  Com GH_V88_KEY=0 e o da V86 (28 B de chave), que
   reproduz o chip entregue; com 1 e o da chave crua (32 B de chave, campos de
   1 byte, saida antecipada) -- docs/V88_CAIXAS_ZERO.md. */
        .ifndef GH_V93_FORCE
        .equ    GH_V93_FORCE,   0           /* V93: conferencia nunca refaz     */
        .endif
        .ifndef GH_V93_OFF
        .equ    GH_V93_OFF,     0           /* V93: registros fora da tela       */
        .endif
        .ifndef GH_V96_ZD2
        .equ    GH_V96_ZD2,     0           /* V96: pula a copia com prova        */
        .endif
        .ifndef GH_V95_PALDIV
        .equ    GH_V95_PALDIV,  0           /* V95: repinta a paleta 1 em N      */
        .endif
        .ifndef GH_V94_SLIM
        .equ    GH_V94_SLIM,    0           /* V94: copia so da coordenada       */
        .endif
        .ifndef GH_V94_ZD
        .equ    GH_V94_ZD,      0           /* V94: delta zero pula a copia      */
        .endif
        .ifndef GH_V93_HALFSH
        .equ    GH_V93_HALFSH,  0           /* V93: 0=tudo 1=metade 6=zero       */
        .endif
        .ifndef GH_V100_SK234
        .equ    GH_V100_SK234, 0
        .endif
        .ifndef GH_V100_P
        .equ    GH_V100_P, 0
        .endif
        .ifndef GH_V100_PROBE
        .equ    GH_V100_PROBE, 0
        .equ    GH_V100_PS,     0           /* GH_V100_PSFIX KNOB: 1 = carimbo por passada */
        .equ    GH_V100_RAM,    0x00ff7100  /* base v2 == base historica; P2 = +GH_V86_BLK */
        .equ    GH_V100_STAMP,  8           /* v2: 10 longs unicos K0..K4,FL,PU,MO,AM,K6   */
        .equ    GH_V100_CNTS1,  48          /* 5 bytes: registros por passada              */
        .equ    GH_V100_BBOX1,  52
        .equ    GH_V100_CNT1,   60
        .equ    GH_V100_FLAG1,  62
        .equ    GH_V100_HDR,    64          /* registros comecam aqui (cap 102)            */
        .equ    GH_V100_NREC,   102
        .equ    GH_V100_KB15,   0x00ff7bc0  /* 4 longs: mascaras de K5 (FL,PU,MO,AM)       */
        .equ    GH_V100_ABLRAM, 0x00ff7bdc  /* sonda: mascara de passadas a ablar */
        .equ    GH_V100_ABL,      0           /* sonda build: ablar passadas        */
        .equ    GH_V100_ZCP,      0           /* sonda: copia so K registros no exato */
        .equ    GH_V100_DEADRAM, 0x00ff7be0  /* sonda: 1=fora corpo 2=fora cauda 3=fora um */
        .equ    GH_V100_DEADK,    0           /* sonda build: joystick DEAD ativo   */
        .equ    GH_V100_NOUM,    0           /* sonda build: pula os dois jsr um   */
        .equ    GH_V102_FP1,    0x00ff7dc0  /* V102: P1 {animptr,posx,posy,flip,  */
        .equ    GH_V102_FP2,    0x00ff7de8  /* V102: P2 idem (FP1 usa +24)       */
        .equ    GH_V102_PEND,   0x00ff7be4  /* V102: fim do pool no ultimo draw   */
        .equ    GH_V102_OK,     0x00ff7bea
.equ    GH_V102_PALCNT, 0x00ff7be8  /* V102: heartbeat da paleta (byte)   */
        .equ    GH_V102_FAST,   0           /* sonda build: quadro rapido         */
        .equ    GH_V100_NOTAIL,  0           /* sonda build: pula saida_draw       */
        .equ    GH_V100_SCR,    0x00ff7800  /* 768B: segmentos a preservar no parcial      */
        .equ    GH_V100_OFFS,   0x00ff7b00  /* 6 longs de prefixo + variaveis do emit      */
        .equ    GH_V100_DX,     0x00ff7b18
        .equ    GH_V100_DY,     0x00ff7b1c
        .equ    GH_V100_DLT,    0x00ff7b20
        .equ    GH_V100_EMASK,  0x00ff7b24
        .equ    GH_V100_SCRP,   0x00ff7b28
        .equ    GH_V100_MSAV,   0x00ff7b2c
        .equ    GH_V100_PFX,    0x00ff7b30
        .equ    GH_V100_MARK,   0x00ff7b34  /* word 0x7fff = rebuild cheio (sem uniao)     */
        .equ    GH_V100_PART1,  0x00ff7b40  /* sondas: parciais/cheios por lutador         */
        .equ    GH_V100_PART2,  0x00ff7b44
        .equ    GH_V100_FULL1,  0x00ff7b48
        .equ    GH_V100_FULL2,  0x00ff7b4c
        .equ    GH_V100_FLD,    0x00ff7b50  /* sonda: vetor de campos que divergiram */
        .equ    GH_V100_HIS,    0x00ff7b60  /* 12 longs: diffs por campo + m31/outros */
        .equ    GH_V100_MD,    0x00ff77f0
        .equ    GH_V100_MFR,   0x00ff77f2
        .equ    GH_V100_PP,    0x00ff77f4
        .equ    GH_V100_SNAP,  0x00ff77fa
        .endif
        .ifndef GH_V99_SKIP
        .equ    GH_V99_SKIP,    0
        .endif
        .ifndef GH_V99_INLINE
        .equ    GH_V99_INLINE, 0
        .endif
        .ifndef GH_V98_UNRL
        .equ    GH_V98_UNRL,   0
        .endif
        .ifndef GH_V97_FMISS
        .equ    GH_V97_FMISS,   0
        .endif
        .ifndef GH_V88_KEY
        .equ    GH_V88_KEY,     0
        .endif
        .ifndef GH_V92_MEMO
        .equ    GH_V92_MEMO,    0           /* V92: memo {ptr -> ids} na chave     */
        .endif
        .ifndef GH_V92_HIT
        .equ    GH_V92_HIT,     0           /* V92: sonda, faz a chave e NAO refaz */
        .endif
        .ifndef GH_V92_RAW
        .equ    GH_V92_RAW,     0           /* V92: chave sem correntes de shift   */
        .endif
        .equ    GH_V92_MEMO_BASE, 0x00ff7960  /* 8 entradas x 16 B (vao livre)     */
        .equ    GH_V92_MARK,  0x0000A923    /* sentinela de entrada valida        */
        .equ    GH_V86_X0,      0           /* long: posx de tela gravado          */
        .equ    GH_V86_Y0,      4           /* long: base_y gravado                */
        .equ    GH_V86_KEY,     8           /* a chave comeca no mesmo lugar        */
        .if     GH_V88_KEY
        .equ    GH_V86_RNG,     44          /* 4 longs: dxlo spanx dylo spany      */
        .equ    GH_V86_CNT,     60          /* word: registros gravados (0 = vazio)*/
        .equ    GH_V86_FLAG,    62          /* word: 0xA500 = pode deslocar        */
        .equ    GH_V86_YPTR,    64          /* long: endereco da trava do lutador  */
        .equ    GH_V86_HDR,     68
        .else
        .equ    GH_V86_BBOX,    36
        .equ    GH_V86_CNT,     44
        .equ    GH_V86_FLAG,    46
        .equ    GH_V86_HDR,     48
        .endif
        .equ    GH_V86_BLK,     GH_V86_HDR+GH_V86_NREC*8   /* 880 (V86) / 884 (V88) */
/* apoio (0xFF7D28..0xFF7D7F, censo V86 limpo): */
        .equ    GH_V86_KBUF,    0x00ff7d28  /* 9 longs: posx, base_y, K0..K6       */
/* O KBUF repete a ordem dos primeiros 9 longs do bloco (posx, base_y, K0..K6):
   guardar e copiar 9 longs retos, e a comparacao da chave sao 7 voltas do
   MESMO offset (+8) nos dois lados. */
        .equ    GH_V86_BB,      0x00ff7d4c  /* 4 words do bbox + sujo + ativo      */
        .equ    GH_V86_DIRTY,   16
        .equ    GH_V86_ACT,     17
        .equ    GH_V86_STAT,    0x00ff7d60  /* 6 longs: hit exato, hit desloca,
                                               miss, maior nrec, overflow, quadros */
        .equ    GH_V86_CURBLK,    0x00ff7d78  /* long: base do bloco em andamento;
                                               %a2 vira o cursor do espelho       */
/* Flag efetiva: o cache so faz sentido no caminho das arestas assadas, que
   escreve num banco so (o mesmo contrato do WREC da entrega).  Com MIR != 0
   volta o desenho velho dos dois bancos e o cache fica de fora. */
        .if     GH_V86_CACHE != 0 && GH_V40_MIR == 0 && GH_V46_BAKED != 0
        .equ    GH_V86_OK,      1
        .else
        .equ    GH_V86_OK,      0
        .endif
/* =====================================================================
   V88 - INSTRUMENTOS DE ATRIBUICAO (default 0 => chip identico ao da V86/V87).

   GH_V88_SPIN: N iteracoes de um `dbra` (~6 ciclos cada) na entrada do modulo,
   DEPOIS dos tres gates e ANTES do teste de SKIP_DRAW.  Serve para converter
   "quadro do MED" em ciclos: com o desenho ablado (fase 0101 = 41) o numero de
   iteracoes que leva o MED a 42 e o orcamento que sobra naquele ponto do
   quadro.  Nao e para dentro do kit.

   GH_V88_DIAG: mascara de ablacoes dentro do caminho quente do cache.
     1 = roda o laco de copia SEM escrever (%a1 e %a0 avancam igual; o pool
         guarda os registros do quadro anterior, entao `rec` nao cai e as
         caixas continuam visiveis, so ficam uma quadro atras na posicao)
     2 = pula a construcao da chave e a comparacao: assume ACERTO com delta 0
     4 = mantem chave e comparacao, mas copia sem somar o delta
   Com 0 o texto montado e byte a byte o do chip combinado.
   ===================================================================== */
        .ifndef GH_V88_SPIN
        .equ    GH_V88_SPIN,    0
        .endif
        .ifndef GH_V88_DIAG
        .equ    GH_V88_DIAG,    0
        .endif
/* =====================================================================
   V88 - CHAVE CRUA DAS CAIXAS (GH_V88_KEY).

   Atribuicao medida (docs/V88_CAIXAS_ZERO.md): com o cache de pose ligado, o
   +1 que sobra na fase 0100 NAO esta na copia nem na escrita -- esta na
   CONSTRUCAO DA CHAVE.  A chave da V86 le cinco BYTES do frame de animacao
   (ROM) e empacota cada campo com `lsl.l #8` antes de guardar nove longs no
   KBUF e comparar sete.  A chave crua faz o contrario: compara campo por campo
   direto contra o bloco, com saida antecipada, e le o frame de animacao em
   DOIS LONGS (8..B e C..F) em vez de cinco bytes + sete instrucoes de
   empacotamento.  Nada e empacotado, nada e guardado em espelho: o que sobra
   no KBUF sao os tres campos que o resto do modulo ja consumia (posx, base_y,
   campo 0x64/0x68 e o bit da amarela).

   Layout novo do cabecalho (so com o knob ligado; com 0 fica o da V86 e o chip
   reproduz o da entrega): chave em 8..39 (32 B), bbox 40..47, nrec 48,
   assinatura 50, HDR 52 => BLK 884, dois blocos 0xFF7100..0xFF77EB (dentro da
   janela censurada limpa, abaixo do 0xFF7800 que e do HUD da V87).
     +0  long   0x34(%a6)  tabelas de caixa do personagem
     +4  long   0x64(%a6)  alcance horizontal do agarrao (viva/morta)
     +8  long   0x68(%a6)  alcance vertical do agarrao
     +12 long   0x6c(%a6)  raio do agarravel
     +16 long   anim+8     ids vulnero x2 + golpe + byte vizinho
     +20 long   anim+0C    id do golpe + empurrao + dois vizinhos
     +24 byte   0x03       modo
     +25 byte   0x12       flip_x
     +26 byte   0x143      porteiro do agarravel
     +27 byte   0x181      no ar
     +28 byte   0x1a1      porteiro
     +29 byte   0x1bf      porteiro
     +30 byte   amarela viva (0/1)
   Vizinhos de anim+8/+0C que a geometria nao le entram na chave: isso pode
   custar acerto (medido pelo contador de misses), mas nunca caixa errada.
   ===================================================================== */
/* Linhas proibidas para as caixas: usadas pelo NOSSO painel/HUD (0 medidor,
   7 cronometro, 8 texto, 9 preto do painel, 12/13/14 bolinhas, 21 branco) e
   as que os personagens deste jogo ocupam (6,10,11,13,16,25,26,27,28,30 -
   medido em 4 pares de lutadores).  A ordem e preferencia: o vermelho (o que
   o usuario mais usa) pega a primeira livre. */
        .equ    GH_V38_NSL,     6           /* slots de cor                     */



        .equ    GH_V38_OB1A,    0x00700d28  /* banco A, registro 421            */
        .equ    GH_V38_OB1B,    0x00708d28  /* banco B, registro 421            */
        .equ    GH_V38_N1,      200         /* registros 421..620               */
        .equ    GH_V38_OB2A,    0x00701830  /* banco A, registro 774            */
        .equ    GH_V38_OB2B,    0x00709830  /* banco B, registro 774            */
        .equ    GH_V38_N2,      26          /* registros 774..799               */
        .equ    GH_V38_CAD,     1           /* varre a cada N quadros           */
/* Cores por slot (na ordem dos slots).  A caneta CPS-2 e 0xI-R-G-B: o nibble
   15-12 e INTENSIDADE (F = maxima; com 0 a caneta sai apagada) e os tres
   nibbles seguintes sao VERMELHO (11-8), VERDE (7-4) e AZUL (3-0) -- MAME
   cps1_v.cpp:2632 `r = (palette >> 8) & 0xf; g = >> 4; b = & 0xf`.
   V38.2: aqui estava a inversao VERMELHO/AZUL que a rodada inteira perseguiu.
   Com 0xI-R-G-B, o valor que escreviamos para "vermelho" (0xf00f) tem R=0 e
   B=F, ou seja, e AZUL; e o "azul" (0xff00) e VERMELHO.  Verde, branco e
   quase-preto sao simetricos, por isso apareciam certos. */
        .equ    GH_V38_C_REDD,  0x0000ff00  /* 0 golpe: vermelho (R no nibble 8) */
        .equ    GH_V38_C_BLUED, 0x0000f00f  /* 1 vulnero: azul   (B no nibble 0) */
        .equ    GH_V38_C_GREND, 0x0000f0f0  /* 2 empurrao: verde                */
        .equ    GH_V38_C_WHITD, 0x0000ffff  /* 3 agarravel no chao: branco      */
        .equ    GH_V38_C_DARKD, 0x0000f222  /* 4 agarravel no ar: quase preto   */
        .equ    GH_V38_C_YELWD, 0x0000fff0  /* 5 alcance do agarrao: amarelo    */

        .align  2
gh_v37_boxes_v37:
        .if GH_V40_PROF
        addq.l  #1,GH_V40_CALLS             /* perfil: entradas por quadro      */
        .endif
/* Entrada: %a1 = primeiro registro livre da fila, cauda ainda nao limpa.
   Saida: %a1 avancado pelo nosso ultimo traco (o clear cuida do resto).
   %a1 nao esta no movem de proposito: ele e o nosso cursor. */
        movem.l %d0-%d7/%a0/%a2-%a6,-(%sp)
/* V40o - sonda da fila do JOGO.  Roda em TODO quadro, com HITBOX ligada ou
   nao, porque a pergunta e quanto a fila do jogo cresce sozinha.  Se %a1 (o
   primeiro registro livre) ja passou de GH_V38_LOW, o nosso pool esta em cima
   do que o jogo escreveu: ai sobra registro ortao e o 68000 pode cair. */
        .if GH_V40_QPROBE
        move.l  %a1,%d0
        sub.l   #GH_V38_LOW,%d0
        bcs.s   .v40o_below
        addq.l  #1,GH_V40_COLL
.v40o_below:
        cmp.l   GH_V40_CMAX,%a1
        bls.s   .v40o_med
        move.l  %a1,GH_V40_CMAX
.v40o_med:
        .endif
/* V40p: medimos a pilha do jogo SEMPRE na entrada (antes de trocar) e depois
   passamos a usar a nossa.  SMIN e o menor %sp que o jogo teve quando nos
   chamou: se ele for perto do fundo da area de variaveis, a tese acima esta
   confirmada com numero. */
        .if GH_V40_PSTK
        move.l  %sp,GH_V40_SVSP
        cmp.l   GH_V40_SMIN,%sp
        bge.s   .v40p_min
        move.l  %sp,GH_V40_SMIN
.v40p_min:
        move.l  #GH_V40_SSTK,%sp
        .endif
        move.b  #1,GH_V40_BREAD             /* entramos na cauda da fila         */
        cmpi.b  #0xa5,GH_V37_SENT           /* GH_V96_ZD2_SENT: seed mais longo   */
        .if     GH_V96_ZD2
        beq.w   .v37_vivo
        .else
        .if     GH_V100_PROBE
        beq.w   .v37_vivo
        .else
        beq.s   .v37_vivo
        .endif
        .endif
        move.b  #0xa5,GH_V37_SENT           /* 1a passada desde o reset       */
        clr.b   GH_V37_HIT_ON               /* a RAM sobe 0xFF: comeca OFF     */
        .if GH_V40_PSTK
        move.l  #-1,GH_V40_SMIN             /* menor %sp: comeca em 0xFFFFFFFF  */
        .endif
        clr.b   GH_V40_SKIP_PAL             /* V40d: knobs de leitura ficam 0   */
        clr.b   GH_V40_SKIP_DRAW            /* idem                             */
        .if GH_V83_PROBE
        clr.b   GH_V83_NOWRITE              /* V83: a RAM sobe 0xFF: tem de zerar */
        .endif
        clr.w   GH_V38_PLOW                 /* idem: sem rastro no pool baixo   */
        .if     GH_V96_ZD2
        clr.l   GH_V96_ST1                  /* V96: nenhum destino vale ainda      */
        clr.l   GH_V96_ST2
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
        clr.w   GH_V96_SKIPS
        move.w  GH_V40_COLL,GH_V96_COLL
        .endif

        .if     GH_V100_PROBE
        clr.b   GH_V100_MD
        clr.w   GH_V100_MFR
        clr.l   GH_V100_PP
        clr.w   GH_V100_PP+4
        .endif
        .if     GH_V95_PALDIV
        move.b  #1,GH_V95_PALCNT            /* V95: 1o quadro chama na hora     */
        .endif

        move.b  #1,GH_V40_NOST            /* V40f: carimbo DESLIGADO: nunca   */
                                           /* acerta com o dummy animado e so    */
                                           /* gasta testes; knob liga p/ medir   */
       clr.b   GH_V40_SLOT                 /* idem                             */
       clr.l   GH_V40_CNT
       clr.l   GH_V40_CNT+4
       movea.l #GH_V40_SHA,%a0             /* V40f: nenhuma sombra vale ainda  */
       moveq   #15,%d7
.v40f_zero:
        clr.w   10(%a0)                     /* nrec=0 -> forca o caminho cheio  */
        adda.l  #16,%a0
        dbra    %d7,.v40f_zero
        move.l  #GH_V37_LIMIT,GH_V38_LIM    /* teto padrao ate a cauda decidir  */
        move.b  #179,GH_V37_PREV            /* 1o quadro: limpa a fila toda,   */
                                            /* igual ao comportamento antigo   */
        bra.w   .v37_saida_fim             /* NAO anota o rastro aqui: na 1a */
                                            /* passada o rastro tem de ficar  */
                                            /* no teto, senao o trim do quadro */
                                            /* seguinte deixaria lixo do boot  */
                                            /* desenhado (a RAM sobe 0xFF).    */
.v37_vivo:
        .if     GH_V102_FAST
/* V102 v4 - QUADRO RAPIDO SEM DESENHO.  Chaves iguais + blocos assinados +
   pool vivo (GH_V102_OK zerado por saida_off) => a fila do jogo e o espelho
   0x709900 continuam com as caixas do ultimo quadro rebuild: pula paleta,
   setup, conferencia, copia E desenho, saindo por saida_keep (PREV intocado).
   Ordem dos testes: posy primeiro (pulo muda posy todo quadro => miss em ~70
   ciclos), depois a chave de geometria do frame (long +8 e word +0C da tabela
   de animacao; respiracao troca de ponteiro sem trocar ids => hit).          */
        tst.b   GH_V37_HUDON                /* painel ligado: nunca congele */
        bne.w   .v102_normal
        tst.b   GH_V102_OK
        beq.w   .v102_normal
        movea.l #GH_V37_PL1,%a6
        move.l  0x0006(%a6),%d0             /* g8: posx+posy num long so       */
        cmp.l   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP1+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP1+20,%d0
        bne.w   .v102_normal
        movea.l #GH_V37_PL2,%a6
        move.l  0x0006(%a6),%d0             /* g8: posx+posy num long so       */
        cmp.l   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP2+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP2+20,%d0
        bne.w   .v102_normal
        move.w  GH_V40_COLL+2,%d0           /* g8: word baixo basta (bancos   */
        cmp.w   GH_V102_FP1+24,%d0          /* diferem no bit 15 do baixo)     */
        bne.w   .v102_normal
        addq.l  #1,GH_V100_HIS+68           /* sonda: quadros rapidos             */

        move.b  #6,GH_V40_BREAD             /* "desenho do quadro" concluido      */
        bra.w   .v37_saida_keep
        .endif
.v102_normal:
.v40_pal_on:
        move.b  #2,GH_V40_BREAD             /* indo para a rotina de paleta      */
        .if     GH_V95_PALDIV
/* V95 - paleta periodica.  Os tres gates abaixo sao os MESMOS testados logo
   abaixo (.v40_pal_off): se qualquer um deles cair, a rotina precisa rodar
   AGORA porque e ela que devolve as canetas ao jogo.  Com os tres ligados e a
   paleta ja pintada (EST=1), o que .v38_pal faz e repintar o mesmo valor --
   entao podemos esperar N quadros sem mudar um pixel da tela. */
        tst.b   GH_V37_HIT_ON
        beq.s   .v95_palvai
        tst.b   MENU_OPEN
        bne.s   .v95_palvai
        cmpi.w  #0x000a,0x00ff8008
        bne.s   .v95_palvai
        tst.b   GH_V38_EST
        beq.s   .v95_palvai
        subq.b  #1,GH_V95_PALCNT
        bne.s   .v95_palomit
        move.b  #GH_V95_PALDIV,GH_V95_PALCNT
.v95_palvai:
        jsr     .v38_pal
.v95_palomit:
        .else
        jsr     .v38_pal
        .endif
        move.b  #3,GH_V40_BREAD             /* paleta devolveu OK                */
.v40_pal_off:
        tst.b   GH_V37_HIT_ON
        beq.w   .v37_saida_off              /* V40: apaga o rastro uma vez      */
        tst.b   MENU_OPEN
        bne.w   .v37_saida_off              /* menu aberto: nao polui a vista   */
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .v37_saida_off              /* fora da luta: nao ha lutadores   */
        move.b  #4,GH_V40_BREAD             /* passou nos tres gates: vai desenhar*/
        .if     GH_V88_SPIN
/* V88 - calibragem de orcamento: queima GH_V88_SPIN*6 ciclos aqui, com o
   desenho ligado OU ablado (o knob roda antes do teste de SKIP_DRAW), para o
   oraculo dizer em quantos ciclos o MED vira 42. */
        move.l  #GH_V88_SPIN,%d3
.v88_spin:
        dbra    %d3,.v88_spin
        .endif
        tst.b   GH_V40_SKIP_DRAW            /* V40d: so paleta, sem desenhar    */
        bne.w   .v37_saida                   /* a1 AINDA e o cursor do jogo aqui */
        .if     GH_V100_DEADK
        tst.b   GH_V100_DEADRAM             /* sonda: corpo inteiro fora        */
        bne.w   .v37_saida
        .endif
                                            /* (o swap para o pool baixo vem     */
                                            /* depois), entao .v37_saida e a      */
                                            /* saida limpa; keep nao devolve a1 */
        .if GH_V40_ODD
/* V40k - ODD com cinto e suspensao.  Pular o redesenho so e seguro se o cursor
   salvo do ultimo quadro desenhado estiver DENTRO do pool: na primeira vez (ou
   depois de outro sistema mexer em GH_V38_SAVE) a .v37_saida_keep devolveria
   %a1=0 e o resto do HUD escreveria na tabela de vetores - o congelamento que a
   V40j deu no inicio da luta.  Comparacao em memoria, sem tocar registrador. */
        btst    #0,GH_V40_TICK              /* quadro impar?                    */
        beq.s   .v40k_odd_draw              /* par: desenha                     */
        cmpi.l  #0x00701368,GH_V38_SAVE      /* cursor salvo valido?             */
        bcs.s   .v40k_odd_draw
        cmpi.l  #0x00702000,GH_V38_SAVE
        bcc.s   .v40k_odd_draw
        bra.w   .v37_saida_keep
.v40k_odd_draw:
        .endif
/* V38 - as caixas nao competem mais com o painel: vao para o pool BAIXO da
   fila (ver GH_V38_LOW).  %a1 e o cursor do JOGO/painel deste quadro;guardamos
   e devolvemos na saida para o GH_V37_PREV continuar medindo so o painel.
   O espelho e o mesmo bloco de registros no outro banco (bit 0x8000). */
        move.l  %a1,GH_V38_SAVE
/* V40o - GUARDA DE COLISAO.  Com a fila do jogo ja dentro do nosso pool nao
   desenhamos NADA neste quadro e caimos na saida de HITBOX desligada, que
   apaga o rastro do quadro anterior (para nao deixar caixa ultima congelada
   na tela) e devolve %a1 intacto ao jogo.  Custo normal: duas instrucoes.
   Em quadro pesado o pior efeito e uma caixa a menos por um quadro, e nunca
   um reset. */
        .if GH_V40_QGUARD
        cmpa.l  #GH_V38_LOW,%a1
        bcc.w   .v37_saida_off
        .endif
        movea.l #GH_V38_LOW,%a1
        movea.l #GH_V38_LOWB,%a2
        move.l  #GH_V38_LOWM,GH_V38_LIM
        .if     GH_V96_ZD2
/* V96 - se o cursor do jogo entrou no nosso pool em algum quadro desde o ultimo
   teste, o conteudo de la nao e mais nosso: os dois blocos perdem a validade e
   o proximo quadro escreve tudo de novo.  `GH_V40_COLL` so cresce, entao basta
   comparar a palavra de baixo com o espelho. */
        move.w  GH_V40_COLL,%d0
        cmp.w   GH_V96_COLL,%d0
        beq.s   .v96_col_ok
        move.w  %d0,GH_V96_COLL
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
.v96_col_ok:
        .endif
        moveq   #0,%d4                      /* contador de registros           */
        clr.b   GH_V38_C1
        clr.b   GH_V38_C2
        clr.b   GH_V38_C3
/* V37c - ORDEM DE PRIORIDADE.  Com o painel do Boxer ligado sobram ~38
   registros (o painel come 113 dos 179) e as caixas dos dois lutadores nao
   cabem sempre.  Entao desenhamos por PASSADAS, cada uma com um tipo de caixa,
   na ordem do que o usuario precisa ver: 0 GOLPE (vermelho, o corte),
   1 VULNERO (azul, as tres), 2 EMPURRAO (verde), 3 AGARRAVEL (branco no chao,
   quase preto no ar), 4 ALCANCE DO AGARRAO (amarelo, so existe no quadro em que
   o jogo testa o agarrao).  O que nao couber sai inteiro, nunca pela metade
   (guarda atomico).  %a3 = numero da passada e NAO e tocado por .v37_lutador,
   .v37_rect, .v37_hline, .v37_vline nem .v37_put (so gh_v37_trim o usa, e ele
   salva/restaura no proprio movem); %a3 esta no movem da entrada.  %d0..%d7 SAO
   destruidos por .v37_rect, entao o contador das passadas mora no proprio %a3,
   que e o unico registrador que o desenho jura nao tocar. */
        movea.l #0,%a3                      /* passada corrente                 */
        clr.b   GH_V40_SLOT                 /* V40f: slot recomeca no quadro     */
        .if     GH_V86_OK
/* V86 - ordem POR LUTADOR (os sete retangulos do P1 e depois os do P2) em vez
   da intercalacao por passada.  Motivo: o cache guarda um stream continuo de
   registros por lutador, entao o que cada lutador desenha tem de sair junto na
   fila.  Isso nao sacrifica nada: com as arestas assadas um retangulo inteiro
   custa no maximo GH_V46_COST = 14 registros, 14 retangulos = 196, e o pool das
   caixas tem 224 (GH_V38_LOWN) -- ou seja, CABEM SEMPRE e a ordem das passadas
   deixou de decidir o que e cortado (decidia na epoca do azulejo por 16 px, em
   que as caixas custavam +128 registros).  O unico efeito visivel e a ordem de
   sobreposicao entre os tracos dos dois lutadores quando duas linhas se
   cruzam: o P1 passa a ficar por cima.  Medido na fase 01 (rec) e no print.
   Registradores: %a2 (base do cache) e %a6 (lutador) sao recarregados a cada
   chamada porque .v37_lutador nao e obrigada a preserva-los. */
        .if     GH_V100_PS
        .if     GH_V100_DEADK
        cmpi.b  #3,GH_V100_DEADRAM          /* sonda: sem um, com resto         */
        beq.w   .v100_umskip
        .endif
        .if     GH_V100_NOUM
        bra.w   .v100_noumfim
        .endif
        movea.l #GH_V100_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v100_um
        movea.l #GH_V100_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v100_um
.v100_noumfim:
        .if     GH_V102_FAST
        tst.b   GH_V37_HUDON              /* com painel o snapshot nao vale */
        bne.w   .v102_gwfim
        movea.l #GH_V37_PL1,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP1
        move.w  0x000c(%a0),GH_V102_FP1+4
        move.l  0x0006(%a6),GH_V102_FP1+8   /* g8: posx+posy juntos            */
        move.b  0x0012(%a6),GH_V102_FP1+16
        move.b  0x0003(%a6),GH_V102_FP1+20
        movea.l #GH_V37_PL2,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP2
        move.w  0x000c(%a0),GH_V102_FP2+4
        move.l  0x0006(%a6),GH_V102_FP2+8   /* g8: posx+posy juntos            */
        move.b  0x0012(%a6),GH_V102_FP2+16
        move.b  0x0003(%a6),GH_V102_FP2+20
        move.w  GH_V40_COLL+2,GH_V102_FP1+24
        move.w  GH_V40_COLL+2,GH_V102_FP2+24
        move.b  #1,GH_V102_OK
.v102_gwfim:
        move.b  #1,GH_V102_OK
        move.b  #64,GH_V102_PALCNT
        .endif
        .if     GH_V100_DEADK
        cmpi.b  #2,GH_V100_DEADRAM          /* sonda: cauda fora (DEAD=2)       */
        beq.w   .v37_saida
        .endif
        .if     GH_V100_NOTAIL
        bra.w   .v37_saida
        .endif
        bra.w   .v37_saida_draw
        .else
        movea.l #GH_V86_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v86_um
        movea.l #GH_V86_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v86_um
        .endif
        bra.w   .v37_saida_draw
        .else
.v37_passo:
        movea.l #GH_V37_PL1,%a6
        jsr     .v37_lutador
        movea.l #GH_V37_PL2,%a6
        jsr     .v37_lutador
/* Nao existe CMPI com registrador de endereco no 68000, e %d0..%d7 sao
   destruidos por .v37_rect: o contador passa por %d7 a cada volta e volta para
   %a3, que e o unico registrador que o desenho preserva. */
        move.l  %a3,%d7
        addq.l  #1,%d7
        movea.l %d7,%a3
        cmpi.l  #5,%d7
        bcs.s   .v37_passo
        .endif
.v37_saida_draw:
/* Rastro do pool baixo (para o trim do proximo quadro) e devolve o cursor. */
        move.b  #6,GH_V40_BREAD             /* desenho dos dois lutadores acabou  */
        .if GH_V40_PSTK
        move.l  %sp,%d0                     /* quanta pilha privada usamos        */
        sub.l   #GH_V40_SBOT,%d0
        move.l  %d0,GH_V40_SUSE
        .endif
        move.l  %a1,%d0
        sub.l   #GH_V38_LOW,%d0
        lsr.l   #3,%d0
        cmpi.l  #GH_V38_LOWN,%d0
        bls.s   .v37_plow_ok
        move.l  #GH_V38_LOWN,%d0
.v37_plow_ok:
/* V40 - SOBRA, NAO VARREDURA: limpa apenas os registros que o quadro ANTERIOR
   usou e este nao usou (old > new).  Em regime permanente old == new e o laco
   nem roda, entao o trabalho de apagar desaparece do orcamento do quadro. */
        move.w  GH_V38_PLOW,%d1             /* rastro do quadro anterior        */
        move.w  %d0,GH_V38_PLOW             /* novo rastro                      */
        cmp.w   %d0,%d1
        bls.s   .v37_plow_nada
        sub.w   %d0,%d1                     /* quantos registros sobraram       */
        subq.w  #1,%d1
        move.l  %d0,%d2
        lsl.l   #3,%d2                      /* x 8 bytes por registro           */
        movea.l #GH_V38_LOW,%a0
        adda.l  %d2,%a0
.v37_tail_lp:
        clr.l   (%a0)
        clr.l   4(%a0)
        adda.l  #8,%a0
        dbra    %d1,.v37_tail_lp
.v37_plow_nada:
        move.l  GH_V38_SAVE,%a1
        bra.w   .v37_saida                  /* nao passa pelo apaga-tudo        */
/* V40 - quadro sem desenho (HITBOX desligada, menu aberto ou fora da luta):
   o rastro do ultimo quadro sai UMA vez; depois GH_V38_PLOW vale zero e este
   bloco custa duas instrucoes.  Com MIR=0 existe um banco so, nao ha espelho. */
.v37_saida_off:
        move.b  #5,GH_V40_BREAD             /* quadro sem desenho (off/menu/fora)*/
        .if     GH_V102_FAST
        clr.b   GH_V102_OK                  /* pool varrido: proximo quadro cheio */
        .endif
        .if     GH_V96_ZD2
        move.b  #0,GH_V96_ST1V              /* V96: o rastro foi apagado: os     */
        move.b  #0,GH_V96_ST2V              /*      destinos gravados nao valem  */
        .endif
        move.w  GH_V38_PLOW,%d1
        beq.s   .v37_saida
        clr.w   GH_V38_PLOW
        movea.l #GH_V38_LOW,%a0
.v37_off_lp:
        clr.l   (%a0)
        clr.l   4(%a0)
        adda.l  #8,%a0
        dbra    %d1,.v37_off_lp
.v37_saida:
/* V36: guarda ONDE a fila parou neste quadro.  Vale para os dois caminhos
   (painel do Boxer e so-banner) porque a rotina e chamada na cauda, depois de
   qualquer desenho: %a1 e o primeiro registro livre, ou seja, exatamente o
   fim do que foi escrito.  179 = teto da area; acima disso nao ha o que
   limpar (e o guarda de OBJ_END ja descartou as escritas). */
        move.l  %a1,%d0
        sub.l   #OBJ_FIRST,%d0
        lsr.l   #3,%d0                      /* 8 bytes por registro            */
        cmpi.l  #179,%d0
        bls.s   .v37_prev_ok
        move.l  #179,%d0
.v37_prev_ok:
        move.b  %d0,GH_V37_PREV
.v37_saida_keep:
        .if GH_V40_ODD
/* Saida do quadro que nao redesenhou (GH_V40_ODD): devolve o cursor do jogo e
   deixa o rastro baixo e o pool em paz -- o conteudo de 0x701900 em diante
   continua valendo porque o jogo nao limpa aquela regiao da fila. */
        move.l  GH_V38_SAVE,%a1
        .endif
.v37_saida_fim:
        move.b  #9,GH_V40_BREAD             /* devolvemos o quadro inteiro ao jogo*/
        .if GH_V40_PSTK
        move.l  GH_V40_SVSP,%sp             /* pilha do jogo de volta antes RTS   */
        .endif
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a6
        rts


/* ---------------------------------------------------------------------
   Um lutador.  Entrada %a6 = base do bloco.  Quadro na pilha (16 bytes):
     0=offset da entrada  2=flip  4=base_y  6=posx  8=hbox(long) 12=anim(long)
   Devolve EXATAMENTE 16 bytes.  %d4 (contador) nao e tocado aqui.
   ------------------------------------------------------------------- */
.v37_lutador:
        move.l  0x001a(%a6),-(%sp)         /* roteiro do frame de animacao    */
        move.l  0x0034(%a6),-(%sp)         /* tabelas de caixa do personagem  */
        cmpi.l  #0x00100000,(%sp)
        bcs.w   .v37_l_pop2
        cmpi.l  #0x00400000,(%sp)
        bcc.w   .v37_l_pop2
        cmpi.l  #0x00100000,4(%sp)
        bcs.w   .v37_l_pop2
        cmpi.l  #0x00400000,4(%sp)
        bcc.w   .v37_l_pop2
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0             /* x ja em coordenada de tela      */
        move.w  %d0,-(%sp)
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0                   /* 224 + 15: origem do y do jogo   */
        add.w   GH_V37_TOP,%d0
        move.w  %d0,-(%sp)                 /* base_y                          */
        moveq   #0,%d0
        move.b  0x0012(%a6),%d0            /* flip_x (1 = virado para a esq)  */
        move.w  %d0,-(%sp)
        move.w  #0,-(%sp)                  /* offset da entrada na tabela     */
.v37_e_loop:
        movea.l #GH_V37_TBL,%a0
        adda.w  (%sp),%a0
/* %a3 = passada corrente (0..4).  A tabela tem 7 entradas de 16 bytes e cada
   uma carrega o NUMERO da passada em +8: a passada desenha tudo o que e do seu
   tipo (a passada 1 desenha os tres vulneros, por exemplo) e pula o resto.
   MOVE nao mexe nas flags do 68000 (so MOVEQ/EXT/CLR/TST/CMP), entao nenhum
   teste aqui depende de bandeira de move.  ATENCAO: o numero da passada e a
   WORD em +8 (o byte em +11 e o slot de cor), entao o comparador tem de ser
   CMP.W - com CMP.L o valor lido seria (passada<<16)|slot e nenhuma passada
   acima de zero casava com %a3 (medido: zero tracos na fila, PREV sem o
   acressimo das caixas). */
        move.l  %a3,%d7
        cmp.w   8(%a0),%d7
        bne.w   .v37_e_next
        .if GH_V100_ABL
        neg.l   %d7
        addi.l  #7,%d7                     /* btst em memoria testa BYTE: bit 7-p*/
        btst.l  %d7,GH_V100_ABLRAM+3       /* sonda: passada ablada nao desenha */
        beq.s   .v37_e_ok1
        addq.l  #1,GH_V100_HIS+64          /* sonda: ablacoes aceitas            */
        bra.w   .v37_e_next
.v37_e_ok1:
        .endif
.v37_e_entrada:
        addq.b  #1,GH_V38_C1
        moveq   #0,%d6
        move.b  11(%a0),%d6                /* slot de cor desta entrada        */
        moveq   #0,%d1
        move.b  7(%a0),%d1                 /* tipo: 0 ROM, 1 agarravel, 2 alcance */
        tst.b   7(%a0)                     /* MOVE nao setea flags: o teste e   */
                                           /* obrigatorio antes do bne          */
        bne.w   .v37_e_ram
/* ---- tipo 0: caixa apontada pela tabela na ROM do personagem ---- */
        move.l  12(%sp),%a5                /* anim                            */
        moveq   #0,%d5
        move.b  3(%a0),%d5                 /* desloc do id no frame (byte baixo) */
        move.b  (%a5,%d5.w),%d5            /* id das caixas neste frame        */
        tst.b   %d5
        beq.w   .v37_e_next                /* id 0 = sem caixa neste frame     */
        movea.l 8(%sp),%a5                 /* hbox                            */
        move.w  (%a0),%d1                  /* onde mora o offset da tabela     */
        move.w  (%a5,%d1.w),%d1            /* offset da tabela, relativo a hbox */
        ext.l   %d1
        adda.l  %d1,%a5
        moveq   #0,%d1
        move.b  5(%a0),%d1                 /* shift do espaco (2 ou 4)         */
        lsl.l   %d1,%d5                    /* indice = id << shift             */
        adda.l  %d5,%a5                    /* %a5 = PARAMETROS da caixa        */
        bsr.w   .v38_linha                 /* %a4 = linha de paleta do slot    */
        bmi.w   .v37_e_next                /* sem linha livre: nao desenha     */
        moveq   #0,%d0
        move.b  (%a5),%d0                  /* vx                              */
        ext.w   %d0
        tst.w   14(%a0)                    /* entrada de golpe?               */
        beq.s   .v37_vx_ok
        moveq   #0,%d5
        move.b  5(%a5),%d5                 /* byte "longe"                    */
        cmpi.b  #0x80,%d5
        bcs.s   .v37_vx_ok
        neg.w   %d5
        move.w  %d5,%d0                    /* vx = -longe (Dhalsim)           */
.v37_vx_ok:
        moveq   #0,%d1
        move.b  1(%a5),%d1                 /* vy                              */
        ext.w   %d1
        moveq   #0,%d2
        move.b  2(%a5),%d2                 /* rx                              */
        moveq   #0,%d3
        move.b  3(%a5),%d3                 /* ry                              */
        tst.w   2(%sp)                     /* flip                            */
        beq.s   .v37_cx_ok
        neg.w   %d0
.v37_cx_ok:
        add.w   6(%sp),%d0                 /* %d0 = cx                        */
        move.w  4(%sp),%d6
        sub.w   %d1,%d6                    /* %d6 = cy                        */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* %d1 = L                         */
        add.w   %d2,%d0                    /* %d0 = R                         */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* %d2 = T                         */
        add.w   %d3,%d6                    /* %d6 = B                         */
        bra.w   .v37_e_desenha
/* ---- tipo 1: AGARRAVEL.  Os parametros nao estao na ROM: o jogo escreve o
   raio no bloco RAM do lutador (+0x6C hrad, +0x6E vrad).  A caixa e ANCADA NO
   PE: L=x-hrad R=x+hrad T=pe-vrad B=pe, sem offset de animacao.  As guardas e a
   troca de cor no ar sao as do viewer do FightCade (Sako.lua 1288..1311). ---- */
.v37_e_ram:
        cmpi.b  #1,%d1
        bne.w   .v37_e_thr
        move.l  12(%sp),%a5
        tst.b   8(%a5)                     /* sem vulnero algum, o boneco nao e */
        bne.s   .v37_e_t0                  /* agarravel: e a guarda do script   */
        tst.b   9(%a5)
        bne.s   .v37_e_t0
        tst.b   0x0a(%a5)
        beq.w   .v37_e_next
.v37_e_t0:
        moveq   #0,%d2
        move.b  3(%a6),%d2                 /* modo do personagem              */
        cmpi.b  #0x0e,%d2
        beq.w   .v37_e_next
        cmpi.b  #0x14,%d2
        beq.w   .v37_e_next
        tst.b   0x143(%a6)
        bne.w   .v37_e_next
        tst.b   0x1a1(%a6)
        bne.w   .v37_e_next
        tst.b   0x1bf(%a6)
        bne.w   .v37_e_next
        tst.b   0x181(%a6)                 /* no ar -> slot+1 = linha escura    */
        beq.s   .v37_e_t1
        addq.l  #1,%d6
.v37_e_t1:
        bsr.w   .v38_linha
        bmi.w   .v37_e_next
        moveq   #0,%d2
        move.w  0x6c(%a6),%d2              /* hrad                            */
        tst.w   %d2
        beq.w   .v37_e_next
        moveq   #0,%d3
        move.w  0x6e(%a6),%d3              /* vrad                            */
        tst.w   %d3
        beq.w   .v37_e_next
        move.w  6(%sp),%d0                 /* posx de tela                    */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* L = x - hrad                    */
        add.w   %d2,%d0                    /* R = x + hrad                    */
        move.w  4(%sp),%d6                 /* pe = base_y -> B                */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* T = pe - vrad                   */
        bra.w   .v37_e_desenha
/* ---- tipo 2: ALCANCE DO AGARRAO.  Quatro words no bloco do lutador:
   +0x64 hval (com sinal), +0x66 vval (com sinal), +0x68 hrad, +0x6A vrad.
   O jogo so preenche no quadro em que TESTA o agarrao; fora disso os quatro
   sao zero e a caixa amarela nao aparece - igual ao FightCade.  Geometria
   identica a dos golpes (hval vira para tras quando o boneco esta de costas).
   NAO zeramos os campos depois de ler: quem limpa e o proprio jogo. ---- */
.v37_e_thr:
/* V38.3 - A CAIXA AMARELA FICA VIVA ENQUANTO O AGARRAO ESTA ATIVO.
   O jogo so preenche +0x64..+0x6A no quadro em que TESTA o agarrão (igual ao
   POF: ele le e zeroa), entao sem isto a caixa dava um pisca de 1 quadro.
   Guardamos as quatro words por LUTADOR (recorde de 16 bytes em GH_V38_YSAV;
   P1 em +0, P2 em +16, porque os blocos distam 0x400) e mantemos o retangulo
   por mais GH_V38_YTMR=30 quadros, reposicionando a cada quadro com o posx/pe
   vivos - assim a caixa acompanha o boneco durante o agarrão e nao fica
   colada no lugar antigo.  Campo vivo = recarrega a trava; campo zero e
   trava zerada = nao desenha nada. */
        move.l  %a6,%d7
        sub.l   #GH_V37_PL1,%d7
        lsr.l   #8,%d7                       /* LICAO 68000: shift imediato e  */
        lsr.l   #2,%d7                       /* 1..8, entao 10 vira 8+2         */
        lsl.l   #4,%d7                       /* recorde de 16 bytes             */
        movea.l #GH_V38_YSAV,%a5
        adda.l  %d7,%a5
        move.w  0x64(%a6),%d0
        move.w  0x66(%a6),%d1
        move.w  0x68(%a6),%d2
        move.w  0x6a(%a6),%d3
        tst.w   %d0
        bne.s   .v37_e_thcar
        tst.w   %d1
        bne.s   .v37_e_thcar
        tst.w   %d2
        bne.s   .v37_e_thcar
        tst.w   %d3
        bne.s   .v37_e_thcar
        tst.b   GH_V38_YTMR(%a5)             /* nada vivo: a trava ainda vale?   */
        beq.w   .v37_e_next
        subq.b  #1,GH_V38_YTMR(%a5)
        move.w  GH_V38_YHVAL(%a5),%d0
        move.w  GH_V38_YHVAL+2(%a5),%d1
        move.w  GH_V38_YHVAL+4(%a5),%d2
        move.w  GH_V38_YHVAL+6(%a5),%d3
        bra.s   .v37_e_th0
.v37_e_thcar:
        move.w  %d0,GH_V38_YHVAL(%a5)
        move.w  %d1,GH_V38_YHVAL+2(%a5)
        move.w  %d2,GH_V38_YHVAL+4(%a5)
        move.w  %d3,GH_V38_YHVAL+6(%a5)
        move.b  #30,GH_V38_YTMR(%a5)
.v37_e_th0:
        bsr.w   .v38_linha
        bmi.w   .v37_e_next
        tst.w   2(%sp)
        beq.s   .v37_th_cx
        neg.w   %d0
.v37_th_cx:
        add.w   6(%sp),%d0                 /* cx = posx + hval (espelhado)     */
        move.w  4(%sp),%d6
        sub.w   %d1,%d6                    /* cy = pe - vval                   */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* L                                */
        add.w   %d2,%d0                    /* R                                */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* T                                */
        add.w   %d3,%d6                    /* B                                */
/* ---- desenha: a ordem das empilhagens e L,R,T,B porque .v37_rect le
   4=B 6=T 8=R 10=L depois do jsr empurrar 4. ---- */
.v37_e_desenha:
/* Ordem das empilhagens: o jsr empurra 4, entao para .v37_rect ler
   4=B 6=T 8=R 10=L a ordem de empilhagem TEM de ser L,R,T,B (o ultimo byte
   empilhado fica em 4(%sp) do callee).  Empilhar B,T,R,L invertia tudo e o
   retangulo saia de cabeca para baixo: 1 traco por borda (rec=4). */
        addq.b  #1,GH_V38_C2
        move.w  %d1,-(%sp)                 /* L                               */
        move.w  %d0,-(%sp)                 /* R                               */
        move.w  %d2,-(%sp)                 /* T                               */
        move.w  %d6,-(%sp)                 /* B                               */
        jsr     .v37_rect
        adda.l  #8,%sp
.v37_e_next:
        move.w  (%sp),%d0
        addi.w  #16,%d0
        move.w  %d0,(%sp)
        cmpi.w  #112,%d0                   /* 7 entradas de 16 bytes          */
        bcs.w   .v37_e_loop
        adda.l  #16,%sp                    /* entry+flip+basey+posx (8) +     */
                                           /* hbox+anim (8) = 16, exatos      */
        rts
.v37_l_pop2:
        adda.l  #8,%sp                     /* so descartar anim + hbox        */
        rts


/* Lacos do carimbo: gravam SO o longword de coordenada em (%a1), pulam os 4
   bytes de code/attr (estao la do quadro anterior e nao mudaram), somam o passo
   de 16 px no campo certo e repetem ate %a2 zerar.  %a2 = n-1 (n = nt-1 ou
   nv-1 azulejos inteiros).  %d5/%d6 guardam nt/nv, entao o passo e imediato. */

/* V83 - PWRITE: escreve um long e, se a sonda GH_V83_NOWRITE estiver ligada,
   desfaz o avanco do cursor.  Serve para ablacionar S6 a ESCRITA das arestas
   assadas (.v46_hline/.v46_vline), que sao o caminho real do build de entrega:
   o WREC nao e usado por elas, por isso a primeira tentativa da sonda nao mudou
   rec nem MED.  Com GH_V83_PROBE=0 o macro e um move.l puro, identico a entrega. */
.macro  PWRITE v
        .if GH_V83_PROBE
        move.l  \v,(%a1)+
        .if GH_V86_OK
        move.l  \v,(%a2)+
        .endif
        tst.b   GH_V83_NOWRITE
        beq.s   pw83fim\@
        subq.l  #4,%a1
pw83fim\@:
        .else
        move.l  \v,(%a1)+
        .if GH_V86_OK
/* V86 - ESPELHO.  Copiar os registros de volta LENDO o pool nao vale: a V81 ja
   tinha provado que a leitura da fila devolve ZERO enquanto o banco esta
   inativo, e o dump desta rodada fechou o diagnostico -- no chip novo o bloco tinha
   `nrec=40` e `ass=a500` mas os 40 registros gravados eram TODOS ZERO, porque
   .v86_store lia 0x701900 depois de escrever (por isso `rec` caia 233 -> 154).
   Entao quem desenha entrega o long tambem para (%a2)+, que mora apontando
   para o bloco deste lutador.  Custo: um store por long, e SO nos quadros que
   recalculam (em quadro de acerto .v37_rect nem roda).  %a2 e o registrador
   morto deste build (GH_V40_MIR=0 => o espelho GH_V38_LOWB nunca e escrito);
   a base do bloco fica guardada em GH_V86_CURBLK porque %a2 vira o cursor. */
        move.l  \v,(%a2)+
        .endif
        .endif
.endm

.macro  SRUNX
.v40f_lx\@:
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        addi.l  #0x100000,%d7               /* +16 no x (campo alto)            */
        dbra    %d4,.v40f_lx\@
.endm

.macro  SRUNY
.v40f_ly\@:
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        addi.l  #16,%d7                    /* +16 no y (campo baixo)           */
        dbra    %d4,.v40f_ly\@
.endm

/* Retangulo.  Args na pilha do CHAMADOR: 4=B 6=T 8=R 10=L (jsr empurra 4).
   Os quatro valores clampados voltam para a pilha, e cada linha re-le de la:
   assim nenhum registrador de borda e destruido pelo laco anterior. */
.v37_rect:
/* V40f - CARIMBO.  Slot = ordem desta chamada de rect no quadro (ate 14: 5
   passadas x 2 lutadores; cada passada so desenha as entradas do seu tipo).
   %a0 = ponteiro da sombra e %a5 = inicio deste retangulo no pool; os dois
   valem ate a saida em QUALQUER caminho, inclusive os rejeitados. */
        movea.l #GH_V40_SHA,%a0
        moveq   #0,%d7
        move.b  GH_V40_SLOT,%d7
        addq.b  #1,GH_V40_SLOT
        lsl.l   #4,%d7
        adda.l  %d7,%a0
        move.l  %a1,%a5                    /* onde este retangulo comeca        */
        move.w  10(%sp),%d0                /* L                               */
        move.w  8(%sp),%d1                 /* R                               */
        move.w  6(%sp),%d2                 /* T                               */
        move.w  4(%sp),%d3                 /* B                               */
        .if     GH_V37_INSET
        addi.w  #GH_V37_INSET,%d0          /* caixa exclusiva: o traco entra  */
        subi.w  #GH_V37_INSET,%d1          /* GH_V37_INSET px POR DENTRO da   */
        addi.w  #GH_V37_INSET,%d2          /* borda que a tabela da           */
        subi.w  #GH_V37_INSET,%d3
        .endif
        .if     GH_V86_OK
/* V86 - coletor do bbox NAO CLAMPADO deste lutador (roda so quando o caminho
   cheio esta desenhando, marca GH_V86_BB+GH_V86_ACT = 1).  Quatro comparacoes
   e no maximo quatro stores, sem registrador nenhum de scratch: %d0..%d3 sao
   justamente L,R,T,B e o restante do retangulo continua igual.
   Porque o bbox sozinho ja prova a ausencia de clamp E de rejeicao:
     clamp   L<0 -> minL<0 | R>383 -> maxR>383 | T<0 -> minT<0 | B>223 -> maxB>223
     rejeicao R<0 => L<=R<0 cai em minL; B<0 => T<=B<0 cai em minT;
              L>383 => R>=L>383 cai em maxR; T>223 => B>=T>223 cai em maxB.
   Entao bloco marcado como "pode deslocar" so existe quando o quadro gravado
   nao encostou em nenhuma borda, e a translacao e exata. */
        tst.b   GH_V86_BB+GH_V86_ACT
        beq.s   .v86_bb_fim
        cmp.w   GH_V86_BB+0,%d0
        blt.s   .v86_bb_l
        bra.s   .v86_bb_r
.v86_bb_l:
        move.w  %d0,GH_V86_BB+0
.v86_bb_r:
        cmp.w   GH_V86_BB+2,%d1
        bgt.s   .v86_bb_r1
        bra.s   .v86_bb_t
.v86_bb_r1:
        move.w  %d1,GH_V86_BB+2
.v86_bb_t:
        cmp.w   GH_V86_BB+4,%d2
        blt.s   .v86_bb_t1
        bra.s   .v86_bb_b
.v86_bb_t1:
        move.w  %d2,GH_V86_BB+4
.v86_bb_b:
        cmp.w   GH_V86_BB+6,%d3
        bgt.s   .v86_bb_b1
        bra.s   .v86_bb_fim
.v86_bb_b1:
        move.w  %d3,GH_V86_BB+6
.v86_bb_fim:
        .endif
        tst.w   %d1
        bmi.w   .v37_rect_out              /* R < 0: caixa a esquerda da tela */
        tst.w   %d3
        bmi.w   .v37_rect_out              /* B < 0                           */
        cmpi.w  #383,%d0
        bgt.w   .v37_rect_out              /* L > 383                         */
        cmpi.w  #223,%d2
        bgt.w   .v37_rect_out              /* T > 223                         */
        tst.w   %d0                        /* SEM este tst, L vira 0 sempre   */
        bge.s   .v37_rc1
        moveq   #0,%d0
.v37_rc1:
        cmpi.w  #383,%d1
        ble.s   .v37_rc2
        move.w  #383,%d1
.v37_rc2:
        tst.w   %d2
        bge.s   .v37_rc3
        moveq   #0,%d2
.v37_rc3:
        cmpi.w  #223,%d3
        ble.s   .v37_rc4
        move.w  #223,%d3
.v37_rc4:
        move.w  %d0,10(%sp)
        move.w  %d1,8(%sp)
        move.w  %d2,6(%sp)
        move.w  %d3,4(%sp)
        .if     GH_V40_MIR == 0 && GH_V46_BAKED == 0
/* Se a FORMA nao mudou (mesmos W, H e attr), o mesmo azulejo cai no MESMO
   offset do pool todo quadro, porque o cursor do pool recomeca no mesmo ponto.
   Entao reescrevemos so o longword da coordenada nesses offsets (~36 ciclos)
   em vez de refazer a geometria e gravar os dois longwords (~160).  Exigencias:
   knob GH_V40_NOST livre, nrec > 0 na sombra, W/H/attr iguais e %a1 batendo com
   o start gravado - se algum retangulo anterior mudou de contagem, os offsets
   deslocaram e o carimbo e invalido (cai no caminho cheio, que reescreve tudo e
   revalida a sombra na saida).  O teto do pool nao e checado aqui: os mesmos
   offsets do quadro anterior ja cabiam.  %d5 = nt, %d6 = nv e %a2 = contador. */
        tst.b   GH_V40_NOST
        bne.w   .v40f_full
        cmpi.w  #0xa5a5,14(%a0)              /* V40f: marcador: sombra intacta  */
        bne.w   .v40f_full
        cmpi.w  #0,10(%a0)                 /* nrec do ultimo quadro            */
        beq.w   .v40f_full
        move.w  %d1,%d5
        sub.w   %d0,%d5                    /* W = R-L                          */
        ext.l   %d5
        cmp.w   4(%a0),%d5
        bne.w   .v40f_full
        move.w  %d3,%d6
        sub.w   %d2,%d6                    /* H = B-T                          */
        ext.l   %d6
        cmp.w   6(%a0),%d6
        bne.w   .v40f_full
        move.w  %a4,%d7
        cmp.w   8(%a0),%d7                 /* mesma linha de paleta            */
        bne.w   .v40f_full
        cmpa.l  12(%a0),%a1                /* pool comecando no mesmo lugar    */
        bne.w   .v40f_full
        addq.w  #1,GH_V40_CNT              /* V40f: carimbo ACERTOU            */
        addi.l  #16,%d5
        lsr.l   #4,%d5                     /* nt = (W+16)>>4, por borda H      */
        addi.l  #16,%d6
        lsr.l   #4,%d6                     /* nv = (H+16)>>4, por borda V      */
/* ---- borda de CIMA: x = L+64 passo 16 (nt-1 inteiros), y = T+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7                /* prioridade 7, como no WREC       */
        swap    %d7
        move.w  %d2,%d7
        addq.w  #1,%d7
        move.l  %d5,%d4                    /* %d4 = contador (ninguem o le)    */
        subq.l  #2,%d4                     /* dbra roda nt-1 vezes             */
        bmi.w   .v40f_top1
        SRUNX
.v40f_top1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #49,%d7                    /* rabo alinhado na direita: R-15+64 */
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- borda de BAIXO: mesmos x, y = B+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d5,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_bot1
        SRUNX
.v40f_bot1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #49,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- lateral ESQUERDA: x = L+64, obj_y = T+16 passo 16, rabo em B+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addi.w  #16,%d7
        move.l  %d6,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_lef1
        SRUNY
.v40f_lef1:
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- lateral DIREITA: x = R+64, mesmos y ---- */
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addi.w  #16,%d7
        move.l  %d6,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_rig1
        SRUNY
.v40f_rig1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        bra.w   .v37_rect_out              /* carimbo feito: so atualiza sombra */
.v40f_full:
        addq.w  #1,GH_V40_CNT+2            /* V40f: caminho cheio           */
        .endif
/* V37b: NUNCA desenha meio retangulo.  Medido na fila (mame_v37_fila.lua +
   fila_v37.py): com o painel do Boxer ligado (HUD=1) o traco parava no meio da
   LATERAL - v37c1 soco1 tinha V[13] onde eram 24, e o retangulo do boneco
   distante ficava aberto de um lado.  Isso e o "nao fecha um retangulo
   perfeito" que o usuario viu, e e OUTRA causa alem do rabo de 16 px.
   entao: cada azulejo cobre 16 px e cada lado custa EXATAMENTE ceil(px/16) =
   (px+15)>>4 azulejos - conferido contra os lacos novos (largura 43 -> 3 =
   ceil(43/16); largura 16 -> 1; largura 15 -> 1 pelo rabo).  Comparamos esse
   custo com o ESPACO que resta na fila,
   (GH_V37_LIMIT - %a1)/8.  Se nao cabe INTEIRO, nao desenha nada dele:
   a fila nunca estoura e todo contorno que aparece esta fechado.
   %d5/%d6/%d7 sao arranho aqui; %d5 e o numero do azulejo e e recarregado
   logo abaixo, e %d7 NAO pode ser usado depois (vai para dentro de .v37_put). */
        move.l  GH_V38_LIM,%d7              /* teto CORRENTE (pool baixo V38)  */
        sub.l   %a1,%d7
        bcs.w   .v37_rect_out             /* %a1 ja passou do teto: nada      */
        lsr.l   #3,%d7                    /* registros livres ate o teto       */
        .if     GH_V46_BAKED
/* Com as faixas assadas o retangulo inteiro cabe em GH_V46_COST registros, seja
   qual for o tamanho (bordas de ate 240 px / 96 px por registro).  A formula
   velha contava UM azulejo por 16 px, que e o custo real do caminho antigo. */
        moveq   #GH_V46_COST,%d6
        .else
        move.w  %d1,%d6
        sub.w   %d0,%d6
        addi.w  #16,%d6                   /* (R-L+1)+15                        */
        lsr.w   #4,%d6                    /* ceil(largura/16)                  */
        add.w   %d6,%d6                   /* duas linhas                       */
        move.w  %d6,%d5
        move.w  %d3,%d6
        sub.w   %d2,%d6
        addi.w  #16,%d6                   /* (B-T+1)+15                        */
        lsr.w   #4,%d6                    /* ceil(altura/16)                   */
        add.w   %d6,%d6                   /* duas colunas                      */
        add.w   %d5,%d6                   /* custo total do retangulo          */
        .endif
        cmp.w   %d7,%d6
        bgt.w   .v37_rect_out
        addq.b  #1,GH_V38_C3
        move.l  #GH_V37_TH,%d5             /* ---- borda de cima ----          */
        move.w  10(%sp),%d0
        move.w  8(%sp),%d6
        move.w  6(%sp),%d2
        .if     GH_V46_BAKED
        jsr     .v46_hline
        .else
        jsr     .v37_hline
        .endif
        move.l  #GH_V37_TH,%d5             /* V40e: o laco deixou o ATTR em %d5 */
        move.w  10(%sp),%d0                /* ---- borda de baixo ----         */
        move.w  8(%sp),%d6
        move.w  4(%sp),%d2
        .if     GH_V46_BAKED
        jsr     .v46_hline
        .else
        jsr     .v37_hline
        .endif
        move.l  #GH_V37_TV,%d5             /* ---- lateral esquerda ----       */
        move.w  10(%sp),%d0
        move.w  6(%sp),%d2
        move.w  4(%sp),%d6
        .if     GH_V46_BAKED
        jsr     .v46_vline
        .else
        jsr     .v37_vline
        .endif
        move.l  #GH_V37_TV,%d5             /* V40e: idem, senao a lateral usa   */
                                           /* o attr como azulejo = XADREZ      */
        move.w  8(%sp),%d0                 /* ---- lateral direita ----        */
        move.w  6(%sp),%d2
        move.w  4(%sp),%d6
        .if     GH_V46_BAKED
        jsr     .v46_vline
        .else
        jsr     .v37_vline
        .endif
.v37_rect_out:
/* V40f - atualiza a sombra desta chamada.  Vale para os DOIS caminhos (cheio e
   carimbado) e para o retangulo rejeitado: nrec = 0 desliga o carimbo do slot
   ate algo ser desenhado ali de novo.  Le L,R,T,B da pilha porque os lacos
   destroem %d0..%d3. */
        move.l  %a1,%d7
        sub.l   %a5,%d7
        lsr.l   #3,%d7                     /* registros escritos neste rect     */
        move.w  %d7,10(%a0)                /* nrec                             */
        move.w  #0xa5a5,14(%a0)             /* V40f: vale a partir de agora     */
        move.w  8(%sp),%d7
        sub.w   10(%sp),%d7
        move.w  %d7,4(%a0)                 /* W                                */
        move.w  4(%sp),%d7
        sub.w   6(%sp),%d7
        move.w  %d7,6(%a0)                 /* H                                */
        move.w  %a4,%d7
        move.w  %d7,8(%a0)                 /* attr                             */
        move.l  %a5,12(%a0)                /* start no pool                    */
        rts

/* Horizontal: %d0 = x inicial, %d6 = x final, %d2 = y de TELA, %d5 = tile.
   O azulejo 0xF273 pinta a linha 15 -> obj_y = Y + 1, e pinta 16 COLUNAS:
   [X, X+15].  V37b (pedido do usuario: "as linhas nao fecham um retangulo
   perfeito, tem umas linhas passando"): o laco antigo ia ate x <= R, mas o
   azulejo de x = R pinta R..R+15, ou seja, ate 15 px FORA da caixa do lado
   direito - era exatamente o rabinho que aparecia.  Agora:
     - azulejo enquanto couber inteiro (x <= R-15);
     - o rabo (< 16 px) e desenhado por UM azulejo alinhado na DIREITA
       (x = R-15), entao o limite da frente da caixa fica exato e a sobra, se
       houver, vaza para TRAZ (dentro do boneco), nunca para o alcance;
     - caixa mais estreita que 16 px: um azulejo so, tambem alinhado na
       direita.  Nao existe azulejo de linha mais curto que 16 px nesta
       folha (varrido na V33/V34), entao o escolha e entre vazar atras ou
       ficar sem a borda; vazamos atras, que e o lado que nao enganha.
   Nenhum pixel desenhado passa de R agora.
   AVISO DE REGISTRADOR: .v37_put USA %d7 como registrador temporario
   (move.w %d0,%d7 / ori.w #0xe000,%d7), entao NENHUM laco que chama .v37_put
   pode guardar nada em %d7 - a primeira versao deste conserto guardou o teto
   do laco ali e o limite virou 0xE147: o laco rodava ate estourar a fila e as
   bordas saiam pela metade (medido: borda 129/264 em vez de 264/264).  O laco
   novo testa ANTES de desenhar ("x+15 <= R?"), entao nao precisa de segundo
   registrador nenhum - e o caso "mais estreito que 16 px" cai sozinho no
   rabo, desenhando um azulejo alinhado na direita.  */
/* V40c - WREC: grava UM registro de objeto (8 bytes) com o minimo de ciclos.
   Antes cada azulejo pagava jsr+rts (28) + cmpa.l contra o teto (24) + quatro
   move.w separados (52) = ~196 ciclos.  O registro e [x,y,code,attr] contíguo
   -> DOIS move.l com auto-incremento + montagem em registrador = ~72 ciclos.
   O teto nao e checado aqui porque .v37_rect ja mede o custo do retangulo
   INTEIRO antes de desenhar (guarda atomica da V37b) e porque o teto do pool
   baixo (GH_V38_LOWM - GH_V38_LOW = 224 registros) nunca deixa o contador de
   byte estourar.  Só mexe em %d7: %d2 continua livre para o laco vertical.
   Com GH_V40_MIR != 0 cai no caminho velho (.v37_put), que espelha os bancos. */
.macro  WREC
        .if GH_V40_MIR
        jsr     .v37_put
        .elseif GH_V83_PROBE
/* V83: corpo separado para nao deslocar nada do chip de entrega.  Os ramos sao
   .w porque o bloco da sonda empurra o rotulo de saida para longe do .s. */
        cmpa.l  GH_V38_LIM,%a1
        bcc.w   wkp\@
        move.l  %d0,%d7
        swap    %d7
        ori.l   #0xe0000000,%d7
        move.w  %d1,%d7
        tst.b   GH_V83_NOWRITE           /* V83: ablacao so da ESCRITA          */
        bne.w   wk83\@
        move.l  %d7,(%a1)+
        move.w  %d3,(%a1)+               /* code                               */
        move.w  %d5,(%a1)+               /* attr                               */
        addq.b  #1,%d4
        bra.w   wkp\@
wk83\@:
        addq.l  #8,%a1                   /* o pool avanca igual, so nao gravou  */
        addq.b  #1,%d4
wkp\@:
        .else
        cmpa.l  GH_V38_LIM,%a1           /* V40e: GUARDA DE TETO DE VOLTA      */
        bcc.s   wk\@                     /* (a V40c sem ela passou azulejo     */
        move.l  %d0,%d7                  /* pra fora do pool e deu sombra no    */
        swap    %d7                      /* menu - visto a olho pelo usuario)   */
        ori.l   #0xe0000000,%d7
        move.w  %d1,%d7
        move.l  %d7,(%a1)+
        move.l  %d3,%d7
        swap    %d7
        move.w  %d5,%d7
        move.l  %d7,(%a1)+
        addq.b  #1,%d4
wk\@:
        .endif
.endm


.v37_hline:
        addi.w  #64,%d0                    /* obj_x = screen_x + 64           */
        addi.w  #64,%d6
        move.w  %d5,%d3
        move.w  %a4,%d5                    /* V40c: put le o attr em %d5      */
        move.w  %d2,%d1
        addq.w  #1,%d1                     /* obj_y fixo no laco              */
        .if GH_V40_BLK > 1
        ori.w   #((GH_V40_BLK - 1) * 256),%d5   /* nx = BLK                      */
.v37_hl_blk:
        move.w  %d0,%d2                    /* x + 16*BLK - 1 <= R ?           */
        addi.w  #(16 * GH_V40_BLK - 1),%d2
        cmp.w   %d6,%d2
        bgt.s   .v37_hl_blk_fim
        WREC
        addi.w  #(16 * GH_V40_BLK),%d0
        bra.s   .v37_hl_blk
.v37_hl_blk_fim:
        move.w  %a4,%d5                    /* volta ao attr sem bloco         */
        .endif
.v37_hl_lp:
        .if GH_V40_LEAN && GH_V40_MIR == 0
        moveq   #0,%d7
        move.w  %d3,%d7
        swap    %d7                        /* code no alto                    */
        move.l  %d5,%d2
        andi.l  #0x0000ffff,%d2
        or.l    %d2,%d7
        move.l  %d7,%d5                    /* %d5 = (code<<16)|attr, pra sempre
                                              nesta linha; word baixo = attr   */
        moveq   #0,%d2
        move.w  %d6,%d2
        move.l  %d2,%d6                    /* R sem lixo na metade alta       */
        moveq   #0,%d2
        move.w  %d0,%d2
        move.l  %d2,%d0                    /* x idem                          */
        moveq   #0,%d7
        move.w  %d0,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d1,%d7                    /* %d7 = long (x|0xe000, obj_y)    */
        move.l  %d6,%d2
        sub.l   %d0,%d2                    /* d = R - x                       */
        bcs.w   .v37_hl_rabo               /* R < x: so o rabo, se couber     */
        addq.l  #1,%d2
        lsr.l   #4,%d2                     /* n = (d+1)/16 = azulejos inteiros */
        beq.w   .v37_hl_rabo
        move.l  %d2,%d4
        subq.l  #1,%d4                     /* dbra faz n-1 voltas             */
.v40k_hl_lp:
        cmpa.l  #GH_V38_LOWM,%a1           /* teto imediato: nao le RAM       */
        bcs.s   .v40k_hl_w
        bra.s   .v40k_hl_p
.v40k_hl_w:
        move.l  %d7,(%a1)+
        move.l  %d5,(%a1)+
        addi.l  #0x00100000,%d7            /* +16 px no campo x              */
.v40k_hl_p:
        dbra    %d4,.v40k_hl_lp
        move.l  %d7,%d0                    /* x do proximo azulejo            */
        swap    %d0
        andi.w  #0x1fff,%d0                /* fora as flags de prioridade     */
        bra.w   .v37_hl_rabo
        .else
        move.w  %d0,%d2                    /* %d2 virou arranho: o y ja esta  */
        addi.w  #15,%d2                    /* em %d1 (obj_y)                  */
        cmp.w   %d6,%d2                    /* x + 15 <= R ? azulejo cabe      */
        bgt.s   .v37_hl_rabo
        WREC
        addi.w  #16,%d0
        bra.s   .v37_hl_lp
        .endif
.v37_hl_rabo:
        cmp.w   %d6,%d0                    /* x <= R ? ainda falta borda      */
        bgt.s   .v37_hl_fim
        move.w  %d6,%d0                    /* rabo alinhado na direita        */
        subi.w  #15,%d0
        WREC
.v37_hl_fim:
        rts

/* Vertical: %d0 = x de TELA, %d2 = y CORRENTE de tela, %d6 = y final, %d5.
   O azulejo 0xF2A8 pinta a coluna 0 em 16 linhas ([Y, Y+15]) -> obj_y = Y+16.
   Mesmo conserto do horizontal: o ultimo azulejo comecava em y <= B e pintava
   ate y+15, o traco pendurado embaixo do boneco.  Agora anda enquanto couber
   inteiro (y <= B-15) e fecha com um azulejo alinhado em BAIXO (y = B-15);
   caixa mais baixa que 16 px ganha um azulejo so, alinhado embaixo (a sobra
   vaza para CIMA, por dentro do boneco, nunca para baixo do pe). */
.v37_vline:
        addi.w  #64,%d0
        move.w  %d5,%d3
        move.w  %a4,%d5                    /* V40c: put le o attr em %d5      */
        .if GH_V40_BLK > 1
        ori.w   #((GH_V40_BLK - 1) * 4096),%d5   /* ny = BLK                    */
.v37_vl_blk:
        move.w  %d2,%d1                    /* y + 16*BLK - 1 <= B ?           */
        addi.w  #(16 * GH_V40_BLK - 1),%d1
        cmp.w   %d6,%d1
        bgt.s   .v37_vl_blk_fim
        move.w  %d2,%d1
        addi.w  #16,%d1                    /* obj_y = y + 16                  */
        WREC
        addi.w  #(16 * GH_V40_BLK),%d2
        bra.s   .v37_vl_blk
.v37_vl_blk_fim:
        move.w  %a4,%d5                    /* volta ao attr sem bloco         */
        .endif
.v37_vl_lp:
        .if GH_V40_LEAN && GH_V40_MIR == 0
        moveq   #0,%d7
        move.w  %d3,%d7
        swap    %d7
        move.l  %d5,%d1
        andi.l  #0x0000ffff,%d1
        or.l    %d1,%d7
        move.l  %d7,%d5                    /* (code<<16)|attr                 */
        moveq   #0,%d1
        move.w  %d0,%d1
        move.l  %d1,%d0                    /* x obj limpo                     */
        moveq   #0,%d1
        move.w  %d6,%d1
        move.l  %d1,%d6                    /* B limpo                         */
        moveq   #0,%d1
        move.w  %d2,%d1
        move.l  %d1,%d4                    /* y de tela, limpo e guardado     */
        moveq   #0,%d7
        move.w  %d0,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d4,%d7
        addi.w  #16,%d7                    /* obj_y = y + 16                  */
        move.l  %d6,%d1
        sub.l   %d4,%d1                    /* d = B - y                       */
        bcs.w   .v37_vl_rabo
        addq.l  #1,%d1
        lsr.l   #4,%d1                     /* n                               */
        beq.w   .v37_vl_rabo
        move.l  %d1,%d4                    /* %d4 vira o contador do dbra     */
        move.l  %d6,%d2                    /* y final do laco: reusa B? nao:  */
        subq.l  #1,%d4
.v40k_vl_lp:
        cmpa.l  #GH_V38_LOWM,%a1
        bcs.s   .v40k_vl_w
        bra.s   .v40k_vl_p
.v40k_vl_w:
        move.l  %d7,(%a1)+
        move.l  %d5,(%a1)+
        addi.l  #16,%d7                    /* +16 px no campo y               */
.v40k_vl_p:
        dbra    %d4,.v40k_vl_lp
        move.l  %d7,%d2                    /* y de tela = obj_y - 16          */
        andi.l  #0x0000ffff,%d2
        subi.w  #16,%d2
        bra.w   .v37_vl_rabo
        .else
        move.w  %d2,%d1
        addi.w  #15,%d1                    /* y + 15                         */
        cmp.w   %d6,%d1                    /* <= B ? azulejo cabe inteiro     */
        bgt.s   .v37_vl_rabo
        move.w  %d2,%d1
        addi.w  #16,%d1                    /* obj_y = y + 16                  */
        WREC
        addi.w  #16,%d2
        bra.s   .v37_vl_lp
        .endif
.v37_vl_rabo:
        cmp.w   %d6,%d2                    /* y <= B ? ainda falta borda      */
        bgt.s   .v37_vl_fim
        move.w  %d6,%d1                    /* rabo alinhado embaixo: obj_y=B+1 */
        addq.w  #1,%d1
        WREC
.v37_vl_fim:
        rts

/* Um azulejo nos dois bancos.  Entrada: %d0 obj_x, %d1 obj_y, %d3 azulejo,
   %d5 attr (V40c: era %a4 - assim o laco pode ORAR os bits de bloco sem
   tocar no attr da caixa), %a1/%a2 cursores, %d4 contador.  Estourou OBJ_END:
   marca o corte e descarta - jamais escreve fora da area. */
.v37_put:
        cmpa.l  GH_V38_LIM,%a1              /* teto CORRENTE (pool baixo, V38)  */
        bcc.s   .v37_put_cut
        move.w  %d0,%d7
        ori.w   #0xe000,%d7                /* prioridade 7, a mesma do painel */
        .if GH_V40_MIR == 2
        move.w  %d7,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d3,4(%a1)
        move.w  %d5,6(%a1)
        move.w  %d7,(%a2)
        move.w  %d1,2(%a2)
        move.w  %d3,4(%a2)
        move.w  %d5,6(%a2)
        .endif
        .if GH_V40_PROF
        addq.l  #1,GH_V40_TILES             /* perfil: azulejos de verdade      */
        .endif
        .if GH_V40_MIR == 0
        move.w  %d7,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d3,4(%a1)
        move.w  %d5,6(%a1)
        .endif
        .if GH_V40_MIR == 1
        move.w  %d7,(%a2)
        move.w  %d1,2(%a2)
        move.w  %d3,4(%a2)
        move.w  %d5,6(%a2)
        .endif
        adda.l  #8,%a1
        adda.l  #8,%a2
        cmpi.b  #255,%d4
        bcc.s   .v37_put_out
        addq.b  #1,%d4
.v37_put_out:
        rts
.v37_put_cut:
        rts

        .align  2
/* As sete entradas desta rodada, 16 bytes cada:
     [0]  deslocamento ONDE MORA o offset da tabela, relativo a hbox  (tipo 0)
     [2]  deslocamento do id de caixa no frame de animacao            (tipo 0)
     [4]  shift do espaco (2 => *4, 4 => *16)                         (tipo 0)
     [6]  tipo: 0 = tabela na ROM, 1 = agarravel (RAM +0x6C),
          2 = alcance do agarrao (RAM +0x64)
     [8]  passada (0 golpe, 1 vulneros, 2 empurrao, 3 agarravel, 4 alcance)
     [10] slot de cor (0..5); o tipo 1 usa slot+1 quando o boneco esta no ar
     [12] reserva
     [14] 1 se e caixa de golpe (usa o byte "longe" em +5 dos parametros)
   V37b - ORDEM INVERTIDA (golpe primeiro).  Medido na fila com o HUD do Boxer
   LIGADO: em quadro cheio de sprite a sobra da fila e pequena (v37c1 soco1:
   sobraram ~53 registros e os dois retangulos completos custam 100), entao a
   questao nao e "se cabe", e "o que cabe".  Como o guardado agora e atomico
   (ou o retangulo inteiro, ou nada), a ordem define o sacrificio: o usuario
   usa a caixa para ver se um golpe corta o outro, logo o CONTORNO DO GOLPE e
   o essencial e o EMPURRAO e o que pode faltar num quadro lotado.  Antes
   vinha primeiro o empurrao e o que sumia no corte era justamente a hitbox.
   Nota: o "meio retangulo" que aparece no log velho (H completo, V cortado)
   era o efeito de nao existir guarda - o traco parava no meio da lateral. */
GH_V37_TBL:
        .word   0x0006, 0x000C, 0x0004, 0x0000, 0x0000, 0x0000, 0x0000, 0x0001 /* golpe    */
        .word   0x0000, 0x0008, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero1 */
        .word   0x0002, 0x0009, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero2 */
        .word   0x0004, 0x000A, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero3 */
        .word   0x0008, 0x000D, 0x0002, 0x0000, 0x0002, 0x0002, 0x0000, 0x0000 /* empurrao */
        .word   0x0000, 0x0000, 0x0000, 0x0001, 0x0003, 0x0003, 0x0000, 0x0000 /* agarravel*/
        .word   0x0000, 0x0000, 0x0000, 0x0002, 0x0004, 0x0005, 0x0000, 0x0000 /* alcance  */
        .align  2

/* =====================================================================
   V38.2 - A FALSA PERMUTA DE PAGINA (registrado para ninguem cair de novo).

   A escada de calibracao mediu attr1 -> "pagina 16", attr5 -> 20, attr9 -> 24,
   attr13 -> 28, attr16 -> 1, com 0/4/8/12/17/21/25/29 identicos: isso PARECE
   troca dos bits 0 e 4 do indice de cor, mas e artefato do CLASSIFICADOR: a
   caneta CPS-2 e 0xIRGB (R em 8-11) e o classificador lia 0xIBGR.  Trocar R e
   B num indice de 5 bits (2 nibbles de 2 bits) e exatamente trocar os bits 0 e
   4.  Confirmado no fonte do MAME: cps1_v.cpp:2760 `col = colour & 0x1f`
   (identidade attr -> pagina) e cps1_v.cpp:2632 (ordem R,G,B).  Ou seja, NAO
   existe permuta de pagina: o que existia era VERMELHO e AZUL trocados na
   tabela GH_V38_COL.  A GH_V38_SWAP tentada nesta rodada foi desfeita.       */

/* =====================================================================
   V38 - LINHAS DE PALETA DAS CAIXAS

   .v38_linha: devolve em %a4 o atributo (numero da linha) do slot %d6, ou
   flags com N=1 quando aquele slot ainda nao tem linha.  Usa %d7 e %a4 e nao
   toca em mais nada - por isso pode ser chamada no meio do calculo de uma
   caixa.  RTS nao mexe nas flags, entao o bmi do chamador vale.

   .v38_pal: chamada uma vez por quadro, antes de qualquer desenho.
     - HITBOX desligado: devolve as canetas guardadas (uma vez) e sai;
     - ligado: varre os registros do JOGO num banco (alternando A/B), junta as
       linhas em uso e, no quadro do banco B, decide as seis linhas.
   Decisao por slot: a linha anterior continua valendo se o jogo nao a usa e se
   nenhum outro slot a tomou (sticky, entao a cor nao fica saltando); senao
   devolvemos a antiga (so se ainda estiver com a NOSSA cor - se o jogo
   reescreveu a paleta do palco, o dono ja e dele de novo) e pegamos a primeira
   da lista de preferencia que estiver livre.  Cada linha e repintada todo
   quadro: o custo sao 12 movw e assim a gente sobrevive a troca de round.
   ===================================================================== */
.v38_linha:
        movea.l #GH_V38_LINES,%a4
        adda.l  %d6,%a4
        moveq   #0,%d7
        move.b  (%a4),%d7                  /* pagina do slot                    */
        ext.l   %d7
        bmi.s   .v38_linha_x
        movea.w %d7,%a4                    /* V38.2: attr = pagina (identidade)   */
.v38_linha_x:
        rts

        .align  2
.v38_pal:
        movem.l %d0-%d7/%a0-%a5,-(%sp)
/* "Ativo" e exatamente a condicao de desenhar: HITBOX ligado, menu fechado e
   luta em andamento.  Fora disso as linhas voltam para o jogo - senao
   ficariamos pintando uma linha que o modo attract ou a tela de victoria
   passaram a usar, e o grafico do jogo sairia com a nossa cor. */
        tst.b   GH_V37_HIT_ON
        beq.w   .v38_off
        tst.b   MENU_OPEN
        bne.w   .v38_off
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .v38_off
        bra.w   .v38_on
.v38_off:
        tst.b   GH_V38_EST
        beq.w   .v38_ret                   /* ja estava desligado: nada a fazer */
        move.b  #0,GH_V38_YSAV             /* desligou: joga fora a trava do     */
        move.b  #0,GH_V38_YSAV+16          /* amarelo, senao ela volta acesa      */
        moveq   #0,%d0
.v38_rlp:
        movea.l #GH_V38_LINES,%a0
        adda.l  %d0,%a0
        moveq   #0,%d1
        move.b  (%a0),%d1
        ext.l   %d1
        bmi.s   .v38_rnext
        bsr.w   .v38_back
.v38_rnext:
        addq.l  #1,%d0
        cmpi.l  #GH_V38_NSL,%d0
        bcs.s   .v38_rlp
        move.l  #0,GH_V38_TAK                /* 4 bytes                         */
        clr.b   GH_V38_TAK+4
        clr.b   GH_V38_TAK+5
        move.b  #0,GH_V38_EST
        move.l  #0,GH_V38_MASK
        move.b  #0,GH_V38_BANK
        .if GH_V86_OK
/* V86c - o cache geometrico leva dentro o attr dos registros, e o attr e o
   NUMERO DA PAGINA de paleta que estas linhas ocupam.  Aqui as paginas voltam
   para o jogo, entao o stream gravado deixa de valer: sem isto, voltar de menu
   ou de KO reaproveitaria caixas apontando para pagina que agora e do jogo
   (cor errada, ou traco invisivel).  Custa duas instrucoes por TRANSICAO e
   nunca por quadro (o bloco so roda quando EST passa de 1 para 0). */
        clr.w   GH_V86_RAM+GH_V86_FLAG
        clr.w   GH_V86_RAM+GH_V86_BLK+GH_V86_FLAG
        .if     GH_V100_PS
        clr.w   GH_V100_RAM+GH_V100_FLAG1
        clr.w   GH_V100_RAM+GH_V86_BLK+GH_V100_FLAG1
        .endif
        .endif
        bra.w   .v38_ret
.v38_on:
/* V38.1 - PAGINAS FIXAS, SEM VARREDURA.

   Medido em v38p/v38q/v38r (mapa pixel a pixel dos PNG + PAL/SNAP/POOLLST):
   o retangulo sai fechado e no lugar certo e a paleta em RAM esta certa, mas
   as cores dos dois primeiros slots aparecem TROCADAS na tela em qualquer
   combinacao de pagina (2/3, 4/5, 15/17).  A unica explicacao consistente com
   os dados e o alocador dinamico: ele decide as linhas so a cada dois quadros
   (varre um banco por vez) e pode trocar uma pagina de dono de um quadro para
   o outro; a maquina monta a paleta no comeco do quadro e desenha os objetos
   no fim, entao o quadro exibido casa azulejos deste quadro com paleta do
   quadro anterior - e os dois slots que mais trocam (golpe e vulnero, porque
   o golpe aparece/some a cada frames ativos) ficam com as cores invertidas.

   Solucao: cada slot tem UMA pagina sua, para sempre.  Nada de varrer os
   registros do jogo (era o unico laço longo do modulo: ~1.000 ciclos/quadro),
   nada de decidir, nada de trocar dono.  Consequencias:
     - as cores nao podem mais inverter (pagina nunca muda de slot);
     - o custo por quadro cai para ~60 ciclos nas seis linhas;
     - o unico risco e o jogo pasar a usar uma dessas paginas em outro cenario
       e perder a cor: as paginas abaixo (15,17,18,19,20,22) nunca apareceram
       na lista "usadas pelo jogo" em 120 s de luta com super, agarrao,
       projeteis e HUD ligado, e o painel proprio usa 0,7,8,9,12,13,14,21.
   Quando HITBOX desliga, .v38_back devolve as canetas guardadas em SNAP,
   entao o jogo volta a ter as cores originais dessas paginas. */
        move.b  #1,GH_V38_EST
        move.l  #0,GH_V38_MASK
        movea.l #GH_V38_LINES,%a0
        movea.l #GH_V38_FIXO,%a1
        movea.l #GH_V38_TAK,%a4
        movea.l #GH_V38_SNAP,%a3
        movea.l #GH_V38_COL,%a5
        moveq   #0,%d0
.v38_flp:
/* LICAO 68000: move.b/move.w em registrador de dados NAO limpa os bits altos.
   Sem o moveq abaixo, %d1 chegava aqui valendo (pagina anterior << 5) e o byte
   novo só trocava os 8 bits baixos: o lsl #5 virava um deslocamento de ~0x2200,
   ou seja, paleta fora da area (ler = 0, escrever = nada) - as cinco ultimas
   linhas nao eram pintadas e as caixas sumiam da tela.  O codigo antigo ja usa
   o par moveq+move.b justamente por isso. */
        moveq   #0,%d1
        move.b  (%a1),%d1                  /* pagina do slot                    */
        move.b  %d1,(%a0)                  /* LINES[slot] = pagina (fixo)       */
        lsl.l   #5,%d1                     /* *32 bytes                         */
        movea.l #GH_V38_PAL,%a2
        adda.l  %d1,%a2                    /* ADDA: movea.l substituiria a base */
        tst.b   (%a4)
        bne.s   .v38_fpp                   /* primeiro uso: guarda o original   */
        move.w  (%a2),%d7
        move.w  %d7,(%a3)
        move.w  2(%a2),%d7
        move.w  %d7,2(%a3)
        move.b  #0xff,(%a4)
.v38_fpp:
        move.w  (%a5),%d7                  /* canetas 0 e 1 = cor do slot       */
        move.w  %d7,(%a2)
        move.w  %d7,2(%a2)
        adda.l  #1,%a0
        adda.l  #1,%a1
        adda.l  #1,%a4
        adda.l  #4,%a3
        adda.l  #2,%a5
        addq.l  #1,%d0
        cmpi.l  #GH_V38_NSL,%d0
        bcs.s   .v38_flp
        bra.w   .v38_ret

        .align  2
/* Pagina de paleta de cada slot (ordem de GH_V38_COL): vermelha, azul, verde,
   branca, quase-preta, amarela. */
GH_V38_FIXO:
        .byte   15, 17, 18, 19, 20, 22
        .align  2
        .align  2

/* Devolve a linha %d1 do slot %d0: so escreve se a caneta 0 ainda for NOSSA
   (se o jogo reescreveu a paleta do palco, o valor dele e que vale). */
.v38_back:
        move.l  %d1,%d3
        lsl.l   #5,%d3
        movea.l #GH_V38_PAL,%a2
        adda.l  %d3,%a2   /* ADDA: movea.l substituiria a base! */
        movea.l #GH_V38_COL,%a5
        move.l  %d0,%d3
        lsl.l   #1,%d3
        adda.l  %d3,%a5
        move.w  (%a5),%d7
        cmp.w   (%a2),%d7
        bne.s   .v38_b_x
        movea.l #GH_V38_SNAP,%a3
        move.l  %d0,%d3
        lsl.l   #2,%d3
        adda.l  %d3,%a3
        move.w  (%a3),%d7
        move.w  %d7,(%a2)
        move.w  2(%a3),%d7
        move.w  %d7,2(%a2)
.v38_b_x:
        movea.l #GH_V38_TAK,%a4
        move.l  %d0,%d3
        adda.l  %d3,%a4
        clr.b   (%a4)
        rts

.v38_ret:
        movem.l (%sp)+,%d0-%d7/%a0-%a5
        rts
        .align  1
/* Preferencia de linha (0 = fim da lista).  Exclui as linhas do nosso painel
   (0,7,8,9,12,13,14,21), as que os personagens costumam ocupar e - V38 - as
   paginas 2 e 3, que a maquina entrega invertidas para os nossos tracos. */
GH_V38_PREF:
/* V38: as paginas 2 e 3 NAO PODEM ENTRAR na lista.  Medido em v38p (mapa
   pixel a pixel de um retangulo fechado): azulejo com attr=3 exib a cor da
   pagina 2 e azulejo com attr=2 exib a cor da pagina 3 - as duas primeiras
   paginas utilizaveis da CPS-2 vao trocadas para o nosso grafico, enquanto
   4, 5, 15 e 17 batem certo.  Entao a preferencia comeca em 4. */
        .byte   15, 17, 18, 19, 20, 22, 23, 24, 27, 29, 31, 4, 5, 0
        .align  2
GH_V38_COL:
        .word   GH_V38_C_REDD, GH_V38_C_BLUED, GH_V38_C_GREND
        .word   GH_V38_C_WHITD, GH_V38_C_DARKD, GH_V38_C_YELWD
        .align  2

/* =====================================================================
   MENU - a aba BOXER virou MISC e ganhou a linha HITBOX (id global 7).
   Os ganchos substituem AS PROPRIAS CHAMADAS ja patchadas (menu-label /
   menu-value) e a queda de cycle_selected_option_v8 para o legacy: quando
   nao e o caso deles, seguem reto para a rotina original, sem truque de
   cabeca nem de flags.  Tudo tamanho-neutro (jsr abs.l e jmp abs.l).
   ===================================================================== */
        .align  2
gh_v37_label_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_l_back
        cmpi.b  #7,%d7
        bne.s   .v37_l_back
        lea     .v37_str_hitbox(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_l_back:
        jmp     rev_menu_label_v11

        .align  2
gh_v37_value_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_v_back
        cmpi.b  #7,%d7
        bne.s   .v37_v_back
        tst.b   GH_V37_HIT_ON
        beq.s   .v37_v_off
        lea     .v37_str_on(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_v_off:
        lea     .v37_str_off(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_v_back:
        jmp     rev_menu_value_v11

/* cycle: no legacy, a aba 2 cai sempre no id 6 (HUD).  Aqui, aba 2 e linha
   diferente de 0 inverte o HITBOX.  NADA de registrador e tocado: o original
   usa %d0 como as teclas do manche (borda esquerda/direita), entao o gancho
   so lee memoria e salta para cycle_selected_option_v8 (que cuida da aba
   DUMMY e cai no legacy nos outros casos, exatamente como hoje). */
        .align  2
gh_v37_cycle_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_c_back
        tst.b   MENU_SEL
        beq.s   .v37_c_back                /* linha 0 continua sendo o HUD   */
        eori.b  #1,GH_V37_HIT_ON
        rts
.v37_c_back:
        bra.w   cycle_selected_option_v8

        .align  1
.v37_str_hitbox:
        .asciz  "HITBOX"
        .align  1
.v37_str_on:
        .asciz  "LIGADO"                 /*V37: mesmo vocabulario da linha HUD*/
        .align  1
.v37_str_off:
        .asciz  "DESLIGADO"
        .align  1
        .equ    GH_V37_DONE, 1


/* ---------------------------------------------------------------------
   V36 - LIMPEZA BARATA DA FILA (substitui clear_training_overlay no caminho
   que nao desenha o painel do Boxer).
   Antes: "lea OBJ_FIRST,%a1 / bsr clear_overlay_tail" andava pelas 179
   registros e gravava 8 zeros em CADA banco, todo quadro, mesmo quando nada
   tinha sido desenhado no quadro anterior.  Medido na V36 como o principal
   custo extra durante o replay do ghost: 179 registros x 2 bancos = 2864
   longs ~ 10 mil ciclos de 68000 por quadro, e o quadro de 60 Hz da CPS-2
   nao tem 10 mil ciclos sobrando -> a engine comecava a perder VBlank.
   Agora: limpa apenas [OBJ_FIRST, fim do quadro anterior).  Em regime
   permanente (mesma quantidade de desenho) o custo e o proporcional ao que
   se desenhou de qualquer jeito; quando nada e desenhado, a area ja esta
   limpa e o laco nem roda.  Os outros dois caminhos (painel do Boxer e menu)
   continuam com clear_overlay_tail integral e por isso nao dependem deste
   rastro para nada: quem escreve alem do rastro e só o painel, e ele proprio
   limpa a sobra.
   Entrada: nenhuma.  Saida: %a1 = OBJ_FIRST (primeiro registro livre), %d0/%a0
   %a2/%a3 destruidos - por isso o movem.  Nao toca em %a1 do chamador alem
   disso, nem em paleta, nem em flags.
   ------------------------------------------------------------------- */
gh_v37_trim_v37:
        movem.l %d0-%d2/%a0/%a2/%a3,-(%sp)
/* V40 - a varredura do pool baixo (GH_V38_PLOW) saiu daqui.  Ela zerava os
   registros no comeco do quadro e o desenho regrava exatamente os mesmos
   registros logo em seguida: 136 leituras+zeramentos por quadro deitados fora.
   A limpeza agora e delta no fim do desenho (.v37_plow_ok) e total na transicao
   (.v37_saida_off).  GH_V38_PLOW nao e mais zerado aqui: zerar aqui quebraria a
   comparacao old/new do proximo quadro e deixaria azulejos velhos na tela. */
.v37_trim_hi:
        .if GH_V40_TSWEEP
        moveq   #0,%d0
        movea.l #OBJ_FIRST,%a1
        move.w  #178,%d1                      /* 179 registros */
.v37_trim_full:
        move.l  %d0,(%a1)+
        move.l  %d0,(%a1)+
        dbra    %d1,.v37_trim_full
        bra.s   .v37_trim_nada
        .endif
        moveq   #0,%d0
        move.b  GH_V37_PREV,%d0             /* registros usados no ultimo quadro */
        beq.s   .v37_trim_nada
        movea.l #OBJ_FIRST,%a1
        movea.l %a1,%a0                     /* fim = OBJ_FIRST + 8*%d0         */
        mulu.w  #8,%d0
        adda.w  %d0,%a0
        movea.l #OBJ_FIRST,%a1
        movea.l %a1,%a2
        adda.l  #0x8000,%a2             /* V40: so com GH_V40_MIR           */
.v37_trim_lp:
        cmpa.l  %a0,%a1
        bcc.s   .v37_trim_nada
        clr.l   (%a1)
        clr.l   4(%a1)
        .if GH_V40_MIR
        clr.l   (%a2)
        clr.l   4(%a2)
        .endif
        adda.l  #8,%a1
        .if GH_V40_MIR
        adda.l  #8,%a2
        .endif
        bra.s   .v37_trim_lp
.v37_trim_nada:
        movea.l #OBJ_FIRST,%a1              /* comeca do comeco: nada pendente */
        movem.l (%sp)+,%d0-%d2/%a0/%a2/%a3   /* PAR do push acima: 6 registradores */
        rts


/* ---------------------------------------------------------------------
   V36 - idem, mas para o caminho do MENU: o menu desenha do comeco da fila e
   usa clear_overlay_tail para apagar a sobra.  Aqui so anotamos onde parou e
   entregamos para a rotina original, que anda com %a1 ate o teto.  Tamanho
   identico no chamador (bsr.w em ambos os casos), por isso nao desloca
   nenhum endereco travado.
   ------------------------------------------------------------------- */
gh_v37_menotail_v37:
        move.l  %a1,%d0
        sub.l   #OBJ_FIRST,%d0
        lsr.l   #3,%d0
        cmpi.l  #179,%d0
        bls.s   .v37_menu_prev_ok
        move.l  #179,%d0
.v37_menu_prev_ok:
        move.b  %d0,GH_V37_PREV
        clr.l   GH_V49_TAILPC           /* V49: o menu mexe na fila inteira e fecha
                                             com a varredura completa; o rastro do
                                             painel do Boxer deixa de valer e o
                                             primeiro quadro depois dele varre o
                                             pool todo, como varria antes. */
        jmp     clear_overlay_tail

/* =====================================================================
   V46 -- ARESTAS ASSADAS (chamadas por .v37_rect quando GH_V46_BAKED = 1).

   Registro de objeto CPS-2 = [x, y, code, attr] e o bloco consome
   code + nxs + 0x10*nys (MAME cps2.cpp:909), com nx = ((attr>>8)&15)+1 e
   ny = ((attr>>12)&15)+1.  No bolso assado do grupo C os 15 codigos a partir
   de 0x1C0D1 SAO tracos horizontais consecutivos e os 6 codigos
   0x1C120 + 0x10*k SAO tracos verticais, entao

       borda horizontal de ate 240 px  ->  1 registro
       borda vertical   de ate  96 px  ->  1 registro

   contra 1 registro a cada 16 px no caminho velho (medido com
   reversal_impl/mame_v45_mrec.lua: as caixas custavam +128 registros/quadro).
   Codigos >= 0x10000 precisam do bit 16, que so existe no bit 13 do Y -> todo
   registro assado usa V45_YEXT (0x2000 no campo y).

   Registradores: %d0 x, %d2 y, %d3 long1 base, %d5 resto, %d6 R/B, %d7 campo
   nx/ny, %d1 scratch, %a1 cursor do pool, %a4 linha de paleta, %d4 contador de
   registros do quadro -- exatamente o contrato do WREC com GH_V40_MIR = 0.
   =====================================================================*/
        .align  2
.v46_hline:
/* Entrada: %d0 = L, %d6 = R, %d2 = y (tela), %a4 = attr.  Mesma regra de
   precisao da V37b: NENHUM pixel passa de R.  Os azulejos inteiros avancam de
   L; o que sobra (< 16 px) e UM azulejo alinhado na DIREITA, entao a sobra
   vaza para tras, por dentro do boneco, nunca para o alcance do golpe. */
        andi.l  #0xffff,%d0
        andi.l  #0xffff,%d6
        andi.l  #0xffff,%d2
       move.l  %d6,%d5
       sub.l   %d0,%d5
       blt     .v46_h_fim               /* R < L: nao ha o que desenhar (rotulo longe) */
       addq.l  #1,%d5                   /* w = R - L + 1 */
        addi.l  #64,%d0                  /* obj_x = screen_x + 64 */
       addq.l  #1,%d2                   /* obj_y: o traco pinta a linha 15 */
       ori.l   #V45_YEXT,%d2            /* bit16 do code mora no bit13 do y */
       move.l  #(V45_H0_CODE << 16),%d3
       move.l  %a4,%d7                  /* AND/OR/EOR nao aceitam %aN direto */
       or.l    %d7,%d3                  /* long1 = (code<<16)|linha, sem nx */
.v46_h_lp:
        cmpi.l  #16,%d5
        bcs.s   .v46_h_rabo              /* falta menos de um azulejo */
        move.l  %d5,%d7
        lsr.l   #4,%d7                   /* nt = w / 16 azulejos inteiros */
        cmpi.l  #V45_HNT,%d7
        bcs.s   .v46_h_go
        moveq   #V45_HNT,%d7             /* teto da faixa: 15 azulejos */
.v46_h_go:
        cmpa.l  GH_V38_LIM,%a1           /* guarda de teto: nunca escreve fora */
        bcc.s   .v46_h_fim
       move.l  %d0,%d1
       swap    %d1                      /* 68000 nao faz shift immediato > 8 */
       ori.l   #0xe0000000,%d1          /* prioridade 7, como no WREC */
       add.l   %d2,%d1
       PWRITE %d1
        subq.l  #1,%d7
        lsl.l   #8,%d7                   /* campo nx = (nt-1) << 8 */
        move.l  %d3,%d1
        or.l    %d7,%d1
        PWRITE %d1
        addq.b  #1,%d4
        lsr.l   #8,%d7                   /* volta para nt-1 */
        addq.l  #1,%d7
        lsl.l   #4,%d7                   /* px cobertos = nt * 16 */
        sub.l   %d7,%d5
        add.l   %d7,%d0
        bra.s   .v46_h_lp
.v46_h_rabo:
        tst.l   %d5
        beq.s   .v46_h_fim               /* fechou exato: nao ha sobra */
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_h_fim
       move.l  %d6,%d1                  /* obj_x = R + 64 - 15 */
       addi.l  #64-15,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
        add.l   %d2,%d1
        PWRITE %d1
        PWRITE %d3               /* nx = ny = 0: um azulejo so */
        addq.b  #1,%d4
.v46_h_fim:
        rts

.v46_vline:
/* Entrada: %d0 = x, %d2 = y corrente, %d6 = B (tela), %a4 = attr.  O azulejo
   pinta a COLUNA 0 nas 16 linhas -> obj_y = y + 16, e nada passa de B: o
   ultimo e alinhado embaixo (obj_y = B + 1) e a sobra vaza para cima. */
        andi.l  #0xffff,%d0
        andi.l  #0xffff,%d2
        andi.l  #0xffff,%d6
       move.l  %d6,%d5
       sub.l   %d2,%d5
       blt     .v46_v_fim               /* idem: B acima de y, nada a desenhar */
       addq.l  #1,%d5                   /* h = B - y + 1 */
        addi.l  #64,%d0
        ori.l   #V45_YEXT,%d2
       move.l  #(V45_VCOL << 16),%d3
       move.l  %a4,%d7                  /* idem: OR nao aceita %aN direto */
       or.l    %d7,%d3                  /* long1 sem o campo ny */
.v46_v_lp:
        cmpi.l  #16,%d5
        bcs.s   .v46_v_rabo
        move.l  %d5,%d7
        lsr.l   #4,%d7                   /* nt */
        cmpi.l  #V45_VCOLN,%d7
        bcs.s   .v46_v_go
        moveq   #V45_VCOLN,%d7           /* teto da cadeia stride-16: 6 */
.v46_v_go:
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_v_fim
       move.l  %d0,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
       add.l   %d2,%d1
       addi.l  #16,%d1                  /* obj_y = y + 16 */
        PWRITE %d1
       subq.l  #1,%d7
       lsl.l   #8,%d7                   /* campo ny = (nt-1) << 12, em dois passos */
       lsl.l   #4,%d7
       move.l  %d3,%d1
       or.l    %d7,%d1
       PWRITE %d1
       addq.b  #1,%d4
       lsr.l   #8,%d7
       lsr.l   #4,%d7
       addq.l  #1,%d7
       lsl.l   #4,%d7
        sub.l   %d7,%d5
        add.l   %d7,%d2
        bra.s   .v46_v_lp
.v46_v_rabo:
        tst.l   %d5
        beq.s   .v46_v_fim
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_v_fim
       move.l  %d0,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
       add.l   %d6,%d1
       addq.l  #1,%d1                   /* obj_y = B + 1 */
        ori.l   #V45_YEXT,%d1
        PWRITE %d1
        PWRITE %d3
        addq.b  #1,%d4
.v46_v_fim:
        rts


        .if     GH_V86_OK
/* =====================================================================
   V86 - CAMINHO RAPIDO DAS CAIXAS (cache de pose por lutador).

   Contrato de registrador (linha 536 deste arquivo): %a1 = cursor do pool,
   %d4 = contador de registros e %a3 = passada estao VIVOS o quadro inteiro;
   %a6 = bloco do lutador e %a2 = bloco de cache sao recarregados por .v86_um
   antes de cada chamada.  As rotinas abaixo so usam %d0..%d3/%d5/%d6 e
   %a0/%a4/%a5, que estao livres FORA do laco de desenho, e nunca tocam em
   %a1/%d4/%a3/%a6/%a2 a nao ser onde esta dito.  .v46_hline/.v46_vline usam
   %d6/%d7 como scratch: por isso o cache roda antes/depois delas, nunca
   dentro.
   ===================================================================== */

        .align  2
.v86_um:
/* Um lutador: tenta o cache; se falhar refaz as cinco passadas e grava.
   Entrada: %a1 = cursor do pool, %a2 = bloco de cache, %a6 = bloco do lutador.
   Saida: %a1/%d4 avancados dos tracos deste lutador nos DOIS caminhos. */
        jsr     .v86_try
        tst.l   %d0
        bne.w   .v86_um_fim
        move.l  #0x7fff8000,GH_V86_BB        /* minL=+inf, maxR=-inf             */
        move.l  #0x7fff8000,GH_V86_BB+4      /* minT=+inf, maxB=-inf             */
        move.b  #1,GH_V86_BB+GH_V86_ACT      /* liga o coletor de bbox           */
        move.l  %a2,GH_V86_CURBLK            /* .v86_store precisa da base        */
        lea     GH_V86_HDR(%a2),%a2          /* %a2 = cursor do espelho (PWRITE)  */
        movea.l #0,%a3                       /* passada corrente                 */
.v86_um_p:
        .if     GH_V100_SK234
        move.l  %a3,%d0
        cmpi.l  #2,%d0
        bcc.w   .v100_sk_next                /* PROBE: so refaz as passadas 0 e 1   */
        .endif
        .if     GH_V100_PROBE
        move.l  %a2,GH_V100_SNAP
        .endif
        .if     GH_V100_P
        move.l  %a3,%d2
        cmpi.l  #1,%d2
        beq.w   .v100_p1
        cmpi.l  #2,%d2
        beq.w   .v100_pskip
        cmpi.l  #3,%d2
        beq.w   .v100_pskip
        .endif
        jsr     .v37_lutador                 /* usa %a6 e %a3, avanca %a1 e %d4   */
        .if     GH_V100_P
.v100_pskip:
        .endif
        .if     GH_V100_PROBE
        move.l  %a2,%d1
        sub.l   GH_V100_SNAP,%d1
        lsr.l   #3,%d1                       /* registros = bytes / 8             */
        movea.l #GH_V100_PP,%a4
        cmp.b   (%a4,%a3.w),%d1              /* flags = d1 - mem                  */
        bcs.s   .v100_pp_next                /* d1 < mem: mantem o maximo         */
        beq.s   .v100_pp_next                /* d1 = mem: idem                    */
.v100_pp_upd:
        move.b  %d1,(%a4,%a3.w)
.v100_pp_next:
        .endif
        .if     GH_V100_SK234
.v100_sk_next:
        .endif
        move.l  %a3,%d0
        addq.l  #1,%d0
        movea.l %d0,%a3
        cmpi.l  #5,%d0
        bcs.w   .v86_um_p

        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                */
        .if     GH_V97_FMISS == 2
        jmp     .v86_um_fim
        .else
        jmp     .v86_store
        .endif
.v86_um_fim:
        rts
        .if     GH_V100_P
        .align  2
.v100_p1:
        movea.l GH_V86_CURBLK,%a4            /* base real do bloco                  */
        move.w  GH_V86_CNT(%a4),%d1          /* registros do frame anterior         */
        lsl.l   #1,%d1                       /* longs = 2 x registros               */
        lsl.l   #2,%d1                       /* bytes = 4 x longs = 8 x rec         */
        adda.l  %d1,%a2
        bra.w   .v100_pskip
        .endif


        .align  2
.v86_try:
/* Devolve %d0 != 0 se os registros do quadro anterior foram copiados para a
   fila (chave identica e translacao legitima); %d0 = 0 se tem de refazer.
   Nao mexe em %a1 quando devolve zero. */
        .if     GH_V97_FMISS
/* V97 - SONDA: nunca tenta o cache.  Reconstruir todo quadro e o caminho
   ORIGINAL (caixa sempre fresca); o que sai daqui e a chave e os cmp.l. */
        bra.w   .v86_t_miss
        .endif
        moveq   #0,%d0
        move.w  GH_V86_FLAG(%a2),%d1         /* assinatura do bloco (0xA5xx)      */
        andi.w  #0xff00,%d1
        cmpi.w  #0xa500,%d1
        .if     GH_V100_PROBE
        bne.w   .v100_flagbad
        .else
        bne.w   .v86_t_no                    /* nunca gravado / invalido          */
        .endif
        .if     GH_V88_DIAG & 2
/* V88 - ablacao 2: pula .v86_key e os sete cmp.l, assume acerto com delta zero
   (desenha os registros gravados na posicao de quando foram gravados). */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        .if     GH_V88_KEY
/* V88 - chave crua v2: devolve %d0=1 com %d6 = delta empacotado ja pronto para a
   copia (e a trava da amarela ja descontada).  Nao existe laco de comparacao,
   nao existe espelho no KBUF e nao existe leitura de ROM no caminho rapido. */
        jsr     .v88_ck
        tst.l   %d0
        beq.w   .v86_t_miss
        bra.w   .v86_t_vivo
        .else
        .if     GH_V99_INLINE
/* V99 - chave fusa da: le, compara, descarta.  Sem KBUF no caminho do acerto.
   Packing identico ao ramo RAW de .v86_key (o build liga GH_V92_RAW=1 junto).
   Livres aqui: %d0..%d3, %d5..%d7, %a0, %a4, %a5.  Vivos proibidos: %d4, %a1,
   %a2, %a3, %a6.  Ao sair: %d2=dx, %d3=dy assinados; %d6=delta ja no zero-delta. */
        move.l  0x001a(%a6),%a5              /* roteiro do frame de animacao       */
        move.l  %a5,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* anim fora da ROM: refaz sempre     */
        move.l  8(%a5),%d0                   /* K0 = 8,9,A,C (packing RAW)         */
        move.b  0x0c(%a5),%d0
        cmp.l   GH_V86_KEY(%a2),%d0
        bne.w   .v86_t_miss
        .if     GH_V99_SKIP & 2
        .else
        move.l  0x0034(%a6),%d1              /* K1 = tabelas do personagem         */
        move.l  %d1,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* hbox fora da ROM                   */
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  0x0064(%a6),%d3              /* K2 = hval/vval do agarrao          */
        cmp.l   GH_V86_KEY+8(%a2),%d3
        bne.w   .v86_t_miss
        move.l  0x0068(%a6),%d5              /* K3 = hrad/vrad do agarrao          */
        cmp.l   GH_V86_KEY+12(%a2),%d5
        bne.w   .v86_t_miss
        move.l  0x006c(%a6),%d0              /* K4 = hrad/vrad do agarravel        */
        cmp.l   GH_V86_KEY+16(%a2),%d0
        bne.w   .v86_t_miss
        .endif
        moveq   #0,%d0
        move.b  0x0003(%a6),%d0              /* K5: modo                           */
        moveq   #0,%d1
        move.b  0x0012(%a6),%d1              /*      flip_x                        */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        .if     GH_V99_SKIP & 4
        ori.l   #0x00010000,%d0              /* amarela fixa: so atribui custo */
        .else
        move.l  %d3,%d1
        or.l    %d5,%d1
        bne.w   .v99_am1                     /* campo vivo: amarela desenhada      */
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        tst.b   GH_V38_YTMR(%a0)
        beq.w   .v99_am0
.v99_am1:
        moveq   #1,%d1
        bra.w   .v99_ams
.v99_am0:
        moveq   #0,%d1
.v99_ams:
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  0x000a(%a5),%d1              /* empurrao: RAW (ror + mascara)      */
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        or.l    %d1,%d0
        .endif
        cmp.l   GH_V86_KEY+20(%a2),%d0
        bne.w   .v86_t_miss
        .if     GH_V99_SKIP & 1
        .else
        move.b  0x0143(%a6),%d0              /* K6: quatro porteiros, byte a byte  */
        cmp.b   GH_V86_KEY+24(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x0181(%a6),%d0
        cmp.b   GH_V86_KEY+25(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01a1(%a6),%d0
        cmp.b   GH_V86_KEY+26(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01bf(%a6),%d0
        cmp.b   GH_V86_KEY+27(%a2),%d0
        bne.w   .v86_t_miss
        .endif
        move.w  0x0006(%a6),%d0              /* posx de tela agora                 */
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,%d2
        move.w  0x000a(%a6),%d0              /* base_y agora                       */
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        .if     GH_V99_SKIP & 8
        moveq   #0,%d6
        bra.w   .v86_t_vivo                  /* SONDA: translado por inteiro fora  */
        .endif
        bra.w   .v99_dxdy
        .else
        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        .if     GH_V98_UNRL
/* V98 - CONFERENCIA DESTACADA: mesmos sete long, sem indexador nem dbra.
   So compare: %a5 nao e usado depois da conferencia no caminho do acerto. */
        move.l  GH_V86_KBUF+8,%d1
        cmp.l   GH_V86_KEY(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+12,%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+16,%d1
        cmp.l   GH_V86_KEY+8(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+20,%d1
        cmp.l   GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+24,%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+28,%d1
        cmp.l   GH_V86_KEY+20(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+32,%d1
        cmp.l   GH_V86_KEY+24(%a2),%d1
        bne.w   .v86_t_miss
        .else
        movea.l #GH_V86_KBUF+8,%a5
        lea     GH_V86_KEY(%a2),%a4
        moveq   #6,%d5
.v86_t_k:
        move.l  (%a4)+,%d1
        cmp.l   (%a5)+,%d1
        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        .if     GH_V100_PROBE
        bne.w   .v100_kmis
        .else
        bne.w   .v86_t_miss
        .endif
        .endif
        dbra    %d5,.v86_t_k
        .endif
        .endif
        .if     GH_V100_PROBE
        bra.w   .v100_after                  /* bypass: o loop exausto CAI aqui   */
        .align  2
.v100_flagbad:
        ori.b   #0x80,GH_V100_MD
        bra.w   .v86_t_no
.v100_kmis:
        moveq   #6,%d1
        sub.b   %d5,%d1
        bset    %d1,GH_V100_MD
        bra.w   .v86_t_miss
.v100_after:
        .endif
        .if     GH_V93_FORCE
/* V93 - SONDA: nunca refaz pelo caminho da conferencia.  Reusa o bloco gravado
   deslocado pela diferenca de posicao, exatamente como o acerto com delta faz,
   e sai por .v86_t_vivo.  Um .v86_k_ruim (pose fora da faixa) continua caindo no
   rebuild de verdade, entao KBUF sempre esta inteiro quando .v93_for roda. */
.v93_for:
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        move.l  %d2,%d6                      /* dx: 16 voltas para o word de cima  */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v86_t_vivo
        .endif
        .endif
        .if     GH_V88_DIAG & 32
/* V88 - ablacao 32: chave feita; pula a conta do delta e as quatro confericoes
   de bbox (copia na posicao gravada).  Isola o custo da VALIDACAO do
   translade, que e o que sobra depois da chave. */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        .if     GH_V88_KEY == 0
/* Chave igual: o que muda e a posicao.  dx/dy assinados; o delta empacotado
   (dx<<16)|(dy&0xFFFF) e exato porque obj_y mora no word de baixo e nunca
   transborda, entao o carry jamais contamina o x. */
        .if     GH_V99_INLINE
.v99_dxdy:
        .else
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        .endif
        move.l  %d2,%d1
        or.l    %d3,%d1
        bne.w   .v86_t_move
        moveq   #0,%d6                       /* mesma posicao: copia pura, sem clamp
                                                nenhum a conferir -- mesma entrada,
                                                mesma saida                       */
        bra.w   .v86_t_vivo
        .if     GH_V99_SKIP & 16
.v99_pack:
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v86_t_vivo
        .endif
.v86_t_move:
        .if     GH_V99_SKIP & 16
        bra.w   .v99_pack
        .endif
        tst.b   GH_V86_FLAG+1(%a2)           /* byte baixo: 0 = pode deslocar     */
        bne.w   .v86_t_miss                  /* gravado com clamp: so posicao idem*/
        move.w  GH_V86_BBOX+0(%a2),%d1       /* minL + dx >= 0                     */
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v86_t_miss
        move.w  GH_V86_BBOX+2(%a2),%d1       /* maxR + dx <= 383                   */
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v86_t_miss
        move.w  GH_V86_BBOX+4(%a2),%d1       /* minT + dy >= 0                     */
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v86_t_miss
        move.w  GH_V86_BBOX+6(%a2),%d1       /* maxB + dy <= 223                   */
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v86_t_miss
        move.l  %d2,%d6                      /* dx: 16 voltas para o word de cima  */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        .endif
.v86_t_vivo:
        .if     GH_V88_KEY == 0
        .if     GH_V88_DIAG & 4
/* V88 - ablacao 4: so o `add.l` do delta sai (copia pura na posicao gravada). */
        moveq   #0,%d6
        .endif
/* Caixa amarela presa por trava: o caminho cheio descontaria GH_V38_YTMR a
   cada quadro em que o campo do jogo esta zerado.  Pulando o calculo tambem
   temos de descontar, senao a amarela ficava eterna (a fila e reemitida, mas
   o timer e estado).  Campo vivo = o proprio jogo recarrega a trava, entao
   aqui nao se faz nada. */
        .if     GH_V99_INLINE
/* No acerto fuso, KBUF nao foi montado: os campos vivos do bloco Valem, porque
   bateram agora mesmo com a chave gravada. */
        move.l  GH_V86_KEY+8(%a2),%d1
        or.l    GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_tick0
        move.l  GH_V86_KEY+20(%a2),%d1
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .else
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64 (hval,vval)         */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68 (hrad,vrad)         */
        bne.w   .v86_t_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada      */
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .endif
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1              /* LICAO 68000: shift imediato 1..8    */
        lsr.l   #8,%d1
        lsr.l   #2,%d1                       /* 0x400 -> 1                          */
        lsl.l   #4,%d1                       /* recorde de 16 bytes                 */
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        subq.b  #1,GH_V38_YTMR(%a0)
        .endif
.v86_t_tick0:
        moveq   #0,%d5
        move.w  GH_V86_CNT(%a2),%d5          /* n registros gravados                */
        .if     GH_V93_HALFSH
/* V93 - SONDA DE INCLINACAO: emite apenas 2^-GH_V93_HALFSH dos registros do
   bloco (com 6, zero).  Menos traco na tela, mesmo caminho de copia: %d3 e %d5
   vao juntos, entao o contador do quadro e o cursor fecham certos.  Com o
   harness corrigido (cfg/nvram zerados) DIAG=2, DIAG=56, GH_V92_HIT, RAW e
   HALFSH=1/2 deram todos 42 => o quadro nao esta na chave nem no rebuild. */
        lsr.l   #GH_V93_HALFSH,%d5
        .endif
        move.l  %d5,%d3
        tst.l   %d6
        bne.w   .v86_t_stat1
        addq.l  #1,GH_V86_STAT+0
        bra.w   .v86_t_stat2
.v86_t_stat1:
        addq.l  #1,GH_V86_STAT+4
.v86_t_stat2:
        lea     GH_V86_HDR(%a2),%a0          /* primeiros 8 bytes do HDR = registros*/
        tst.l   %d5
        beq.w   .v86_t_done
        .if     GH_V94_ZD
/* V94 - translacao nula: os registros do quadro anterior ainda valem (o pool
   baixo nao e varrido, so a sobra).  %a1 precisa avancar igual, senao o cursor
   devolvido ao jogo sai errado e a fila pisa o overlay. */
        tst.l   %d6
        bne.s   .v94_zsegue
        move.l  %d5,%d2
        lsl.l   #3,%d2
        adda.l  %d2,%a1
        bra.w   .v94_zfim
.v94_zsegue:
        .endif
        .if     GH_V96_ZD2
/* V96 - SALTO PROVO.  %d3 = n, %a1 = destino deste bloco, %a2 = base do bloco
   (P1 = GH_V86_RAM).  Os tres requisitos do salto:
     delta zero, mesmo destino do ultimo write, mesmo n do ultimo write, valido.
   Nao tocar em %d0 (cursor no fim), %d1 (scratch do laco), %d3, %d4 (azulejos),
   %d5 (=n-1 depois), %d6 (delta), %a0 (fonte), %a2 (base), %a6 (lutador). */
        tst.l   %d6
        bne.w   .v96_escreve
        cmpa.l  #GH_V86_RAM,%a2
        bne.w   .v96_p2
        cmp.l   GH_V96_ST1,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST1N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST1V
        bne.w   .v96_escreve
        bra.s   .v96_pula
.v96_p2:
        cmp.l   GH_V96_ST2,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST2N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST2V
        bne.w   .v96_escreve
.v96_pula:
        addq.w  #1,GH_V96_SKIPS
        move.l  %d3,%d2                     /* n*8: %a1 precisa avancar igual ao   */
        lsl.l   #3,%d2                      /* laco, senao o cursor devolvido ao   */
        adda.l  %d2,%a1                     /* jogo sai curto e a fila pisa o pool */
        bra.w   .v94_zfim
.v96_escreve:
        cmpa.l  #GH_V86_RAM,%a2
        bne.s   .v96_w2
        move.l  %a1,GH_V96_ST1
        move.b  %d3,GH_V96_ST1N
        move.b  #0xa5,GH_V96_ST1V
        bra.s   .v96_laco
.v96_w2:
        move.l  %a1,GH_V96_ST2
        move.b  %d3,GH_V96_ST2N
        move.b  #0xa5,GH_V96_ST2V
.v96_laco:
        .endif
        subq.l  #1,%d5
.v86_t_cp:
        .if     GH_V94_SLIM
/* V94 - COPIA MAGRA: so o long de coordenada e escrito (o par code/attr ja esta
   no pool desde o ultimo rebuild e o bloco em cache nao muda de azulejo).
   %d5 = n-1.  Grupos de 4 com deslocamento imediato + resto de 1:
     n=4 -> 0 grupos + 4 singles | n=5 -> 1 grupo + 1 single | n=8 -> 1 + 4.
   Registradores vivos que NAO podemos tocar: %d3 (=n, usado no add.w de baixo),
   %d4 (contador de azulejos do quadro), %d6 (delta), %a2 (base do bloco). */
        move.l  %d5,%d2                    /* %d2 = n-1                          */
        lsr.l   #2,%d2                     /* %d2 = (n-1)>>2 = grupos de 4       */
        beq.s   .v94_sing
        move.l  %d2,%d0                    /* %d0 = voltas do laco de 4          */
        subq.l  #1,%d0
.v94_slp:
        move.l  0(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,0(%a1)
        move.l  8(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,8(%a1)
        move.l  16(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,16(%a1)
        move.l  24(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,24(%a1)
        adda.w  #32,%a0
        adda.w  #32,%a1
        dbra    %d0,.v94_slp
.v94_sing:
        move.l  %d5,%d0                    /* resto = ((n-1) & 3) + 1 registros  */
        and.l   #3,%d0
        addq.l  #1,%d0
        subq.l  #1,%d0                     /* dbra faz n-1 voltas                */
        bmi.s   .v94_sfim
.v94_srlp:
        move.l  (%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        adda.w  #8,%a0
        adda.w  #8,%a1
        subq.l  #1,%d0
        bne.s   .v94_srlp
.v94_sfim:
        .else
        .if     GH_V88_DIAG & 1
        adda.l  #8,%a0                      /* V88 - ablacao 1: roda o laco sem */
        adda.l  #8,%a1                      /* escrever nada: o pool fica com os */
        dbra    %d5,.v86_t_cp                /* registros do quadro anterior.     */
        .else
        move.l  (%a0)+,%d1                   /* long de coordenada                  */
        add.l   %d6,%d1                    /* translada (dx<<16 | dy)              */
        .if     GH_V93_OFF
/* V93 - SONDA DA LISTA: o registro entra no pool com o mesmo codigo e o mesmo
   atributo, mas empurrado para fora da area visivel (x=384, y=224).  Se a fase
   0100 voltar a 41, o quadro e o que o JOGO faz com os objetos; se continuar
   42, o preco esta no nosso caminho quente.  Medido: OFF=1 -> 42, entao nao sao
   os pixels, e a emissao em si. */
        move.l  #0x00e00180,(%a1)+
        .else
        move.l  %d1,(%a1)+
        .endif
        move.l  (%a0)+,(%a1)+                /* long code/attr: nao muda nunca       */
        dbra    %d5,.v86_t_cp
        .endif
        .endif
.v94_zfim:
        add.w   %d3,%d4                      /* contador de registros do quadro      */
.v86_t_done:
        moveq   #1,%d0
        rts
.v86_t_miss:
        addq.l  #1,GH_V86_STAT+8
        .if     GH_V100_PROBE
        addq.w  #1,GH_V100_MFR
        .endif
        .if     GH_V92_HIT
/* V92 - sonda: a chave foi montada e comparada de verdade (o contador de miss
   acima tambem), mas em vez de refazer as cinco passadas nos vamos pelo caminho
   do acerto com delta zero.  Isola o preco dos REBUILDS do preco da CHAVE. */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        moveq   #0,%d0
.v86_t_no:
        rts

        .align  2
        .if     GH_V88_KEY
.v88_ck:
/* =====================================================================
   V88 - CHAVE CRUA v2 (GH_V88_KEY=1): PONTEIRO PRIMEIRO.

   Atribuicao medida nesta sessao (docs/V88_CAIXAS_ZERO.md, sondas
   GH_V88_DIAG 1/2/4/8/16/32/56 e orcamento calibrado com GH_V88_SPIN): com o
   cache da V86 ligado o +1 que sobra na fase 0100 esta na CONSTRUCAO DA CHAVE,
   e dentro dela pesam tres coisas -- a leitura do frame de animacao em ROM, os
   quatro bytes porteiros e a conta+conferencia do translado.  Cada uma sozinha
   nao compra nada; as tres juntas compram (DIAG=56 -> 41).  Esta chave ataca as
   tres:

     1. PONTEIRO ANTES DOS IDS.  O frame de animacao mora em ROM e ROM nao muda
        nunca: se o ponteiro 0x1a do lutador e o mesmo do quadro gravado, os ids
        sao iguais por construcao e NENHUMA leitura de ROM acontece.  Quando o
        ponteiro mudou, leem-se os dois longs do frame (8..B e C..F); se os ids
        casarem, o ponteiro novo e adotado no bloco e o proximo quadro cai no
        caminho rapido.  Mantem a taxa de acerto da chave-ponteiro da V86c sem
        pagar ROM em ~3/4 dos quadros.
     2. CAMPO POR CAMPO, 1 BYTE ONDE BASTA 1 BYTE, com saida antecipada: nada de
        empacotar com `lsl.l #8` e nada de espelho de nove longs no KBUF.
     3. TRANSLADO EM DUAS CONTAS.  No lugar de quatro conferencias assinadas de
        borda, o assar guarda dxlo/spanx/dylo/spany e o quadro quente faz
        `sub.l` + `cmp.l` + `bhi` por eixo: delta negativo vira gigante sem
        sinal e cai fora junto.
     4. A TRAVA DA AMARELA DESCONTA AQUI, UMA VEZ.  A V86 recalculava o endereco
        da trava duas vezes por quadro; aqui o endereco vem pronto no bloco
        (GH_V86_YPTR) e so e tocado quando a amarela do bloco esta viva e o
        campo do jogo morreu.

   Devolve %d0=1 com %d6 = (dx<<16 | dy) pronto para a copia, ou %d0=0 (quem
   conta o miss e o rotulo .v86_t_miss de .v86_try, como na V86).  Scratch:
   %d0..%d3, %d5, %d6, %a0, %a4, %a5.  Nao toca %a1, %a3, %d4 nem %a2.
   ===================================================================== */
        move.w  0x0006(%a6),%d2
        sub.w   GH_V37_ESQ,%d2
        ext.l   %d2
        sub.l   GH_V86_X0(%a2),%d2           /* dx agora                           */
        move.w  0x000a(%a6),%d3
        neg.w   %d3
        addi.w  #239,%d3
        add.w   GH_V37_TOP,%d3
        ext.l   %d3
        sub.l   GH_V86_Y0(%a2),%d3           /* dy agora                           */
        move.l  0x001a(%a6),%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        beq.s   .v88_ck_ram                  /* mesmo frame de ROM: ids iguais     */
        .if     GH_V88_DIAG & 8
        bra.w   .v88_ck_no
        .endif
        move.l  %d1,%d5
        sub.l   #0x00100000,%d5
        cmp.l   #0x00300000,%d5
        bcc.w   .v88_ck_no                   /* pose fora da ROM: refaz sempre     */
        movea.l %d1,%a4
        move.l  8(%a4),%d5
        cmp.l   GH_V86_KEY+20(%a2),%d5
        bne.w   .v88_ck_no
        move.l  0x000c(%a4),%d5
        cmp.l   GH_V86_KEY+24(%a2),%d5
        bne.w   .v88_ck_no
        move.l  %d1,GH_V86_KEY+16(%a2)       /* adota o ponteiro novo              */
.v88_ck_ram:
        move.l  0x0034(%a6),%d1
        cmp.l   GH_V86_KEY+0(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0064(%a6),%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0068(%a6),%d5
        cmp.l   GH_V86_KEY+8(%a2),%d5
        bne.w   .v88_ck_no
        or.l    %d5,%d1                      /* %d1 vivo => campo do agarrao vivo  */
        move.l  0x006c(%a6),%d6
        cmp.l   GH_V86_KEY+12(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0003(%a6),%d6
        cmp.b   GH_V86_KEY+28(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0012(%a6),%d6
        cmp.b   GH_V86_KEY+29(%a2),%d6
        bne.w   .v88_ck_no
        .if     GH_V88_DIAG & 16
/* V88 - ablacao 16: pula os quatro bytes porteiros. */
        bra.w   .v88_ck_port
        .endif
        move.b  0x0143(%a6),%d6
        cmp.b   GH_V86_KEY+30(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0181(%a6),%d6
        cmp.b   GH_V86_KEY+31(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01a1(%a6),%d6
        cmp.b   GH_V86_KEY+32(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01bf(%a6),%d6
        cmp.b   GH_V86_KEY+33(%a2),%d6
        bne.w   .v88_ck_no
.v88_ck_port:
/* amarela viva (0/1): mesma regra da V86 -- campo vivo OU trava viva. */
        moveq   #1,%d5
        tst.l   %d1
        bne.s   .v88_ck_ams
        movea.l GH_V86_YPTR(%a2),%a0
        tst.b   GH_V38_YTMR(%a0)
        bne.s   .v88_ck_ams
        moveq   #0,%d5
.v88_ck_ams:
        cmp.b   GH_V86_KEY+34(%a2),%d5
        bne.w   .v88_ck_no
/* translado em duas contas sem sinal */
        move.l  %d2,%d5
        or.l    %d3,%d5
        beq.w   .v88_ck_igual
        tst.b   GH_V86_FLAG+1(%a2)           /* gravado com clamp: so posicao idem */
        bne.w   .v88_ck_no
        move.l  %d2,%d5
        sub.l   GH_V86_RNG+0(%a2),%d5
        cmp.l   GH_V86_RNG+4(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d3,%d5
        sub.l   GH_V86_RNG+8(%a2),%d5
        cmp.l   GH_V86_RNG+12(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6                       /* LICAO 68000: shift imediato 1..8   */
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.s   .v88_ck_tick
.v88_ck_igual:
        moveq   #0,%d6
.v88_ck_tick:
/* Se o bloco gravou a amarela e o campo do jogo morreu, o caminho cheio teria
   descontado a trava neste quadro.  Descontar aqui, uma vez so, para a amarela
   nao virar eterna no cache. */
        tst.l   %d1
        bne.s   .v88_ck_fim
        tst.b   GH_V86_KEY+34(%a2)
        beq.s   .v88_ck_fim
        movea.l GH_V86_YPTR(%a2),%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v88_ck_fim:
        moveq   #1,%d0
        rts
.v88_ck_no:
        moveq   #0,%d0
        rts

        .align  2
.v88_fill:
/* V88 - assa a chave crua no bloco no caminho cheio (~0,7% dos quadros).  %a2 =
   base do bloco; %d5 (nrec) e %a1/%a3 NAO sao tocados.  %a6 e recarregado a
   partir de GH_V86_CURBLK porque .v37_lutador nao promete preserva-lo.  Pose
   fora da ROM grava 0xFFFFFFFF no ponteiro: nenhum frame de dentro da ROM vale
   isso, entao o bloco nunca casa (a V86 forçava o mesmo pelo teste de faixa). */
        move.l  GH_V86_CURBLK,%d0
        cmpi.l  #GH_V86_RAM,%d0
        bne.s   .v88_f_p2
        movea.l #GH_V37_PL1,%a6
        move.l  #GH_V38_YSAV,GH_V86_YPTR(%a2)
        bra.s   .v88_f_lut
.v88_f_p2:
        movea.l #GH_V37_PL2,%a6
        move.l  #GH_V38_YSAV+16,GH_V86_YPTR(%a2)
.v88_f_lut:
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_X0(%a2)
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_Y0(%a2)
        move.l  0x0034(%a6),GH_V86_KEY+0(%a2)
        move.l  0x0064(%a6),%d0
        move.l  %d0,GH_V86_KEY+4(%a2)
        move.l  0x0068(%a6),%d1
        move.l  %d1,GH_V86_KEY+8(%a2)
        move.l  0x006c(%a6),GH_V86_KEY+12(%a2)
        move.b  0x0003(%a6),GH_V86_KEY+28(%a2)
        move.b  0x0012(%a6),GH_V86_KEY+29(%a2)
        move.b  0x0143(%a6),GH_V86_KEY+30(%a2)
        move.b  0x0181(%a6),GH_V86_KEY+31(%a2)
        move.b  0x01a1(%a6),GH_V86_KEY+32(%a2)
        move.b  0x01bf(%a6),GH_V86_KEY+33(%a2)
        move.l  0x001a(%a6),%d2
        move.l  %d2,GH_V86_KEY+16(%a2)
        movea.l %d2,%a4
        sub.l   #0x00100000,%a4
        cmp.l   #0x00300000,%a4
        bcs.s   .v88_f_anim
        move.l  #0xffffffff,GH_V86_KEY+16(%a2)
        bra.s   .v88_f_am
.v88_f_anim:
        move.l  8(%a4),GH_V86_KEY+20(%a2)
        move.l  0x000c(%a4),GH_V86_KEY+24(%a2)
.v88_f_am:
        move.l  GH_V86_KEY+4(%a2),%d0
        or.l    GH_V86_KEY+8(%a2),%d0
        bne.s   .v88_f_am1
        movea.l GH_V86_YPTR(%a2),%a5
        tst.b   GH_V38_YTMR(%a5)
        beq.s   .v88_f_am0
.v88_f_am1:
        move.b  #1,GH_V86_KEY+34(%a2)
        bra.s   .v88_f_rng
.v88_f_am0:
        clr.b   GH_V86_KEY+34(%a2)
.v88_f_rng:
/* dxlo = -minL e spanx = 383 - (maxR - minL); dylo = -minT e
   spany = 223 - (maxB - minT).  Boxe encostado na borda foi rejeitado la em
   .v37_rect, entao os dois spans sao >= 0 quando a assinatura diz "pode
   deslocar"; se algum for negativo, nenhuma delta passa e o bloco refaz. */
        move.w  GH_V86_BB+0,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+0(%a2)
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #383,%d0
        move.l  %d0,GH_V86_RNG+4(%a2)
        move.w  GH_V86_BB+4,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+8(%a2)
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #223,%d0
        move.l  %d0,GH_V86_RNG+12(%a2)
        rts
        .endif

        .align  2
        .if     GH_V88_KEY == 0
.v86_key:
/* Monta GH_V86_KBUF (9 longs): posx de tela, base_y e a chave K0..K6.  So le
   %a6, GH_V37_ESQ/TOP e a trava da amarela.  Scratch: %d0..%d2 e %a0.  A
   formula de posicao e IDENTICA a de .v37_lutador (linhas 786..793), senao o
   deslocamento sai errado. */
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_KBUF+0
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_KBUF+4
        move.l  0x001a(%a6),%a5              /* roteiro do frame de animacao      */
        move.l  0x0034(%a6),GH_V86_KBUF+12   /* K1 tabelas de caixa do personagem  */
        moveq   #0,%d7                       /* 0 = pose utilizavel, 1 = fora      */
        move.l  %a5,%d1
        sub.l   #0x00100000,%d1
        cmp.l   #0x00300000,%d1
        bcc.w   .v86_k_ruim                  /* anim fora da ROM: .v37_lutador sai */
        move.l  GH_V86_KBUF+12,%d1
        sub.l   #0x00100000,%d1
        cmp.l   #0x00300000,%d1
        bcc.w   .v86_k_ruim                  /* hbox fora da ROM: idem             */
/* V86c - K0 sao os CINCO bytes do frame de animacao que .v37_lutador consulta
   (tabela GH_V37_TBL: vulneros em +8/+9/+A, golpe em +0C, empurrao em +0D, e o
   agarravel e gateado por +8/+9/+A), nao o ponteiro do frame.  Duas frames de
   animacao diferentes com os mesmos ids dao as MESMAS caixas, entao o cache
   passa a valer entre frames de animacao: a chave muda quando a GEOMETRIA pode
   mudar, nao quando o roteiro avanca.  Empurrao (+0D) vai nos bits 24..31 de
   K5.  ~100 ciclos de leitura contra ~2000 de recomeco. */
        .if     GH_V92_MEMO
/* V92 - a ROM e so um espelho do ponteiro do frame: ponteiro igual => ids
   iguais.  Acerto do memo custa 2 cmp.l e devolve K0 e o empurrao prontos.
   MORTO POR MEDIDA (docs/V92_CAIXAS_ZERO.md 5.2): o ponteiro muda todo quadro
   durante o pulo, entao o memo erra e nao sobra nada. */
        move.l  %a5,%d1
        lsr.l   #1,%d1
        andi.l  #0x00000007,%d1
        lsl.l   #4,%d1
        lea     GH_V92_MEMO_BASE,%a4
        adda.l  %d1,%a4
        cmp.l   (%a4),%a5
        bne.s   .v92_m_miss
        cmp.l   #GH_V92_MARK,12(%a4)
        bne.s   .v92_m_miss
        move.l  4(%a4),%d0
        move.l  8(%a4),%d3                /* empurrao ja nos bits 24..31   */
        moveq   #1,%d6                    /* acerto: nao ler o 0x0D        */
        bra.w   .v86_k_k0
.v92_m_miss:
        moveq   #0,%d6
        moveq   #0,%d3
        .endif
        .if     GH_V92_RAW
/* V92 - K0 = 8,9,A,C SEM correntes de shift.  `move.b` em registrador de dados
   escreve so o byte baixo, entao dois acessos dao exatamente o valor que a V86
   montava com cinco leituras, sete shifts e tres ors. */
        move.l  8(%a5),%d0
        move.b  0x0c(%a5),%d0
        .else
        move.b  8(%a5),%d0
        move.b  9(%a5),%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0a(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0c(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        .endif
        .if     GH_V92_MEMO
        move.l  %a5,(%a4)
        move.l  %d0,4(%a4)
        move.l  #GH_V92_MARK,12(%a4)
        .endif
        bra.w   .v86_k_k0
.v86_k_ruim:
        moveq   #1,%d7                       /* marca K5 com amarela=0xFF adiante   */
.v86_k_k0:
        move.l  %d0,GH_V86_KBUF+8            /* K0 ids do frame de animacao        */
        move.l  0x0064(%a6),GH_V86_KBUF+16   /* K2 hval/vval (alcance do agarrao)   */
        move.l  0x0068(%a6),GH_V86_KBUF+20   /* K3 hrad/vrad (alcance do agarrao)   */
        move.l  0x006c(%a6),GH_V86_KBUF+24   /* K4 hrad/vrad do agarravel           */
        moveq   #0,%d0
        move.b  0x0003(%a6),%d0              /* modo do personagem                  */
        moveq   #0,%d1
        move.b  0x0012(%a6),%d1              /* flip_x                              */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  GH_V86_KBUF+16,%d1
        or.l    GH_V86_KBUF+20,%d1
        bne.w   .v86_k_am1                   /* campo vivo: amarela desenhada       */
        move.l  %a6,%d2
        sub.l   #GH_V37_PL1,%d2
        lsr.l   #8,%d2
        lsr.l   #2,%d2
        lsl.l   #4,%d2
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d2,%a0
        tst.b   GH_V38_YTMR(%a0)
        beq.w   .v86_k_am0
.v86_k_am1:
        moveq   #1,%d2
        bra.w   .v86_k_ams
.v86_k_am0:
        moveq   #0,%d2
.v86_k_ams:
        lsl.l   #8,%d2
        lsl.l   #8,%d2
        or.l    %d2,%d0
        tst.l   %d7
        bne.w   .v86_k_ruimk                  /* pose fora: nao derefere, marca K5   */
        .if     GH_V92_MEMO
        tst.l   %d6
        bne.s   .v92_p_hit                    /* V92: empurrao ja memoizado          */
        .endif
        .if     GH_V92_RAW
/* V92 - long em 0x0A (alinhado): 0A 0B 0C 0D.  ror.l #8 poe 0D nos bits 24..31
   e a mascara limpa o resto.  Mesmo valor de `move.b 0x0d` + tres `lsl.l #8`. */
        move.l  0x000a(%a5),%d1
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        .else
        move.b  0x000d(%a5),%d1              /* id do empurrao                      */
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        .endif
        or.l    %d1,%d0
        .if     GH_V92_MEMO
        move.l  %d1,8(%a4)
        .endif
        bra.w   .v86_k_k5
        .if     GH_V92_MEMO
.v92_p_hit:
        or.l    %d3,%d0
        bra.w   .v86_k_k5
        .endif
.v86_k_ruimk:
        ori.l   #0x00ff0000,%d0              /* amarela=0xFF: chave que NUNCA casa
                                                com bloco gravado (so vale 0 ou 1)
                                                => pose fora da ROM refaz sempre  */
.v86_k_k5:
        move.l  %d0,GH_V86_KBUF+28           /* K5 modo|flip<<8|amarela<<16|emp<<24 */
        moveq   #0,%d0
        .if     GH_V92_RAW
/* V92 - os quatro porteiros vao direto para os quatro bytes do long +32: mesma
   informacao, mesma consistencia bloco/KBUF, nenhuma corrente de shift.  A
   ordem dos bytes dentro do long inverte (o 0x143 vira o byte mais alto), o
   que nao importa: a chave so precisa bater com ela mesma. */
        move.b  0x0143(%a6),GH_V86_KBUF+32
        move.b  0x0181(%a6),GH_V86_KBUF+33
        move.b  0x01a1(%a6),GH_V86_KBUF+34
        move.b  0x01bf(%a6),GH_V86_KBUF+35
        .else
        move.b  0x0143(%a6),%d0
        moveq   #0,%d1
        move.b  0x0181(%a6),%d1              /* no ar: muda o slot de cor           */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        moveq   #0,%d1
        move.b  0x01a1(%a6),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        moveq   #0,%d1
        move.b  0x01bf(%a6),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  %d0,GH_V86_KBUF+32           /* K6 porteiros do agarravel           */
        .endif
        .if     GH_V100_PS
/* V100 - espelho das mascaras de K5 (4 longs: FL,PU,MO,AM).  O bloco v2 guarda
   os campos UNICOS e a conferencia deriva a mascara de passadas por OR de
   dependencias, entao nao ha duplicata de long nem no bloco nem no espelho. */
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x0000ff00,%d0
        move.l  %d0,GH_V100_KB15+0
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0xff000000,%d0
        move.l  %d0,GH_V100_KB15+4
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x000000ff,%d0
        move.l  %d0,GH_V100_KB15+8
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x00ff0000,%d0
        move.l  %d0,GH_V100_KB15+12
        .endif
        rts
        .endif

        .align  2
.v86_store:
/* O caminho cheio acabou de desenhar e os registros JA estao no bloco, porque
   PWRITE espelha cada long em (%a2)+.  Aqui so fecha a contabilidade: nrec,
   chave, posicao, bbox e assinatura.  %a2 chegou como cursor do espelho. */
        move.l  GH_V86_CURBLK,%a4            /* base do bloco deste lutador       */
        move.l  %a2,%d5
        sub.l   %a4,%d5
        sub.l   #GH_V86_HDR,%d5
        lsr.l   #3,%d5                       /* = registros espelhados            */
        movea.l %a4,%a2                      /* devolve %a2 = base do bloco       */
        cmpi.l  #GH_V86_NREC,%d5
        bls.w   .v86_st_go
        addq.l  #1,GH_V86_STAT+16            /* estourou a capacidade do bloco    */
.v86_st_off:
        clr.w   GH_V86_FLAG(%a2)             /* assinatura zero => "refazer"      */
        rts
.v86_st_go:
        tst.l   %d5
        beq.w   .v86_st_off                  /* nada desenhado: nada a guardar    */
        move.w  %d5,GH_V86_CNT(%a2)
        cmpi.l  #64,%d5
        bls.w   .v86_st_n0
        addq.l  #1,GH_V86_STAT+12            /* streams acima de 64 registros     */
.v86_st_n0:
        .if     GH_V88_KEY
/* V88 - com a chave crua nao existe espelho de nove longs: a chave vai direto
   do lutador para o bloco.  %d5 (nrec) e %a1/%a3 nao sao tocados. */
        bsr.w   .v88_fill
        .else
        jsr     .v86_key                     /* monta KBUF com o estado de agora  */
        moveq   #8,%d6                       /* 9 longs: posx, base_y, K0..K6     */
        movea.l #GH_V86_KBUF,%a4
        lea     GH_V86_X0(%a2),%a5
.v86_st_key:
        move.l  (%a4)+,(%a5)+
        dbra    %d6,.v86_st_key
        .endif
        .if     GH_V88_KEY == 0
        move.l  GH_V86_BB+0,GH_V86_BBOX+0(%a2)
        move.l  GH_V86_BB+4,GH_V86_BBOX+4(%a2)
        .endif
/* Direito de deslocar = nenhum retangulo encostou na borda (o bbox entrega:
   L<0 vira minL<0, R>383 vira maxR>383, T<0 vira minT<0, B>223 vira maxB>223,
   e toda rejeicao arrasta um destes porque L<=R e T<=B) E o guarda atomica de
   .v37_rect nao cortou retangulo nenhum (C2 == C3). */
        move.w  GH_V86_BB+0,%d1
        ext.l   %d1
        bmi.w   .v86_st_nosh
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        cmpi.l  #383,%d1
        bgt.w   .v86_st_nosh
        move.w  GH_V86_BB+4,%d1
        ext.l   %d1
        bmi.w   .v86_st_nosh
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        cmpi.l  #223,%d1
        bgt.w   .v86_st_nosh
        move.b  GH_V38_C2,%d1
        cmp.b   GH_V38_C3,%d1
        bne.w   .v86_st_nosh
        move.w  #0xa500,GH_V86_FLAG(%a2)      /* vale deslocar tambem              */
        bra.w   .v86_st_fim
.v86_st_nosh:
        move.w  #0xa501,GH_V86_FLAG(%a2)      /* so vale com posicao identica      */
.v86_st_fim:
        addq.l  #1,GH_V86_STAT+20            /* stores concluidos                 */
        rts
        .endif

        .if     GH_V100_PS
/* =====================================================================
   V100-PS (GH_V100_PSFIX) — cache com carimbo POR PASSADA.
   Evidencia da sonda (docs/V94_ESTADO_SESSAO.md): os misses do pulo mudam
   apenas K0 (frame de anim) e K5 (modo/flip/amarela/empurrao); registros por
   passada = [golpe 0, vulneros 24, empurrao 8, agarravel 8, alcance 0].  O
   SK234 (rebuild so das passadas 0/1) fechou 0100=41 => o quadro restante do
   0100 e o burst dos rebuilds de 40 registros.  Aqui o bloco guarda 5
   carimbos (15 longs, GH_V100_KB15) e, no miss, refaz apenas as passadas cujo
   carimbo divergiu; as demais saem do proprio bloco transladadas por %d6
   (kernel de copia — provadamente barato).  Todas divergem => rebuild cheio
   (comportamento V91).  Acerto = mesmos 15 cmp.l; translado identico a
   .v86_t_move.  Contagem por passada mora no 4o long de cada grupo (byte
   baixo), entao o emit nao precisa recompor offsets.
   ===================================================================== */
        .align  2
.v100_try:
/* %d0=1 => fila preenchida por copia.  %d0=0 => refazer; mascara dos grupos
   divergentes (bit i = passada i) fica em GH_V100_EMASK.  Proibidos: %d4,
   %a1, %a2 (base do bloco), %a3, %a6. */
        moveq   #0,%d0
        move.w  GH_V100_FLAG1(%a2),%d1
        andi.w  #0xff00,%d1
        cmpi.w  #0xa500,%d1
        beq.w   .v100_tr_ok
        .if     GH_V100_PROBE
        addq.l  #1,GH_V100_HIS+48            /* sonda: FLAG invalido               */
        .endif
        move.l  #0x1f,GH_V100_EMASK          /* nunca gravado/invalido: cheio      */
        move.w  #0x7fff,GH_V100_MARK
        jsr     .v86_key                     /* KB15 tem de valer para o store     */
        bra.w   .v100_t_no
.v100_tr_ok:
        jsr     .v86_key                     /* KBUF + mascaras KB15               */
        moveq   #0,%d5                       /* mascara de passadas a refazer      */
        moveq   #0,%d1                       /* mascara de CAMPOS divergentes      */
        move.l  GH_V100_STAMP+0(%a2),%d0
        cmp.l   GH_V86_KBUF+8,%d0            /* K0: g0,g1,g2                        */
        beq.s   .v100_c1
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+0
.v100_c1:
        move.l  GH_V100_STAMP+4(%a2),%d0
        cmp.l   GH_V86_KBUF+12,%d0           /* K1: g0,g1,g2                        */
        beq.s   .v100_c2
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+4
.v100_c2:
        move.l  GH_V100_STAMP+8(%a2),%d0
        cmp.l   GH_V86_KBUF+16,%d0           /* K2: g4                              */
        beq.s   .v100_c3
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+8
.v100_c3:
        move.l  GH_V100_STAMP+12(%a2),%d0
        cmp.l   GH_V86_KBUF+20,%d0           /* K3: g4                              */
        beq.s   .v100_c4
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+12
.v100_c4:
        move.l  GH_V100_STAMP+16(%a2),%d0
        cmp.l   GH_V86_KBUF+24,%d0           /* K4: g3                              */
        beq.s   .v100_c5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+16
.v100_c5:
        move.l  GH_V100_STAMP+20(%a2),%d0
        cmp.l   GH_V100_KB15+0,%d0           /* FLIP: g0,g1                         */
        beq.s   .v100_c6
        ori.l   #3,%d5
        addq.l  #1,GH_V100_HIS+20
.v100_c6:
        move.l  GH_V100_STAMP+24(%a2),%d0
        cmp.l   GH_V100_KB15+4,%d0           /* EMPURRAO: g0,g2                     */
        beq.s   .v100_c7
        ori.l   #5,%d5
        addq.l  #1,GH_V100_HIS+24
.v100_c7:
        move.l  GH_V100_STAMP+28(%a2),%d0
        cmp.l   GH_V100_KB15+8,%d0           /* MODO: g0,g3                         */
        beq.s   .v100_c8
        ori.l   #9,%d5
        addq.l  #1,GH_V100_HIS+28
.v100_c8:
        move.l  GH_V100_STAMP+32(%a2),%d0
        cmp.l   GH_V100_KB15+12,%d0          /* AMARELA: g0,g4                      */
        beq.s   .v100_c9
        ori.l   #17,%d5
        addq.l  #1,GH_V100_HIS+32
.v100_c9:
        move.l  GH_V100_STAMP+36(%a2),%d0
        cmp.l   GH_V86_KBUF+32,%d0           /* K6: g3                              */
        beq.s   .v100_g5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+36
.v100_g5:
        move.l  %d1,GH_V100_FLD
        tst.l   %d5
        beq.s   .v100_g6
        cmpi.l  #0x1f,%d5
        bne.s   .v100_g7
        addq.l  #1,GH_V100_HIS+40
        bra.s   .v100_g6
.v100_g7:
        addq.l  #1,GH_V100_HIS+44
.v100_g6:
        tst.l   %d5
        bne.w   .v100_t_bad
/* tudo igual: translado legitimo? (mesmas guardas de .v86_t_move) */
        move.l  GH_V86_KBUF+0,%d2
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        tst.b   GH_V100_FLAG1+1(%a2)         /* clamp => so posicao identica       */
        bne.w   .v100_bad1f
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_bad1f
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_bad1f
        move.l  %d2,%d6                      /* delta empacotado (dx<<16 | dy)     */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v100_t_vivo
.v100_bad1f:
        .if     GH_V100_PROBE
        addq.l  #1,GH_V100_HIS+52            /* sonda: clamp/bbox rejeitou         */
        .endif
        moveq   #0x1f,%d5
.v100_t_bad:
        addq.l  #1,GH_V86_STAT+8             /* miss (comparacao de carimbos)      */
        move.l  %d5,GH_V100_EMASK
        moveq   #0,%d0
        rts
.v100_t_no:
        moveq   #0,%d0
        rts
/* ---- copia integral (mesma de .v86_t_vivo, enderecos v2) ---- */
        .align  2
.v100_t_vivo:
/* Amarela presa por trava: desconta o timer tambem no caminho de copia
   (identico a .v86_t_vivo default, que le KBUF). */
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64                    */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68                    */
        bne.w   .v100_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada     */
        and.l   #0x00ff0000,%d1
        beq.w   .v100_tick0
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v100_tick0:
        moveq   #0,%d5
        move.w  GH_V100_CNT1(%a2),%d5        /* n registros gravados               */
        move.l  %d5,%d3
        tst.l   %d6
        bne.w   .v100_st1
        addq.l  #1,GH_V86_STAT+0
        bra.w   .v100_st2
.v100_st1:
        addq.l  #1,GH_V86_STAT+4
.v100_st2:
        lea     GH_V100_HDR(%a2),%a0
        tst.l   %d5
        beq.w   .v100_t_done
        .if GH_V100_ZCP
        cmpi.l  #GH_V100_ZCP,%d5
        bls.s   .v100_zcp0
        moveq   #GH_V100_ZCP,%d5
.v100_zcp0:
        .endif
        subq.l  #1,%d5
        .if     GH_V102_UNRL
        move.l  %a0,%a3                      /* V102D: copia desenrolada x4        */
        move.l  %d5,%d1
        lsr.l   #2,%d1
        beq.s   .v100_cp1
        move.l  %d1,%d2
        subq.l  #1,%d2
.v100_cp4:
        move.l  0(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  4(%a0),(%a1)+
        move.l  8(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  12(%a0),(%a1)+
        move.l  16(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  20(%a0),(%a1)+
        move.l  24(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  28(%a0),(%a1)+
        lea     32(%a0),%a0
        dbra    %d2,.v100_cp4
.v100_cp1:
        and.l   #3,%d5
        beq.s   .v100_cpfim
        subq.l  #1,%d5
.v100_cp0:
        move.l  (%a0)+,%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)+
        move.l  (%a0)+,(%a1)+
        dbra    %d5,.v100_cp0
.v100_cpfim:
        .else
.v100_cp:
        move.l  (%a0)+,%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  4(%a0),(%a1)+
        dbra    %d5,.v100_cp
        .endif
        .if GH_V100_ZCP
        move.w  %d3,%d1
        subq.w  #GH_V100_ZCP,%d1
        bls.s   .v100_zcpfim
        lsl.w   #3,%d1
        adda.w  %d1,%a0
        adda.w  %d1,%a1
.v100_zcpfim:
        .endif
        add.w   %d3,%d4
.v100_t_done:
        moveq   #1,%d0
        rts
/* ---- um lutador ---- */
        .align  2
.v100_um:
/* Entrada/saida iguais a .v86_um: %a1 cursor da fila, %a2 base do bloco, %a6
   lutador.  No miss refaz so as passadas marcadas; o resto copia do bloco. */
        jsr     .v100_try
        tst.l   %d0
        bne.w   .v100_um_fim
        move.l  #0x7fff8000,GH_V86_BB        /* minL=+inf, maxR=-inf               */
        move.l  #0x7fff8000,GH_V86_BB+4      /* minT=+inf, maxB=-inf               */
        move.b  #1,GH_V86_BB+GH_V86_ACT      /* liga o coletor de bbox             */
        move.l  %a2,GH_V86_CURBLK
        move.l  GH_V100_EMASK,%d5
        cmpi.l  #0x1f,%d5
        beq.w   .v100_full
/* ---- parcial: o translado das partes mantidas tem de ser legitimo ---- */
        tst.b   GH_V100_FLAG1+1(%a2)
        bne.w   .v100_full
        move.w  GH_V100_CNT1(%a2),%d1
        beq.w   .v100_full
        move.l  GH_V86_KBUF+0,%d2            /* dx agora - X0 gravado              */
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2
        sub.l   GH_V86_Y0(%a2),%d3
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_full
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_full
        move.l  %d2,GH_V100_DX
        move.l  %d3,GH_V100_DY               /* dy assinado ANTES da mascara       */
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        move.l  %d6,GH_V100_DLT
        move.w  #0,GH_V100_MARK              /* store faz uniao do bbox            */
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_pa2
        addq.l  #1,GH_V100_PART1
        bra.s   .v100_pa0
.v100_pa2:
        addq.l  #1,GH_V100_PART2
.v100_pa0:
/* prefixos old: OFFS[i] = registros das passadas 0..i-1 (longs) */
        movea.l #GH_V100_OFFS,%a4
        movea.l GH_V86_CURBLK,%a5
        moveq   #0,%d7
        movea.l #0,%a3
.v100_p1:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a5,%d1.w),%d2
        andi.l  #0xff,%d2
        add.l   %d2,%d7
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p1
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)              /* OFFS[5] = total velho              */
/* copia para o scratch as passadas a manter (na ordem) */
        movea.l #GH_V100_SCR,%a5
        movea.l #0,%a3
.v100_p2:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  (%a4,%d0.w),%d2
        addq.l  #4,%d0
        move.l  (%a4,%d0.w),%d1
        sub.l   %d2,%d1                      /* n_i velho                          */
        beq.s   .v100_p2n
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_p2n
        movea.l GH_V86_CURBLK,%a0
        lea     GH_V100_HDR(%a0),%a0
        move.l  %d2,%d0
        lsl.l   #3,%d0
        adda.l  %d0,%a0
        subq.l  #1,%d1
.v100_p3:
        move.l  (%a0)+,(%a5)+
        move.l  (%a0)+,(%a5)+
        dbra    %d1,.v100_p3
.v100_p2n:
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p2
/* emite na ordem 0..4: refaz via .v37_lutador ou copia do scratch transladando.
   .v37_lutador destroi %d0..%d7 e %a0/%a4/%a5 => tudo que atravessa o jsr
   mora em GH_V100_OFFS. */
        lea     GH_V100_HDR(%a2),%a2         /* %a2 = cursor do espelho (PWRITE)   */
        movea.l #GH_V100_SCR,%a5
        move.l  %a5,GH_V100_SCRP
        move.l  #0,GH_V100_PFX
        movea.l #0,%a3
.v100_e1:
        movea.l GH_V100_SCRP,%a5
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a0,%d1.w),%d2
        andi.l  #0xff,%d2                    /* n velho da passada                */
        move.l  %d2,%d3
        move.l  GH_V100_EMASK,%d5
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_ere
        tst.l   %d2
        beq.s   .v100_ew                     /* nada a copiar nesta passada       */
        add.l   %d3,GH_V100_PFX
        move.l  GH_V100_DLT,%d6
        subq.l  #1,%d2
.v100_e2:
        move.l  (%a5)+,%d0
        add.l   %d6,%d0
        move.l  %d0,(%a1)+
        move.l  %d0,(%a2)+
        move.l  (%a5)+,(%a1)+
        move.l  (%a5)+,(%a2)+
        dbra    %d2,.v100_e2
        bra.s   .v100_ew
.v100_ere:
        move.l  %a2,GH_V100_MSAV
        jsr     .v37_lutador                 /* usa %a6 e %a3, avanca %a1 e %d4    */
        move.l  %a2,%d3
        sub.l   GH_V100_MSAV,%d3
        lsr.l   #3,%d3                       /* n novo desta passada              */
        add.l   %d3,GH_V100_PFX
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
.v100_ew:
        move.l  %a5,GH_V100_SCRP
        move.b  %d3,GH_V100_CNTS1(%a0,%d1.w)   /* contagem nova (byte baixo)   */
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.w   .v100_e1
        move.l  GH_V100_PFX,%d0
        add.w   %d0,%d4                      /* copia nao roda .v46_*: soma a mao  */
        bra.w   .v100_um_fecho
/* ---- rebuild cheio (comportamento V91) ---- */
        .align  2
.v100_full:
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_fu2
        addq.l  #1,GH_V100_FULL1
        bra.s   .v100_fu0
.v100_fu2:
        addq.l  #1,GH_V100_FULL2
.v100_fu0:
        move.l  #0x1f,GH_V100_EMASK
        move.w  #0x7fff,GH_V100_MARK
        lea     GH_V100_HDR(%a2),%a2
        movea.l #0,%a3
.v100_fp:
        move.l  %a2,GH_V100_OFFS+56          /* snapshot do cursor                 */
        jsr     .v37_lutador
        move.l  %a2,%d0
        sub.l   GH_V100_OFFS+56,%d0
        lsr.l   #3,%d0                       /* registros desta passada           */
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  %d0,GH_V100_CNTS1(%a0,%d1.w)
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_fp
.v100_um_fecho:
        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                  */
        jmp     .v100_store
.v100_um_fim:
        rts
/* ---- fecha o bloco v2 ---- */
        .align  2
.v100_store:
/* O emit ja escreveu registros (fila+espelho) e as contagens por passada.
   Aqui: nrec, carimbos vivos -> bloco, X0/Y0, bbox (no parcial, uniao com o
   velho transladado, porque as partes mantidas nao passaram pelo coletor) e a
   assinatura. */
        movea.l GH_V86_CURBLK,%a4
        move.l  %a2,%d5
        sub.l   %a4,%d5
        sub.l   #GH_V100_HDR,%d5
        lsr.l   #3,%d5
        movea.l %a4,%a2                      /* %a2 := base do bloco               */
        cmpi.l  #GH_V100_NREC,%d5
        bls.w   .v100_sgo
        addq.l  #1,GH_V86_STAT+16            /* estourou a capacidade              */
.v100_soff:
        clr.w   GH_V100_FLAG1(%a2)
        rts
.v100_sgo:
        tst.l   %d5
        beq.w   .v100_soff
        move.w  %d5,GH_V100_CNT1(%a2)
        cmpi.l  #64,%d5
        bls.s   .v100_sn0
        addq.l  #1,GH_V86_STAT+12
.v100_sn0:
        tst.w   GH_V100_MARK
        bne.w   .v100_sbb                    /* cheio: nada mantido, bbox fresco   */
        move.l  GH_V100_DX,%d0
        move.l  GH_V100_DY,%d1
        move.w  GH_V100_BBOX1+0(%a2),%d2     /* minL = min(oldL+dx, BB)            */
        ext.l   %d2
        add.l   %d0,%d2
        move.w  GH_V86_BB+0,%d3
        ext.l   %d3
        cmp.l   %d3,%d2
        bls.s   .v100_u0
        move.l  %d3,%d2
.v100_u0:
        move.w  GH_V100_BBOX1+2(%a2),%d3     /* maxR = max(oldR+dx, BB)            */
        ext.l   %d3
        add.l   %d0,%d3
        move.w  GH_V86_BB+2,%d6
        ext.l   %d6
        cmp.l   %d6,%d3
        bge.s   .v100_u1
        move.l  %d6,%d3
.v100_u1:
        move.w  GH_V100_BBOX1+4(%a2),%d6     /* minT = min(oldT+dy, BB)            */
        ext.l   %d6
        add.l   %d1,%d6
        move.w  GH_V86_BB+4,%d7
        ext.l   %d7
        cmp.l   %d7,%d6
        bls.s   .v100_u2
        move.l  %d7,%d6
.v100_u2:
.v100_u2:
        move.w  GH_V100_BBOX1+6(%a2),%d7     /* maxB = max(oldB+dy, BB)            */
        ext.l   %d7
        add.l   %d1,%d7
        move.w  GH_V86_BB+6,%d0              /* dx nao serve mais: %d0 livre       */
        ext.l   %d0
        cmp.l   %d0,%d7
        bge.s   .v100_u3
        move.l  %d0,%d7
.v100_u3:
        move.w  %d2,GH_V86_BB+0
        move.w  %d3,GH_V86_BB+2
        move.w  %d6,GH_V86_BB+4
        move.w  %d7,GH_V86_BB+6
.v100_sbb:
/* carimbos vivos -> bloco (passo 12 -> 16; o byte +12 de cada grupo ja contem
   a contagem gravada pelo emit e nao e tocada aqui) */
        move.l  GH_V86_KBUF+8,GH_V100_STAMP+0(%a2)
        move.l  GH_V86_KBUF+12,GH_V100_STAMP+4(%a2)
        move.l  GH_V86_KBUF+16,GH_V100_STAMP+8(%a2)
        move.l  GH_V86_KBUF+20,GH_V100_STAMP+12(%a2)
        move.l  GH_V86_KBUF+24,GH_V100_STAMP+16(%a2)
        move.l  GH_V100_KB15+0,GH_V100_STAMP+20(%a2)
        move.l  GH_V100_KB15+4,GH_V100_STAMP+24(%a2)
        move.l  GH_V100_KB15+8,GH_V100_STAMP+28(%a2)
        move.l  GH_V100_KB15+12,GH_V100_STAMP+32(%a2)
        move.l  GH_V86_KBUF+32,GH_V100_STAMP+36(%a2)
        move.l  GH_V86_KBUF+0,GH_V86_X0(%a2)
        move.l  GH_V86_KBUF+4,GH_V86_Y0(%a2)
/* BUG (heranca v1->v2): a copia BB -> BBOX do bloco sumiu quando o
   layout virou STAMP; o try le GH_V100_BBOX1 e nunca ninguem gravou ali.
   Gravamos agora, com o BB FINAL (depois da uniao do parcial). */
        move.l  GH_V86_BB+0,GH_V100_BBOX1+0(%a2)
        move.l  GH_V86_BB+4,GH_V100_BBOX1+4(%a2)
/* assinatura: mesmo teste da V86 (bbox dentro da tela e C2==C3) */
        move.w  GH_V86_BB+0,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        cmpi.l  #383,%d1
        bgt.w   .v100_snosh
        move.w  GH_V86_BB+4,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        cmpi.l  #223,%d1
        bgt.w   .v100_snosh
        move.b  GH_V38_C2,%d1
        cmp.b   GH_V38_C3,%d1
        bne.w   .v100_snosh
        addq.l  #1,GH_V100_HIS+56            /* sonda: stores a500                 */
        move.w  #0xa500,GH_V100_FLAG1(%a2)
        bra.w   .v100_sfim
.v100_snosh:
        addq.l  #1,GH_V100_HIS+60            /* sonda: stores a501                 */
        move.w  #0xa501,GH_V100_FLAG1(%a2)
.v100_sfim:
        addq.l  #1,GH_V86_STAT+20            /* stores concluidos                  */
        rts
        .endif
