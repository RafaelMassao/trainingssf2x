# V18d - investigação do chute não injetado (23/11, 04:29)

Estado dos chips nesta hora: ROM10 CRC32 **CF7C7E93**, ROM3 **8B7BF70D**, ROM4 **36C74664**
(payload 16301 B; romset `delivery/avalaunch_v11_reversal_pilot/romset/ssf2xjr1d.zip` já regenerado).
Textos do builder já atualizados (V17e/V17f causa real + V18b/V18c) sem mudar o payload.

## QA já medido com esses chips
- **menu (run_v17_menu.sh): 10/10 OK** - teto 6 no FIXO, 7 no ALEAT sem dar volta, GOLPE e
  FORCA voltam no mesmo valor, FORCA-do-ALEAT 1->2->1->0, USAR 7F->3F->7F,
  LOOP SIM/NAO nos dois modos (GH_FLAGS 1,1,0,0).
- **thrf ok/ff/fa**: 1501 frames, `trav=0`, apply=117, `injw=DDFF`, `str=2` no ALEAT com
  FORCA=FRACO => correção V17F continua valendo, sem travamento.
- **blk2**: TOQUES=3 BLOQUEIO=2 AGARRAES=1 lag 69, sem TRAVADO.
- **def**: A_guarda_dir AGARRAES=1, B_guarda_esq AGARRAES=1, C_motor_parado 0,
  D_pulo_costas 0, `sem_contato=0` em todas as fases.
- **ghost (mame_v18_ghost.lua, métrica nova por transição de POS + busca de deslocamento)**:
  `gravacao_fiel=1.00`, `tocada_fiel=0.98` (melhor deslocamento sh=-1), banner=1, err=0,
  stall=0, wraps=1 no LOOP, STOP no LOOP=NAO, flips=2 no cross-up.
  **FALHA REAL: HK 0/6 e LK 0/4~0/5** - nenhum chute injetado aparece em 0xFF808A.
  Direção e socos (0xFF808B) são injetados certinho (`buf=01 -> mir=02` com face=1).

## Cadeia real de input na ROM4 (desmontada, ROM4 = CPU 0x80000..0xFFFFF)
```
0xE9956  move.w %a5@(134),%a5@(136)     ; P1 chutes: espelho -> anterior
0xE995C  move.w %a5@(138),%a5@(140)     ; P2 chutes: espelho -> anterior
0xE9962  move.w 0x804020,%d3            ; IN2  <-- NOSSO HOOK (jmp 0x383CA0, gate do ghost)
0xE9968  not.w %d3 / lsr.w #8 / lsr.w #4 / andi.b #4,%d3    ; %d3 = bit2 (HK P2), 0 ou 4
0xE9972  jmp 0x380C38                   ; IN0 (era move.w 0x804000,%d0)
0xE9978  not.w %d0 / move.w %d0,%d2 / lsr.w #8,%d0
0xE997E  move.b %d0,%a5@(139)           ; MIRRORB = direção+socos P2  (0xFF808B)
0xE9982  move.b %d2,%a5@(135)           ; P1
0xE9986  jmp 0x380C56                   ; IN1 (era move.w 0x804010,%d0)
0xE998C  not.w %d0 / move.w %d0,%d2 / andi.w #7,%d0 / move.b %d0,%a5@(134)
0xE9998  andi.w #0x30,%d2 / lsr.b #4,%d2 / or.b %d3,%d2
0xE99A0  move.b %d2,%a5@(138)           ; MIRRORA = chutes P2 (0xFF808A)
0xE99A4  lea %a5@(-32768),%a0 / move.w #15,%d0 ...
```
Leituras das portas encontradas em TODOS os chips 512K (varredura de padrão):
- sfxjd.04a: IN2 em 0xE9964 (= 0xE9962, instrução) - **única** na ROM4.
- sfxjd.03c (janela 0x100000..): IN0 em 0x1001B6, 0x10D50E, 0x1138FE; **IN2 em 0x101BB6,
  0x1087AE, 0x1088AA** - três leituras de IN2 que NUNCA passam pelo nosso gate.

## Estado dos gates no payload montado
- `gh_v18_gate_in2_v18 = 0x383CA0` (ROM4 jmp para cá; reproduz `move.w 0x804020,%d3`,
  calcula SET0/1/2 e termina com `bsr gh_v18_gate_in2b_v18 / rts`)
- `gh_v18_gate_in0_v18 = 0x383DEE` chamado por `read_held_p2_input_v8` (0x381EB2,
  `jsr` depois de `jsr rev_p2_input_v13`) => MIRRORB injeta ✓
