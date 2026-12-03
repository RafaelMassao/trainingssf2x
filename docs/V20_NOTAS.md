# V20 - HUD: banner independente, etiquetas visíveis, barras de stun

Pedido (25/11, verbatim):
1. "Gravando e Rodando deve rodar independente do HUD do boxer estar ativo ou desligado"
2. "HUD some os textos (mas mentem os números) enquanto grava e roda o replay do ghost."
3. "Um item que tem no original são duas Barras que mostram quando o personagem vai
   estunar: uma barra que vai enchendo e outra que mantém como se fosse um link entre
   os golpes antes de zerar o contador de stun. minha sugestão é deixar os números
   mais próximos dos nomes dos golpes e pensar nessas duas barras que se enchem."

## Fatos estabelecidos nesta rodada (todos medidos, não supostos)

### A. O corte das etiquetas era escolha nossa, não limite do hardware
- Motivo histórico: `tools/build_training_avalaunch_v11_catalog.py` ponto 14
  (`hud-banner`) injeta no HUD
  `jsr gh_v18_banner_v18 / tst.b 0x00ff3005 / bne.w .gh_v18_skip_labels`
  e o comentário diz que os 81 registros reservados (slots 621..701) não comportam
  53 etiquetas + aviso. `gh_v18_banner_v18` (tools/ghost_v18.inc:605) põe GH_BANNER=1
  em cada caracteer desenhado; o HUD pula as etiquetas enquanto o ghost roda
  -> exatamente o sintoma 2.
- **Prova de que há espaço além do slot 702** (sonda `mame_v20_ceiling.lua`,
  `qa/v20/ceiling.log` + PNGs em `qa/v20/pool/ceia-*.png`), em plena GRAVAÇÃO:
  | fase | pulo de etiquetas | OBJ_END | branco na banda do HUD |
  |---|---|---|---|
  | A chip | ativo | 0x7015F0 (slot 702) | 1140 |
  | B | nops | 0x7015F0 | 2098 (etiquetas voltaram) |
  | C | nops | 0x701700 (slot 736) | 2130 (**apareceu o número que faltava em CRAZY BUFFALO**) |
  | D | restaurado | 0x7015F0 | 1143 (volta a A) |
  Ou seja: desenhar registros depois do suposto "terminador 702" funciona; a fase B
  já mostrava etiquetas porque elas são gravadas direto na tabela (sem clamp), e a
  fase C liberou os números via `emit_char`. Folha de contato:
  `qa/v20/pool/ceia-folha.png` (4 recortes 3x, lidos no olho).
- Sítios do limite no payload (V19, `payload.bin`, base 0x380000):
  `cmpa.l #OBJ_END,%a1` = bytes `b3fc 007015f0` em 0x3804F2 (clear_overlay_tail),
  0x380B6C (**emit_char**), 0x380FEA, 0x38130C, 0x3826A4. O `.equ OBJ_END` mora na
  fonte V9S (`training_candidate_avalaunch_v9_shadow_UNTESTED/...v9_shadow.s:53`),
  que a V11 trata como entrada intocável -> o raise do teto tem de ser feito por
  patch de texto no builder (como os outros 16 pontos) ou por `.equ` próprio no
  apêndice, **não** editando a V9S.
- Branch do pulo: `tst.b GH_BANNER` em 0x381934, `bne.w` em 0x38193A (`660002ec`).

### B. Formato real do registro de objeto (8 bytes, dois bancos)
word0 = `0xE000 | x` (o nibble alto é código de tamanho/zoom; 0xE = usado hoje),
word1 = y, word2 = código do tile (`0x8000|glifo` para fonte), word3 = atributo
`(grupo_de_paleta << 8) | zoom` com zoom 8..11 = 32x32 e 4..7 = 16x16 (tabela
clássica do CPS2). Escrita sempre em `(%a1)` e `%a1+0x8000` (o jogo troca o banco
no IRQ). Tabela de objetos: slot i em `0x700000 + i*8`; HUD usa 621..701.
- **Loops de dados**: `fast_hud_underlay_v7` (10 registros, payload 0x381CA0) é
  copiado VERBATIM, inclusive word3 -> é o canal certo para experimentar atributo.
  `fast_hud_labels_v7` (53 registros, payload 0x381CF0) tem a word3
  **sobrescrita** por `move.w %a4,%d1` (paleta ativa) -> experimentos de atributo
  pelas etiquetas são inúteis (foi o erro da primeira sonda).
- Paleta: `FONT_WHITE_SLOT`/`FONT_GREEN_SLOT` = 13 no fallback
  (`init_font_state_v7`), `%a4 = FONT_DRAW_WORD` recomposto por
  `move.b FONT_x_SLOT,FONT_DRAW_SLOT; movea.w FONT_DRAW_WORD,%a4`. Cada grupo tem
  32 bytes (`lsl.l #5`). Tiles sólidos: `cps2_tiles.npy[0]` é 16x16 todo em pen 15
  (22739 tiles monocolor existem; o 0 é o mais limpo). Fonte usa pen 7 (contorno)
  e 8..14 (preenchimento).

### C. Campos de stun
- Nosso gate (`training_stun_gate`, V9S:288) usa a base do objeto do P2
  (0xFF884E; P1 0xFF844E) e trata `+0x5C` (word) e `+0x5E` (word); `DIZZY_MODE`
  está em **0xFF7F04** (0 normal, 1 off, 2 sempre) e **o init põe 1** -> por isso as
  barras ficam zeradas se o STU do menu estiver em NÃO. Flag de golpe protegido
  `+0x49`, força dizzy `+0x123`, teste `tst.w 0x1f2`.
- Mapeamento com o script do POF (`pof-ssf2xj/lua/pof-ssf2x-training2020.lua:547`):
  | POF | endereço P1 | offset do objeto | nosso |
  |---|---|---|---|
  | `p1_s` (medidor) | byte 0xFF84AD | +0x5F | byte baixo do word +0x5C? (ver medição) |
  | `p1_c` (contador/link) | word 0xFF84AB | +0x5D..+0x5E | |
  | `p1_d` (duracao dizzy) | word 0xFF84AE | +0x60 | nosso +0x5E (word) |
  | `p1_f` (flag) | word 0xFF863E | | |
  Larguras do POF: medidor `3,38 * s` px; contador `0,001754 * c` px; dizzy
  vertical `0,428 * d` px. POF zera 0xFF84AD, 0xFF84AE, 0xFF84AB, 0xFF82F2 no
  "fix glitches" (linhas 90-101).
- Medições: com STUN NÃO (padrão), +0x5A..+0x61 do P2 ficaram 00 durante 24 HK que
  conectaram (state 0x0E alternando) -> confirma que o gate zera. **Falta** a
  amostragem com DIZZY_MODE=0 (a sonda quebrou em `string.format('%+02X')`).

### D. Itens de código para a implementação
1. Banner independente do HUD: no wrapper (V9S:77) `tst.b HUD_ON / bne .draw_hud /
   bsr clear_training_overlay` - quando HUD_ON=0 nada desenha o aviso. Preciso de um
   caminho "só banner": `movea.l #OBJ_FIRST,%a1` + `bsr training_prepare_font_v7` +
   `bsr clear_overlay_tail` + `jsr gh_v18_banner_v18`, sem tocar em etiquetas.
   (O patch V18f `hud-banner-sem-boxer` já faz algo parecido quando não há Boxer,
   mas **não** repõe %a1, e por isso depende de quem chamou.)
2. Etiquetas sempre desenhadas: tirar o `tst.b GH_BANNER/bne` do ponto 14 e dar
   margem de registros (teto acima de 702, provado na fase C).
3. Números mais perto dos nomes: hoje as colunas de números estão em x=0xE0 (esq.)
   e x=0x190 (dir.), enquanto as etiquetas terminam em x≈0xB0 e 0x170. Ajustar x dos
   6 campos (`move.w #0x00e0,%d0` / `#0x0190,%d0` em draw_boxer_hud_fast_v7).
4. Barras:2 por lutador (medidor + janela), cada uma com `track` (checker
   0xF270) e `fill` (tile sólido 0x0000 com a paleta da fonte), granularidade de
   16 px = até 8 registros por barra -> orçamento ~32-40 registros, coberto pelo
   novo teto.

## Ferramentas desta rodada
- `reversal_impl/mame_v20_pool.lua` - primeira tentativa (falhou: não carregava a
  ROM10 e ler 0x700000 devolve zero; a janela é só de escrita).
- `reversal_impl/mame_v20_where.lua` / `mame_v20_where2.lua` - localizar a tabela
  (conclusão: não dá para ler a janela de objetos pelo espaço program; o teto tem
  de ser medido por pixel).
- `reversal_impl/mame_v20_ceiling.lua` - **a sonda boa** (A/B/C/D acima).
- `reversal_impl/mame_v20_stun.lua` / `mame_v20_stun2.lua` - tile sólido + campos.
- Rodar sempre a partir de `windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO` com
  `-rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR"` e `-video soft` +
  `SDL_VIDEODRIVER=dummy` para `screens[':screen']:snapshot()` dar pixels reais
  (com `-video none` o PNG sai preto).

---

## SONDAS V20 - conclusoes fechadas (nao repetir)

### Solidos de tile (probe 14 `mame_v20_glif.lua`, log `qa/v20/glif.log`, 24 PNGs `glif-NN.png`)
- `FONT_DRAW_WORD` (0xFF7F1E) lido no RAM = **0x000D** -> e o attr que as etiquetas usam.
- Com attr 0x000D: **0x80BF = 16x16 solido (17,17,17)**, **0x80C0 = 16x16 solido
  (221,221,221)**, 0x80C1 = (187,187,187), 0x80C2 = (153,153,153).
  Glifos de fonte (A-Z/0-9) sao **8x8**; os solidos acima sao **16x16**.
- Glifo 'S' = 0x8053, 'J' = 0x804A (codigo = ASCII).

### Convencao de coordenadas (medida, nao deduzida)
- **screen_x = obj_x - 64** e **screen_y = obj_y - 16** para TODOS os registros
  ("STRAIGHT" obj 272..335 -> screen 208..271, batendo com o pixel medido).
- Linhas de etiquetas: obj y = 0x40/0x4C/0x58 -> screen 48/60/72; checker = screen 48..80.
- Medido em `teto-1.png`: etiquetas esq terminam em screen 111; dir em 311;
  numeros esq em screen 160..166 (vao de 49 px); numeros dir em 336..342 (vao 25 px).

### Teto da lista de objetos (probe 13 `mame_v20_pal.lua`, `qa/v20/pool/teto-*.png`)
Com o pulo removido (nops em 0x38193A) e OBJ_END em 0x7015F0 / 0x701700 / 0x701A00 /
0x701C00 / 0x702000: **todas as etiquetas e numeros aparecem, sem artefato em nenhum
teto** (pilha `cmp-tetos.png`). Decisao V20: **OBJ_END = 0x701900 (slot 800)** = 179
registros desde OBJ_FIRST (621). Orcamento V20: underlay 10 + banner ~22 + etiquetas 53
+ numeros ~18 + barras 36 = ~139.

### Stun
- Campos da vitima (obj P1 0xFF844E / P2 0xFF884E): **byte +0x5F = medidor** (o `p_s`
  do POF, 0xFF84AD/0xFF88AD; POF escala 3,38 px/unidade -> barra cheia ~38..41);
  **byte +0x5D = contador/"link"** (POF `p_c` = word 0xFF84AB, parte alta).
- Nosso gate em STUN=nunca faz `clr.w 0x005c(%a6)` e `clr.w 0x005e(%a6)`, zerando
  exatamente +0x5C..+0x5F -> as barras precisam de **sombra capturada dentro do gate,
  antes de zerar**. Assim funcionam nos tres modos do menu (normal/nunca/sempre).
- Probe 7 (`mame_v20_stun3.lua`, DIZZY_MODE=0, 40 HK, X poke -34, cadencia 26): +0x5D
  ficou 0 e +0x5F ficou 2 o tempo todo, sem dizzy -> NAO calibrar com essa sonda.
  Probe 6 mediu +0x5D 0x2B->0x4B e +0x5F 0x0F->0x1D subindo. Calibracao final: ler as
  sombras na QA da V20 ate o dizzy acontecer.
- Decaimento sem RAM extra: usar `GH_SEQ` (0xFF300C, word) e agir quando os 2 bits
  baixos forem 0 (1 quadro a cada 4).
- Sombras: **0xFF301C..0xFF301F** (GH_LIVE e word em 0x301A..0x301B; GH_BUF comeca em
  0x3020). Zerar dentro de `gh_v18_init_v18` (tools/ghost_v18.inc:155).

### Restricoes do builder que valem para a V20
- `FIXED` (build_training_avalaunch_v11_catalog.py:57): training_wrapper 0x380000,
  training_stun_gate 0x380BB2, training_input_gate 0x380C04,
  training_aux_input_gate 0x380C1E, training_core_input_gate 0x380C38,
  training_core_aux_input_gate 0x380C56. **Patch antes de 0x380C56 tem de manter o
  mesmo numero de bytes.**
- Pontos V20 planejados:
  17 `v20-etiquetas-sempre`: tirar `tst.b 0x00ff3005 / bne.w .gh_v18_skip_labels`.
  18 `v20-obj-end`: `.equ OBJ_END, 0x007015f0 ...` -> `0x00701900`.
  19 `v20-numeros-e-barras`: x esq 0x00e0->0x00b8 (screen 120), x dir
     0x0190->0x0180 (screen 320), e `jsr gh_v20_bars_v20` antes de
     `bsr.w clear_overlay_tail`.
  20 `v20-stun-never-jmp`: corpo de `.stun_never:` (18 bytes) -> `jmp
     gh_v20_stun_never_v20` (6) + 6 `nop` (12).
  21 `v20-banner-fora-do-hud`: no wrapper, `bsr.w clear_training_overlay` +
     `bra.w restore_context` (8) -> `jmp gh_v20_banner_only_v20` + `nop` (8).
  22 `v20-banner-sem-boxer-rts`: corpo do patch 16 -> `jmp gh_v20_banner_rts_v20`.
