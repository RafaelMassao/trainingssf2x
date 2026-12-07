/* ===========================================================================
 * V18 - GHOST DO DUMMY (grava e reproduz o manche do P2)
 * ---------------------------------------------------------------------------
 * Medido nesta ROM (parecer em reversal_impl/V18_VIABILIDADE_GHOST.md):
 *
 *  - O handler nativo de input le as tres portas uma vez por frame, nesta ordem:
 *      0x0E9962  move.w 0x00804020,%d3   IN2 (HK do P2 = bit14, fichas, start)
 *      0x0E9972  move.w 0x00804000,%d0   IN0 (direcao + 3 socos dos dois lados)
 *      0x0E9986  move.w 0x00804010,%d0   IN1 (LK/MK dos dois lados)
 *    e escreve os espelhos ja em polaridade "apertado = 1":
 *      0xFF808B (%a5@139) = direcao + socos do P2  (bit0 direita, 1 esquerda,
 *                                                     2 baixo, 3 cima, 4 LP, 5 MP, 6 HP)
 *      0xFF808A (%a5@138) = chutes do P2           (bit0 LK, 1 MK, 2 HK)
 *
 *  GRAVAR: no gate do IN2 (a primeira leitura de manche do frame) os espelhos
 *  ainda guardam o frame anterior, entao copiamos 2 bytes para o buffer.
 *  GH_SEQ/GH_SEEN garantem no maximo um entry por frame.
 *
 *  TOCAR: o mesmo gate le o entry e pre-calcula as palavras que os tres gates
 *  vao forcar. Os gates substituem SOMENTE os bits do P2 (o byte baixo do IN0,
 *  que e o P1, fica intacto; ficha/start no IN2 tambem). E o mesmo caminho que
 *  ja move o boneco no agarrao de reversao (rev_p2_input_v13).
 *
 *  CROSS-UP: a direcao vai para o buffer em coordenada RELATIVA (bit0 frente,
 *  bit1 costas). Na reproducao o espelho e reconvertido para a tela conforme o
 *  lado em que o boneco esta naquele frame, entao o record toca espelhado
 *  sozinho se o P1 pular por tras.
 *
 *  GATILHO: 2 fichas = comeca a gravar. 1 ficha = para de gravar e toca; se ja
 *  esta tocando, 1 ficha = para. Ficha continua somando credito (autorizado).
 *  So age dentro da luta (global 0x000A) e para se o menu abrir.
 *
 *  LOOP: linha nova no menu (id 12). LOOP=NAO para no fim do record; LOOP=SIM
 *  volta ao frame 0 sem restaurar posicao/vida/meter, que e o comportamento
 *  pedido ("reinicia os movimentos de onde ele esta").
 *
 *  AVISO: "GRAVANDO"/"TOCANDO" desenhado pelo proprio HUD, no lugar das etiquetas
 *  (os 81 objetos reservados nao comportam as 53 etiquetas + o aviso).
 *
 *  RAM: cabecalho 0xFF3000..0xFF301F, buffer 0xFF3020..0xFF794F
 *       = 18736 B = 9368 frames = 157 s a 59,6374 Hz.
 * ==========================================================================*/

        .equ GH_MAGIC,      0x00ff3000   /* word 0x4748 */
        .equ GH_STATE,      0x00ff3002   /* 0 parado, 1 gravando, 2 tocando */
        .equ GH_FLAGS,      0x00ff3003   /* bit0 = LOOP */
        .equ GH_ERR,        0x00ff3004   /* bit0 canario, bit1 estourou o buffer */
        .equ GH_BANNER,     0x00ff3005   /* 1 = o aviso ocupou os registros neste frame */
        .equ GH_LEN,        0x00ff3006   /* word: frames gravados */
        .equ GH_POS,        0x00ff3008   /* word: frame do buffer em reproducao */
        .equ GH_CAP,        0x00ff300A   /* word: 9368 */
        .equ GH_SEQ,        0x00ff300C   /* word: ticks de VBlank */
        .equ GH_SEEN,       0x00ff300E   /* word: ultimo seq processado pelo gate */
        .equ GH_COIN,       0x00ff3010   /* byte: ficha apertada no frame anterior */
        .equ GH_CTIMER,     0x00ff3011   /* byte: janela da segunda ficha */
        .equ GH_FRESH,      0x00ff3012   /* byte: primeiro frame do play nao avanca */
        .equ GH_FACE,       0x00ff3013   /* byte: 1 = boneco olhando para a esquerda */
        .equ GH_SET0,       0x00ff3014   /* word: bits forcados no IN0 (ativa-baixo) */
        .equ GH_SET1,       0x00ff3016   /* word: bits forcados no IN1 */
        .equ GH_SET2,       0x00ff3018   /* word: bits forcados no IN2 */
        .equ GH_SCRATCH,    0x00ff3019   /* byte: valor para o formatador decimal */
        .equ GH_LIVE,       0x00ff301A   /* word: empresta %d0 ao gate vivo */
        .equ GH_BUF,        0x00ff3020
        .equ GH_BUFEND,     0x00ff7950
        .equ GH_FRAMES,     9368
