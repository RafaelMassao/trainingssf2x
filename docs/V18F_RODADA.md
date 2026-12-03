# V18f - 4 apontamentos do usuario (24/11 00:22) e plano de correcao

## Estado de partida (V18e, entregue e validada)
- Chips: ROM10 AFFD2906 / ROM3 CBCCA817 / ROM4 36C74664; payload 16457 B.
- Ghost rec/loop/cross PASS: gravacao_fiel 1,00 (909 amostras), tocada 0,99,
  hk 8/8|5/5|7/7, lk 5/5|4/4|3/3, bordas_fora 6/6, banner 1, err 0, stall 0,
  move_P2 rec=381, push_P1 rec=169. Kick HK 120/120=1,00, LK 60/61=0,98.
  Menu 10/10. thrf ok/ff/fa sem TRAVADO. Bateria: kd FIM_OK fired=9,
  pbtn epis=64, guard epis=0, thr NOFIRE (apply=249 dx=32, P1 fora de alcance).
- Cor estranha dos prints = artefato da sonda (poke de 0xFF87DF/0xFF8BDF depois
  da carga da luta). Comprovado por bisect (mame_v18_pal.lua): sem o poke, as
  tres fases saem normais. Sonda hoje pokea no frame do 2 Players Start.

## ITEM 1 - FORÇA não pode oferecer FRACO quando o golpe é AGARRÃO
Ja existe clamp em dois lugares (tools/rev_engine_v11.inc):
  rev_cycle_forca_v11  (linha FORCA, id 10): se a candidata tem kind==1
     (11(%a1)==1) so alterna 2<->4  (linhas ~1100-1121)
  rev_cycle_golpe_v11  (linha GOLPE, id 9): ao virar agarrao, se REV2_FORCA==0
     poe 2  (linhas ~1054-1063)
FALTA: a linha **FORCA do ALEAT** (rev_cycle_fmode_v15, chamada com MENU_SEL=6,
id 11) aceita 0 (FRACO). Como o sorteio pode cair no agarrão, o FRACO aparece e
é exatamente o caso que travava o jogo.
CORRECAO:
  (a) em rev_cycle_fmode_v15: se o resultado for 0 (FRACO) e houver candidata
      kind==1 habilitada no pool (REV2_POOL / USAR), pular para 2 (MEDIO);
  (b) cinto de seguranca no sorteio (rev_pick_v11 / resolucao de forca em
      ~801): se a candidata sorteada for kind==1 e a forca pedida for 0, usar 2.
Códigos de força: 0=FRACO, 2=MEDIO, 4=FORTE (REV2_FORCA 0x00ff7ac7).

## ITEM 2 - ao começar a gravar, o boneco anda sozinho (deve ficar neutro)
## ITEM 3 - direção: apertar direita no meu manche => P2 vai para trás
Causa unica: no bloco GRAVANDO de gh_v18_gate_in2_step_v18 (tools/ghost_v18.inc
~linha 216+) eu aplico `eori.b #0x03,%d0` SEM Condicao depois de
gh_v18_mirror_dir_v18. Consequencias medidas:
  * neutro (porta crua 0x00 apos not/mascara) vira 0x03 gravado;
  * na tocada 0x03 -> not -> SET0=0xFC00 -> OR na porta => bits 8 e 9
    (direita e esquerda do P2) FORCADOS como apertados (ativa-baixo)
    => o boneco anda sozinho (para tras/lado depende do lado da tela) ✓✓✓
  * o XOR tambem inverte a semantica do direcional.
CORRECAO: remover o `eori.b #0x03` e manter apenas gh_v18_mirror_dir_v18
(converte tela->relativo com GH_FACE do boneco; so mexe quando ha exatamente
um bit de direcao, entao neutro fica 0x00). Com isso:
  * neutro gravado = 0x00 -> SET0 = 0xFF00 = todos os bits soltos => parado ✓
  * P1 aperta direita, boneco de frente para a esquerda (GH_FACE=1):
    gravado = swap(0x01) = 0x02 (costas relativas); na tocada com GH_FACE=1
    devolve 0x01 = direita na tela => o P2 vai para tras ✓✓ exatamente o que o
    usuario pediu (item 3) e continua espelhando sozinho no cross-up.
Prova a acrescentar na sonda: durante a gravacao, x2 nao muda enquanto nenhum
botao e apertado, e ao segurar P1 Direita o x2 AUMENTA (mesma direcao de tela).

## ITEM 4 - grava uma vez e depois não grava/toca de novo (mais crítico)
Leitura da maquina (gh_v18_coin_v18, ghost_v18.inc ~126-180):
  parado + 1a ficha   -> arma janela GH_CTIMER=45
  janela + 2a ficha   -> GRAVANDO (clr LEN/POS; checa canario, se GH_ERR!=0 ABORTA)
  GRAVANDO + ficha    -> TOCANDO
  TOCANDO + ficha     -> PARADO
  e em gh_v18_tick: se MENU_OPEN, forca GH_STATE=0 e GH_CTIMER=0 sem mexer GH_COIN.
