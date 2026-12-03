/* ============================================================================
 * V11 - executor de reversal com catalogo por personagem (apêndice sobre a base V9S intocada).
 *
 * Adiciona:
 *   1) rev_object_hook_v11 - trampoline chamado pelo nativo em CPU 0x782A0
 *      (ROM3), o único ponto por frame em que o jogo limpa +0x169;
 *   2) rev_engine_v11 - episódio, gatilho, janela, consumo e diagnósticos,
 *      chamado uma vez por VBlank pelo wrapper já existente;
 *   3) suporte de menu - aba DUMMY passa a ter 4 linhas com janela visível de
 *      3 (scroll) e a linha REV controla REV_MODE.
 *
 * Regras de segurança: nunca escreve no P1, nunca mexe em contadores de carga,
 * nunca derruba pedido nativo (a limpeza é replicada para todos os objetos) e
 * so pede especial no personagem que tiver catalogo (REV2_NCAND > 0).
 * ==========================================================================*/

        .equ OBJ_REV_P2,       0xffff884e   /* o jogo forma o ponteiro com a palavra alta FFFF */
        .equ REV_F_STATE,      0x03
        .equ REV_F_X,          0x06         /* word: coordenada X do objeto */
        .equ REV_F_SUB,        0x04
        .equ REV_F_HITFRZ,     0x47         /* contador de hit-freeze (Sako: 0xFF8895
                                               = 0xFF884E+0x47).  Diferencia o contato
                                               de verdade do "08" que a guarda baixa
                                               segura sozinha. */
        .equ REV_F_SPID,       0x86         /* id do especial realmente iniciado (canal A) */
        .equ REV_F_SPID2,      0x88         /* id do especial realmente iniciado (canal B, usado pelo Ken) */
        .equ REV_F_CHAR,       0x391
        .equ REV_F_FLAG,       0x169        /* limpa em 0x782A0, lida em 170 sítios */
        .equ REV_F_ID,         0x16a
        .equ REV_F_STR,        0x16b
        .equ REV_F_PREVIN,       0x394   /* input anterior do objeto (borda de pressao) */

        .equ REV_BLOCK,        0x00ff7950   /* 32 bytes: 0xFF7950..0xFF796F (janela sem referencia no dump) */
        .equ REV_MODE,         0x00ff7950   /* 0 OFF, 1 FIXO, 2 ALEAT */
        .equ REV_TRIGGER,      0x00ff7951   /* 0 SEMPRE, 1 UMA, 2 QUEDA, 3 EMPE */
        .equ REV_ARM,          0x00ff7952   /* hook pode escrever neste frame */
        .equ REV_EPISODE,      0x00ff7953
        .equ REV_KNOCK,        0x00ff7954
        .equ REV_WINDOW,       0x00ff7955   /* frames de armo restantes */
        .equ REV_ID,           0x00ff7956
        .equ REV_STR,          0x00ff7957
        .equ REV_CHAR,         0x00ff7958
        .equ REV_ONCE,         0x00ff7959
        .equ REV_SEED,         0x00ff795a   /* word */
        .equ REV_SCROLL,       0x00ff795c
        .equ REV_PREV_STATE,   0x00ff795d
        .equ REV2_ARMST,       0x00ff7963   /* V16: byte - ultimo +03 que ARMOU o pedido
                                               (so o objeto alvo escreve aqui; REV_D_STATE
                                               e poluido pelos outros objetos, pois o sitio
                                               roda ~2,5 vezes por frame) */
        .equ REV_MAGIC,        0x00ff795e   /* word 0x5256 */
        .equ OBJ_REV_P1,       0xffff844e   /* alvo alternativo (QA) */
        .equ REV2_BLOCK,       0x00ff7ac0   /* 32 bytes: 0xFF7AC0..0xFF7ADF (validado na sonda zero) */
        .equ REV2_TARGET,      0x00ff7ac0   /* 0 = dummy e o P2 (padrao), 1 = P1 (banco de QA) */
/* V17: REV2_FZLIVE mora no byte ALTO da palavra REV2_TARGET.  O alvo e lido
   sempre como byte (move.b REV2_TARGET) e a inicializacao zera os 32 bytes,
   entao este buraco nunca foi escrito por ninguem.  Contador de "congelamento
   de hit visto ha pouco": prova de contato real para o estado 08. */
        .equ REV2_FZLIVE,      0x00ff7ac1
        .equ REV2_OBJPTR,      0x00ff7ac2   /* long: objeto que o hook/motor observam */
        .equ REV2_GOLPE,       0x00ff7ac6   /* indice da candidata (linha GOLPE) */
        .equ REV2_FORCA,       0x00ff7ac7   /* codigo de forca 0/2/4 (linha FORCA) */
        .equ REV2_NCAND,       0x00ff7ac8   /* candidatas do personagem atual */
        .equ REV2_DEFPICK,     0x00ff7ac9   /* candidata padrao do FIXO */
        .equ REV2_IDNOW,       0x00ff7aca   /* id efetivamente pedido */
        .equ REV2_STRNOW,      0x00ff7acb   /* forca efetivamente pedida */
        .equ REV2_CHAR,        0x00ff7acc   /* personagem da lista em uso */
        .equ REV2_LASTCHAR,    0x00ff7acd   /* personagem que originou GOLPE/FORCA */
        .equ REV2_POOL,        0x00ff7ace   /* byte: bit i = candidata i na lista do ALEAT */
        .equ REV2_FMODE,       0x00ff7acf   /* byte (meta alta da palavra do pool, que
                                               nunca e escrita por word): forca
                                               permitida no ALEAT: 0 = sorteia,
                                               1 = so FRACO, 2 = so MEDIO, 3 = so FORTE */
        .equ REV2_TBLBASE,     0x00ff7ad0   /* long: base da lista do personagem */
        .equ REV2_NAMEBUF,     0x00ff7ad4   /* 12 bytes: nome de 8 + NUL */
        .equ REV_CAT_STEP,     12           /* tamanho de uma candidata */
        .equ REV_D_HOOK,       0x00ff7af0   /* chamadas brutas do sitio */
        .equ REV_D_APPLY,      0x00ff7af2   /* escritas de especial aplicadas */
        .equ REV_D_FIRED,      0x00ff7af4   /* reversal de verdade executado */
        .equ REV_D_EXPIRE,     0x00ff7af6   /* janelas vencidas sem executar */
        .equ REV_D_EPIS,       0x00ff7960   /* word: episodios de dano iniciados (motor) */
        .equ REV_D_STATE,      0x00ff7962   /* byte: +03 visto no sitio */
        .equ REV_D_NATIVE,     0x00ff7964   /* long: ultimo %a6 */
        .equ REV_D_SKIP,       0x00ff7af8   /* word: episodios ignorados (UMA ja resolvida) */
        .equ REV_D_PTR2,       0x00ff7968   /* long: %a6 quando a palavra baixa era 884E */
        .equ REV_D_MATCH,      0x00ff796c   /* word: chamadas com baixa 884E */
        .equ REV_D_P2OK,       0x00ff796e   /* word: chamadas em que cmpa.l casou com OBJ_REV_P2 */
        /* Canal B (injecao de input do P2). 0xFF7AFA..0xFF7AFF e fila livre:
           so REV_D_SKIP ocupa 7AF8/7AF9. */
        .equ REV2_INJW,        0x00ff7afa   /* word: bits de P2 forcados na leitura do IN0 */
        .equ REV2_INJCNT,      0x00ff7afc   /* byte: leituras do gate que aceitam o pedido */
        .equ REV2_KIND,        0x00ff7afd   /* byte: 0 = especial (canal nativo), 1 = agarrao */
        .equ REV2_FZ_LIVE,     5             /* V17: visitas do hook com +0x47 != 0 que
           valem como "acabou de ter contato".  O sitio roda ~2,5 vezes por frame,
           entao 5 visitas ~= 2 frames. */
        .equ REV_WIN_HOLD,     6             /* V15: visitas do hook em estado livre ate
           expirar (~2,5 frames).  Antes 16 (~6 frames):
           sobrava tempo para o adversario entrar na
           caixa e sair agarrão sem hit nenhum. */
        .equ REV2_THR_RANGE, 88            /* unidades de X: caixa LARGA.  Continua no
                                               canal do especial e na checagem de contato
                                               da borda do 08, que e onde 88 foi validado
                                               na bateria (kd fired=9, thr, leve, combo). */
        .equ REV2_THR_TIGHT, 78            /* V17d: alcance REAL do agarrão.  Medido em
                                               mame_v17_blk2.lua: armada com dx=62 a
                                               reversao AGARRA (P1 cai em 14 e os lados se
                                               trocam no trace); armada com dx=86/88 o jogo
                                               le frente+botao como SOCOC normal do dummy
                                               (P1 em 0E, nenhum 14).  A referencia (Sako)
                                               poe a caixa em 78..84, entao 78 e o teto em
                                               que ainda agarra: dentro agarrao, fora nada
                                               e pressionado (nada de soco no vazio e nada
                                               de "anda e agarra").  Vale para os caminhos
                                               que armam o agarrao e para a mascara. */
        .equ REV_WIN_GRAB,   250          /* pedido vivo durante queda/agarrao (~100 frames) */
        .equ INJ_FRAMES,       24           /* leituras com o pedido "pressionado" */
        .equ INJ_FRAMES_V15,   8            /* V15: teto real do pedido de agarrão */
        .equ P2_DIR_RIGHT,     0x0100
        .equ P2_DIR_LEFT,      0x0200
        .equ P2_BTN_LP,        0x1000
        .equ P2_BTN_MP,        0x2000
        .equ P2_BTN_HP,        0x4000

        .equ REV_KEN,          0x04
        .equ REV_WIN_DEFAULT,  50
        .equ REV_WIN_WAKE,     40           /* escritas depois de sair da queda (subida) */
        .equ REV_WIN_THR,      40           /* V17d: frames LIVRES depois de um toque em
                                               que o pedido de agarrão ainda pode nascer.
                                               Medido: o bloqueio empurra os dois, e sem
                                               limite o motor recarregava REV_WINDOW todo
                                               VBlank para sempre -- o boneco guardava
                                               rancor do hit e agarrava quem chegasse
                                               40..60 frames depois (lag[63,65] no trace
                                               da sonda).  20 frames e generoso o basta
                                               para o P1 colado voltar ao alcance. */

