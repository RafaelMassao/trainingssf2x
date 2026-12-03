# V18h — Ghost: depois de PARAR, 1 ficha tem que tocar o replay; 2 fichas regravam

Data: 24/11/2026 ~04:22 UTC. Build em teste: **ROM10 `D8FB43B0` / ROM3 `CDE92F8E` / ROM4 `07457AFA`**
(payload cresceu/shiftou com o novo ramo da máquina da ficha; CRCs da V18g eram 193B2AB7/AA1CE86D/F138CE22).

## Relato do usuário (24/11 02:10, verbatim)
> Apos a gravação se eu apertar ficha ele para e não grava novamente e nem toca o replay anterior
>
> O comportamento deve ser gravar e rodar em loop ou se estiver desativado loop no menu, rodar
> uma vez e parar e rodar novamente ao pressionar uma vez a ficha se pressionar duas vezes
> indica que quero gravar outros movimentos apagando aquele anterior e permitindo que eu grave
> quantas vezes eu quiser.

## Causa (lida no código, `tools/ghost_v18.inc`)
Na máquina da ficha, em **PARADO** o toque simples **não fazia nada**: só armava a janela
(`GH_CTIMER = GH_WIN_COIN`) e era preciso um segundo toque **dentro** dela para acontecer
alguma coisa. Consequência exata do relato: depois de parar uma tocada, o boneco ficava
mudo — nem replay (1 ficha não tocava), nem gravação nova (2 fichas precisavam ser rápidas
e o usuário não tinha como saber). Quando a janela expirava, o contador simplesmente
chegava a zero e não acontecia nada.

## Correção
1. `.gh_coin_released`: quando `GH_CTIMER` chega a zero **sem** segundo toque, se
   `GH_STATE == 0`, `GH_ERR == 0` e `GH_LEN > 0` → `GH_POS = 0`, `GH_FRESH = 1`,
   `GH_STATE = 2` (TOCANDO). Sem record (`GH_LEN == 0`) ou com erro, continua inocuo.
2. `.gh_coin_stop` (1 ficha durante a tocada = PARA): agora também `clr.b GH_CTIMER`,
   para cancelar o replay que estava armado — senão o gesto de parar se transformaria
   em "tocar de novo" 1 s depois.
3. `GH_WIN_COIN` 45 → **60 frames (~1 s)**: com a ficha simples passando a significar
   "toca de novo", 45 frames era apertado para mão humana e um toque duplo deliberado
   viraria dois toques simples.

Semântica final (a pedida):
- 2 fichas (em qualquer estado parado/tocando, com a segunda dentro de ~1 s) → **GRAVA por
  cima**, zerando `GH_LEN`/`GH_POS`, quantas vezes quiser;
- 1 ficha gravando → **TOCA**;
- 1 ficha tocando → **PARA** (e cancela replay pendente);
- 1 ficha parado, com record → **TOCA o replay anterior** (em loop se LOOP=SIM; uma vez e
  para se LOOP=NAO, e aí uma nova ficha toca de novo).

## Sonda
`reversal_impl/mame_v18h_flow.lua` + `run_v18h_flow.sh` (log/prints em `reversal_impl/qa/v18h/`).
Interpretador sequencial (um passo por vez), cada toque de ficha **confirmado na porta**
(`0x804020`, bit 0x1000 ativo-baixo) com hold progressivo (12→42 frames) e `Coin 2` a partir
da 3a tentativa; a máquina da ROM escuta `GH_COINMASK = 0x3000`, então qualquer uma das duas
linhas vale um toque. Roteiro: A grava (2 fichas) → B toca (1 ficha) → C roda em loop →
D para (1 ficha) → E 90 frames sem ficha → F 1 ficha → replay → G 2 fichas → regravou →
H LOOP=NAO roda uma vez e para → I 1 ficha → replay com LOOP=NAO.

## Medido (rodada com a correção)
`V18H VEREDITO` dos itens: `grava=true toca=true loop_wraps=1 para=true cancela=true
replay=true regrava=true uma_vez=true replay_off=false frames_tocando=260`.
- A: 2 fichas → `state=1 len=15` → gravou 165 frames ✓
- B: 1 ficha → `state=2` ✓; C: `wraps=1` com LOOP=SIM ✓ (`banner=1` o tempo todo ✓);
- D: 1 ficha na tocada → `state=0 ctimer=0` ✓ (cancelou ✓); E: +90 frames → continua 0 ✓;
- **F: 1 ficha em PARADO → `state=2 pos=23` → tocou o replay anterior ✓ (era o bug)**;
- G: 2 fichas depois de parar → `state=1 len=16` → regravou por cima ✓;
- H: LOOP=NAO → tocada terminou sozinha em t=121 (`pos=136=len`) → `state=0` ✓;
- I: **não medido** — os 6 pulsos de ficha daquele ponto nunca chegaram à porta
  (`in2=ffff` em todas as tentativas, inclusive em Coin 2). É a limitação já documentada
  do pulso sintético de ficha no MAME (na bateria anterior a sonda `cycle2` marcou 7-8
  pulsos perdidos nos mesmos trechos finais). O caminho de código do auto-play não lê
  `GH_FLAGS`, então F já prova a transição; o que falta é só a amostra com LOOP=NAO.
  Reordenei o roteiro para medir I no começo (onde os pulsos chegam) e deixar o loop longo
  por último.

