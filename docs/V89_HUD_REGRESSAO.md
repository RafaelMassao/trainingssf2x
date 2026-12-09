# V89 — Regressão do painel do HUD (V87/V88) e reprodutibilidade do build

Data: 2026-12-09. Auto: sessão V89 (continuação da V88).

## 0. Resumo executivo

1. **O painel do HUD está CORROMPIDO nos chips `8F66E5ED` (V87) e `505B413A`
   (V88 entregue).** A nota do LEIA-ME_V88 que dizia "painel idêntico à foto
   aceita do V87" é **falsa** (a foto aceita é a do V83/V86). Está provado por
   foto no mesmo roteiro, mesmo harness, mesma sessão: `/tmp/v89s_CTL0.png`
   (controle V86 `255D11D3`, painel certo) contra `/tmp/v89s_V880.png`
   (V88 `505B413A`, painel quebrado). Ver §2.
2. Portanto o ganho medido do V88 (`41/41/42/42`) **não vale como entrega**:
   as fases `1000` e `1100` dependem do caminho "por cópia" do V87, que é o
   caminho quebrado.
3. Chip seguro = **V86 `255D11D3`** (painel correto, `41/44/42/46`), e é ele
   que o fonte reproduz byte a byte hoje (§1).
4. **TAREFA A (reprodutibilidade): a árvore é determinística, mas não gera
   `505B413A`.** Ver §1.

## 1. TAREFA A — por que o fonte não re-gera o chip entregue

Medido nesta sessão (`bash tools/v88_build.sh <modo> <saida>`):

| comando | CRC obtido | esperado | status |
|---|---|---|---|
| `tools/v88_build.sh gate  /tmp/v89/g.bin` | `D5AF5DF5` | `D5AF5DF5` | OK (gate de integridade) |
| `tools/v88_build.sh v86   /tmp/v89/v89_ctl_v86.bin` | `255D11D3` | `255D11D3` | OK (controle reproduzido) |
| `tools/v88_build.sh combo /tmp/v89/repro_combo.bin` | `ED093EC5` | `ED093EC5` | OK (repetível, 2ª vez) |
| chip entregue V88 | `505B413A` | — | **não reproduzível pela árvore atual** |

Causa exata (história de arquivo, não mistério de build):

* O V88 entregue foi montado com a **chave crua v1** (`GH_V88_KEY=1`,
  `GH_V86_HDR=52`) às 02:53 (`/tmp/v88/key1.bin`, CRC `505B413A`).
* Às 03:04 o patcher `tools/v88_routine.py` rodou e **substituiu no fonte** as
  rotinas `.v88_ck`/`.v88_fill`/`.v88_bake` pela variante v2 "ponteiro
  primeiro" (`GH_V86_HDR=68`), que builda `87BD58C6` e **não liga o cache em
  runtime** (MED 41/41/46/47, `GH_V86_STAT` zerado).
* O patcher é destrutivo: o texto da v1 foi apagado do fonte e **não foi
  commitado** — os blobs `tools/v37_boxes.inc` dos commits `e793e20`,
  `c18a528` e `de2d915` são todos o mesmo arquivo pós-patcher (145.073 B).
  Não existe backup `.orig` da v1 em disco (o único `/tmp/v86_boxes.orig.inc`
  é anterior à V88: HDR 48, zero `.v88_ck`).
* Consequência: com a árvore de hoje **nenhum** jogo de knobs produz
  `505B413A`. A regra "o fonte do repo deve gerar a ROM entregue" está
  violada para o V88.

Recuperação já feita nesta sessão:

