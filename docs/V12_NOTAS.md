# V12/V13 — queda, fim de combo e agarrão (estado de trabalho)

## Pedidos do usuário (2026-11-22)
1. Golpe que **derruba** não disparava reversal (só golpe normal).
2. No **fim de combo** às vezes não fazia reversal.
3. Faltavam os **reversal throw**; a lista deve ter especiais **além de supers e agarrões**.
4. Dado do usuário: o jogo tem **dois tipos de queda** (branda e árdua). Ex. Boxer:
   headbutt = branda; straight com soco forte = árdua.

## Medidas (MAME 0.264, romset V11, script `mame_v12_diff.lua`)
Sequência do objeto do dummy (+0x03 estado, +0x04 sub):

| situação | sequência medida |
|---|---|
| dano comum (soco leve) | `0E` (~22 frames) -> `00` |
| queda (forte, pulo-forte, varrida, **ser agarrado**) | `14/02` (~48) -> `14/04` (~8) -> `14/06` (~26) -> `06/00` (~6-16) -> `00/02` |
| idle/andar | `00/00`, `00/02` |

- `+0x49` ficou 0 em todos os casos (não é flag de queda).
- Agarrão do P1 no dummy produz a **mesma** sequência `14/...` do lado da vítima.
- V11 só reconhecia 0E/08 -> nos casos de queda o motor **nem armava** (epis=0, apply=0).

## Correções no motor (tools/rev_engine_v11.inc, build 1DC525E5)
1. Hook agora escreve o canal também em `+0x03 = 14` e `06` (queda/pouso).
2. Novo `rev_hurt3_v12`: estado de contato = {0E, 08, 14, 06}; episódio começa ao
   **entrar** no conjunto e não reabre se já estava nele.
3. Janela renovada a cada VBlank enquanto em contato (`REV_WIN_DEFAULT`) -> fim de
   combo não expira mais; ao sair do contato, graça de `REV_WIN_WAKE = 20` escritas
   para o golpe sair no primeiro frame controlável (levantada).
4. Detecção de disparo aceita estado `0C` **e** `0A` (multipunch/electric/psycho) e
   exige `REV_ARM != 0` (evita contar spid velho).
5. Estado `14` do dummy **não** é mais descartado (antes ia em `.rev_engine_throw` e
   limpava o armo).

## Resultado da varredura V12 (qa/v12/kd/summary.txt, 23 corridas)
- **queda (kd)**: 12/16 com reversal disparando (FIRED 7..13); NOFIRE: Dhalsim,
  Zangief, Sagat, Boxer. Dhalsim mostrou `st2=0C` com `fired=0` (spid não bateu) ->
  por isso a regra 4 acima. Zangief/Sagat deram `epis=1` (P1 quase não acertou na
  janela do harness). Boxer = limitação conhecida do canal.
- **fim de combo**: Ken, Ryu, Chun-Li, Guile OK (FIRED 10..13); Zangief sem contato.
- **dano comum (regressão V11)**: Ken e Ryu OK (FIRED=13) -> nada quebrou.

## Canal B (V13) — agarrão por injeção de input
- Catálogo ganhou **1 candidata extra por personagem** com `tipo=1` (byte 11), nome
  `AGARRAO`, máscara `0x14` (médio/forte). Total: 96 candidatas.
- Hook: se `REV2_KIND != 0` chama `rev_inject_req_v13` em vez de escrever +0x169/16A/16B.
- `rev_inject_req_v13` monta `direção para perto do oponente | botão da força`
  (P2: Right 0x0100, Left 0x0200, LP 0x1000, MP 0x2000, HP 0x4000) em `REV2_INJW`
  (0xFF7AFA) e `REV2_INJCNT` (0xFF7AFC, 10 leituras).
- `rev_p2_input_v13` é chamado pelo gate já existente (`read_held_p2_input_v8`,
  ponto de edição nº 8 do builder): se há injeção ativa, limpa os bits do P2
  (`andi #$00ff`) e ORs `REV2_INJW`; senão mantém o comportamento de DIRECAO travada.