/* ---------------------------------------------------------------------------
 * 1) Trampoline. ROM3 0x782A0 tinha 6 bytes: 7000 1D40 0169
 *    (moveq #0,%d0 / moveb %d0,+0x169(%a6)); o builder troca por
 *    jmp rev_object_hook_v11. %a6 é o ponteiro do objeto em processamento.
 *    No fim reproduzimos %d0=0 e as flags que o sítio deixava (Z=1,C=0,V=0,N=0).
 * --------------------------------------------------------------------------*/
rev_object_hook_v11:
        movem.l %a0-%a2/%d1-%d2,-(%sp)
        addq.w  #1,REV_D_HOOK               /* chamadas brutas do sitio 0x782A0 */
        move.l  %a6,REV_D_NATIVE            /* ponteiro completo do objeto em %a6 */
        move.w  %a6,%d1
        cmpi.w  #0x884e,%d1                 /* mesma palavra baixa do bloco do P2 */
        bne.w   .rev_hook_word_ok
        addq.w  #1,REV_D_MATCH
        move.l  %a6,REV_D_PTR2
.rev_hook_word_ok:
        moveq   #0,%d0
        move.b  %d0,REV_F_FLAG(%a6)         /* réplica exata da limpeza nativa */
        move.l  %a6,%d2
        cmp.l   REV2_OBJPTR,%d2             /* alvo efetivo: P2 por padrao */
        bne.w   .rev_hook_out
        addq.w  #1,REV_D_P2OK               /* chamadas que casaram com o alvo */
        movea.l %a6,%a0
        move.b  REV_F_STATE(%a6),%d1
        move.b  %d1,REV_D_STATE             /* estado visto no sítio */
        tst.b   REV_MODE
        beq.w   .rev_hook_out
        tst.b   REV_ARM
        beq.w   .rev_hook_out
        tst.b   REV2_INJCNT                 /* pressao viva: borda em TODO frame
                                               (nao so no contato), senao o jogo
                                               refaz a copia +0x392->+0x394 no frame
                                               livre e o agarrao nao sai na subida.
                                               Amarrado ao contador: nao deixa o
                                               manche do P2 em autofire depois. */
        beq.w   .rev_hook_state
        move.w  #0,REV_F_PREVIN(%a0)
        bsr.w   rev_inject_mask_v13           /* reavalia ALCANCE e a mascara a cada
                                                 frame: a versa anterior congela-
                                                 va a mascara do ultimo frame de
                                                 contato e reproduzia frente+botao
                                                 as cegas por 24 frames - longe
                                                 demais isso e soco, nao agarrao */
.rev_hook_state:
        move.b  REV_F_STATE(%a0),%d1
/* V17 - amostra do congelamento de hit (+0x47): a prova de que houve toque.
   Medido na sonda mame_v17_blk.lua (motor parado, quatro fases de 300 frames):
   guarda baixa segurada sem ninguem batendo = estado 02 e zero de hit-freeze;
   guarda baixa + P1 colado batendo medio = estado 08 com 72 frames de
   hit-freeze nos dois objetos; guarda em pe batida = 36; dummy passivo
   apanhando = 37.  O 08 ate e o stun do bloqueio, mas quem da a certeza do
   toque e o congelamento, entao ele vira condicao.  Reabastece enquanto
   +0x47 != 0 e decai uma visita por visita em zero. */
        move.b  REV_F_HITFRZ(%a0),%d2
        beq.w   .rev_hook_fz_decay
        move.b  #REV2_FZ_LIVE,REV2_FZLIVE
        bra.w   .rev_hook_state_go
.rev_hook_fz_decay:
        tst.b   REV2_FZLIVE
        beq.w   .rev_hook_state_go
        subq.b  #1,REV2_FZLIVE
.rev_hook_state_go:
        cmpi.b  #0x0e,%d1                   /* dano de verdade: basta a borda */
        beq.w   .rev_hs_hurt
        cmpi.b  #0x08,%d1                   /* bloqueio: borda + congelamento + caixa */
        beq.w   .rev_hs_block
        cmpi.b  #0x14,%d1                   /* queda: arma na borda e so segura a janela */
        beq.w   .rev_hs_knock
        cmpi.b  #0x06,%d1                   /* pouso/levantada: so conta como */
        bne.w   .rev_hook_free              /* contato SE VEIO DE 14, porque 06 */
        cmpi.b  #0x14,REV_PREV_STATE        /* tambem e o boneco AGACHADO */
        bne.w   .rev_hook_free              /* DEFENDENDO, que nao e hit nenhum */
        bra.w   .rev_hook_write
.rev_hs_hurt:
        cmp.b   REV2_ARMST,%d1              /* borda do mesmo dano? arma. repeticao? */
        beq.w   .rev_hs_repeat
        bra.w   .rev_hook_write
.rev_hs_block:
/* V17: o pedido nascido de BLOQUEIO exige tres provas juntas: borda (o mesmo 08
   nao reabre o pedido), congelamento de hit vivo e adversario dentro da caixa
   de agarrar. */
        tst.b   REV2_FZLIVE
        beq.w   .rev_hs_block_guard
        cmp.b   REV2_ARMST,%d1              /* mesmo contacto do frame anterior? */
        beq.w   .rev_hs_repeat              /* repeticao do MESMO contacto: nao reabre */
        bsr.w   rev_in_thr_box_v16f
        bgt.w   .rev_hook_free
        bra.w   .rev_hook_write
.rev_hs_block_guard:
/* V17d - o bug do "levou hit NA DEFESA e depois nao saiu o agarrao".  Trace de
   mame_v17_blk2.lua com o menu travando a DIRECAO do dummy em BAIXO DIREITA e
   P1 colado batendo medio:
     t=277  congelamento 14 dentro do 08 -> bloqueio de verdade, armst=08, apply=32
     t=278  stun em 0E                    -> armst=0E; as 8 leituras de pressao
                                             gastam-se DURANTE o stun, quando o
                                             jogo ainda nao aceita o agarrão
     t=306  volta para 08 = POSTURA de guarda.  Com a direcao travada pelo menu o
            boneco NUNCA aparece em 02, entao a subida que a V17c esperava em
            .rev_hook_free nunca existe: esse frame caia em .rev_hook_free_cold e
            APAGAVA a memoria do contato (armst 0E -> 00, apply congelado em 33,
            fired=0, zero agarrao) -- exatamente o relato do usuario.
   Regra nova: sem congelamento o 08 e guarda segurada.  Se existe memoria de
   contato viva (08/0E/14), este e o primeiro frame controlavel depois do
   bloqueio, entao arma o agarrao aqui.  .rev_hook_write consome a memoria
   (REV2_ARMST vira 01), entao continua sendo UM agarrao por contato e nao
   autofire.  Sem memoria e so defesa sem hit: segue o caminho antigo de estado
   livre.  P1 fora da caixa nesse frame = a chance passou (na subida longe a
   V17c tambem descartava), entao descarta a memoria em vez de pendura-la. */
        move.b  REV2_ARMST,%d2
        cmpi.b  #0x08,%d2
        beq.w   .rev_hs_block_tail
        cmpi.b  #0x0e,%d2
        beq.w   .rev_hs_block_tail
        cmpi.b  #0x14,%d2
        beq.w   .rev_hs_block_tail
        bra.w   .rev_hook_free
.rev_hs_block_tail:
        tst.b   REV2_KIND
        beq.w   .rev_hook_free              /* especial: nao ha o que pressionar aqui */
        bsr.w   rev_in_thr_tight_v17d
        bgt.w   .rev_hook_pending
        bra.w   .rev_hook_write
.rev_hook_pending:
/* V17d: o bloqueio empurra os dois para tras.  Medido: toque em dx=53, stun de
   24 frames, e na subida dx=107 -- fora de qualquer alcance.  Apagar a memoria
   nesse frame (era o que a V17c fazia em .rev_hook_free_cold) matava o agarrão
   antes do P1 voltar.  Aqui a memoria de contato continua viva e so a janela
   anda: o agarrão arma no primeiro frame em que P1 reentrar na caixa, e a
   propria expiracao da janela apaga REV2_ARMST (logo nao fica nada pendurado
   para sempre). */
        bra.w   .rev_hook_win_dec