Suspeitos (precisam de reproducao, nao dá pra resolver de cabeça):
  (i  ) GH_ERR pegou (canario estourou, ex. gravacao > 9368 frames ou escrita
       indevida em 0xFF794E) e nunca e limpo de novo: so gh_v18_init_v18, que
       so roda se MAGIC 0x4748 se perder => ghost morto ate desligar ✓✓✓
       PROVAVEL: ao encher o buffer o codigo faz clr.w GH_LEN + STATE=2 mas
       NAO seta GH_ERR? seta bit1 ✓ e o proximo .gh_coin_start ve ERR!=0 e
       recusa gravar para sempre ✓✓✓ FIX: limpar GH_ERR ao iniciar gravacao
       (depois de conferir o canario) e/ou nunca gravar alem de GH_CAP.
  (ii ) menu aberto deixa GH_COIN=1 (o handler nao roda) => proximo toque nao
       e borda => nada acontece ate soltar a ficha com o menu fechado ✓✓
       FIX: ao abrir/fechar menu, zerar GH_COIN (ou chamar a parte de release).
  (iii) GH_FRESH fica 1 e trava o avancо do POS? (o passo limpa ✓ improvavel)
  (iv ) estouro de buffer: o "fica em loop" dele = LOOP SIM (default flags=1 ✓
       do init) e o stop de tocada faz clr STATE ✓ mas POS fica no meio; a
       proxima gravacao comecar com POS!=0 nao importa (LEN=0) ✓
Metodo: sonda nova mame_v18_cycle2.lua faz o ciclo completo e imprime a maquina
a cada passo: ficha x2 -> grava 200 frames -> ficha (toca) -> ficha (para) ->
ficha x2 (grava de novo) -> ficha (toca) -> abrir menu (start segurado) ->
fechar menu -> ficha x2 (grava) -> ficha (toca). Criterio: STATE esperado em
cada etapa, LEN>0 na segunda gravacao, ERR=0, e nenhum travamento (SEQ avanca).

## ITEM 5 - sem Boxer no P1 não aparece GRAVANDO/TOCANDO
O aviso e desenhado dentro de draw_boxer_hud_fast_v7 (patch 14 do builder), que
so existe para Boxer: a ramas de despacho fazem `bra.w clear_training_overlay`
quando nenhum lutador e 0x0A, e ai nada e desenhado.
CORRECAO (patch novo no builder, no despacho):
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .fast_hud_p2_v7
        bra.w   clear_training_overlay
vira
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .fast_hud_p2_v7
        bsr.w   clear_training_overlay
        bsr.w   training_prepare_font_v7
        lea     0x00709368,%a3
        jsr     gh_v18_banner_v18
        rts
(prepara %a1/%a4 e %a3 como o caminho Boxer faz; limpa ANTES para o aviso
sobreviver; sem pulo de etiquetas porque aqui nao ha etiquetas.)
Sonda deve rodar uma prova SEM poke de id (Ryu/Ken) e ver o aviso aparecer.

## Regras desta rodada
- Responder em PT-BR; nada para EPROM antes de validado no MAME 0.264.
- Builder: python3 tools/build_training_avalaunch_v11_catalog.py (deterministico).
- GAS: `jmp <simbolo>` = 4ef9 (6B), `jmp 0x00001c2c` = 4ef8 (4B) => blocos que
  substituem codigo nativo devem medir o tamanho exato.
- read_direct_u16 em porta de input devolve 0x0000; usar read_u16.
- Editar builder/probe em texto puro: script python com assert count==1.
- `edit` exige ancora de linha completa existente; `write` nao anexa.

---

## RESULTADO DA RODADA V18f (build 3D7130D1 / A8287C00 / A0CA8BCE)

Correcoes aplicadas (todas em tools/ghost_v18.inc, tools/rev_engine_v11.inc e
patch 16 do builder):
1. gravador sem `eori.b #0x03` -> idle grava 0x00 (neutro) e o direcional segue
   o manche do P1 sem inversao.
2. linha FORCA do sorteio (ALEAT) PULA o FRACO com o cursor em agarriao (passo
   duplo, sequencia simetrica) + a linha GOLPE limpa FRACO de REV2_FORCA e
   REV2_FMODE ao cair em agarriao.
3. maquina da ficha: erro nao bloqueia mais gravacao alguma (re-inicia e
   sobrescreve); estouro de buffer deixou de ser erro e nao zera mais GH_LEN;
   GH_COIN re-sincronizado fora do estado de luta; parada limpa GH_ERR.
4. menu aberto PAUSA o ghost (nao zera GH_STATE/GH_CTIMER) e os gates IN0/IN1/
   IN2b + o passo dao bypass -> o manche volta ao P1, o menu responde e o record
   continua guardado.
5. patch 16: sem Boxer em campo o HUD limpa a overlay, prepara a fonte e desenha
   o aviso (antes ia direto em bra.w clear_training_overlay).