- Campos novos em fila livre: 0xFF7AFA INJW, 0xFF7AFC INJCNT, 0xFF7AFD KIND,
  0xFF7AFE contador D_INJ.
- Mesmo caminho destrava depois o **Boxer** (especial por input) e especiais de carga.

## Pendências imediatas
1. Montar (builder com ponto nº 8) e checar symbols/asm; QA do agarrão em 2P:
   evidência é dano no P1 (harness `mame_v12_kd.lua` já marca DANO_P1).
2. Revalidar menu (run_v11_menu.sh) e matriz dos 16 no build novo.
3. Atualizar LEIA_ME/MATRIZ/ACHADOS com queda+combo+agarrão e entregar.

## Fechamento da rodada (build 65C74ED4 / ROM3 49D91772)
* Queda: **12/16** personagens (`kd`), fim de combo **OK**, dano comum **OK**, menu **OK**.
* Canal B provado: `inj` (o dummy andou 43 unidades de X), `btn` (FORTE → estado `0A`,
  id `0x0500`; MÉDIO → `0x0300`) e `ref` (input humano real no P1 producing o mesmo
  perfil de dano/knockdown). Polaridade correta: IN0 ativo-baixo, máscara invertida.
* Correções que foram necessárias nesta rodada: contador de episódios sem `moveq`,
  saída antecipada do `rev_inject_req_v13` que destelhava a pilha, e a falta de **folga**
  entre pressões (sem ela o botão nunca gerava borda nova).
* AGARRAO ainda devolve soco forte em vez de agarrão na distância da bancada (26–32
  unidades de X), tanto pela injeção quanto pelo input humano equivalente. Próximo passo
  definido: usar a distância como condição para liberar a fase de botão e medir a tabela
  de alcance de agarrão por personagem (e, no mesmo caminho, destravar Boxer).

