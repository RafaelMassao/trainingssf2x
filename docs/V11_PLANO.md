# V11 — reversal com catálogo por personagem (estado de implementação)

Base: V10 validada na placa (V9S) + piloto Ken da V10 (ROM10 CRC 6870D535, ROM3 CRC A08373A8).
Objetivo declarado ao usuário: "pode ser por v11" = catálogo por personagem + submenu REV
mudando conforme o adversário.

## Decisões de projeto (V11)

* `%d6` do loop nativo do menu é o **NÚMERO** de linhas (TREINO=4, DUMMY=3, BOXER=1), não contador-1.
* `%d5` é o índice **RELATIVO** (começa em `REV_SCROLL`) e é o que o incrementa nativamente;
  o cursor '>' vem de `cmp.b MENU_SEL,%d5` (fonte V9S, linha 872). Mapeamento SEMPRE por `%d5`.
* Rolagem: `scroll = clamp(MENU_SEL - 2, 0, 3)` → cursor fica encostado na última linha visível.
* Aba DUMMY V11 = 6 linhas: globais `4(STUN), 5(POS), 7(DIR), 8(REV), 9(GOLPE), 10(FORCA)`.
  Limite de navegação do tab 1: `moveq #5,%d1` (era #2 na V9S, #3 na V10).
* Despacho de botão (fonte V9S em `cycle_selected_option_v8`): linhas 3/4/5 roteadas para
  `rev_cycle_option_v11` / `rev_cycle_golpe_v11` / `rev_cycle_forca_v11` ANTES do teste
  `cmpi.b #2,MENU_SEL` (esse caso arma o `DIR_CAPTURE_V8` — não tocar).
* RAM nova V11: bloco `0xFF7AC0..0xFF7ADF` (32 B, varrido no `rev_init_v11`; a sonda
  `mame_zero_probe.lua` já provou que 32 zeros/frame ali não impedem a luta real).
  Mapa: AC0 REV2_TARGET (0=P2 placa / 1=P1 banco de QA), AC2 REV2_OBJPTR long,
  AC6 GOLPE, AC7 FORCA, AC8 NCAND, AC9 DEFPICK, ACA IDNOW, ACB STRNOW, ACD LASTCHAR,
  AD0 TBLBASE long, AD4 NAMEBUF (12 B).
* Semântica do canal: `+0x16A` = id da **família** do especial, `+0x16B` = **força** (0/2/4).
  Confirmado no Ken (id 4/força 2 = Shoryuken médio, spid aparece em `+0x88`).
* Tabela do catálogo (gerada): candidata = 12 B = {id, força padrão, máscara de forças
  (bits 0,2,4), nome[8], folga}. 16 personagens, 80 candidatas, 960 B.
  Tabelas: `rev_cat_count_v11` (16 B), `rev_cat_defer_v11` (16 B, padrão do FIXO),
  `rev_cat_index_v11` (16 palavras = desloc até `rev_cat_entries_v11`).
  Padrão do FIXO: último golpe não-carga que não seja "RED /SHINKU/SUPER/ULTRA" e tenha
  >=2 forças (Ken/Ryu → Shoryuken idx 2 ✓).
* Regras de montagem que já quebraram a V10: contador de loop SEMPRE `moveq`; nunca
  `move.w An,mem`; ponteiro de objeto comparado com `%a6 = 0xFFFF884E` (palavra alta FFFF).

## Arquivos criados/alterados nesta etapa

* `tools/gen_rev_catalog_v11.py` → gera `tools/rev_catalog_v11.inc` (NÃO editar à mão).
  Defers medidos: [2,0,0,0,2,2,4,3,0,3,0,1,4,1,3,0] (Ken id4 → 2 = Shoryuken ✓).
* `tools/make_v11_inc.py` → gera `tools/rev_engine_v11.inc` a partir do V10 (renomeia
  `_v10→_v11`, equates REV2, hook com `cmp.l REV2_OBJPTR,%d2`, motor lendo catálogo,
  init varrendo os dois blocos, novas rotinas choose/pick/entry/cat_pick/rearm, menu
  rows/map/label/value e ciclos GOLPE/FORCA, tabelas de strings). 593 linhas.
* `tools/make_v11_builder.py` → gera `tools/build_training_avalaunch_v11_catalog.py`
  (renomeia v10→v11, concatena o catálogo, nav limit #5, despacho com 3 beq, manifesto
  e LEIA_ME novos).
* Entrega prevista: `delivery/avalaunch_v11_catalog/` (sfxjd.03c, ssf2xjdi_training.10,
  romset/ssf2xjr1d.zip, MANIFESTO_V11.json, LEIA_ME_V11.txt, SSF2X_V11_CATALOG.zip).

## Pendências imediatas

1. Corrigir a âncora `nav-limit` do gerador do builder (texto real do V10):
   `             '        moveq   #3,%d1\n        cmpi.b  #1,MENU_TAB\n', 'menu-limit')`
   (13 espaços de recuo na continuação; minha primeira versão usou 13 espaços + aspa
   errada e não casou).
2. Montar, corrigir erros de `m68k-linux-gnu-as` (prováveis: `mulu.w #im`, `lsl.b %d2,%d0`,
   `moveq #0,%a1`, displacement de `bra.w` para além de 32 K).
3. Checar com objdump: hook_addr na ROM10, símbolos novos presentes, e que os 6 endereços
   fixos chamados por ROM3/4 não mudaram (`training_wrapper 0x380000`, `training_stun_gate
   0x380BB2`, `training_input_gate 0x380C04`, `training_aux_input_gate 0x380C1E`,
   `training_core_input_gate 0x380C38`, `training_core_aux_input_gate 0x380C56`).
4. Boot test com `mame_boot_trace.lua` / `mame_zero_probe.lua` (RAM nova) antes de QA longo.
5. QA por personagem: `mame_v11_qa.lua` — modo 1P; navegar o cursor do P1 até o id desejado
   lendo `0xFF87DF` (byte +0x391 do objeto P1, navegável durante a seleção); confirmar com
   LP; na luta escrever `REV2_TARGET=1` (dummy = P1) e `REV_MODE=1`, deixar a CPU bater no
   P1 e verificar `+0x03: 0E→0C`, `+0x86/+0x88` = id esperado e HP do CPU caindo.
   Rodar vários personagens em paralelo (jobs de background, cfg/nvram separados).
6. Depois: regressões (menu TREINO/BOXER, Start abre/fecha, HUD, sem dizzy) + entregar.

## Fatos de QA que já estão provados (V10, para não repetir)

* Menu: DUMMY mostrava STUN/POS/DIR (bug de índice relativo→global corrigido usando `%d5`);
  com cursor na linha REV a janela desce (POS/DIR/REV) e `>` marca REV; botão cicla
  REV_MODE 0→1→2→0 (DESLIGA/FIXO/ALEAT) ✓ capturas em `reversal_impl/qa/v10/menu4/`.
* Motor V10 com Ken: OFF fired=0; FIXO fired≥1 com `+0x88=4` e HP do P1 caindo; UMA +1
  disparo por rearmação; ALEAT sorteia id/força; revalidado após abrir/fechar o menu
  (epis=4, apply=78, fired=3) ✓ `qa/v10/menu3` e `qa/v10/menu4`.
* Conhecido: STUN=SEMPRE faz o dummy ficar stunado (estado 0E preso) e a janela expira
  sem executar (apply=150, fired=0). Boxer: nenhum dos 16 ids disparou pelo canal de flag.
* Boot saudável: global `0xFF8008` passa por 0x0002 (~frame 1023) e luta = 0x0A
  (tipicamente 2029–3513 com coin 1100/1120, 1P start 1160, 2P start 1300/1340).
* Comando de QA (MAME 0.264 não mapeia ROM10; o Lua injeta o chip via poke16 em 0x380000):
  `/usr/games/mame ssf2xjr1d -rompath "<romset>;<dependencia HLE>" -cfg_directory ... -nvram_directory ...
   -autoboot_script <lua> -autoboot_delay 0 -nothrottle -video none -sound none -skip_gameinfo
   -seconds_to_run 240` com `V10_OUT=<dir>` no ambiente.


## Atualização (após montagem e QA da V11)

* Payload V11 montou: ROM10 12958 B, apêndice 2870 B, catálogo 960 B. ROM3 hook em
  0x782A0 -> jmp 0x382776 (símbolos: rev_object_hook_v11 0x2776, rev_engine 0x282a,
  rev_init 0x2aac, rev_menu_rows 0x2c4a, rev_map_row 0x2c9a, cycle option/golpe/forca
  0x2cd2/0x2cec/0x2d0a, rev_cat_count/defer/index/entries 0x2ea0/0x2eb0/0x2ec0/0x2ee0).
* Bugs encontrados e corrigidos (todos com prova em MAME):
  1. `moveq #0,%a1` / `tst.l %a1` ilegais -> teste por `tst.b REV2_NCAND`.
  2. `bsr.s`/`beq.s` fora de alcance -> `.w`.
  3. tabela de **palavras** (`rev_cat_index_v11`) exige desloc `2*personagem`:
     faltava `lsl.w #1,%d1` -> o catálogo lia o personagem errado (Ken mostrava os
     nomes/ids do Blanka).  Corrigido: Ken golpe 2 = SHORYUKE id 4.
  4. `rev_cat_pick_v11` destruía `%a0` (usa `lea ...,%a0`) e o motor, que já tinha
     carregado o ponteiro do objeto em `%a0`, passava a ler estado em RAM aleatória:
     episódios nunca armavam (apply=0).  Protegido com `movem.l`.
* QA do menu (reversão da V10 validada de novo): 6 linhas na aba DUMMY, scroll =
  sel-2 (0,0,0,1,2,3), REV 0->1->2->0, GOLPE 2->3->4->5 trocando nome e id
  (SHORYUKE/CRAZY KI id 8,10,12), FORCA 2->4->0 seguindo a máscara 0x15,
  TREINO/BOXER intactos, abrir/fechar com Start ok, motor depois do menu:
  hook=9560 apply=238 fired=9 epis=10 spid88=12.
* Limitação nova descoberta: **contra a CPU do jogo (modo 1 jogador) o canal não é
  consumido**  - o sítio 0x782A0 (limpeza nativa da flag) roda ~1x/frame em 1P e
  ~2x/frame em 2P, ou seja, só para objeto guiado por controle humano.  Escrever o
  canal no VBlank (apply>0, ~150 a 1500 escritas) não produziu nenhum disparo em 12
  sementes.  Removido de novo (código do canal no motor foi desmontado).  O modo
  treino de referência (Fightcade/Pof) também usa o dummy como segundo jogador.
* Varredura de personagem: toque no manche do P2 na seleção - `row` toques em Baixo e
  `col` toques em Direita movem o cursor; mapeamento medido (r0c0=04 Ken, r0c1=05,
  r0c2=06, r0c3=07, r0c4=0C, r0c5=0F, r0c6=0B, r0c7=08, r1c0=00, r1c1=01, r1c2=02,
  r1c3=03, r1c4=0D, r1c5=0E, r1c6=0A, r1c7=09).  Confirmar com 'P2 Button 1'.
  Campos do P2 ficam em **:IN0** ('P2 Right', 'P2 Down', 'P2 Button 1'), não em :IN1.
* Matriz de ids reversíveis por personagem: `qa/v11/MATRIZ_V11.md`.  12/16 personagens
  disparam no padrão do FIXO; Boxer não dispara (V12); Zangief/Dhalsim/Sagat têm
  evidência parcial.  Padrões do FIXO agora vêm do mapa VERIFIED do gerador.
* Ferramentos novos: `mame_v11_menu.lua` + `run_v11_menu.sh`, `mame_v11_char2p.lua` +
  `run_v11_char2p*.sh`, `mame_v11_idmatrix.lua` + `run_v11_matrix*.sh`,
  `mame_v11_char_qa.lua` (1P, CPU), `mame_v11_selprobe.lua`, `mame_v11_inputs.lua`.
