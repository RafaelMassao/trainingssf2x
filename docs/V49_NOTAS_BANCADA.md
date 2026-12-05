# V49 — busca do custo ZERO (notas de bancada, 04/12 noite)

Substitui a hipótese de camada TX de `V49_PLANO_ZERO_CUSTO.md` (que seguiu para tilemap e não é
o caminho agora — ver §"tilemap" no fim).

## Medido nesta rodada (tudo na MESMA corrida, MAME 0.264, -video none, Boxer vs Boxer)
`reversal_impl/qa/v49/car1.log` (sonda `mame_v48_engine4.lua`, NF=600; fase de 5 dígitos
h,t,skip_pal,skip_draw,**carimbo**):

| fase | o que está ligado | MED | PREV | PLOW | rec | til |
|---|---|---|---|---|---|---|
| 00001 | nada | **41** | 0 | 0 | 153 | 39.168 |
| 10001 | HUD | 45 | 34 | 0 | 186 | 47.616 |
| 01001 | HITBOX (carimbo OFF) | 47 | 0 | 80 | 233 | 59.648 |
| 11001 | HUD+HITBOX (carimbo OFF) | **55** | 34 | 80 | 244 | 62.464 |
| 01000 | HITBOX (carimbo **ON**) | 46 | 0 | 80 | 233 | 59.648 |
| 11000 | HUD+HITBOX (carimbo **ON**) | **55** | 34 | 80 | 244 | 62.464 |
| 10000 | HUD (carimbo ON) | 45 | 34 | 0 | 188 | 48.128 |

⇒ **O carimbo (cache de sombra das caixas) não serve para nada**: ligá-lo não muda MED nem
número de registros. Ele nunca acerta, porque a geometria muda todo quadro.

## Raio-X da fila (`reversal_impl/qa/v49/fila.log`, sonda `mame_v49_fila.lua`)
* **NÃO EXISTE marcador de fim de lista** no SSF2X: varrendo os 1024 registros de cada banco,
  nenhum satisfaz `y>=0x8000 or attr>=0xff00` (`marcador_em_registro=-1`). No MAME
  `find_last_sprite` desiste e o chip varre **os 1024 registros inteiros todo quadro**, com
  nosso overlay ligado ou não. ⇒ **o tamanho da nossa lista não muda o trabalho do chip de
  vídeo**; o que muda é só o ciclo de 68k.
* Banco vivo da luta: janela 0x708000 (registro de saída `OBJBASE=0x7080`, lido pela sonda
  `mame_v49_txprobe.lua`); na janela 0x700000 daquele quadro não havia nada.
* Registros do jogo: 384..703 (243 não zerados). Nosso pool de caixas: 800..895 (`PLOW=88`).
* Cursor do jogo: **CMAX = 0x701368 = registro 621**, `COLL = 0` em 500 quadros ⇒ o gap
  622..799 é reserva pura, **não precisa de preenchimento**.
* `GH_V40_PROF=1` (chip `/tmp/chip_v49prof.bin`, CRC 3A8A9BC0): **CALLS = 1 por quadro** em
  todas as fases ⇒ a rotina das caixas NÃO roda duas vezes (hipótese da V40 enterrada).

## Onde está o custo, então
Sobra uma explicação: **ciclo de 68k do nosso motor, todo quadro**.
* V44 vs V47 emitem 3× menos registros/azulejos e o MED é idêntico ⇒ não é a emissão.
* `SKIP_DRAW=1` (pula geometria+escrita das caixas) devolve MED a 41 ⇒ o custo está dentro dos
  módulos, não no hook.
* Carimbo ON não muda nada ⇒ o caminho que roda é o completo.
* O quadro do jogo quase não tem folga: painel +4, caixas +6, os dois +14 (superlinear, porque
  as duas rotinas disputam a mesma janela e o frame estoura).

## ACHADO QUE MUDA O JOGO: o guarda do painel existe, mas está pela metade
`tools/v21_hud_stun.inc`:
* `gh_v40_sig` (linha 804) assina EXATAMENTE as entradas do painel: cargas 0xff84ce/d6/50e/522/
  524/52b, medidores `GH20_P2M/GH20_P2L`, `V21_P2_STEP`, `GH_STATE`, HUD_ON, MENU_OPEN, estado
  0xff8008. Buffer `GH_V40_SIGB = 0xff7f60` (+0..f assinatura, +16 tick, +20 cursor; +24/+28 livres).
