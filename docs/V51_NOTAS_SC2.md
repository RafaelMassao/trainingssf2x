# V51 — NOTAS SC2 (05/12): fonte do MAME lido + medições ao vivo

## 1. O que o fonte do MAME diz (cps2.cpp / cps1_v.cpp, 0.264)
URLs: https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps2.cpp ,
      https://raw.githubusercontent.com/mamedev/mame/master/src/mame/capcom/cps1_v.cpp ,
      https://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps1.h
Cópias locais: /tmp/cps2.cpp /tmp/cps1_v.cpp /tmp/mame0264_cps1.cpp /tmp/c1.h

* `cps2_base_map`: ROM 0x000000-0x3FFFFF; **saída CPS-B em 0x400000-0x40000B**
  (`share(m_output)`); obj RAM **0x700000-0x701FFF** (w) e **0x808000? não:
  0x708000-0x709FFF espelhada com mirror(0x006000)** rw+share(m_objram[1]);
  **0x804100-0x80413F** `.w(cps1_cps_a_w).share(m_cps_a_regs)`; **0x804140-0x80417F**
  `.rw(cps1_cps_b_r, cps1_cps_b_w)` (SEM share ⇒ leitura devolve 0xffff);
  **VRAM 0x900000-0x92FFFF** `.w(cps1_gfxram_w).share(m_gfxram)`.
* `cps2_objram_bank_w` (0x8040e0, bit0) escolhe o banco; `cps2_objbase()` usa
  `baseptr = 0x7000` xor 0x0080 conforme o bit0 do banco ⇒ banco ativo.
* **`cps2_objram_latch(state)` = memcpy(m_cps2_buffered_obj, cps2_objbase(), 0x2000)**
  ⇒ o vídeo trabalha numa CÓPIA da fila, travada num sinal (VBLANK).
* `find_last_sprite()` (cps2.cpp:845): caminha a fila a partir de 0, de 4 em 4
  palavras (registro de 8 bytes), e PARA no primeiro registro com
  **`y >= 0x8000` OU `colour >= 0xff00`** ⇒ `m_cps2_last_sprite_offset = offset-4`.
  Se NENHUM marcador for achado: **desenha as 1024 filas inteiras**
  (`m_cps2_obj_size/2 - 4`).  O laço de desenho é `for (i = last; i >= 0; i -= 4)`
  ⇒ **o custo é o COMPRIMENTO DA VARREDURA (posição do marcador), não o número de
  registros que escrevemos**.  Registros zerados NÃO são marcador ⇒ continuam
  sendo varridos (e desenhados como tile 0).
* `render_layers` (cps2.cpp:1004): `layercontrol = m_cps_b_regs[layer_control/2]`;
  l0=(v>>6)&3, l1=(v>>8)&3, l2=(v>>10)&3, l3=(v>>12)&3; ajuste "tira a camada de
  sprites": se l==0, sobe a próxima.  0x12CE ⇒ l0=3(32x32) l1=2(16x16) l2=0→1(8x8)
  l3=... e `m_pri_ctrl` (saída 0x400004) dá prioridade por nibble.
* **enable (cps1_v.cpp):**
  `m_bg_tilemap[0]->enable(layercontrol & mask[0]);`
  `m_bg_tilemap[1]->enable((layercontrol & mask[1]) && BIT(videocontrol, 2));`
  `m_bg_tilemap[2]->enable((layercontrol & mask[2]) && BIT(videocontrol, 3));`
  ⇒ a camada 16×16 = tilemap[1] = get_tile1_info: precisa de um BIT do
  layer control (máscaras por jogo, em cps1.h/cps2.cpp) **e** bit2 do VIDEOCONTROL.
* `cps1_gfxram_w(offset, ...)`: `page = (offset >> 7) & 0x3c0` (offset em PALAVRAS)
  e só marca célula suja se `page == (m_cps_a_regs[CPS1_SCROLLi_BASE] & 0x3c0)`
  ⇒ base 0x9040 = página 0x40 = bytes 0x04000-0x041FF por página de 128 palavras.
  (0x804100+4 ⇒ CPS1_SCROLL2_BASE ⇒ camada 16×16 na VRAM 0x04000 ✓)
