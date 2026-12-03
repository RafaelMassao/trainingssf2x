# Estado da sessão (23/11 02:45) — V17d entregue / V18 = parecer de viabilidade do GHOST

## V17d ENTREGUE e vigente (nada do motor mudou desde então)
- Chips em `delivery/avalaunch_v11_reversal_pilot/`: **ROM10 `08E4D277`** (payload 14612 B),
  **ROM3 `98F068E7`** (hook 0x782A0 -> jmp 0x38276c) -> o usuário regrava SÓ a ROM10.
- Correções da V17d: `.rev_hs_block_guard` (agarrão no frame de postura de guarda com DIREÇÃO
  travada no menu), `REV_WIN_THR=40` (prazo do pedido; mata o "rancor" de 57/63/77 frames),
  `REV2_THR_TIGHT=78` (alcance real; 88 = soco normal do dummy) em `rev_in_thr_tight_v17d` e na
  `rev_inject_mask_v13`. Medido: 2 toques na defesa = 2 agarrões, lag 54/54; bateria 20 cenários OK;
  menu 8/8 OK; `run_v17_def.sh` sem_contato=0. Registro em `V12_NOTAS.md` (V17d) e §19 do ACHADOS.

## V18 — RODADA ATUAL: SÓ VIABILIDADE (nada implementado, nenhum chip tocado)
Parecer: **`reversal_impl/V18_VIABILIDADE_GHOST.md`**. Veredito **VIÁVEL**.

### Medidas
- **fps real 59,6374 Hz (16,768 ms)** em 621 frames de luta. Custo Lua: 0,944 us/palavra,
  0,485 us/long (apenas sondas). API: sem region de RAM, sem leitura em bloco, sem machine.debug.
- **RAM**: 256/256 blocos de 256 B em 0xFF0000..0xFFFFFF escritáveis; **sem alias**
  (0xFF0100/0xFF8100, 0xFF1000/0xFF9000, 0xFF4000/0xFFC000, 0xFF7E00/0xFFFFE0, 0xFF057E/0xFF857E).
- **Varredura em sessão real** (luta começa no **frame 3447**; menu 5048; 2a luta 5648; fim 6048):
  31 KB nunca alterados. Spans: `FF298C..FF794F = 20420 B` (buffer sugerido `0xFF3000..0xFF794F` =
  18768 B), `FFE874..FFFF27 = 5812 B`, `FF2218..FF2813 = 1532 B`, `FF1BDC..FF212F = 1364 B`,
  `FFE3B8..FFE86F = 1208 B`, `FF7AF4..FF7EFF = 1036 B`. Nosso bloco 0xFF7950 aparece USADO (sanidade).
  2 B/frame: 4 KB=34,3 s | 8 KB=68,7 s | 16 KB=137,4 s | 18768 B (-32 B cabeçalho)=**157,1 s**;
  com P1+P2 (4 B/frame) = 78,6 s; RLE estimado ~241 s.

### Descoberta central: espelhos de input (a5 = 0xFF8000, MEDIDO por 4 prensas)
Handler nativo `0xE9956..0xE99C8` (todo frame): atual->anterior em E9956/E995C; `movew 0x804020,%d3`
E9962 (HK P2); `movew 0x804000,%d0` E9972; **`not.w %d0` E9978 = nosso gate** (a função
`read_held_p2_input_v8` devolve palavra RAW e cai em `jmp 0xE9978`); `a5+139` (P2 dir+socos) e
`a5+135` (P1) em E997E/E9982; `movew 0x804010` E9986 -> `a5+134` (P1 chutes) e `a5+138` (P2 chutes)
E9994/E99A0; E99A4 laça 16 objetos em `a5-32768 = 0xFF0000`.
- **P2: `0xFF808A` = chutes (bit0 LK, bit1 MK, bit2 HK); `0xFF808B` = dir+socos (0 direita, 1 esq,
  2 baixo, 3 cima, 4 LP, 5 MP, 6 HP)**; anterior `0xFF808C/0xFF808D`; cópia do objeto
  `0xFF8BE0/0xFF8BE1` atual e `0xFF8BE2/0xFF8BE3` anterior (= +0x392/+0x394).
  P1: `0xFF8086/0xFF8087`, cópia `0xFF87E0/0xFF87E1`.
- Portas: IN0 P2 dir 0x0100/0x0200/0x0400/0x0800, socos 0x1000/0x2000/0x4000; **IN1 P2 LK=0x0010
  MK=0x0020**; **IN2 P2 HK=0x4000** (mesmo byte de Coin1 0x1000/Coin2 0x2000/1P 0x0100/2P 0x0200).
- **Negativa medida**: escrever `0xFF808B=0x01` em `register_frame_done` NAO andou o dummy (dx=0 em
  60 frames) porqué o handler reescreve os espelhos no inicio do quadro. Reproducao precisa cair
  depois do handler e antes do update do lutador P2 (janela do hook por-objeto 0x782A0 que ja temos).
  Plano B: substituir 6 bytes em `0xE9962` (cabem exatos) -> area da ROM4 (ondé o treino Avalaunch ja
  patcheia 0xE9978) => exigiria regravar a ROM4.

### Armadilha nova (guardar!)
Sonda que NAO injeta o payload em 0x380000 (poke com swap de bytes do chip
`delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10`) deixa o hook 0x782A0 apontando pra lixo
é o jogo **congela em global=0000**. E a luta real comeca no frame 3447; apertar soco em 1400/1440/
2900 estraga a selecao de personagem. Sequencia comprovada: coin 1100 e 1120, s1 1160, s2 1240.

### Ferramentos desta rodada (criados; entregavel intacto)
`mame_v18_regions.lua`, `mame_v18_api.lua`, `mame_v18_ports.lua`,
`mame_v18_ramscan.lua`+`run_v18_ramscan.sh` (log `qa/v18/ramscan/log.txt`),
`mame_v18_ghostprobe.lua`+`run_v18_ghostprobe.sh` (log `qa/v18/ghostprobe/log.txt`),
`V18_VIABILIDADE_GHOST.md`.