Medicoes (MAME 0.264, build final):
- ghost rec  PASS: gravacao_fiel 1,00 / tocada_fiel 1,00, 909 amostras, len 910,
  banner 1, err 0, stall 0, push_P1 rec=0 (P1 congelado), move_P2 rec=175.
  NEUTRO idle=405 idle_ruim=0, x2_direita=64 x2_esquerda=0.
- ghost loop PASS: wraps 1, idem acima.
- ghost cross PASS: wraps 1, flips 1, push_P1 play=133, idle_ruim=0, x2 64/0.
- kick: len 180, pos avancando, SET0=FF00 no idle (nenhum bit forcado).
- thrf ok/ff/fa: trav=1/0/0, agarrao_pressao ~94, apply 116-117 - identicos a
  baseline V18e (fired=0 nos dois, nenhuma regressao).
- def: sem agarrão sem contato (D_pulo_costas AGARRAES=1 lag 36 = contato real).
- menu: 10/10 apos trocar clamp por salto duplo (com clamp era 9/10, a linha
  FORCA do ALEAT repetia valor: 2,3,2,2).
- multi-ciclo (qa/v18f/cycle2): mesma luta fez grava->toca->para->regrava->toca
  (A,B) e, apos abrir/fechar o menu, regrava de novo (C) com err=0, MAGIC 4748 e
  GH_LEN zerando a cada gravacao.  B1/C1: state=1, len=0.
- sonda de passos (qa/v18f/steps): 22/28 - as 6 falhas sao a segunda ficha nao
  aparecer na porta (traco in2=ffff o passo inteiro, coinlvl=0, lut=0a, menu=0,
  vida 144/144), ou seja, limitacao do impulso de coin no MAME; quando a ficha
  aparece na porta a transicao acontece.
- sem Boxer (qa/v18f/nobox): ids 00/04 (Ryu x Chun-Li), banner=1 gravando e
  tocando, len 187->203, err=0, VEREDITO PASS + 2 prints.

CRCs da época: ROM10 3D7130D1, ROM3 A8287C00, ROM4 A0CA8BCE (romset conferia, 3
chips identicos dentro do ssf2xjr1d.zip). **Substituídos pelo build V18g do fim
deste dossiê** (`193B2AB7 / AA1CE86D / F138CE22`): é esse que está na entrega.

## FECHAMENTO (build V18f 3D7130D1 / A8287C00 / A0CA8BCE, depois rerodado no V18g)

**Causa que faltava no item 1.** Depois do passo duplo na linha FORCA do ALEAT, o
menu ainda dava 9/10: `rev_entry_v11` mexe em `%d1`, e é `%d1` que
`rev_index_step_v17` usa como direção do passo. Como eu não preservava `%d1`,
o segundo passo ia para o lado contrário e a linha FORCA não andava para frente
(medida `0,0,3,2`). Com `movem.l %d0-%d1/%a0-%a1` nos dois lados, a sonda do menu
fechou **V17M VEREDITO 10/10** e a sequência esperada passou a ser a correta para
agarrão: ALEAT → MÉDIO → FORTE → MÉDIO → ALEAT (índice 1/FRACO nunca aparece).
A expectativa antiga da sonda (`1,2,1,0`) foi corrigida com comentário, porque ela
pressupunha FRACO listável — exatamente o que o item 1 proíbe.

**Bateria final completa no build final** (`qa/v18f/bateria_final.log`, driver
`run_v18f_final.sh`, três cadeias paralelas):

| sonda | resultado |
|---|---|
| ghost rec | PASS, fiel 1,00/1,00, 909 amostras, banner=1, err=0, push_P1 rec=0, **idle=403 idle_ruim=0, x2_direita=63 x2_esquerda=0** |
| ghost loop | PASS, fiel 1,00/0,99, 910 amostras, wraps=1, **idle=405 idle_ruim=0, x2=64/0** |
| ghost cross | PASS, fiel 1,00/1,00, flips=1, **x2=64/0** |
| nobox | PASS: `ids=00/04`, `boxer_em_campo=false`, `banner=1` nas duas fases, `len=478`, `err=0` |
| cycle2 | 15 OK / 6 SKIP / 1 falha de sonda; A1→A4 grava e toca, B0 para, **B1 regrava (len=16→192) e B3 toca de novo**, D0/D1 menu com `len=212` vivo |
| thrf ok/ff/fa | `trav=1/0/0`, `apply=116`, agarrão 93/93/94 pressões — igual à baseline V18e |
| blk2 | `TOQUES=2 BLOQUEIO=2 AGARRAES=2 lag[55,54]` — igual à baseline |
| def | C_motor_parado `AGARRAES=0 sem_contato=0`; D_pulo_costas `AGARRAES=1 lag_min=36` — igual à baseline |
| kick | `SET0=FF00` no idle, `FIM len=180` |
| batch 6 cenários | kd `fired=9 epis=10`, grab `fired=9`, frc NOFIRE (idêntico à baseline antiga), pbtn `epis=72 armed=0`, guard `epis=0`, thr `apply=233` |

