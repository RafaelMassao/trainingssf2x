# V44 — flicker do MENU DE TREINO (pedido do Massao em 03/12 03h50:
# "quem ainda flicka é o menu de treino (Aquele do Start), tem como ajustar parecido
#  co HUD para não acontecer isso?")

## Ferramentas novas desta rodada (salvas, reutilizáveis)

- `reversal_impl/mame_v44_mflick.lua` — abre o menu de verdade (segura `1 Player Start`
  60 quadros e solta: a regra do wrapper é ">30 ticks preso e solta = abre"), fotografa
  `V38_NSHOT` (padrão 140) quadros com o menu aberto. Envs: `V37_CHIP`, `V38_TAG`,
  `V38_CAM`, `V38_HUD`, `V38_TAB`, `V38_NSHOT`.
- `reversal_impl/mame_v44_mcombat.lua` — idem com **luta de verdade** (P1 Button 3 = strong
  punch, P2 Button 3/6, P1 Up) e `HIT_ON` pedido. Cuidado medido: o `P1 Up` dentro do menu
  troca de aba (foi o que mudou a série mc_v42 para MISC).
- `tools/v44_mflick.py` — medidor de região (faixa default y44..132 x44..340) por mediana.
  **Limitação descoberta:** dentro da caixa do menu o fundo é xadrez 50% transparente, então
  o palco aparece através dele; com o palco rolando a métrica ingênua dá 140/140 falsa.
- `tools/v44_sig.py` — assinatura por pixel: `d1` = fração de transições i→i+1 que mudam,
  `d2` = i→i+2. Flicker puro = `d1>0.85 e d2<0.15`. Correto para não contar o palco.
- `tools/v44_menu_ok.py` — **régua própria do menu** (não depende do palco): conta pixels
  escuros das linhas da moldura (topo y47, rodape y=48+16N, laterais x47/x336) e pixels claros
  do cabeçalho/linhas de itens, por quadro. É o medidor que passou a decidir.

## Medidas na ROM ENTREGUE (V42, chip /tmp/chip_v42.bin, CRC 51D96FAA)

Cenário 1 — `mf_v42` (lutadores ociosos, menu aba TREINO, 140 quadros):
- moldura topo: 437 px escuros na maioria dos quadros, **9 px** em 8 quadros
  (índices 1, 14, 23, 32, 54, 76, 122, 131; deltas 13, 9, 9, 22, 22, 46, 9 → **irregular**,
  não é período 2).
- laterais caem junto (123→68 e 124→86) e o cabeçalho claro sobe de 549→857 nesses quadros.
- `v44_sig` dá 0 px de flicker puro ⇒ o evento é **esporádico** (1 em cada ~17 quadros),
  não alternância banco-a-banco.

Cenário 2 — `mc_v42` (lutando, aba terminou em MISC por causa do P1 Up):
- topo ausente em 8/140 quadros (mesmo fenômeno);
- **rodapé ausente em 96/140 quadros** (valor ~28 contra 442/456 nos bons) ⇒ severo;
- `PREV` **alterna 121 ↔ 138** registros (diferença de 17) e `PLOW=0` (HITBOX acabou
  desligada: o menu reinicializa o flag que o cinto tinha posto em 1 — ou seja, para testar
  HITBOX+menu é preciso reafirmar o flag todo quadro ou ligar pelo próprio menu).
  17 registros ≈ exatamente os 18 segmentos (`V34_FR_SEG 17` ⇒ 18 escritas) de uma linha da
  moldura ⇒ **a linha do rodapé é a que se perde**.

## Interpretação atual (a ser confirmada pelas sondas)

Duas causas possíveis, não excludentes:
1. **Corte pelo teto da fila**: `WREC2` tem `cmpa.l #OBJ_END,%a1 / bcc` — quando a fila já
   está longa (luta, efeitos, texto), os registros do fim do fundo do menu são descartados.
   Explica o rodapé sumindo 69% dos quadros em combate e o `PREV` 121 vs 138.
2. **Nem todo quadro passa pela rotina do fundo**: nos quadros ruins do cenário parado, o
   cabeçalho aparece ~7 px mais alto (layout antigo y=0x40 em vez de y=0x46) e a linha de
   cima some ⇒ sugere um caminho de desenho diferente/duplicado naquele quadro.
   Descartado por inspeção: `draw_menu_shadow_v9s` (linha 1704 do .s) **não tem chamador** —
   o único `jsr` foi redirecionado para `gh_v34_menu_bg_v34` (linha 790). Então a hipótese 2
   precisa de outra explicação (ex.: o menu nativo do jogo desenha o cabeçalho por conta
   própria em algum estado).

## Sondas instrumentadas (build de diagnóstico, NÃO entregar)

Chip `/tmp/chip_v44probe.bin` CRC32 **B16DADA0** (builder passou: hook continua 0x382794).
Inseridas em `tools/v21_hud_stun.inc` (backup limpo em `/tmp/v21_hud_v42.inc`; idem
`/tmp/v37_boxes_v42.inc`):
- `.equ GH_V44_MBCAL, 0x00ff7d10` / `.equ GH_V44_CLIP, 0x00ff7d11` (área livre medida);
- fim de `gh_v34_menu_bg_v34`: `move.b #0x5a,GH_V44_MBCAL` (prova que o fundo foi desenhado
  naquele quadro);
- dentro de `WREC2`: o ramo cortado agora faz `move.b #0xff,GH_V44_CLIP` (prova de registro
  perdido por teto). Custo do diagnóstico: 1 `bra.s` por registro (só na sonda).

