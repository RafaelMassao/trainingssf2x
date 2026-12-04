# V48 — Tabela comparativa de velocidade: STOCK × V44 × V47 (medido 03/12, 02h)

## 0. Por que não existe um "stock" medível aqui (e o piso honesto que usei)

Tentei montar o set original de verdade com `tools/v48_stock.py`: peguei a ROM3 entregue
(`CBD630E9`), removi os **dois** sítios de 6 bytes que o hack ocupa
(`0x782A0`→ orig `70001d400169`, `0x1BB4`→ orig `303900804020`) e conferi byte a byte contra a
imagem base do dump da placa → `F91AF3E6` (o `.py` agora usa esse CRC como referência).

**Resultado: esse set não sobe no MAME 0.264 — tela preta total** (sonda
`reversal_impl/qa/v48/dbg.log`: `estado=0000`, `@380000=0000`, brilho médio 0, uma cor só, do
quadro 20 ao 4200). Ou seja: **a ROM3 da sua placa (Avalaunch/Phoenix) já não é o código do
arcade**; ela difere do set oficial do MAME (que espera CRC `316de996`) em muito mais do que os
nossos 12 bytes. Sem o arquivo oficial não há como rodar "stock puro" aqui.

Piso usado, então: **V47 com HUD, HITBOX e MENU desligados** (fase `00`). Aí o que roda é o
jogo original + 2 `jmp` de 6 bytes + o motor parado. Todas as corridas abaixo foram feitas
**uma de cada vez** (sem dois MAME disputando núcleo), com o **mesmo roteiro de input**
(2 fichas, START, 2 Players Start, Boxer vs Boxer, 600 quadros por fase, 3 pulos por fase).

## 1. Custo por quadro (mediana por momento, 150 quadros)

| config | momento | µs/quadro | Δ vs piso | Δ% | registros/quadro | PREV | PLOW |
|---|---|---|---|---|---|---|---|
| V47 (assada) | nada | 3111 | +0 | 0,0% | 152 | 0 | 0 |
| V47 | só HUD | 3147 | +36 | **+1,2%** | 192 | 34 | 0 |
| V47 | só HITBOX | 3166 | +55 | **+1,8%** | 251 | 0 | 88 |
| V47 | HUD+HITBOX | 3149 | +38 | **+1,2%** | 275 | 34 | 88 |
| V47 | menu aberto | 3204 | +93 | **+3,0%** | 277 | 34 | 88 |
| V44 (antes de assar) | nada | 2931 | — | — | 152 | 0 | 0 |
| V44 | só HUD | 3031 | +100 | **+3,4%** | 270 | 113 | 0 |
| V44 | só HITBOX | 3055 | +124 | **+4,2%** | 311 | 0 | 148 |
| V44 | HUD+HITBOX | 3117 | +186 | **+6,3%** | 412 | 113 | 146 |
| V44 | menu aberto | 3116 | +185 | **+6,3%** | 415 | 113 | 142 |

(µs/quadro é tempo de CPU do host por quadro emulado — a máquina não é o 68k de 7 MHz, então o
número que importa é o **Δ dentro da mesma corrida**. O piso do V44 deu 2931 e o do V47 3111 por
deriva entre corridas, não por diferença real — por isso comparei Δ, não valor absoluto.)

**Leitura:** o peso do HUD+HITBOX no host caiu de **+6,3%** para **+1,2%** (5,3× menos). Registros
por quadro: 412 → 275 com tudo ligado.

## 2. O que você sente: duração do pulo do P1 em quadros emulados (MED)

| config | nada | só HUD | só HITBOX | HUD+HITBOX |
|---|---|---|---|---|
| **V47** | 40-41 | 44-45 | 45-47 | 51-55 |
| **V44** | 40-41 | 44 | 45-46 | 51-53 |

Sano = o valor do piso (40-41, o pulo neutro original). Com os dois recursos ligados o pulo
dura ~11 quadros a mais (= o jogo gasta mais ~18% de vblank no mesmo movimento). **Não melhorou
da V44 para a V47**, e a variação entre corridas é de ±3 quadros.

## 3. Azulejos reais por quadro (soma de nx·ny nos registros vivos dos dois bancos)

| config | nada | só HUD | só HITBOX | HUD+HITBOX |
|---|---|---|---|---|
| V47 | 41.216 | 49.664 | 61.696 | 70.144 |
| V44 | 41.216 | 69.888 | 76.032 | 104.704 |

Com os azulejos **dentro** dos registros: o V44 chega a 104.704 azulejos/quadro no "juntos" e
mede MED 51; o V47 tem 70.144 e mede MED 51. Ou seja, **a quantidade de azulejo não explica o
pulo mais longo** — o que explica é "ter algo ligado".

## 4. Provo que é o desenho (não o cálculo)

Usei o knob `SKIP_DRAW (0xff7f3d)` que já existia na V40d, fase `0101` = HITBOX ligada mas sem
emitir desenho:

| fase | o que está ligado | MED |
|---|---|---|
| 00 | nada | **41** |
| 01 | HITBOX calculando e desenhando | **46** |
| 0101 | HITBOX calculando, **sem desenhar** | **41** ✅ volta ao piso |
| 10 | HUD desenhando | 45 |
| 1001 | HUD com SKIP_DRAW (o knob não chega a cobrir o caminho do painel) | 45 |

**Conclusão: o quadro extra vem de o chip de vídeo ter que ler a lista de objetos maior (e do
68k ser segurado por isso), não do nosso código C.** O HUD não respondeu ao knob, então para ele
o teste fica aberto.

## 5. Velocidade do MAME sem throttle (informativo, NÃO é comparação com stock)

`stk_*` = 980% **mas era só tela preta/attract**, sem luta — descartado. Na luta:
V47 custo 790%, V47 pulo 815-857%, V44 813-828%. Todos na casa de 13-14× o tempo real: o
gargalo não é o seu PC, é o orçamento interno do quadro do jogo.

## 6. Próximos passos que estes números indicam

1. **Cortar azulejos/registros do que está ligado** continua sendo o caminho certo para o
   consumo do 68k (Δ% no host caiu 5×), mas **não** resolve o pulo: para isso é preciso
   reduzir a *lista de objetos por quadro* (menos registros no banco ativo), isto é,
   menos caixas desenhadas ao mesmo tempo. É a vez de você dizer quais das 6 caixas usa.
2. Estender o knob `SKIP_DRAW` para o caminho do painel (hoje só cobre as caixas) para poder
   medir o HUD isoladamente.
3. Tentar desenhar as caixas no **mesmo banco/pool** que o jogo já usa sem crescer a lista
   (por exemplo, reutilizar registros livres em vez de acrescentar 80-100) — se a lista não
   crescer, o pulo não alonga.