* `gh_v28_painel` (linha 1052) já tem o caminho `jsr gh_v40_sig` / `bne desenha` / senão
  `adda #(GH_V28_RECS*8),%a1` / `bra .gh_v40_pain_out` — **mas o rótulo `.gh_v40_pain_out` nunca
  foi escrito**, então `GH_V40_PG=1` nem linka (`undefined reference to .gh_v40_pain_out`). Por
  isso o knob ficou em 0 desde a V40 e o painel é redesenhado todo quadro.
* Regra V42: o painel escreve nos DOIS bancos (`%a3 = %a1+0x8000`). Como nada limpa a área acima
  do cursor do jogo, pular a reemissão mantém os dois bancos corretos.

## Implementação V49 (painel com custo ~zero)
1. `gh_v40_sig`: logo após o `movem`, `cmp.l GH_V40_SIGB+20,%a1` / `bne .gh_v40_sig_dif`
   ⇒ só pula se o cursor do jogo for o MESMO do quadro em que desenhamos (prova de que a região
   621..fim do painel não foi reescrita pelo jogo).
2. No painel vivo (`prototypes/ssf2xjr1/training_candidate_avalaunch_v11_reversal_pilot/
   ssf2x_training_avalaunch_v11_reversal.s`, `draw_boxer_hud_fast_v7` / `.fast_hud_draw_v7`):
   * entrada: `jsr gh_v40_sig`; `beq` → `move.l GH_V40_SIGB+28,%a1` → saída;
   * caminho desenha: `move.l %a1,GH_V40_SIGB+20` antes de desenhar e
     `move.l %a1,GH_V40_SIGB+28` na saída (guardar o cursor de saída dispensa saber quantos
     registros o painel tem).
3. Build com `PG=1` (`bash tools/v40_build.sh 0 /tmp/chip.bin 1 1 0 0`). O refresh forçado a
   cada 64 quadros já existe no tick (cinto).
4. Medir: fase 10 deve cair de MED 45 → 41; PREV continua 34 (os registros existem, só deixam de
   ser reescritos); flicker 0; P2 atacando; menu; dark; ghost.
5. Se vingar, a mesma ideia para as caixas, por lutador: assinar (ponteiro de animação, quadro de
   animação, x, y) e pular cálculo+reemissão quando o lutador está parado, mantendo o rastro no
   lugar (limpar só quando a assinatura muda).

## Mapas do CPS-2 lidos na fonte do MAME (guardados para a rota de tilemap)
* `capcom/cps1.h:176-189` — registradores CPS-A (palavras em 0x804100/0x800100): +00 OBJ_BASE,
  +02 SC1, +04 SC2, +06 SC3(TX), +08 OTHER, +0a PALETTE, +0c/0e SC1 x/y, +10/12 SC2 x/y,
  +14/16 SC3 x/y, +20 rowscroll, +22 videocontrol. **Não legíveis pelo barramento** (só `.w` no
  map; a sonda leu 0 em todos).
* `capcom/cps2.cpp:1294` — RAM de vídeo 0x900000..0x92ffff (handler `cps1_gfxram_w`);
  `map(0x400000,0x40000b).ram().share(m_output)`: +00 OBJ_BASE (lido **0x7080**), +02 UNK1
  (0x807d), **+04 PRI = 0x4650**, +06 UNK2 (0x1101), +08 XOFFS (0x0040), +0a YOFFS (0x0010) —
  esses são legíveis ✓.
* `capcom/cps1_v.cpp:2546-2548` — tilemaps: [0] 8×8 (gfx 0/1, paleta +0x20), **[1] 16×16 (gfx 2
  = a MESMA folha dos objetos, paleta +0x40)**, [2] 32×32 (gfx 3, +0x60), todos 64×64.
  Célula = 2 palavras: code (&0x3fff) + attr (pal = attr&0x1f, flip = (attr&0x60)>>5,
  group = (attr&0x180)>>7). Mapeamento [1]: idx = (row&0xf)+((col&0x3f)<<4)+((row&0x30)<<6);
  [2]: idx = (row&7)+((col&0x3f)<<3)+((row&0x38)<<6).