* `get_tile1_info`: `code = gfxrom_bank_mapper(GFXTYPE_SCROLL2, code)` com
  **shift = 1** (code<<1) e `tileinfo.set(2, code, (attr & 0x1f) + 0x40, flip)`;
  `tileinfo.group = (attr & 0x0180) >> 7`.  Código fora da faixa do banco ⇒
  `code == -1` ⇒ `pen_data = m_empty_tile` ⇒ **INVISÍVEL** (não dá erro).
* `tilemap1_scan`: idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6) ✓
* Paleta lida em 0x900000 + linha*32 (512 linhas × 16 canetas) ✓
  SC1(8×8)=linhas 0x20-0x3f, **SC2(16×16)=0x40-0x5f**, SC3(32×32)=0x60-0x7f
  ⇒ **as 32 linhas da SC2 são só nossas** (o cenário usa SC3/8×8).

## 2. Medições AO VIVO (jogo rodando, Lua escrevendo na VRAM)
Sonda: `reversal_impl/mame_v51_play.lua` (comandos `regs`, `sweep`, `lc <dec>`,
`sc2`, `sc2probe`, `sc2off`) + runner `tools/v51_sc2_test.sh` / `tools/jogo.sh`.
Luta alcançada em ~frame 3461 (fingerprint idêntico ao das medições).

* **SC2 na luta: 336 células (24 col × 14 linhas), TODAS code=0x2000 attr=0x00** ✓
  e continuam iguais depois de a câmera andar ✓ ⇒ camada viva na memória, nunca
  reescrita pelo jogo (ótimo para sentinela barata).
* **A escrita Lua CHEGA** ✓✓ (`sc2probe` depois de `sweep` mostra os 30 códigos e
  os attrs 0x09/0x1a/0x0109/0x00 nas células) ⇒ handler cps1_gfxram_w funcionando.
* **MAS NADA APARECE NA TELA** ✗✗ com o layer control original do jogo (0x12CE),
  para TODOS os códigos testados (0x0001..0xfffe, inclusive 0xf270 e os do atlas).
* Registradores lidos ao vivo (prog:read_u16): **todos os CPS-A = 0x0000** ✗ e os
  CPS-B = 0xffff (inclusive 0x804166) ✗ — a região CPS-B não tem `share`, então a
  leitura NÃO devolve o registrador; os CPS-A zerados indicam que o jogo escreve
  as bases por outro caminho (ou que o valor real fica só no array do driver).
  `pri(0x400004)=0x4630`, `objbase(0x400000)=0x7080`, `bankswap(0x8040e0)=0`.
* Teste em andamento: `lc 4863` (= 0x12FF, **todos os 6 bits de máscara ligados**,
  tamanhos inalterados: 0x12FF ⇒ l0=3, l1=2, l2=... iguais) reafirmado todo quadro,
  para ver se a 16×16 acende.  Print: /tmp/lc_sweep_panel.png.
* Paletas medidas (palavras 0..3 de cada linha):
  linha 0 = ff24 ffff f700 f007 | 9 = f111 f111 f111 f111 | 12 = f111 ffff f999 ff00
  | 14 = f000 ffff fffc fff9 | 26 = fec9 fda7 fc84 fa62 (dourado do painel)
  | 64 = ffe5 ffb4 fc81 f879 → depois do meu copy virou fff6 ffc4 ... ⇒ as linhas
  0x40-0x5f tinham conteúdo, mas não são usadas pelo cenário (SC3 usa 0x60-0x7f).

## 3. Consequências para o plano (POR QUE ISSO MUDA A METRA)
1. Se o custo do HUD/Hitbox vem do **comprimento da varredura de objetos** (nota 1,
   `find_last_sprite`), então a otimização certa NÃO é "menos registros": é
   **colocar o marcador de fim de fila logo depois do nosso último registro** e
   escrever nossos registros CONTÍGUOS ao fim da fila do jogo (~registro 153),
   e NUNCA varrer/zerar até OBJ_END (a cauda da V47/V49 faz exatamente isso e pode
   estar garantindo varredura de 1024 registros ✓✓).  Isso é ganho de UMA PALAVRA
   por quadro, sem SC2 nenhuma, e deve ser medido ANTES de qualquer refatoração.