* O **código de máquina da v1 foi extraído do binário entregue**. Mapeamento
  conferido: a ROM10 cobre CPU `0x380000..0x3FFFFF`; offset de arquivo =
  endereço − `0x380000`, com os **pares de bytes trocados** (`word_swap` do
  builder). Desassemblagem com `m68k-linux-gnu-objdump -D -b binary -m m68k`:
  `.v88_ck` em `0x3857B8`, `.v88_fill` (monta KBUF e confere campo a campo) em
  `0x3858C4`, `.v88_bake` (grava a chave no bloco) em `0x3859E8`, terminando
  com `rts` em `0x385ACA`. Lista completa, byte a byte comentado, em
  `docs/evidence/V89/chave_v1_desassemblada.txt`.
* Com essa lista o fonte da v1 pode ser reconstituído e o default do repo
  volta a gerar `505B413A` — pendência §5.

Decisão: como **correção manda no custo**, o chip de entrega da V89 usa o
caminho do painel certo (V83/V86, `GH_V87_HUD=0`); a chave v1 reconstituída
entra como caminho das caixas, sem o V87.

## 2. A regressão do painel (evidência)

Fotos novas, mesmo roteiro (HUD ligado, caixas desligadas):

* controle V86 `255D11D3` → `/tmp/v89s_CTL0.png`: três linhas de rótulo
  legíveis e alinhadas — `G STRAIGHT 2 STRAIGHT 2` / `G UPPER 2 UPPER DASH 2`
  / `HEADBUTT 0 SUPER 2 0/50 0`, com as bolinhas e os números de carga.
* V88 `505B413A` → `/tmp/v89s_V880.png`: rótulos truncados e entrelaçados
  entre linhas e entre colunas (`G STRAI | 2EUTTSTR | 1i`,
  `G G.UFP | 2AIGHTUF | 1i`, `ER HEAD | 1jFER D S | 1i`), número de carga
  virado lixo e a bolinha substituída por glifos de texto.

Leitura da assinatura do defeito:

* Os glifos visíveis são **os mesmos do painel** (letras das etiquetas), só
  que em posições trocadas ⇒ não é gráfica corrompida: são **registros com
  x / y / code trocados entre si** na montagem do bloco.
* `G G.UPPER` (dois `G` colados) e fragmentos de duas linhas na mesma linha
  visual ⇒ os *strips* de rótulo (registro de 128×32 px = duas linhas de
  texto cada) estão emitidos com **y de outra linha** e/ou com **nx/ny
  errados**, o que também explica o "pedaço de personagem dentro do painel"
  já relatado no DJ: nx/ny errados fazem o registro consumir azulejos vizinhos
  da folha.

Código envolvido: `tools/v87_hud_zero.inc` (`gh_v87_blab` → `.gh_v87_baked`
para Boxer, `gh_v87_bnum`, `gh_v87_btst`, cópia em `.gh_v87_copia`) e o
PATCH 87 do `tools/build_training_avalaunch_v11_catalog.py` (entrada
`.gh_v87_gate`, sonda `GH_V87_ABL`).

Hipóteses (depois de ler o PATCH 87):

1. ~~Emissão dupla pelo corpo nativo~~ — **descartada pela leitura**: com
   `GH_V87_HUD=1` o PATCH 87 insere `bra.w .gh_v87_gate` na entrada
   `.v49_panel_ini:` e `.gh_v87_gate` termina em `rts`, então o laço nativo de
   rótulos (o mesmo que `GH_V87_ABL=8` pula) nunca executa. O bit 8 da sonda
   só tem efeito com `GH_V87_HUD=0`.
2. **Ordem/tamanho das seções do bloco**: a cópia vai na ordem
   `gh_v87_stat` (16) + `GH_V87_LAB0` (16) + `GH_V87_R2` (32) + `GH_V87_R3`
   (28) = 92 registros, mas os construtores escrevem cada seção num lugar e
   zeram no outro (`.gh_v87_baked` escreve 6 registros em LAB0 e zera o resto
   de LAB0 **e todo R2**; `gh_v87_bnum` escreve em R3). Qualquer desacordo
   entre o que o construtor acha que é o slot *i* e o slot *i* onde a cópia
   pinta produz exatamente entrelaçamento de colunas.