### Pendencia (5 perguntas do §6 do parecer)
1 buffer de 157 s vs 2 x 78 s; loop reinicia do estado gravado (recomendado) ou continua;
gatilho 2 fichas/1 ficha (com devolucao de credito) ou menu; cross-up automatico (recomendado) ou
travado; gravar tambem o P1 (4 B/frame). Se aprovar: spike inicial = provar que escrever
0xFF808A/0xFF808B pela janela do hook por-objeto mové o dummy.

## Ambiente / armadilhas (permanecem)
- MAME 0.264 em `/usr/games/mame`; sem `lua` no PATH (sintaxe so valida no log); logs com bytes
  nulos -> `tr -d '\000'`; resposta em PT-BR; builder `python3 tools/build_training_avalaunch_v11_catalog.py`.
- Bateria: `MAXP=5 bash reversal_impl/run_v15_batch.sh kd:r0c0:1 thr:r0c0:6 ...` + `tools/qa_parse.py`;
  `run_v17_menu.sh` (8 checks), `run_v17_def.sh`, `run_v17_blk2.sh` (control: hoje = 2 toques/2 agarroes).
- `write` não anexa em arquivo existente; `edit` exige read previo; GAS recusa `bra.s` offset 0 e
  estoura +/-127 em `bne.s/bsr.s`; rotulo/.equ duplicado trava o `as`.

## V18 APROVADA (23/11 02:57) - decisoes do usuario
1. buffer unico de 157 s OK (records tipicos <=30 s); 2. loop CONTINUA do estado atual
   (NAO restaura posicao/vida/meter); 3. gatilho 2 fichas / 1 ficha, creditos e som de ficha
   irrelevantes; LOOP fica numa linha do MENU; 4. cross-up: ESPELHAR automatico; 5. so o dummy (P2).
6. (extra) BUG: agarrao com FORCA=FRACO trava o jogo -> no agarrao só deve aceitar MEDIO/FORTE.
   Pode regravar a ROM4 sem problema.

## Causa do travamento (diagnostico estatico; MAME 0.264 NAO reproduz)
A mascara do AGARRAO no catalogo e 0x14 (so bit2/bit4 = MEDIO/FORTE) - todos os 16.
`rev_pick_v11`, forca pedida FRACO(0): `1<<0 & 0x14` = 0 -> fallback com ordem (-2,+2,-4,+4):
o guard 'ficou negativa' usava `bcs.s`, é o `add.b` NUNCA seta C num resultado negativo
(%d3 vira 0xFFFE). Cai entao em `lsl.w %d3,%d4` com contagem 0xFFFE = INDEFINIDO no 68000
(MAME da 0 e por isso o injw medido ficou limpo: 0xDDFF = frente+MP). Em hardware/CPUs
estritas o byte de botao sai lixo -> `rev_inject_mask_v13` indexa `rev_inj_botoes_v13` fora
da tabela e pressiona bits invalidos. So acontece com FRACO + candidata cuja mascara não tem
bit 0, ou seja, SO NO AGARRAO - bate com o relato.
FIX (V17E, aplicado em tools/rev_engine_v11.inc pelo script tools/patch_v17e_v18_engine.py):
(a) `bmi.s` no guard + `bge.s` no teto (comparacoes com sinal);
(b) clamp: se REV2_KIND==1 e REV_STR<2 -> REV_STR=2;
(c) `cmpi.w #2,%d1 / bls / senão moveq #1` no indice da tabela de botoes;
(d) FORCA no modo FIXO: candidata agarrão lista só MEDIO<->FORTE;
(e) GOLPE mudando para o agarrão com FORCA==0 -> FORCA=2.
Sonda: reversal_impl/mame_v18_thrf.lua + run_v18_thrf.sh {ok,ff,fa} (logs qa/v18/thrf/<m>/log.txt).
Sempre 0 TRAVADO no MAME 0.264, mas ff/fa mostram injw correto (MP) -> reproduzir so em HW.

## Handler de input real (desassembly confirmado, linhas 310930+ do disasm_all.txt)
0E9956 movew %a5@(134),%a5@(136) / 0E995C movew %a5@(138),%a5@(140)  (atual->anterior)
0E9962 movew 0x804020,%d3 | 0E9968 notw %d3; lsrw #8; lsrw #4; andib #4  -> HK P2 em %d3 bit2
0E9972 movew 0x804000,%d0 | 0E9978 notw %d0; movew %d0,%d2; lsrw #8; moveb %d0,%a5@(139)
                                                        ; moveb %d2,%a5@(135)
0E9986 movew 0x804010,%d0 | 0E998C notw %d0; movew %d0,%d2; andiw #7 -> %a5@(134) (P1)
                          ; andiw #48,%d2; lsrb #4; orb %d3,%d2; moveb %d2,%a5@(138) (P2)
0E99A4 lea %a5@(-32768),%a0 ; laco dos 16 objetos em 0xFF0000
ROM4 (sfxjd.04a, cobre 0x80000..0xFFFFF, chips em word-swap) JA salta para o payload:
  0E9972 -> jmp 0x380C38 (training_core_input_gate) ; 0E9986 -> jmp 0x380C56
  (training_core_aux_input_gate). Tabela FIXED do builder = 0x380000 wrapper,
  0x380BB2 stun, 0x380C04 input, 0x380C1E aux, 0x380C38 core, 0x380C56 core-aux.
  -> falta só o IN2: patcheia-se 0xE9962 (6 bytes exatos 3639 0080 4020) com
     jmp gh_v18_gate_in2_v18 (endereco dinamico, igual ao hook da ROM3).
CONSEQUENCIA IMPORTANTE: a reproducao não precisa do caminho nao-validado de escrever
espelhos; ela usa os MESMOS gates que ja movem o boneco no agarrão de reversao.

