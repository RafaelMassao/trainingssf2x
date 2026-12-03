# V32 — divisa em PRETO com as peças marcadas (linhas F1E0 e F1F0)

## Pedido (verbatim, 27/11/2026)

1. *"está quase tudo certo, porém a parte azul eu não gostei de verdade, eu queria que
   você usasse os objetos da linha F1E0 F1F0 colunas 0,1,2,3 da base de objetos a parte
   azul de divisoria troque por isso não sei em qual parte vai encaixar e não precisa
   ficar exatamente nessa posição pode ser aproximado mas tem que dar a sensação que
   houve um corte divisor"* (anexos: folha do navegador de tiles F1B0..F220 com
   retângulo marcado em F1E0/F1F0 colunas 0..3, e print do MAME com a banda azul da V31).
2. *"a cor é preto msm né precisa mudar a cor pq dai fica camuflado você vai trocar as
   peças ali continua um vazado em preto e transparente e com uma linha sólida cmo
   divisórias"*
3. *"não meu, pense os itens que passei são idênticos ao padrão que já usamos a diferença
   é que ele está com uma linha que seria uma divisória perfeita, nesse caso só trocar os
   itens naquela posição talvez ajustar algumas posições isso não é crucial"*
4. *"a cor é pretaaaaa"* / *"vai combinar com o restante do padrão que já tem no HUD"*

Leitura adotada: tirar a régua azul da V31 e usar **as peças que ele marcou**, na **cor
preta** que já existe no painel, na posição aproximada da divisa antiga.

## Diagnóstico medido (atlas `v6_gfx_analysis/cps2_tiles.npy`)

| peça | canetas | forma |
|---|---|---|
| 0xF1E0 | 11, 12 | linhas 0..8 cheias em pen 12; linhas 9..13 em xadrez 12/11; linhas 14..15 cheias em pen 11. **Nenhum pixel de caneta 15** |
| 0xF1F0 | 10, 11 | mesmo desenho uma oitava abaixo (cheia em 11, xadrez 11/10, cheia em 10) |
| 0xF1E1 | 7, 8 | só a coluna 15, linhas 0..2 (3 px) |
| 0xF1E2 / 0xF1E3 | 7/8 e 6/7 | blocos cheios com canto/diagonal em dither |
| 0xF1F1 | — | vazia |
| 0xF1F2 / 0xF1F3 | 0..6 | cunhas diagonais |

Conclusões:

* as peças marcadas são **opacas** (sem caneta 15). Na linha 09 — medida no `qa/v30/pc2.log`
  como `#111111` nas 16 canetas — elas viram a **mesma cor do xadrez do painel**, mas
  **sem deixar o palco aparecer**. É exatamente isso que produz o "corte": contraste por
  opacidade, não por matiz. Confirmado em foto: banda 768/768 px `#111111` contra
  333/768 (esquerda) e 366/768 (direita) no quadriculado vizinho.
* A alternativa testada antes (0xF1AE sólido 4 px + 0xF1A7 tracejado 2 px na linha viva do
  texto, ou seja branco) foi descartada pelo pedido explícito de preto.
* Azul reprovado: linha 0x0C (`#F6CF/#F8DF/#FCFF`) → nenhuma paleta clara entra de novo.

## Implementação

`tools/v21_hud_stun.inc`:

```asm
        .equ V32_DIV_X,     0x0138       /* screen 248..263 */
        .equ V32_DIV_Y,     0x0038       /* screen y 40 (3 tiles de 16 px = 40..87) */
        .equ V32_DIV_T0,    0xf1e0       /* peça marcada: linha F1E0, coluna 0 */
        .equ V32_DIV_T1,    0xf1f0       /* peça marcada: linha F1F0, coluna 0 */
        .equ V32_DIV_ATTR,  0x0009       /* 16x16, linha 09 = preto do painel */
```

Emissão dentro de `gh_v21_bars_v21`, **no fim da fila** (regra da V31: na CPS-2 o registro
mais novo é desenhado por cima; se saísse em `gh_v28_painel`, antes do underlay, o
quadriculado do topo cobriria metade), 3 registros — mesmo custo da V31:

```asm
        movea.w #V32_DIV_ATTR,%a4
        move.l  #V32_DIV_X,%d0
        move.w  #V32_DIV_Y,%d1
        move.l  #V32_DIV_T0,%d2         /* F1E0 no topo */
        jsr     .gh_v21_solid
        addi.w  #16,%d1
        move.l  #V32_DIV_T1,%d2         /* F1F0 no meio e embaixo */
        jsr     .gh_v21_solid
        addi.w  #16,%d1
        jsr     .gh_v21_solid
```

Zero escrita de paleta (o jogo regrava as 32 linhas de objeto depois do hook), zero toque
na base fixa do patch 24 (`0x007093C8`) e nada de bytes antes de `0x382794`.

## Validação (MAME 0.264, sonda 101c `reversal_impl/mame_v32_divisa.lua`)

* varredura da RAM de objetos: **6 cópias** — `7096D8/7096E0/7096E8` e
  `70B6D8/70B6E0/70B6E8`, todas `xE138`, `y0038/0048/0058`, `a0009` → os dois bancos
  (distância real 0x2000). 0 cópias acima de 0x710000.
* **41/41 fotos** (12 ociosas, 12 com efeito, 12 com hit, 7 com medidor alto) com
  **768/768 px** `#111111` na banda 248..263 × 40..87 → sem flicker em nenhum quadro.
* etiquetas continuaram decodificadas da RAM em todo quadro:
  `y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH] y58[HEADBUTT~SUPER~/]`.
* soak `mame_v26_soak82.lua` → `qa/v32/p82_v32.log`: `P82 FIM: hits sombra=0 max
  medidor=15 max janela=103 bad=0` (0 resets).
* estática `tools/check_avalaunch_v8_pixels.py` → `V8_RENDERED_PIXEL_PROOF_PASS`.
* build determinístico: rodar o builder duas vezes dá o mesmo CRC.

## Resultado final

* **ROM10 = CRC32 `12166FBF`** (524288 B, payload 18526 B, apêndice V11 8438 B).
* **ROM3 = `CBD630E9` (inalterada)** e **ROM4 = `F7CD4133` (original)** → na placa
  regrava-se **somente a EPROM 10** (soquete 10, board 93646B-6).
* V31 = `E4BD95FC` (divisa azul, reprovada); V30 = `10047818`.
* Evidências: `qa/v32/zoom-painel-v32.png`, `qa/v32/EVIDENCIA_V32_ANTES_DEPOIS.png`
  (esq. V31 azul / dir. V32 preta), `qa/v32/EVIDENCIA_V32_TELA_CHEIA.png`.
* Builder rotulado `version='V32_DIVISA_PRETA_F1E0_F1F0'`; LEIA_ME com bloco V32 no topo
  e mapa de CRCs atualizado; diário do projeto em `V20_NOTAS.md`, Bloco 33.
