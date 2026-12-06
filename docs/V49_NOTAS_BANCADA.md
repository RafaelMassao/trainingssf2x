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

---
## V50 - inventario da fila (sonda reversal_impl/mame_v50_inv.lua, log qa/v37/inv50.log)

Formato CPS-2 confirmado em cps2.cpp 0.264: registro = [x, y, code16, colour], com
`nx = (colour>>8)&15 + 1`, `ny = (colour>>12)&15 + 1`, `paleta = colour & 31`,
`flipX = bit5`, `flipY = bit6` e o codigo REAL de 17/18 bits =
`code16 + ((y & 0x6000) << 3)`.  Dentro do bloco os tiles sao
`code + coluna + 16*linha` (coluna = +1, linha = +16).  Um registro pode cobrir
16x16 azulejos; o contador `azulejos()` do engine4 ja usa esses campos.

Banco B (o que o video varre nesta configuracao; banco A = 0 registros vivos),
a partir de OBJ_FIRST (r0 = registro 621 = 0x709368), luta com HUD+HITBOX:

| faixa | conteudo | registros | azulejos |
|---|---|---|---|
| r0..r15 | underlay do painel: r0 c0b5 11x1, r1 c094 5x1, r2..r4 f270 2x1, r5..r15 f270 **2x2** | 16 | 66 |
| r16..r21 | etiquetas (c06b 5x1, df08/c131/c171 4x1, c161 5x1, c141 3x1), pal 26 | 6 | 24 |
| r22..r32 | **digitos das cargas** (8000/8002/8003/802f = fonte nativa), 1x1 cada | 11 | 11 |
| r179..r199 | caixas (c0d1/c120, pal 17): 1x1, 2x1, 1x2, 1x3 | 21 | ~28 |

TOTAL do painel = 33 registros (PREV=34) para 101 azulejos.  Conclusoes de projeto:

1. **Underlay (16 registros, 11 deles 2x2)**: com blocos 8x2 assados na ROM grafica,
   a mesma area vira 2-3 registros.  Custo em atlas: uma corrida de 16 codigos
   consecutivos serve um bloco 8x2 (linha 0 = c..c+7, linha 1 = c+16..c+23).
2. **Digitos (11 registros 1x1)**: os unicos valores que aparecem sao 2,4,6,8,10,12
   e vazio.  Assando pares de digitos como bloco 2x1 (10 combos = 20 codigos),
   cada carga vira 1 registro: 11 -> 6.
3. **Caixas**: ja usam blocos pequenos (2x1, 1x3).  A otimizacao aqui e correr
   linhas de 16 (nx=16 horizontal, ny=16 vertical): cada caixa passa a 8 registros
   (4 quinas + 4 bordas) independentemente do tamanho.

## REABRIR A HIPOTESE DO TILEMAP (a nota antiga matou por erro de unidade)

A nota da V49 dizia "celula de scroll so endereca code <= 0x3fff e nossos azulejos
vivem em 0x1c0b4+, entao tilemap esta morto".  O inventario acima mostra que o
campo de 16 bits do registro de objeto dos NOSSOS azulejos e 0xc0b5/0xf270 etc., e
o codigo real = campo + ((y&0x6000)<<3) = 0x1c0b5 (18 bits, byte 0xe05a80 -> as
EPROMs sfx.21m/23m/25m/27m).  Ja uma CELULA de scroll endereca 13 bits = codigos
0x0000..0x1FFF = os PRIMEIROS 1 MB da regiao gfx = sfx.13m/15m/17m/19m.  Nao ha
nada de impossivel nisso: e so assar os azulejos do painel nessa janela baixa.

Por que isso importa mais que bloco grande: camada de scroll he um mapa de celulas
que PERSISTE.  O painel, as barras, as etiquetas e o aviso GRAVANDO/TOCANDO estao
sempre nos mesmos pixels de tela -> pintados UMA vez no tilemap, o custo por quadro
he literalmente zero (reescreve celula apenas quando um valor muda).  O que se move
(como as caixas, que seguem o lutador) continua na camada de objetos, porque a
posicao muda todo quadro e a celula de scroll nao tem subpixel.