3. **`or.w %d3,%d1` com a linha da fonte**: o corpo nativo usa `%a4` (ponteiro
   vivo de 32 bits) e o bloco usa `movea.w FONT_DRAW_WORD,%a6` (extensão de
   sinal de 16 bits). O `or.w` só toca a palavra baixa, então os dois coincidem
   **se** FONT_DRAW_WORD for a mesma linha; é a segunda coisa a conferir.
4. **R2 (32 registros de rótulo 2..5) é janela que o censo declarou livre em
   RAM, mas os *slots da fila* correspondentes podem não ser do painel**: se
   `0xFF7B00` está certo como RAM mas a faixa da fila onde esses 32 registros
   caem pertence a outro emissor (jogo/HUD nativo), o painel é escrito por cima.

Prova estrutural em coleta: despejo da fila de objetos (`qdump` do
`reversal_impl/mame_v51_play.lua`, bancos `0x700000`/`0x708000`) nos dois
chips no mesmo roteiro, comparando (x, y, code, attr) dos registros da faixa
do painel. É determinístico e imune ao ruído de fundo que inviabilizou a
comparação por foto (§3).

## 3. Gate de painel — o que ficou provado sobre medidas por foto

Gate por máscara de "pixels brancos do texto" na faixa do painel
(x 78..672; bandas y 133..157 / 158..184 / 185..212; colunas de 21 px),
nº de colunas divergentes:

| par | divergentes | leitura |
|---|---|---|
| CTL0 vs V880 (mesmo roteiro, bom vs quebrado) | **9** | sinal real |
| CTLC vs V88C (mesmo roteiro, com carga) | **16** | sinal real |
| CTL0 vs CTLC (mesmo chip, estados de carga diferentes) | 62 | ruído esperado |
| OLD83 (V83, sessão antiga) vs CTL0 (V86, sessão nova) | 22 | **ruído > sinal** |

Conclusão: a foto sozinha **não serve de oráculo** — o painel é translúcido e
o fundo do palco entra na faixa medida, mudando entre sessões. O gate oficial
da V89 (`tools/v89_hud_check.sh`) é **estrutural** (fila de objetos), guardando
a foto só para conferência humana.

## 4. Estado dos knobs

* `GH_V87_HUD`, `GH_V87_CHAR`, `GH_V87_TAIL`, `GH_V87_ABL` — knobs de
  **montagem** (variáveis de ambiente do
  `tools/build_training_avalaunch_v11_catalog.py`).
* `GH_V87_ABL` (bits; cada pulo custa 2 NOPs) envolve laços do caminho do HUD:
  1 = `training_prepare_font_v7`, 2 = underlay/fundo, 4 = ?, 8 = laço nativo de
  rótulos, 16 = ?, 32/64/128/256 = caixa/cauda/banner. Só tem efeito com
  `GH_V87_HUD=0` no que diz respeito ao corpo nativo.
* `GH_V86_CACHE` (sed em `tools/v37_boxes.inc`, default 0), `GH_V88_KEY`
  (default 0), `GH_V88_DIAG`, `GH_V88_SPIN`.
* Default do fonte intacto: `bash tools/v88_build.sh gate` = `D5AF5DF5` ✓.

## 5. Próximo passo escrito (ordem)

1. Rodar o gate estrutural nos dois chips e apontar a discrepância exata
   (qual faixa de slots e qual campo: x / y / code / attr).
2. Consertar o construtor do bloco (ou a ordem da cópia) e reconferir com o
   gate + foto.
3. Se o painel por cópia não ficar correto **e** barato, entregar V89 com
   `GH_V87_HUD=0` (painel V83/V86) e atacar o custo só pelas caixas, com a
   chave v1 reconstituída.
4. Deixar `bash tools/v88_build.sh <saida>` (um argumento, sem knob) gerar o
   chip da entrega (convenção de argumento novo; `combo` continua com dois).