**Item 4: a causa residual agora é medida, não inferida.** Adicionei traço de
porta na sonda (`PULSE`/`PULSE+3` lendo `0x804020` cru). O resultado separa os
dois casos: quando o pulso sintético chega à porta (`in2=efff`) a máquina reage
na hora (`ctimer=45`, depois `37`, `6` decrementando); quando ele não chega
(`in2=ffff`) nada acontece e a sonda marca SKIP em vez de FAIL. Ou seja: as
falhas de C/D são o MAME engolindo o segundo toque sintético de ficha, não a
ROM. Confirmei também no código que o **tick lê IN2 todos os frames**
(`.gh_tick_coin → gh_v18_coin_v18`, máscara `0x3000`, borda por `GH_COIN`), então
na placa física uma pressão normal de ficha (≥100 ms = 6 frames) é sempre vista.

**Item 5 sem print.** O print do caso "sem Boxer" caiu num cenário 
conseguir atestar como luta 2P limpa (retratos e textos que não batiam com
`ids=00/04`), então ele **não** entrou no painel de evidência. A correção
(patch 16 do builder, que tira o aviso do caminho exclusivo do HUD do Boxer)
continua provada por leitura: `banner=1`, `ids=00/04`, `err=0`, `len=478` nas
duas fases. É o item mais rápido de você mesmo conferir na placa/MAME: pegue
qualquer personagem que não seja o Boxer e aperte ficha duas vezes.

**Painel:** `delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18F.png`
(1600×947) — quatro células (GRAVANDO / TOCANDO / TOCANDO+LOOP / CROSS-UP) e três
tarjas ampliadas do topo mostrando `GRAVANDO 4S`, `TOCANDO 15S` e
`TOCANDO 15S LOOP` ao lado do HUD `M.Bison`. Gerado por `tools/montage_v18f3.py`.

**CRCs daquele build:** ROM10 `3D7130D1`, ROM3 `A8287C00`, ROM4 `A0CA8BCE`. Chips soltos
conferem byte a byte com `romset/ssf2xjr1d.zip` e com `chips/` dentro do zip
principal. `LEIA_ME_V11.txt` e `MANIFESTO_V11.json` são gerados pelo builder e já
trazem os CRCs vigentes (o campo `version` passou a `V18F_GHOST_DO_DUMMY` e
`emulator_tests_run` agora descreve as sondas, em vez do `False` antigo).

## V18g — FIXO + AGARRÃO: a linha FORÇA ainda listava FRACO

Pedido do usuário nesta rodada, tratado sozinho ("vamos por partes"):
*menu dummy / reversal fixo / golpe agarrao ainda aparece fraco na lista, deve
aparecer somente medio e forte*.

**Era bug meu, e a causa é constrangedora.** Em `tools/rev_engine_v11.inc` eu escrevi
um comentário `/* ... */` aberto em três linhas dentro de `.rev_cycle_forca_old`. No
GAS um `/*` continua valendo até o `*/`, então as linhas do meio — que eram
`bsr.w rev_entry_v11` e `beq.w .rev_cycle_forca_3v` — viraram **texto**. A
desmontagem de `payload.o` provou: em `rev_cycle_forca_v11+0x30` só existiam
`movem.l` e `cmpi.b #1,11(%a1)`. Sem a chamada, `%a1` não era o ponteiro da entrada
do catálogo, o teste "é agarrão?" nunca dava 1 e a linha FORÇA seguia o ciclo de
três valores (FRACO/MÉDIO/FORTE). A correção da V17e tinha consertado o travamento
do agarrão **só no sorteio**; no FIXO o caminho estava quebrado desde então.

**Prova medida** (sonda nova `reversal_impl/mame_v18g_forca.lua` + `run_v18g_forca.sh`,
que abre o menu de verdade, põe a aba em DUMMY, escolhe o agarrão lendo o catálogo na
RAM e bate direita/esquerda no manche):

| build | sequência FORÇA no AGARRÃO | sequência num golpe comum |
|---|---|---|
| V18f `3D7130D1` | `2,4,0,2,4,0` (FRACO aparecendo) | `2,4,0,2` |
| V18g `193B2AB7` | `2,4,2,4,2,4` — **sem FRACO, nas duas direções** | `2,4,0,2` (três valores preservados) |

`V18G VEREDITO PASS agarrao_sem_fraco=true comum_com_3=1` e prints em `qa/v18g/`
(menu com `GOLPE AGARRAO / FORCA MEDIO`, depois `FORTE`, depois `GOLPE HADOUKEN /
FORCA FRACO` para mostrar que o golpe comum não perdeu o FRACO).

**Auditoria da mesma classe de erro:** `tools/audit_comments.py` percorre os fontes
acompanhando o estado do `/* */` e marca instrução dentro de comentário. Passou em
todos os `tools/*.inc` e `tools/*.s` e no asm gerado do build: **0 casos**.

**Bateria rerodada inteira no build novo** (`qa/v18f/bateria_final.log`, driver
`run_v18f_final.sh` com o menu e a V18g incluídos na cadeia C):