2. Inventário medido (V50): painel = 33 registros em 621..653; caixas = 21 registros
   em ~r179 (≈800); OBJ_END = 800; cauda zera até OBJ_END.  Com (1) verdadeiro,
   "caixas em 800" custa a varredura de 800 registros ✓ explicaria 45, e o
   painel+caixas juntos explicariam 55.
3. SC2 só entra no jogo se a camada 16×16 estiver ligada; se o teste `lc` acender,
   o painel em tiles fica viável (0 registros ✓✓).  Caso contrário, caminho (1).

## 4. PATCH 51 (marcador de fim de fila) — IMPLEMENTADO E MEDIDO, resultado NEGATIVO
Código novo em `tools/v51_mark.inc` (involucro `gh_v51_banner_v51`, ligado pelo
builder com string-swap no último `jsr gh_v18_banner_v18:l`, knob `GH_V51_MK=1`;
**ficou OFF por padrão** — sem o knob o build é o comportamento V49a).

Tabela medida (sonda `mame_v48_engine4.lua`, mesma máquina/estágio, 600q/fase):

| fase | baseline V49a | marcador fixo | marcador dinâmico | hi medido | marcador calculado |
|------|---------------|---------------|-------------------|-----------|--------------------|
| 00 nada | 41 | 41 | 41 | 620 | (nunca gravado) |
| 10 HUD  | 44 | 44 | 44 | 653 | 0x7094A8 (registro 661) |
| 01 HIT  | 45 | 46 | 46 | 879 | - |
| 11 junto| 55 | 53 | 54 | 879 | - |

Ou seja: nenhum ganho líquido. A varredura dinâmica achava o fim certo
(`ach=0x709468` = registro 653 = fim do painel ✓) e gravava, mas a sonda lia
zeros nesse endereço (`MARDUMP B[7094a8]=0,0,0,0`).

Por quê (lido no fonte, `cps2.cpp` 0.264):
* `screen_vblank().append(cps2_objram_latch)` → **o desenho usa uma CÓPIA
  travada na VBLANK** (`memcpy(m_cps2_buffered_obj, cps2_objbase(), obj_size)`);
* o mapa é `0x700000..0x701FFF .w(cps2_objram_w<0>).share(m_objram[0])`
  (**escrita-only**: leitura devolve zero) e `0x708000..0x709FFF
  .rw(cps2_objram_r<1>, cps2_objram_w<1>)`, com r/w =
  `m_objram[m_objram_bank ^ 1]`;
* `find_last_sprite` ainda para em `base[offset+1] >= 0x8000 ||
  base[offset+3] >= 0xff00`, e sem marcador desenha `obj_size/2-4` = as 1024
  linhas. A tese do custo estava certa; o que errou foi **onde** gravar.
* Consequência prática: para o marcador valer, ele tem de cair no array que o
  latch copia **naquela VBLANK** — como painel e caixas já fazem (por isso
  aparecem), mas a janela pela qual a Lua/payload veem e gravam são arrays
  opostos conforme o bit de banco.  Ficou registrado: `hi=620` na sonda x
  `0x709468` no payload = duas vistas diferentes.

Bugs desta tentativa (todos corrigidos no fonte, todos úteis para a próxima):
1. Guardar o marcador por `GH_V49_TAILPC != 0` deixava **HUD desligado sem
   marcador nenhum** (fase 01 subiu de 45 para 46).  Guardado por estado é
   frágil: o certo é o marcador cair sempre acima do último registro vivo.
2. Varredura pelo banco A (0x700000) **nunca acha nada** — leitura é 0 por ser
   escrita-only.  Tem de ser pelo banco B (0x708000).
3. **0xFF7A00..0xFF7A1F NÃO é janela livre**: é o estado do sled da V49
   (`GH_V40_SIGB`: assinatura 0..F, tick 0x10, cursor de entrada 0x14).  Os
   ponteiros do marcador liam/gravavam em cima disso (`mka=0x701900` falso).
   Mudado para `0xFF7A24/28/2C/30` (diagnóstico), `0xFF7A34` (switch) e
   `0xFF7A38` (rastro).  Nota anterior ("janela livre por sonda") vale para a
   mask de 6 bits em 0xFF7A20, não para 0x7A00..0x7A1F.