- Layout das barras (coords de objeto): medidor y=0x0066 (screen 86..101), link
  y=0x0078 (screen 104..119); P1 rotulo x=0x0060, segmentos x=0x0068+16*i (8 seg,
  screen 40..167); P2 segmentos x=0x0110+16*i (screen 208..335), rotulo x=0x0198
  (screen 344). Cada barra = 8 segmentos de 16 px: cheio 0x80C0, vazio 0x80BF.

### Limitacoes de sondagem descobertas
- Nao da para ler a lista de objetos: `prog:read_u8/u16` em 0x700000/0x708000/0x900000
  devolve 0; `manager.machine.memory.regions['share1'|'shared1'|'maincpu.program']`
  devolvem nil (probe 12 `mame_v20_objread.lua`). So pixel diz a verdade.
- `capstone 5.0.7` tem `CS_ARCH_M68K` mas nao emite instrucao alguma -> desmontar 68k
  por capstone nao funciona aqui.
- Diff de pixels contra baseline antigo e dominado pela animacao do cenario; o metodo
  que funciona e comparar configs na MESMA janela e olhar recorte ampliado (folha de
  contato) - foi assim que apareceram os tiles solidos.

### Patch 15 - piso da lista nativa (probe 15 `mame_v20_lowwater.lua`, qa/v20/lowwater.log)
Durante 8400 quadros de luta (com dizzy forcado e 154 sequencias de golpe), o
`descending-list low-water mark` nativo (0xFF82BE / 0xFF82C0) ficou em **419..421**.
Ou seja: o jogo trabalha ABAIXO de 621 e a faixa 621..800 e nossa - subir OBJ_END
para 0x701900 nao invade objeto nativo nenhum (e o probe 13 ja tinha mostrado
ausencia de artefato ate 0x702000).

### Build V20 (fechado nesta sessao)
- Modulo novo `tools/v20_hud_stun.inc` (gh_v20_stun_never_v20, gh_v20_decay_v20,
  gh_v20_bars_v20 + .gh_v20_bar, gh_v20_banner_body/only/rts_v20) e include no
  `asm.write_text(...)` do builder.
- ghost_v18.inc: `jsr gh_v20_decay_v20` depois de `addq.w #1,GH_SEQ` e
  `clr.b 0x00ff301c / 0x00ff301d` no `gh_v18_init_v18`.
- Builder: patches 17..22 (etiquetas sempre, OBJ_END 0x701900, numeros 0xB8/0x180 +
  `jsr gh_v20_bars_v20`, `.stun_never` -> jmp+6 nop, wrapper -> jmp
  gh_v20_banner_only_v20 + nop, despacho sem Boxer -> jmp gh_v20_banner_rts_v20).
- Duas correcoes de 68000 que o GAS acusou: `moveq #255` (fora de -128..127 ->
  `moveq #-1`) e `subq.w #16` (imediato maximo 8 -> `subi.w #16`).
- **`.align 2` no topo do modulo**: o ghost termina com `.asciz "TOCANDO "` (9 bytes)
  e deixava o primeiro codigo da V20 em endereco impar -> address error.  Sempre
  alinhar antes de acrescentar codigo depois de uma tabela de strings.
- CRCs do build: ROM10 **677B29F1**, ROM3 6E31903B (mudou junto, porque o patch 17
  tirou 10 bytes do corpo e o hook da ROM3 aponta para 0x382790), ROM4 F7CD4133
  (intacta).  Payload 17392 bytes.
- Arvore de QA com o romset novo: `qa_v20_tree/` (roms/ssf2xjr1d.zip com 03c+10 da
  V20 + dependencia do kit via symlink).

### CARREGAMENTO DA ROM10 (probe 17 mame_v20_boot.lua) - NAO ESQUECER
- `/usr/games/mame ssf2xjr1d -listroms` **nao lista** `ssf2xjdi_training.10`: o MAME
  ignora esse arquivo dentro do zip.  O kit do usuario funciona porque
  `ferramentas/v18i_loader.lua` le `chips/ssf2xjdi_training.10` e faz **poke no
  espaco do CPU** (0x380000, desvirando as palavras).
- Consequencia: o zip novo resolve a ROM3 (hook 0x782A0 muda a cada build), mas a
  ROM10 **so existe depois do poke**.  Sem poke o slot 10 fica 0xFF, o jmp da ROM3
  cai em lixo e o jogo congela na inicializacao: 0xFF8008 = 0x0000,
  0xFF7F04/0xFF7F06 = 0 e o snapshot sai PRETO (PNG de 488 bytes).  Nao e bug da V20.
- Receita correta de QA: rompath com o zip novo (qa_v20_tree) **+** poke de
  `delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10` no autoboot.
- `print()` do Lua vai para stdout **bufferizado**; se a execucao acaba por
  `-seconds_to_run` nada e despejado.  Sonda boa escreve em arquivo com flush
  (mame_v20_hud.lua ja faz) ou termina com manager.machine:exit().

### QA V20 - descobertas da sonda 16/18/19 (25-26/11)
1. **Romset na QA**: rodar `qa_v20_tree` com o zip novo + poke do arquivo da ROM10 funciona
   (global=000A, chars 0A/0A, ghost grava/toca).  Sem poke => tela preta (ver acima).
2. **Pedido 1 e 2 CONFIRMADOS OK na V20** (fotos v20c/v20d, log v20d.log):
   - `C-gravando-sem-hud` (HUD_ON=0): "GRAVANDO 836 LOOP" aparece sozinho  OK
   - `F-tocando-sem-hud` e `G-sem-boxer`: "TOCANDO 155 LOOP" aparece        OK
   - `D/E` com HUD ligado: etiquetas (S STRAIGHT/G UPPER/E. HEADBUTT/CRAZY BUFFALO)
     + ST/CN continuam na tela durante gravar e tocar  OK (bug 2 sanado)
   - os 6 numeros ficaram colados nos nomes (0xB8/0x180)  OK
3. **Por que as fases B..G nao tinham golpe**: o TIMER do round expira em ~99 s de luta
   (frame ~6100 do tfight).  O script do POF congela `0xFF8DCE = 0x9928` (linhas 36-40) e
   reabastece vida em `0xFF8478/0xFF847A` (P1) e `0xFF8878/0xFF887A` (P2), valor 0x90
   (linhas 60-71).  Colocar isso na sonda mudou o comportamento.  Detalhe do POF:
   `0xFF860A/0xFF860B` e `0xFF8A0A/0xFF8A0B` = super meter; `0xFF8702/0xFF8B02 = 0x30`
   = super infinito; `0xFF82F2` = byte de glitch de dizzy (zerar junto).
4. **Layout real dos campos de stun do P2** (medido na sonda 19, cal.log, 115 golpes):
   - +0x5C (word em 0xFF88AA) = **contador/"link"**: salta para ~0x2D/0x30 (45/48) no
     golpe e decai ~1 por quadro (0x2D -> 0x07 em 34 quadros) => zero = janela fechada.
     O byte util e +0x5D (0xFF88AB) = byte BAIXO dessa word  (confere com o POF, que le
     word em 0xFF84AB e escala 0,001754 px por unidade).
   - +0x5E (word em 0xFF88AC) = **medidor de stun**: sobe 2..3 por HK (0x0F, 0x1A),
     o byte util e +0x5F (0xFF88AD)  (POF: byte 0xFF84AD, escala 3,38 px/unidade).
   - +0x5A fica 0x02 o tempo todo; dizzy em +0x123 (0xFF8971).
   - Escala escolhida: medidor cheio ~24 (STEP_M=3 x 8 segmentos, dizzy observado em
     ~24-28 no teste V19 com dizzy aos 7 golpes), link cheio 48 (STEP_L=6 x 8).
5. **Tiles**: `emit_char` faz `ori.w #0x8000,%d2`, e na pagina da fonte 0xBF e o glifo
   '?'.  Sem o 0x8000 (pagina 0) os codigos 0x1E/0x26/0x32/0x3D/0x72/0x75/0x76/0x79
   desenham GRAFICOS do cenario/personagem (medido: std 72..98, nada solido).
   O `cps2_tiles.npy` do v6_gfx_analysis NAO indexa igual ao codigo do objeto
   (so batem no 0xF270, que e o checker da caixa: 128 px pen0 + 128 transparentes).
   Conclusao: procurar solido e empirico.  Sonda 18 (mame_v20_tilescan.lua) escreveu no
   underlay e mediu no pixel; sonda atual = malha V20_STRIP (8x16, codes 0xF250..0xF28F
   nas paletas 0x000D e 0x1109) desenhada pelo proprio gh_v20_bars.
6. **Registros consumidos**: malha = 128; barras definitivas = 4*(2 rotulo + 8 seg) = 40;
   teto atual OBJ_END 0x701900 (179 registros desde OBJ_FIRST).  Com a malha, o HUD fica
   sem as barras (e e so diagnostico).
7. **MALHA DEFINITIVA (sonda 20, v20k)**: a malha solta no meio da tela media o
   cenario por baixo, entao os "solidos" eram falsos.  A varredura certa foi feita
   DENTRO da geometria das barras (V20_STRIP=1 -> cada uma das 4 barras vira 8
   candidatos, mesma rotina `.gh_v20_solid`, mesmo x/y, paleta alternada por linha),
   32 amostras por foto.  Resultado (v20k-A-vivo.png):
   - 0xF25C + attr 0x000D  -> 3 cores (255,170,34)/(255,204,17)/(255,238,170), media 168
   - 0xF25C + attr 0x1109  -> 256 px EXATOS de (17,17,17), desvio 0.0  (solido opaco)
   - os outros 15 codigos (0xF250/51/54/5D/60/61/68/6C/6D/79/8B/8C/8D/8E/8F) deram
     arte do cenario ou rampa (desvio 26..87).
   Ou seja: a barra usa UM tile so (0xF25C) e o atributo decide a cor.
8. **BUG DO CONTADOR DE SEGMENTOS** (descoberto na sonda 21): o laco tinha
   `addq #1,%d7 / cmpi #8,%d7 / bcs .counted` -> saia na primeira volta e so um
   quadrado acendia.  Corrigido para `cmpi #8,%d7 / bcs .take` (continua enquanto
   abaixo de 8).  Prova numerica com valores forcados (A-forcado, v20n):
   P1 ST 9/3 = 3 acesos, P1 CN 30/11 = 2, P2 ST 18/3 = 6, P2 CN 66/11 = 6 (medi 5
   porque o jogo ja tinha decomposto 3 unidades nos 3 quadros ate a foto).
9. Builds da rodada: 60981324 (strip 8x16 solto) -> 1D273DAF -> B52BE930 (tiles
   errados) -> AE8055F2 (cmp.b + sombra por estado) -> DBD528AD (strip na barra) ->
   26BA9CD8 (tiles definitivos, contador ainda errado) -> **FA899A33** (final:
   contador consertado).  ROM3 6E31903B e ROM4 F7CD4133 nao mudaram na V20.
10. MAME em background com `-seconds_to_run` alto as vezes nao cria o log da sonda
    (fica preso no boot).  Recomecar com `-verbose` e segundos_to_run menor resolveu
    todas as vezes; nunca deixar duas instancias concorrentes nos mesmos cfg.

## Bloco 11 - Tarja do banner: testada e REPROVADA (por que o texto sumia em D)

1. Com a tarja solida de 10 tiles (0xF25C + attr 0x1109) desenhada **antes** do texto,
   a foto da fase D (HUD ligado + GRAVANDO) saiu com a banda y=32..47, x=80..240 em
   `escuro=1.00 / claro=0.00`: tarja perfeita, texto invisivel.  Nas demais fases
   (C/E/F/G) saiu `0.91 / 0.09` = tarja + texto legivel.
2. Medicao quadro a quadro (rajada de 21 fotos em D, build 64D523B8, tag v20burst):
   **20 quadros com texto, 1 quadro sem**.  Nao e flicker de pagina nem falha de
   emissao: os contadores de diagnostico gravaram `in=10 out=35` em TODO quadro
   (0xFF301E/0xFF301F = `(%a1 - OBJ_FIRST) >> 3` na entrada/saida do banner), ou seja
   o banner escrevia os mesmos 25 registros inclusive no quadro "sem texto".
3. Interpretacao: a fila de objetos tem limite e o corte comeca pelo fim.  Os 10
   registros da tarja empurram as letras para tras; no quadro ocupado (sprites de
   golpe/impacto) o rabo da fila cai e sobra so a tarja.
4. Sem a tarja (0F3382D2 com contadores -> 21C96832 limpo): rajada de 21 quadros em D
   deu `diff_texto=652` em **todos**; 13 quadros em E deram 640 em todos (o unico 318
   era o cenario por baixo - texto inteiro, `claro=663` na mesma banda).
5. Decisao: banner em obj x=0x0090 / y=0x0030 (tela 80 / 32..40), **sem tarja**.  A
   faixa 32..47 fica livre do checker (48..76) e das barras (86..119), entao o aviso
   nunca pisa linha de carga.  `.gh_bn_tile` continua no modulo como reserva, sem
   chamada.

## Bloco 12 - Build final da V20

- ROM10 CRC32 **21C96832**, ROM3 **6E31903B**, ROM4 **F7CD4133** (ROM3/ROM4 iguais a V19).
- Payload ~17,6 KB em 0x380000; symbols: `m68k-linux-gnu-nm -n payload.elf`.
- RAM de diagnostico devolvida: 0xFF301E voltou a ser GH20_P2_PREV (a sonda tinha usado
  o par 0xFF301E/0xFF301F como contador de registros).

## Bloco 13 - Bateria de nao-regressao da V20

`tools/qa_v20_battery.sh` - rodar sempre daqui; resultado agregado em
`reversal_impl/qa/v20/shots/bateria.txt`.  Conteudo: HUD QA (7 cenarios + rajadas de
quadros em D/E), `reversal_impl/mame_v20_speed.lua` (VBlanks por decremento do relogio
do round 0xFF8DCE, referencia V19 = 22,6; fases vivo / gravando / tocando / parado com
o HUD BOXER ligado = pior caso), ghost rec/loop/cross e as sondas herdadas v18_cycle2,
v18_thrf, v18_nobox, v18_kick, v17_blk2, v17_def, v18i_flow2, v18g_forca, v14_menu.

## Bloco 14 - BLINK do banner (medido com a sonda reancorada mame_v20_hud2.lua)