| sonda | resultado no build V18g |
|---|---|
| menu (V17M) | **10/10 checks OK**. Os critérios dos itens 3/4 da FORÇA foram reescritos: a sonda antiga exigia três valores para **todas** as candidatas, suposição que a regra do agarrão derruba. Agora ela lê `tipo` (+11) no catálogo e espera `0/2/4` nos comuns e `2/4` no agarrão — medida: `HADOUKEN/HURRICAN/SHORYUKE mask=15` e `CRAZY KI mask=01` (as três variantes do Ken são entradas separadas) com as três forças, `AGARRAO mask=14 tipo=1` com duas |
| forca agarrão FIXO (V18g) | **PASS** `agarrao[2,4,2,4,2,4] comum[2,4,0,2]` |
| ghost rec / loop / cross | PASS, fiel 1,00/1,00, 1,00/0,99 e 1,00/1,00, `banner=1 err=0`, `idle_ruim=0`, `x2_direita=63/64/64`, `x2_esquerda=0` |
| nobox | PASS `ids=00/04 boxer_em_campo=false banner=1 len=478 err=0` |
| cycle2 | `pass=15 fail=1` — idêntico à baseline (a falha é `SNAP M0`, limitação de ficha sintética no MAME; já estava no log antigo `qa/v18f/cycle2.log` do build 3D7130D1) |
| thrf ok/ff/fa | `trav=1/0/0`, agarrão 93/93/94 pressões, `apply=116` |
| blk2 | `TOQUES=2 BLOQUEIO=2 AGARRAES=2 lag[55,54]` |
| def | A/B `AGARRAES=1 lag_min=37/36`; C `AGARRAES=0 sem_contato=0`; D `AGARRAES=1 lag_min=36` |
| kick | `FIM len=180` |
| batch 6 cenários | kd `fired=9`, grab `fired=9`, frc `NOFIRE` (condição antiga, não regressão), pbtn `armed=0`, guard `epis=0`, thr `apply=233` |

**CRCs vigentes (build V18g):** ROM10 `193B2AB7`, ROM3 `AA1CE86D`, ROM4 `F138CE22`.
Mudaram porque o payload voltou a ter as duas instruções e deslocou o resto — é
esperado. Reconstruir depois só com texto no manifesto manteve os mesmos três CRCs
(build determinístico ✓).

---

## V18h (24/11 ~05:30) - o fluxo de ficha do ghost que o usuario pediu

**Relato (verbatim):** "Apos a gravação se eu apertar ficha ele para e não grava
novamente e nem toca o replay anterior. O comportamento deve ser gravar e rodar em
loop ou se estiver desativado loop no menu, rodar uma vez e parar e rodar novamente
ao pressionar uma vez a ficha; se pressionar duas vezes indica que quero gravar outros
movimentos apagando aquele anterior e permitindo que eu grave quantas vezes eu quiser."

**Causa lida no codigo.** A maquina da ficha em `tools/ghost_v18.inc` tinha dois
papeis para o toque simples: em GRAVANDO ele fechava a gravacao e comecava a tocada;
em TOCANDO ele parava; mas em PARADO ele **so armava uma janela** (`GH_CTIMER =
GH_WIN_COIN = 45`) e, se o segundo toque nao vinha, o contador zerava sem fazer nada.
Ou seja: depois de parar uma tocada, o toque simples era mudo por construcao - a unica
saida era o par de fichas, e com 45 frames (~0,75 s) entre elas, o que o usuario viu foi
"para e nao faz mais nada".

**O que mudou (3 pontos).**
1. `.gh_coin_released`: janela estourada sem segundo toque, `GH_STATE == 0`,
   `GH_ERR == 0` e `GH_LEN > 0` -> `clr.w GH_POS`, `GH_FRESH = 1`, `GH_STATE = 2`:
   comeca a **tocar o record anterior sozinho**. Sem record ou com erro fica inocuo.
2. `.gh_coin_stop`: `clr.b GH_CTIMER` - o toque que para a tocada **cancela** o replay
   que ele proprio armou; senao "parar" viraria "tocar de novo" ~1 s depois.
3. `GH_WIN_COIN` 45 -> **60 frames** (~1 s): com o toque simples valendo como
   toca-de-novo, o par de fichas precisa ser dois toques claros, e a mao humana
   precisa de ~1 s para decidir.

**Semantica final.** 2 fichas = GRAVA por cima, apagando o anterior, quantas vezes
quiser (em qualquer estado parado/tocando); 1 ficha gravando = TOCA; 1 ficha tocando =
PARA (e limpa a janela); 1 ficha parado com record = TOCA DE NOVO. LOOP=SIM roda em
loop ate uma ficha; LOOP=NAO roda uma vez, para, e uma ficha repoe.

**CRCs vigentes (build V18h): ROM10 `D8FB43B0`, ROM3 `CDE92F8E`, ROM4 `07457AFA`.**
Mudaram porque o ramo novo deslocou o payload dentro da ROM10 (o hook em ROM3 0x782A0
continua `jmp 0x3827a6`). Integridade re-conferida apos o rebuild: chips soltos ==
`romset/ssf2xjr1d.zip` == `chips/` do `SSF2X_V11_REVERSAL_PILOT.zip`. Registrar texto
novo no LEIA_ME/manifesto manteve os tres CRCs (build deterministico, de novo).