4. 68000 puro: `cmpi.l #imediato,%a1` não existe e `0x8002(%a0)` precisa de
   68020 — o espelho do outro banco se alcança com `adda/suba.l #0x8000`.

Sonda: `mame_v48_engine4.lua` ganhou `MARK` (mk/hi/nz por banco) e `MARDUMP`
(palavras do endereço marcado) — fica, porque é o que mede o comprimento da
varredura, que é o custo real da camada de objetos.

### 4.1 Variante V51b (marcador só pela janela 0x700000) — também negativo
Se o latch copia o outro array, gravar o marcador pela janela `0x700000`
(`m_objram[bank^0]`) devia resolver. Medido com `GH_V51_MK=1`
(chip `F1AEB20A`, mesmas 4 fases): **41 / 44 / 46 / 55** contra
41 / 44 / 45 / 55 da V49a. Ou seja: nem pela janela "certa" o marcador paga.

Leitura honesta do conjunto (duas variantes, cinco builds):
* o modelo `find_last_sprite` está certo no papel, mas **não é o que manda no
  nosso caso**: as ~400 linhas virgens acima de `hi` já eram desenhadas na V49a
  e custam pouco; o +3/+4/+14 vem dos NOSSOS registros com tile de verdade
  (painel 33 registros, caixas ~80 registros no pool 800..879, tiles em blocos
  `nx/ny`) e do custo de CPU da emissão, não do comprimento da varredura.
* a fase 01 piorou 1 quadro em todas as variantes do marcador: o involucro
  (`movem` de 6 registradores + varredura) não é de graça. Ele fica no fonte
  desligado; quem quiser repetir o experimento, `GH_V51_MK=1`.
* corolário prático: para chegar a 41/41 é preciso **tirar azulejos do quadro**
  (painel e caixas desenhados numa camada de scroll, que o chip lê por inteiro
  de qualquer jeito) ou **devolver ciclo ao jogo cortando trabalho nativo**
  (cronômetro, animação do palco, plateia). A camada 16x16 (SC2) não acendeu no
  spike — a habilitação depende de `layer_enable_mask` do jogo e de
  `BIT(videocontrol,2)`, e as leituras desses registradores pela Lua não são
  confiáveis. A camada 32x32 (SC3, que é a que o palco usa) está provada viva.

## 5. V52 -- A CAMADA 16x16 ACENDEU (payload liga os bits; Lua pinta)
Feito nesta tacada (fonte 0.264 real lido em
/tmp/mame0264_sparse/src/mame/capcom/, NAO o master de /tmp):

* `cps1_config_table` nao tem entrada para nenhum `ssf2*`; o `MACHINE_RESET`
  cai no fallback `{"cps2", CPS_B_21_DEF, mapper_cps2}` (cps1_v.cpp:2010) e
  esse def traz `layer_enable_mask = {0x02, 0x04, 0x08, 0x30, 0x30}` e
  `layer_control` de reset = **0x26**.  Habilitacao (cps1_v.cpp:2358..2360):
      tilemap[0] (8x8)   : layercontrol & 0x02
      tilemap[1] (16x16) : (layercontrol & 0x04) && (videocontrol & 4)
      tilemap[2] (32x32) : (layercontrol & 0x08) && (videocontrol & 8)
  Registradores CPS-A: layer control = 0x804166, video control = 0x804122,
  scroll2 X/Y = 0x804110 / 0x804112 (`CPS1_SCROLL2_SCROLLX = 0x10/2`).
* **PATCH 52** (`tools/v52_sc2.inc`, knob `GH_V52_SC2=1`, chip CRC BBD6F4F9):
  no mesmo par de pontos do banner, faz `leu|=#4; gravou` em 0x804166 e
  0x804122 e cai no banner com `jmp` (sem `movem`).  Custo: 4 reads + 4 writes
  por quadro.  **Provado no ar**: com esse chip a camada 16x16 passou a
  aparecer na foto (chao do palco ganhou o padrao da SC2 e o "1P/2P" ficou
  coberto), ou seja, a escrita do payload vence a do jogo porque roda depois.
* Sonda `persist` (nova no `mame_v51_play.lua`): celulas escritas em 0x904000
  (SC2), 0x908000 (SC3) e 0x910000 (tabela de row scroll) continuam VIVAS nos
  4 quadros seguintes => **o jogo so monta essas camadas na carga do palco**,
  nao quadro a quadro.  Correcao da nota anterior: o motivo do spike V51 nao
  ter aparecido NAO foi "piso do quadro", foi a camada desligada.