.rev_hs_knock:
/* V17b: a queda mantem o pedido VIVO, mas a maneira de escreve-lo muda de acordo
   com o canal, porque as duas mediacoes da V17 mostraram os dois extremos:
   reescrever tudo (V16f) dava agarrão de graca para quem so atravessava a tela,
   e escrever so na borda (V17) matava o pedido antes do consumidor ver.
     ESPECIAL (REV2_KIND=0): reescreve a cada visita.  O sítio roda ~2,5 vezes
       por frame e a limpeza nativa apaga +0x169 antes do consumidor do proprio
       objeto, entao uma escrita unica na borda nunca virava golpe.
     AGARRAO (REV2_KIND=1): so arma na CAUDA da queda (+04 = 06), o trecho em que
       o adversario solta / o boneco esta levantando.  Armar no comeco da queda
       era justamente o que deixava o agarrão disparar antes do soco encostar.
   Fora da caixa nenhum dos dois pressiona nada: rev_inject_mask_v13 devolve
   0xffff e o manche do P2 fica limpo. */
        tst.b   REV2_KIND
        beq.w   .rev_hook_write
        cmpi.b  #0x06,REV_F_SUB(%a0)
        bne.w   .rev_hs_knock_hold
        bra.w   .rev_hook_write
.rev_hs_knock_hold:
        move.b  #REV_WIN_HOLD,REV_WINDOW
        bra.w   .rev_hook_out
.rev_hs_repeat:
        tst.b   REV2_KIND                 /* V17c: especial reescreve a cada visita; */
        beq.w   .rev_hook_write           /* o agarrao espera a subida em .rev_hook_free.
                                             Pressionar frente+botao DURANTE o stun e
                                             desperdicio: o jogo so aceita o agarrão no
                                             primeiro frame controlavel, que e exatamente
                                             a visita seguinte em estado livre. */
        bra.w   .rev_hook_out
.rev_hook_free:
/* V17c - o agarrão de reversão NASCE aqui.  Estado livre (00/02/06) logo depois
   de um estado de contato (08 bloqueio, 0E dano, 14 queda/agarrao) e o primeiro
   frame em que o boneco pode agir -- enta e ai que a pressao frente+botao tem de
   estar na leitura do manche, e nao durante o stun.  Quem chega aqui sem contato
   por baixo (REV2_ARMST = 00/01/02/06) nao arma nada: e o caso do boneco
   abaixado segurando guarda, que nao e hit nenhum.  A arma fica marcada como
   consumida (REV2_ARMST vira 01 em .rev_hook_write), entao uma queda de 109
   frames nao gera dezenas de agarrões como gerava na V16f. */
        cmpi.b  #0x08,%d1                   /* 08/0A/0C/0E/14 nao sao "acabou de poder agir" */
        bcc.w   .rev_hook_free_cold
        move.b  REV2_ARMST,%d2
        cmpi.b  #0x08,%d2                   /* 08/0E/14 = contato recente */
        beq.w   .rev_hook_free_try
        cmpi.b  #0x0e,%d2
        beq.w   .rev_hook_free_try
        cmpi.b  #0x14,%d2
        bne.w   .rev_hook_free_cold
.rev_hook_free_try:
        tst.b   REV2_KIND
        beq.w   .rev_hook_write             /* especial: aproveita a subida tambem */
        bsr.w   rev_in_thr_tight_v17d       /* agarrao: so se o P1 esta na caixa */
        bgt.w   .rev_hook_pending
        bra.w   .rev_hook_write
.rev_hook_free_cold:
        clr.b   REV2_ARMST                  /* sem contacto -> o proximo hit e borda nova */
        tst.b   REV2_KIND
        beq.w   .rev_hook_out               /* especial: janela so conta no contato */
        subq.b  #1,REV_WINDOW               /* agarrao: alguns frames livre e fecha */
        bne.w   .rev_hook_out
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV2_INJCNT                 /* pressao morre junto */
        addq.w  #1,REV_D_EXPIRE
        bra.w   .rev_hook_out
.rev_hook_write:
/* V17c: REV2_ARMST so memoriza estado de CONTATO de verdade (08 bloqueio, 0E dano,
   14 queda).  Escrever durante 00/02/06 (a subida) ou durante 0A/0C (o proprio
   osso atacando) marca 01 = "ja consumido", senao a linha livre de cada frame
   viraria gatilho novo e o agarrão voltaria a sair sem contato. */
        move.b  #0x01,REV2_ARMST
        cmpi.b  #0x08,%d1
        beq.w   .rev_hook_write_mem
        cmpi.b  #0x0e,%d1
        beq.w   .rev_hook_write_mem
        cmpi.b  #0x14,%d1
        bne.w   .rev_hook_write_go
.rev_hook_write_mem:
        move.b  %d1,REV2_ARMST
.rev_hook_write_go:
        addq.w  #1,REV_D_APPLY
        tst.b   REV2_KIND
        beq.w   .rev_hook_channel
        move.w  #0,REV_F_PREVIN(%a0)         /* truque da referencia: toda leitura vira borda */
        bsr.w   rev_inject_req_v13           /* agarrao: mantem frente+botao no mesmo frame */
        bra.w   .rev_hook_window
.rev_hook_channel:
        move.b  #1,REV_F_FLAG(%a0)
        move.b  REV_ID,%d2
        move.b  %d2,REV_F_ID(%a0)
        move.b  REV_STR,%d2
        move.b  %d2,REV_F_STR(%a0)
.rev_hook_window:
        tst.b   REV2_KIND
        beq.w   .rev_hook_win_dec           /* especial: como antes */
        cmpi.b  #0x14,%d1
        beq.w   .rev_hook_win_grab
        cmpi.b  #0x06,%d1
        bne.w   .rev_hook_win_dec
.rev_hook_win_grab:
        move.b  #REV_WIN_HOLD,REV_WINDOW     /* contato longo (queda/agarrao): pedido
                                               continua vivo sem expirar */
        bra.w   .rev_hook_out
.rev_hook_win_dec:
        subq.b  #1,REV_WINDOW
        bne.w   .rev_hook_out
        clr.b   REV_ARM                     /* janela vencida sem executar */
        clr.b   REV2_ARMST                  /* V17d: sem limpar aqui, uma memoria de
                                               contato velha faria o PROXIMO bloqueio
                                               real parecer "repeticao" e nao armar */
        addq.w  #1,REV_D_EXPIRE
.rev_hook_out:
        movem.l (%sp)+,%a0-%a2/%d1-%d2
        moveq   #0,%d0
        jmp     0x000782a6:l

/* ---------------------------------------------------------------------------
 * 2) Motor de episódio. Uma passada por VBlank.
 * --------------------------------------------------------------------------*/
rev_engine_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        jsr     gh_v18_tick_v18             /* V18: ghost do dummy */
        cmpi.w  #0x5256,REV_MAGIC
        beq.w   .rev_engine_scope
        bsr.w   rev_init_v11
.rev_engine_scope:
        move.b  REV2_TARGET,%d0
        beq.w   .rev_engine_target_p2
        move.l  #OBJ_REV_P1,REV2_OBJPTR
        bra.w   .rev_engine_target_ready
.rev_engine_target_p2:
        move.l  #OBJ_REV_P2,REV2_OBJPTR
.rev_engine_target_ready:
        movea.l REV2_OBJPTR,%a0
        move.b  REV_F_CHAR(%a0),%d0
        move.b  %d0,REV_CHAR
        move.b  %d0,REV2_CHAR
        bsr.w   rev_cat_pick_v11            /* tabela de especiais do personagem */
        tst.b   REV2_NCAND
        beq.w   .rev_engine_reset           /* sem catalogo: nao arma nada */
        move.b  REV2_CHAR,%d0
        cmp.b   REV2_LASTCHAR,%d0
        beq.w   .rev_engine_same_char
        move.b  %d0,REV2_LASTCHAR            /* adversario mudou: volta ao padrao */
        move.b  REV2_DEFPICK,REV2_GOLPE
        move.b  #2,REV2_FORCA
        moveq   #1,%d0                       /* pool volta a TER tudo habilitado: */
        moveq   #0,%d1                       /* (1<<NCAND)-1, porque a lista muda */
        move.b  REV2_NCAND,%d1               /* de personagem */
        lsl.w   %d1,%d0
        subq.w  #1,%d0
        move.b  %d0,REV2_POOL
        bsr.w   rev_pick_v11
.rev_engine_same_char:
.rev_engine_live:
        cmpi.w  #0x000a,0x00ff8008
        beq.w   .rev_engine_menu_check
        bra.w   .rev_engine_reset
.rev_engine_menu_check:
        tst.b   MENU_OPEN
        bne.w   .rev_engine_reset           /* abrir o menu cancela o armo */
        move.b  REV_F_STATE(%a0),%d0        /* estado atual do P2 */
        cmpi.b  #0x06,%d0                   /* pouso: episódio virou queda */
        bne.w   .rev_engine_no_landing
        move.b  #1,REV_KNOCK
        cmpi.b  #3,REV_TRIGGER
        bne.w   .rev_engine_no_landing
        tst.b   REV_ARM
        beq.w   .rev_engine_no_landing
        clr.b   REV_ARM                     /* EMPE desiste de contato com queda */
        addq.w  #1,REV_D_SKIP