## V18 implementada (andamento)
- tools/ghost_v18.inc (NOVO): cabecalho 0xFF3000..0xFF301F (MAGIC 0x4748, STATE, FLAGS bit0
  = LOOP (default SIM), ERR, BANNER, LEN, POS, CAP=9368, SEQ, SEEN, COIN, CTIMER, FRESH,
  FACE, SET0/1/2, SCRATCH, GUARD) + buffer 0xFF3020..0xFF794F, canario 0x4748 em 0xFF794E.
  Rotinas: gh_v18_tick_v18 (chamado no topo de rev_engine_v11; init/canario, SEQ++, so age
  com global 0x000A, para se MENU_OPEN, maquina de borda de ficha 1a/2a com janela 45f,
  limpa REV_ARM/EPISODE/WINDOW/INJCNT enquanto grava/toca), gh_v18_gate_in2_v18 (reproduz o
  move.w original; 1 gate por frame via SEQ/SEEN; GRAVANDO le %a5@139/%a5@138 -> buffer com
  direcao RELATIVA; TOCANDO avanca POS, no fim: LOOP? volta a 0 : para; pre calcula SET0/1/2),
  gh_v18_gate_in0_v18 (andi 0x00ff + or SET0), gh_v18_gate_in1_v18 (andi 0xffcf + or SET1),
  gh_v18_gate_in2b_v18 (andi 0xbfff + or SET2), gh_v18_facing_v18/mirror_dir_v18 (troca bits
  0/1 quando o P2 esta a direita do P1 -> espelho de cross-up nas duas maos),
  gh_v18_cycle_loop_v18 / label / value, gh_v18_banner_v18 (x=0x90 y=0x30; "GRAVANDO"/"TOCANDO"
  + segundos + " LOOP"; GH_BANNER=1 faz o HUD pular as 53 etiquetas: ha 81 objetos, 20+53+6
  ja estao no limite).
- Motor: linha LOOP = id global 12, posicao relativa 6 nos DOIS modos, FORCA-do-ALEAT virou
  indice 7 (tabela .byte 4,5,7,8,9,10,12,11); contagem de linhas 8 (ALEAT, teto scroll 5) /
  7 (FIXO/DESLIGA, teto 4, clamp MENU_SEL 7->6); mapa aceita indice 7; teto da aba no .s
  base 6->7; dispatch 6->gh_v18_cycle_loop_v18 e 7->rev_cycle_fmode_v15.
- Builder: tools/patch_builder_v18_ghost.py (patches 10..14, gates IN0/IN1, linha do menu,
  banner do HUD, ROM4 chip novo + romset com 3 chips substituidos + prova de que a ROM4
  mudou exatamente 6 bytes no lugar certo).
- PENDENTE: rodar o builder, QA (thrf ok/ff/fa, blk2, def, menu, bateria v15) e sonda do
  ghost (gravar/reproduzir de verdade via prensas no P2 + conferir dx/estados).

## CAUSA RAIZ VERDADEIRA DO TRAVAMENTO (23/11 03:52) - substitui o diagnostico anterior
Sonda de bissecao (mame_v18_bis.lua + run_v18_bis.sh) com leitura de registradores:
  fa_full e fa_nogate congelam IGUAIS (com e sem o gate da ROM4) => não e a V18.
  PC preso girando entre 0x382EFE e 0x382F00 = `.rev_rng_mod_reduce` de
  rev_rng_mod_v14: `sub.w %d5,%d4 / bcc` nunca pega borrow quando **%d5 = 0**.
  Caminho: rev_choose_v11 (ALEAT) -> linha 706-709 testava a FORCA pedida com
  `and.w %d5,%d3`, DESTRUINDO a mascara em %d3; quando o golpe sorteado não acei-
  tava a forca, caia em .rev_choose_str_rand contando bits de %d3 = 0 => %d4 = 0
  => modulo 0 => laco sem fim (aplicacao: 0, fired: 0, luta morre no contato).
  Reproduz 100%: ALEAT + FORCA-do-ALEAT fixa + candidata que não aceita a forca.
  O agarrão é o caso mais facil de ver (mascara 0x14 não tem FRACO), mas qualquer
  golpe sem a forca pedida travava.  O diagnostico antigo (add.b/bcs + lsl 0xFFFE)
  estava errado: os registers mostravam d3=0 e PC no laco de reducao.
CORRECAO V17F (tools/rev_engine_v11.inc, duas partes):
  (1) filtro da forca passa a usar %d2 como scratch (`move.w %d3,%d2 / and.w %d5,%d2`),
      preservando a mascara em %d3 para o contador;
  (2) rev_rng_mod_v14: `tst.w %d5 / beq .rev_rng_mod_zero` (devolve 0) e a reducao
      virou `clr.l %d0 / move.w %d4,%d0 / divu.w %d5,%d0 / swap.w / andi.l #$ffff`,
      que ainda preserva %d3 e %a1 e elimina o worst case de 65535 subtracoes com
      modulo 1 (medido antes em ~3 frames de travamento visual).
  Mantidas as mudancas uteis da V17E (bmi/bge no fallback, clamp do agarrão,
  FORCA MEDIO/FORTE no agarrão, clamp do indice de botao, linha LOOP no menu).
CRCs apos a correcao: ROM10 2E8C3FA3, ROM3 8B7BF70D, ROM4 586999A1.
Ferramenta: reversal_impl/mame_v18_bis.lua (imprime pc/sr/sp/a0..a2/d0..d3 no
congelamento), run_v18_bis.sh com V18B_OFFG (devolve os 6 bytes da ROM4) e
V18B_OFFT (NOPa o jsr do tick) - os dois juntos viraram o metodo de bissecao.

## V18G - sonda do ghost (23/11 04:03) - resultado
Modos rec|loop|cross (mame_v18_ghost.lua + run_v18_ghost.sh, logs qa/v18/ghost/<m>/log.txt):
  gravacao_fiel = 1.00  (buffer[LEN-1] == espelhos 0xFF808B/0xFF808A do frame) -> a
  gravacao captura exatamente o que o jogo leu.
  tocada: buf=20/00 -> mir=20/00, buf=01/00 -> mir=02/00 com face=1 (espelhamento
  relativo->tela OK), buf=04/00 -> mir=04/00 (agachado OK).  err=0, stall=0,
  banner=1 (HUD desenhou o aviso com os ids Boxer forcados em 0xFF87DF/0xFF8BDF).
  LOOP=SIM: wraps=1 e POS volta a 0 sem restaurar nada; LOOP=NAO: para no fim
  (STOP pos=302 len=302).  cross: GH_FACE flips=2.
  Contagem da sonda precisa de ajuste: r_ok soma 2 por amostra (dir + chute) mas
  r_tot soma 1 -> tocada_fiel=1.71.  E a tocada so e comparavel no frame em que
  GH_POS MUDA (o handler roda ~1x a cada 3 frames; logar a cada 90 frames perde a
  amostra do HK).  Proximas correcoes: medir na transicao de POS, separar
  contadores dir/chute, soltar os limiares de deslocamento (dependem do cenario:
  na tocada o P2 andou 56 porque encostou no P1 em dx=29, nao porque falhou).