* Geometria SC3 (32x32, `tilemap2_scan`): base 0x908000,
  `idx = (row&7) + ((col&63)<<3) + ((row&56)<<6)`, `code = palavra & 0x3fff`,
  paleta `(attr&0x1f)+0x60` (linhas 96..127), flip `(attr&0x60)>>5`,
  grupo `(attr&0x180)>>7`.  SC3 **nao** tem row scroll (so tilemap[1] tem, e
  quando `BIT(videocontrol,0)`; o comentario do driver diz que sf2 usa row
  scroll sem setar esse bit).
* Enderecamento de azulejo no CPS-2: `mapper_cps2_table` = uma faixa
  SCROLL1|2|3 de 0x00000..0x1ffff com `bank=1`, e `bank_sizes` do CPS_B_21_DEF
  vale 0 => em `gfxrom_bank_mapper` a mascara fica 0xffffffff e o resultado he
  **identidade** (code entra e sai igual).  O stride do layout 16x16 he
  `4*16*16 = 1024` bytes na regiao decodificada, enquanto o atlas grava objetos
  em `code*128` (`gfx_bake.bake_tiles`).  Igualando os dois:
  **code_sc2 = code_obj / 8** -- portanto o painel precisa ser alocado em
  codigos multiplos de 8 para ter tile proprio na SC2.
* Consequencia de design (o "original" = SC2 invisivel): para usar a camada sem
  mudar o palco, o payload precisa, na carga do palco, **apagar a SC2 inteira**
  (celulas com tile em caneta 0 = transparente, `m_empty_tile`/transmask cuida
  do resto) e depois pintar so o nosso painel.  Feito isso, o palco fica
  identico ao de hoje e o HUD passa a custar uma escrita de palavra por digito.
* Pendencia da prova: as celulas pintadas com `code_obj/8` ainda nao foram
  reconhecidas visualmente na foto (o chao da SC2 do proprio jogo dominou a
  imagem).  Proximo passo: apagar a SC2, pintar o painel com tiles do atlas em
  codigo multiplo de 8 e conferir.

## 6. V53 -- correções do spike (fonte 0.264 lida em /tmp/mame0264_sparse)
* Registradores CPS-A reais: PALETTE_BASE = 0x80410A (valor 0x9140 -> fonte da
  paleta em **0x914000**, linha L em L*32); SCROLL2_SCROLLX/Y = **0x804110 /
  0x804112**; VIDEOCONTROL = 0x804122; ROWSCROLL_OFFS = 0x804120; OTHER_BASE =
  0x804108.  `cps1_cps_a_w` so refaz a paleta (`cps1_build_palette`) quando o
  escrevido e o PROPRIO registrador PALETTE_BASE -- por isso copiar cores sem
  cutucar 0x80410A nao mudava nada.  O spike V51 copiava de 0x900000, que he o
  tilemap da SC1, nao a paleta.
* Layer control do CPS-2 NAO e um registrador CPS-A: he porta CPS-B
  (`cps2_port(machine, CPS2_LAYERCONTROL)`), lida em 0x4000xx.  O que acendeu
  a 16x16 no PATCH 52 foi o `videocontrol |= 4` (0x804122); a escrita em
  0x804166 e inocua aqui, mas para a placa real o correto e mexer no par
  CPS-B (registrador de prioridade/camadas) -- conferir antes de gravar mask.
* Census da SC2 na luta real (sonda sc2probe, janela 24x14): **309 celulas com
  code 0x2000 e attr 0x00** (tile em branco) + as celulas que nos pintamos.
  Ou seja, neste palco a camada 16x16 esta inteirica em branco: ligar a camada
  nao revela arte nenhuma e nao altera o palco.  O que mudou o chao nas fotos
  foi efeito colateral de mexer em paleta/row table, nao conteudo da SC2.