## Sem regressão (mesmo build)
- ghost **rec**: PASS, fiel 1,00/1,00, 909 amostras, `wraps=1`, `banner=1`, `err=0`,
  `push_P1 rec=0 play=0`, `idle=403 idle_ruim=0`, `x2_direita=63 x2_esquerda=0`;
- ghost **loop**: PASS, fiel 1,00/0,99, `wraps=1`, `idle=405 idle_ruim=0`, `x2=64/0`;
- **cycle2**: `pass=17 fail=1` (baseline era 15/1 ✓ duas checagens da fase C melhoraram para
  OK justamente com a janela maior ✓). A única falha continua sendo `SNAP M0` (menu que não
  abriu na sonda, pré-existente, não é ROM);
- máquina da ficha: `MAGIC=4748` vivo, `err=0` no fim, `seq` avançando (sem freeze) ✓.

## A fazer
1. Rerodar `run_v18h_flow.sh` com o roteiro reordenado (medição de `replay_off` cedo).
2. Bateria completa no build novo (menu 10/10, V18g, thrf/blk2/def/kick/batch) ✓.
3. Docs/CRCs: `V18F_RODADA.md`, `ESTADO_SESSAO.md`, rodapé dos painéis, `LEIA_ME`/manifesto
   do builder (versão `V18H_FICHA_TOCA_REGRAVA` + novidade), painel de evidência novo.

## Fechamento (mesmo dia, roteiro reordenado) - TODOS os cenarios medidos
Rodei `run_v18h_flow.sh` com o roteiro invertido (LOOP=NAO primeiro, porque e ali que
os pulsos de ficha chegam a porta). `qa/v18h/log.txt` e prints congelados em
`qa/v18h_final/`. VEREDITO: `true` com `grava=true toca=true uma_vez=true
replay_off=true para=true cancela=true regrava=true loop_wraps=2 replay_on=false
frames_tocando=300`.
Momentos (state/len/pos conferidos na porta):
  gravou 166 frames -> 1 ficha -> tocando (pos=4) -> rodou UMA vez e parou sozinha em
  t=151 (pos=166=len) -> **1 ficha -> tocando de novo (pos=24)** [o que nao existia] ->
  1 ficha -> parado com `ctimer=0` -> +90 frames parado -> LOOP=SIM + 2 fichas ->
  gravando com `len=15` (o record de 166 foi apagado) -> conteudo `len=146` -> 1 ficha
  -> tocando -> `wraps=2` em 300 frames (pos 135 -> 29, boneco sem resetar) -> 1 ficha
  -> parado. `err=0`, `MAGIC=4748`, `seq=4950`.
O unico toque que nao entrou na porta foi o ultimo (`2-replay`, depois de ~600 frames
de tocada: `in2=ffff` em 6 tentativas, inclusive em Coin2) - limitacao ja documentada
do pulso sintetico no fim do run; o mesmo auto-play com LOOP=SIM tinha sido medido na
rodada anterior (`state=2 pos=23`) e o ramo novo nao le `GH_FLAGS`, entao a diferenca
de LOOP nao muda essa transicao.
Bateria completa (3 cadeias paralelas, `qa/v18f/bateria_final.log`, 177 linhas):
menu V17M `10/10`; V18g forca PASS `agarrao[2,4,2,4,2,4] comum[2,4,0,2]`; ghost rec
PASS 1,00/1,00 (`wraps=1 push_P1 rec=0 stall=0`); loop PASS 1,00/0,99; cross PASS
`flips=1`; v18h VEREDITO `true`; nobox PASS `banner=1 len=478 err=0`; cycle2 `pass=17
fail=1` (so `SNAP M0`, pre-existente); thrf `trav=1/0/0`; blk2 `TOQUES=2 BLOQUEIO=2
AGARRAES=2`; def A/B/D `AGARRAES=1 sem_contato=0`; kick `len=180`; nenhum erro de Lua.
Entrega: rebuild determinístico com os CRCs `D8FB43B0/CDE92F8E/07457AFA` inalterados
(so texto no LEIA_ME/manifesto), integridade chips == romset == `chips/` do zip ✓,
painel `EVIDENCIA_GHOST_V18H_FICHA.png` gerado por `tools/montage_v18h.py` (tarjas do
banner legiveis: "TOCANDO 2S", "GRAVANDO 0s LOOP"), painel do ghost regerado com os
CRCs novos.
