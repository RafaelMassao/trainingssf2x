# V33 — divisa = linha fina de 1 pixel (preta, discreta)

## Pedido (verbatim, 28/11)

* *"meu querido não foi essa faixa preta enorme não foi só uma linha fina qual a
   dificuldade de por esse peça em anexo ali? me explique pq colocou um tarugo preto
   inteiro, pra mim você inseriu o errado o f200 sei la ficou um tarugo preto quero algo
   muito discreto de verdade"* (anexo: recorte do navegador de tiles mostrando a linha
  vertical finíssima ao lado do vazado).
* *"eu dei exatamente a linha e a coluna e você alucinou demais"*

## Por que a V32 virou tarugo (medição, não opinião)

1. O recorte dele bate **pixel a pixel** com a folha que ele mandou antes (template
   match exato em `x=95, y=340` da folha 964×713, escala 1:1). Perfil de escuridão por
   coluna do recorte: `106..260 = 0,49~0,51` (xadrez = vazado) e `261..265 = 0,86`
   (coluna sólida de **1 px de azulejo**, já que o navegador desenha 5 px de tela por px
   de azulejo). Ou seja: a linha que ele quer tem 1 px de largura real.
2. No atlas (`v6_gfx_analysis/cps2_tiles.npy`), os tiles da linha **F1E0** e da linha
   **F1F0** coluna 0 têm perfil de colunas `16/16` em **todas** as 16 colunas — são
   blocos cheios, sem um pixel de caneta 15. Tile de objeto na CPS-2 não recorta:
   3 tiles empilhados = 16×48 px de preto. Foi isso que apareceu como tarugo.
   A "linha" visível na folha dele está no **vizinho** (a borda direita da célula), não
   dentro do F1E0/F1F0 — esse foi o erro de leitura da V32.

## A peça certa

Varredura da folha de UI (`0xF000..0xF300`) atrás de tiles pintados **somente** em
colunas cheias, sem nenhum pixel fora delas:

| tile | colunas cheias | caneta |
|---|---|---|
| **0xF2A8** | **1** (coluna 0) | 0 |
| 0xF2AB / 0xF1A3 / 0xF183 / 0xF193 / 0xF25E | 2 | 0 ou 10 |
| 0xF2A1 / 0xF2AA | 2 (colunas 14-15) | 0 |
| 0xF2A7 | 3 | 0 |

Escolhido **0xF2A8** (traço mais fino que existe no jogo), com attr `0x0009`:
a **caneta 0** é a mesma do quadriculado do painel (`0xF270`) na mesma linha de paleta
(`#111111`, medida no `qa/v30/pc2.log`) → nenhuma cor nova, nenhuma escrita de paleta.

## Implementação (`tools/v21_hud_stun.inc`)

```asm
        .equ V33_DIV_X,     0x013e       /* screen x 254 (1 px de traco) */
        .equ V33_DIV_Y,     0x0038       /* screen y 40 (3 tiles de 16 px = 40..87) */
        .equ V33_DIV_TILE,  0xf2a8       /* hairline: 1 coluna cheia, caneta 0 */
        .equ V33_DIV_ATTR,  0x0009       /* 16x16, linha 09 = preto do painel */
...
        movea.w #V33_DIV_ATTR,%a4
        move.l  #V33_DIV_X,%d0
        move.w  #V33_DIV_Y,%d1
        move.l  #V33_DIV_TILE,%d2
        moveq   #2,%d5
.gh_v33_divisa:
        jsr     .gh_v21_solid
        addi.w  #16,%d1
        dbra    %d5,.gh_v33_divisa
```

Continua sendo 3 registros, emitidos **no fim da fila** de `gh_v21_bars_v21` (na CPS-2 o
registro mais novo é desenhado por cima). Payload voltou a 18514 B (mesmo tamanho da V31).

## Validação (MAME 0.264, sonda 101d `mame_v33_divisa.lua`)

* varredura: **6 cópias** — `0x7096D8/0x7096E0/0x7096E8` + `0x70B6D8/0x70B6E0/0x70B6E8`,
  `xE13E`, `y0038/0048/0058`, `a0009` → os dois bancos (flicker impossível);
* **coluna 254 = 48/48 px `#111111`** nas **41/41 fotos** (12 ociosas, 12 com efeito,
  12 com hit, 7 com medidor alto); colunas **252/253/255/256 = 24/48** → o vazado do
  painel continua intacto ao lado da linha (exatamente o "vazado + linha sólida");
* etiquetas inalteradas: `y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH]
  y58[HEADBUTT~SUPER~/]`;
* soak `qa/v33/p82_v33.log`: `hits sombra=0 max medidor=18 max janela=103 bad=0`, 0 resets;
* `V8_RENDERED_PIXEL_PROOF_PASS`; build determinístico (CRC igual rodando duas vezes).

## Resultado

* **ROM10 = CRC32 `43089ED0`** (524288 B, payload 18514 B) — **só a EPROM 10 regrava**.
* **ROM3 `CBD630E9`** (inalterada), **ROM4 `F7CD4133`** (original).
* Mapinha de CRCs: `43089ED0` V33 · `12166FBF` V32 (tarugo) · `E4BD95FC` V31 (azul) ·
  `10047818` V30.
* Evidências: `qa/v33/EVIDENCIA_V33_TRES_VERSOES.png`, `qa/v33/EVIDENCIA_V33_HAIRLINE.png`,
  `qa/v33/zoom-painel-v33.png`, `qa/v33/EVIDENCIA_V33_TELA_CHEIA.png`.
* Backlog dele (não implementado): mais variedades de reversão por personagem, painel
  sólido sem emendas, itens restantes do script POF.