- `gh_v18_gate_in1_v18 = 0x383E06` chamado em `.read_core_in1` (0x380C6E) antes de
  `jmp 0xE998C` ✓ - e a rotina em 0x380C56 checa `EXIT_GUARD` e cai em `.read_core_in1`
- **0x380C2E `.read_original_in1`** (atingida por `training_aux_input_gate` em 0x380C1E,
  que volta em `jmp 0x1C2C`): lê IN1 **CRUA, sem gate do ghost** <- suspeita principal
- `training_input_gate_v8` = 0x381E86 (hook 0x380C04) ainda não desmontada nesta nota
- `gh_v18_gate_in2b_v18` = 0x383E1E (`andiw #$bfff,%d3 / orw GH_SET2,%d3`) - aritmética
  conferida byte a byte no desmontado, está correta
- GH_SET0/1/2 = 0xFF3014/16/18, GH_SET3 ainda não existe (livre 0xFF301A)

## Medições da sonda nova (mame_v18_kick.lua, log qa/v18/kick/log.txt)
GRAVANDO (HK físico pressionado):
`raw=FFFF/FFFF/BFFF  mir=00/04` => IN2 bit14=0 = apertado, MIRRORA=04 ✓ gravação ok
`set=0000/0000/0000` (em rec os SET* ficam zerados, nem são usados) ✓
TOCANDO (record tinha HK apertado):
`buf=00/04  set=FF00/0030/0000  raw=FFFF/FFFF/FFFF  mir=00/00`
=> GH_SET2=0000 (apertado, correto), GH_SET0=FF00 (dir+socos soltos... mas MIRRORB mostra
o valor injetado do passo anterior), GH_SET1=0030 (LK/MK soltos, correto),
mas MIRRORA continua 00. `seq`/`seen` avançam 1 a cada 3 frames nesse site.

## Hipóteses, em ordem de probabilidade
1. **MIRRORA da luta vem do caminho auxilia**r (0x380C1E/0x380C2E `read_original_in1`,
   e as leituras de IN2 em 0x101BB6/0x1087AE/0x1088AA), que nunca passa pelos gates do
   ghost.  O caminho 0xE9962..0xE99A0 (nosso hook) roda ~1x/3 frames - provavelmente é o
   laço de UI/teste, não o leitor por frame da luta.  Isso bate com: socos/direção
   injetados (esses vêm por 0x381E8E/`training_core_input_gate_v8` que é chamado pelo
   hook 0xE9972 e é o caminho vivo) e chutes não.
2. Fix candidato A (barato, sem mexer em mais ROM): no gate do IN1 também forçar
   `%d3 = 0 ou 4` (novo byte GH_SET3 em 0xFF301A), pois 0xE999E usa exatamente `%d3` já
   normalizado.  Não resolve se a escrita viva for do caminho auxiliar.
3. Fix candidato B: inserir `jsr gh_v18_gate_in1_v18` também em `.read_original_in1`
   (0x380C2E) e criar gate para as leituras de IN2 do ROM3 (0x101BB6/0x1087AE/0x1088AA) -
   exige patch de 6 bytes em ROM3 (já é chip substituído, ok) ou hook pelo payload se o
   endereço couber em `jsr` absoluto (sim, 6 bytes).
4. Fix candidato C (mais robusto, menos ROM patch): forçar os **espelhos** 0xFF808A/8B
   depois que o jogo os escreve - precisa de um ponto de hook posterior (0xE99A4 é `lea`,
   4 bytes; dá para usar o `training_pre_irq_v7`/tick? tick roda antes do handler, não
   depois) - por isso ainda não é o preferido.

## Arquivos desta hora
- `tools/scan_swallowed_comments.py` (novo) - varre .inc/.s por instrução devorada por
  comentário aberto do GAS (33 arquivos, 0 ocorrências).
- `reversal_impl/mame_v18_kick.lua` (novo) - diagnóstico cru: buffer x SET x portas x
  espelhos x SEQ/SEEN.
- `reversal_impl/mame_v18_ghost.lua` - métrica reescrita: compara na transição de GH_POS,
  guarda arrays esperado/obtido e varre deslocamentos -1/0/+1 (best), exige best>=0.97 e
  HK/LK >=90% no melhor deslocamento.
- `reversal_impl/mame_v17_menu.lua` - expectativas V18: teto 6 FIXO / 7 ALEAT,
  FORCA-do-ALEAT no índice 7, check novo `item5_LOOP_sim_nao_fixo/aleat`.
