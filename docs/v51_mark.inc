/* ---------------------------------------------------------------------------
 * PATCH 51 (V51): MARCADOR DE FIM DE FILA  (tools/v51_mark.inc)
 *
 * Lido no fonte do MAME (cps2.cpp, find_last_sprite): o desenho comeca em
 * m_cps2_last_sprite_offset e desce ate 0, e esse offset he a posicao do
 * PRIMEIRO registro com y >= 0x8000 OU colour >= 0xff00.  Sem marcador, o
 * emulador varre e desenha as 1024 linhas inteiras do pool.
 *
 * Medido nesta sessao (sonda MARK em reversal_impl/mame_v48_engine4.lua;
 * tabela em reversal_impl/V51_NOTAS_SC2.md): mk = -1 em TODAS as fases;
 * hi = 620 sem nada, 653 com HUD, 879 com caixas.  Prova da tese: o marcador
 * FIXO da primeira versao (654 com HUD ligado) ja cortou o quadro duplo de 55
 * para 53 -- 180 registros a menos na varredura valem 2 quadros.  O custo he o
 * COMPRIMENTO DA VARREDURA, nao o numero de registros que escrevemos.
 *
 * Como funciona: gh_v51_banner_v51 toma o lugar de gh_v18_banner_v18 no FIM da
 * cadeia de desenho (fonte -> painel -> numeros -> barras -> caixas -> cauda
 * V49 -> clear_overlay_tail -> banner).  Caminhamos a fila DE CIMA PARA BAIXO
 * ate o primeiro registro vivo e gravamos o marcador 8 registros acima dele.
 * Nada existe acima do marcador, entao NENHUM sprite -- nosso ou do jogo -- e
 * escondido: vale para luta, menu, intro, KO e super freeze sem guardado por
 * maquina de rastro.  (A primeira tentativa, guardada por GH_V49_TAILPC != 0,
 * nao gravava nada com HUD desligado e a fase 01 subiu de 45 para 46.)
 *
 * Banco da varredura: B (0x708000..0x709FFF).  0x700000..0x701FFF he
 * ESCRITA-ONLY no MAME -- leitura devolve zero --, entao uma varredura pelo
 * banco A nunca achava registro vivo e nunca gravava marcador (mk = -1 em
 * todas as fases, MED 41/45/46/53).  O banco B he o que o latch copia
 * (cps2_objbase lido = 0x7080) e, portanto, o que he desenhado; o banco A e
 * escrito de quebra, pelo espelho em -0x8000.
 *
 * Dois cuidados:
 *  1) o NOSSO marcador do quadro anterior he tratado como VAZIO na varredura;
 *     senao ele acha a si mesmo e sobe um degrau por quadro ate o teto.  Quando
 *     o marcador muda de lugar, o registro velho he limpo (y e colour) nos dois
 *     bancos para nao deixar rastro vivo acima do novo.
 *  2) a varredura comeca 32 registros ACIMA do marcador anterior (para pegar
 *     crescimento subito do jogo) e roda no maximo 64 passos; a primeira vez
 *     (sem marcador gravado) varre o pool inteiro com contador de 32 bits --
 *     sao ~20 mil ciclos UMA vez, nada comparado aos 10 mil por quadro que a
 *     V36 media na limpa-sobra.  Se nada for achado, nada e marcado.
 *
 * Enderecamento: 68000 puro -- cmpi nao aceita registrador de endereco e o
 * deslocamento e de 16 bits com sinal (0x8002(%a0) so a partir do 68020), por
 * isso o outro banco e alcancado com suba.l #0x8000 (imediato de 32 bits).
 * Switch de fuga GH_V51_MKB (!=0 desliga) para A/B em tempo real pela sonda.
 * ------------------------------------------------------------------------- */
/* Onde moram as variaveis.  Cuidado medido: 0xFF7A00..0xFF7A1F NAO he livre --
 * e o estado do sled da V49 (GH_V40_SIGB: assinatura em 0..f, tick em 10,
 * cursor em 14), e por isso a leitura de GH_V51_MKA devolvia 0x701900 (valor
 * do sled), a varredura caia no banco A (escrita-only, tudo zero) e o marcador
 * nunca era gravado.  Os buracos aqui sao a janela da ablacao (0xFF7A20..3F,
 * livre por sonda): 0x20 he a maquina de bits da V50 e nao mexemos nela. */
        .equ    GH_V51_MKB,     0x00ff7a34  /* !=0 desliga o marcador          */
        .equ    GH_V51_MKA,     0x00ff7a38  /* long: endereco do marcador (B)  */
        .equ    GH_V51_TETO,    0x00709ff8  /* ultimo registro do banco B      */
        .equ    GH_V51_LIM,     0x00709f80  /* teto para pousar o marcador     */
        .equ    GH_V51_PISO,    0x00708000  /* abaixo disso nao he fila        */
        .equ    GH_V51_D0,      0x00ff7a24  /* long: entradas do involucro     */
        .equ    GH_V51_D1,      0x00ff7a28  /* long: onde a varredura comecou  */
        .equ    GH_V51_D2,      0x00ff7a2c  /* long: registro vivo encontrado  */
        .equ    GH_V51_D3,      0x00ff7a30  /* long: marcador gravado (0=nada) */