.rev_engine_no_landing:
        move.b  REV_PREV_STATE,%d1
        move.b  %d0,REV_PREV_STATE
        tst.b   REV_EPISODE
        bne.w   .rev_engine_in_episode
        move.b  %d0,%d2
        bsr.w   rev_hurt3_v12               /* dano, bloqueio, queda ou pouso */
        beq.w   .rev_engine_start
        bra.w   .rev_engine_done
.rev_engine_start:
        move.b  %d1,%d2
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_done            /* ja estava em contato: nao e novo golpe */
        addq.w  #1,REV_D_EPIS
        move.b  #1,REV_EPISODE
        clr.b   REV_KNOCK
        clr.b   REV_ARM
        tst.b   REV_MODE
        beq.w   .rev_engine_done
        cmpi.b  #1,REV_TRIGGER
        bne.w   .rev_engine_choose
        tst.b   REV_ONCE                    /* UMA já resolvida aguarda rearmar */
        bne.w   .rev_engine_skipped
.rev_engine_choose:
        bsr.w   rev_choose_v11
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        cmpi.b  #2,REV_TRIGGER              /* QUEDA espera a queda aparecer */
        beq.w   .rev_engine_done
        move.b  #1,REV_ARM
        bra.w   .rev_engine_done
.rev_engine_skipped:
        addq.w  #1,REV_D_SKIP
        bra.w   .rev_engine_done
.rev_engine_in_episode:
        tst.b   REV_ARM
        beq.w   .rev_engine_running         /* sem pedido vivo: nada a contar */
        cmpi.b  #0x0c,%d0                   /* especial */
        beq.w   .rev_engine_test_spid
        cmpi.b  #0x0a,%d0                   /* multipunch/multikick/electric/psycho */
        bne.w   .rev_engine_running
.rev_engine_test_spid:
        move.b  REV_F_SPID(%a0),%d2
        cmp.b   REV_ID,%d2
        beq.w   .rev_engine_fired
        move.b  REV_F_SPID2(%a0),%d2        /* Ken escreve o id em +0x88 */
        cmp.b   REV_ID,%d2
        bne.w   .rev_engine_running
.rev_engine_fired:
        addq.w  #1,REV_D_FIRED
        move.b  %d0,REV_D_STATE
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_WINDOW
        cmpi.b  #1,REV_TRIGGER
        bne.w   .rev_engine_done
        move.b  #1,REV_ONCE
        bra.w   .rev_engine_done
.rev_engine_running:
        cmpi.b  #0x0c,%d0                   /* especial em andamento: so esperar */
        beq.w   .rev_engine_done
        move.b  %d0,%d2
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_hurt
        /* Estado livre: o objeto acabou de sair do contato (levantada da queda,
           recuperacao do hitstun).  Mantem o pedido vivo por mais alguns frames
           para o golpe sair no primeiro frame controlavel. */
        tst.b   REV_ARM
        beq.w   .rev_engine_close
        tst.b   REV2_KIND
        beq.w   .rev_engine_wake_full        /* especial: recarrega como sempre (kd fired=9) */
        move.b  %d1,%d2                      /* %d1 = estado do VBlank ANTERIOR */
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_wake_first       /* acabou de sair do contato agora */
        subq.b  #1,REV_WINDOW                /* V17d: livre sem toque novo, o pedido do
                                                agarrao encurta a cada frame.  Antes esta
                                                linha era uma recarga incondicional para
                                                REV_WIN_WAKE, entao REV_WINDOW nunca
                                                morria, REV2_ARMST continuava apontando
                                                para o ultimo bloqueio e o boneco agarrava
                                                quem entrasse no alcance 40..60 frames
                                                depois do hit (lag[63,65] medido). */
        bcs.w   .rev_engine_thr_expire       /* borrow (0 -> FF) = expirou */
        beq.w   .rev_engine_thr_expire
        bra.w   .rev_engine_done
.rev_engine_wake_first:
        move.b  #REV_WIN_THR,REV_WINDOW      /* 20 frames para o P1 voltar ao alcance */
        bra.w   .rev_engine_done
.rev_engine_wake_full:
        move.b  #REV_WIN_WAKE,REV_WINDOW
        bra.w   .rev_engine_done
.rev_engine_thr_expire:
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV2_ARMST
        clr.b   REV2_INJCNT
        addq.w  #1,REV_D_EXPIRE
        bra.w   .rev_engine_done
.rev_engine_hurt:
        tst.b   REV_ARM
        bne.w   .rev_engine_renew
        cmpi.b  #1,REV_TRIGGER              /* UMA nao rearma depois de resolvida */
        bne.w   .rev_engine_hurt_arm
        tst.b   REV_ONCE
        bne.w   .rev_engine_done
.rev_engine_hurt_arm:
        bsr.w   rev_choose_v11
.rev_engine_renew:
        tst.b   REV2_KIND
        beq.w   .rev_engine_renew_full
        move.b  %d0,%d2                      /* V17d: 08 pode ser stun do bloqueio OU a
                                                postura de guarda segurada.  A postura nao
                                                e toque nenhum (e justamente o bug que o
                                                usuario caçou na V17), entao so reabastece
                                                com dano, queda ou congelamento vivo. */
        cmpi.b  #0x0e,%d2
        beq.w   .rev_engine_renew_full
        cmpi.b  #0x14,%d2
        beq.w   .rev_engine_renew_full
        tst.b   REV2_FZLIVE
        beq.w   .rev_engine_renew_cold
.rev_engine_renew_full:
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        move.b  #1,REV_ARM
        bra.w   .rev_engine_done
.rev_engine_renew_cold:
        tst.b   REV_ARM
        bne.w   .rev_engine_renew_cold_dec
        bra.w   .rev_engine_done             /* nunca armado: nada a fechar aqui */
.rev_engine_renew_cold_dec:
        cmpi.b  #REV_WIN_THR,REV_WINDOW      /* V17d: com a DIRECAO travada o osso fica
                                               em 08 de postura para sempre e o 08 conta
                                               como contato: sem este teto a janela
                                               comecava em 50 e o agarrão saia com lag
                                               medido de 57 frames */
        bls.w   .rev_engine_renew_cold_step
        move.b  #REV_WIN_THR,REV_WINDOW
.rev_engine_renew_cold_step:
        subq.b  #1,REV_WINDOW
        bcs.w   .rev_engine_thr_expire
        beq.w   .rev_engine_thr_expire
        bra.w   .rev_engine_done
.rev_engine_close:
        clr.b   REV_EPISODE
        bra.w   .rev_engine_done
.rev_engine_reset:
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        clr.b   REV_WINDOW
        clr.b   REV_PREV_STATE
.rev_engine_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_hurt3_v12:
        /* %d2 = estado do objeto.  Devolve Z=1 para estado de contato: 0E dano,
           08 bloqueio, 14 queda/being thrown, 06 pouso/levantada.  Clobbers %d2.
           Medido no MAME: 14/02 -> 14/04 -> 14/06 -> 06/00 -> 00 (queda), e o
           mesmo 14 quando o P1 agarra o dummy. */
        cmpi.b  #0x0e,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x08,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x14,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x06,%d2
        bne.w   .rev_h3_no
        cmpi.b  #0x14,REV_PREV_STATE        /* idem: 06 vindo de 14 e levan- */
        bne.w   .rev_h3_no                  /* tada; 06 sozinho e guarda */
        bra.w   .rev_h3_yes
.rev_h3_no:
        moveq   #1,%d2
        bra.w   .rev_h3_out
.rev_h3_yes:
        moveq   #0,%d2
.rev_h3_out:
        tst.b   %d2
        rts

rev_init_v11:
        lea     REV_BLOCK,%a0
        moveq   #0,%d0
        moveq   #32-1,%d1                   /* contador SEMPRE moveq (ver FALHA_BOOT_V10.md) */
.rev_init_loop:
        move.b  %d0,(%a0)+
        dbra    %d1,.rev_init_loop
        lea     REV2_BLOCK,%a0
        moveq   #32-1,%d1
.rev_init2_loop:
        move.b  %d0,(%a0)+
        dbra    %d1,.rev_init2_loop
        move.w  #0x5256,REV_MAGIC
        move.w  #0x9e37,REV_SEED
        move.l  #OBJ_REV_P2,REV2_OBJPTR     /* alvo padrao: dummy e o P2 */
        move.b  #4,REV_ID                   /* ate o catalogo valer: Ken Shoryuken */
        move.b  #2,REV_STR
        move.b  #2,REV2_FORCA
        rts

rev_choose_v11:
        /* FIXO: usa GOLPE/FORCA do menu. ALEAT: sorteia candidata e forca. */
        cmpi.b  #2,REV_MODE
        beq.w   .rev_choose_rand
        bra.w   rev_pick_v11