Massao autorizou mexer em QUALQUER EPROM ("devemos deixar o modo treino zerado de
delay"), entao a janela baixa (sfx.13m/15m/17m/19m) esta liberada.

Proximo passo (sonda decisiva, barata): provar que existe regiao de tilemap que o
jogo NAO reescreve durante a luta.  Pintar um padrao, deixar 1000 quadros, conferir
se permanece e quanto custa.  Enderecos de VRAM das camadas em cps2.cpp precisam
ser lidos no mapa (0x8f0000? verificar), e o layout em pares de palavras
(celula = [atributo, code]).

---
# V51 - CAMADA DE SCROLL (transcrito do MAME 0.264 baixado em /tmp: cps2.cpp,
# cps1.cpp, cps1.h, cps1_v.cpp em 2026-12-05; URLs raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/<arquivo>)

## Mapa de enderecos (cps2.cpp, funcao do mapa da linha 1275+)
    0x000000-0x3fffff  ROM 68000
    0x700000-0x701fff  Object RAM banco 0 (cps2_objram_w<0>)   <- nosso "+0"
    0x708000-0x709fff  mirror 0x006000, Object RAM banco 1     <- nosso "+0x8000"
    0x8040e0-0x8040e1  bit0 = troca de banco da Object RAM (so decide qual o video varre)
    0x900000-0x92ffff  m_gfxram  (VRAM: paleta + tilemaps + rowscroll), escrita por
                       cps1_gfxram_w -> e OBRIGATORIO escrever por handler (em Lua,
                       prog:write_u16 sem "direct"), senao a tilemap nao suja e nada aparece
    0x804100-0x80413f  m_cps_a_regs (registros de video: bases, scroll x/y, camada on)
    0x800100-0x80013f  mirror dos mesmos registros
    0xff0000-0xffffff  RAM do jogo (nossa pagina 0xFF7xxx esta aqui)

## Registros de base (cps1.h, linhas 176-192) - indice = endereco/2
    CPS1_OBJ_BASE      = 0x00/2    CPS1_SCROLL1_BASE = 0x02/2
    CPS1_SCROLL2_BASE  = 0x04/2    CPS1_SCROLL3_BASE = 0x06/2
    CPS1_OTHER_BASE    = 0x08/2    CPS1_PALETTE_BASE = 0x0a/2
    CPS1_ROWSCROLL_OFFS= 0x20/2
    Valores padrao postos em video_start (cps1_v.cpp:2564): OBJ=0x9200, SC1=0x9000,
    SC2=0x9040, SC3=0x9080, OTHER=0x9100, e `cps1_get_videoram_base` devolve
    `&m_gfxram[(base & 0x3ffff) / 2]` (cps1_v.cpp:2110) -> o valor do registro HE o
    deslocamento em BYTES dentro da gfxram.  O jogo escreve os dele no boot (o mapa
    e gravado, entao a gente le a VRAM e reconhece o padrao de celula).

## Camadas (cps1_v.cpp:2546-2548)
    m_bg_tilemap[0]  celula 8x8 px,  mapa 64x64
    m_bg_tilemap[1]  celula 16x16 px, mapa 64x64
    m_bg_tilemap[2]  celula 32x32 px, mapa 64x64
    Ordem de desenho (cps1_v.cpp ~2943/3015): camadas + objetos com mascaras de
    transparencia por grupo; SC3 he a camada da frente (o jogo usa para o texto
    "ROUND / FIGHT"), entao serve de HUD sem brigar com os sprites.

## Formato da CELULA (get_tile2_info, cps1_v.cpp:2494-2511) - 4 bytes por celula
    palavra 0 = code (mascarado & 0x3fff -> 14 bits)
    palavra 1 = attr:  paleta = (attr & 0x1f) + 0x60   (SC3 usa as linhas 60..7f!)
                       flips  = TILE_FLIPYX((attr & 0x60) >> 5)
                       grupo  = (attr & 0x0180) >> 7   (prioridade vs sprites)
    NAO existe nx/ny em celula de scroll: cada celula he UM azulejo.
    Codigo fora da faixa -> "pen_data = m_empty_tile" (transparente), nao explode.

## Layout do tilemap na RAM (tilemap2_scan, cps1_v.cpp)
    SC1: idx = (row & 0x1f) + ((col & 0x3f) << 5) + ((row & 0x20) << 6)
    SC2: idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
    SC3: idx = (row & 0x07) + ((col & 0x3f) << 3) + ((row & 0x38) << 6)
    byte = base + idx * 4.  Para a area visivel de SC3 (12 col x 7 linhas de 32 px)
    isso e simplesmente idx = row + col*8 -> 96 celulas = 384 bytes.

## Enderecamento de grafico dos scrolls (mapper_cps2, cps1_v.cpp:1613-1622)
    sprites: "addressed linearly by the CPS2 sprite code" (NAO estao na tabela)
    scrolls: { SCROLL1|SCROLL2|SCROLL3, 0x00000, 0x1ffff, bank = 1 }
    gfxrom_bank_mapper faz `code <<= shift` (shift: SC1=0, SC2=1, SC3=3), aplica a
    tabela (bank 1 => soma dos tamanhos dos bancos anteriores = 0x20000 unidades)
    e devolve `(base + (code & (bank_sizes[bank]-1))) >> shift`.  Comentario do
    fonte: "20000-3ffff physical"  =>  os scrolls veem a METADE ALTA do espaco de
    unidades graficas; os sprites veem o linear.  CONSEQUENCIA PRATICA (a testar):
    os azulejos hoje assados em 0x1c0d1 (byte 0xe06880, usado por objeto) podem NAO
    ser alcancaveis por celula de scroll  =>  a V51 assa os azulejos do painel na
    janela alcancavel pelos scrolls.  Isso he exatamente o que o Massao autorizou
    ("pode mexer em qualquer eprom"), e os chips do grupo 13m/15m/17m/19m (ou a
    metade alta dos 21m/23m/25m/27m) ja estao no kit.

## Medido nesta sessao (sondas novas, logs em reversal_impl/qa/v37/)
    * mame_v50_vram.lua (600 quadros de luta, HUD/HIT desligados): das 98304
      palavras da gfxram, só 1224 mudaram.  Maiores regioes ESTAVEIS:
        0x9103b6..0x9205de  33045 palavras  (livre/nao usada)
        0x9237e0..0x92fffe  25616 palavras  (livre/nao usada)
        0x900a7e..0x90752a  13655 palavras  (paleta + sobra)
        0x90bb96..0x91007a   8819 palavras  ini: 0009 5600 0010 5600 ...  <- CELULAS
        0x9082e8..0x90ba2a   7074 palavras  ini: 5600 0000 5600 0000 ...  <- CELULAS
        0x907eee..0x9082d6    501 palavras  ini: 0013 2ea4 0020 2eac ...  <- CELULAS
      => tilemap NAO he reconstruida todo quadro.  Cache de HUD em camada de scroll
         e viavel; o que impossibilita o cache he somente a Object RAM (V49b).
    * mame_v40_engine5.lua medindo com a V49a: MED=-1 em todas as fases (a sonda
         nao consegue disparar pulo nesse build)  =>  usar mame_v48_engine4.lua,
         que aceita os 5 digitos de fase (HUD, HIT, SKIP_PAL, SKIP_DRAW, NOST).
    * ATRIBUICAO DO CUSTO (v50attr4.log, V49a, mesmo estagio, P1 parado):
         00 nada    MED=41  rec=153 til=39168
         10 so HUD  MED=44  rec=186  (+33 registros = o painel)
         01 so HIT  MED=45  rec=233
         11 junto   MED=55  rec=244
         110 (com SKIP_PAL=0 por descuido) 54 | 1110 SKIP_PAL=1  MED=54
         1101 SKIP_DRAW=1  MED=44   <<<<<< O EXCESSO INTEIRO ESTA NO DESENHO
         1111 SKIP_PAL=1+SKIP_DRAW=1 MED=44
         010/011 so caixas 46/45
      => paleta custa ~0 (1 quadro); geometria+escrita das caixas custa ~11 quadros;
         HUD sozinho custa 3.  O jogo tem POUCA folga: 33+80 registros juntos
         estouram o vazio do quadro e cada estouro = 1 vblank perdido.  Lei nao he
         linear: o modelo "x ciclos por registro" nao fecha (33 registros = +3,
         80 registros = +11, mas os dois juntos = +14), entao o unico caminho para
         delay ZERO he DEIXAR DE ESCREVER todo quadro, nao escrever mais barato.
    * knob GH_V40_BLK (nx/ny nos tracos das caixas) NAO TEM EFEITO no build vigente:
         MED e rec identicos para BLK=1, 4 e 8 (rec=244 nos tres), porque com
         GH_V46_BAKED=1 o retangulo sai por .v46_hline/.v46_vline (caminho de
         registros assados) e nunca por .v37_hline/.v37_vline.  Provado com
         tools/v49_build.sh 0 /tmp/chip_v50blk{1,4,8}.bin <BLK> 1 0 +
         tools/v50_blkmed.sh (logs v50blk{1,4,8}.log).
    * Compilacao de controle: `bash tools/v49_build.sh 0 /tmp/x.bin 1 1 0` gera
         ROM10 CRC A5D13DC3 (diferente da entregue 881EF4A0), mas MED identicalico
         (41/44/45/55) => serve de controle para experimentos.

---
# V51 - A CAMADA SC2 (16x16) FUNCIONA: ACHADOS DEFINITIVOS (2026-12-05)

## 1. Video deste sandbox NAO tem saida grafica
- `-video soft` (com ou sem xvfb-run) e `-video opengl` sob Xvfb: a maquina NUNCA
  termina o start do screen e o `-autoboot_script` nao executa (prova: /tmp/t.ok
  nao criado, rc=124; log da sonda nunca aparece).  `-video none` roda e pokando
  o chip da certo, mas `screen:snapshot()` devolve PNG 384x224 PRETO (1 cor).
- Consequencia: nada de print do emulador.  A validacao visual passou a ser feita
  por RENDER OFFLINE: refazer o calculo do MAME em Python com o despejo da VRAM
  (`tools/v51_render.py`, `tools/v51_sim.py`, `tools/v51_prev.py`).

## 2. Registradores CPS-A: o proprio jogo escreve as bases (ROM3, CPU 0x356..0x3B6)
Desmontado com capstone sobre a imagem correta (WORD_SWAP em cada chip; mapa de
ssf2xjr1d: 03c@0, 04a@0x80000, 05@0x100000, 06a@0x180000, 07@0x200000, 08@0x280000,
sfxd.09@0x300000; ROM10 entra em 0x380000).  Cada write vale `base = reg*256`,
alinhado em 0x4000 e mascarado em 0x3ffff:
    move.w #$9180,$804100   OBJ     -> 0x18000 (CPS-2 ignora: objetos ficam no ASIC)
    move.w #$90c0,$804102   SC1     -> gfxram 0x0C000  (CPU 0x90C000)  celula 8x8
    move.w #$9040,$804104   SC2     -> gfxram 0x04000  (CPU 0x904000)  celula 16x16
    move.w #$9080,$804106   SC3     -> gfxram 0x08000  (CPU 0x908000)  celula 32x32
    move.w #$9200,$804108   OTHER   -> gfxram 0x20000
    move.w #$0,$80414e / #$106,$804150 / #$106,$804152
    0x80410c/0e e 0x804110/14 = scroll X/Y (o jogo reescreve todo quadro desde
    $5c/$60/$64(a5)); o byte impar do endereco NAO importa, o indice e addr/2.
Logo: **o indice do registrador = (endereco-0x804100)/2** (0 OBJ, 1 SC1, 2 SC2,
3 SC3, 4 OTHER, 5 PALETTE) - corrigir a nota antiga que dizia 0,4,8,12.

## 3. Formato da celula SC2 (cps1_v.cpp tilemap1_scan + get_tile1_info)
    idx  = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
    byte = 0x04000 + idx*4  ; celula = [code, attr] (duas palavras)
    code = valor cru (SEM mascara) ; gfxrom_bank_mapper(GFXTYPE_SCROLL2, code):
           shift=1, range scrolls 0..0x1ffff -> phys = 0x10000 + (code & 0xffff)
           byte_gfx = phys*128 = 0x800000 + 128*code
    **code_de_celula = code_de_sprite - 0x10000**  (e so isso!)
    linha de paleta = 16*((attr & 0x1f) + 0x64?  NAO: + 0x40)  => linhas 64..95
    flips = (attr & 0x60) >> 5 (1=X, 2=Y) ; group = (attr & 0x180) >> 7
    (SC1 usa +0x20 => linhas 32..63; SC3 usa +0x60 => linhas 96..127)
    paleta: palavra da VRAM p = linha*16 + pen ; bright = 0x0f+((w>>12)<<1),
            c = ((w>>8|4|0)&0xf)*0x11*bright/0x2d   (cps1_build_palette)

## 4. O QUE A SC2 SIGNIFICA PARA O NOSSO ATLAS
Os tiles assados em 0xC00000..0xFFFFFF (sprites 0x18000..0x1FFFF, ex.: 0x1C0D1)
estao DENTRO da janela da SC2 (0x800000..0xFFFFFF) => **nada de re-assar**: basta
por a celula = code-0x10000.  Tiles do jogo em code < 0x10000 (ex. digitos
0x8000/0x8002/0x8003/0x802f, etiquetas 0xc06b) NAO alcancam a SC2 => esses sim
precisam ser copiados para o atlas (0x1C0xx livres) e entao usados.

## 5. PROVA VISUAL OFFLINE (render)
`tools/v51_prev.py` escreveu 60+ celulas no despejo d0 e `v51_render.py` desenhou
em `reversal_impl/qa/v37/v51r/sim_b04000.png` e `prev_b04000.png`: o xadrez do
underlay, a etiqueta e a linha aparecem EXATAMENTE nas colunas/linhas pedidos
(col 6..17, row 1..5 = x 96..287, y 16..95).  Geometria, paleta e mapeamento de
codigo confirmados.
Ainda: no despejo d0 a area VISIVEL da SC2 estava com um unico code (vazia) e as
unidades que o jogo mexe ao andar estao em byte 0x7800..0x7FFF = idx >= 0xE00 =
col>=32/row>=32, ou seja FORA da tela => **o jogo nao toca nas celulas visiveis
da SC2 neste estagio** => custo do HUD vira ~zero (pinta uma vez; confere um
sentinela por quadro).

## 6. CUSTOS MEDIDOS (para nao esquecer)
nada 41 | so HUD 44 | so HIT 45 | HUD+HIT 55 | com SKIP_DRAW 44  =>  os +11 estao
na geometria/escrita das caixas; o HUD (33 registros) custa 3.  Com SC2 o HUD vai
a ~0 e as caixas precisam de cache por (personagem, animacao, quadro) - V52.

## 7. PROXIMO PASSO (V51 implementacao)
(i) assar digitos 2/4/6/8/10/12 e o vazio em codes livres do atlas (runs
0x1C085..0x1C08F, 0x1C0C5..0x1C0CF, etc.); (ii) PATCH 51 no catalog: pintura da
SC2 (tabela de celulas + sentinela + so reescreve o que muda), copia da linha de
paleta para a linha 64+, remover painel/etiquetas/digitos do caminho de objetos e
a cauda correspondente; (iii) medir com engine4 (esperado: 11 volta a ~42-44).

## 8. V51 - PROVA DE QUE A SC2 E DESENHADA (05/12, fontes cps2.cpp + ROM)
`tools/v51_cpsb.py` (caca escritas em 0x804100..0x80417f / 0x8001xx) no programa
do jogo achou o que decide tudo:

    0003ee  move.w #$12c2, $804166      ; LAYER CONTROL (init)
    0005d8  move.w #$12ce, $804166      ; LAYER CONTROL (idem, com outras flags)
    001922  move.w d1,   $804166        ; runtime
    00196e / 001b64  move.w $4e(a5), $804166
    0020bc / 0020d6  move.w #$9ce / #$6ce, $804166   (demo/attract)
    000406 / 0005bc  move.w #$3e / #$3f, $804122     ; VIDEOCONTROL (bit2=row scroll)

Decodificando 0x12CE com cps2.cpp:1004-1035 (l0=(v>>6)&3, l1=(v>>8)&3,
l2=(v>>10)&3, l3=(v>>12)&3 e o ajuste que remove a camada 0):
    l0=3 SC3(32x32) ; l1=2 **SC2(16x16) DESENHADA** ; l2=1 SC1(8x8) ; depois sprites.
Prioridades (m_pri_ctrl = saida em CPU 0x400004, o jogo poe 0x106):
    SC3=0, SC2=1, SC1=0, SPRITES=6  ->  a SC2 fica ABAIXO dos sprites e ABAIXO da
    SC1, mas ACIMA do cenario (SC3).  Objeto sempre no topo -> caixas/hud de objetos
    continuam por cima; o painel em SC2 pode ser coberto por lutador no canto.
Conteudo medido no despejo da luta (d0): SC1 na area do painel so tem palavras
0x0000 e 0x0020 (metade/metade, camada vazia) e SC3 tem UM unico code -> nada
opaco por cima do painel.  Concluindo: PAINEL EM SC2 E VISIVEL NESTE JOGO.

## 9. V51 - LAYOUT CORRETO DO PAINEL (transcricao completa)
Ver `reversal_impl/V51_TRANSCRICAO_PAINEL_HUD.md` (0 records, codigos reais,
paletas e formulas, pronta para virar dados Python).  Correcoes importantes
contra o que estava escrito em `V51_LAYOUT_HUD_OBJETOS.md` (que eu tinha chutado
de um resumo): screen_y = obj_y - 16 (nao -1); underlay em x 24..375 / y 40..87
(cols SC2 1..23, rows 2..5); etiquetas em x 38 e y 48/60/72 (passo de 12 px,
NAO 14); barras em screen x 268..363, y 48 (medidor) e 60 (janela), tabela
GH_V47_TAB, passo de 8 px, 12 pastilhas; os itens "sublinhado / divisor
diagonal / colofonia x256.." NAO existem no build V47.  O passo de 12 px das
linhas de texto atravessa a fronteira row3/row4 -> realinhar para y 48/64/80.
Paletas a copiar no init (obj -> SC2 = +0x40): 0x09->0x49, 0x00->0x40,
0x0C->0x4C, 0x0E->0x4E, 0x1A->0x5A.
Bugs achados pela transcricao: `V47_B0_CODE=0xc07a` aponta para a cadeia de
caneta 4 (o balde 0 deveria ser 0xc07b, caneta 6) e o balde 0 sai #770000 em
vez do verde da rampa POF.  Os scripts tools/v51_prev.py e v51_sim.py usavam
0x1C0D4 (hairline) e 0x1C0CB (vazio no ROM); corrigidos para 0x1C0B5/0x1C06B.

## 10. V51 - TILES DE NUMERO ASSADOS (primeira parte pronta)
`tools/gfx_atlas.py` ganhou `V51_VAL = ['2','4','6','8','10','12']` (alocado em
0x1C085..0x1C08A, cadeia contigua, indice = (valor>>1)-1) e o zip novo
`qa_v20_tree/roms_v51gfx/ssf2xjr1d.zip` (103 codigos; MUDOU sfx.21m/23m/25m/27m,
os outros 8 graphic chips ficam iguais).  `gfx_bake.py verify ... 1c08a` confere
o "12" nos dois halves.  Falta ainda assar: digitos 0..9 (ou os 35 digrafos
00..34 para os contadores de stun) e os rotulos NUNCA/SEMPRE/NORMAL.

## 11. VIDEO REAL: O BLOQUEIO ERA O MODAL DE CRC DO MAME (nao o OpenGL)
Print capturado por x11grab provou: com `-video soft` sob Xvfb o MAME abre a
janela "One or more ROMs/disk images for this system are incorrect ... Press any
key to continue" e a maquina fica PAUSADA.  O script Lua roda (top-level), mas
`register_frame_done` nunca é chamado -> nenhuma luta, nenhum flag, nenhum
RES.  Por isso -video none funcionava e video soft nao.  NAO existe opcao de
linha de comando para isso (`-noverify` nem existe; `-skip_gameinfo` nao cobre).
FUNCIONOU: `xdotool search --class mame` + `windowfocus` + `key --window $W
Return` a cada 2s nos primeiros 40s.  Runner definitivo: `tools/v51_shot3.sh`
(usa a sonda validada mame_v48_engine4.lua, -throttle -speed 100, 1024x768).
Prova de que o video nao perturba a metrica: mesma configuracao (roms_v51gfx,
HUD+HIT, NF=900) deu MED=55 com janela aberta, identico ao MED=55 sem video.
- Detalhe que quebrou duas execucoes: o runner precisa de `cd qa_v20_tree`
  porque -rompath e relativo; sem isso da "Required files are missing".
- `tools/v51_crop.py` recorta a area 384x224 dos prints e salva versao 3x.

## 12. "roms_stock" NAO E STOCK: O DUMP DA PLACA JA TEM 5 HOOKS PARA O SLOT 10
Caca de `4E F9 00 38` (jmp absolto para 0x38xxxx) nas ROMs de programa, com
WORD_SWAP (byte i de CPU = arquivo[i^1]):
  sfxjd.03c 0x1C12->0x380C04, 0x1C26->0x380C1E, 0x7F06E->0x380BB2
  sfxjd.04a 0x69972->0x380C38, 0x69986->0x380C56   (presentes em TODOS os sets)
  sfxjd.03c 0x1BB4->0x383FD2 e 0x782A0->0x382794   (so nos nossos builds)
Consequencias:
1. `qa_v20_tree/roms_stock/ssf2xjr1d.zip` = dump da placa SEM os nossos dois
   hooks, mas com a ROM10 de um build nosso (59FAA84E).  Como a sonda pokeia o
   chip em 0x380000, o payload fica alcancavel pelos cinco hooks da placa e o
   HUD ainda aparece (rec 153->186->233->244).  Logo a linha "stock" da tabela
   NAO e o jogo puro: ela e "nosso hook principal desligado".
2. O set legitimo `ssf2xj` (Japan 940223, upload) carrega mas e bloqueado por
   bios obrigatorio: dl-1425.bin CRC d6cf5ef5 (temos 6ebed2ee).  Para a linha
   stock de verdade falta esse arquivo (512 KB, vem na instalacao do MAME do
   Massao se ele ja rodou CPS-2 com som).
3. Piso conhecido do jogo sem codigo de treino (registros antigos da sonda):
   MED 36-40 (`abctl`/`abcp`=40, `abff8300`/`abff8500`=36).  Nossas fase 00
   dao 40-41, ou seja, payload parado no ar = custo zero.  O custo real esta
   so no desenho de HUD e caixas.
