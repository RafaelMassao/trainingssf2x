# V34 — menu do treino (segurar START): sem rodapé, fundo por aba, texto com respiro, moldura preta de 1 px

Build entregue: **ROM10 = 84C95661** (524288 B, payload **18708 B**, apêndice V11 = 8620 B),
**ROM3 = CBD630E9 (inalterada ✓)**, **ROM4 = F7CD4133 (original ✓)**, hook 0x782A0 → 0x382794 intacto.
Regrava-se **somente a EPROM 10** (soquete 10).

## Pedido (28/11)
1. "pode tirar parte do B1 e B2 (onde marquei com um retangulo vermelho)"
2. "diminuir um pouco o tamanho do back ground preto e transparente ficou sobrando demais em baixo"
3. "Abaixe também um pouco mais o texto esta muito encostado na parte de cima o legal era ter uma
   sobrea extra muito parecido como fizemos no HUD pro texto ter uma área de respiro"
4. "colocar como se fosse uma moldura igual esse da última alteração com 1px ou talvez 2px em volta
   de todo o menu conform ao quadro vermelho que marquei, porém na cor preto mesmo"
   (+ "não precisa ficar precisamente nas marcações, são aproximadas")

## A lição dura desta rodada (REGRA NOVA, gravada)
A primeira tentativa da V34 (**ROM10 = 55FD8084**) foi **reprovada**: "o menu ficou horrível cheio de
parte preta". Causa medida, não chute:

* **Na CPS-2 o campo nx/ny do atributo NÃO repete o mesmo azulejo. Um bloco (nx+1)×(ny+1) consome
  azulejos CONSECUTIVOS da folha**: base, base+1, ... A trave do topo com attr `0x0F09` (nx=15) a
  partir de `0xF273` pintou os 16 px bons e depois o lixo dos vizinhos: `0xF274` = tarugo de 2×4 px
  nas colunas 14–15, `0xF275` = 2×4 px nas colunas 0–1, `0xF276`/`0xF277` = outros desenhos. As
  laterais com ny=4 a partir de `0xF2A8` pintaram `0xF2A9`, `0xF2AA` (faixa de 16×2 px!), `0xF2AB`
  (2 colunas) e `0xF2AC` = traços quebrados + bolinhas pretas.
* Varredura dos 131072 azulejos (`v6_gfx_analysis/cps2_tiles.npy`): existe **exatamente UM** azulejo
  que é 1 linha cheia de caneta 0 (`0xF273`) e **não existe nenhum par consecutivo idêntico** dele;
  para 1 coluna cheia há `0x809E`, `0xE94F`, `0xF2A8`, `0x132FF` — também sem par consecutivo. Logo
  **não há como fazer hairline com bloco**.
* O par `0xF270`/`0xF271` (xadriz com nx=1) só funciona porque os dois azulejos são de fato a mesma
  malha deslocada de 16 px — coincidence do desenho, não regra da hardware.
* **REGRA**: traço fino sempre **tile por tile**, attr **`0x0009`** (16×16 sem bloco), um registro por
  segmento de 16 px. Foi assim que a divisa da V33 deu 48/48 px em 41/41 fotos e é assim que a
  moldura da V34 ficou correta.

## Geometria final do menu
Convenções: screen x = obj x − 64, screen y = obj y − 16; azulejo de objeto pinta seus 16 px a partir
de (obj − 16).

| aba | fileiras N | caixa (screen y) | moldura |
|---|---|---|---|
| TREINO (4 linhas) | 5 | 48..127 | topo 47, base 128 |
| DUMMY (3 linhas) | 4 | 48..111 | topo 47, base 112 |
| BOXER (1 linha) | 3 | 48..95 | topo 47, base 96 |
| captura de manche | 3 | 48..95 | topo 47, base 96 |

* largura sempre 9 colunas de 32 px → screen x 48..335; moldura 1 px **por fora**: x 47 e x 336.
* fundo: tile `0xF270` (par com `0xF271`) com attr `0x0109` = blocos 32×16 (passo de y 16), antes era
  `0x1109` (32×32) e a caixa ia até y 143 em qualquer aba = "sobrando demais embaixo".
* moldura: `0xF273` (1 linha cheia, caneta 0) no topo/rodapé, 18 registros de 16 px cada linha, com
  obj y 0x30 (topo) e obj y 49+16·N (rodapé); `0xF2A8` (1 coluna cheia) nas laterais, N registros cada,
  obj x 0x006F e 0x0190, obj y 0x40+16·k. Todos com attr `0x0009`.
* cor: caneta 0 da linha de paleta **0x09 = #111111**, a mesma do quadriculado e da divisa da V33 —
  **nenhuma escrita de paleta**.
* texto: cabeçalho TRAINING/`/DUMMY`/BOXER desceu de obj y 0x0040 → **0x0046** (screen y 48 → 54) e o
  cursor das abas idem (`#0x40` → `#0x46`). Linhas de itens mantidas em 72/84/96/108.