/* V18i - o buffer foi dividido em duas metades e uma gravacao nova passa a ser
 * escrita na metade em que a gravacao ANTERIOR nao esta.  Assim o primeiro
 * frame de gravacao nao apaga mais nada: se a gravacao nao vingou (menos de
 * GH_MINREC frames - rebote da ficha, dedo tremido, uma ficha a mais do que o
 * usuario queria), a maquina desfaz e a sequencia antiga volta a tocar.
 * As variaveis novas moram no sobra do fim do buffer (0xFF7940..0xFF7947),
 * longe do canario (0xFF794E) e de qualquer registro (maximo 0xFF7927). */
       .equ GH_HALF,       4664           /* frame inicial da metade 1 */
       .equ GH_CAPREC,     4660           /* frames por metade (~78 s) */
/* V20: bloco proprio do aviso, no topo da janela do overlay (slots 621..800).
 * Os registros do banner escritos no meio da passagem do HUD eram destruidos ~1
 * vez a cada 7 quadros por outro escritor da faixa; no bloco reservado (desenhado
 * depois de clear_overlay_tail) nada mais encosta.  20 registros = 160 bytes. */
       .equ GH_BN_BLOCK,   0x00701830
       .equ GH_BN_BANK2,   0x00709830
       .equ GH_MINREC,     45             /* gravacao menor que isso e descartada */
/* V18j - o usuario comparou com o lua do FightCade: la o par RAPIDO (PLIM-PLIM,
 * 60-180 ms) e o que grava, e o toque ESPACADO e o que toca.  Com GH_DBNC=12
 * acontecia o contrario: o segundo flanco do PLIM-PLIM caia dentro da janela de
 * rebote, era jogado fora, e a ROM tratava o par como um toque simples (tocava).
 * S60 Hz: 12 frames = 200 ms, maior que o intervalo de um duplo toque rapido de
 * verdade.  GH_DBNC agora vale 3 frames (50 ms), que ainda engole o tremor de
 * contato de um unico clique (medido nas sondas: re-bordas a 8 frames vinham de
 * PULSO de teste, nao de dedo) e deixa passar o PLIM-PLIM mais apressado.
 * GH_MINREC=45 continua: gravar e parar a ficha em menos de 0,75 s desfaz e
 * devolve o record anterior.  Com DBNC=3 o terceiro toque de um PLIM-PLIM-PLIM
 * cai nessa faixa, entao "parei sem querer" volta a ser o record velho tocando,
 * que e o comportamento pedido. */
       .equ GH_DBNC,       3              /* frames ignorando re-borda da ficha */
        .equ GH_XBASE,      0x00ff7940     /* word: metade em uso (0 ou GH_HALF) */
        .equ GH_XPLEN,      0x00ff7942     /* word: duracao da gravacao anterior */
        .equ GH_XDBNC,      0x00ff7944     /* byte: janela anti-rebote da ficha */
/* V30 - cache da rampa das barras de stun.  Moram na folga entre o fim do
 * arquivo de registros (maximo 0xFF7927, nota da V18i) e as variaveis da V18i
 * em 0xFF7940, entao nenhum frame gravado encosta aqui.  Cada balde ocupa uma
 * palavra empacotada (caneta-2 << 8) | linha, ou $FFFF quando o scan nao achou
 * cor nenhuma. */
        .equ GH_V30_CACHE,  0x00ff7928     /* 6 palavras: (caneta<<8)|linha    */
        .equ GH_V30_OK,     0x00ff7934     /* byte: 1 = cache valida           */
        .equ GH_V30_CNT,    0x00ff7935     /* byte: reciclagem do scan         */
        .equ GH_V30_LCOL,   0x00ff7936     /* word: cor escolhida no balde anterior */
        .equ GH_V30_BPEN,   0x00ff7938     /* byte: caneta - 2 do melhor achado */
        .equ GH_V30_BLIN,   0x00ff7939     /* byte: linha do melhor achado      */

        .equ GH_MIRRORA,    0x00ff808a   /* %a5@138: chutes do P2 */
        .equ GH_MIRRORB,    0x00ff808b   /* %a5@139: direcao + socos do P2 */
        .equ GH_PORT_IN2,   0x00804020
        .equ GH_PORT_IN1,   0x00804010   /* IN1: LK/MK dos dois lados */
        .equ GH_PORT_IN0,   0x00804000   /* IN0: byte baixo = P1, byte alto = P2 */
        .equ GH_COINMASK,   0x3000       /* IN2: Coin1 0x1000 | Coin2 0x2000, ativa-baixo */