## QA de menu (run_v17_menu.sh) com o layout novo: 6/8, e os 2 "ERRO" sao
expectativas desatualizadas da sonda, nao bug:
  item2_FIXO_sem_volta esperava teto 5; com a linha LOOP o teto do FIXO e 6
  (sel=6 medido, travado, sem dar volta -> comportamento correto).
  item3_ALEAT_FORCA_volta deu 0,0,0,0 porque a sonda seleciona indice 6, que agora
  e a linha LOOP; FORCA-do-ALEAT passou a ser indice 7.  Tetos novos: 6 FIXO / 7 ALEAT.
  Rodar blk2/def com `bash run_v17_blk2.sh` (sem +x).

## V18c - regressao real achada pelo QA de menu (23/11 04:15)
Sintoma medido: no ALEAT o cursor parava em 6 (esperado 7) e a FORCA-do-ALEAT
nao respondia (aleat->0,0,0,0).  NAO era expectativa velha: era bug de ROM.
Causa, no desmontado do payload (0x3830c6 .rev_rows_dummy):
  3830c8: moveq #5,%d2
  3830ca: beqw .rev_rows_win_calc     <- o cmpi.b #2,REV_MODE NAO EXISTIA
O comentario do V18 abria um bloco na linha do moveq e so fechava na linha
seguinte; o GAS nao aninha blocos de comentario, entao o `cmpi.b #2,REV_MODE`
foi literalmente engolido e nao montou.  Sem o cmpi, o beq lia o Z do moveq
(sempre != 0), o ramo de FIXO rodava ate no ALEAT e executava
`cmpib #7,MENU_SEL / moveb #6,MENU_SEL` -> 8a linha inalcanavel.
Fix: cada /* */ passa a abrir e fechar na propria linha.  Criado
tools/scan_swallowed_comments.py (varre tools/*.inc e prototypes/**/*.s por
instrucoes dentro de comentario aberto): agora 33 arquivos, 0 engolidas.
Tambem nesta passada:
  - V18b: gh_v18_cycle_loop_v18 era `bchg` puro (toggle em qualquer toque).
    Virou direcional, mesmo contrato de rev_step_v17: frente ou B1 = SIM,
    costas sozinho = NAO.  QA mediu flags 1,1,0,0 (item5_LOOP_sim_nao_fixo OK).
  - CRCs depois de V18b+V18c: ROM10 CF7C7E93, ROM3 8B7BF70D,
    ROM4 36C74664 (ROM4 mudou porque o alvo do jmp do gate do IN2 se deslocou
    com o payload maior - o ROM4 contem o endereco absoluto).
  - QA blk2/def com V18b: DEF A_guarda_dir e B_guarda_esq AGARRAES=1 com
    sem_contato=0 nas 4 fases; C_motor_parado AGARRAES=0; D_pulo_costas 0 ✓
    BLK2 RESUMO TOQUES=3 BLOQUEIO=2 AGARRAES=1 (lag 69) ✓ sem TRAVADO.

## V18d - ghost com CHUTES injetados (23/11, ~04:55)
Achado que destravou tudo: o handler de input da LUTA fica na ROM3, nao na ROM4.
Em 0x1BB4 a ROM3 le IN2 em %d0 e deriva %d3 (bit14 = HK do P2) para escrever
0xFF808A; em 0x1C2E le IN1 (LK/MK). O hook anterior (ROM4 0xE9962) e um poller
secundario de UI, por isso SET0/1/2 saiam certos na sonda e nada chegava ao
espelho dos chutes. Correcao: passo do ghost isolado em
gh_v18_gate_in2_step_v18 + stubs gh_v18_gate_in2_live_v18 (ROM3 +6 bytes em
0x1BB4, volta com jmp 0x1BBA) e gh_v18_aux_in1_live_v18 (10 bytes trocados por
jmp+2nop em .read_original_in1, mesmo tamanho, tabela FIXED intacta).
Sonda de chutes: HK fiel 1,00 (120/120), LK 0,99 (60/61).
Ghost: rec PASS, loop PASS, cross PASS (tocada 0,99; gravacao 1,00; hk/lk
100% nos frames steady; banner visto no print "TOCANDO 153"; err=0; stall=0).
Regressoes com os chips novos: menu 10/10; thrf ok/ff/fa trav=0 apply=117;
blk2 TOQUES=3 BLOQUEIO=2 AGARRAES=1 lag[69]; def A=1 B=1 C=0 D=0 com
sem_contato=0; bateria v15 voltou a produzir evidencia (6 cenarios).
CRCs: ROM10 B6569D7F, ROM3 D4D2D780 (mudou), ROM4 36C74664 (nao mudou).
Zip de entrega corrigido para levar os 3 chips em chips/.
Detalhe util: GAS monta jmp para alvo baixo como 4ef8 (4 bytes) mas para
simbolo externo usa 4ef9 (6 bytes) - foi isso que deslocou training_core_-
input_gate em +2 na primeira tentativa; o bloco substituto precisa medir
exatamente 10 bytes.

## V18e (23/11 23:33) - ghost grava o P1 + falsa alarme de paleta
- PROBLEMA 1 (cor estranha) = artefato da SONDA: ela escrevia 0xFF87DF/0xFF8BDF=0x0A
  depois que a luta ja tinha carregado os lutadores. Bisect com poke em
  reversal_impl/mame_v18_pal.lua (A banner+pulo, B só nop do bne em 0x381928,
  C rts em 0x383F10) mostrou as tres fases estranhas; refeito sem o poke, as tres
  saem normais (qa/v18/pal/montagem_pal2.png). Banner e salto de etiquetas
  inocentes; nada de ROM. Sonda agora pokea o id no frame do 2 Players Start.
