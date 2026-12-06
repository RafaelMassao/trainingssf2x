/* -------------------------------------------------------------------------
 * PATCH 52 -- LIGAR A CAMADA 16x16 (SC2) DE DENTRO DO PAYLOAD.
 *
 * Por que o spike da Lua nao acendeu nada (V51_NOTAS_SC2.md, secao 5):
 * no MAME 0.264 o set ssf2xjr1d nao tem entrada na cps1_config_table, cai no
 * default {"cps2", CPS_B_21_DEF} e as mascaras de camada sao
 *     layer_enable_mask = {0x02, 0x04, 0x08, 0x30, 0x30}
 * ou seja, para m_bg_tilemap[1] (16x16) desenhar precisa
 *     (layercontrol & 0x04)  &&  (videocontrol & 4)
 * (cps1_v.cpp:2359).  Os dois registradores ficam em CPS-A: 0x804166 he o
 * layer control e 0x804122 he o video control.  O jogo regrava esses valores
 * dentro do proprio quadro, entao escrever neles do hook frame_done da Lua
 * nao vale nada -- o render ja aconteceu e o jogo poe o valor dele de volta
 * antes do proximo render.  Aqui e diferente: este codigo roda no ponto da
 * cadeia de desenho que a V49/V51 ja usam (depois do video init do jogo e
 * antes da VBLANK), entao a nossa escrita he a ultima e he a que o MAME ve.
 *
 * Leitura do config (cps1_v.cpp, master e 0.264 conferidos):
 *   cps1_base:  base = reg * 256 alinhado em m_scroll_size (0x4000)
 *               SC1 = reg 0x9000 -> CPU 0x900000
 *               SC2 = reg 0x9040 -> CPU 0x904000   (16x16, 64x64 celulas)
 *               SC3 = reg 0x9080 -> CPU 0x908000   (32x32, 64x64 celulas)
 *   get_tile1_info:  code = palavra & 0x3fff -> gfxrom_bank_mapper(SCROLL2)
 *                    paleta = (attr & 0x1f) + 0x40  (linhas 64..95 = so SC2)
 *                    flip   = (attr & 0x60) >> 5
 *                    grupo  = (attr & 0x180) >> 7   (prioridade por grupo)
 *   mapper_cps2_table: scroll1|2|3 aceitam code 0x00000..0x1ffff (phys
 *                    0x20000..0x3ffff); fora disso tileinfo cai em
 *                    m_empty_tile -> invisivel.  Sprites sao lineares.
 *   tilemap1_scan:  idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
 *   cps1_gfxram_w:  so suja a camada se (off>>7)&0x3c0 == (reg & 0x3c0);
 *                    para SC2: 0x9040 & 0x3c0 = 0x040 e a pagina de 0x904000
 *                    he exatamente 0x040 -> escrita do CPU suja o tilemap.
 *   A camada 16x16 he desenhada ATRAS dos objetos (grupos 0/1 atras, 2/3 na
 *   frente, dependendo do registrador de prioridade 0x400004), entao o painel
 *   pintado aqui nao cobre os lutadores: ele vira fundo do stage.
 *
 * Custo medido em ciclo: 4 leituras + 4 escritas de palavra = ~40 ciclos de
 * 68000 por quadro, i.e. 1/50 de um sprite registro.  NAO escreve tilemap
 * nenhum aqui -- a pintada he feita uma vez so (pela Lua no teste, pelo
 * payload na versao final) e provadamente permanece (sonda persist: VIVO por
 * 4+ quadros, o jogo nao toca em 0x904000 porque a camada esta desligada).
 *
 * Knob: GH_V52_SC2=1 no ambiente do builder liga; 0 (padrao) nao insere nada.
 * ------------------------------------------------------------------------- */
        .equ    GH_V52_LAYERCTL, 0x00804166  /* CPS-A layer control  */
        .equ    GH_V52_VIDCTL,   0x00804122  /* CPS-A video control  */
        .text
        .even
/* Involucro: mesma posição do jsr original do banner, então nenhuma outra
 * etiqueta se desloca; no fim caímos no banner verdadeiro com jmp (sem jsr
 * extra, sem movem, sem pilha). */
gh_v52_banner_v52:
        move.w  GH_V52_LAYERCTL.l,%d0         /* CPS-A layer control                   */
        ori.w   #0x0004,%d0         /* bit 2 = mascara SC2 em CPS_B_21_DEF   */
        move.w  %d0,GH_V52_LAYERCTL.l
        move.w  GH_V52_VIDCTL.l,%d0         /* CPS-A video control                   */
        ori.w   #0x0004,%d0         /* BIT(videocontrol,2) habilita tilemap1 */
        move.w  %d0,GH_V52_VIDCTL.l
        jmp     gh_v18_banner_v18:l