/* V18h: janela do segundo toque ampliada de 45 para 60 frames (~1 s).  Com a
 * ficha agora tambem significando "toca de novo" na expiracao, 45 frames era
 * apertado para mao humana e o toque duplo virava dois toques simples. */
/* V18i: 60 -> 75 frames (~1,25 s).  O usuario relatou que, no meio do treino,
 * o segundo toque do par chegava depois da janela: a maquina entao comecava a
 * tocar (toque simples) e o toque seguinte virava parada, nunca gravacao.
 * Junto com o anti-rebote, o par de fichas fica perdoado de ser lento.  V18j nao
 * mexe aqui: a janela larga continua certa, porque o que estava errado era o
 * piso (rebote), nao o teto.  Par rapido grava, par lento tambem grava, toque
 * sozinho toca. */
        .equ GH_WIN_COIN,   75
        .equ GH_P2X,        0x00ff8854   /* objeto P2, +6 */
        .equ GH_P1X,        0x00ff8454   /* objeto P1, +6 */

/* ---------------------------------------------------------------------------
 * 1) Tick uma vez por VBlank (chamado no inicio de rev_engine_v11).
 * --------------------------------------------------------------------------*/
gh_v18_tick_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        cmpi.w  #0x4748,GH_MAGIC
        beq.w   .gh_tick_ready
        bsr.w   gh_v18_init_v18
.gh_tick_ready:
        addq.w  #1,GH_SEQ
        jsr     gh_v20_decay_v20            /* V20: sombra do stun do boneco escorre */
        cmpi.w  #0x000a,0x00ff8008
        beq.w   .gh_tick_fight
        clr.b   GH_STATE
        clr.b   GH_CTIMER
        /* V18f: fora da luta (pose de vitoria, intervalo de round) a maquina da
         * ficha nao roda; sem re-sincronizar o nivel, GH_COIN ficava preso em 1
         * e NENHUMA ficha virava borda quando a luta voltasse - era o ghost
         * "morto" que o usuario via depois de gravar uma vez. */
        move.b  #0,GH_COIN
        bra.w   .gh_tick_out
.gh_tick_fight:
        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        /* V18f: com o menu aberto o ghost PAUSA em vez de morrer.  Antes o tick
         * zerava GH_STATE/GH_CTIMER: entrar no menu de madrugada jogava fora a
         * gravacao e, como a ficha e lida aqui, nenhuma ficha funcionava com o
         * menu aberto ("basta entrar no menu e da ruim").  Os gates dao bypass
         * enquanto o menu esta aberto, entao o manche volta para o P1 e a
         * navegacao funciona; ao fechar, a gravacao/tocada continua de onde parou. */
        bra.w   .gh_tick_out
.gh_tick_coin:
        bsr.w   gh_v18_coin_v18
        tst.b   GH_STATE
        beq.w   .gh_tick_out
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_WINDOW
        clr.b   REV2_INJCNT
.gh_tick_out:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

gh_v18_init_v18:
        move.w  #0x4748,GH_MAGIC
        clr.b   GH_STATE
        move.b  #1,GH_FLAGS
        clr.b   GH_ERR
        clr.b   GH_BANNER
        clr.w   GH_LEN
        clr.w   GH_POS
        move.w  #GH_CAPREC,GH_CAP
        clr.w   GH_SEQ
        clr.w   GH_SEEN
        clr.b   GH_COIN
        clr.b   GH_CTIMER
        move.b  #1,GH_FRESH
        move.w  #0x4748,GH_BUFEND-2
        clr.b   GH_SCRATCH
        clr.w   GH_XBASE                     /* V18i */
        clr.w   GH_XPLEN
        clr.b   GH_XDBNC
        /* V20: sombra de stun do boneco (0xFF301C/0xFF301D).  Os enderecos vao
         * escritos aqui porque os .equ GH20_* nascem depois, no apendice V20. */
        clr.b   0x00ff301c
        clr.b   0x00ff301d
        rts

