/* ---------------------------------------------------------------------------
 * V50 - ABLACAO DE CUSTO DO HUD (sonda reversal_impl/mame_v50_abl.lua).
 *
 * A V49 provou que o painel NAO pode ser pulado: a fila de objetos he montada do
 * zero pelo jogo a cada quadro, entao o que nao he escrito naquela tela nao existe
 * (medida em reversal_impl/qa/v37/f49b.log: o bloco do painel so aparece vivo no
 * banco B nos quadros em que o guarda deixa desenhar -- tick=0 -- e volta a zero
 * nos 63 quadros seguintes; o flick probe marcou exatamente esses dois quadros de
 * existencia por ciclo de 64 como "piscando").  Sobra fazer a EMISSAO custar menos.
 * Para saber onde ele esta, estes seis despachantes leem uma maquina de 6 bits em
 * GH_V50_ABL e mandam pular um pedaco do corpo por vez:
 *
 *   bit0 training_prepare_font_v7   (bitmap de paleta nativa da fonte)
 *   bit1 gh_v28_painel              (grade/fundo do painel)
 *   bit2 fast_decimal_state_v7      (os 6 numeros das cargas)
 *   bit3 gh_v21_bars_v21            (as duas barras de stun)
 *   bit4 gh_v37_boxes_v37           (as caixas)
 *   bit5 gh_v18_banner_v18          (GRAVANDO/TOCANDO)
 *
 * O catalog (PATCH 50, knob GH_V50_ABLK=1) troca cada chamada do corpo pelo seu
 * despachante.  Todas as chamadas viram `jsr ...:l` (6 bytes), que he o mesmo
 * tamanho de `bsr.w ...`, entao nenhum endereco se desloca -- e o assert de hooks
 * fixos da ROM3 he quem confere isso na cara do build.
 * ------------------------------------------------------------------------- */
        .equ    GH_V50_ABL,     0x00ff7a20  /* janela 0xFF7A20..3F, livre por sonda */

gh_v50_d_font:
        btst.b  #0,GH_V50_ABL
        bne.s   .v50_rt_font
        jsr     training_prepare_font_v7:l
.v50_rt_font:
        rts

gh_v50_d_pain:
        btst.b  #1,GH_V50_ABL
        bne.s   .v50_rt_pain
        jsr     gh_v28_painel:l
.v50_rt_pain:
        rts

gh_v50_d_num:
        btst.b  #2,GH_V50_ABL
        bne.s   .v50_rt_num
        jsr     fast_decimal_state_v7:l
.v50_rt_num:
        rts

gh_v50_d_bars:
        btst.b  #3,GH_V50_ABL
        bne.s   .v50_rt_bars
        jsr     gh_v21_bars_v21:l
.v50_rt_bars:
        rts

gh_v50_d_box:
        btst.b  #4,GH_V50_ABL
        bne.s   .v50_rt_box
        jsr     gh_v37_boxes_v37:l
.v50_rt_box:
        rts

gh_v50_d_bann:
        btst.b  #5,GH_V50_ABL
        bne.s   .v50_rt_bann
        jsr     gh_v18_banner_v18:l
.v50_rt_bann:
        rts

/* V54b - bit6: CACHE DA FONTE.  A ablacao pura do bit0 (nunca preparar a
 * fonte) quebra a medicao (MED=-1: sem os glifos o caminho do HUD sai com
 * %a1 invalido), entao aqui o corpo NAO e pulado -- ele passa a rodar uma vez
 * a cada 64 quadros.  training_prepare_font_v7 monta em RAM o bitmap de
 * paleta da fonte nativa; essa RAM nao e tocada pelo jogo (o jogo limpa so a
 * fila de objetos), entao o resultado pode ser reaproveitado.  Se o custo do
 * HUD estiver na preparacao da fonte, o MED da fase 1000 cai de 44 para ~41.
 * Nenhum registrador e tocado (btst/cmpi/addq/move.b em endereco absoluto),
 * entao o dispatcher continua transparente para quem chama. */
        .equ    GH_V50_FCACHE,  0x00ff7a22

gh_v50_d_fontc:
        btst.b  #0,GH_V50_ABL
        bne.s   .v50_rt_fontc
        btst.b  #6,GH_V50_ABL
        beq.s   .v50_fontc_now
        cmpi.b  #64,GH_V50_FCACHE
        bcc.s   .v50_fontc_now
        addq.b  #1,GH_V50_FCACHE
        rts
.v50_fontc_now:
        move.b  #0,GH_V50_FCACHE
        jsr     training_prepare_font_v7:l
.v50_rt_fontc:
        rts