gh_v51_banner_v51:
        jsr     gh_v18_banner_v18:l
        movem.l %d0-%d3/%a0-%a2,-(%sp)
        addq.l  #1,GH_V51_D0                  /* V51DBG: involucro executado    */
        tst.b   GH_V51_MKB
        bne.w   .v51_mk_fim
        moveq   #0,%d0                    /* comparador de registro vazio      */
        move.l  GH_V51_MKA,%d3            /* marcador do quadro anterior       */
        beq.w   .v51_mk_cold
        cmpi.l  #0x00708000,%d3             /* rastro fora do banco B: descarta  */
        bcs.w   .v51_mk_cold
        cmpi.l  #GH_V51_TETO,%d3
        bls.w   .v51_mk_quente2
.v51_mk_quente2:
        move.l  %d3,%d1
        addi.l  #256,%d1                  /* comeca 32 registros acima dele    */
        cmpi.l  #GH_V51_TETO,%d1
        bls.w   .v51_mk_quente
        move.l  #GH_V51_TETO,%d1
.v51_mk_quente:
        move.l  #64,%d2                   /* janela quente: 64 passos          */
        bra.w   .v51_mk_ini
.v51_mk_cold:
        move.l  #GH_V51_TETO,%d1          /* primeira vez: pool inteiro       */
        move.l  #1024,%d2

.v51_mk_ini:
        move.l  %d1,GH_V51_D1                 /* V51DBG: inicio da varredura    */
        movea.l %d1,%a2
.v51_mk_lp:
        cmpa.l  %d3,%a2                   /* he o marcador velho? trata vazio */
        beq.w   .v51_mk_down
        cmp.l   (%a2),%d0                 /* x e code                         */
        bne.w   .v51_mk_achou
        cmp.l   4(%a2),%d0                /* y e colour                       */
        bne.w   .v51_mk_achou
.v51_mk_down:
        suba.l  #8,%a2
        subq.l  #1,%d2
        bne.w   .v51_mk_lp
        bra.w   .v51_mk_fim               /* nada vivo: nao marca nada        */

.v51_mk_achou:
        move.l  %a2,GH_V51_D2                 /* V51DBG: achou registro vivo    */
        move.l  %a2,%d1
        addi.l  #64,%d1                   /* 8 registros de folga acima       */
        cmpi.l  #GH_V51_LIM,%d1
        bls.w   .v51_mk_pousa
        move.l  #GH_V51_LIM,%d1           /* nao cabe a folga: encosta no teto */
.v51_mk_pousa:
        cmpi.l  #GH_V51_PISO,%d1
        bcs.w   .v51_mk_fim               /* absurdo: nada a fazer            */
        movea.l %d1,%a0
        cmpa.l  %d3,%a0                   /* mesmo lugar: nao ha o que limpar  */
        beq.w   .v51_mk_escreve
        tst.l   %d3                       /* nunca marcou: nao ha o que limpar */
        beq.w   .v51_mk_escreve
        movea.l %d3,%a1
        clr.l   2(%a1)                    /* y e colour do marcador velho (B) */
        suba.l  #0x8000,%a1
        clr.l   2(%a1)                    /* idem banco A                     */
.v51_mk_escreve:
/* V51b: o oraculo he o MED, nao a Lua.  A sonda le m_objram[bank^1] pela
 * janela 0x708000 e o jogo escreve a fila pela MESMA janela -- mas o latch da
 * VBLANK copia cps2_objbase(), que pode ser o outro array.  A variante abaixo
 * grava o marcador SO pela janela 0x700000 (cps2_objram_w<0>, m_objram[bank^0],
 * escrita-only: nem a Lua nem o payload conseguem ler de volta).  Se o MED
 * cair, era esse o array desenhado. */
        move.l  %a0,%d1
        suba.l  #0x8000,%a0
        move.w  #0x8000,2(%a0)            /* marcador pela janela 0x700000     */
        move.l  %d1,GH_V51_MKA
        move.l  %d1,GH_V51_D3                 /* V51DBG: marcador gravado       */
.v51_mk_fim:
        movem.l (%sp)+,%d0-%d3/%a0-%a2
        rts