gh_v18_coin_v18:
/*  Maquina da ficha.  IN2 e linha ativa-baixo, entao FICHA APERTADA = bit 0:
 *  o valor mascarado vale GH_COINMASK (todos soltos) quando nao tem nada
 *  apertado.  GH_COIN lembra o ultimo nivel, entao so a BORDA (soltada ->
 *  apertada) conta como toque.
 *
 *  parado + 1a ficha            -> arma a janela (GH_CTIMER frames)
 *  janela aberta + 2a ficha      -> GRAVANDO (buffer zerado, canario conferido)
 *  janela estourou sem 2a ficha  -> V18h: TOCANDO, se houver record integro
 *  GRAVANDO + ficha              -> TOCANDO (POS = 0, primeiro frame nao avanca)
 *  TOCANDO + ficha               -> PARADO (e cancela a janela pendente)
 *  V18i: GRAVANDO + ficha com menos de GH_MINREC frames gravados -> DESFAZ
 *  (volta a gravacao anterior, na outra metade do buffer) em vez de tocar um
 *  fiapo de registro; e uma borda de ficha dentro de GH_DBNC frames da anterior
 *  e descartada como rebote/dois-toques-de-um-toque-so.
 *  ficha solta                  -> janela continua contando para tras, assim o
 *                                  segundo toque pode ser um apertar novo com o
 *                                  botao ficar solto no meio (2 toques de verdade)
 *
 *  V18h - pedido do usuario: "apos a gravacao, se eu apertar ficha ele para e
 *  nao grava novamente e nem toca o replay anterior".  Em PARADO o toque simples
 *  nao fazia absolutamente nada (so a dupla ficha agia), entao depois de parar
 *  uma tocada o boneco ficava mudo.  Agora: 1 ficha = tocar o record anterior
 *  (uma vez, ou em loop se LOOP=SIM no menu) e 2 fichas = gravar por cima,
 *  quantas vezes quiser.  O toque duplo nao entra em conflito com o simples
 *  porque o replay so comeca quando a janela expira, e a segunda ficha chega
 *  antes disso.
 */
        move.w  GH_PORT_IN2,%d0
        andi.w  #GH_COINMASK,%d0
        cmpi.w  #GH_COINMASK,%d0
        beq.w   .gh_coin_released
/* ---- pelo menos uma ficha apertada neste frame ---- */
        tst.b   GH_COIN
        bne.w   .gh_coin_out                   /* vinha apertada: nao e borda */
        tst.b   GH_XDBNC
        bne.w   .gh_coin_out                   /* V18i: re-borda, mesmo toque */
        move.b  #1,GH_COIN
        move.b  #GH_DBNC,GH_XDBNC              /* V18i: trava os proximos frames */
        tst.b   GH_STATE
        bne.w   .gh_coin_second
        tst.b   GH_CTIMER
        bne.w   .gh_coin_start
        move.b  #GH_WIN_COIN,GH_CTIMER         /* primeira ficha: arma a janela */
        bra.w   .gh_coin_out
.gh_coin_start:
/* 2a ficha dentro da janela: comecar a gravar.  V18i - a gravacao nova e
 * escrita na outra metade do buffer, entao a sequencia anterior continua
 * inteira la ate esta ser confirmada (GH_XPLEN guarda a duracao dela). */
        clr.b   GH_CTIMER
        move.w  GH_LEN,GH_XPLEN
        tst.w   GH_LEN
        beq.w   .gh_cs_go                      /* sem gravacao anterior: nada a */
        tst.w   GH_XBASE
        beq.s   .gh_cs_hi
        clr.w   GH_XBASE
        bra.s   .gh_cs_go
.gh_cs_hi:
        move.w  #GH_HALF,GH_XBASE
.gh_cs_go:
        bsr.w   gh_v18_canary_v18
        tst.b   GH_ERR
        beq.w   .gh_coin_fresh
        /* V18f: GH_ERR so era limpo em gh_v18_init_v18, que roda quando o MAGIC
         * se perde - ou seja, um erro (canario/buffer) matava o ghost ate
         * desligar a placa: gravava uma vez e depois nao gravava nem tocava.
         * Agora qualquer erro vira re-inicio: o record antigo e perdido (que e
         * a sobrescrita que o usuario quer) e a gravacao comeca. */
        move.b  GH_FLAGS,%d1
        bsr.w   gh_v18_init_v18
        move.b  %d1,GH_FLAGS
        move.b  #1,GH_COIN                     /* a ficha continua apertada */
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out
.gh_coin_fresh:
        clr.b   GH_ERR
        clr.w   GH_LEN
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out
.gh_coin_second:
        cmpi.b  #1,GH_STATE
        bne.w   .gh_coin_stop                  /* TOCANDO: ficha = parar */
/* GRAVANDO + ficha.  V18i: menos de GH_MINREC frames nao e uma sequencia de
 * treino (e rebote, ou uma ficha a mais), entao DESFAZ a gravacao e devolve a
 * anterior, que segue intacta na outra metade.  Sem anterior (GH_XPLEN = 0),
 * toca o que tem. */
        move.w  GH_LEN,%d0
        cmpi.w  #GH_MINREC,%d0
        bcs.w   .gh_coin_undo
        clr.w   GH_XPLEN
        move.b  #2,GH_STATE
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        bra.w   .gh_coin_out
.gh_coin_undo:
        move.w  GH_XPLEN,%d0
        beq.w   .gh_coin_undo_none
        tst.w   GH_XBASE
        beq.s   .gh_cu_hi
        clr.w   GH_XBASE
        bra.s   .gh_cu_go
.gh_cu_hi:
        move.w  #GH_HALF,GH_XBASE
.gh_cu_go:
        move.w  %d0,GH_LEN
        clr.w   GH_XPLEN
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #2,GH_STATE                    /* toca a gravacao de antes */
        bra.w   .gh_coin_out