**Sonda.** `reversal_impl/mame_v18h_flow.lua` + `run_v18h_flow.sh` (saida em
`qa/v18h/`, prints congelados em `qa/v18h_final/`). Roteiro em duas fases, com o
caso LOOP=NAO **primeiro** - e no comeco da luta que os pulsos sinteticos de ficha
chegam a porta. Cada toque e confirmado em `0x804020` (bit 0x1000, ativo-baixo) e
reenviado ate 6x com hold progressivo de 12 a 42 frames, usando `Coin 2` da terceira
tentativa em diante (a maquina escuta `GH_COINMASK = 0x3000`).

**Medido (VEREDITO true).**
| passo | esperado | medido |
|---|---|---|
| 2 fichas (1a-grava1/1a-grava2) | estado 1 | `state=1 len=16` -> gravou `len=165` |
| 1 ficha na gravacao | estado 2 | `state=2 pos=4` |
| LOOP=NAO | roda uma vez e para | parou sozinha em `t=151`, `pos=166=len` |
| **1 ficha em PARADO** | **toca de novo** | **`state=2 pos=24` (era o bug)** |
| 1 ficha na tocada | para e cancela | `state=0 ctimer=0` |
| +90 frames sem ficha | continua parado | `state=0` |
| 2 fichas depois de tudo | regrava por cima | `state=1 len=15` (apagou o de 166) |
| LOOP=SIM | enrola | `wraps=2` em 300 frames, `banner=1` |
| 1 ficha | para | `state=0 ctimer=0` |
| 1 ficha (LOOP=SIM) | toca de novo | toque **perdido na porta** (`in2=ffff` x6); medido na rodada anterior: `state=2 pos=23` |
| fim | - | `err=0 flags=1 seq=4950 MAGIC=4748` |

**Bateria completa no build V18h** (`qa/v18f/bateria_final.log`, 177 linhas, tres
cadeias em paralelo, zero erros de script): ghost rec PASS (fiel 1,00/1,00, `wraps=1`,
`push_P1 rec=0`, `stall=0`), ghost loop PASS (1,00/0,99), ghost cross PASS (`flips=1`),
v18h VEREDITO true, nobox PASS (`banner=1 len=478 err=0`), cycle2 `pass=17 fail=1`
(unica falha = `SNAP M0` da propria sonda, pre-existente; baseline era 15/1 - duas
checagens da fase C passaram a OK com a janela maior), thrf `trav=1/0/0`, blk2
`TOQUES=2 BLOQUEIO=2 AGARRAES=2 lag[55,54]`, def A/B/D `AGARRAES=1` com `sem_contato=0`
(C motor parado = 0), menu V17M `10/10`, V18g forca PASS (`agarrao[2,4,2,4,2,4]`,
`comum[2,4,0,2]`), kick `len=180`.

**Entrega.** Builder com `version = V18H_FICHA_TOCA_E_REGRAVA`, novidade e secao nova no
`LEIA_ME_V11.txt` (com o "COMO USAR O GHOST" reescrito na semantica nova); painel
`delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18H_FICHA.png`
(`tools/montage_v18h.py`); painel do ghost regerado com os CRCs novos
(`EVIDENCIA_GHOST_V18F.png`). Notas da rodada em `V18H_NOTAS.md`.

**Cosmetico observado e nao alterado (pre-existente):** o aviso GRAVANDO/TOCANDO e
desenhado na linha do nome e encosta na ultima letra de M.Bison. Se o usuario quiser,
movo o banner para baixo ou encurto a linha - fica para uma proxima rodada, porque
mexer em texto agora nao e bug.

---

## V18i (25/11/2026) — fluxo de ficha sem apagar o replay

Dossie completo da rodada: **V18I_NOTAS.md** (numeros, cenarios, arquivos e reproducao).

Sintomas relatados pelo usuario: sem loop a 3a ficha nao tocava nem deixava gravar; em loop
uma ficha parava e tocava mais uma vez e depois nada funcionava (nem gravar, nem replay
antigo). Causas lidas na maquina da ficha em `tools/ghost_v18.inc`:

1. toque duplo humano gera bordas de menos de 12 frames na porta `0x804020`, e cada borda
   dessas abria gravacao nova que **zerava `GH_LEN` na hora** (apagava o record);
2. em TOCANDO o toque so armava a janela de 60 frames, que estourava no meio do gesto;
3. buffer de bloco unico: no estouro, o record anterior era perdido junto.

Correcoes: anti-rebote `GH_DBNC=12` (`GH_XDBNC` em `0xFF7944`, o contador so anda com a
ficha solta); janela do 2o toque 60 -> **75 frames**; buffer dividido em **duas metades de
4664 frames** (`GH_HALF`, `GH_XBASE` em `0xFF7940`) com troca apenas quando `GH_LEN != 0`;
**desfazer** `.gh_coin_undo` com `GH_MINREC=45` (gravar menos de 45 frames e tocar a ficha
devolve o record anterior e o toca). `GH_XPLEN` em `0xFF7942` e limpo no commit por estouro.