* Consequencia: para o painel existir na SC2 basta (a) acender a camada,
  (b) pintar celulas, (c) acender a paleta certa (linhas (attr&0x1f)+0x40, com
  rebuild via 0x80410A).  Falta确定 o codigo de azulejo: candidatas em teste
  0x580 (calibracao: mesmo offset de bytes do tile de ceu da SC3 0x1600,
  0x1600*4096 = 0x580000 = 0x580*1024), 0xC08 ((0x1C088 & 0xFFFF)*128/1024),
  0x7022 (passo 512), 0x1C11 (passo 2048).  0x3811 e 0x1811 ja tentadas e
  invisiveis.

## 7. V53k -- PROVADO: celulas escritas na pagina 0x904000 aparecem na tela
* Ferramentas: tools/v53_marker.py assa quatro azulejos-marker na EPROM grafica
  (roms_v53gfx) com canetas 1..15 (nunca transparentes) e a sonda `sc2bands` do
  runner cobre o mapa inteiro com quatro faixas de 14 linhas (a janela tem 14
  linhas), separadas por duas linhas virgens; cada faixa usa UMA formula:
  banda0 as-is 0x1C100 (A diagonal), banda1 &0xFFFF 0xC108 (B anti-diagonal),
  banda2 &0x3FFF 0x0110 (C barras verticais), banda3 //8 0x3823 (D barras
  horizontais).  Autovalidacao do assador: A/B/C/D OK.
* RESULTADO (reversal_impl/qa/v37/jogo/foto_033232.png = /tmp/v53k_bands.png):
  apareceram DOIS padroes novos -- um pente de "dentes" no ceu e um zigue-zague
  de losangos no chao de baixo.  Ou seja, a escrita funciona e a formula esta
  entre as testadas; falta identificar qual banda e qual camada (SC1 vs SC2),
  porque o Lua NAO mexe em registrador CPS-A (escrever 0x804110/0x804112/
  0x804122/0x80410a pela 'program' nao chega ao handler -- so o payload 68k
  consegue), entao o scroll da camada e o do jogo e a janela e desconhecida.
* Proximos passos ja decididos: ampliar e comparar os dois padroes com os
  quatro marcadores renderizados, isolar banda por banda, e entao mover o
  controle de scroll para o payload (PATCH 53) onde a escrita funciona.

## 8. V53n/V53r — A CAMADA 16x16 E O FUNDO OPAQUE DO PALCO (negativo decisivo)
Corridas com foto (mesmo palco, mesma cena, ferramentas tools/v53_shot.sh):
* A = chip_v49a + comando `sc2cells` (Lua escreve celulas, nada em CPS-A):
  palco normal, painel do HUD normal, nenhuma celula nossa aparece.
  => escrevar a pagina 0x904000 sozinha NAO desenha nada: a camada esta
  desligada no LC/VC do jogo.  Confirmado.
* B = chip_v52 (payload faz LC|=4 e VC|=4, sem mexer em scroll): o fundo
  inteiro do palco (palmeiras, ceu, mar, areia) FOI EMBORA, restando sprites
  (lutadores, dançarinas) e a barra de vida.  O painel do HUD sumiu junto
  porque o involucro do PATCH 52 nao preserva %d0 (corrigido no PATCH 53).
* C = chip_v53 (payload com push/pop de %d0) e HUD=0: tela normal.  O banner
  do payload so executa quando o caminho do HUD roda; com HUD=0 as escritas
  CPS-A nem acontecem.  Fica registrado: o gancho do banner NAO e universal.
* D = chip_v53 e HUD=1 + `sc2quad` (mapa inteiro coberto com quatro
  hipoteses de code -> azulejo, uma por quarto vertical, cada quarto com o
  code que, na sua hipotese, aponta para o azulejo virgem 0x1C0E2):
  TODOS os quatro quartos ficaram escuros (frac_claro 0.13..0.35 contra
  0.88..0.92 da corrida A).  Nenhuma hipotese produziu transparencia.

CONCLUSAO (validada em quatro corridas):
1. As camadas de scroll da CPS-2 sao OPACAS: nao existe "pen 0 transparente"
   no tilemap; transparencia so existe para code fora da faixa do mapper, e
   isso e inalcanivel porque a celulo he uma palavra de 16 bits e a faixa
   valida do mapper_cps2 cobre justamente 0x00000..0x1ffff >> shift 1 =
   0..0xffff  (cps1_v.cpp:2505 + 2440).