.gh_coin_undo_none:
        clr.w   GH_XPLEN
        move.b  #2,GH_STATE
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        bra.w   .gh_coin_out
.gh_coin_stop:
        clr.b   GH_STATE
        clr.b   GH_ERR                         /* V18f */
        clr.b   GH_CTIMER                      /* V18h: cancelar replay pendente */
        bra.w   .gh_coin_out
/* ---- nenhuma ficha apertada ---- */
.gh_coin_released:
        move.b  #0,GH_COIN
        tst.b   GH_XDBNC                       /* V18i: anti-rebote anda */
        beq.s   .gh_db_done
        subq.b  #1,GH_XDBNC
.gh_db_done:
        tst.b   GH_CTIMER
        beq.w   .gh_coin_out
        subq.b  #1,GH_CTIMER
        bne.w   .gh_coin_out
/* V18h: a janela do segundo toque estourou sem segundo toque.  Em PARADO, com
 * record e canario ok, isso e o pedido "toca de novo".  Sem record (GH_LEN = 0)
 * ou com erro, nao faz nada - o toque simples continua inocuo ate existir
 * alguma gravacao, e o toque duplo continua sendo gravacao por cima. */
        tst.b   GH_STATE
        bne.w   .gh_coin_out
        tst.b   GH_ERR
        bne.w   .gh_coin_out
        tst.w   GH_LEN
        beq.w   .gh_coin_out
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #2,GH_STATE
.gh_coin_out:
        rts
gh_v18_canary_v18:
        bclr    #0,GH_ERR
        cmpi.w  #0x4748,GH_BUFEND-2
        beq.w   .gh_canary_ok
        bset    #0,GH_ERR
.gh_canary_ok:
        rts

/* ---------------------------------------------------------------------------
 * 2) Gate do IN2. Substitui as 6 bytes originais de 0x0E9962 (jmp da ROM4).
 *    Devolve %d3 pronto para cair em 0x0E9968 (not.w %d3 / lsr.w #8 / lsr.w #4
 *    / andi.w #4), ou seja, o HK do P2 ja com o ghost aplicado.
 * --------------------------------------------------------------------------*/
gh_v18_gate_in2_v18:
        /* V19: sem chamador (o gate da ROM4 foi removido do build).  Mantido por
         * referencia historica; nao custa nada porque nao e visitado. */
        move.w  GH_PORT_IN2,%d3                /* a instrucao original, reproduzida */
        bsr.w   gh_v18_gate_in2_step_v18       /* V18d: o passo e compartilhado */
        bsr.w   gh_v18_gate_in2b_v18
        rts
/* V18d: passo do ghost isolado da leitura de porta. */
/* Decide GH_SET0/1/2 uma vez por frame (GH_SEEN) e nao depende de %d3. */
        .globl  gh_v18_gate_in2_step_v18
gh_v18_gate_in2_step_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   MENU_OPEN                      /* V18f: pausa, nao descarta */
        bne.w   .gh_g2_tail
        tst.b   GH_STATE
        beq.w   .gh_g2_tail
        move.w  GH_SEQ,%d0
        cmp.w   GH_SEEN,%d0
        bne.w   .gh_g2_work
        bra.w   .gh_g2_tail                    /* handler rodou de novo no mesmo frame */
.gh_g2_work:
        move.w  %d0,GH_SEEN
        bsr.w   gh_v18_facing_v18
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g2_play
/* ---------- GRAVANDO ---------- */
/* V18e: o usuario joga com o P1 e o boneco (P2) obedece.  A amostra vem das
 * portas cruas (ativa-baixo, invertidas aqui), porque os espelhos 0xFF8087/
 * 0xFF8086 ja saem do poller congelados pelos gates deste mesmo frame.     */
/* Byte0: direcao + socos do P1, em coordenada relativa ao boneco.          */
        movea.l #GH_BUF,%a0
        move.w  GH_LEN,%d1
        add.w   GH_XBASE,%d1                   /* V18i: metade em uso */
        add.w   %d1,%d1
        lea     0(%a0,%d1.w),%a1
        move.w  GH_PORT_IN0,%d0
        not.w   %d0
        andi.w  #0x007f,%d0                    /* bits 0..6 = P1 */
        bsr.w   gh_v18_mirror_dir_v18          /* tela -> relativo do boneco */
        /* V18f: sem o eori.b #0x03.  Ele forçava os dois bits de direcao no
         * idle (0x00 virava 0x03), e na tocada 0x03 => SET0=0xFC00, ou seja
         * direita E esquerda "apertadas": o boneco andava sozinho no começo da
         * gravacao.  Tambem invertia o sentido: agora o que o P1 aperta vira o
         * mesmo movimento de tela para o P2, entao direita no meu manche faz o
         * boneco ir para tras dele, como o usuario pediu. */
        move.b  %d0,0(%a1)