.rev_choose_rand:
        /* ALEAT (V14): sorteia UNIFORME entre as candidatas marcadas no menu
           (REV2_POOL) e, dentro da candidata escolhida, sorteia uniforme entre as
           forcas que ela aceita.  A versao anterior guardava NCAND em %d1 e
           chamava rev_rng_v11, que usa %d1 para girar o LFSR: o modulo recebia o
           seed no lugar da contagem, o resto saia >= NCAND e o catalogo caia no
           padrao.  Por isso o sorteio so mudava a FORCA, nunca o golpe. */
        movem.l %d1-%d5/%a0-%a1,-(%sp)
        moveq   #0,%d5
        move.b  REV2_NCAND,%d5
        beq.w   .rev_choose_rand_done
        moveq   #1,%d4
        lsl.w   %d5,%d4
        subq.w  #1,%d4                      /* ma = (1<<n)-1 */
        moveq   #0,%d3
        move.b  REV2_POOL,%d3
        and.w   %d4,%d3
        bne.w   .rev_choose_rand_pop
        move.w  %d4,%d3                     /* pool zerado: usa todas (defensivo) */
.rev_choose_rand_pop:
        moveq   #0,%d4                      /* d4 = quantas habilitadas */
        moveq   #0,%d1
.rev_choose_rand_cnt:
        btst    %d1,%d3
        beq.w   .rev_choose_rand_cnt_next
        addq.w  #1,%d4
.rev_choose_rand_cnt_next:
        addq.w  #1,%d1
        cmpi.w  #8,%d1
        bcs.w   .rev_choose_rand_cnt
        move.w  %d4,%d5
        bsr.w   rev_rng_mod_v14             /* %d4 = k em [0,habilitadas); %d3
                                               e a mascara e PRECISA sobreviver:
                                               a versao anterior carregava o
                                               resto da divisao em %d3 e a
                                               caminhada lia o resto como se
                                               fosse a lista */
        move.w  %d4,%d0
        moveq   #0,%d1                      /* indice da candidata */
.rev_choose_rand_walk:
        btst    %d1,%d3
        beq.w   .rev_choose_rand_walk_next
        subq.w  #1,%d0
        bcc.w   .rev_choose_rand_walk_next
        bra.w   .rev_choose_rand_walk_found
.rev_choose_rand_walk_next:
        addq.w  #1,%d1
        cmpi.w  #8,%d1
        bcs.w   .rev_choose_rand_walk
        moveq   #0,%d1
.rev_choose_rand_walk_found:
        move.b  %d1,REV2_GOLPE
        /* forca: uniforme entre as posicoes 0/2/4 que a mascara aceitar */
        bsr.w   rev_entry_v11               /* %a1 = entrada; nao mexe em %d3..%d5 */
        beq.w   .rev_choose_rand_str_def
        moveq   #0,%d3
        move.b  2(%a1),%d3                  /* mascara de forcas validas */
        andi.w  #0x0015,%d3
        beq.w   .rev_choose_rand_str_def
        moveq   #0,%d4
        move.b  REV2_FMODE,%d4              /* V15: a linha FORCA do ALEAT limita a */
        beq.w   .rev_choose_str_rand        /* forca sorteada: 0 = sorteia entre as */
        lsl.w   #1,%d4                      /* que o golpe aceita; 1/2/3 = so */
        subq.w  #2,%d4                      /* FRACO / MEDIO / FORTE (bit 0/2/4) */
        moveq   #1,%d5
        lsl.w   %d4,%d5
        move.w  %d3,%d2                     /* V17F: o `and` anterior destruia %d3 e o
                                               caminho de "golpe nao aceita esta forca"
                                               ia contar os bits de %d3 = 0, ou seja
                                               modulo 0 -> laco sem fim em
                                               rev_rng_mod_v14 (O TRAVAMENTO do
                                               ALEAT com FORCA fixa e candidata que
                                               nao aceita a forca, como o AGARRAO com
                                               FRACO).  %d2 e scratch aqui. */
        and.w   %d5,%d2
        beq.w   .rev_choose_str_rand        /* o golpe nao aceita: sorteia normal */
        move.b  %d4,REV2_FORCA
        bra.w   .rev_choose_rand_done
.rev_choose_str_rand:
        moveq   #0,%d4
        moveq   #0,%d1
.rev_choose_str_cnt:
        btst    %d1,%d3
        beq.w   .rev_choose_str_cnt_next
        addq.w  #1,%d4
.rev_choose_str_cnt_next:
        addq.w  #1,%d1
        cmpi.w  #5,%d1
        bcs.w   .rev_choose_str_cnt
        move.w  %d4,%d5
        bsr.w   rev_rng_mod_v14
        move.w  %d4,%d0
        moveq   #0,%d1
.rev_choose_str_walk:
        btst    %d1,%d3
        beq.w   .rev_choose_str_walk_next
        subq.w  #1,%d0
        bcc.w   .rev_choose_str_walk_next
        move.b  %d1,REV2_FORCA
        bra.w   .rev_choose_rand_done
.rev_choose_str_walk_next:
        addq.w  #1,%d1
        cmpi.w  #5,%d1
        bcs.w   .rev_choose_str_walk
.rev_choose_rand_str_def:
        move.b  #2,REV2_FORCA               /* sem mascara: MEDIO */
.rev_choose_rand_done:
        movem.l (%sp)+,%d1-%d5/%a0-%a1
        bra.w   rev_pick_v11

rev_rng_mod_v14:
        /* Sorteio uniforme.  %d5 = modulo (1..8).  Devolve %d4 em [0,%d5).
           Rejeita a cauda que causaria vies (65536 % modulo, lido da tabela em
           %a0).  So usa %a0/%d0/%d1/%d2/%d4: %d3 e %a1 sobrevivem, porque os
           chamadores guardam ali a mascara da lista e a entrada do catalogo. */
        lea     rev_rnd_rem_v14(%pc),%a0
        moveq   #8,%d2
.rev_rng_mod_draw:
        bsr.w   rev_rng_v11
        move.w  %d0,%d4
        moveq   #0,%d1
        move.b  0(%a0,%d5.w),%d1            /* resto de 65536 / modulo */
        add.w   %d1,%d4                     /* estouro = cauda proibida */
        bcc.w   .rev_rng_mod_ok
        subq.w  #1,%d2
        bne.w   .rev_rng_mod_draw
        bsr.w   rev_rng_v11
        move.w  %d0,%d4
        bra.w   .rev_rng_mod_reduce
.rev_rng_mod_ok:
        sub.w   %d1,%d4
.rev_rng_mod_reduce:
        tst.w   %d5                          /* V17F: modulo 0 era laco sem fim. */
        beq.w   .rev_rng_mod_zero
        clr.l   %d0                          /* %d0 e scratch aqui (rev_rng_v11 devolve */
        move.w  %d4,%d0                      /*   o sorteio em %d0, ninguem usa depois) */
        divu.w  %d5,%d0                      /* quociente embaixo, RESTO em cima */
        swap.w  %d0
        andi.l  #0x0000ffff,%d0
        move.l  %d0,%d4                      /* %d4 = resto, 32 bits limpos */
        rts
.rev_rng_mod_zero:
        moveq   #0,%d4
        rts

rev_pick_v11:
        /* Resolve REV2_GOLPE/REV2_FORCA contra a mascara da candidata e escreve
           REV_ID/REV_STR (o que vai para +0x16A/+0x16B). */
        movem.l %d0-%d5/%a0-%a1,-(%sp)
        bsr.w   rev_entry_v11
        beq.w   .rev_pick_none
        move.b  0(%a1),%d0
        move.b  %d0,REV_ID
        move.b  %d0,REV2_IDNOW
        move.b  11(%a1),%d1                   /* tipo: 0 especial pelo canal, 1 agarrao */
        move.b  %d1,REV2_KIND
        clr.b   REV2_INJCNT
        move.b  2(%a1),%d1                   /* mascara de forcas validas */
        moveq   #0,%d0
        move.b  REV2_FORCA,%d0               /* forca PEDIDA no menu (0/2/4) */
        moveq   #1,%d2
        lsl.w   %d0,%d2
        and.w   %d2,%d1
        bne.w   .rev_pick_forca_ok
/* V17: a forca pedida nao existe nessa candidata.  A V16 reescrevia
   REV2_FORCA com o padrao do golpe, e era isso que fazia a linha FORCA do
   modo FIXO "pular" o FORTE sem nunca parar nele.  Agora o menu guarda a
   escolha do usuario e apenas REV_STR recebe a forca valida mais proxima:
   um degrau para baixo, um para cima, dois para baixo, dois para cima; se
   nao houver nada ao redor, o padrao da candidata. */
        lea     rev_pick_fb_ord_v17(%pc),%a0
        moveq   #0,%d2
.rev_pick_fb_loop:
        move.w  %d0,%d3
        add.b   0(%a0,%d2.w),%d3              /* pedida + offset */
        bmi.w   .rev_pick_fb_step             /* V17E: ficou negativa. Antes era bcs,
                                                 que o add.b nunca setava: com FORCA =
                                                 FRACO e a mascara sem o bit 0 (unica-
                                                 mente o AGARRAO, 0x14) o passo -2 caia
                                                 no lsl.w com contagem 0xFFFE, que e
                                                 INDEFINIDO no 68000 e entregava byte de
                                                 botao lixo na injecao: o travamento do
                                                 agarrao com forca fraca. */
        cmpi.w  #6,%d3
        bge.w   .rev_pick_fb_step             /* passou do FORTE (comparado com sinal) */
        moveq   #1,%d4
        lsl.w   %d3,%d4
        and.b   2(%a1),%d4
        bne.w   .rev_pick_fb_ok