Aceitacao (`qa/v18i/aceitacao_total.log`, cada toque conferido na porta): `V18I ACEITACAO
VEREDITO true`, incluindo `SESSAO_LONGA VEREDITO=True` — S8 sem loop, **uma execucao sem
reset**, 5 replays (len 200/209/160/179/200, metades 0/4664/0/4664/0), 25 fichas, 15 tocadas,
15 terminos sozinhos, 0 toques perdidos, err=0; S9 em loop, **uma execucao sem reset**, 4
replays (200/219/220/269), 16 fichas, 4 tocadas, 7 wraps, 4 paradas por ficha, 0 perdidos.
`REBOTE=True` e `DESFAZER=True` nos cenarios curtos.

Achado de bancada (NAO e a ROM): o MAME mascara a IN2 depois de ~9 fichas acumuladas
(coin lockout do driver). Contorno: opcao **`-nocoin_lockout`** do proprio MAME (prova em
`qa/cap_nolock.log`). Os runners `run_v18i_scen.sh`, `run_v18_ghost.sh` e `run_v18_cycle2.sh`
usam o flag.

Sem regressao no mesmo build: ghost rec/loop/cross PASS (fiel 1,00), menu 10/10, kick
gravando len=200, thrf sem TRAVADO, e **cycle2 21 checks / 0 falhas** (antes 17/1 — a sonda
foi posta na cadencia humana de 45 frames e o snap `M0` passou a ser lido depois da soltura
do START, que e quando `MENU_OPEN` vira 1).

Chips: ROM10 `F2F18566` / ROM3 `6956863B` / ROM4 `9D58118E` (payload 16931 B, hook da ROM3
`0x782A0` = `jmp 0x3827a6`). Painel: `../delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_GHOST_V18I_FICHA.png`.

---

## Virada V18j — a cadência do duplo toque (25/11/2026)

Reclamação do usuário: "se eu apertar rapido dois toque o lua script do FightCade grava o
ghost, se eu apertar lento ele só toca; o seu parece que está ao contrário". Diagnóstico:
`GH_DBNC=12` frames (200 ms) era **maior** que o intervalo real de um PLIM-PLIM (6..11 frames
entre as bordas de descida), então a segunda borda era descartada como rebote e sobrava um
toque simples — que TOCA. Correção: `GH_DBNC=3` (50 ms) em `tools/ghost_v18.inc`; resto da
máquina intacto (janela `GH_WIN_COIN=75`, `GH_MINREC=45`, `GH_HALF=4664`).