2. A camada 16x16 (SC2) DESTE palco HE O FUNDO PRINCIPAL: palmeiras, ceu,
   mar e areia somem quando ela he ligada sobre conteudo nosso.  Portant
   "mudar o painel para a camada de scroll" NAO e um overlay: exige
   reproduzir o mapa inteiro do palco na camada (copia de 4096 celulas na
   carga do palco + re-pintura das celulas do painel a cada quadro, porque
   o scroll da camada he o scroll do palco, nao (0,0)) e escolher uma base
   de paleta livre entre as 32 (attr&0x1f)+0x40, gravando suas 16 canetas
   por quadro.  Custo em CPU he baixo, custo em risco he alto (o palco
   deixa de ser o original se qualquer detalhe divergir) e o painel
   passaria a ter as cores da paleta do fundo.
3. O modelo de custo continua sendo o que a V51 mediu: a camada de objetos
   paga o COMPRIMENTO DA VARREDURA (hi=620 nada / 653 HUD / 879 HIT), entao
   para o HUD marcar 41 com o painel ligado o painel precisa acrescentar
   ZERO registros vivos.  Restam dois caminhos, ambos com provas pela metade:
   (a) marcador de fim de fila no array CERTO -- o payload deve escrever o
       terminador pela MESMA janela que o jogo usa (0x700000 = m_objram[banco
       atual], que he escrita-only para leitura), nao pela 0x708000, que he o
       outro banco; isso reduz o tempo absoluto da varredura mas NAO zera o
       delta de +33 registros do painel.
   (b) CANIBALIZAR registros existentes: regravar objetos decorativos do
       palco (dançarinas/publico, que no modo de treino sao ruido) como os
       glifos do painel, mantendo o hi inalterado.  Zero delta por construcao
       e o unico caminho que pode dar 41 com o painel ligado, mas precisa de
       uma pesquisa previa: dump da fila durante a luta para descobrir quais
       indices pertencem a decoracao e o que acontece com a ordem.
   Decisao: (b) e a linha a seguir, com (a) como redutor de custo global.

## Veredito ao vivo (V71, 06/12) -- a SC2 AINDA NAO esta provada

Teste decisivo rodado agora, sem escrever nada em 68k:
`tools/v53_shot.sh /tmp/chip_v49a.bin "roms_v55gfx;..." v71mos "hud 1,sc2mos,#8" 0 0`
O runner pintou as **4096 celulas** da camada 16x16 (sc2mos, code = idx linear) com
as linhas de paleta copiadas na base certa (0x914000, registrador 0x80410A reescrito
para forcar cps1_build_palette) e scroll2 zerado. **Resultado na foto: nada.** A
tela e identica ao stock. /tmp/v71mos.png.

Leitura honesta: isso nao prova que a camada e morta, prova que o caminho do Lua
nao ache a camada no momento em que ela vale. Duas causas vivas:
 (1) tempo -- o Lua escreve em frame_done (depois do blit) e/ou o proprio jogo
     reconstr6i a SC2 todo quadro; os docs ja mediram que o jogo mexe em celulas
     SC2 de idx >= 0xE00 (fora da tela) ao andar, entao existe um dono da camada.
 (2) endereco/prioridade -- o passo code->azulejo (1024 vs 512/2048) e o bit de
     grupo do attr ainda estao marcados como "nao provados" no proprio runner
     (linha ~560 do mame_v51_play.lua).

Consequencia para o plano: NAO vou escrever a pintura do painel em 68k sobre uma
camada ainda nao vista ao vivo. O passo que fecha a questao, e e barato: achar no
programa do jogo quem escreve em 0x904000 (procurar por #$9040 / movea.l absoluto
na ROM3/ROM4) -- se houver um reconstrutor por quadro, o nosso hook tem que entrar
DEPOIS dele, e a partir dai a pintura fica em 1 registro zero de fila. Se nao
houver dono nenhum, entao o problema e so o passo do code e o mosaico responde.

Nota de infraestrutura: o aviso /tmp/ssf2x.cmd_unknown.<cmd> dispara ate para
comandos validos (hud/sc2dig/sc2probe) porque a condicao do runner usa MAP (mapa de
input) em vez da lista de comandos; e ruido inofensivo, mas nao confiar na
presenca/ausencia desse arquivo como prova de que o comando rodou.