.rev_pick_fb_step:
        addq.w  #1,%d2
        cmpi.w  #4,%d2
        bcs.w   .rev_pick_fb_loop
        move.b  1(%a1),%d3                    /* nenhuma ao redor: padrao */
.rev_pick_fb_ok:
        move.w  %d3,%d0
.rev_pick_forca_ok:
        move.b  %d0,REV_STR
        move.b  %d0,REV2_STRNOW
/* V17E: no AGARRAO a injecao so sabe pressionar MP ou HP. */
        tst.b   REV2_KIND
        beq.w   .rev_pick_none
        cmpi.b  #2,REV_STR
        bcs.w   .rev_pick_thr_str
        bra.w   .rev_pick_none
.rev_pick_thr_str:
        move.b  #2,REV_STR
        move.b  #2,REV2_STRNOW
        bra.w   .rev_pick_none
.rev_pick_none:
        movem.l (%sp)+,%d0-%d5/%a0-%a1
        rts

        .align 2
rev_pick_fb_ord_v17:
        .byte -2, 2, -4, 4

rev_entry_v11:
        /* %d0 = indice da candidata? NAO: le REV2_GOLPE. Devolve %a1 = entrada e
           Z=1 quando nao ha catalogo. Cuida de %d1/%a1 apenas. */
        moveq   #0,%d1
        move.b  REV2_GOLPE,%d1
        cmp.b   REV2_NCAND,%d1
        bcs.w   .rev_entry_ok
        moveq   #0,%d1
        move.b  REV2_DEFPICK,%d1
        cmp.b   REV2_NCAND,%d1
        bcs.w   .rev_entry_ok
        clr.b   REV2_GOLPE
        tst.b   REV2_NCAND
        rts
.rev_entry_ok:
        move.b  %d1,REV2_GOLPE
        move.l  REV2_TBLBASE,%a1
        mulu.w  #REV_CAT_STEP,%d1
        adda.w  %d1,%a1
        tst.b   REV2_NCAND
        rts

rev_cat_pick_v11:
        /* %d0 = id do personagem (0..15) -> REV2_NCAND/DEFPICK/TBLBASE. */
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        move.b  %d0,REV2_CHAR
        moveq   #0,%d1
        move.b  %d0,%d1
        cmpi.w  #16,%d1
        bcc.w   .rev_cat_none
        lea     rev_cat_count_v11(%pc),%a0
        moveq   #0,%d2
        move.b  0(%a0,%d1.w),%d2
        beq.w   .rev_cat_none
        move.b  %d2,REV2_NCAND
        lea     rev_cat_defer_v11(%pc),%a0
        move.b  0(%a0,%d1.w),%d0
        move.b  %d0,REV2_DEFPICK
        lsl.w   #1,%d1                      /* tabela de palavras: desloc = 2*personagem */
        lea     rev_cat_index_v11(%pc),%a0
        move.w  0(%a0,%d1.w),%d1
        lea     rev_cat_entries_v11(%pc),%a1
        adda.w  %d1,%a1
        move.l  %a1,REV2_TBLBASE
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts
.rev_cat_none:
        clr.b   REV2_NCAND
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_rearm_v11:
        /* Personagem/golpe/forca mudaram: refaz o pedido e rearma. */
        bsr.w   rev_pick_v11
        clr.b   REV_ARM
        clr.b   REV_ONCE
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        rts

/* ---------------------------------------------------------------------------
 * Menu da aba DUMMY (V11): STUN, POS, DIR, REV, GOLPE, FORCA com janela de
 * 3 linhas. %d5 do loop nativo e o indice RELATIVO (comeca em REV_SCROLL);
 * %d6 e o NUMERO de linhas; %d7 recebe o indice GLOBAL da opcao.
 * --------------------------------------------------------------------------*/
rev_menu_rows_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d7
        moveq   #4,%d6
        clr.b   REV_SCROLL
        move.b  MENU_TAB,%d0
        beq.w   .rev_rows_done
        cmpi.b  #1,%d0
        beq.w   .rev_rows_dummy
        moveq   #6,%d7                      /* V37 aba MISC: HUD + HITBOX      */
        moveq   #2,%d6
        bra.w   .rev_rows_done
.rev_rows_dummy:
        moveq   #3,%d6                      /* sempre 3 linhas visiveis */
        /* V18c: antes o texto do V18 abriu um bloqueio de comentario nesta linha e
           so fechava na de baixo.  O GAS nao aninha esses blocos, entao o
           cmpi.b 2,REV_MODE ficou LITERALMENTE DENTRO DO COMENTARIO e nao montou:
           sem o cmpi, o beq seguinte passou a ler o Z do moveq (sempre diferente de
           zero), o ramo de FIXO rodava ate no ALEAT e puxava MENU_SEL de 7 para 6 -
           a linha FORCA do sorteio ficou inalcanavel no menu.  Agora cada bloco abre
           e fecha na propria linha. */
        moveq   #5,%d2                      /* ALEAT: 8 linhas, teto de scroll 8-3=5 */
        cmpi.b  #2,REV_MODE
        beq.w   .rev_rows_win_calc
        moveq   #4,%d2                      /* FIXO/DESLIGA: 7 linhas, teto de scroll 4 */
        cmpi.b  #7,MENU_SEL                 /* e o cursor nao pode ficar na 8a */
        bne.w   .rev_rows_win_calc
        move.b  #6,MENU_SEL
.rev_rows_win_calc:
        moveq   #0,%d0
        move.b  MENU_SEL,%d0
        subq.w  #2,%d0                      /* cursor encostado na ultima linha */
        bcs.w   .rev_rows_win0
        cmp.w   %d2,%d0
        bcs.w   .rev_rows_win_ok
        move.w  %d2,%d0
        bra.w   .rev_rows_win_ok
.rev_rows_win0:
        moveq   #0,%d0
.rev_rows_win_ok:
        move.b  %d0,REV_SCROLL
        move.b  %d0,%d7
.rev_rows_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_map_row_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   DIR_CAPTURE_V8
        bne.w   .rev_map_done
        cmpi.b  #1,MENU_TAB
        bne.w   .rev_map_done
        move.b  %d5,%d0                     /* RELATIVO: o loop incrementa %d5 */
        andi.w  #0x00ff,%d0
        cmpi.w  #7,%d0                      /* V18: oitava linha */
        bls.w   .rev_map_ok
        moveq   #0,%d0
.rev_map_ok:
        lea     rev_dummy_row_ids_v11(%pc),%a0
        move.b  0(%a0,%d0.w),%d7
.rev_map_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

/* ---------------------------------------------------------------------------
 * Ciclos da aba DUMMY com passo direcional (V17).  O despacho nativo chama
 * cycle_selected_option com %d0 = mascara de teclas do frame (bit0 = frente/
 * direita, bit1 = costas/esquerda, bit4 = B1).  As linhas antigas do menu ja
 * andam para tras com ESQUERDA; as linhas do reversal andavam sempre para
 * frente, e por isso o usuario nunca voltava no mesmo valor.
 * --------------------------------------------------------------------------*/
rev_step_v17:
        /* Devolve em %d1: +1 (proximo) ou -1 (anterior).  So altera %d1. */
        moveq   #1,%d1
        btst    #1,%d0                  /* costas/esquerda? */
        beq.w   .rev_step_v17_out
        btst    #0,%d0                  /* frente junto: avanca */
        bne.w   .rev_step_v17_out
        btst    #4,%d0                  /* B1 junto: avanca */
        bne.w   .rev_step_v17_out
        moveq   #-1,%d1
.rev_step_v17_out:
        rts

rev_index_step_v17:
        /* %d2 = indice atual, %d3 = quantidade, %d1 = passo.  Devolve %d2
           enrolando nas pontas.  So altera %d2. */
        add.w   %d1,%d2
        bpl.w   .rev_is_step_hi
        move.w  %d3,%d2                 /* negativo: ultimo da lista */
        subq.w  #1,%d2
        rts
.rev_is_step_hi:
        cmp.w   %d3,%d2
        bcs.w   .rev_is_step_out
        moveq   #0,%d2                  /* passou do ultimo: primeiro */
.rev_is_step_out:
        rts

rev_cycle_option_v11:
        /* Linha REV: DESLIGA -> FIXO -> ALEAT (tras volta um passo). */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV_MODE,%d2
        moveq   #3,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV_MODE
        cmpi.b  #2,%d2                      /* entrou no ALEAT: comeco do zero, */
        bne.w   .rev_cycle_rev_keep         /* a FORCA do sorteio volta a ALEAT */
        clr.b   REV2_FMODE
.rev_cycle_rev_keep:
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11

rev_cycle_golpe_v11:
        /* Linha GOLPE: anda na lista de candidatas do personagem do dummy.
           V17: frente/B1 avanca, tras volta - antes os dois avancavam, e por
           isso o nome nunca parava na candidata de antes. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_GOLPE,%d2
        moveq   #0,%d3
        move.b  REV2_NCAND,%d3
        beq.w   .rev_cycle_golpe_store      /* sem catalogo: nao anda */
        bsr.w   rev_index_step_v17
