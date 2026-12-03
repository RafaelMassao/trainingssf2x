# ARQUITETURA — como o modo de treino vive dentro do SSF2X

Documento de engenharia. Tudo aqui foi **medido** no MAME 0.264 (set `ssf2xjr1d`) ou lido do
código-fonte do driver CPS-2 (`cps2.cpp`). Onde houve suposição, está marcado.

---

## 1. Onde o código mora

```
EPROM 10 (27C512, 512 KiB, janela do chip 0x380000..0x3FFFFF)
  ├─ 0x380000  training_wrapper            <- nosso, corpo principal
  ├─ 0x380BB2  training_stun_gate          <- gate do stun injetado
  ├─ 0x380C04  training_input_gate
  ├─ 0x380C1E  training_aux_input_gate
  ├─ 0x380C38  training_core_input_gate
  ├─ 0x380C56  training_core_aux_input_gate
  └─ 0x382794  alvo do hook  (ponto de desenho do HUD, rotinas V20/V37 acima de 0x382000)

ROM3 (sfxjd.03c)  0x782A0:  70 00 1D 40 01 69   ->   jmp $382794   (6 bytes, CRC CBD630E9)
ROM4 (sfxjd.04a)  intacta (CRC F7CD4133) — só foi tocada na época do ghost (buffer em RAM)
```

- O arquivo da ROM10 no cartão é **interleaved**; a visão de CPU troca cada par de bytes.
  Por isso o chip montado (`payload.bin`, ordem de CPU) tem md5 próprio e a ROM gravada tem
  outro. Comparar sempre no mesmo domínio.
- **Payload atual**: 22 118 bytes em ordem de CPU (apêndice V11 = 12 030). Sobra espaço, mas o
  corpo tem constraint de tamanho (seção 5).

## 2. Fileira de objetos (Object RAM) — o que decide o que aparece

Driver CPS-2 (cps2.cpp):

```
map(0x700000,0x701fff).w(cps2_objram_w<0>)          // banco 0
map(0x708000,0x709fff).mirror(0x006000).rw(cps2_objram_r<1>, cps2_objram_w<1>)   // banco 1
map(0x8040e0,0x8040e1).w(cps2_objram_bank_w)        // bit 0 = troca de banco
cps2_objram_latch(): no VBlank, memcpy(buffered_obj, cps2_objbase(), obj_size)   // foto do quadro
cps2_render_sprites(): anda do FIM da tabela para o início
```

Consequências práticas e verificadas:

- Um registro = 8 bytes: `x, y, code, attr` (4 words). Record N está em `0x700000 + 8*N`.
- `OBJ_FIRST = 0x701368` (**record 621**), `OBJ_END = 0x701900` (record 800). O painel ocupa
  **621..733**, o banner fixo do ghost mora em `0x701830` (record 774) e o **pool das caixas**
  vai de record 800 para cima (`GH_V38_LOW = 0x701900`, teto `0x702000`, tabela de 1024).
- Como o render anda do fim para o começo, **registro mais novo é desenhado por cima**. Daí a
  divisa e o hairline do menu serem emitidos no FIM da fila.
- Ler `0x701900` por Lua devolve sempre zero: a janela `0x700000` não tem handler de leitura.
  As duas janelas apontam para os mesmos dois arrays alternando pelo bit de banco.
- **REGRA DE OURO (custou a V43):** o motor **limpa a área da fila a cada quadro**. Nada do que
  desenhamos persiste. Todo pixel do HUD/caixa precisa ser **reemitido todo quadro** e escrito
  **nos dois bancos** (o que está na tela é o banco do quadro anterior, e o jogo zera o do
  quadro em montagem). `MIR` ficou como knob só para as caixas; no painel ele foi **removido**.

## 3. Atributo de sprite e os azulejos que usamos

```
nx = ((attr >> 8)  & 0xF) + 1        ny = ((attr >> 12) & 0xF) + 1
tiles em code + nxs (o nibble baixo volta dentro do grupo de 16) e + 0x10 * nys
```

- `nx/ny` **não replica** o azulejo: consome azulejos consecutivos da folha. A primeira
  tentativa da V34 pintou lixo (`0xF274..0xF277`) por causa disso.
- Azulejos úteis mapeados (decididos **por screenshot/medida de caneta no emulador**, nunca por
  decodificação da folha — a decodificação se mostrou não confiável):
  `0xF270/0xF271` par do quadriculado, `0xF273` = 1 linha cheia, `0xF2A8` = 1 coluna cheia
  (a linha fina de 1 px), `0xF2AB/0xF1A3` = 2 colunas, `0xF2A7` = 3, `0xF1A6` = moldura real do
  menu de pausa (relevo 10/13/11/10), `0x8020` = espaço 16×16 transparente, `0x802E` = glifo
  4×2 das letras (canetas 7 e 9).
- Azulejo de objeto **não recorta**: se a peça é 16/16 opaca, ela tapa. Por isso "linha fina"
  exige tile de 1 coluna cheia, um registro por segmento (`attr = 0x0009`).
- Linha de paleta `0x09` = `#111111` (o preto do padrão do painel); `0x0C` = azul-claro do menu.
  A divisória reusa a MESMA caneta 0 do quadriculado — zero escrita de paleta.

## 4. RAM própria e as áreas proibidas

`0xFF7C00..0xFF7EFF` é nosso. Mapa atual:

| Endereço | Uso |
|---|---|
| `0xFF7C00..0xFF7CFF` | SHA — sombra do carimbo de estado (16×16 entradas) |
| `0xFF7D00` | SLOT (byte) |
| `0xFF7D08..0xFF7D0F` | CNT (4 words) |
| `0xFF7D10..0xFF7D7F` | **livre** (a V43 usou `GH_V43_CLEAN`/`GH_V43_PAL` aqui; hoje nada) |
| `0xFF7D80..0xFF7EF0` | pilha privada (SSTK/SBOT) |
| `0xFF7F40..0xFF7F5F` | **FONT_WHITE_BACKUP — nunca usar** |
| `0xFF7F60..0xFF7F7F` | **ruim quando o menu abre** (`GH_V40_SIGB` mora aqui, knob PG=0) |
| `0xFF7F80..0xFF7FDF` | limpo (medido) |

Flags de controle (`0xFF7F00..0xFF7FDF`, todas medidas/vivas):

```
HUD_ON 0xff7f06   MENU_OPEN 0xff7f07   MENU_SEL 0xff7f08   MENU_TAB 0xff7f12
PREV   0xff7f19   HIT_ON   0xff7f37    SENT     0xff7f3b    NOST    0xff7f3e
CALLS  0xff7fac   TILES    0xff7fa8    LIM      0xff7fb0    SAVE    0xff7fb4
PLOW   0xff7fb8   YSAV     0xff7fbc    COLL     0xff7fe0    CMAX    0xff7fe4
BREAD  0xff7fe8   SVSP     0xff7fec    SMIN     0xff7ff0    SSUE    0xff7ff4
```

Do lado do jogo: `0xff8008` = estado (luta = `0x000a`), `0xff801c` = contador de quadro (nasce
no VBlank, **não** prova ausência de drop), tabelas dos lutadores em `0xff8400` (P1) e
`0xff8800` (P2), id de personagem em `0xff87df`/`0xff8bdf`.

**Causa do escurecimento (V40p), curada:** a tabela de assinatura do painel morava em
`0xFF8100..0xFF8217`, que é **RAM do jogo**. Migrou para a área própria acima.

## 5. Constraint de tamanho e as asserções do builder

- **Qualquer mudança no corpo** (antes do apêndice) tem de ser **tamanho-exata**: o hook
  `0x382794` e os seis gates fixos não podem se mover. Truque usado: trocar instrução por
  `bsr.w` + forro de `nop` com o mesmo número de bytes.
- **O apêndice** (rev_engine / ghost / v21 / v37) pode crescer sem mover nada.
- O builder (`tools/build_training_avalaunch_v11_catalog.py`) **aborte** se divergir:
  6 âncoras `FIXED` + `hook_addr == 0x382794` + rotinas V20/V37 ≥ `0x382000`.
- Fato de montagem que derrubou a primeira V43: `lea rotulo,%a0` sai **PC-relativo curto
  (4 bytes)**, não 6. Com `.rept 10` = 124 B e `.rept 53` = 746 B, o forro correto era
  **60 e 371 nops** (`bsr.w` = 4, `nop` = 2).

## 6. Caminho de desenho de um quadro (ordem real no asm)

```
bsr.w training_prepare_font_v7      // deixa %a1 = OBJ_FIRST e %a4 = linha de paleta
bsr.w gh_v28_painel                 // 12 registros do painel, addq #96,%a1
lea   0x007093C8,%a3                // cursor do banco B
.rept 10                            // pastilhas do fundo (underlay)
.rept 53                            // etiquetas (FAST_HUD_LABEL_COUNT_V7)
.gh_v18_skip_labels
6× fast_decimal_state_v7            // números das cargas
jsr   gh_v21_bars_v21               // barras de stun + pastilhas + divisa
jsr   gh_v37_boxes_v37              // caixas (hitbox/hurtbox/colisão/agarrão)
bsr.w clear_overlay_tail            // varre [cursor, OBJ_END) nos dois bancos
jsr   gh_v18_banner_v18             // GRAVANDO / TOCANDO
```

`PREV` medido = **113** registros do painel + `PLOW` = **136** do pool das caixas.
`clear_overlay_tail` **não** alcança 621..733 enquanto o cursor está lá — é o que faria um bloco
fixo sobreviver... se a fila persistisse. Ela não persiste (seção 2).

## 7. Escrita barata de registro

`WREC` (caixas) e `WREC2` (painel) gravam um registro com **dois `move.l`** com
auto-incremento, em vez de quatro `move.w` + `jsr/rts` + checagem de teto:
**~196 → ~72 ciclos por registro**. O teto não é checado por registro porque `.v37_rect` conta o
custo do retângulo inteiro (guarda atômica da V37b) e o teto do pool baixo (224 registros) nunca
deixa o contador de byte virar.

Atenção: na CPS-2 `code+1` **não é** a mesma linha girada — é outro desenho. O bloco `nx=2`
economiza 26% dos registros quando os tiles consecutivos são compatíveis, e isso foi checado por
foto, não por suposição.

## 8. Orçamento do quadro e o que já foi tentado

68000 a 16 MHz / 59,94 Hz ≈ **267 000 ciclos por quadro**. A cena Boxer×Boxer já chega perto do
teto, então cada pacote extra de ciclos empurra uma fração dos quadros além do limite e isso
aparece como pulo mais longo (40 → 55/60).

| Caminho | Efeito medido |
|---|---|
| Tirar espelho do painel | 55 → 54–56 = **dentro do ruído** (mantido por limpeza, não por ganho) |
| Trim delta no pool baixo | fase 01: 49 → **46** |
| Menos registros escritos (V43, pulando reemissão) | 41/44/46/53 → 40/43/46/51, **mas painel some** |
| ODD (só quadro par) | 11 = 48–50, **rejeitado** por atraso de 2 quadros |
| Paleta do menu (`.v38_pal`) | **não custa nada** (011 = 45 = 01) |

Alavanca honesta restante: **reduzir o número de registros emitidos por quadro** mantendo a
reemissão total (blocos nx=2/ny=2 na moldura e nos traços das caixas, menos pastilhas nas barras).