A sonda antiga agendava foto em quadro ABSOLUTO e o HUD em quadro RELATIVO: as
fotos "C/D" foram tiradas com o HUD LIGADO nos dois casos.  `mame_v20_hud2.lua`
agenda tudo em `at(fight + off)` e loga o estado no mesmo callback da foto.
Build 21C96832, tag v22 (70 PNGs, 64 quadros de rajada):

| fase | estado real | claro>225 na banda do banner (y32..40, x80..240) |
|---|---|---|
| Ax (HUD ligado, sem ghost) | gh=0 hud=1 | 14 14 14 14 14 14 14 14 14 14 14 14  -> baseline |
| Cx (gravando, HUD desligado) | gh=1 hud=0 | 253 em TODOS os 12 quadros  -> **estavel** |
| Dx (gravando, HUD ligado) | gh=1 hud=1 | 263 263 **14** 263 263 263 263 263 264 **14** 264... -> **pisca a cada 7 quadros** |
| Ex (tocando, HUD ligado) | gh=2 hud=1 | 232 x7, **14**, 232 x6, **14**, 232 |

- Etiquetas (y48..76) nas rajadas D/E: diff maximo entre quadros vizinhos = **0 px**
  -> o pedido 2 (etiquetas nunca somem) esta OK; quem pisca e so o aviso.
- Pixels quase-brancos por banda, foto cheia: banner A/B=14, C=253, D=263, E=232;
  etiquetas A/B/D/E ~985-1108 e C=100 (com HUD desligado as etiquetas somem mesmo,
  entao o aviso e sozinho -> pedido 1 OK).
- Build de diagnostico 2919DC83/81E10451 (contadores 0xFF301F = entradas do banner,
  0xFF301E = saida "GH_STATE=0", 0xFF301B = chamadas de string): em Dx0..Dx15 o
  contador de entrada cresce **+1 por quadro** (74,75,...,89) e o da saida .off fica
  0 -> o banner E executado e escreve os registros em todo quadro, inclusive no
  quadro sem texto.  Low-water nativo (0xFF82BE/0xFF82C0) = 413..425, longe das
  nossas 621..800, entao o jogo nao esta invadindo a janela.
- Conclusao: os 16 registros do aviso, escritos no meio da passagem do HUD (slots
  631..646), sao destruidos por outro escritor ~1 vez a cada 7 quadros.  Correcao
  adotada: o banner passa a escrever num BLOCO RESERVADO no topo da janela
  (slots 160..175 = 0x701868/0x709868) e a chamada sai do meio das etiquetas para
  DEPOIS de `clear_overlay_tail`, assim nada mais mexe nesse pedaco.

### 14b. Correcao aplicada (build ROM10 CCEC037E)

- `tools/ghost_v18.inc`: novos `.equ GH_BN_BLOCK=0x00701830` / `GH_BN_BANK2=0x00709830`
  (20 registros = 160 bytes, slots 152..171 de 179).  Na entrada de
  `gh_v18_banner_v18`, depois do teste de GH_STATE, o cursor passa a ser o bloco
  reservado (`movea.l #GH_BN_BLOCK,%a1` + `%a3` no segundo banco).  No ramo
  `.gh_bn_off` (sem ghost) agora tem `movea.l #GH_BN_BLOCK,%a1; jsr clear_overlay_tail`
  para apagar o aviso quando a gravacao termina - sem isso o texto ficava na tela.
- Builder, patch 17: NAO injeta mais `jsr gh_v18_banner_v18` antes de
  `lea fast_hud_labels_v7` (continua removendo o pulo das etiquetas).
- Builder, patch 19 (NUMEROS_NEW): ordem final do pulo rapido do HUD ->
  etiquetas -> `jsr gh_v20_bars_v20` -> `bsr.w clear_overlay_tail` ->
  `jsr gh_v18_banner_v18` -> `rts`.  Assim o aviso e escrito DEPOIS de a varredura
  zerar a cauda (o cursor do HUD termina em 0x701730, abaixo do bloco) e nada mais
  encosta naqueles 20 registros no resto do quadro.
- CRC final: ROM10 CCEC037E, ROM3 6E31903B e ROM4 F7CD4133 inalteradas.

### 14c. Aviso operacional: `-video soft` + SDL_VIDEODRIVER=dummy travava antes do script

As duas primeiras tentativas da bateria v23 morreram sem criar `v23.log` (MAME a
100% de CPU, 226 linhas de saida paradas em "Configuration file not found"): com
`SDL_VIDEODRIVER=dummy` e `-video soft` a maquina nao concluia o start do screen e
o `-autoboot_script` nunca era executado.  Com `-video none` o boot e normal
(estado 0x0000 -> 0x0002 -> 0x0004 -> 0x0006 em ~3,4 k quadros, 940% de velocidade),
mas snapshot de tela precisa de video.  Rodada de fotos entao sob Xvfb:
`xvfb-run -a -s "-screen 0 1024x768x24" /usr/games/mame ... -video soft`.

## Bloco 15 - V23 no build final CCEC037E: blink sanado, barras conferidas

Sonda `mame_v20_hud2.lua` com `-video none` (88 PNGs, 106 linhas de log, tudo nas
fases A..G, `MAXIMOS v23 connects=0 golpes=65: p1l=79 p1m=12 p2l=66 p2m=18 sl=66 sm=21`).
Medida por `reversal_impl/analyze_v23.py` (claro>225 na banda y32..40, x80..240):

| rajada | quadro a quadro | resultado |
|---|---|---|
| Ax (sem ghost, HUD ligado) | 14 x12 | baseline sem aviso, estavel |
| Bx (STUN=NUNCA) | 14 x8 | idem |
| Cx (gravando, HUD **desligado**) | 253 x12 | **12/12 com texto** |
| Dx (gravando, HUD ligado) | 263 263 ... 264 x16 | **16/16 com texto** (antes 14 a cada 7) |
| Ex (tocando, HUD ligado) | 232 x16 | **16/16** |
| Fx (tocando, HUD desligado) | 232 x8 | **8/8** |
| Gx (tocando, sem Boxer) | 232 x8 | **8/8** |

Etiquetas (y48..76): A=1068/1069, B=D=E=929 (com HUD ligado) e C=F=G=57 (sem HUD,
so o aviso) - o texto do HUD continua inteiro com o ghost gravando/tocando.

Barras (`reversal_impl/measure_bars_v23.py`, 8 segmentos de 16 px, conta laranja da
paleta 0x000D e trilha da paleta 0x1109): no quadro B-nunca, com a sombra forcada em
sm=21 / sl=64, P2 acendeu **7/1/8 em ST** e **5/3/8 em CN** - exatamente 21/3=7 e
64/11=5, e a trilha fecha as 8 posicoes nos dois medidores.  Em A/C/D/E/F/G os
medidores estao zerados porque nada conectou (na V23 `bate()` so age ate t=2500 e
connects=0); os falsos 1..2 "segmentos" em F/G sao cores do cenario (trilha 0/8),
ja que com HUD desligado nenhuma barra e desenhada.

Provas visuais: `zoom-banner-v23.png` (A/C/D/E/F/G na faixa do aviso),
`zoom-barras-v23.png` (A/B/D na faixa das barras) e `sheet-v23.png` (grade A..G).

Slowdown no mesmo build (`mame_v20_speed2.lua`, tag v23spd): vivo 35,61; gravando
35,95 (1,010); tocando 35,91 (1,008); parado 35,56 (0,998) -> sem queda.

## Bloco 16 - v18i_flow2 rc=1: NAO e defeito da ROM (e da propria sonda)

Investigado no build CCEC037E.  Causas, uma por uma:
1. `tools/qa_v20_battery.sh` rodava flow2 sem `-nocoin_lockout`: a CPS-2 virtual
   tranca as fichas quando o credito enche, o espelho IN2 (0x804020) congelava em
   0xffff e a ROM parava de ver ficha alguma -> parecia "ghost morto depois de 2
   gravacoes".  Com `-nocoin_lockout` (adicionado em `run_v18i_flow2.sh`) a ROM fez
   **7 gravacoes e 19/20 tocadas** numa unica sessao, com paradas por ficha e
   sobrescrita - exatamente o fluxo que o usuario exigiu.  A ROM esta OK.
2. `analyze_v18i.py` descartava 100% do CSV: colunas `p1`/`p2` sao hex mas o parse
   so tratava `porta`/`in2w` como hex (ValueError silencioso no `except`), dai o
   "sem trilha".  Corrigido.
3. O critério de anti-rebote do analisador era da V18h (gap<12 = um toque so).  A
   V18i mudou a semantica por pedido do usuario ("PLIM-PLIM" rapido = grava; GH_DBNC
   = 3 frames, GH_WIN_COIN = 75, GH_MINREC = 45).  Agora: gap<3 deve ser UM toque
   (nao abre gravacao) e gap 4..12 deve ser DUPLO DE VERDADE (abre gravacao), com
   o novo checker `duplorapido`.
4. O roteiro dos passos 4b/5 estava mal sincronizado: a 1a ficha de um par caia
   sobre uma tocada em andamento, virava "parar" e limpava GH_CTIMER, entao a 2a
   ficha era lida como 1o toque - nada gravava.  Reescrito com janelas corretas
   (4b em b+4760/4768 com a maquina parada; 5 em b+5400 para, b+5430 arma, b+5460
   grava, b+5500 corta com 38 frames, b+5700 toca o anterior).
   (estado 1=gravando, 2=tocando, 0=parado; 0x01/0x02 no espelho de input = ficha solta/segura).: `DESFAZER ok:
   gravacao de 30 frames desfeita, voltou len=169 base=0 e tocou` -> a regra de
   desfazer da ROM funciona.  Falta só o 4b no novo agendamento.

### 16b) Bateria final no chip CCEC037E (26/11)

`tools/qa_v20_battery.sh` => `reversal_impl/qa/v20/shots/bateria.txt`, tudo rc=0,
com `-seconds_to_run` em 240 (tempo EMULADO: ~90 s de parede para os dois passos
de HUD/velocidade).  Sumario:

| passo | resultado |
|---|---|
| HUD 7 cenarios | Ax 12/12 (26 px), Bx 8/8 (39), Cx 12/12 (265), **Dx 16/16 (275-276)**, **Ex 16/16 (242)**, Fx 8/8 (242), Gx 8/8 (242); `ruinfotos=-` em todos; etiquetas 990..1007 px com HUD ligado, 245 px (so o medidor) com HUD desligado |
| slowdown | vivo 35,44 / gravando 36,36 (1,026) / tocando 36,27 (1,023) / parado 36,06 -> nenhum passo mais lento que o vivo |
| ghost rec / loop / cross | `gravacao_fiel=1.00 tocada_fiel=1.00`, wraps<=1, stall=0, stop=true, banner=1 |
| v18_cycle2 / thrf / kick / blk2 / def / forca / menu | rc=0; forca: `agarrao_sem_fraco=true comum_com_3=1`; menu OK |
| v18_nobox | `PASS ids=00/04 boxer_em_campo=false banner=1 len=478` (banner sem Boxer em campo) |
| v18i_flow2 | `gravacoes=7 tocadas=21 paradas_por_ficha=6 wraps=0 err=0`, `rebote=True duplorapido=True` |

Fluxo do ghost confirmado no chip final: 7 gravacoes sucessivas (regravar por cima
quantas vezes quiser), 6 paradas por ficha, 15 tocadas que terminam sozinhas no
modo sem loop, e no modo loop 9 voltas ao comeco do buffer sem travar.

### 16c) Estado do `desfazer=` no `flow2`

O `flow2` ainda imprime `desfazer=False`: os flancos que a sonda enxerga em
`in2w=0xbfff` (ficha **solta**) estao espacados de ~100 quadros, porque a sonda
libera a linha por muito tempo entre os toques e o `GH_WIN_COIN=75` expira no meio
- ou seja, o par vira dois toques simples (1o arma / 2o grava), o passo 4b continua
abrindo gravacao (`duplorapido=True`) mas o "fiapo" nunca e gravado.  A regrava de
DESFAZER (gravacao < GH_MINREC=45 descartada e o replay anterior mantido) ja foi
vista no chip final no run anterior do mesmo roteiro:
`DESFAZER ok: gravacao de 30 frames desfeita, voltou len=169 base=0 e tocou`.
E ajuste de roteiro de sonda, nao de ROM; as demais 8 sondas da bateria passaram.

### 17) Kit V20 entregue

`tools/pack_v20_kit.py` => `delivery/avalaunch_v11_reversal_pilot/
SSF2X_TREINO_V20_KIT_COMPLETO.zip` (108.206.599 bytes, md5
e05038120d713cdc0995d8a5e58aa3ab), MAME 0.264 beta, `paraEPROM/` com os tres
chips (ROM10 CCEC037E, ROM3 sfxjd.03c 6E31903B, ROM4 sfxjd.04a F7CD4133),
`roms/ssf2xjr1d.zip`, `MANIFESTO_V20.txt`, LEIA_ME com o bloco V20 (blink,
etiquetas, barras ST/CN, numeros colados nos nomes, medições 16/16 e 7/1/8 /
5/3/8, aviso de que a ROM3 tambem regrava) e sem cfg*/nvram* na arvore.

## Bloco 18 - V21: o que a ROM realmente tem para desenha fino (sondas 25/27)

Pedido do usuario desta rodada (verbatim resumido): "condensar o painel HUD do boxer
pra ocupar o lado do P1, parecido com o do POF, ai teremos espaco do lado do P2 para
as duas barras de stun"; "nao precisa do HUD pro personagem 2 e nem barra de stun para
o personagem 1"; "esses tiles provavelmente sao do lua e nao do jogo, use referencia do
jogo, pode ser parecido com a barra de life mas mais fino"; "muda a cor e deixe mais
fino"; e os textos pretos marcados em vermelho = os ROTULOS 'ST'/'CN' desenhados com a
paleta escura da caixa (0x1109 = 17,17,17) -> preto sobre preto.