## V13b - AGARRAO instantâneo (lição do script da Fightcade que o usuário mandou)
Fonte: `/home/ubuntu/upload/raw.githubusercontent.com_peon2_fbneo-training-mode_master_games_ssf2t_ssf2t.lua_ee223219-*.md`
(seção "Reversal Throws : I'm using a patch which NOP the line writing p2 previous input
detection (+0x394). If we write 0x0000 in this address each input will now be autofired")
e a seção de especial: "patch which NOP the line clearing +0x169 ... se +0x169 = 0x01 o
personagem reverte o especial definido em +0x16A" (== exatamente o nosso hook em 0x782A0).
Também `pof-ssf2xj/lua/Sako.lua`: caixas de agarrão ficam em **+0x64 (throw)** e
**+0x6C (throwable)** do objeto, e há estados scriptados de "segurar PPP andando para
frente até o oponente ficar throwable".

Implementação nativa agora:
* `.equ REV_F_PREVIN, 0x394`; no ramo de injeção do hook: `move.w #0,REV_F_PREVIN(%a0)`
  => toda leitura vira borda de pressão (autofire) e o agarrão sai no 1º frame livre.
* `rev_inject_req_v13` voltou a ser máscara única **frente+botão pressionados juntos**,
  renovada a cada frame enquanto o episódio está armado (sem andada, sem folga).
* Gate simplificado: `ori.w #0xff00` + `and.w REV2_INJW`.

Medição (thr, P1 faz okizeme): Ken (r0c0) 8 eventos de dano no P1 com **lag=0 frame**
(`st1=14`, P1 voa para 246 de dx) => agarrão instantâneo confirmado. Chun-Li e Zangief
mostraram lag alto (acerto por soco/injeção contínua, não agarrão) - precisa varrer as
16 posições e checar print por personagem.

### Dois defeitos de motor encontrados pela metrica wake->acao (build 48D9C5B5)
1. A janela do episodio era decrementada no hook (~2,45 visitas/frame), entao
   50 viravam ~20 frames: durante um agarrao do P1 (14 dura ~90 frames) o pedido
   morria no meio e no frame da subida nao havia nada armado (`cnt=0` no log).
   Corrigido: com GOLPE = AGARRAO, nos estados 14/06 a janela e renovada com
   REV_WIN_GRAB=250, entao o pedido continua vivo ate ~100 frames depois de
   soltar o boneco.
2. O `move.w #0,+0x394` so rodava nos estados de contato. No frame livre o jogo
   refaz a copia input_atual -> input_anterior e a pressao continuousa deixa de
   contar como borda: o agarrao nao saia na subida. Corrigido: com o pedido de
   agarrão armado, o hook zera +0x394 em TODO frame (autofire de verdade, igual
   ao que a referencia faz com NOP global).
Critério objetivo novo no harness: PDROP (frame em que o P1 cai) com dx,
deslocamento do P2 desde a subida (`xmove`) e frames desde o wake (`desde`).

## V13c - gatilho: o agarrão so pode nascer de CONTATO (build C0BBD40D)
Relato do usuario: "eu chego perto e ele ja dispara agarroes infinitos - chegar
perto nao e o gatilho".  Causa medida no codigo: o ramo de autofire do hook
chamava `rev_inject_req_v13`, e essa rotina *regravava* `REV2_INJCNT = 24` a
cada visita.  Como o proprio ramo roda enquanto `INJCNT != 0`, o contador se
auto-alimentava e nunca zerava; sobrava um pedido permanente, entao bastava o
adversario entrar em distancia de agarrar para sair agarrão - e sem limite de
episodio o agarrão se repetia para sempre.

Correcao:
* separar as duas coisas: `rev_inject_mask_v13` (so reavalia alcance/mascara,
  sem tocar no contador) e `rev_inject_req_v13` (chamado nos frames de CONTATO,
  renova o contador).  O autofire passou a chamar a primeira.
* novo ramo `.rev_hook_free`: com GOLPE = AGARRAO, em estado livre o pedido
  conta `REV_WIN_HOLD = 16` visitas (~6 frames) e entao `REV_ARM`,
  `REV_EPISODE` e `REV2_INJCNT` sao zerados juntos.  Nao existe rearme: o unico
  gatilho voltou a ser o contato (0E dano, 08 bloqueio, 14 queda/send agarrado,
  06 pouso/levantada) - exatamente o gatilho do reversal normal.
* durante o contato a janela e reabastecida (`REV_WIN_HOLD`), entao o pedido
  sobrevive ao agarrao longo do adversario e morre logo depois da subida.

Teste novo no harness (`idle`): o P1 anda ate colar no boneco e nao aperta
nada.  Chip C0BBD40D: **0 quedas e 0 eventos de dano** em Ken, Chun-Li,
Zangief, Dhalsim, Cammy e M. Bison - chegar perto nao dispara mais.  No modo
`thr` (P1 agarrando em cima) Chun-Li e M. Bison seguem derrubando o adversario
de perto com o boneco parado.

## V13d - estado 06 nao e hit (chip ROM10 CRC 73FBF049, ROM3 49D91772)
Relato: "pular por cima do adversario ele tenta agarrar; se ele estiver agachado
e defendendo ja agarra assim que eu pressiono um botao - o certo e esperar
acertar o hit na defesa".
Causa: o classificador de contato tratava 06 como contato, mas 06 e TAMBERM o
boneco agachado defendendo.  Entao em guarda baixa o pedido era reabastecido para
sempre e bastava o adversario entrar na caixa.
Correcao: 06 so conta como contato quando o estado anterior era 14 (levantar de
queda real), no hook e em rev_hurt3_v12 (cmpi.b #0x14,REV_PREV_STATE).
Correcao honesta importante: o modo 'idle' da rodada anterior NAO chegou a ser
gravado no harness (uma assercao falhou antes do write_text), entao aqueles
"0 agarraes" nao mediram nada.  Agora idle e cross existem de verdade:
  idle  (P1 cola, nao aperta nada)  : quedas 0, wakes 0, dano 0 em Ken/ChunLi/Cammy OK
  cross (P2 em guarda baixa, P1 apertando soco que esbarra na defesa): quedas 2-4,
        ou seja, o agarrao sai DO BLOQUEIO, que e o comportamento pedido.
Chip anterior desta rodada: C0BBD40D (gatilho por contato + autofire sem
auto-alimentacao).  Antes: 009FAD16 (alcance reavaliado por frame), 199829D4
(gate de alcance), 35A1C409 (autofire em todo frame), 0118D3A4 (anda-e-agarra).

## V14 - lista de reversal sorteada (chip ROM10 CRC 43968C24, ROM3 49D91772)
Relato: "no aleatorio ele so alterna fraco/medio/forte; no original a gente
escolhe entre varios tipos de reversal e a aleatoriedade sai dai; o amarelo
indica qual seria usado".
Medido antes: modo rnd, 9 sorteios, GOLPE sempre o mesmo (2, 2, 2...) -> so a
FORCA variava.  Causa: `bsr rev_rng_v11` usa %d1; %d1 era a contagem de
candidatas do modulo.  O resto da divisao saia >= NCAND e rev_entry_v11 caia em
DEFPICK.
Feito na V14:
  * REV2_POOL (0xFF7ACE): bit i = candidata i na lista.  Reset para tudo marcado
    quando o adversario muda.
  * rev_rng_mod_v14: sorteio uniforme com rejeicao de cauda (tabela 65536 % n).
    Contrato explicito: usa %a0/%d0/%d1/%d2/%d4; %d3 e %a1 sobrevivem.
  * Sorteia a candidata dentro do pool e a forca dentro da mascara do golpe.
  * Linha FORCA vira USAR (SIM/NAO) quando REV=ALEAT; GOLPE ja mostrava o nome.
Segundo bug (da primeira versao): o resto da divisao foi carregado em %d3, que
era a mascara do pool; a caminhada leu o resto como lista -> so indices 0 e 2.
Medido depois: Ken lista toda 5 episodios -> g1x2 g2 g3 g6; Ken pool=0x14 ->
10 episodios todos em {2,4} (6/4).  Menu operado por manche: pool 7F->77->67 e
sorteios 1/2/5 (nunca 3/4).  Regressoes: kd 12/16, leve OK, combo OK, guard/idle/
jump 0 agarrao, cross 3 (vem do bloqueio), thr Chun-Li 7 perto.

## V14b - linha USAR sem SIM/NAO na tela (chip ROM10 CRC 397CB140, ROM3 49D91772)
Relato: "sim aparece usar, mas quero escolher qual golpe entra no aleatorio ... ele
nao fica aceso, quero que apareca Sim e Nao na frente do usar".
Diagnostico: a logica ja funcionava (REV2_POOL mudava 3F -> 3B -> 3F ao apertar B1
na linha USAR); so o TEXTO nao aparecia. Causa no laco `.menu_row_v7` do menu base
(V8): **%d1 e a coordenada Y da linha** (0x58 + 0x0C por linha) e o ramo ALEAT de
`.rev_value_forca` fazia `moveq #0,%d1; move.b REV2_POOL,%d1; btst %d0,%d1` -> o
SIM/NAO era pintado em Y=59, atras do painel. O ramo FORCA normal nunca teve o
sintoma porque so usava %d0 (que o laco refaz antes de cada draw_text).
Correcao: `movem.l %d0-%d2/%a0-%a1,-(%sp)` em volta do teste (movem nao mexe em
flags, entao o Z do btst continua validando o beq).
Prova nova: `mame_v14_usar.lua` + `run_v14_usar.sh <rXcY>` (seleciona o boneco
pela coluna do seletor e opera o menu so com manche/botao). Chun-Li: GOLPE UP KICKS
com USAR SIM -> NAO -> SIM (pool 3F/3B/3F) e SENRETSU com pool 37. Cammy: SPIRAL A
(3F/3D/3F) e SPIN KNU (3B). PNGs em qa/v14/usar/r0c1 e r0c4.
Regressao: kd:r0c0 = 9 disparos / 10 episodios, hook vivo com o payload 2 bytes
menor (jmp da ROM3 continua 0x382760). LEIA_ME + MANIFESTO = V14B_RANDOO_POOL_WITH_
USAR_ROW_VISIBLE; CRCs conferidos em disco, romset e zip.
Operacional: ao nascer REV_MODE=0 (DESLIGA), entao a linha 6 e FORCA - sao DOIS
toques em B1 ate ALEAT, e so ai ela passa a se chamar USAR.

## QA visual da linha FORCA (V16f, 22/11) - APROVADO
run_v15_forca.sh r0c0 (mame_v15_forca.lua): 6 checagens OK na mesma corrida -
FORCA_ALEAT fmode=0, FRACO 1, MEDIO 2, FORTE 3, VOLTA 0 (todas com sel=6, tab=1),
e FIXO_TETO: depois de ALEAT->DESLIGA->FIXO o cursor nao passa de sel=5 (USAR) e
fmode volta a 0.  Prova em qa/v15/forca/V16F_FORCA_PROVA.png (copiada para a
entrega).  Semantica de teclas do menu descoberta no .s: B3 = atalho proxima aba;
com o cursor numa linha, B1 / esq / dir = muda o valor; seta pra cima na linha 0
sobe pro barra de abas (MENU_FOCUS) e so ali esq/dir trocam aba; teto nativo da
aba DUMMY e 6 e o clamp V15 (6->5 fora do ALEAT) fica em rev_menu_rows_v11.
Artefato cosmetico pre-existente (desde V11, nao e bug da V16): a janela desenha
so 3 linhas e deixa texto antigo nas linhas de fora (ex. "FORCA MEDIO" depois de
sair do ALEAT, "BI EZ" ao trocar de aba).  Reabrir o menu e rolar a janela limpa.

## V16f - FECHADO (22/11, madrugada): ROM10 58DDF1AA, ROM3 98F068E7
Cadeia desta madrugada: V16 (instrumentar ARMST) -> V16b (armo por borda) ->
V16c/d (gate de hit-freeze, quebrou o bloqueio) -> **V16e (0E arma sem gate; so o
08 e gateado)** -> **V16f (gate do 08 trocado por distancia: so dentro da caixa de
agarrar, rotina nova rev_in_thr_box_v16f)**.  ROM3 nao mudou desde a V15 (hook em
0x38276c), entao quem gravou a V15 so regrava a ROM10; quem esta na V14b (ROM3
49D91772) regrava as duas.
Medicao final em ACHADOS_CANAL secoes 14/15/16.  Buraco de ferramenta: comentario
aberto no fim da linha de instrucao NAO continua no as (o builder sanitiza o .s);
comentario multilinha tem de comecar em linha propria.

## V15 - FORCA dentro do ALEAT + aperto do gatilho (em andamento, 22/11)
Build: ROM10 **7A1AECF4**, ROM3 **98F068E7** (o hook mudou de 0x382760 para
0x38276c porque o payload cresceu 208 bytes -> **desta vez regrava as DUAS**).
Feito no motor (tools/rev_engine_v11.inc):
  * `.equ REV2_FMODE, 0xFF7ACF` (meta alta da palavra do pool, sempre acessada por
    byte; nunca escrita por word) = forca permitida no ALEAT: 0 sorteia,
    1 so FRACO, 2 so MEDIO, 3 so FORTE.
  * Nova linha id 11 na tabela rev_dummy_row_ids_v11 (4,5,7,8,9,10,11). No ALEAT a
    aba DUMMY passa a ter 7 linhas (REV GOLPE USAR FORCA); em FIXO/DESLIGA sao 6 e
    o cursor e recolhido de 6 para 5 dentro de rev_menu_rows_v11 (teto do scroll
    virou dinamico: 4 no ALEAT, 3 fora). rev_map_row_v11 aceita indice ate 6.
  * rotulo "FORCA" (reaproveita rev_label_forca_v11); valor de rev_value_fmodes_v15
    = ALEAT/FRACO/MEDIO/FORTE; acao = rev_cycle_fmode_v15 (despacho por
    MENU_SEL==6, NAO por %d7 - %d7 so existe no laco de desenho!).
  * Sorteio: depois de escolher a candidata, se FMODE!=0 o bit da forca e testado
    na mascara do golpe; se aceitar, REV2_FORCA e fixado (sem RNG); senao sorteia.
  * Entrar no ALEAT (REV 1->2) limpa REV2_FMODE; trocar de adversario tambem.
  * Aperto do gatilho: REV_WIN_HOLD 16->6 visitas (~2,5 frames) e INJ_FRAMES 24->8
    (novo .equ INJ_FRAMES_V15). Gate rev_p2_input_v13 agora exige REV_ARM!=0 e, sem
    armo, zera REV2_INJCNT e segue so com a DIRECAO travada.
Pitadas de ferramenta: (a) `bsr.s rev_rng_mod_v14` estourou 127 bytes com a insercao
-> troquei os dois por `bsr.w`; (b) `bne.s .rev_p2i_inject` idem -> .w; (c) um script
python com fatia s[:i]+s[j:] (j<i) DUPLICOU um trecho do .inc -> recuperei o
rev_engine_v11.inc limpo de dentro do zip da V14b (fonte/rev_engine_v11.inc) e
reapliquei as edicoes com o editor de patch. Nao usar python para editar o .inc.
Falta: QA do menu (linha FORCA visivel e navegavel), modo frc no harness, e as
regrressoes kd/thr/idle/guard/jump/cross com o pedido mais curto.
Denuncias desta rodada (ainda nao corrigidas/medidas):
  1. Pulo nas costas com golpe que NAO encosta -> ele tenta agarrar.
  2. Boneco agachado segurando baixo-direita: P1 vem de frente e aperta para bater
     -> agarra antes de sair o soco. Com baixo-esquerda o problema inverte de lado.
     (Assimetria por lado = suspeita de direcao/injecao, nao de estado.)

## PEDIDO DO USUARIO (22/11 23:20) - 4 itens, entregar só quando TODOS estiverem sanados
1. BUG DA DEFESA PERSISTE (foto: M.Bison vs Guile, DUMMY, DIR=BAIXO-DIR, REV=FIXO,
   GOLPE=AGARRAO).  Reproducao: P1 chega perto e aperta soco -> ANTES de o soco
   encostar, o dummy ja arremessa o P1.  Acontece tambem do outro lado com P2 em
   BAIXO-ESQ.  E: pular por cima (nas costas) apertando soco -> tenta agarrar.
   Contexto do usuario: so ocorre com o dummy agachado defendendo para um lado.
   => a caixa de 88px da V16f NAO serve de criterio: o alcance do agarrão e maior
   que a distancia de seguranca do soco.  Precisa de critério de CONTATO/BLOQUEIO
   real, nao de proximidade.  Revisar inclusive o rearma incondicional do 14.
2. MENU NAO PODE DAR VOLTA: depois da ultima linha, continuar apertando pra baixo
   deve deixar o cursor TRAVADO na ultima (idem na primeira pro alto).  Hoje o
   handler nativo faz `clr.b MENU_SEL` ao estourar o teto (wrap) e isso atrapalha.
3. VALOR COM FRENTE/TRAS: na linha GOLPE e na linha FORCA do ALEAT, apertar frente
   e tras "nao volta pros mesmos valores" - hoje esq/dir/B1 so AVANCAM o ciclo.
   Pedir: dir/B1 = proximo, esq = anterior (andar pra tras na lista).
4. FIXO: alguns golpes so listam FRACO e MEDIO, sem FORTE.  Quer ver as tres
   forcas para todo golpe.  (rev_cycle_forca_old anda pelo mask de forca da
   candidata; tem de listar 0/2/4 sempre e decidir o fallback quando a forca nao
   existe naquela candidata.)

## V17c (23/11 00:14) - quatro pedidos do usuario, fechados e medidos
Chip: ROM10 CRC 8BC84FC7 (payload 14352), ROM3 CRC 98F068E7 (IGUAL ao da V16f -> so regravar a ROM10).

Item 1 (bug da defesa). Medicao nova com `mame_v17_diag.lua` (mesma rotina de inputs,
motor OFF x ON) e `mame_v17_def.lua` (dummy abaixado defendendo dir/esq, P1 cola e bate,
e pulo nas costas batendo). Causas reais, duas:
  * o `08` da POSTURA de guarda segurada armava o pedido (2367 frames de 08 com zero
    hit-freeze em pbtn/cross);
  * durante a queda (14) o hook reabria o pedido a cada visita e injetava frente+botao
    enquanto dx<=88 -> o agarrão saia assim que o P1 entrava na caixa, antes de o soco nascer.
Regras finais do hook: 08 so arma com REV2_FZLIVE vivo + borda + caixa; 14 mantem a janela
viva mas o agarrão arma na cauda (+04=06) e no primeiro frame livre, UMA vez (REV2_ARMST
vira 01 = consumido); estados >= 08 que nao sao 08/0E/14 (0A/0C = o osso atacando) nunca
armam. REV2_ARMST so memoriza 08/0E/14.

Achado novo (V17b): o canal do ESPECIAL precisa ser RESCRITO a cada visita do hook.
Com escrita unica na borda, kd caiu de fired 9 para 0 e apply 927 para 66 - a limpeza
nativa em 0x782A0 apaga +0x169 antes do consumidor do proprio objeto no mesmo frame.

Item 2 (menu dava volta). Handler nativo fazia `clr.b MENU_SEL` no teto; patch 9 do
builder trocou por `subq.b #1,MENU_SEL` (desfaz o passo e sobra na ultima linha).
Cuidado: `move.b %d1,MENU_SEL` parece igual mas %d1 e a QUANTIDADE (6/7), indice invalido.

Item 3 (frente/tras). `rev_step_v17` le a mascara de teclas que o dispatcher ja recebe
em %d0 (bit0 frente, bit1 tras, bit4 B1): tras sozinho = passo -1. `rev_index_step_v17`
enrola nas pontas. Usado em REV, GOLPE, FORCA e FORCA-do-ALEAT.

Item 4 (FORCA no FIXO). `rev_cycle_forca_v11` no FIXO anda 0 -> 2 -> 4 sempre (antes
andava pela mascara da candidata, por isso o FORTE nunca aparecia em golpe sem FORTE).
`rev_pick_v11` nao reescreve mais REV2_FORCA: procura a forca valida mais proxima na ordem
(-2, +2, -4, +4; tabela rev_pick_fb_ord_v17) e escreve so REV_STR/REV2_STRNOW.

Bateria final (16 cenarios, chip 8BC84FC7): kd fired 9 / thr 8 agarroes / leve 19 /
combo 13 / pool 10 / rnd 4 / frc 3  |  armed=0 e agarrao=0 em pbtn, pfar, pnone, pstand,
idle, guard, jump, cross  |  xatk: armed 113 (V16f) -> 58, todos com contato na corrida
(fz 319 frames, hp2dano 16), zero agarrao indevido.
QA de menu `reversal_impl/run_v17_menu.sh`: 8/8 checks OK (prova em qa/v17/V17C_MENU_PROVA.png).

## V17d - hit na defesa voltou a gerar agrarrao (ROM10 08E4D277, ROM3 98F068E7 inalterado)
Relato: "ele toma um hit na defesa pro lado que ele defende e apos isso nao sai agrarrao".
Sonda nova: mame_v17_blk2.lua + run_v17_blk2.sh (DIR travada em BAIXO DIREITA poking
DIR_MODE_V8=3 / DIR_WORD_V8=0xFAFF; P1 bate MEDIO **sem segurar direcao junto**, porque
direcao+botao no P1 e agrarrao e nao soco; trace de todos os frames).  Log em
qa/v17/blk2/log.txt.
Causa medida (V17c): 08 com hit-freeze arma o pedido; o boneco passa ~24 frames em 0E e
as 8 leituras de pressao gastam-se DENTRO do stun; na subida ele volta para 08 = postura
de guarda (com a direcao travada o 02 nunca aparece) e esse frame caia em
`.rev_hook_free` -> `.rev_hook_free_cold` -> `clr.b REV2_ARMST`, apagando a memoria do
contato (apply congelado, fired=0, zero agrarrao).
Correcao no hook: `.rev_hs_block` sem REV2_FZLIVE vai para `.rev_hs_block_guard`; se a
memoria de contato esta viva (REV2_ARMST em 08/0E/14) arma `.rev_hook_write` **nesse**
frame (a escrita consome a memoria -> 01 = um agrarrao por contato).  Sem memoria segue o
tratamento antigo, entao guarda segurada sem hit continua sem armar.
Outros dois furos do mesmo trace:
1. RANCOR. O motor recarregava REV_WINDOW todo VBlank (livre -> REV_WIN_WAKE=40;
   contato -> REV_WIN_DEFAULT=50) e com a guarda travada o 08 "e contato" para sempre: a
   memoria durava o round e o boneco agarrava quem entrasse no alcance 40..60 frames
   depois (lag medido 57..77).  Agora o pedido de agrarrao vive no maximo
   REV_WIN_THR=40 frames (contados no primeiro frame livre; underflow tratado com bcs) e
   a renova exige prova de toque (0E, 14 ou FZLIVE vivo).  As duas expiracoes limpam
   REV_ARM/REV_EPISODE/REV2_ARMST/REV2_INJCNT.
2. ALCANCE. Armar com dx 86..88 fazia o jogo ler frente+botao como SOCO normal (o dummy
   batia no P1).  Medido: 62 agarra, 86 soca; Sako poe a caixa em 78..84.  Novo
   REV2_THR_TIGHT=78 usado por rev_in_thr_tight_v17d e pela rev_inject_mask_v13 (antes
   testava 88).  Fora de 78 nada e pressionado: sem soco no vazio, sem "anda e agarra".
Medicao final (chip 08E4D277): sonda do bloqueio 2 toques -> 2 agrarroes, lag 54/54;
run_v17_def.sh sem_contato=0 nas 4 fases (lag 35 nas guardas, 37 no pulo nas costas);
bateria de 20 cenarios kd fired 9 / leve 19 / combo 13 / grab 11 / thr 7 agrarroes /
armed=0 e agarrao=0 em pbtn (1799 frames de 08), pfar, pnone, pstand, idle, guard, jump,
cross / xatk 30 amostras com contato e zero agarrao indevido; QA de menu 8/8 OK.

## Nota da V18d (ghost com chutes)
Os gates do ghost agora pegam os DOIS caminhos de input: o poller vivo da ROM3
(0x1BB4 para IN2 e 0x1C26/0x1C2E para IN1) e o poller de UI da ROM4 (0xE9962).
Quem escreve 0xFF808A na luta e a ROM3. Isso vale para todo codigo futuro que
precise mexer botao do P2: so o caminho da ROM4 nao basta. Payload 16369 B;
CRCs ROM10 B6569D7F, ROM3 D4D2D780, ROM4 36C74664.