* rodapé "B1 OK B2 VOLTA": o `bsr.w draw_text` do bloco (obj y 0x0090 = screen 128) virou **dois nop**
  (4 bytes, tamanho idêntico).

## Patch 33 (builder), tudo de tamanho neutro
1. `jsr draw_menu_shadow_v9s:l` → `jsr gh_v34_menu_bg_v34:l` (6 bytes = 6 bytes).
2. 3× âncora `move.w #0x0078/#0x00d8/#0x0130,%d0` + `move.w #0x0040,%d1` → `#0x0046,%d1`.
3. cursor `move.w #0x40,%d1` + `moveq #62,%d2` → `#0x46,%d1`.
4. rodapé: `... lea MENU_BUF,%a0 / bsr.w draw_text` → `... / nop / nop`.
Cada âncora com `assert count == 1`. A rotina nova fica no apêndice (`tools/v21_hud_stun.inc`,
`gh_v34_menu_bg_v34`), depois do hook — nenhum byte antes de 0x382794 mudou.

Custo por quadro (por banco): fundo 9N + topo 18 + rodapé 18 + laterais 2N = **11N+36** → TREINO 91,
DUMMY 80, BOXER/captura 69 (antes 27). A fila do overlay termina no **record 247 / 231 / 204** (teto
800 = OBJ_END do patch V20) e a sonda confirma "depois da fila: limpo" (nenhum lixo, terminador
nativo intacto).

## Validação (sonda 104 `mame_v34_menu_d.lua`, qa/v34/v34d.log + 31 fotos)
* **attr-err = 0** em todos os registros de `0xF273`/`0xF2A8` (nenhum bloco sobrando).
* contagens por aba exatamente as previstas: TREINO `tF270=45 tF273=36 tF2A8=10`; DUMMY `36/36/8`;
  BOXER e captura `27/36/6` — **idênticas nos dois bancos** (0x709xxx e 0x70Bxxx).
* pixels em 30 quadros consecutivos da aba TREINO: **todos iguais** → topo **288/288**, rodapé
  **288/288**, laterais **80/80**, `#111111` fora da moldura **= 0**, linha y=48 continua **144/288**
  (xadrez 50% vazado, não virou tarja). DUMMY 64/64, BOXER e captura 48/48 nas laterais ✓.
* texto: primeira linha clara em **screen y 54** (cabeçalho); nenhuma linha de glifo em obj y 0x90
  (rodapé morto); **zero** pixels `#111111` na faixa y 130..146 (a sobra do fundo acabou).
* sem regressão: com o menu fechado e **depois de fechar** pelo START, a divisa da V33 continua com os
  3 registros em obj x 0x013E e a **coluna 254 mede 48/48 px** `#111111` nos 12 quadros.
* semântica do START conferida na sonda: segurar ≥31 quadros e soltar **abre**; segurar ≥10 e soltar
  **fecha** (código nativo `poll_training_menu_v8`, COIN_TICKS).
* soak de golpes `mame_v26_soak82.lua`: **bad = 0**, 0 resets, medidor até 18, janela máx 103
  (`qa/v34/p82_v34_soak.log`).
* prova estática: **V8_RENDERED_PIXEL_PROOF_PASS** (`hud60=1 menu60=1 white=1 black_outline=1
  green_selection=1 grey_dither=1`).
* builder determinístico: rodar de novo dá 84C95661 ✓.

## Evidências
`qa/v34/v34d-treino.png`, `v34d-dummy.png`, `v34d-boxer.png`, `v34d-captura.png`, `v34d-fechado2.png`,
`zoom-treino-v34b.png`, `zoom-dummy-v34b.png`, `zoom-boxer-v34b.png`,
`EVIDENCIA_V34_MENU_TREINO.png`, `EVIDENCIA_V34_MENU_DUMMY.png`, `EVIDENCIA_V34_MENU_BOXER.png`,
`EVIDENCIA_V34_HUD_APOS_FECHAR.png`. As fotos `v34-*` / `zoom-*-v34.png` são da tentativa reprovada
(55FD8084) e ficam só como registro do erro.

## Instalação no kit
Trocar apenas `ssf2xjdi_training.10` dentro de `roms\ssf2xjr1d.zip` (ou usar o `romset\ssf2xjr1d.zip`
pronto que vai junto). Na placa, regravar **só a EPROM do soquete 10**.

## Backlog anotado (não implementado sem pedido)
* Se ele quiser **2 px**: não existe par consecutivo de hairline, então seria 2 linhas de registros
  (mais 36+2N no pior caso) — ou aceitar o traço duplo com `0xF2A1`/`0xF2A7` (2 e 3 colunas) que têm
  lixo junto. Fica para depois.
* Painel sólido sem emendas; mais variedades de reversão por personagem; itens restantes do script POF.