Medidas por DIFERENCA de pixels (mesma regiao, mesmo fundo; sonda
`reversal_impl/mame_v21_probe27.lua`, fotos `reversal_impl/qa/v21/p27b-*.png`; a faixa
de teste foi obj y=0x4C -> screen 60..76, obj x=104 -> screen 40, passo 16):
* Tile 0xF270 (o mesmo do fundo do painel): banda de 8 linhas x 16 colunas = 128 px
  opacos; cor conforme a paleta do attr:
  00->(255,34,68)  01->(187,34,85)  02->(0,0,0)  03->(68,68,187)  04->(34,34,136)
  05->(0,0,102)    06->(0,0,0)      07->(85,136,204) 08->(85,136,204) 09->(17,17,17)
  0A->(119,51,17)  0B/0E/0F->preto  0C/0D->NAO DESENHA (pen0 transparente)
  1109/0109/1009->nao desenha      110D->(17,17,17)
* Tile 0xF25C (quadrado cheio 16x16): attr 0007/0008 -> (238,170,51); attr 000D e 110D
  -> (255,204,34) AMARELO; attr 000A/000F -> (238,153,0); 000C -> (102,204,255);
  000E -> (153,238,255); 0009 -> (17,17,17).  Ou seja: amarelo vivo existe, mas no
  quadrado de 16 px -> nao serve para barra fina.
* Glifos de traco da pagina da fonte: 0x802D ('-') e 0x805F ('_') com attr 0009
  desenhem 8x2 px (y 2..3 / y 0..1) = traco FINO; com as outras paletas o pen0 e
  opaco e o tile inteiro pinta -> vira quadrado colorido (nao serve).
Conclusao de projeto: barra = tile 0xF270 com paleta 09 como trilho (8 px de altura,
mextuo do painel) e paleta 00 (vermelho) ou 07 (azul claro) como enchimento, passo 16,
sem sobrepor trilho eenchimento (desenha trilho so nas posicoes livres).  Espessura 8 px
= metade da barra de vida, sem tarja preta de 16 px.
Enderecos do build CCEC037E (nm payload.elf): fast_hud_underlay_v7=0x381c8a (10
registros), fast_hud_labels_v7=0x381cda (53 registros), gh_v20_bars_v20=0x38436c,
gh_v20_decay_v20=0x3842a8, gh_v18_banner_v18=0x38414c, clear_overlay_tail=0x3804f0.
PEGADINHAS: ports do MAME CPS-2 aqui = manche em ':IN0' ('P1 Right' etc.) e botoes em
':IN1' ('P1 Button 6'); sondas que pokam a tabela de underlay precisam do endereco novo
a cada rebuild (0x381ca0 era de um build antigo e por isso a sonda 25 nao pintou nada).
Campos lidos pelo modulo V20: stun vivo P1 0xFF84AD (medidor) / 0xFF84AB (janela),
P2 0xFF88AD / 0xFF88AB; estado do objeto P2 0xFF8851 (0x0E/0x14 = apanhando).

## Bloco 19 - V21: maquina de stun decifrada no chip e HUD novo validado

Desmontagem (bytes lidos do proprio CPU space pela sonda `mame_v21_dump35.lua`,
arquivo `reversal_impl/qa/v21/p35.bin`, 4 MB; capstone CS_ARCH_M68K):
  0x007F06E  <- hook do gate (training_stun_gate em 0x380BB2), %a6 = vitima
  0x007F076  move.w $5e(a6),-$5716(a5)   (copia global do medidor)
  0x007F1B6  move.w $5c(a6),d0 / add.w $2(a0),d0 / move.w d0,$5c(a6)   janela
  0x007F1EE  add.w d0,$5e(a6)            medidor
  0x007F1F2  lea $7f1c6(pc),a0 / move.b $2b1(a6),d0 / move.w (a0,d0.w),d0
  0x007F200  move.w $5e(a6),d1 / cmp.w d0,d1 / bcs continua
  0x007F20A  addq.b #2,$2b1(a6) / andi.b #$1e,$2b1(a6) / addq.b #1,$256(a6)
  0x007F218  move.b #1,$123(a6)  <- LIGA DIZZY / 21E/222 clr $5e,$5c
  0x0077EDC  subq.w #1,$5c(a6) ... clr.w $5e(a6)  <- janela expira e zera medidor
Tabela de limites em 0x007F1C6 = {30,34,35,35,...} (16 words)  =>  o "34" da
referencia do POF E da ROM: 34 e o limite do segundo dizzy (30 no primeiro).
Base real do objeto do P2 = 0xFF884E (o gate compara %a6 com 0xffff884e), entao
+0x5C = 0xFF88AA (janela, word), +0x5E = 0xFF88AC (medidor, word), +0x2B1 =
0xFF8AFF (indice do limite), +0x123 = 0xFF8871 (flag do dizzy).
Medidas em luta real (sonda 33, Boxer x Boxer, 66 socos): medidor pico 29,
janela pico 116.  Injetar 250 no medidor NAO liga dizzy (sonda 30) porque o
jogo regrava o campo; o limiar e sempre a tabela acima.

HUD V21 (modulo `tools/v21_hud_stun.inc`, build ROM10 CRC32 4639A315):
* Painel condensado no lado do P1: patch 23 do builder move TUDO da coluna B
  (obj x >= 0x100) em -0x48 px => etiquetas em screen 136..231 e numeros em
  screen 248..263.  Faixa livre para as barras: screen 264..383.
* Barras: tile 0xF270 (o mesmo da caixa do painel; banda translucida de 16x8,
  ou seja, 8 px de altura e nao 16), 12 pastilhas com PASSO DE 8 px, trilha com
  attr 0x1109 (a cor do proprio painel) e enchimento attr 0x0000 = (255,34,68)
  no medidor e attr 0x0007 = (85,136,204) na janela.  Nada de tile 0xF25C.
* Linhas: medidor em screen 48, janela em screen 60, numeros em screen 72
  ("medidor/limite" e o valor da janela), tudo do lado do P2 (boneco) e nada
  para o P1 alem do painel de cargas.
* Numeros: paleta da fonte preservada na pilha (o laco das barras troca %a4;
  sem isso o texto sai preto sobre preto de novo - corrigido e validado).
* Fotos: reversal_impl/qa/v21/p37-p01..p04.png (0/0, 8/40, 17/80, 34/120) e
  p36*.png.  Sondas: mame_v21_stun28..31, ram32, stun33, dump34/35, hud36,
  shots37.

## Bloco 20 - V21: o RESET da placa era pilha estourada no meu codigo (causa real)

`gh_v21_bars_v21` empurrava a paleta com `move.w %a4,-(%sp)` (2 bytes), o caminho
normal devolvia com `move.w (%sp)+,%a4` E AINDA caia em `.gh_v21_out_pop`,
que faz `addq.l #2,%sp` de novo: **dois pops para um push**.  O `rts` voltava 2
bytes adiantado em cima do `jsr` do HUD, ejecutava lixo, e era isso o
"abriu, travou e voltou no inicio" na placa (e as telas-pretas das sondas
37/38/39 no emulador - eu culpei o modo NUNCA, estava errado).
Correcao: o caminho normal agora faz PEEK (`move.w (%sp),%a4`) e so a saida
desempatilha.  Build com a correcao: ROM10 CRC32 **40602D0A**.

Tambem medido: a "tarja" atras das etiquetas do painel EXISTE e e pintada
(tiles 0xF270 com attr 0x1109 na tabela fast_hud_underlay_v7), entao o que eu
tinha concluido na sonda 27 ("0x1109 nao pinta nada") estava errado: a trilha
0x0009 pinta (17,17,17) e a 0x1109 tambem; as duas servem.
Cor do texto do HUD: as etiquetas e os numeros saem NA PALETA DOURADA
(attr 0x0000 = a mesma do nome "M.Bison"), porque %a4 no caminho do HUD vem de
FONT_DRAW_WORD e a alocacao de paleta livre nao acha slot em luta -> fica 0.
Pedido do usuario: voltar para BRANCO (varrer attr 0x0001..0x0007/0x0009/0x000D
e medir qual imprime branco de verdade).
Preenchimento da barra: 0xF270 e banda com dithering (semi-transparente); o
usuario quer SOLIDO -> varrer tiles candidates (0xF25C solido 16x16, e os
vizinhos 0xF240..0xF280) procurando banda solida de 8 px, patchando o
imediato `move.w #0xf270,%d2` (bytes 32 7C F2 70) no payload em execucao.

## Bloco 21 - V22 fechada: branco = linha 8, barra = tile 0xF264, soak 2500q sem reset

Sonda 49 (varredura no chip, 18 linhas de paleta + 18 tiles da mesma folha de UI):
  linha 0 (a da V21, = dourado do nome) 412 px brancos na faixa do painel
  linha 0x0008 ......................... 1211 px, cor dominante (255,255,255)
  tile 0xF270 (banda com dithering) ..... 485 de 1152 px pintados na area da barra
  tile 0xF264 (banda solida) ............ 961 de 1152 px
Build final: ROM10 CRC32 B54B8E57, ROM3 CRC32 CBD630E9 (hook 0x782A0 -> 0x382794),
ROM4 original F7CD4133.  Payload 17698 bytes (eram 17694).
Sonda 50 (mesma copia): 3 fotos em luta, estado 0x0A do frame 3457 ao 5200, sem reset.
Sonda 52 (soak com inputs reais, sem poke de HUD): 2500 quadros em luta, estado 0x0A
em todos os pulsos, zero LUA ERROR, zero saida de luta.  Campo medidor lido do
objeto do boneco (0xFF88AD) e da janela (0xFF88AB), como no modo normal.
Cores medidas do painel desta copia: trilha (17,17,17), medidor cheio (255,255,255),
cronometro cheio (204,204,204), texto (255,255,255), tarja atras do texto (17,17,17).

## Bloco 22 - V22 entregue e rodando na placa; dois defeitos visuais restantes

V22 (ROM10 8958B664 / ROM3 CBD630E9 / ROM4 F7CD4133) subiu e funcionou: "ta
funcionando perfeitamente".  Sobra dois pontos que o usuario marcou:
  (1) texto com "tom de vermelho": a TARJA atras das etiquetas e 0xF270 com
      attr 0x1109 e xadrez (metade dos pixels = palco quente aparecendo).
      Medido na sonda 55: na caixa das etiquetas ha ~2129 px avermelhados e so
      ~915 brancos em qualquer linha de paleta escolhida (8, 6, A) -> o problema
      NAO e a linha da fonte, e a transparencia do fundo.
  (2) barra cheia parece fileira de "1": o tile de preenchimento 0xF264 e
      listrado na horizontal (275 de 704 px = 39%), igual ao 0xF270 (485/1152).
Paleta CPS-B lida direto em 0x900000 (sonda 54, palavra = 0x?BGR, 4 bits/cor):
  linha 0x002  = TODAS as canetas (0,0,0)          -> fundo preto opaco possivel
  linha 0x009  = TODAS as canetas (17,17,17)       -> fundo cinza chumbo opaco
  linha 0x008  = caneta 7 (255,255,255) + caneta 6 (0,34,85)  -> texto branco
  linha 0x000  = caneta 1 e 14 (255,255,255), caneta 15 (0,0,0)
  linhas 0x020/0x021 tem caneta 15 = (255,0,0) (vermelho puro)
Enderecos uteis no payload (build V22): tabela fast_hud_underlay_v7 em 0x381C8A
(registros de 8 bytes: +4 tile, +6 attr), fast_hud_labels_v7 em 0x381CDA,
move.w #$f264,%d2 (tile cheio) em 0x38446A, move.w #$f270,%d2 (tile vazio),
movea.w #$0008,%a4 (cor do texto) em 0x38189E.
Sonda 59 varre 18 candidatos de tile trocando tabela + os dois imediatos de uma
vez e mede a fracao de UMA cor so na tarja e na banda cheia.
FLUXO NOVO pedido pelo usuario: nao reempacotar o kit de 100 MB; entregar so os
chips + ssf2xjr1d.zip (~16 MB) e dizer onde copiar na pasta do kit.

## Bloco 23 - build V23 feito e medido; dois ajustes restantes

Mudancas aplicadas no builder (patches v23-tabela-sob-42, v23-grava-paleta,
v23-equ-branco-proprio) e no tools/v21_hud_stun.inc (V21_TILE/V21_TILE_OFF =
0xF244, V21_ATTR_OFF=0x0002, V21_ATTR_M=0x0081, V21_ATTR_L=0x0082, V21_Y_M=0x3C,
V21_Y_L=0x4C, V21_Y_T=0x5C + rotina gh_v23_pal que regrava as linhas 0x080/81/82).
CRC novos: ROM10 06EF3502, ROM3 CE939318, ROM4 F7CD4133 (inalterado).
Sonda 65 (soak 1400 quadros): resets=0, estado 0x0A ok -> sem regressao de reset.
Medidas do build V23 (p65-p2.png): painel linha1/2 = 50% (17,17,17) e 30% cores
quentes; texto saiu AZUL; banda do medidor 24% (0,136,255). Diagnostico:
 - o attr 0x1109 tem o BIT 12 ligadu = TRANSLUCENCIA CPS-2 (a mesma sombra do
   super); por isso o azulejo solido vira "florzinha" (metade palco) e a sonda 63
   medida com 0x9109 (bit 15, sem bit 12) saiu 100% solido.
 - a linha 0x080 escrita pelo payload nao mudou o texto: precisa confirmar se o
   endereco/linha esta certo (sonda 66 pokeia a paleta em Lua e compara).
Sonda 66: grade opaco (0x8109) x translucido (0x1109) + poke Lua das 3 linhas +
dump dos valores da paleta antes/depois e 40 quadros depois.

## Bloco 24 - sondas 63..67: azulejo realmente solido e o problema da escrita de paleta