.rev_cycle_golpe_store:
        move.b  %d2,REV2_GOLPE
        movem.l (%sp)+,%d1-%d3
        movem.l %d1/%a0-%a1,-(%sp)            /* V17E: AGARRAO nao aceita FRACO */
        bsr.w   rev_entry_v11
        beq.w   .rev_cycle_golpe_go
        cmpi.b  #1,11(%a1)
        bne.w   .rev_cycle_golpe_go
        tst.b   REV2_FORCA
        bne.w   .rev_cycle_golpe_fm
        move.b  #2,REV2_FORCA
.rev_cycle_golpe_fm:                          /* V18f: idem para a linha do sorteio */
        cmpi.b  #1,REV2_FMODE
        bne.w   .rev_cycle_golpe_go
        move.b  #2,REV2_FMODE
.rev_cycle_golpe_go:
        movem.l (%sp)+,%d1/%a0-%a1
        bra.w   rev_rearm_v11

rev_cycle_fmode_v15:
        /* V15/V17: linha 7 do ALEAT (FORCA do sorteio), chamada com MENU_SEL=6.
           ALEAT -> FRACO -> MEDIO -> FORTE, e tras volta um passo.  So limita:
           se o golpe sorteado nao aceita a forca, o motor sorteia entre as dele. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FMODE,%d2
        moveq   #4,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV2_FMODE
        /* V18f: o AGARRAO nao tem forca fraca (mascara 0x14), entao com o cursor
           em cima de um agarrao a linha FORCA do sorteio PULA o FRACO em vez de
           parar nele.  Pular (passo duplo) mantem a sequencia simetrica que o
           usuario cobra: frente ALEAT->MEDIO->FORTE->ALEAT e tras devolve exatamente
           os mesmos valores.  Clampar depois do passo quebrava isso (2,3,2,2). */
        cmpi.b  #1,%d2
        bne.w   .rev_cycle_fmode_done
        /* rev_entry_v11 mexe em %d1, e e %d1 que rev_index_step_v17 usa como
         * direcao do passo: sem preservar aqui o segundo passo ia para o lado
         * contrario e a linha FORCA nao andava para frente. */
        movem.l %d0-%d1/%a0-%a1,-(%sp)
        bsr.w   rev_entry_v11
        beq.w   .rev_cycle_fmode_rel
        cmpi.b  #1,11(%a1)
        bne.w   .rev_cycle_fmode_rel
        movem.l (%sp)+,%d0-%d1/%a0-%a1
        bsr.w   rev_index_step_v17             /* mais um passo na mesma direcao */
        move.b  %d2,REV2_FMODE
        bra.w   .rev_cycle_fmode_done
.rev_cycle_fmode_rel:
        movem.l (%sp)+,%d0-%d1/%a0-%a1
.rev_cycle_fmode_done:
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11

rev_cycle_forca_v11:
        /* ALEAT: esta linha marca/desmarca a candidata no cursor da lista
           (SIM/NAO, direcao nao faz diferenca).  */
        cmpi.b  #2,REV_MODE
        bne.w   .rev_cycle_forca_old
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d0
        move.b  REV2_GOLPE,%d0              /* bit da candidata no cursor */
        moveq   #0,%d1
        move.b  REV2_POOL,%d1
        bchg    %d0,%d1
        move.b  %d1,REV2_POOL
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        bra.w   rev_rearm_v11
.rev_cycle_forca_old:
        /* FIXO (V17): FRACO -> MEDIO -> FORTE sempre, as tres listadas para */
        /* qualquer golpe.  Antes a linha andava so pelas forcas que a */
        /* candidata aceitava, entao golpes sem FORTE nunca mostravam o FORTE */
        /* (pedido do usuario).  Se a forca pedida nao existir naquele golpe, */
        /* rev_pick_v11 usa a mais proxima sem mexer no que esta no menu. */
        /* V17E tentou pular o FRACO no AGARRAO aqui, mas o comentario abriu */
        /* `/*` em duas linhas seguidas e o GAS montou so `movem/cmpi`: as */
        /* duas instruces (bsr rev_entry_v11 e beq) viraram texto.  Por isso */
        /* o agarrão continuava listando FRACO no modo FIXO. */
        movem.l %d1-%d3/%a0-%a1,-(%sp)      /* V17E: no AGARRAO a linha FORCA */
        bsr.w   rev_entry_v11               /* so tem MEDIO e FORTE */
        beq.w   .rev_cycle_forca_3v         /* sem catalogo: deixa as tres */
        cmpi.b  #1,11(%a1)                  /* tipo 1 = agarrao */
        bne.w   .rev_cycle_forca_3v
        bsr.w   rev_step_v17                /* so mexe em %d1, preservado acima */
        moveq   #0,%d2
        move.b  REV2_FORCA,%d2
        cmpi.b  #2,%d2
        bne.w   .rev_cycle_forca_med
        move.b  #4,%d2
        bra.w   .rev_cycle_forca_store
.rev_cycle_forca_med:
        move.b  #2,%d2
.rev_cycle_forca_store:
        move.b  %d2,REV2_FORCA
        movem.l (%sp)+,%d1-%d3/%a0-%a1
        bra.w   rev_rearm_v11
.rev_cycle_forca_3v:
        movem.l (%sp)+,%d1-%d3/%a0-%a1
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FORCA,%d2
        lsr.w   #1,%d2                      /* forca 0/2/4 -> indice 0/1/2 */
        moveq   #3,%d3
        bsr.w   rev_index_step_v17
        add.w   %d2,%d2                     /* indice -> forca */
        move.b  %d2,REV2_FORCA
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11
rev_menu_label_v11:
        cmpi.b  #8,%d7
        beq.w   .rev_label_rev
        cmpi.b  #9,%d7
        beq.w   .rev_label_golpe
        cmpi.b  #10,%d7
        beq.w   .rev_label_forca
        cmpi.b  #11,%d7                     /* V15: 7a linha do ALEAT */
        beq.w   .rev_label_forca_normal
        cmpi.b  #12,%d7                     /* V18: linha LOOP */
        beq.w   .rev_label_loop_v18
        bra.w   menu_shadow_label_v9s
.rev_label_loop_v18:
        jsr     gh_v18_label_loop_v18
        bra.w   copy_menu_string_v8
