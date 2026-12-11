# V85 - notas de trabalho (rascunho do engenheiro, nao entregavel)

## Controle calibrado (rodado em 2026-12-07)
`bash tools/v49_build.sh 0 /tmp/chip_ctrl.bin 1 1 0` -> CRC **D5AF5DF5**, identico
byte a byte a `/tmp/chip_blk1.bin` (cmp OK). Arvore: `qa_v20_tree/roms_v55gfx`,
tag `v55#...` (gate do prefixo em tools/v54_med.sh:38-48).

Medida `V51_CHIP=/tmp/chip_ctrl.bin V54_FASES="0000,1000,0100,1100" timeout 900 bash tools/v54_med.sh "v55#ctrlA"`:

| fase | MED | DEC | PREV | PLOW | rec | til |
|---|---|---|---|---|---|---|
| 0000 | 41 | 0/600 | 0  | 0  | 153 | 39168 |
| 1000 | 44 | 0/600 | 34 | 0  | 186 | 47616 |
| 0100 | 46 | 0/600 | 0  | 80 | 233 | 59648 |
| 1100 | 51 | 0/600 | 34 | 80 | 266 | 68096 |

BUILD_V11 OK imprime: payload 23016 B, apendice V11 12928 B, hook 0x382794,
ROM3 CBD630E9, ROM4 F7CD4133.

## Caminho real do HUD (asm gerado, PG=0 / TAIL=1 / MIR=0 / BLK=1)
`draw_boxer_hud_fast_v7` (linha 1099 do .s gerado):
```
        cmpi.b #0x0a,0x00ff87df / beq .fast_hud_p1_v7   (a2 = 0xff8400)
        cmpi.b #0x0a,0x00ff8bdf / beq .fast_hud_p2_v7   (a2 = 0xff8800)
        jmp    gh_v20_banner_rts_v20:l
.fast_hud_draw_v7:
        bsr.w  training_prepare_font_v7     ; devolve %a1=OBJ_FIRST, %a4=linha da fonte
        bsr.w  gh_v28_painel                ; 6 registros (GH_V28_RECS=6)
        lea    0x00709398,%a3               ; espelho banco B do underlay
        lea    fast_hud_underlay_v7,%a0 ; .rept 10 (2 move.l + 2 move.l)
        move.l %a4,%d3
        lea    fast_hud_labels_v7,%a0 ; .rept 53 -> V47 virou .rept 6 + 47 dados mortos
        bra.w  .gh_v18_skip_labels ; sled GH_V49_NOP=326 nops (652 B livres quando PG=0)
.gh_v18_skip_labels:
        6 x (move.w #x,%d0 / move.w #y,%d1 / lea off(%a2),%a0 / bsr.w fast_decimal_state_v7)
             x=0x00be ou 0x0124 ; y=0x40,0x4c,0x58 ; off=0xce,0xd6,0x10e,0x12b,0x124,0x122
        jsr    gh_v21_bars_v21
        jsr    gh_v37_boxes_v37
        bsr.w  gh_v49_tail_v49
        jsr    gh_v18_banner_v18:l
        rts
```
`fast_decimal_state_v7`: le byte, `cmpi.w #10`, `bcc.w draw_decimal_state_v5` (que faz
`divu.w #10` e 2 x `bsr.w emit_char`), senao `bra.w emit_char`.
`emit_char`: 4 move.w + espelho em %a1+0x8000 + `addq.w #8,%d0` + `adda.l #8,%a1`.
`gh_v21_bars_v21`: movem largo, `cmpi.w #0x000a,0x00ff8008` (gate), 2 x `.gh_v47_bar`
(cada uma: 2 pares `mulu`+`divu`, tabela GH_V47_TAB, WREC2), 3 x `.gh_v21_num`
(`divu #10`), 1 x emit_char('/'), divisoria WREC2, e `.gh_v21_limit` (lea V21_LIMITAB).
`gh_v18_banner_v18` com GH_STATE=0 cai em `.gh_bn_off`: `lea GH_BN_BLOCK,%a1` +
`jsr clear_overlay_tail` (varre 26 registros x 2 longs x 2 bancos).

## Janela de RAM (censo por grep, 0xff....)
Ocupado por payload/sonda: 0xff3000..0xff3020, 0xff7928..0xff796e, 0xff7a00..0xff7a3f
(knobs+assinatura V40/V49/V57), 0xff7ac0..0xff7acf, 0xff7af0..0xff7afd, 0xff7c00
(GH_V40_SHA ate 0xff7cff), 0xff7d00/0xff7d08/0xff7d10, 0xff7d80..0xff7ef0 (pilha),
0xff7f00..0xff7ff4 (flags/probes), 0xff8008 e a area do JOGO (0xff8030, 0xff82be..0xff838c,
0xff84xx, 0xff87df, 0xff88xx, 0xff8bdf, 0xff8c54, 0xff8dce, 0xff8ed4).
LIVRE (sem dono nos .inc): **0xff7b00..0xff7bff** (256 B, entre GH_V40_SHA=0xff7c00 e
0xff7af0/af0..afd) e **0xff7e?? acima de 0xff7ef0 ate 0xff7f00** (pequeno).
Decisao: GH_IMG em **0xff7b00**, bloco de registros 8*N com N<=32 (256 B). Se precisar
de mais, estender para 0xff7b00..0xff7bfd mantendo 32 registros.

## Regras que ja valem para o meu patch
- Codigo novo tem de ser NEUTRO em tamanho ou viver no sled de NOPs (GH_V49_NOP=326 quando
  PG=0, 652 bytes) ou no fim de tools/v50_ablate.inc (depois do apendice). O alvo gravado
  na ROM3 e 0x382794; o assert em build_training_avalaunch_v11_catalog.py:1250/1283 confere.
- `v49_build.sh` faz trap: cp de v37_boxes.inc, v21_hud_stun.inc, catalog e delivery NO
  INICIO e restaura no fim. Editar ANTES do build e OK; editar durante, nao.
- `crc32` nao existe: `python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" arq`
- Registradores: nunca reusar registrador vivo do chamador no caminho de desenho; usar
  movem e comentar. WREC2 rouba %d3; .gh_v21_solid rouba %d3; .v46_hline/.v46_vline usam
  %d6/%d7 como scratch (armadilha historica).
- O caminho real das arestas e o das arestas assadas (GH_V46_BAKED); WREC NAO e usado.
- Nao mexer nos 4 EPROMs de graficos nem no zip da arvore (kit gravado: sfx.21m B2146802,
  23m 0C755DA1, 25m 2E40BD33, 27m F51C5F19, zip 645F880B).

## Estado
- [x] controle reproduzido e medido
- [ ] implementacao GH_IMG (bloco + assinatura + copia)
- [ ] MED novo 2x alternando com controle
- [ ] v83_flick_real.sh, qa_v47_battery.sh all, v53_shot.sh + olhar a foto
- [ ] docs/V85_HUD_ZERO.md, commit+push, delivery se (e somente se) tudo passar