Medicoes em foto (grade 16x16 no chao da tela, x=40/76/112/148/184, y=176/200):
 - attr 0x1109 (bit 12 LIGADO) + tile 0xF130 = 100% uma cor (17,17,17)  -> SOLIDO
 - attr 0x1109 + tile 0xF3CC = 100% -> SOLIDO
 - attr 0x1109 + tile 0xF244 = 32% -> NAO solido (a V23 usou 0xF244 e por isso o
   painel saiu "florzinha"; a sonda 63 tinha medido 0xF244 com attr 0x9109)
 - attr 0x8109 (bit 12 desligado, bit 15 ligado) = nada pinta (so palco) -> o
   bit 12 do attr e obrigatorio para o objeto aparecer nesta placa
 - linhas de paleta lidas em luta: 0x002 = tudo (0,0,0); 0x009 = tudo (17,17,17);
   0x109 = tudo (0,0,0)  -> painel preto opaco = tile solido + linha 0x109 OK
 - linhas 0x080/0x081/0x082 NAO estao livres: valem 0xF000 = azul (ceu do palco).
   A V23 escolheu essas tres linhas para escrever branco/amarelo/ciano e o texto
   ficou AZUL (a rotina rodou, mas o jogo reescreve o ceu na mesma linha).
 - IMPORTANTE: no MAME Lua, poke16 via write_direct_u16 em 0x900000 muda a copia
   interna mas NAO muda o video (passa direto pelo handler da paleta); o teste
   p66-c ficou identico ao p66-a.  Usar prog:write_u16 (sem _direct) para provar.
 - glifo da fonte (0x8041/0x8054) em linha preta: ~23% de pixels de tinta; em
   linha 8 o contorno = pen7 (255,255,255) e o miolo = canetas quentes (pen15
   (170,0,0)) -> por isso o texto "com tom de vermelho" da V22.
Proximos passos: (1) trocar tile do painel/barras para 0xF130; (2) escolher linhas
de paleta que o jogo NAO usa (provar escrita com write_u16 e medir 40 quadros
depois) OU usar linha existente onde pen7 e pen15 sejam ambas claras; (3) rebuild.
Build atual (V23): ROM10 06EF3502, ROM3 CE939318, ROM4 F7CD4133; soak 1400 quadros
sem reset (sonda 65) - tabela underlay com 42 registros comeca em 0x381E12.

## Bloco 25 - decisao do usuario (item 2) + correcao do metodo de medida

USUARIO: parar a caada a paleta. Entregar V22 + UM ajuste cirurgico: trocar
apenas o azulejo de recheio da barra pelo AZULEJO DA PROPRIA BARRA DE VIDA (HP)
do personagem.  Sem rotina de paleta, sem mexer no texto, sem mexer no painel.

Correcoes de metodo descobertas nesta rodada (evitar repetir erros):
 - attr com BIT 12 LIGADO = TRANSLUCENCIA: o tile bate com o palco, entao nunca
   sai a cor pura da linha.  As medicoes "0xF130/0xF3CC = 100% solido" (sonda 66)
   e "0% magenta" (sondas 73/74) foram contaminadas por isso.  Medida correta:
   attr SEM bit 12 (0x00XX) + linha pintada de magenta + contar magenta EXATO.
 - LINHAS >= 0x100 NO ATTR EMBOLAM A FONTE: com HUD_WHITE_ATTR=0x01A0 as letras
   viraram lixo ("WUBAMUMS"); com 0x00A2 (mesma cor, bit 8 limpo) o texto voltou
   a escrever certo.  Ou seja: bit 8 do attr NAO e bit de linha para a fonte.
   => para o texto, usar sempre linha <= 0x0FF.
 - linhas 0x0A0..0x0BF: pintadas de magenta nao aparecem em NENHUM pixel do video
   (sonda 73, magenta total = 0) e o jogo nao as reescreve (sonda 69) -> livres.
 - lista de objetos: o banco em 0x701368 NAO e legivel (write-only; le 0).  O
   espelho 0x709368 da a nossa overlay.  Para ver os objetos NATIVOS (barra de
   vida) varrer os dois bancos em varios quadros seguidos (o jogo troca o banco a
   cada IRQ) - sonda 76.
 - build atual (NAO entregavel): V24 ROM10 7557002A / ROM3 CE939318 / ROM4
   F7CD4133 (texto esgarado por causa do bit 8 + painel nao solido).
 - estado V22 (a entregar): builder com patches 25/26/27 DESATIVADOS e
   tools/v21_hud_stun.inc com os valores da V22 + jsr gh_v23_pal removido de
   gh_v20_decay_v20.  Tile do recheio entao = o tile da barra de HP.
## Bloco 25b - FORMATO REAL do registro CPS-2 (codigo-fonte do MAME) e o azulejo da barra de vida

Fontes (MAME master, 27/11/2026):
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps2.cpp  (840-1000: find_last_sprite, cps2_render_sprites)
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps1.cpp  (3837-3885: cps1_layout8x8/8x8_2/16x16/32x32 + GFXDECODE gfx_cps1, usado pelo cps2)
  https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps1_v.cpp (2760)

Registro (8 bytes = 4 words), de cps2_render_sprites:
  x      = word0 & 0x1FF ; prioridade = (word0 >> 13) & 7   -> tela = x - 64
  y      = word1 & 0x1FF                                    -> tela = y - 16
  code   = word2 + ((word1 & 0x6000) << 3)   (bits 13/14 do y extendem o code)
  colour = word3: col = colour & 0x1F (base de caneta), flipx=bit5, flipy=bit6,
          bit7=offset-fix, nx = ((colour>>8)&0xF)+1, ny = ((colour>>12)&0xF)+1
Consequencias (corrigem conclusoes anteriores):
  - bit 12 do attr NAO e translucencia: e ny=2 (bloco de 2 linhas: code e
    code+0x10).  Bit 8 e nx=2 (code e code+1 lado a lado).
  - foi isso que ESBAGOU a fonte com HUD_WHITE_ATTR=0x01A0 (desenhava o glifo
    vizinho ao lado).  Com bit 8 limpo as letras voltaram certas.
  - 0x1109 da V22 = bloco 2x2 (32x32 px) com base de caneta 9; as 10 pastilhas
    do painel sao blocos 2x2 em pitch de 32 px.
  - a cor vem de (colour & 0x1F) + pen do azulejo: 32 bases de caneta.  O que
    chamavamos de "linha 0x0A1" virava base 1 - por isso pintar 0x0A0..0x0BF nao
    mudou nada na tela (sonda 73).
  - bancos de objetos: 0x700000 (A, write-only no MAME) e 0x708000 (B, legivel);
    a tabela inteira e copiada 1x por quadro para m_cps2_buffered_obj.  A overlay
    do payload comeca no offset 0x1368 de cada banco (0x701368 / 0x709368).
  - escrever registros direto na RAM de objetos pelo Lua NAO aparece na tela: o
    jogo reescreve a tabela durante o quadro (sonda 78, faixas invisiveis).  Para
    testar azulejo: patchar o IMEDIATO do payload (sonda 79) ou reconstruir a ROM.
  - -dump_gfx nao existe no MAME 0.264, mas tools/decode_cps2_sprite_tiles.py +
    decode_scroll1_tiles.py decodificam o atlas a partir do proprio ZIP com o
    layout confirmado igual ao do MAME (planes 24/16/8/0, x = 0..7 e 32..39,
    y de 64 em 64 bits, incremento 128 bytes/tile; interleave ROM_LOAD64_WORD de
    sfx.13m/15m/17m/19m em bases 0/2/4/6 com passo 8, etc).