/* Byte1: chutes do P1 (bit0 LK, bit1 MK, bit2 HK), sem espelhamento.       */
        move.w  GH_PORT_IN1,%d0
        not.w   %d0
        andi.w  #0x0007,%d0
        move.b  %d0,1(%a1)
        addq.w  #1,GH_LEN
        move.w  GH_LEN,%d0
        cmp.w   GH_CAP,%d0
        bcs.w   .gh_g2_reallive
        /* V18f: encher o buffer nao e erro.  Antes lacava GH_ERR (que bloqueava
         * toda gravacao futura) e zerava GH_LEN (a tocada viria 1 frame).
        * Agora so para de gravar e toca o buffer inteiro. */
        clr.w   GH_XPLEN                       /* V18i: estourou a metade = confirma */
        move.b  #2,GH_STATE
        move.b  #1,GH_FRESH
        bra.w   .gh_g2_tail
/* Ainda gravando: devolve a amostra de agora ao boneco, pelo mesmo caminho */
/* da reproducao, assim o P2 faz o golpe enquanto o P1 esta parado.         */
.gh_g2_reallive:
        moveq   #0,%d1
        move.w  GH_LEN,%d1
        subq.w  #1,%d1
        move.w  %d1,GH_POS
        bra.w   .gh_g2_load
/* ---------- TOCANDO ---------- */
.gh_g2_play:
        tst.b   GH_FRESH
        beq.w   .gh_g2_step
        clr.b   GH_FRESH
        bra.w   .gh_g2_load
.gh_g2_step:
        move.w  GH_POS,%d0
        addq.w  #1,%d0
        move.w  %d0,GH_POS
        cmp.w   GH_LEN,%d0
        bcs.w   .gh_g2_load
        btst    #0,GH_FLAGS
        beq.w   .gh_g2_end
        clr.w   GH_POS
        bra.w   .gh_g2_load
.gh_g2_end:
        clr.b   GH_STATE
        bra.w   .gh_g2_tail
.gh_g2_load:
        movea.l #GH_BUF,%a0
        move.w  GH_POS,%d1
        add.w   GH_XBASE,%d1                   /* V18i: metade em uso */
        add.w   %d1,%d1
        lea     0(%a0,%d1.w),%a1
        moveq   #0,%d0
        move.b  0(%a1),%d0
        bsr.w   gh_v18_mirror_dir_v18          /* relativo -> tela, no lado de agora */
        lsl.w   #8,%d0
        not.w   %d0
        andi.w  #0xff00,%d0
        move.w  %d0,GH_SET0
        moveq   #0,%d0
        move.b  1(%a1),%d0                     /* bit0 LK, bit1 MK, bit2 HK */
        move.w  %d0,%d1
        andi.w  #0x0003,%d1
        lsl.w   #4,%d1
        not.w   %d1
        andi.w  #0x0030,%d1
        move.w  %d1,GH_SET1
        btst    #2,%d0
        bne.w   .gh_g2_hk
        move.w  #0x4000,%d1                    /* HK solto = nivel 1 no bit14 */
        bra.w   .gh_g2_hk2
.gh_g2_hk:
        moveq   #0,%d1                         /* apertado = nivel 0 */
.gh_g2_hk2:
        move.w  %d1,GH_SET2
.gh_g2_tail:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts
/* V18d: o poller que a LUTA usa mora na ROM3, nao na ROM4. */
/* Em 0x1BB4 ele le o IN2 em %d0 e deriva %d3 (bit14 = HK do P2), escrevendo */
/* 0xFF808A em 0x1C40; em 0x1C2E le o IN1 que alimenta os mesmos bits. */
/* Sem estes dois stubs nenhum chute do record chegava ao boneco. */
/* Cada stub reproduz os 6 bytes originais e volta com jmp, sem mexer na pilha. */
        .globl  gh_v18_gate_in2_live_v18
gh_v18_gate_in2_live_v18:
        move.w  GH_PORT_IN2,%d0                    /* os 6 bytes de 0x1BB4 */
        /* V19: o teste de estado e de frame ANDA para fora do passo.  Sem ghost
         * nao escreve GH_LIVE nem chama nada; com o passo ja feito neste frame
         * (GH_SEEN == GH_SEQ) so injeta.  Isso devolve os ciclos que o movem do
         * passo cobrava a cada visita do poller. */
        tst.b   GH_STATE
        beq.w   .gh_g4_out
        move.w  GH_SEQ,%d1
        cmp.w   GH_SEEN,%d1
        beq.w   .gh_g4_inject
        move.w  %d0,GH_LIVE                        /* %d0 e scratch dentro do passo */
        bsr.w   gh_v18_gate_in2_step_v18
        move.w  GH_LIVE,%d0
.gh_g4_inject:
        andi.w  #0xbfff,%d0                        /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d0
.gh_g4_out:
        jmp     0x00001bba

        .globl  gh_v18_aux_in1_live_v18
gh_v18_aux_in1_live_v18:
        move.w  GH_PORT_IN1,%d0                    /* os 6 bytes de 0x1C2E */
        bsr.w   gh_v18_gate_in1_v18
        jmp     0x00001c2c