- `tools/ghost_v18.inc` - `gh_v18_cycle_loop_v18` virou direcional (frente/B1=SIM,
  costas=NAO; %d0 é a máscara de teclas, %d1/%d2 preservados).
- `tools/rev_engine_v11.inc` - `.rev_rows_dummy` com o `cmpi.b #2,REV_MODE` de volta
  (comentário multilinha o devorava).

---

# RESOLVIDO NA MESMA RODADA (V18d)

Causa raiz confirmada desmontando a ROM3: o poller que a LUTA usa comeca em
0x1BB4 (le IN2 em %d0 e deriva %d3 = HK com tres lsrw + andi.w #4, escreve
0xFF808A em ~0x1C40) e em 0x1C2E le IN1. O hook feito antes (ROM4 0xE9962)
pertence a um poller secundario de UI: ele calculava GH_SET0/1/2 certos
(sonda: set=FF00/0030/0000) mas quem escreve o espelho dos chutes e a ROM3,
que nunca chamava gate nenhum. O caminho do IN1 ja era hookado (0x1C26 ->
0x380C1E) porem caia em .read_original_in1, que le a porta CRUA.

Correcao, em 3 edicoes:
1) ghost_v18.inc: o passo do ghost saiu de dentro do gate da ROM4 e virou
   gh_v18_gate_in2_step_v18 (0x383CB0), protegido por GH_SEQ vs GH_SEEN (roda
   uma vez por frame, nao duas). O gate da ROM4 ficou com 4 instrucoes e a
   ROM4 NAO mudou de CRC.
2) gh_v18_gate_in2_live_v18 (0x383DF4): reproduz os 6 bytes de 0x1BB4, roda o
   passo, aplica GH_SET2 em %d0 somente com GH_STATE==2 e devolve com
   jmp 0x1BBA. ROM3 ganha +6 bytes em 0x1BB4 (3039 00804020 -> 4ef9 00383df4,
   conferido no chip gerado).
3) gh_v18_aux_in1_live_v18 (0x383E24): reproduz move.w 0x804010,%d0, chama
   gh_v18_gate_in1_v18 e jmp 0x1C2C. Em .read_original_in1 os 10 bytes
   originais (movew 6 + jmp 4ef8 4) viraram jmp ao stub (6) + 2 nop (4):
   mesmo tamanho, entao os 6 enderecos da tabela FIXED continuam iguais
   (asserido no build). Campo novo GH_LIVE=0xFF301A, dentro dos 32 B do
   cabecalho; buffer segue comecando em 0xFF3020.

Criterio da sonda ajustado com justificativa: cada janela de chute gravada tem
12-13 frames e o espelho e lido no frame_done, um poll depois da injecao, o
que custa 1 frame na entrada e 1 na saida de cada pressa em qualquer
deslocamento (sh=-1/0/+1 nao resolve borda). HK/LK passaram a ser medidos nos
frames steady e o log imprime quantas bordas ficaram fora.

Medicao final:
- sonda de chutes: HK fiel=1,00 (120/120), LK fiel=0,99 (60/61), MK 1,00
  (sem amostra), mir=00/04 nos frames esperados.
- ghost rec PASS (910 amostras, gravacao 1,00, tocada 0,99, hk 6/6, lk 4/4,
  bordas_fora 6/6, banner 1, err 0, stall 0, stop true)
- ghost loop PASS (wraps=1, hk 6/6, lk 5/5)
- ghost cross PASS (flips=4, wraps=1, push_P1 play=142, move_P2 play=72)
- menu 10/10; thrf ok/ff/fa trav=0 apply=117; blk2 TOQUES=3 BLOQUEIO=2
  AGARRAES=1 lag[69]; def A=1 B=1 C=0 D=0 sem_contato=0 em todas as fases.
- bateria run_v15_batch.sh voltou a gerar evidencia (6 cenarios, BATCH_DONE com
  dados): kd fired=8, grab fired=8, frc fired=10, pbtn epis=98 armed=0,
  guard epis=0 armed=0, thr apply=174 - ou seja, o "BATCH_DONE" mudo de antes
  era erro de especificacao no call, nao da ROM. O bug real do script e que
  cat "$BLK"/*.txt estoura quando um cenario falha; nao aconteceu nesta rodada.
- Print confirmado: "TOCANDO 153" e "GRAVANDO ..." em
  delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18D.png

CRCs da entrega V18d: ROM10 B6569D7F, ROM3 D4D2D780 (mudou: +6 bytes em
0x1BB4), ROM4 36C74664 (inalterado vs V18c, porque o alvo do jmp nao se
moveu). Zip de entrega agora carrega os 3 chips em chips/ (faltava o 04a).