- PROBLEMA 2 resolvido na ROM: gravacao amostra as PORTAS CRUZ do P1
  (0x804000/0x804010 -> not -> mascara 0x7F/0x07 -> mirror_dir(GH_FACE) -> XOR 0x03),
  GH_STATE=1 congela P1 (IN0: andi 0x00ff + ori 0x00ff; IN1: andi 0xffcf + ori 0x0007)
  e injeta SET0/1/2 no P2 em tempo real (.gh_g2_reallive cai em .gh_g2_load).
  gate_in2b e o stub vivo da ROM3 passaram a agir com qualquer estado != 0.
- Medicao: ghost rec/loop/cross PASS, gravacao_fiel 1,00 (909), tocada 0,99,
  hk 8/8|5/5|7/7, lk 5/5|4/4|3/3, bordas_fora 6/6, banner 1, err 0, stall 0,
  move_P2 rec=381, push_P1 rec=169 (knockback de apanhar do proprio boneco),
  espelhos P1 = 00/00 em toda a gravacao (mame_v18_src.lua). Kick: HK 120/120
  = 1,00 e LK 60/61 = 0,98 medidos do log. Menu 10/10. thrf ok/ff/fa sem linha
  TRAVADO (trav=0/0/1 so aponta assinatura repetida no ultimo frame). Bateria
  6 cenarios com dados: kd FIM_OK fired=9, pbtn epis=64 armed=0, guard epis=0,
  thr NOFIRE (apply=249, dx=32: o P1 nao chegou em alcance de agarrão nesta
  variante; o agarrão em si segue validado por thrf/blk2/def) - ficar de olho.
- Chips: ROM10 AFFD2906 / ROM3 CBCCA817 / ROM4 36C74664, payload 16457 B.
  Entrega regenerada + LEIA_ME com o fluxo novo + EVIDENCIA_GHOST_V18E.png.
- Armadilha nova: read_direct_u16 em porta de input devolve 0x0000; use read_u16.

## V18f (24/11) - 5 apontamentos do teste do usuario, todos tratados
Chips: ROM10 3D7130D1 / ROM3 A8287C00 / ROM4 A0CA8BCE (payload 16,6 KB).
1) idle nao grava mais 0x03 (xor removido) -> boneco parado; 2) direcional passa
a seguir o manche do P1 sem inversao (64/0 para tras no teste); 3) linha FORCA do
ALEAT pula FRACO no agarrao (passo duplo, menu 10/10); 4) maquina da ficha nao
laca mais (erro re-inicia, buffer cheio nao e erro, GH_COIN re-sincronizado) e o
menu PAUSA em vez de matar o record (gates com bypass); 5) aviso GRAVANDO/TOCANDO
agora tambem sem Boxer em campo (patch 16 do builder; provado com Ryu x Chun-Li).
Provas: reversal_impl/qa/v18f/{steps,cycle2,nobox} e qa/v18/ghost/{rec,loop,cross}
(bateria em qa/v18f/bateria.log).  Dossie: V18F_RODADA.md.

### V18f - fechamento (24/11 ~04:00)
- Build da rodada: ROM10 `3D7130D1` (mudou por causa da correção de `%d1`), ROM3
  `A8287C00`, ROM4 `A0CA8BCE`; payload 16.625 bytes; romset/zip conferem.
  **Substituído pelo build V18g abaixo** (é o que está na entrega).
- Menu **10/10** (passo duplo na linha FORCA do ALEAT + `%d1` preservado; a
  sonda foi atualizada para a sequência correta sem FRACO no agarrão).
- Bateria final em `reversal_impl/qa/v18f/bateria_final.log` (driver
  `run_v18f_final.sh`): ghost rec/loop/cross PASS com `idle_ruim=0` e `x2=64/0`,
  nobox PASS, cycle2 15 OK / 6 SKIP, thrf/blk2/def/kick/batch sem regressão.
- Traço de porta provou que as falhas restantes de ficha são pulso sintético que
  não chega a `0x804020` no MAME (SKIP), não a ROM; o tick amostra IN2 todo frame.
- Painel `EVIDENCIA_GHOST_V18F.png` regenerado e inspecionado; print do caso
  sem Boxer ficou FORA (cenário não atestável) - item 5 provado por medição.
- Dossiê: `reversal_impl/V18F_RODADA.md` (seção FECHAMENTO).

## V18g (24/11 ~04:40) - item isolado: FIXO + AGARRÃO não pode listar FRACO
- **Causa: bug meu de sintaxe.** Um `/* ... */` aberto em três linhas em
  `tools/rev_engine_v11.inc` fez o GAS montar `.rev_cycle_forca_old` sem
  `bsr.w rev_entry_v11` nem `beq.w .rev_cycle_forca_3v` (as instruções viraram
  texto de comentário). Provado na desmontagem de `payload.o` em
  `rev_cycle_forca_v11+0x30`: só `movem.l` + `cmpi.b #1,11(%a1)`. Sem `%a1`
  apontando para a entrada do catálogo, o tipo agarrão nunca era reconhecido no
  FIXO e a linha FORÇA ia pelo ciclo de três valores.
- Correção com comentário em linhas próprias + instruções de volta.
  **Chips: ROM10 `193B2AB7` / ROM3 `AA1CE86D` / ROM4 `F138CE22`** (payload
  16.633 B; CRCs mudam porque o código ganhou as duas instruções e deslocou).
- Sonda nova `mame_v18g_forca.lua` + `run_v18g_forca.sh` (fluxo real: menu, aba
  DUMMY, FIXO, linha FORÇA; índice do agarrão descoberto lendo o catálogo em
  `REV2_TBLBASE`). Medido: `agarrao[2,4,2,4,2,4] comum[2,4,0,2]` ->
  `V18G VEREDITO PASS`. Prints em `qa/v18g/` (MEDIO, FORTE e o comum com FRACO).
- Auditoria `tools/audit_comments.py` (instrução dentro de comentário aberto) em
  todos os `.inc`/`.s` e no asm gerado do build: **0 casos**.
- Bateria rerodada no build novo: menu **10/10**, v18g PASS, ghost rec/loop/cross
  PASS (`idle_ruim=0`, `x2=63/64`, `banner=1`, `err=0`, fiel 1,00), nobox PASS,
  cycle2 `pass=15 fail=1` (igual à baseline; falha é a ficha sintética no MAME),
  thrf `trav=1/0/0`, blk2/def/kick/batch sem regressão. Log:
  `qa/v18f/bateria_final.log`.