/* ---------------------------------------------------------------------------
 * 3) Gates do IN0/IN1/IN2. GH_STATE=1 congela o P1 e manda o comando
 *    gravado para o P2; GH_STATE=2 injeta o buffer no P2.
 * --------------------------------------------------------------------------*/
gh_v18_gate_in0_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g0_out
        cmpi.b  #2,GH_STATE
        beq.w   .gh_g0_play
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g0_out
/* GRAVANDO: meio do P2 liberado para o SET0 e P1 todo solto (congelado). */
        andi.w  #0x00ff,%d0
        ori.w   #0x00ff,%d0
        or.w    GH_SET0,%d0
        rts
.gh_g0_play:
        andi.w  #0x00ff,%d0                    /* preserva o P1 inteiro */
        or.w    GH_SET0,%d0
.gh_g0_out:
        rts

gh_v18_gate_in1_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g1_out
        cmpi.b  #2,GH_STATE
        beq.w   .gh_g1_play
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g1_out
/* GRAVANDO: bits 0..2 (LK/MK/HK do P1) soltos e bits 4/5 do P2 no comando. */
        andi.w  #0xffcf,%d0
        ori.w   #0x0007,%d0
        or.w    GH_SET1,%d0
        rts
.gh_g1_play:
        andi.w  #0xffcf,%d0                    /* so os bits 4/5 (LK/MK do P2) */
        or.w    GH_SET1,%d0
.gh_g1_out:
        rts

gh_v18_gate_in2b_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g3_out
        tst.b   GH_STATE                       /* V18e: vale gravando e tocando */
        beq.w   .gh_g3_out
        andi.w  #0xbfff,%d3                    /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d3
.gh_g3_out:
        rts

/* ---------------------------------------------------------------------------
 * 4) Auxiliares.
 * --------------------------------------------------------------------------*/
gh_v18_facing_v18:
        move.w  GH_P2X,%d0
        cmp.w   GH_P1X,%d0
        blt.w   .gh_face_right
        move.b  #1,GH_FACE
        rts
.gh_face_right:
        clr.b   GH_FACE
        rts

gh_v18_mirror_dir_v18:
        /* %d0 = byte de direcao+socos. Troca frente/tras conforme o lado do
           boneco; a operacao e identica para gravar e para tocar. Nao usa %d2. */
        tst.b   GH_FACE
        beq.w   .gh_md_out
        move.w  %d0,%d1
        andi.w  #0x0003,%d1
        beq.w   .gh_md_out
        cmpi.w  #0x0003,%d1
        beq.w   .gh_md_out
        eori.b  #0x03,%d0
.gh_md_out:
        rts

/* ---------------------------------------------------------------------------
 * 5) Linha LOOP do menu (id global 12) e aviso do HUD.
 * --------------------------------------------------------------------------*/
gh_v18_cycle_loop_v18:
        /* V18b: linha booleana com o mesmo contrato das outras - ESQUERDA sozinha
         * devolve NAO, FRENTE (ou B1 junto) poe SIM.  O bchg puro toggleava em
         * qualquer toque, entao passar correndo pela linha ligava/desligava o
         * loop "por acaso" e o QA nao tinha como medir 1,1,0,0.  %d0 e a mascara
         * de teclas do frame (bit0 frente, bit1 costas, bit4 B1), igual a
         * rev_step_v17.  %d0 intacto, %d1/%d2 preservados. */
        movem.l %d1-%d2,-(%sp)
        btst    #1,%d0
        beq.w   .gh_cycle_loop_sim
        btst    #0,%d0
        bne.w   .gh_cycle_loop_sim
        btst    #4,%d0
        bne.w   .gh_cycle_loop_sim
        bclr    #0,GH_FLAGS
        bra.w   .gh_cycle_loop_out
.gh_cycle_loop_sim:
        bset    #0,GH_FLAGS
.gh_cycle_loop_out:
        movem.l (%sp)+,%d1-%d2
        rts

gh_v18_label_loop_v18:
        lea     gh_v18_txt_loop(%pc),%a0
        rts

gh_v18_value_loop_v18:
        lea     gh_v18_txt_nao(%pc),%a0
        btst    #0,GH_FLAGS
        beq.w   .gh_v18_loop_out
        lea     gh_v18_txt_sim(%pc),%a0
.gh_v18_loop_out:
        rts