Cinto que lê as sondas: `reversal_impl/mame_v44_mprobe.lua` (loga por quadro MBCAL/CLIP/PREV/
PLOW + presença do registro da linha de cima da moldura `0xe0300070`/`0xf2730009` na janela B).

## Geometria e constantes úteis (medidas/documentadas)

- Menu V34: caixa obj x 0x70..0x190 = screen x 48..335; obj y 0x40 + 16·i; N = 5 (TREINO),
  4 (DUMMY/MISC/captura 3); moldura topo screen y 47 (obj y 0x30, azulejo 0xF273, attr 0x0009,
  18 segmentos de 16 px a partir de obj x 0x70); rodapé screen y 48+16N; laterais screen x 47
  e x 336 com azulejo 0xF2A8 (1 coluna cheia); texto das abas em obj y 0x46 (screen 54).
- Registro da linha de cima (para procurar na fila): longos `0xe0300070` e `0xf2730009`.
- Janela 0x700000 **não tem handler de leitura** no MAME (sempre 0); usar 0x708000+ espelhos
  (0x709368 = OBJ_FIRST no banco B, `mirror(0x006000)`).
- Flags: HUD_ON 0xff7f06, MENU_OPEN 0xff7f07, HIT_ON 0xff7f37, PREV 0xff7f19 (byte),
  PLOW 0xff7fb8 (word). Estado de luta 0xff8008 = 0x000a.

## VEREDITO (03/12 04h40) — V44 entregue

Causa provada: os registros do fundo/moldura do menu saiam por `WREC2`, que escreve num banco
so, enquanto o jogo troca o banco exibido na IRQ. Varredura da sonda no banco espelhado
(0x709368) achou o primeiro registro do fundo (`0xe0700040 / 0xf2700109`) em **0 de 240**
quadros na V42 e em **133 de 140** na V44.

Concerto: macro `WREC2M` (`tools/v44_mirror.py` faz a ediçao de forma reprodutivel) nos 5
laços de `gh_v34_menu_bg_v34`, com `%a3 = %a1 + 0x8000` na entrada. +68 bytes de payload.

Medicao final (regua com N por quadro, `tools/v44_menu_ok2.py`):

| cenario | V42 | V44 |
|---|---|---|
| parado, aba TREINO | topo 8/140, rodape 8, laterais 8, cabecalho 8 | **0/140 em tudo** |
| P1/P2 batendo | topo 8/140, rodape 8/140 | **topo 0/140, rodape 0/140** |
| batendo + flag de caixas reafirmado | - | 1/140 (so o quadro da abertura) |

Regressao: MED 41/45/46/54 identico ao controle V42 na mesma sessao; painel flick 0/140;
stress 4000 VIVO (fora=0, maxstuck=0, timeovers=7); repro resets=0 PREV=113; caixas PLOW
82-88; dark SHA sempre ffff; ghost (mame_v21_ghost43) log identico ao da V42.

Artefatos de medicao descartados no caminho (nao sao bugs do hack):
1. `clip=PERDEU` em 140/140: meu marcador foi escrito no fall-through do rotulo do teto,
   entao disparava em todo registro. Corrigir se reusar `tools/v44_probe2.py`.
2. "rodape ausente em 96/140": a aba mudava durante o cinto (N=5 -> N=4) e a regua antiga
   usava N fixo. Os 80 vs 91 registros de `R1` sao exatamente isso.
3. `v44_mflick.py` com faixa grande media o palco atraves do xadrez 50%.

ROM da entrega: `delivery/v44_rom10_menu_espelhado/ssf2xjdi_training.10`
CRC32 **248E997A**, md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`.

## Prova visual e reprodutibilidade (03/12 04h48)

- Montagem lado a lado, mesmos indices de quadro:
  `reversal_impl/qa/v37/v44_menu_antes_depois.png`. V42 m001/m014: sem fundo quadriculado e
  sem moldura (a grade do palco e as laranjas aparecem por inteiro, sobram apenas as letras);
  V44 m001/m014: caixa completa, moldura de 1 px fechada.
- Reprodutibilidade provada: `bash tools/v40_build.sh 0 /tmp/chip_v44rev.bin 1 0 0 0` com os
  fontes sem sonda (`grep -c GH_V44` = 0 nos dois .inc) -> **0 bytes diferentes** do chip
  validado; ROM10 CRC32 **248E997A**, md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`. Log conferido
  com `grep -c "Error|Traceback"` = 0, porque o builder NAO aborta se o python falhar
  (roda em pipe com `| tail`) — armadilha desta sessao, ja registrada na PARTE 26.
- Entrega: `delivery/v44_rom10_menu_espelhado/ssf2xjdi_training.10` + `README.md` com a
  tabela antes/depois e a instrucao de slot 10 (ROM3/ROM4 inalteradas).
- GitHub: commit **1e58883** em `RafaelMassao/trainingssf2x` (branch main, 177 arquivos).
  `tools/make_repo_snapshot.sh` agora preserva o `.git` e le os manuais de `docs_publicas/`.
- Cenario "menu + caixas" (o que o Massao cobra como prioridade): abrir o menu zera
  `GH_V37_HIT_ON` (unico `clr.b` em `tools/v37_boxes.inc:415`), entao `PLOW` fica 0 enquanto
  o menu esta aberto — comportamento identico ao da V42, nao alterado. Para medir mesmo
  assim, o cinto aceita `V38_REASSERT=1` (`reversal_impl/mame_v44_mprobe.lua`): resultado
  1/140 quadro fora, e e exatamente o quadro em que o menu abre (tambem presente na V42).
