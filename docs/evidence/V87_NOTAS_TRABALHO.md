# V87 - notas de trabalho (HUD custo zero + todos os personagens)

Rascunho do engenheiro; nao e entregavel.  Contexto: `docs/V86_CAIXAS_ZERO.md`
(molde do cache por pose) e `docs/evidence/V85_NOTAS_TRABALHO.md` (HUD por copia).

## Ambiente conferido nesta sessao (2026-12-08 03:00)
- `bash tools/v49_build.sh 0 /tmp/v87/chip_ctrl.bin 1 1 0` -> **D5AF5DF5** (gate OK).
- `bash tools/v86_build.sh 1 /tmp/v87/chip_v86.bin` -> **255D11D3** (igual a entrega).
- Oraculo do chip V86, arvore `roms_v55gfx`, tag `v55#ref86a`, NF=600, BOXER:
  `0000 MED=41 rec=153 til=39168 PREV=0 PLOW=0`
  `1000 MED=44 rec=186 til=47616 PREV=34 PLOW=0`
  `0100 MED=42 rec=233 til=59648 PREV=0  PLOW=80`
  `1100 MED=45 rec=266 til=68096 PREV=34 PLOW=80`
  => reproduz a tabela da entrega.  Meta A: 1000 -> 41 e 1100 -> <=42.

## Caminho real do HUD (asm gerado, PG=0 TAIL=1 MIR=0 BLK=1 FONTC=0)
`draw_boxer_hud_fast_v7` (linha 1120 do .s gerado):
- gate `cmpi.b #0x0a,0x00ff87df` (P1) / `0x00ff8bdf` (P2); senao `bra.w clear_training_overlay`
  (e ISSO que mata o painel nos outros personagens - meta B);
- `.fast_hud_draw_v7`: `bsr.w training_prepare_font_v7` -> `bra.w .gh_v85_gate` se GH_V85_IMG
  -> `.v49_panel_ini:` `bsr.w gh_v28_painel` (6 rec) + `.rept 10` underlay (10 rec,
  `lea 0x00709398,%a3`) + `.rept FAST_HUD_LABEL_COUNT_V7` etiquetas (6 rec, `or.w %d3,%d1`
  com a linha viva em %d3) + sled de NOPs (`GH_V49_NOP`) -> `.gh_v18_skip_labels`:
  6x `fast_decimal_state_v7` (x=0x00be/0x0124, y=0x40/0x4c/0x58, off=0xce,0xd6,0x10e,0x12b,0x124,0x122),
  `jsr gh_v21_bars_v21`, `jsr gh_v37_boxes_v37`, `bsr.w gh_v49_tail_v49`,
  `jsr gh_v18_banner_v18:l`, `rts`.
- `gh_v18_banner_v18` com GH_STATE=0 cai em `.gh_bn_off`: `lea GH_BN_BLOCK(0x701830),%a1` +
  `jsr clear_overlay_tail` => varre 26 registros x 4 longs TODO quadro (~1000 ciclos).
  V85 ja tratava isso com `GH_V85_PGST` (guarda de transicao).
- `gh_v49_tail_v49` em regime estavel e O(1) (34 registros so quando a fila encolhe).

## Numeros do caminho (controle)
rec 186 na fase 1000 => 33 registros de HUD; rec 153 na fase 0000 (so o jogo).
Caixas: pool baixo `0x701900` (rec 800+), painel atual em `OBJ_FIRST=0x701368` (rec 621),
teto `OBJ_END=0x701900` (rec 800), banner em `GH_BN_BLOCK=0x701830` (rec 774..799).

## RAM limpa/documentada (censo)
- 0xFF7100..0xFF77DF : blocos do cache V86 (2 x 880 B) - USADO
- 0xFF7800..0xFF7926 : limpo (doc V86 como candidato)
- 0xFF7928..0xFF796E : rev_engine - USADO
- 0xFF7970..0xFF79FF : limpo
- 0xFF7A00..0xFF7A1F : GH_V40_SIGB; 0xFF7A20..0xFF7A3F knobs - USADO
- 0xFF7A40..0xFF7ABF : limpo
- 0xFF7B00..0xFF7BFF : usado so pela V85 (knob default 0) -> LIVRE no chip entregue
- 0xFF7C00..0xFF7CFF : GH_V40_SHA = "sombra morta do carimbo" (NOST default ligado) -> LIVRE
- 0xFF7D00/08/10 : GH_V40_SLOT/CNT/GH_V83_NOWRITE - USADO; 0xFF7D14..27 diag V85 livre
- 0xFF7D28..0xFF7D7B : apoio do V86 (KBUF/BB/STAT/CURBLK) - USADO
- 0xFF7D80..0xFF7EF0 : pilha privada - NAO TOCAR
Janela escolhida para o bloco do HUD: **0xFF7B00..0xFF7CFF (512 B)** + sombra/diag em
0xFF7800..0xFF783F (64 B), ambas ainda por confirmar na sonda de censo.