gh_v18_banner_v18:
        /* Chamado por draw_boxer_hud_fast_v7 logo antes das etiquetas.
           GH_BANNER=1 pede ao HUD para pular as 53 etiquetas: os 81 registros
           reservados nao comportam as etiquetas e o aviso juntos.
           Na entrada: %a1 = cursor do overlay, %a4 = paleta, %d0/%d1 = x/y. */
        moveq   #0,%d7
        move.b  GH_STATE,%d7
        beq.w   .gh_bn_off
        /* 0x30 = screen 32: faixa livre acima da caixa do HUD (o checker comeca
         * em 48 e as barras em 86, medido em v20q-D), entao o aviso nunca pisa
         * linha de carga nenhuma.  Uma tarja solida de 10 tiles atras do texto
         * foi testada (CRC 64D523B8) e REPROVADA: a medicao quadro a quadro
         * (v20burst, 21 quadros seguidos gravando com HUD ligado) mostrou o
         * texto corretamente em 20 quadros e invisivel em 1 -- os 10 registros
         * extras empurram as letras para o fim da fila de objetos, que e o
         * primeiro trecho cortado quando o quadro esta cheio.  Os contadores de
         * diagnostico (0xFF301E/0xFF301F) provam que o banner escreve os mesmos
         * 25 registros em todo quadro, entao a perda e de lista, nao de codigo.
         * Sem a tarja o texto e sempre o mais antigo e fica legivel. */
        movea.l #GH_BN_BLOCK,%a1      /* bloco reservado (V20) */
        movea.l #GH_BN_BANK2,%a3
        move.w  #0x0096,%d0              /* V27: +6 px, junto com o texto deslocado do painel */
        move.w  #0x0030,%d1
        cmpi.b  #1,%d7
        bne.w   .gh_bn_play
        lea     gh_v18_txt_rec(%pc),%a0
        bsr.w   gh_v18_str_v18
        bra.w   .gh_bn_secs
.gh_bn_play:
        lea     gh_v18_txt_play(%pc),%a0
        bsr.w   gh_v18_str_v18
.gh_bn_secs:
        move.w  GH_LEN,%d3
        moveq   #0,%d2
        move.w  #60,%d4                 /* SUBQ aceita no maximo 8: subdivisao por
                                           subtracao com o divisor em registrador */
.gh_bn_div:
        cmp.w   %d4,%d3
        bcs.w   .gh_bn_got
        sub.w   %d4,%d3
        addq.w  #1,%d2
        bra.w   .gh_bn_div
.gh_bn_got:
        cmpi.w  #99,%d2
        bcs.w   .gh_bn_clamp
        moveq   #99,%d2
.gh_bn_clamp:
        bsr.w   gh_v18_dec_v18
        lea     gh_v18_txt_s(%pc),%a0
        bsr.w   gh_v18_str_v18
        btst    #0,GH_FLAGS
        beq.w   .gh_bn_out
        lea     gh_v18_txt_loop_on(%pc),%a0
        bsr.w   gh_v18_str_v18
.gh_bn_out:
        rts
.gh_bn_off:
        movea.l #GH_BN_BLOCK,%a1      /* sem ghost: limpa o aviso reservado */
        jsr     clear_overlay_tail
        clr.b   GH_BANNER
        rts

gh_v18_str_v18:
        movem.l %a0/%a2-%a6,-(%sp)
        move.b  #1,GH_BANNER
        jsr     draw_text
        movem.l (%sp)+,%a0/%a2-%a6
        rts

gh_v18_dec_v18:
        move.b  %d2,GH_SCRATCH
        lea     GH_SCRATCH,%a0
        movem.l %a0/%a2-%a6,-(%sp)
        move.b  #1,GH_BANNER
        jsr     draw_decimal_byte
        movem.l (%sp)+,%a0/%a2-%a6
        rts

        .align 2
gh_v18_txt_loop:
        .asciz "LOOP"
gh_v18_txt_sim:
        .asciz "SIM "
gh_v18_txt_nao:
        .asciz "NAO "
gh_v18_txt_rec:
        .asciz "GRAVANDO"
/* Rotina de quadrado de tarja (16 px, tile 0xF25C + attr 0x1109).  Fica aqui de
 * reserva: a V20 mediu que cada registro extra na fila de objetos custa legibili-
 * dade no aviso, entao ela NAO e chamada pelo banner -- serve para fundo de rotulo
 * em regioes do HUD que nao brigam com o limite da lista.  Come %d0 em 16 px e
 * %a1 em um registro; escreve nos dois bancos porque o jogo troca a pagina no IRQ. */
.gh_bn_tile:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .gh_bn_tile_skip
        move.w  %d0,%d2
        ori.w   #0xe000,%d2
        move.w  %d2,(%a1)
        move.w  %d1,2(%a1)
        move.w  #0xf25c,4(%a1)
        move.w  #0x1109,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d2,(%a3)
        move.w  %d1,2(%a3)
        move.w  #0xf25c,4(%a3)
        move.w  #0x1109,6(%a3)
        addi.w  #16,%d0
        adda.l  #8,%a1
        rts
.gh_bn_tile_skip:
        addi.w  #16,%d0
        rts

gh_v18_txt_play:
        .asciz "TOCANDO "
gh_v18_txt_s:
        .asciz "S"
gh_v18_txt_loop_on:
        .asciz " LOOP"