Chips: ROM10 `F824D954` / ROM3 `6956863B` / ROM4 `9D58118E` (payload 16931 B, hook da ROM3
`0x782A0`). Prova estática: no chip entregue, o swap por word do loader traz
`13fc000300ff7944` em `0x3c6a` (= `0x383c6a`) e o padrão `13fc000c...` (#12) não existe mais.

Aceitação no MAME 0.264 com o chip novo (`qa/v18i/aceitacao_total.log`):
`V18I ACEITACAO VEREDITO true` e `V18J CADENCIA VEREDITO=True` — S5: re-borda com 2 frames de
ficha solta abriu 0 gravações e tocou 1×, par de 8 frames abriu (`len=191`, base 4664), par de
45 frames abriu (`len=154`); S4: abort de 37 frames desfez e tocou o anterior (`len=171`);
LOOP=NAO 8 gravações / 5 comprimentos / 14 tocadas / 10 termos sozinhos / 0 perdidos / err=0;
LOOP=SIM 2 gravações, 4 tocadas, 4 paradas, 6 wraps; S8 (25 fichas, sem reset) 5 replays nas
duas metades; S9 (16 fichas) 4 replays em loop, 7 wraps. Sem regressão: ghost rec/loop
1,00/1,00, cross 1,00/0,99, **cycle2 21/0 agora com pares de 8 frames**, menu 10/10, FORCA do
agarrão médio/forte, blk2 TOQUES=4 AGARRAES=2, def sem_contato=0, kick `len=200 dbnc=0`,
nobox PASS. Painel: `EVIDENCIA_GHOST_V18J_FICHA.png`.

Kit Windows: mesma ROM10 em `roms/`, `chips/` e `paraEPROM/`, `LEIA_ME_WINDOWS.txt` com a
regra PLIM-PLIM e `ferramentas/v18i_boot_ok.lua` gravando com par de 8 frames (toc/hold de 4
frames). Validação desta cópia: `V18I_ROM10_LOADED ... hook_rom3=0x782a0`,
`V18I_SNAP magic=4748 hook=4EF9 state=2 len=107 pos=60 cap=4660 base=0 dbnc=0 err=0`,
`V18I_BOOT_OK`. Zip reempacotado: 108.196.868 B (108,2 MB), md5 `346a8b37b6ef0404cbacae185aca1527`.
Detalhes completos em `V18J_NOTAS.md`.

---

# V19 - o slow down do record/replay (25/11/2026)

**Pedido (verbatim):** "toda vez que gravamos ou rodamos o ghost ha uma queda brusca de frames...
nao devemos ter slow down no record e no replay" / "usei um script lua no meu mame para medir o fps
e por ele nao cai mas e nitido que tem algum tipo de slow down... fique pulando com o personagem 1
sem rodar o replay perceba que ele toca o chao em uma velocidade X ative o replay e veja o slow down,
agora ele atingiu o chao X mais lento" / "nas outras situacoes com HUD com reversal e tudo mais que
foi feito nao notei slowdown somente ao gravar e executar o replay do ghost".

**Metodo.** Duas metricas de motor (o fps de VBlank nao cai, entao fps nao mede nada):
(1) VBlanks por decremento do relogio do round (`0xFF8DCE`, o mesmo endereco do script do Pof);
(2) tempo de voo do pulo do P1 em VBlanks. Ambas sem contato (vida 127->127 em todas as fases),
reversiveis, e depois um bisect em tempo de execucao: com `write_direct_u16` no espaco `program`
+ `opcodes` eu restaurava cada sitio de ROM/payload em plena tocada e media de novo - sem rebuild,
sem chutar causa.

**Bisect.** gates IN0/IN1/IN2b inertes = nada; stub vivo da ROM3 restaurado = nada; valores
injetados forcados em "tudo solto" = nada; tick+passo+banner mortos = nada; **sitio da ROM4
(`0x0E9962`) restaurado = 23,08 VBlank/decremento e pulo de 36-37**. Em `hk.log`, so a ROM4
restaurada ja derrubava para 21,88. Era custo de codigo de um poller de UI visitado muitas vezes
por quadro, nao custo de dado nem do ghost em si.

**Conserto.** `tools/patch_v19_rom4.py` tira a ROM4 do build (chip = dump original, F7CD4133, com
asserts novos: diff4 vazio e 04a pristine no romset) e `tools/ghost_v18.inc` move os testes de
`GH_STATE`/`GH_SEQ`/`GH_SEEN` para antes do `bsr` do passo no stub vivo da ROM3.
Build: ROM10 `ADFEC19D` (16947 B), ROM3 `6956863B`, ROM4 `F7CD4133`; `BUILD_V11 OK`.

**Resultado.** gravando 26,92 -> **22,58**; tocando 25,93 -> **22,58**; pulo 44/48 -> **40/41**;
parou -> 22,33 (mesmo ruido da referencia sem ghost). No kit: `MEDIR_SLOWDOWN.bat` imprime
VELOCIDADE CHEIA durante a gravacao.

**Equivalencia (o medo real era perder chute).** `mame_v19_hk6.lua` grava 12 pressoes de HK e toca
duas vezes, com e sem o gate da ROM4 (poke em tempo de execucao). Assinatura = ponteiro de
animacao do objeto do P2 (`0xFF886A`), que nao depende de distancia nem de dano. Mesmos scripts de
ataque nos dois casos; 62 frames de ataque por 100 frames de ghost gravando, 54 sem gate, 63 com
gate; hitstun do P1 nas duas tocadas. E nasceu um velocimetro extra: frames de ghost por quadro de
tela = 1,00 sem gate vs 0,70 com gate.

**QA.** A bateria mostrou 3 FAIL de `V18G rec/loop/cross` com `fiel 1,00` e `hk=9/12`: a clausula
contava bit por bit um espelho lido em `frame_done`, e em velocidade cheia a fase desse byte muda
de um toque para o outro. Reescrevi a clausula para contar **pressoes** (runs de >= 4 frames,
tolerancia +-2) e escrevi `mame_v19_unit.lua`, que extrai o texto real da funcao do probe e roda 6
casos sinteticos - dois deles reprovando de proposito. Rerun: rec/loop/cross **PASS**
(`PRESSOES hk=3/3 lk=3/3`), `V18CY pass=21 fail=0`, `V18J CADENCIA VEREDITO=True`,
`SESSAO_LONGA VEREDITO=True`. O `V18CY RESULTADO FAIL` que apareceu na bateria anterior era log
velho de 24/11.

**Entrega.** `delivery/avalaunch_v11_reversal_pilot/`: chips/romset/zip com
ADFEC19D/6956863B/F7CD4133 (todos concordantes; ROM4 byte-identica ao dump do usuario),
`LEIA_ME_V11.txt` com a secao V19, `MANIFESTO_V11.json` `V19_SEM_SLOW_DOWN`,
`EVIDENCIA_V19_SEM_SLOW_DOWN.png` (1660x1900, seis secoes) e o kit Windows
`SSF2X_TREINO_V19_KIT_COMPLETO.zip` (108.202.522 B, md5 `f552f8ee52c69085127f66e23c4f610e`) com
`MEDIR_SLOWDOWN.bat`. Dossie: `V19_NOTAS.md`.