- Critério do QA de menu corrigido: os checks item3/item4 da FORÇA exigiam três
  valores para toda candidata, o que colide com a regra do agarrão. Passaram a
  usar `tipo` do catálogo (comum = FRACO/MÉDIO/FORTE; agarrão = MÉDIO/FORTE).
  A máscara `0x01` do catálogo NÃO limita a linha FORÇA: no Ken, por exemplo, as
  três variantes do CRAZY KEN são três entradas de força única.
- Notas da rodada: `reversal_impl/V18G_NOTAS.md`; dossiê com a seção V18g:
  `reversal_impl/V18F_RODADA.md`. `version` do manifesto: `V18G_AGARRAO_SEM_FRACO`.
- Próximo passo: aguardar o usuário listar o próximo bug ("vamos por partes").
  Gravação em EPROM ainda não é o momento.

## V18h (24/11 ~05:30) - ficha do ghost: parado + 1 ficha TOCA o replay; 2 fichas REGRAVA
Pedido do usuario: "apos a gravacao se eu apertar ficha ele para e nao grava novamente e nem
toca o replay anterior" + semantica exigida (loop; LOOP=NAO roda uma vez e 1 ficha repoe;
2 fichas gravam por cima quantas vezes quiser).
Causa: em PARADO o toque simples so ARMAVA a janela de 45 frames e nada acontecia quando
ela estourava. So o 2o toque dentro da janela fazia algo (regravar) - dai os dois sintomas.
Correcao em tools/ghost_v18.inc (3 pontos):
  * .gh_coin_released: janela estourada sem 2o toque, GH_STATE=0, GH_ERR=0, GH_LEN>0
    -> clr.w GH_POS, GH_FRESH=1, GH_STATE=2 (TOCANDO);
  * .gh_coin_stop: clr.b GH_CTIMER - parar nao pode virar replay armado;
  * GH_WIN_COIN 45 -> 60 frames (~1 s), porque 1 ficha agora significa "toca de novo".
**CRCs vigentes (build V18h): ROM10 D8FB43B0, ROM3 CDE92F8E, ROM4 07457AFA** (mudaram porque
o ramo novo deslocou o payload; o hook ROM3 0x782A0 segue em jmp 0x3827a6 e as sondas conferem
read_direct_u16(0x782a0)==0x4ef9). Integridade re-conferida: chips soltos == romset/ssf2xjr1d.zip
== chips/ do zip (os tres CRCs).
Sonda nova: reversal_impl/mame_v18h_flow.lua (+ run_v18h_flow.sh, saida em qa/v18h/).
Interpretador sequencial, cada toque conferido na porta 0x804020 ate 6x com hold progressivo
e Coin2 da 3a tentativa em diante. Roteiro reordenado de proposito: as medicoes de toque
simples vem primeiro (e la que os pulsos chegam), o loop longo por ultimo.
Medida final (VEREDITO true): grava, toca, uma_vez (terminou sozinha em t=151, pos=len),
replay_off (state=2, pos=24 - a correcao), para, cancela (ctimer=0), regrava (len 166 -> 15),
loop_wraps=2 em 300 frames, frames_tocando=300, err=0, MAGIC=4748 vivo. O ultimo toque
(2-replay, LOOP=SIM) perdeu os 6 pulsos na porta (in2=ffff, limitacao ja conhecida do MAME);
o mesmo auto-play com LOOP=SIM foi medido na rodada anterior (state=2, pos=23) e o ramo novo
do codigo nao le GH_FLAGS.
Bateria completa (qa/v18f/bateria_final.log, 177 linhas): ghost rec PASS (fiel 1,00/1,00,
wraps=1, push_P1 rec=0, stall=0), loop PASS (1,00/0,99), cross PASS (flips=1), v18h VEREDITO
true, nobox PASS (banner=1, len=478, err=0), cycle2 pass=17 fail=1 (unica falha = SNAP M0 da
sonda, pre-existente; antes 15/1 - duas checagens da fase C viraram OK com a janela maior),
thrf trav=1/0/0, blk2 TOQUES=2 BLOQUEIO=2 AGARRAES=2 lag[55,54], def A/B/D AGARRAES=1 e
sem_contato=0 (C motor parado = 0), menu V17M 10/10, V18g forca PASS (agarrao[2,4,2,4,2,4],
comum[2,4,0,2]), kick len=180, zero erros de script nas tres cadeias.
Docs/entrega: builder com version V18H_FICHA_TOCA_E_REGRAVA + novidade + secao no LEIA_ME
(rebuild manteve os CRCs); painel delivery/.../EVIDENCIA_GHOST_V18H_FICHA.png
(tools/montage_v18h.py); painel do ghost regerado com os CRCs novos; notas em V18H_NOTAS.md.
Observacao cosmetica (pre-existente, nao mexi nesta rodada): o aviso GRAVANDO/TOCANDO e
desenhado na linha do nome e acaba encostando na ultima letra de M.Bison. Candidato a
proxima rodada se o usuario quiser (mudar o banner 8 px para baixo / encurtar o nome).

## V18i — ghost com anti-rebote, duas metades e desfazer (25/11/2026)

Build vigente (inalterado desde a aplicacao do `ghost_v18.inc` da V18i): ROM10 `F2F18566`,
ROM3 `6956863B`, ROM4 `9D58118E`; payload 16931 B; hook da ROM3 em `0x782A0` = `jmp 0x3827a6`.
Os quatro rebuilds posteriores foram so de TEXTO (LEIA_ME/MANIFESTO) e os CRCs continuaram
identicos; chips == conteudo de `romset/ssf2xjr1d.zip` == conteudo do zip de entrega
(conferido por CRC32).

O que a V18i mudou no ghost: `GH_DBNC=12` (`GH_XDBNC` `0xFF7944`), duas metades de buffer
`GH_HALF=4664` (`GH_XBASE` `0xFF7940`, `GH_XPLEN` `0xFF7942`), `GH_MINREC=45` com
`.gh_coin_undo` (desfaz gravacao curta e toca o record anterior) e janela `GH_WIN_COIN=75`.
Aceitacao: `V18I ACEITACAO VEREDITO true` + `SESSAO_LONGA VEREDITO=True`
(`qa/v18i/aceitacao_total.log`; S8 = 5 replays sem loop numa execucao so, S9 = 4 replays em
loop numa execucao so, 0 toques perdidos, err=0). cycle2 21/0. Detalhes em `V18I_NOTAS.md`.

