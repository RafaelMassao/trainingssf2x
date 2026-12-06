/* -------------------------------------------------------------------------
 * PATCH 53 (V53b) -- o payload faz a parte que so ele faz: registradores
 * CPS-A.  A camada 16x16 ja esta provadamente viva: com chip_v52 (LC|=4,
 * VC|=4) a Lua pintou o mosaico em 0x904000 e a arte apareceu na tela
 * (/tmp/v53c_mos.png e /tmp/v53e_mos2.png, duas corridas).  O que faltava era
 * POSICAO: program:write_u16 em 0x804110/0x804112 (SCROLL2 X/Y) e em
 * 0x804122/0x80410a NAO passa pelo handler do MAME -- leitura devolve 0 --
 * entao a janela da camada era o scroll do proprio jogo e nenhuma sonda de
 * celulas isoladas aparecia (v53d/v53g/v53i/v53j = tela limpa; so o mosaico
 * de 4096 celulas acertava a janela).
 *
 * Aqui, rodando em 68000 no mesmo ponto da cadeia de desenho que a V49 usa
 * (depois do video init do jogo, antes da VBLANK), as escritas sao verdadeiras:
 *   LC(0x804166) |= 0x0004, VC(0x804122) |= 0x0004  -> habilita m_bg_tilemap[1]
 *   SCROLL2 X(0x804110) = 0, Y(0x804112) = 0        -> janela em (0,0)
 * Custo: 3 leituras + 5 escritas de palavra (~50 ciclos/quadro), nada de
 * tilemap; a pintura das celulas fica com quem pode escrever gfxram (Lua no
 * teste, payload na versao final) e a paleta (linhas 64..95) tambem.
 *
 * Knob: GH_V53_SC2=1.  Exclusivo com PATCH 51 e PATCH 52 (mesmo jsr).
 * ------------------------------------------------------------------------- */
        .equ    GH_V53_LAYERCTL, 0x00804166
        .equ    GH_V53_VIDCTL,   0x00804122
        .equ    GH_V53_SC2X,     0x00804110
        .equ    GH_V53_SC2Y,     0x00804112
        .text
        .even
/* Involucro do banner: cai no banner verdadeiro com jmp (sem jsr extra). */
gh_v53_banner_v53:
        move.l  %d0,%sp@-              /* o banner verdadeiro pode depender de d0 */
        move.w  GH_V53_LAYERCTL.l,%d0
        ori.w   #0x0004,%d0         /* mascara SC2 em CPS_B_21_DEF           */
        move.w  %d0,GH_V53_LAYERCTL.l
        move.w  GH_V53_VIDCTL.l,%d0
        ori.w   #0x0004,%d0         /* BIT(videocontrol,2) habilita tilemap1  */
        move.w  %d0,GH_V53_VIDCTL.l
        moveq   #0,%d0
        move.w  %d0,GH_V53_SC2X.l
        move.w  %d0,GH_V53_SC2Y.l
        move.l  %sp@+,%d0
        jmp     gh_v18_banner_v18:l