## Fontes de dados por personagem (meta B)
- `tools/rev_catalog_v11.inc`: 16 personagens, `rev_cat_count_v11`, `rev_cat_index_v11`,
  `rev_cat_entries_v11` com `nome[8]` ASCII por golpe - Ja esta no payload.
- Campos do ator: +0x5C janela(stun, word), +0x5E medidor(word), +0x123 flag dizzy,
  +0x169 flag do canal de reversao (limpa em 0x782A0), +0x16A id, +0x16B forca,
  super meter P1 em 0xFF860A/0xFF860B (offset +0x20A/+0x20B da base 0xFF8400),
  vida 0xFF8478/0xFF847A.  Boxer: +0xce +0xd6 +0x10e +0x12b +0x124 +0x122 (cargas).
- Glifo da fonte do jogo: registro = code `0x8000|ascii`, attr = linha da fonte (%a4),
  pitch 8 px (emit_char).  E assim que o MENU ja desenha nomes por personagem.

## Decisao de projeto V87
1. Novo modulo `tools/v87_hud_zero.inc`, knob de COMPILACAO `GH_V87_HUD` (default 0).
2. Todo quadro: monta chave (char id + 6 bytes de carga + medidor/janela/step +
   GH_STATE + cursor + linha da fonte), compara com sombra, e COPIA o bloco
   resolvido para a fila nos dois bancos com `movem`.  Zero `mulu/divu/varredura`.
3. Reconstrucao por SECOES (etiquetas: personagem/linha; numeros: cargas;
   barras+terceira linha: stun/limite), cada uma com chave propria - a janela de
   stun decrementa todo quadro e por isso a secao de barras nao pode puxar a
   reconstrucao das etiquetas.
4. Bloco em pool fixo (recordes contiguos a partir de OBJ_FIRST) e CAUDA
   dispensada em regime: tamanho do bloco constante, portanto nada alem mexe.
5. Etiquetas por personagem com a fonte do jogo (1 registro por glifo, 8 px),
   montadas na ROM10 como dados ASCII por personagem a partir do catalogo.

## Checkpoint 2 (censo de RAM e hiptese da chave)
- Censo: `reversal_impl/probe/ramscan_v86/scan.csv` (sonda do V86, janela
  0xFF7000..0xFF77FF, 1024 words, luta completa com HUD+HITBOX) = **zero
  alteraes em 2047 bytes inteiros**. o nico endereo dessa janela citado em
  cdigo `0x00ff7100` (usado como leitura de assinatura), e as duas leituras
  da sonda (`0xff7100+46`, `0xff7470+46`) nunca mudaram. Janela escolhida
  para o V87: bloco em 0xFF7200 (800 B = 100 registros), sombra em 0xFF7600,
  diagnosis em 0xFF7640.
- Hiptese do por que a V85 s ganhou 1 quadro: ela manteve (a) a cauda
  `gh_v49_tail_v49` e (b) a chave com `V21_P2_STEP`/`GH20_P2M/L` inteiros,
  o que dispara reconstruo secativa quase todo quadro. O V87 troca a chave
  pelo **limite resolvido** (leitura da tabela) e dispensa a cauda.
- Harness de ablao novo (os despachantes `V38_ABL` esto inertes):
  `tools/v87_patch.py` injeta PATCH 87 com knob de montagem `GH_V87_ABL`
  (1 prepare_font, 2 painel, 4 underlay, 8 etiquetas, 16 decimais,
  32 barras, 64 caixas, 128 cauda, 256 banner); cada pulo um `bra.w` de
  4 B pago pelo sled do prprio HUD, com conta por diferena de rtulos.