Aviso de bancada: sessoes longas no MAME exigem `-nocoin_lockout` (o driver mascara a IN2
depois de ~9 fichas acumuladas; nao e comportamento da ROM).

## Estado atual (rodada V18j — 25/11/2026)

Build vigente: **V18J_FICHA_PLIM_PLIM** — ROM10 `F824D954` / ROM3 `6956863B` / ROM4 `9D58118E`.
Mudou só o anti-rebote da ficha: `GH_DBNC` 12 → 3 frames, porque 12 engolia o duplo toque
rápido (PLIM-PLIM) e o ghost tocava em vez de gravar. Regras: PLIM-PLIM grava, par espaçado
(≤75 frames) grava, 1 toque toca/para, gravação <45 frames + ficha desfaz.
Aceitação: `V18I ACEITACAO VEREDITO true` + `V18J CADENCIA VEREDITO=True`
(`reversal_impl/qa/v18i/aceitacao_total.log`), sem regressão no resto da bateria
(`reversal_impl/qa/v18f/bateria_final.log`; cycle2 21/0 com pares de 8 frames).
Entrega: `delivery/avalaunch_v11_reversal_pilot/` com `LEIA_ME_V11.txt` (seção V18j),
`MANIFESTO_V11.json` (versão V18j), `EVIDENCIA_GHOST_V18J_FICHA.png`,
`SSF2X_V11_REVERSAL_PILOT.zip` e o kit Windows completo reempacotado
(`SSF2X_TREINO_V18I_KIT_COMPLETO.zip`, 108,2 MB, md5 `346a8b37b6ef0404cbacae185aca1527`,
com os chips V18j e a sonda de boot usando par rápido). Dossiê da rodada: `V18J_NOTAS.md`.
Próximo passo combinado: esperar o teste real do usuário e perguntar o próximo bug.
## Estado atual (rodada V19 - 25/11/2026)
Build vigente: **V19_SEM_SLOW_DOWN** - ROM10 `ADFEC19D` (payload 16947 B) / ROM3 `6956863B`
(inalterada desde a V18) / ROM4 `F7CD4133` = **arquivo original do dump do usuario**
(`roms_avalaunch/sfxjd.04a`, byte-identico). Para a placa: gravar so ROM3 + ROM10.

Causa do slow down no record/replay (prova por bisect em tempo de execucao, sem rebuild): o
gate de 6 bytes posto na ROM4 em CPU `0x0E9962` (`jmp 0x383e52`) nao estava no poller da LUTA e
sim num poller secundario de UI, visitado muitas vezes dentro do mesmo quadro; cada visita
pagava `bsr gh_v18_gate_in2_step_v18` (movem de 6 registradores + testes). Isso comia ~19% do
tempo de maquina do 68000: o jogo estourava o deadline do quadro e perdia tick - fps de VBlank
inteiro (7,49 -> 7,42 maq/s de host) e jogo lento, exatamente o que o usuario mediu.

Conserto: builder nao patcheia mais a ROM4; o stub vivo da ROM3 (`gh_v18_gate_in2_live_v18` em
0x383fd4) passou a testar `GH_STATE` e `GH_SEQ/GH_SEEN` **antes** de chamar o passo.

Medidas no chip novo (mesma sonda, mesma maquina, sem nenhum contato - vida 127->127):
* relogio do round (0xFF8DCE), VBlanks por decremento: sem ghost 23,33 | gravando **22,58** |
  tocando **22,58** | variante 22,50  (antes: 26,92 / 25,93).
* teste do usuario (5 s de LP spam, parar, pular, ativar replay): ar do pulo 39,39,39,40 sem
  ghost | **40,40,40,40 tocando** | 39,39,40,39 parado | 40,41,40,41 tocando de novo
  (antes: 48,48,48,48 e 44,48,48,48).
* velocimetro novo (frames de ghost por quadro de tela): **1,00** sem o gate vs 0,70 com o gate.

Equivalencia funcional provada (mesma gravacao de 12 pressoes de HK, tocada com gate OFF e ON):
o P2 roda os mesmos scripts de animacao de ataque (14F4/150C/1524/153C/1554/156C/1494/14AC/
14C4/14DC) - 62 frames de ataque por 100 de ghost gravando, 54 sem gate, 63 com gate; P1 entra
em hitstun nas duas tocadas. Quem escreve o espelho dos chutes (0xFF808A) e o poller da LUTA em
ROM3 0x1BB4, nao o da ROM4.

Bateria no chip V19: `V18I ACEITACAO VEREDITO true`, `V18J CADENCIA VEREDITO=True`,
`SESSAO_LONGA VEREDITO=True`, NOBOX PASS, menu V17M 10/10, FORCA V18G PASS, kick len=200 dbnc=0,
thrf trav=1, blk2 TOQUES=2 AGARRAES=2, def A/B/C/D sem_contato=0, `V18CY pass=21 fail=0 /
RESULTADO PASS`, ghost rec/loop/cross **PASS** com `PRESSOES hk=3/3 lk=3/3`.
Os 3 FAIL que apareceram na bateria anterior eram da clausula `hk_ok/hk_tot` do probe, que
contava frames do espelho em vez de pressoes: em velocidade cheia a fase de leitura do byte de
chutes varia entre toques. A clausula foi reescrita para contar **pressoes** (runs >= 4 frames
com tolerancia de +-2 frames) e ganhou teste unitario (`mame_v19_unit.lua`, 6 casos,
`V19UNIT VEREDITO true`) -inclusive dois casos que reprovam de proposito (pressao sumida e
deslocamento de 8 frames sem compensacao).