* `find_last_sprite` / `cps2_render_sprites`: `code = base[i+2] + ((y&0x6000)<<3)` (YEXT), desenha
  do último para o 0; obj RAM 0x2000 palavras = 1024 registros por banco; banco trocado em
  0x8040e0.
* Limitação: célula de tilemap só endereça code ≤ 0x3fff (2 MB) e nossos azulejos estão em
  0x1c0b4+ (acima de 8 MB) ⇒ pintar em camada exigiria assar o painel de novo em código baixo.

## Estado
Entrega vigente continua **V47** (ROM10 59FAA84E). O build tentado com PG=1 falhou no link e
deixou `delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10` em A3D0B23B — **restaurar
para 59FAA84E antes de qualquer entrega**. Fontes `.inc` continuam com PG=0/PROF=0 (verificado).

---
## Rodada de fechamento (2026-12-04, noite)

### Medidas engine4 (NF=600, mesmo estagio, char 10, um chip por vez)

| chip | knobs | 00 | 10 | 01 | 11 | rec/til fase 10 |
|---|---|---|---|---|---|---|
| v47ref | TAIL=0 PG=0 | 41 | 45 | 47 | 55 | 186 / 47616 |
| v49ctl | TAIL=0 PG=0 | 41 | 45 | 47 | 55 | 186 / 47616 |
| v49a | TAIL=1 PG=0 | 41 | 44 | 45 | 55 | 186 / 47616 |
| v49b | TAIL=1 PG=1 | 41 | 44 | 46 | 53 | **153 / 39168 = piso** |
| v49c | TAIL=1 PG=1 FONTC=1 | 41 | 45 | 47 | 54 | 186 / 47616 |

Conclusoes:
1. **A cauda com delta (TAIL=1) e o ganho real**: -1 na fase 10, -2 na 01, -2 na 11.
   Zero a varredura de ~145 registros x 4 longs x 2 bancos que `clear_overlay_tail`
   fazia todo quadro; agora andamos so do rastro (`GH_V49_TAILPC`) ate `OBJ_END`.
2. **O guarda do painel (PG=1) faz o que se espera do ponto de vista de emissao**:
   rec cai de 186 para o piso 153 e til de 47616 para 39168 (idempime ao da fase 00).
   Mas o MED da fase 10 so cai 1 (45->44): o painel ja nao desenha, entao o resto do
   "+3" e `training_prepare_font_v7` (roda antes do guarda) + banner + call do guarda.
3. **FONTC=1 REPROVADO (medido)**: mover `bsr.w training_prepare_font_v7` para depois
   do guarda desliga o guarda (rec volta a 186). A preparacao mexe no cursor/%a4 de
   jeito que a assinatura do painel precisa dela ANTES da comparacao. O knob fica no
   codigo como documentacao da hipotese morta, default 0.
4. **Build deterministico**: `bash tools/v49_build.sh 0 /tmp/chip_v49b.bin 1 1 1`
   reproduz CRC32 `00AA6E1E` byte a byte. ROM3 `CBD630E9` e ROM4 `F7CD4133` intactas.
5. Hipoteses mortas nesta linha (nao reabrir sem evidencia): tilemap do painel
   (celula so endereca code <= 0x3fff, nossos azulejos vivem em 0x1c0b4+); carimbo
   NOST (nunca acerta); desenho duplo (CALLS=1/quadro); marcador de fim de lista CPS-2
   (o MAME varre os 1024 registros de qualquer forma, entao encurtar a lista nao compra
   nada enquanto houver escrita).

### Decisao de arquitetura da V49

`delivery/` continua na V47 (ROM10 `59FAA84E`) ate a bateria passar. Candidato:
**V49b** (TAIL=1 PG=1 FONTC=0), ROM10 `00AA6E1E`, +22268 B de payload, hooks 0x782A0 e
0x7FD28 inalterados. Proximo alvo de custo: as caixas (fase 01 = 46 vs piso 41), que
pedem guarda por lutador (ponteiro de animacao + x + y + flip) no mesmo espirito do
guarda do painel.
