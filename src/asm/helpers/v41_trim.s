/* =====================================================================
   V41 - LIMPEZA DA FILA DE OBJETOS, LAÇO CURTO (dois bancos)

   Leitura da ROM da outra IA (CRC 09379FCD) feita por desmontagem: a
   unica diferenca dela para a nossa V39 (CRC A3D0B23B) eram 131 bytes na
   rotina de limpeza em 0x50BA..0x5149.  Ela trocou o laco longo da V39
   (4 clr.l com deslocamento, 2 addq.l, cmpa + bcc e dbra -> ~10 instrucoes
   por registro) por 4 move.l %d0,(An)+ com auto-incremento + dbra
   (~5 instrucoes por registro).  Isso e o jeito certo de fazer: o
   auto-incremento soma o 8 bytes do registro dentro da propria escrita,
   entao nao existe instrucao de soma separada.

   Esta versao e a nossa implementacao (nomes proprios, constantes nossos),
   com UM acrescimo de seguranca que a outra IA nao tem: se GH_V38_PLOW
   vier corrompido (maior que o pool), a V41 corta o laco no tamanho do
   pool.  Escrever fora de 0x701900..0x702000 ia cair em outra RAM e
   quebrar o jogo - e exatamente o tipo de dano que a V40 fez no RAM do
   jogo e escureceu a tela.

   Orçamento: a rotina original ocupa 0x50BA..0x5149 = 144 bytes.  O resto
   do espaco vira NOP (4E71), igual na outra IA, para o byte seguinte
   continuar sendo a rotina do menu em 0x514A (intocada).

   Convencao de chamada (identica a V39, por isso NAO precisa mexer em
   nenhum chamador):
     entrada : nenhuma; %a1 = cursor da fila
     saida   : %a1 = OBJ_FIRST (nenhum registro pendente)
             : %d0-%d2, %a0, %a2-%a3 preservados pelo movem (destruidos
               por dentro, como antes)
             : nao toca em paleta, nao toca em flags alem de zerar PLOW
   ===================================================================== */

        .equ    GH_V41_OBJF,    0x00701368   /* primeiro registro da fila */
        .equ    GH_V41_OBJF2,   0x00709368   /* mesmo registro, banco B   */
        .equ    GH_V41_POOL,    0x00701900   /* pool dos azulejos (banco A)*/
        .equ    GH_V41_POOL2,   0x00709900   /* pool dos azulejos (banco B)*/
        .equ    GH_V41_POOLN,   224          /* teto de registros do pool */
        .equ    GH_V41_PLOW,    0x00ff7fb8   /* registros usados no pool   */
        .equ    GH_V41_PREV,    0x00ff7f19   /* registros do painel/desenho*/

        .text
        .even
GH_V41_TRIM:
        movem.l %d0-%d2/%a0/%a2-%a3,-(%sp)
        moveq   #0,%d0                      /* valor de "registro vazio"   */

/* ---- 1) sobra do pool das caixas ---------------------------------- */
        move.w  GH_V41_PLOW,%d1
        beq.s   .gh_v41_prev                /* nada desenhado: pula        */
        clr.w   GH_V41_PLOW
        cmpi.w  #GH_V41_POOLN,%d1
        bls.s   .gh_v41_n1
        move.w  #GH_V41_POOLN,%d1           /* trava: nunca passa do pool  */
.gh_v41_n1:
        subq.w  #1,%d1
        movea.l #GH_V41_POOL,%a0
        movea.l #GH_V41_POOL2,%a3
.gh_v41_lp1:
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a3)+
        move.l  %d0,(%a3)+
        dbra    %d1,.gh_v41_lp1

/* ---- 2) registros do ultimo quadro (painel / caixas / menu) -------- */
.gh_v41_prev:
        moveq   #0,%d1
        move.b  GH_V41_PREV,%d1
        beq.s   .gh_v41_fim
        subq.w  #1,%d1
        movea.l #GH_V41_OBJF,%a1
        movea.l #GH_V41_OBJF2,%a2
.gh_v41_lp2:
        move.l  %d0,(%a1)+
        move.l  %d0,(%a1)+
        move.l  %d0,(%a2)+
        move.l  %d0,(%a2)+
        dbra    %d1,.gh_v41_lp2

/* ---- 3) devolve o cursor no comeco e sai -------------------------- */
.gh_v41_fim:
        movea.l #GH_V41_OBJF,%a1
        movem.l (%sp)+,%d0-%d2/%a0/%a2-%a3
        rts
        .even