.rev_label_rev:
        lea     rev_label_name_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_golpe:
        lea     rev_label_golpe_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_forca:
        cmpi.b  #2,REV_MODE                 /* ALEAT: a linha vira a LISTA */
        bne.w   .rev_label_forca_normal
        lea     rev_label_usar_v14(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_forca_normal:
        lea     rev_label_forca_v11(%pc),%a0
        bra.w   copy_menu_string_v8

rev_menu_value_v11:
        cmpi.b  #8,%d7
        beq.w   .rev_value_mode
        cmpi.b  #9,%d7
        beq.w   .rev_value_golpe
        cmpi.b  #10,%d7
        beq.w   .rev_value_forca
        cmpi.b  #11,%d7
        beq.w   .rev_value_fmode
        cmpi.b  #12,%d7                     /* V18: SIM/NAO do LOOP */
        beq.w   .rev_value_loop_v18
        bra.w   menu_shadow_value_v9s
.rev_value_loop_v18:
        jsr     gh_v18_value_loop_v18
        bra.w   copy_menu_string_v8
.rev_value_mode:
        moveq   #0,%d0
        move.b  REV_MODE,%d0
        beq.w   .rev_value_off
        cmpi.b  #1,%d0
        beq.w   .rev_value_fixed
        lea     rev_value_rnd_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_fixed:
        lea     rev_value_fix_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_off:
        lea     rev_value_off_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_golpe:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        bsr.w   .rev_fill_name
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        lea     REV2_NAMEBUF,%a0
        bra.w   copy_menu_string_v8
.rev_value_forca:
        cmpi.b  #2,REV_MODE
        bne.w   .rev_value_forca_normal
        /* V14b: %d1 e a coordenada Y da linha no laco de desenho do menu, e
           %d2/%a0/%a1 tambem sobrevivem ao bsr. Preservar tudo; movem nao
           altera flags, entao o Z do btst continua valido no beq de baixo. */
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d0                      /* SIM/NAO da candidata no cursor */
        move.b  REV2_GOLPE,%d0
        moveq   #0,%d1
        move.b  REV2_POOL,%d1
        btst    %d0,%d1
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        lea     rev_value_sim_v14(%pc),%a0
        beq.w   .rev_value_forca_nao
        bra.w   copy_menu_string_v8
.rev_value_forca_nao:
        lea     rev_value_nao_v14(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_forca_normal:
        moveq   #0,%d0
        move.b  REV2_FORCA,%d0
        lsr.w   #1,%d0
        mulu.w  #6,%d0
        lea     rev_value_forcas_v11(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8
.rev_value_fmode:
        /* V15: FORCA dentro do ALEAT.  ALEAT = sorteia entre as forcas que o golpe
           aceita; FRACO/MEDIO/FORTE = so essa forca. */
        movem.l %d1-%d2,-(%sp)              /* %d1 e o Y da linha no laco nativo */
        moveq   #0,%d0
        move.b  REV2_FMODE,%d0
        mulu.w  #6,%d0
        movem.l (%sp)+,%d1-%d2
        lea     rev_value_fmodes_v15(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8

.rev_fill_name:
        /* Preenche REV2_NAMEBUF com o nome da candidata atual (ou "--------"). */
        lea     REV2_NAMEBUF,%a0
        bsr.w   rev_entry_v11
        beq.w   .rev_fill_name_bad
        moveq   #7,%d0
.rev_fill_name_loop:
        move.b  3(%a1,%d0.w),(%a0,%d0.w)
        dbra    %d0,.rev_fill_name_loop
        clr.b   8(%a0)
        rts
.rev_fill_name_bad:
        moveq   #7,%d0
.rev_fill_name_dash:
        move.b  #0x2d,(%a0,%d0.w)
        dbra    %d0,.rev_fill_name_dash
        clr.b   8(%a0)
        rts

        .align 2
rev_dummy_row_ids_v11:
        .byte 4,5,7,8,9,10,12,11            /* STUN POS DIR REV GOLPE USAR LOOP FORCA-ALEAT
                                               V18: LOOP vem antes da FORCA do sorteio para
                                               ficar no mesmo indice relativo nos dois modos
                                               (id 11 so existe no modo ALEAT) */
rev_label_name_v11:
        .asciz "REV"
rev_label_golpe_v11:
        .asciz "GOLPE"
rev_label_forca_v11:
        .asciz "FORCA"
rev_value_off_v11:
        .asciz "DESLIGA"
rev_value_fix_v11:
        .asciz "FIXO"
rev_value_rnd_v11:
        .asciz "ALEAT"
rev_label_usar_v14:
        .asciz "USAR"
rev_value_sim_v14:
        .asciz "SIM"
rev_value_nao_v14:
        .asciz "NAO"
        .align 2
rev_value_fmodes_v15:                       /* linha FORCA do modo ALEAT */
        .asciz "ALEAT"
        .asciz "FRACO"
        .asciz "MEDIO"
        .asciz "FORTE"
        .align 2
rev_rnd_rem_v14:                            /* 65536 % n, para n = 0..8 */
        .byte 0,0,0,1,0,1,4,2,0
        .align 2
rev_value_forcas_v11:
        .asciz "FRACO"
        .asciz "MEDIO"
        .asciz "FORTE"


/* LFSR 16 bits proprio (0xb400); nao consome o gerador do jogo. */
rev_rng_v11:
        move.w  REV_SEED,%d0
        beq.w   .rev_rng_reseed
        move.w  %d0,%d1
        lsr.w   #1,%d1
        bcc.w   .rev_rng_no_eor
        eori.w  #0xb400,%d1
.rev_rng_no_eor:
        move.w  %d1,REV_SEED
        move.w  %d1,%d0
        rts
.rev_rng_reseed:
        move.w  0x00ff8dce,%d0
        beq.w   .rev_rng_static
        or.w    #0x0001,%d0
        move.w  %d0,REV_SEED
        rts
.rev_rng_static:
        move.w  #0x9e37,REV_SEED
        moveq   #0,%d0
        rts

/* ---------------------------------------------------------------------------
 * 4) Canal B - injecao de input do P2 (V13).
 *    O arremesso normal nao tem id no canal de especial: a referencia o executa
 *    como borda de input (para perto + botao).  Aqui o engine marca o pedido e o
 *    gate de input do proprio hack (read_held_p2_input_v8) aplica na leitura do
 *    IN0, exatamente como se um humano estivesse no segundo manche.
 *    O mesmo caminho destrava depois o Boxer e especiais de carga.
 * --------------------------------------------------------------------------*/
rev_inject_req_v13:
        /* Pedido novo (frame de contato): reavalia mascara E renova a pressao. */
        bsr.w   rev_inject_mask_v13
        move.b  #INJ_FRAMES_V15,REV2_INJCNT
        rts

rev_inject_mask_v13:
        /* %a0 = objeto do dummy. Mantem DIRECAO PARA O OPONENTE + BOTAO da forca
           pedida pressionados ao mesmo tempo (nada de andar ate o alvo: com
           +0x394 zerado cada leitura e uma borda nova, entao o agarrao sai no
           primeiro frame controlavel).  Nao altera %d0; o hook ja salvou
           %a0-%a2/%d1-%d2. */
        movem.l %d1/%a1-%a2,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_inj_other_ready
        movea.l #OBJ_REV_P2,%a1
.rev_inj_other_ready:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1              /* dummy - oponente */
        move.w  #P2_DIR_LEFT,%d2
        bge.w   .rev_inj_dir_ready            /* dummy a direita: frente = esquerda */
        move.w  #P2_DIR_RIGHT,%d2
.rev_inj_dir_ready:
        bge.w   .rev_inj_dist                 /* CC ainda vale do sub.w acima */
        neg.w    %d1
.rev_inj_dist:
        cmpi.w  #REV2_THR_TIGHT,%d1
        ble.w   .rev_inj_aperta
        move.w  #0xffff,REV2_INJW             /* fora da caixa: nao pressiona nada.
                                                 Sem passo e sem soco no vazio - o
                                                 soco colocaria o adversario em
                                                 hitstun e o agarrao nao conectaria
                                                 (era isso que virava soco forte) */
        bra.w   .rev_inj_out
.rev_inj_aperta:
        moveq   #0,%d1
        move.b  REV_STR,%d1
        lsr.w   #1,%d1                        /* forca 0/2/4 -> indice 0/1/2 */
        cmpi.w  #2,%d1                        /* V17E: nunca indexar fora da tabela */
        bls.w   .rev_inj_idx_ok
        moveq   #1,%d1
.rev_inj_idx_ok:
        add.w   %d1,%d1
        lea     rev_inj_botoes_v13(%pc),%a2
        adda.w  %d1,%a2
        or.w    (%a2),%d2                     /* frente + botao juntos */
        not.w   %d2                           /* IN0 e ativo-baixo: apertar = nivel 0 */
        move.w  %d2,REV2_INJW
.rev_inj_out:
        movem.l (%sp)+,%d1/%a1-%a2
        rts

/* ---------------------------------------------------------------------------
 * 4b) Mede a distancia dummy <-> oponente SEM escrever nada.  Flags na saida:
 *     d1 - REV2_THR_RANGE, entao bgt = FORA da caixa de agarrar.  %a0 = dummy.
 *     Nao mexe em %d0 (o hook conta com ele) nem em %a0; salva %d1 e %a1.
 *     V16f: e o que decide se um "08" merece armar o pedido de agarrao.
 * --------------------------------------------------------------------------*/
rev_in_thr_box_v16f:
        movem.l %d1/%a1,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_tb_opp
        movea.l #OBJ_REV_P2,%a1
.rev_tb_opp:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1
        bge.w   .rev_tb_pos
        neg.w   %d1
.rev_tb_pos:
        cmpi.w  #REV2_THR_RANGE,%d1
        movem.l (%sp)+,%d1/%a1              /* movem nao altera flags: sobra o cmpi */
        rts
rev_in_thr_tight_v17d:
/* V17d: mesma conta do sítio da V16f, mas com REV2_THR_TIGHT.  Usado apenas
   pelos caminhos que pressionam frente+botao do AGARRAO: armar longe de mais
   faz o jogo ler o pedido como soco normal (medido com dx=86 e dx=88). */
        movem.l %d1/%a1,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_tt_opp
        movea.l #OBJ_REV_P2,%a1
.rev_tt_opp:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1
        bge.w   .rev_tt_pos
        neg.w   %d1
.rev_tt_pos:
        cmpi.w  #REV2_THR_TIGHT,%d1
        movem.l (%sp)+,%d1/%a1
        rts

rev_p2_input_v13:
        /* Chamado no lugar do bloco que segurava a direcao do P2.  %d0 = palavra
           fisica do IN0 (ativa-baixo).  Com injecao ativa devolve a palavra do
           engine; sem ela mantem o comportamento DIRECAO da V10.  So altera %d0. */
        tst.b   REV_ARM                       /* V15: sem episodio armado NADA e
                                                 pressionado, nem com o contador de
                                                 leitura vivo.  Barreira contra o
                                                 agarrao sem hit. */
        beq.w   .rev_p2i_dir
        tst.b   REV2_INJCNT
        bne.w   .rev_p2i_inject
.rev_p2i_dir:
        clr.b   REV2_INJCNT                   /* sem armo nao existe pedido: descarta */
        tst.b   DIR_MODE_V8
        beq.w   .rev_p2i_done
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .rev_p2i_done
        ori.w   #0x0f00,%d0                    /* libera os bits de direcao do P2 */
        and.w   DIR_WORD_V8,%d0                /* e poe a direcao escolhida */
        rts
.rev_p2i_inject:
        subq.b  #1,REV2_INJCNT
        ori.w   #0xff00,%d0                    /* solta direcao e botao do P2 */
        and.w   REV2_INJW,%d0                  /* aperta frente + botao pedidos */
.rev_p2i_done:
        rts

        .align 2
rev_inj_botoes_v13:
        .word P2_BTN_LP, P2_BTN_MP, P2_BTN_HP