Entrega: `delivery/avalaunch_v11_reversal_pilot/` - `LEIA_ME_V11.txt` (V19), `MANIFESTO_V11.json`
(`V19_SEM_SLOW_DOWN`, `rom4_state pristine dump file`), `SSF2X_V11_REVERSAL_PILOT.zip`
(ADFEC19D/6956863B/F7CD4133, identico ao `romset/ssf2xjr1d.zip`), painel
`EVIDENCIA_V19_SEM_SLOW_DOWN.png` (1660x1900) e kit Windows completo novo
`SSF2X_TREINO_V19_KIT_COMPLETO.zip` - 108.202.522 B, md5 `f552f8ee52c69085127f66e23c4f610e`,
com `MEDIR_SLOWDOWN.bat` + `ferramentas/v19_medidor_slowdown.lua` (validado: ROM10 carregada,
hook_rom3=0x4ef9, GRAVANDO 22,5 = VELOCIDADE CHEIA). Dossie: `V19_NOTAS.md`.
Proximo passo combinado: rodar na placa/kit e perguntar o proximo bug.

## V20 (26/11) - HUD do ghost fora do Boxer, etiquetas preservadas, barras de stun

Chip final: ROM10 `ssf2xjdi_training.10` CRC **CCEC037E** (524288 bytes,
0x380000); ROM3 **6E31903B**, ROM4 **F7CD4133** inalteradas nesta rodada.
Kit: `delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V20_KIT_COMPLETO.zip`
(108.206.599 bytes, md5 e05038120d713cdc0995d8a5e58aa3ab).

Feito e validado (detalhes em `reversal_impl/V20_NOTAS.md`, blocos 13..17):
1. "GRAVANDO"/"TOCANDO" desenhado por bloco proprio fixo (GH_BN_BLOCK /
   GH_BN_BANK2, 20 registros, slots 152..171) - aparece **com HUD ligado e
   desligado** e **sem o Boxer em campo** (v18_nobox `banner=1`).
2. Blink de 7 quadros sanado: rajadas **16/16** (Dx gravando com HUD 275..276 px,
   Ex tocando com HUD 242 px, Fx/Gx tocando sem HUD 242 px, Cx gravando sem HUD
   265 px) e `ruinfotos=-` em todos os cenarios; etiquetas continuam
   990..1007 px com HUD ligado (antes sumiam) - patch 17 nao injeta mais o `jsr`
   antes das etiquetas e o patch 19 reordena: etiquetas -> `jsr gh_v20_bars_v20` ->
   `bsr.w clear_overlay_tail` -> `jsr gh_v18_banner_v18` -> `rts`.
3. Duas barras por lado (como o medidor ST / contador CN do script do POF),
   `tools/v20_hud_stun.inc`: ST enche de 3 em 3 pontos de sombra (cheio 24 ~=
   dizzy 24..28), CN e a janela/link (cheio 88, cai 1/quadro e zera ST ao zerar).
   Medicao pixel a pixel (`reversal_impl/measure_bars_v23.py`): com sombra forcada
   sm=21/sl=64 acendeu **7/1/8 em ST** e **5/3/8 em CN** nos dois lados.
   STUN NUNCA continua somando os golpes reais - e isso que faz as barras viverem.
4. Numeros colados nos nomes dos golpes (passo 19) e espacamento menor.
5. Sem slow down: vivo 35,44 / gravando 36,36 (1,026) / tocando 36,27 (1,023) /
   parado 36,06 quadros por segundo de medidor (`mame_v20_speed2.lua`).
6. Bateria `tools/qa_v20_battery.sh` inteira no chip final => rc=0 em 9 sondas;
   ghost rec/loop/cross `gravacao_fiel=1.00 tocada_fiel=1.00` e flow2
   `gravacoes=7 tocadas=21 paradas_por_ficha=6 wraps=0 err=0`, `rebote=True
   duplorapido=True`.

Pendencia honesta: o `VEREDITO` do `flow2` ainda sai `false` so por causa do
`desfazer=False` - descompasso de ~100 quadros entre os flancos que a **sonda**
ve, nao da ROM (a regra de gravacao < GH_MINREC=45 descartada ja foi vista no
mesmo chip: "gravacao de 30 frames desfeita, voltou len=169 base=0 e tocou").
Documentado em V20_NOTAS bloco 16c.

Pegadinhas operacionais desta rodada:
* MAME 0.264 com `SDL_VIDEODRIVER=dummy` + `-video soft` trava **antes** do
  autoboot; com `-video none` roda e o snapshot da tela funciona (384x224).
* `-seconds_to_run` conta tempo **emulado**.
* flow2/qa precisam de `-nocoin_lockout` (credito no teto congela IN2 0x804020).

## V21 - fechamento da rodada (2026-11-26)

* Build final: ROM10 **0DC08E2A** (payload 17694 B), ROM3 6E31903B, ROM4 F7CD4133.
  Kit: windows_v21_build/... e delivery/.../SSF2X_TREINO_V21_KIT_COMPLETO.zip
  (md5 bdf614638ef40ea49041be327524581a, 29 arquivos).
* Trilha da barra: attr **0x0009** (0x1109 nao pintava nada no tile 0xF270).
* A/B com a sonda 33 nos chips V20 (CCEC037E) e V21 (0DC08E2A): os dois conectam
  golpes de verdade e chegam em pico de medidor 29 (limite da tabela 30); ambos
  comecam a luta no quadro 3457 e avancam ate t=3600 nos mesmos 120 s emulados
  => sem custo extra de quadro na V21 e sem regressao de jogabilidade.
* Regra do stun confirmada no log (nada injetado): medidor sobe de 1 em 1 e cai
  a ZERO quando o cronometro (+0x5C) expira antes do proximo golpe
  (8->10->0, 8->11->0, 8->16->0, 8->18->0).  E por isso que dizzy isolado e raro:
  precisa de combo, exatamente como o usuario descreveu.
* Sondas que NAO servem mais neste ambiente: mame_v18_ghost.lua e a bateria
  (qa_v21_battery.sh) - o boot delas para no demo de attract (x1/x2 viram 0 e
  GH_STATE nunca liga) nos DOIS chips; a sonda 44/45 mostra que o START precisa
  ser re-pressionado ate a partida real.  Nada indica defeito da ROM.
* Escrita em 0xFF88AA (cronometro) a cada quadro IMPIME golpes no vazio: a sonda
  42 fez isso e nao conectou nada.  Nao usar esse truque em sonda de stun.