AZULEJO DA BARRA DE VIDA (sondas 76/77, tabela viva em luta com HP cheia):
  P1: 9 registros sy=20, sx=32..160 em pitch de 16, code=0xE7A4 col=12 (attr
      0x000C); extremidades code=0xE7EF em sx=16 e 352.  P2 espelhado 208..336.
  Faixa medida na foto: tela x 32..175 (144 px), y 22..28, retangulo 100% solido
  (255,255,0) com (170,170,0) na linha de cima, dentro da moldura cinza.
  => 0xE7A4 e o azulejo solido pedido pelo usuario ("o azulejo e o mesmo da barra
     de energia").  0xF264 (V22) e o glifo listrado que parecia fileira de "1".

SONDA 79 (patch do imediato em 0x38447A: move.w #$f264,%d2 -> #$e7a4) provou
dentro da barra real: recheio vira barra SOLIDA, sem furo nem xadrez, com attr
0x0000 (laranja/degradê, como o medidor nativo) e com attr 0x0007 (ambar claro).

SONDA 80 (build V25, tabela viva) - identica a da V22 (sonda 78) exceto o tile:
  painel     10x 0xF270/0x1109                        (igual V22)
  medidor     9x 0xE7A4/0x0000 + 3x 0xF270/0x0009     (V22: 9x 0xF264/0x0000)
  cronometro  5x 0xE7A4/0x0007 + 7x 0xF270/0x0009     (V22: 8+4, poke diferente)
  texto       fonte 0x80xx/attr 0x0008                (igual V22, intocado)
  foto: medidor (255,136,17)/(255,170,51); cronometro (255,170,51)/(238,204,102);
        trilha (17,17,17).

BUILD V25 (entregavel):
  builder com V25_MODO_CIRURGICO=True -> patches v23-tabela-sob-42,
  v23-grava-paleta e v23-equ-branco-proprio DESATIVADOS (dentro de `if not ...`).
  .inc sem o `jsr gh_v23_pal` no gh_v20_decay_v20 (rotina fica no arquivo, morte).
  Constantes voltaram aos valores medidos na V22: ATTR_OFF 0x0009, ATTR_M 0x0000,
  ATTR_L 0x0007, X 0x0148, Y_M 0x0040, Y_L 0x004C, Y_T 0x0058, SEG 12,
  TXT_WIN 0x0178, TILE_OFF 0xF270; V21_TILE = 0xE7A4 (unico cambio funcional).
  CRCs: ROM10 DA27F452 (payload 18024 B), ROM3 CBD630E9 = IGUAL AO DA V22 (hook
  0x782A0 -> 0x382794), ROM4 F7CD4133 (original).  romset 11.765.777 B.
  Kit V22 preservado em windows_v22_build/ (ROM10 8958B664 / ROM3 CBD630E9 /
  ROM4 F7CD4133): referencia de todas as mediacoes acima.
  INFRA: com o ZIP da V22/V25 na arvore, o MAME sobe TELA PRETA se o Lua nao
  recarregar o chip em 0x380000 (sonda 78 sem poke nunca entrou em luta; com o
  poke, normal).  Toda sonda desta sessao recarrega o chip.
  Lua dos botões: o campo de chute forte em :IN0 nao e 'P1 Button 5' (nil na
  sonda 80); enumerar manager.machine.ioport.ports[':IN0'].fields antes de usar.

## Bloco 26 - V25 ENTREGUE: so mudou o azulejo de recheio (0xE7A4, o da barra de vida)

DECISAO DO USUARIO ("item 2" + "o azulejo e o mesmo da barra de energia (vida ou HP)
do personagem"): manter a V22 exatamente como estava e trocar SOMENTE o tile de
recheio das duas barras de stun. As linhas V23/V24 (paleta fabricada, painel solido,
texto branco) foram REVOGADAS e ficaram mortas no codigo.

BUILD (tools/build_training_avalaunch_v11_catalog.py):
  - V25_MODO_CIRURGICO = True guarda os patches 25/26/27 (tabela sob 42 registros,
    gravacao de paleta, .equ HUD_WHITE_ATTR 0x01a0): nada deles entra no chip.
  - tools/v21_hud_stun.inc: `jsr gh_v23_pal` removido de gh_v20_decay_v20 (a rotina
    continua no arquivo, nunca chamada = nenhuma rotina nova rodando por quadro).
  - constantes do .inc voltaram aos valores medidos na tabela viva da V22 (sonda 78):
    V21_TILE 0xe7a4 (UNICO cambio funcional), V21_TILE_OFF 0xf270, V21_ATTR_OFF 0x0009,
    V21_ATTR_M 0x0000, V21_ATTR_L 0x0007, V21_X 0x0148, V21_Y_M 0x0040, V21_Y_L 0x004C,
    V21_Y_T 0x0058, SEG 12, TXT_WIN 0x0178.
  - rebuild deterministico confirmado: rodar o builder de novo deu os mesmos CRCs.
  - rotulos atualizados no builder: manifesto['version'] = V25_BARRA_COM_TILE_DA_VIDA,
    novidades[0] descreve a V25, e o LEIA_ME comeca com o bloco V25 (com @CRC10@).

VALIDACAO (MAME 0.264, romset DA27F452/CBD630E9/F7CD4133):
  - sonda 80 (mame_v26_val80.lua; p80.log, p80-painel.png, p80-painel-zoom.png):
    tabela viva da V25 = 9x E7A4/0000 (medidor, sy 48) + 5x E7A4/0007 (cronometro,
    sy 60) + trilha F270/0009 + painel 10x F270/1109 + texto fonte 8xxx/0008.
    Identica a da V22 (sonda 78) exceto o code do recheio; barra SOLIDA na foto.
  - sonda 81 (mame_v26_soak81.lua; p81.log): soak de 1500 quadros de botao,
    FORA-DO-ESTADO=0 (nenhum reset). Descoberta: em :IN0 os unicos campos de P1 sao
    'P1 Button 1/2/3' + direcionais - 'P1 Button 5' NAO existe (a sonda 80 quebrava
    em 'attempt to index a nil value (upvalue btn5)' por causa disso).
  - sonda 82 (mame_v26_soak82.lua; p82.log, p82-fim.png): soak aproximando o P1 e
    batendo de verdade -> medidor (0xFF88AD) chegou a 15, janela (0xFF88AB) maxima
    103 frames e decaiu a zero sozinha, resets=0. A maquina de stun continua viva na
    V25. Detalhe: o contador lido em 0xFF301F ficou 0 nesse roteiro - nao e contador
    de hits como foi lido; a prova de hit e o proprio medidor.
  - tools/check_avalaunch_v8_pixels.py no .s gerado: V8_RENDERED_PIXEL_PROOF_PASS
    (hud60=1 menu60=1 white=1 black_outline=1 green_selection=1 grey_dither=1).
  - prova visual antes/depois: qa/v21/EVIDENCIA_V25_BARRA_ANTES_DEPOIS.png (em cima
    os glifos 0xF264 da V22, embaixo a barra solida fotografada do build V25).

O QUE MUDA PARA O USUARIO:
  - placa: regrava-se SOMENTE a EPROM 10 (ssf2xjdi_training.10, CRC32 DA27F452).
    ROM3 segue CBD630E9 (byte a byte a mesma da V22 - hook 0x782A0 -> 0x382794) e a
    ROM4 segue F7CD4133 (arquivo original do dump, nunca alterado).
  - kit Windows: trocar <kit>\roms\ssf2xjr1d.zip (mesmas 24 entradas do zip do kit,
    so que comprimido - 11,7 MB em vez de 25,4 MB) e <kit>\paraEPROM\ssf2xjdi_training.10.
  - se ele quiser o amarelo EXATO da barra de vida em vez do âmbar herdado da V22,
    a alavanca e uma linha: V21_ATTR_M/V21_ATTR_L = 0x000C (base de caneta 12, a
    mesma da barra de HP). Nao fizemos porque o pedido foi o azulejo, nao a cor.
  - romset identico instalado em qa_v20_tree/roms (usado nas sondas 80/81/82) e em
    delivery/avalaunch_v11_reversal_pilot/romset. O kit da V22 continua preservado
    intocado em windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO (ROM10 8958B664).

BACKLOG ANOTADO (nao implementar sem pedido): mais variedade de reversao por
personagem; texto 100% branco; painel solido sem emendas; itens do script POF ainda
faltantes; reler o offset do contador de hits da sombra se quisermos us-lo como prova.

## Bloco 27 - V26: texto do HUD e do GRAVANDO/TOCANDO na MESMA cor do menu

PEDIDO (verbatim): "quero que o texto do HUD e o tocando/gravando fique igual do
menu de treino (quando apertamos o start) faco dessa cor para eu verificar se fica
mais legivel faca isso e me devolva as roms com essa alteracao".

CAUSA MEDIDA (sonda 83, mame_v26_txt83.lua, qa/v21/p83.log): o MENU de treino desenha
na linha BRANCA emprestada da paleta (FONT_WHITE_SLOT lido = 26; canetas 8..14 =
branco puro, caneta 7 = preto do contorno) e na verde (28) para a selecao; attrs na
tabela viva = 0x001A (36 registros) e 0x001C (16). O HUD estava forcado pelo NOSSO
patch V22 ('v22-cor-branca-no-painel', HUD_WHITE_ATTR=0x0008) na linha 8 do set de UI
do jogo, que e justamente a linha avermelhada (p3 255,68,102; p14 255,102,204) - o
"tom de vermelho" que o usuario viu. O comentario do .equ estava errado: a sonda 49
mediu a linha 8 com uma extracao de RGB defeituosa (b=g=v%32*17 e r=v//1024%16*17,
desalinhados); com a conta certa a linha 8 nao e branca.

CORRECAO (patch renomeado para 'v26-cor-do-menu-no-hud'): os 4 bytes do
`movea.w #HUD_WHITE_ATTR,%a4` viram `nop`+`nop`, entao %a4 continua o valor que
training_prepare_font_v7 devolveu (FONT_DRAW_WORD = linha branca viva do menu).
Tamanho do payload identico (18024 B) => hook em 0x382794 nao muda => ROM3 continua
CBD630E9 (byte a byte a da V22). Cobre etiquetas, os 6 numeros, o "medidor/limite"
das barras e o banner, porque todos escrevem via emit_char (`move.w %a4,6(%a1)`), e
as rotinas do ghost salvam/restauram %a4 (movem %a0/%a2-%a6). O .equ HUD_WHITE_ATTR
ficou no arquivo como historico, nao lido por nada. OBS: o patch 26 (desativado)
procurava a string antiga; se o V25_MODO_CIRURGICO for ligado um dia, refazer tambem.

MEDIADO NA V26 (sondas 84/85, qa/v21/p84.log e p85.log):
  HUD     : 64 registros de fonte, attr 0x001A (antes: 64 x 0x0008)
  MENU    : 0x001A x36 + 0x001C x16 (inalterado) | DRAW_WORD=001A, WHITE act=1 slot=26
  GRAVANDO: GH_STATE=1 GH_LEN=91, 14 glifos "GRAVANDO nns LOOP", attr 0x001A x14
  baseline: sem ghost, bloco 0x701830 limpo (0 glifos) => sem fantasma de texto
  fotos: p84-hud.png, p84-menu.png, p85-gravando.png e
         EVIDENCIA_V26_COR_TEXTO_ANTES_DEPOIS.png (antes avermelhado / agora branco)
  soak de golpes com o chip da V26 (p82.log relido): medidor ate 15, janela max 103,
  decaiu a zero, FORA-DO-ESTADO=0 (0 resets). Validator de pixels no .s:
  V8_RENDERED_PIXEL_PROOF_PASS (hud60/menu60/white/black_outline/green_selection/grey_dither).
  check_branch_targets.py NAO roda neste ambiente (capstone levanta
  CsError Details are unavailable em insn.operands) - ferramenta quebrada, nao o build.

CRCs entregues: ROM10 A21F35CE (18024 B de payload), ROM3 CBD630E9 (= V22/V25),
ROM4 F7CD4133 (original). Rotulos: manifesto['version'] =
V26_TEXTO_DO_HUD_IGUAL_AO_MENU e LEIA_ME comecando no bloco V26.

## Bloco 28 - V27: enquadramento pedido com marcacoes no print

PEDIDO (verbatim, 27/11): "aumentar o fundo da area quadriculada para o tamanho onde
marquei em vermelho, ou seja, deixa uma borda maior; tambem gostaria de deslocar todo
o texto mais para a direita deixando o inicio dele onde esta a linha vertical verde;
nao corte a area quadriculada de fundo, deixe do mesmo tamanho nas laterais e aumente
conforme solicitei onde estao em vermelho; meu objetivo e melhorar o enquadramento".

COMO A IMAGEM MARCADA FOI CONVERTIDA (929x338 = tela 384 recortada, sem borda):
  escala x = 929/384 = 2,419 (conferido: barra de vida P1 comeca em screen 32 -> img 77,
  e o amarelo medido comeca em img 76..77 OK); escala y = 3,12, calibrada pelo painel
  (quadriculado img 105..202 = screen 48..79) e batendo com a barra amarela (19 img px
  para 7 px de tela).  Resultado das marcas:
    faixa vermelha de cima    img y 87..105  -> screen y 42..48
    faixa vermelha de baixo   img y 203..217 -> screen y 79..84
    linha vertical verde      img x 90..93   -> screen x ~37..38 (o texto comecava em 32)
  -> +8 px de fundo acima e +8 px abaixo; texto 6 px para a direita.

IMPLEMENTACAO SEM MUDAR TAMANHO DO PAYLOAD (para a ROM3 continuar CBD630E9):
  - patch 28: a tabela fast_hud_underlay_v7 (as 10 pastilhas) passa de
    (y=0x40, attr 0x1109 = bloco 2x2 = 32x32) para (y=0x38, attr 0x2109 = nx=2, ny=3 =
    32x48).  Cobertura fica screen y 40..87 = +8 em cima, +8 embaixo, laterais
    intocadas (mesmos x: 0x58,0x78,0x98,0xb8,0xd8,0xc0,0xe0,0x100,0x120,0x140).
    Justificativa da fase: o quadriculado 0xF270 tem periodo de 4 px em y (medido em
    p84-hud.png na coluna x=120: caneta escura em 51,55,59,63,67,71,73,77,79), entao
    deslocar 8 px nao cria emenda; e ny=3 usa code, code+0x10 e code+0x20, que e o
    padrao nativo de bloco da CPS-2.
  - patch 29: +6 px em x nos 53 registros de fast_hud_labels_v7 (assert 53).
  - patch 30: +6 px nas seis colunas de numeros (#0x00b8 -> #0x00be, #0x0138 -> #0x013e).
  - tools/v21_hud_stun.inc: novo .equ V21_TXT_M = 0x014E (V21_X + 6) para o numero
    "medidor/limite" e V21_TXT_WIN 0x0178 -> 0x017E.  As BARRAS continuam em V21_X
    (0x0148) porque fundo/graficos nao entraram no pedido.
  - tools/ghost_v18.inc: x do banner GRAVANDO/TOCANDO 0x0090 -> 0x0096 (+6).
  Tamanho do payload permanece 18024 B => hook 0x782A0 -> 0x382794 => ROM3 segue
  CBD630E9 e ROM4 segue F7CD4133.  ROM10 agora FCDB9E00.

MEDIADO NA V27 (sonda 86 = copy da 85 com TAG p86, qa/v21/p86.log; soak p82.log):
  - pixels de p86-base.png vs p84-hud.png: painel quadriculado V26 = y 48..79;
    V27 = y 40..87  => +8/-8 exatos, laterais iguais.
  - banner GRAVANDO: GH_STATE=1, GH_LEN=91, 14 glifos (texto "GRAVANDO nNs LOOP"),
    attr 0x001D.  OBS: a linha branca emprestada AGORA VARIA (26 na sonda 84, 29 na
    86) porque o alocador escolhe a linha livre do momento -- e justamente o motivo
    de a V26 nao chumbar o numero: HUD, numeros e banner seguem o menu sempre.
  - soak de golpes (p82.log na V27): medidor ate 18, janela max 102, decaiu a zero,
    FORA-DO-ESTADO=0 (0 resets).  Fotos: p86-base.png (painel), p86-gravando.png.

BACKLOG: nada novo.  Se o usuario quiser o fundo ainda maior, o mesmo truque permite
ny=4 (64 px) sem criar registros; para alargar as laterais seria preciso criar
registros (ai o payload cresce e a ROM3 muda).

VERIFICACAO FINAL DA V27 (antes de entregar):
  - rebuild reproduz os mesmos CRCs (ROM10 FCDB9E00 / ROM3 CBD630E9 / ROM4 F7CD4133)
    e tools/check_avalaunch_v8_pixels.py continua PASS.
  - payload.bin: 10 pastilhas com 00 38 F2 70 21 09, NENHUMA com 00 40 F2 70 11 09;
    etiquetas .word 0xe066..0x0fe na linha y=0x40 (x antigo 0x60 sumido);
    303C00BE x3, 303C013E x3, 303C014E x1, 303C017E x1, 303C0096 x1 (banner).
  - romset da entrega e o da arvore QA tem ROM10 FCDB9E00 dentro do zip (testzip OK,
    25 entradas, 11.765.782 B).  O kit V22 continua intocado (8958B664).
  - sobreposicao nova: o fundo agora chega em y=40 e passa ATRAVES da faixa dos nomes
    (M.Bison) e do cenario entre eles -- medido em p84-hud.png vs p86-base.png
    (caneta escura #111111 na y 40..47, x 90..300: V26 = 0 px, V27 = 792 px).  Os
    glifos dos nomes continuam por CIMA (reticulado atras do texto) e legiveis:
    zoom em qa/v21/p87-nomes-zoom.png.  Barras de vida, retrato e contador de round
    ficam acima de y=40 e seguem livres.

## Bloco 29 - V28: painel completo (fechar o buraco da direita e as marcas pretas)

PEDIDOS (verbatim, 27/11): (1) "observe que preenchi uma parte em vermelho proximo ao
nome guile, falta completar esse pedaco com o padrao quadriculado e olhe onde marquei
a parte de baixo ficou com um BUG ai teria que ter preenchido com o padrao quadriculado
mas ficou com umas marcas pretas"; (2) "pode ser maior nao precisa ficar restrito a 2px,
pode mudar isso, foi so um exemplo para aumentar a moldura e o texto nao ficar na borda,
nao se prenda a medidas especificas".

DIAGNOSTICO (mapa pixel a pixel de qa/v21/p86-base.png e p89-base.png):
  - o quadriculado 0xF270 e um xadrez de periodo 1 px; o MURAL so existe 2x2 tiles:
    horizontal code+0/+1 (0xF270/0xF271), vertical code / code+0x10 (0xF270/0xF280).
  - por isso a V27 (ny=3) leu code+0x20 = 0xF290 na terceira linha = OUTRO desenho
    (tracos verticais) -> "marcas pretas" em screen y 72..87 (escuro 17% vs 50%).
  - o teste intermediario com nx=4 (patch 31) provou o mesmo na horizontal: colunas
    +2/+3 = 0xF272/0xF273 = outro desenho (perfil por coluna marcando 2%/8%/10% a cada
    64 px).  Conclusao: bloco maximo util = 32x32 px.
  -_calibracao do print novo (955x565): sx ~2,476 (checker img 62..713 = screen 24..288),
    sy ~3,1 (periodo de 2 px do xadrez = ~6,5 img px); marca vermelha da direita pedia
    preenchimento ate screen ~371 e o retrato do P2 comeca em ~375.

IMPLEMENTACAO (cobertura final screen x 24..376, y 40..87, tudo xadrez verdadeiro):
  - tabela fast_hud_underlay_v7 (patch 31 reescrito): 10 pastilhas nx=2 ny=2 com pitch
    regular de 32 px, x = 0x58..0x178 (screen 24..344), y = 0x38 (screen 40..71),
    code 0xF270, attr 0x1109.  Tamanho identico ao da V22/V27.
  - rotina NOVA gh_v28_painel (tools/v21_hud_stun.inc, no FIM do payload) escreve 12
    registros por quadro: 11 pastilhas da faixa de baixo (x 0x58..0x198 = screen
    24..376, y = 0x58 = screen 72..87, attr 0x0109 = nx2 ny1) + a ultima coluna do
    topo (x 0x198, y 0x38, attr 0x1109).  Escrita nos dois bancos via %a3 = %a1+0x8000
    (mesma regra de clear_overlay_tail), %a1 sai avancado, %a4 e %d3-%d7 preservados,
    %d7 salvo no movem.
  - chamada entra em .fast_hud_draw_v7 no LUGAR dos 2 NOPs da V26 (bsr.w gh_v28_painel,
    4 bytes exatos).  Como o codigo novo fica depois do alvo do hook, o hook permanece
    0x382794 => ROM3 CONTINUA CBD630E9 (mesma da V22/V25/V26/V27) => na placa so a 10.
  - payload 18024 -> 18098 bytes (+74 de codigo, nenhum byte antes do hook);
    ROM10 = 43786786; ROM4 = F7CD4133 original.

ORCAMENTO DE OBJETOS (o risco real desta versao):
  12 objetos a mais por quadro.  Escolhi escreve-los ANTES das etiquetas de proposito:
  quando o quadro enche, o corte cai no fim da fila (texto), nunca no painel.  A licao
  esta no comentario do banner (V18): uma tarja de 10 registros DEPOIS do texto cortava
  as letras.  Medido na sonda 90: GRAVANDO segue com 14 glifos attr 0x001A e TOCANDO
  idem; soak com golpes nao perdeu stun (medidor 17, janela 105) e bad=0.

MEDIADO (qa/v21/p90-base.png, p90-gravando.png, p90-tocando.png, p90.log, p82.log):
  linhas: 40..47 = 50% escuro (topo preenchido), 79..87 = 50% (base preenchida; a V27
  tinha 11% de lixo e a V26 0%), linha 88 = 1% (borda limpa, sem vazar).
  colunas: 288..368 = 46..56% (V27 = 27..29% = cenario), coluna 376 = 0% (para antes do
  retrato do P2, como planejado).  Mapa ASCII confirma xadrez .#.# continuo em 79..87.
  soak: medidor ate 17, janela max 105, decaiu a zero, FORA-DO-ESTADO=0 (0 resets).
  rebuild reproduz ROM10 43786786 / ROM3 CBD630E9 / ROM4 F7CD4133 e o
  check_avalaunch_v8_pixels.py continua PASS.

ALAVANCAS PARA PROXIMOS AJUSTES (sem mexer na ROM3, se nao criarem bytes antes do hook):
  mais largura = mais pastilhas em gh_v28_painel (16 px por registro novo); mais altura
  = outra faixa (y=0x48 com ny=2 cobre 56..87) -- mas lembre: o mural e 2x2, entao NUNCA
  pedir nx>2 ou ny>2 para 0xF270.

---

## Bloco 30 - V29: flicker da faixa de baixo (os dois bancos de objetos viraram um layout so)

PEDIDO (verbatim, com print de dois quadros colados): "ficou quase perfeito, mas esta
flickando conforme a foto em anexo parte 1 e parte 2".
Medido no print anexado (965x613 = dois recortes empilhados): na parte 1 a reticula
ocupa as colunas img 29..888 com cobertura de 36..57 canetas escuras por bloco de 48 px
(caindo para 23 junto ao retrato); na parte 2 a mesma regiao mede 54..77.  O painel
existia num quadro e nao no outro, com o texto sempre presente.

DIAGNOSTICO (sonda 91 = reversal_impl/mame_v28_col91.lua -> qa/v21/p91.log + 32 png):
- lendo o espelho legivel do bloco (0x709368 = record 621) em 32 quadros (12 ociosos,
  12 com efeito/hit), em TODOS apareciam so as 10 pastilhas da tabela nos records 0..9;
  os records 10..21 ja eram etiquetas (0x8047/0x001D...).
- nas fotos: idle = y84/y86 com 0,50 de caneta escura (faixa presente) em 12/12, mas
  p91-fx6, p91-hit1, p91-hit7 e p91-hit8 tem y84 = y86 = 0,00 (faixa INTEIRA sumida),
  enquanto y44 (topo) continua 0,45..0,50.  Ou seja, flicker exatamente na faixa nova.
- sonda 92 (mame_v28_col92.lua, p92.log) varreu os 1024 records legiveis: as unicas
  pastilhas de xadrez do quadro eram as 10 da tabela (621..630) + as 24 das barras de
  stun (702..725).  As 12 extras de gh_v28_painel NAO EXISTIAM no banco B.

CAUSA RAIZ (enderecamento, e nao verba de objetos):
gh_v28_painel escreve 12 registros em %a1 (banco A) e em %a1+0x8000 (banco B) a partir
de 621 e devolve %a1 AVANCADO 96 bytes (como combinado, para as etiquetas virem depois).
A tabela fast_hud_underlay_v7, logo abaixo em .fast_hud_draw_v7, usa %a1 no banco A
(correto: 633..642), mas no banco B usa base FIXA `lea 0x00709368,%a3`, que ignora o
avanco: repintava os MESMOS 10 blocos em 621..630, por cima das pastilhas recem-postas,
e as etiquetas por cima de duas delas.  Sobrou banco A com painel de 22 registros e
banco B com painel de 10.  A CPS-2 exibe um banco por quadro, entao a faixa de baixo
(y 72..87) so existia nos quadros com o banco A na tela.  O topo nunca flickou porque a
tabela escreve nos dois bancos; o texto nunca flickou porque as etiquetas tambem.

CORRECAO (patch 24 do builder; uma constante dentro de um lea absoluto):
`lea 0x00709368,%a3` -> `lea 0x007093C8,%a3` em .fast_hud_draw_v7, com
0x13C8 = 0x1368 + 12*8 = exatamente o %a1 na volta de gh_v28_painel.  Os dois bancos
passam a ter LAYOUT IDENTICO: pastilhas em 621..642 (11 da faixa de baixo + ultima
coluna do topo + 10 da tabela) e etiquetas a partir de 643.  Nada mais depende da base
antiga: clear_overlay_tail e cursor-based (%a1 e %a1+0x8000), gh_v21_bars usa %a1 e
%a0=%a1+0x8000, e o bloco do banner (GH_BN_BLOCK 0x701830 / GH_BN_BANK2 0x709830) e
outro endereco, nao tocado.  Tamanho identico: payload segue 18098 B, hook segue
0x782A0 -> 0x382794, ROM3 segue CBD630E9 (byte a byte a da V22), ROM4 F7CD4133 original.
ROM10 agora = 9F361B4E.

VALIDACAO (sonda 93 = reversal_impl/mame_v29_col93.lua -> qa/v21/p93.log + 33 png):
- espelho legivel com 22/22 pastilhas em 28 dos 33 quadros amostrados; nos outros 5 a
  leitura pega o bloco inteiro zerado (ja acontecia na V28 em p91, e as fotos desses
  quadros mostram o painel desenhado, entao e a janela da leitura, nao quadro em branco);
- fotos: y44 = y84 = y86 = 0,50 em 33/33 quadros (idle, fx, hit e GRAVANDO); zero quadros
  com a faixa de baixo ausente (V28 tinha 3 de 32);
- faixa direita da base (x 288..376, y 72..87) = 43,5..46,7% e linha 88 = 0,8%
  (borda limpa, sem vazar no cenario);
- texto: 1294..1353 pixels quase brancos nas linhas 48..80 em todos os quadros, ou seja
  as etiquetas nao foram cortadas pelos 22 registros do painel;
- soak de golpes com a V29 (mame_v26_soak82.lua, p82.log): sombra=0, medidor ate 17,
  janela max 105, decaiu a zero, FORA-DO-ESTADO (bad) = 0, nenhum reset;
- tools/check_avalaunch_v8_pixels.py continua PASS; rebuild reproduz 9F361B4E/CBD630E9.
Evidencia: qa/v21/EVIDENCIA_V29_FLICKER_CORRIGIDO.png (V28 fx6 com a faixa sumida, V29 no
mesmo ponto, V29 durante GRAVANDO, grafico 29/32 vs 33/33).  Script: tools/make_evidencia_v29.py.

ALAVANCAS PARA PROXIMOS AJUSTES (sem mexer na ROM3):
mais largura = mais pastilhas em gh_v28_painel (16 px por registro novo, cada registro e
nx=2 ny1 = 32x16); mais altura = outra faixa (y=0x48 com ny=2 cobre 56..87).
REGRAS QUE ESTA RODADA ENSINOU:
1. o mural do 0xF270 e 2x2 tiles -- NUNCA nx>2 nem ny>2;
2. QUALQUER rotina que avance %a1 obriga a base fixa do banco B a casar com o avanco
   (0x1368 + bytes escritos antes das etiquetas), senao os bancos divergem e o que existe
   num banco pisca a cada outro quadro;
3. registros novos continuam devendo vir ANTES das etiquetas, porque quando a fila de
   objetos enche o corte cai no fim da lista.

## Bloco 31 - V30: rampa de cor nas duas barras de stun (possibilidade 4 do usuario)
- Pedido: barra estilo POF - comeca verde, vira amarelo, laranja e vermelho
  perto do limite, zerando quando a janela expira. Se nao desse para fazer
  barra, usar as bolinhas (linhas F080..F0A0, colunas A..F).
- O que a rodada aprendeu (detalhe em V30_NOTAS_PESQUISA.md, secoes 6..8):
  1) escrever paleta no nosso hook nao chega a tela - o jogo regrava as 32
     linhas de objeto depois do hook (fingerprint de 16 cores nunca apareceu);
  2) escrever nas linhas 0x12..0x15 congela a intro (o jogo usa como dado);
  3) scan feito no inicio do VBlank le uma paleta diferente da que fecha o
     quadro, entao escolhe pares errados - ficou de fora, virou tabela estatica;
  4) a palavra de cor CPS-2 e 0x0RGB (bits 11..8 = vermelho). Decodificando com
     R e B trocados a tabela inteira parecia deslocada - esse era o "azul".
- Desenho final: 12 bolinhas de 8x6 em passo de 8 px (faixa continua, x264..360,
  medidor em y48..58 e janela em y60..70). Comprimento = valor*12/limite, cor =
  balde = valor*6/limite:
  verde #00AA00 (F08C/L00) -> oliva #AAAA00 (F08E/L0C) -> amarelo #FFFF00
  (F08D/L0C) -> ambar #FFBB00 (F08D/L0E) -> laranja #FF8800 (F08E/L0E) ->
  vermelho #FF0000 (F08B/L0C). Tabela GH_V30_TAB, 6 palavras, sem escrita de
  paleta; par invalido (indice>5 ou linha>=32) cai no desenho legado da V29.
- Limite: continuo lendo a tabela do chip (V21_LIMITAB[step]) - em Guile deu
  30, nao 34, entao 16/30 ja pinta de ambar. Zero da janela continua zerando o
  medidor em gh_v20_decay (nada mudou ai).
- Build: ROM10 = 10047818 (payload 18480 B). ROM3 = CBD630E9 (REGRA DE OURO:
  nada de byte antes de 0x382794; desta vez so include, sem tocar o tick).
  ROM4 = F7CD4133 original. Regravacao: so a EPROM 10.
- QA: sonda mame_v30_ramp.lua (valores 4/8/12/16/21/27/33 + janela 96) confere
  cor e quantidade de bolinhas em cada foto; soak mame_v26_soak82.lua bad=0,
  sem reset, medidor sobe ate 15 e a janela ate 103 e zeram juntos; check de
  pixel V8_RENDERED_PIXEL_PROOF_PASS. 6/38 quadros sem painel = HUD inteiro
  ausente pelo proprio jogo (glifos=0), nao flicker nosso.
- Limitacao declarada ao usuario: a cor e emprestada da paleta do proprio jogo
  (nao ha cor por objeto na CPS-2 e nao podemos escrever na paleta); em outro
  personagem/cenario o matiz exato muda, a sequencia verde->vermelho permanece.

## Bloco 32 - V31 (27/11): rotulos novos + numeros colados no 2o grupo + divisa de moldura
- Pedido: "mude os nomes que tem B Headbutt para apenas Headbutt, G Straight para
  G.Straight, G Upper para G.Upeer [G.UPPER], mude o crazy buffalo para Super e deixe
  os numeros mais proximos do segundo grupo" + "tem algumas molduras ali que poderiam
  ser usadas para dividir a secao do HUD e do Stun na tela como uma divisa".
- Rotulos (patch 32 do builder, reescrevendo as 53 linhas de fast_hud_labels_v7 ja em
  coordenadas FINAIS, depois dos patches 23 e 29 -- por isso os asserts 34/53 daqueles
  patches continuam validos e nada foi renumerado):
  G.STRAIGHT(10) G.UPPER(7) HEADBUTT(8) | STRAIGHT(8) UPPER DASH(9) SUPER(5) = 47.
  Os 6 que sobram = glifo ESPACO 0x8020 (medido no atlas: 16x16 inteiro caneta 15),
  colados em x 0x160..0x170, y 0x40/0x4C -> invisiveis e a tabela fecha em 53 linhas,
  o payload fecha no mesmo formato e o hook nao se move.
- O ponto: glifo nativo 0x802E = bloco 4x2 px nas canetas 7 e 9 -- as mesmas canetas
  de contorno/corpo das letras (0x8047 'G' usa e,d,c,b,a,9,7) -> sai na cor do texto
  e na altura certa. Renderizado e medido na foto: "G.STRAIGHT" legivel.
- Numeros do 2o grupo: immediato move.w #0x013e -> #0x0124 (3x, mesmo tamanho):
  screen 254 -> 228, colado no fim de "UPPER DASH" (222). Com 2 digitos param em 244.
- Divisa: tile 0xF1A6 (colunas 0..13, canetas 10/13/11/10 = relevo da moldura do menu
  de pausa) x 3 registros (y 0x38/0x48/0x58 = screen 40..88) em obj x 0x138 =
  screen 248..262, entre os numeros (244) e as barras (264). Cor emprestada da linha
  0x0C (#F6CF/#F8DF/#FCFF = azul-claro do menu), uma das seis medidas estaveis na V30.
  EMISSAO NO FIM DA FILA (dentro de gh_v21_bars_v21, 3x jsr .gh_v21_solid): na CPS-2 o
  registro mais novo e desenhado por cima; se a divisa saidse em gh_v28_painel (antes
  do underlay), o quadriculado do topo (y 40..71) a cobriria pela metade.
- DESCOBERTA DE BANCO (corrige a nota da V29): os dois bancos da HUD ficam em
  0x709308 e 0x70B308 -- distancia 0x2000, nao 0x8000. A varredura da sonda 101 achou
  exatamente 6 copias do tile 0xF1A6 (3 em cada), entao a escrita em %a1+0x8000 cai no
  espelho certo por construo do mapa da CPS-2 e a base fixa 0x007093C8 do patch 24
  continua correta (NAO foi tocada na V31, e e por isso que nao voltou o flicker).
- Validacao MAME 0.264 (sonda 101b; reversal_impl/qa/v31/v31.log + 43 fotos):
  * etiquetas decodificadas da RAM, todo quadro: y40[G.STRAIGHT~STRAIGHT]
    y4C[G.UPPER~UPPER~DASH] y58[HEADBUTT~SUPER~/];
  * divisa 3 registros em 36/36 quadros amostrados (ocioso, efeito e hit);
  * pixel a pixel: 672 dos 720 px da banda (14 px x 48 linhas = moldura inteira, os 48
    restantes sao a coluna 13 transparente do tile) presentes em 43/43 fotos --> SEM
    FLICKER em ocioso(12), efeito(12), hit(12) e medidor alto(7);
  * soak p82: "hits sombra=0 max medidor=18 max janela=103 bad=0", zero resets;
  * tools/check_avalaunch_v8_pixels.py: V8_RENDERED_PIXEL_PROOF_PASS.
- Build: patch 32; payload 18514 B (+34), hook 0x782A0 -> 0x382794 inalterado.
  ROM10 E4BD95FC, ROM3 CBD630E9 (byte a byte a da V22), ROM4 F7CD4133 (original).
  Na placa regrava-se apenas a EPROM 10.

## Bloco 33 — V32: divisa em PRETO com as peças marcadas (F1E0 / F1F0)

Pedido (27/11): a banda azul da V31 foi reprovada ("a parte azul eu não gostei de
verdade"), e ele mandou a folha do navegador de tiles com um retângulo nas linhas **F1E0
e F1F0, colunas 0..3**, pedindo trocar a divisa por isso, em posição aproximada, "mas tem
que dar a sensação que houve um corte divisor". Depois rematou: **"a cor é pretaaaaa, vai
combinar com o restante do padrão que já tem no HUD"**.

Medição no atlas: `0xF1E0` = cheias 12 / xadrez 12-11 / cheias 11; `0xF1F0` = idem uma
oitava abaixo (11 / 11-10 / 10); **nenhuma tem caneta 15**, ou seja são blocos opacos.
`0xF1E1` tem 3 px, `0xF1F1` é vazia, `0xF1F2/F1F3` são cunhas diagonais. Então: na linha
`0x09` (medida no `qa/v30/pc2.log` como `#111111` nas 16 canetas, a mesma do quadriculado)
as peças viram **o mesmo preto do painel, porém opaco** — o corte aparece por contraste de
opacidade, não por cor. Checado em foto: **768/768 px `#111111`** na banda contra
**333/768 e 366/768** nas colunas vizinhas de xadrez. Também testei (fora da ROM) a opção
clara — `0xF1AE` 4 px + `0xF1A7` tracejado na linha viva do texto branco — descartada pelo
pedido explícito de preto.

Implementação: `V32_DIV_*` em `tools/v21_hud_stun.inc` (x `0x0138` = screen 248..263, y
`0x38/0x48/0x58`, tiles `0xF1E0`/`0xF1F0`/`0xF1F0`, attr `0x0009`). Continua sendo **3
registros**, emitidos **no fim da fila** de `gh_v21_bars_v21` (na CPS-2 o registro mais novo
é desenhado por cima — ver Bloco 32), sem escrita de paleta e sem tocar a base fixa do
patch 24 (`0x007093C8`), que é o que segurou o flicker.

Validação (sonda 101c `mame_v32_divisa.lua`, `qa/v32/v32.log`): 6 cópias nas varreduras
(`0x7096D8/0x7096E0/0x7096E8` + `0x70B6D8/0x70B6E0/0x70B6E8`, attr `0009`), **banda
completa em 41/41 fotos** (ocioso/efeito/hit/medidor alto), etiquetas inalteradas
(`y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH] y58[HEADBUTT~SUPER~/]`), soak p82
`bad=0` / 0 resets / max medidor 15 / max janela 103, `V8_RENDERED_PIXEL_PROOF_PASS`.
Build: **ROM10 `12166FBF`** (payload 18526 B), **ROM3 `CBD630E9`**, **ROM4 `F7CD4133`**.
Detalhes completos em `reversal_impl/V32_NOTAS.md`.

## Bloco 34 — V33: divisa = hairline de 1 px (0xF2A8), preto do painel

A V32 virou tarugo de 16×48 px e ele reprova com razão: *"não foi essa faixa preta enorme,
foi só uma linha fina ... quero algo muito discreto de verdade"*. Diagnóstico medido:
o recorte dele bate 1:1 com a folha enviada (template match exato em `x=95,y=340`) e o
perfil de escuridão mostra xadrez (0,49~0,51 por coluna) até `x=260` e depois **uma coluna
sólida de 0,86 em `x=261..265`** — no navegador do tile isso são **5 px de tela = 1 px de
azulejo**. Mas `0xF1E0` e `0xF1F0` têm perfil de colunas 16/16 em **todas** as 16 colunas
(blocos cheios, zero caneta 15): como azulejo de objeto não recorta, empilhar 3 deles deu
o tarugo. A linha que ele mostrou está na borda da célula vizinha — azulejo errado.

Varredura da folha de UI (`0xF000..0xF300`) atrás de tiles pintados só em colunas cheias:
**`0xF2A8` = exatamente 1 coluna cheia (caneta 0)**; `0xF2AB`/`0xF1A3` = 2 colunas;
`0xF2A7` = 3. Usei `0xF2A8` com attr `0x0009` — caneta 0 é a mesma do quadriculado
(`0xF270`) na mesma linha (`#111111` do `pc2.log`), então a divisa não introduz cor:
é o preto do padrão, porém sólido onde o padrão é 50% vazado. Position `0x013E`
= screen x 254 (centro do buraco 244..264), 3 tiles, y 40..87, emitido no fim da fila.

Sonda 101d (`qa/v33/v33.log`): 6 cópias attr 0009 nos dois bancos; **coluna 254 com 48/48
px `#111111` em 41/41 fotos** e colunas 252/253/255/256 ainda 24/48 (vazado intacto);
etiquetas iguais; soak p82 `bad=0` / 0 resets / max medidor 18 / max janela 103;
`V8_RENDERED_PIXEL_PROOF_PASS`. Build: **ROM10 `43089ED0`** (payload 18514 B, mesma
geometria de antes do hook), ROM3 `CBD630E9`, ROM4 `F7CD4133`. Notas completas em
`reversal_impl/V33_NOTAS.md`.

---

## Bloco 35 — V34: menu do treino sem rodapé, fundo por aba, texto 6 px mais baixo, moldura preta de 1 px

Pedido 28/11 (4 itens): tirar o rodapé "B1 OK B2 VOLTA", encolher o fundo que sobrava embaixo,
abaixar o texto (área de respiro como no HUD) e moldura de 1 px **preta** em volta de todo o menu
"igual a última alteração". Marcações aproximadas por conta do usuário.

**Erro da 1ª tentativa (ROM10 `55FD8084`, reprovada — "ficou horrível cheia de parte preta")**: usei
attr de BLOCO (`0x0F09` nx=15 no topo, `0x0109` nx=1, laterais ny=4) achando que o campo nx/ny
**replica** o azulejo. Medida na sonda 102/103: **não replica — um bloco (nx+1)×(ny+1) consome
azulejos CONSECUTIVOS da folha**. `0xF273` virou `0xF273/74/75/76/77` (taruguinhos e bolinhas),
`0xF2A8` virou `0xF2A8/A9/AA/AB/AC` (faixas de 16×2 px e traços quebrados). Varredura das 131072
entradas do atlas: **um único** tile é 1 linha cheia caneta 0 (`0xF273`) e há **4** de 1 coluna cheia
(`0x809E`, `0xE94F`, `0xF2A8`, `0x132FF`); **nenhum par consecutivo idêntico** ⇒ hairline não pode
ser bloco. **Regra nova: traço fino sempre tile a tile, attr `0x0009`, 1 registro por 16 px.**

**V34 corrigida** — rotina `gh_v34_menu_bg_v34` (`tools/v21_hud_stun.inc` ~754-882), chamada no lugar
de `draw_menu_shadow_v9s` (patch 33, mudanças de tamanho neutro: jsr 6→6 bytes, `#0x0040`→`#0x0046`
em 3 cabeçalhos + cursor, `bsr.w draw_text` do rodapé → `nop/nop`):
* fundo **adaptativo**: N = 5/4/3/3 fileiras de 32×16 (TREINO/DUMMY/BOXER/captura) com o par
  `0xF270`+`0xF271` (mesma malha, por isso nx=1 é seguro aqui) — caixa termina em screen y 127/111/95
  em vez do teto fixo 143 ("sobrava embaixo").
* moldura 1 px por fora: topo 18 registros `0xF273` em obj y 0x30, rodapé 18 em obj y 49+16N,
  laterais N+… registros `0xF2A8` em obj x 0x006F/0x0190 — tudo attr `0x0009`, caneta 0 da linha
  `0x09` (`#111111`), **sem escrever paleta**.
* cabeçalho/cursor 6 px mais baixos (obj y 0x40→0x46 ⇒ screen 48→54), rodapé morto (nenhum glifo em
  obj y 0x90).

**Custo**: TREINO 91 registros (45 xadrez + 36 hairH + 10 hairV), DUMMY 80, BOXER/captura 69; fila
termina no record **247/231/204/211** (teto OBJ_END = 800), "depois da fila: limpo".

**QA (sonda 104 `mame_v34_menu_d.lua`, 31 fotos + 30 quadros, `qa/v34/v34d.log`)**: attr-err = 0 nos
dois bancos; contagens idênticas nos dois bancos; pixels **30/30 quadros idênticos (sem flicker)** —
topo 288/288, rodapé 288/288, laterais 80/80 (TREINO), 64/64 (DUMMY), 48/48 (BOXER/captura);
**0 px pretos fora da moldura**; linha y=48 segue 144/288 (xadrez 50%, não virou tarja); primeiro
texto claro em screen y 54; nenhum glifo em obj y 0x90; com o menu fechado (e após fechar) a divisa
V33 continua 3 registros em obj x 0x013E e coluna 254 = **48/48 px** em 12 quadros; **soak p82
`bad=0`** (medidor 18, janela 103); **V8_RENDERED_PIXEL_PROOF_PASS**.

Build: **ROM10 `84C95661`** (payload 18708 B, apêndice 8620 B), ROM3 `CBD630E9` (inalterada),
ROM4 `F7CD4133` (original), hook 0x782A0→0x382794. Romsets `qa_v20_tree/roms/ssf2xjr1d.zip` e
`delivery/avalaunch_v11_reversal_pilot/romset/ssf2xjr1d.zip` sincronizados. Usuário aprovou o visual
("vi o print e aparentemente ta PERFEITO"). Notas completas: `reversal_impl/V34_NOTAS.md`.

## Bloco 36 — V35: SEMPRE do stun só forceia fora da reação de golpe (Normal e Nunca intocados)

**Pedido (28/11, depois da V34 aprovada).** "a ideia é stunar assim que tocar qualquer golpe, porém
se estiver na janela de um combo o contador de stun não contabiliza igual no normal, o problema que
ele está stunando também no meio de um combo aí ficou esquisito demais" + "essa mudança é exclusiva
do 'Sempre'" +, no meio da rodada, "seguir uma regra primeiro toque stun e depois seguir padrão
normal, drop de combo stun; você está sendo muito purista".

**Causa (medida, não deduzida).** `.stun_always_hit` escrevia `move.b #1,0x0123(%a6)` em **todo**
golpe e caía em `0x007F076` sem olhar o estado da vítima. Como `0x007F086 tst.b $123(a6)` já
encontrava 1, o jogo ia direto para a cauda "já dizzy" (`0x007F214 addq.b #1,$256; move.b #1,$123;
clr.w $5e; clr.w $5c`), que **zera medidor e janela no meio da sequência** e reaplica o dizzy — os
dois sintomas relatados.

**Medições novas da rodada (sondas 105–109, `qa/v35/`).** Base do boneco `0x00FF884E`; estado
`+0x03`: 0 em pé (e **andando**), 2 agachado, **0x0A o próprio boneco atacando**, **0x0E apanhando**
(jab 23 quadros, forte ~50, e o mesmo 0x0E durante todo o dizzy); `0x14` já era conhecido como
"apanhando em queda" (bloco 18/19). `+0x1F2`, `+0x143`, `+0x14B` mediram **zero em todas as fases** ⇒
não servem como indicador de combo. Fato que matou a alternativa "adiar o stun para o fim do combo":
escrever `+0x123=1` com o boneco **em pé** não faz nada — flag pendurada, `+0x04` parado, `diz=0`
(p108 fase P2) ⇒ o flag só vale armado durante a reação, como o jogo faz.

**Correção.** Corpo de `.stun_always_hit` virou `jmp gh_v35_always_v35:l` + `.rept 6 / nop / .endr`
(18 = 18 bytes, tamanho neutro; `training_input_gate` continua em `0x00380C04` e o assert `FIXED` do
builder passa sozinho) e a rotina nova (52 B, `0x00384914`, apêndice puro no fim de
`tools/v21_hud_stun.inc`) força o dizzy **somente quando `+0x03` não é 0x0E nem 0x14**; nos outros
casos replica o caminho NORMAL (`0x007F06E/0x007F072 → 0x007F074/0x007F076`) sem escrever nada.
Primeira tentativa desta rodada usou máscara `andi.b #0xfd` (só 0 e 2 passavam) e foi **corrigida na
própria rodada** porque barrava o stun quando o dummy de reversão estava atacando (`st=0x0A`).

**Prova A/B (sonda 109, `p109_v34.log` × `p109_v35.log`, roteiro idêntico).** Vítima em reação com
flag zerada: V34 → `f123=1`, `diz 1→2`, `met/win = 0` a fase inteira (dizzy forçado + contabilidade
morta); V35 → `f123=0`, `diz` parado, `win=39 met=4` decaindo **igual ao NORMAL**. Guarda: vítima em
pé stuna nas duas ROMs (`t=65 f123=1 diz=1` idêntico) e boneco socando stuna na V35 (`t=437`).

**Integridade.** Diff da ROM10 V34→V35 tem **duas regiões** (`0x380BF2..0x380C03` e
`0x384914..0x384947`; em V34 `0x4914` = 18708 = fim exato do payload): HUD, barras, menu, moldura,
ghost, reversões, NORMAL e NUNCA byte a byte iguais. Fotos da sonda 102 com **MD5 idêntico** entre as
duas ROMs (aba TREINO/DUMMY/BOXER e menu fechado) e log de varredura de objetos idêntico (`cmp` sem
diferença). Soak p82 `bad=0` (medidor 18, janela 103). `V8_RENDERED_PIXEL_PROOF_PASS`. Build
determinístico. **ROM10 = `5AB5C503`** (payload 18760 B), ROM3 `CBD630E9`, ROM4 `F7CD4133`; hook
`0x782A0→0x382794` intacto ⇒ na placa regrava-se **somente a EPROM 10**. Romsets sincronizados.
Notas completas: `reversal_impl/V35_NOTAS.md` e `reversal_impl/V35_PLANO.md`.
