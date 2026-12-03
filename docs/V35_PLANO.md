# V35 — plano e medições (opção SEMPRE do stun: não stunar no meio de combo)

## Pedido (28/11, depois da V34 aprovada)
"percebi um bug na opção **sempre**, a ideia é stunar assim que tocar qualquer golpe, porém se
estiver na **janela de um combo** o contador de stun **não contabiliza igual no normal**, o problema
que ele está **stunando também no meio de um combo** aí ficou esquisito demais"
+ "lembre-se que essa mudança é exclusiva do 'Sempre'; opções 'Normal' e 'Nunca' estão perfeitas"
⇒ **não tocar** em `.stun_original` nem em `.stun_never`; mexer só no ramo DIZZY_MODE==2.

## Máquina real (ROM3, endereços de CPU; o chip no arquivo é word-swapped)
```
7f06e  tst.w  $1f2(a6)        ; 4A2E 01F2   (os 6 bytes que viraram nosso hook em build_training_avalaunch.py:67 '4a6e01f26702')
7f072  beq.b  $7f076          ; 6702
7f074  rts                    ; 4E75   <- +1f2 != 0 = nao acumula nada
7f076  move.w $5e(a6),-$5716(a5)
7f07a  clr.w  -$5714(a5)
7f080  tst.b  $49(a6)         ; defendido -> 7f0ac rts (nao conta)
7f086  tst.b  $123(a6)        ; ja dizzy -> bne 7f214
7f08e  tst.b  $1fc(a6) / $2a0(a6) ; outras condicoes -> 7f188 / 7f158
7f09e  move.b $55(a6),d0 ; jmp tabela[7f0ae + d0] ; acumula dano
7f1b4  move.w $5c(a6),d0 / add.w $2(a0),d0 / move.w d0,$5c(a6)   ; JANELA += valor do golpe
7f1e8  move.w -$5714(a5),d0 / add.w d0,$5e(a6)                  ; MEDIDOR += dano global
7f1f0  limite = tabela[7f1c4 + $2b1(a6)]  (30, 34, 35, 35, ...)
7f202  cmp.w  d0,d1 ; bcs sai
7f208  addq.b #2,$2b1(a6) ; andi.b #$1e,$2b1(a6)                ; avanca o indice
7f212  addq.b #1,$256(a6) ; move.b #1,$123(a6) ; clr.w $5e ; clr.w $5c
```
Consumo dos campos: `0x77EDC subq.w #1,$5c(a6)` e, quando zera, `clr.w $5e(a6)` ✓
(janela expirada = medidor zerado). `0x77EF2 subq.w #1,$1f2(a6)`.

## O que o SEMPRE atual faz (e por que ficou esquisito)
`training_stun_gate.stun_always_hit` (payload V9S):
```
tst.b 0x0049(%a6) ; bne.s .stun_original ; move.b #1,0x0123(%a6) ; jmp 0x0007f076
```
Ou seja: **em todo golpe que chega** (mesmo com o boneco ainda na reação do golpe anterior) ele
põe o flag dizzy e cai em 7f076, onde `tst.b $123(a6)` já vê 1 → pula em `7f214`, que faz
`clr.w $5e / clr.w $5c` (zera medidor e janela no meio do combo) → exatamente as duas queixas:
"stuna no meio do combo" e "o contador não contabiliza igual no normal".

## Medições (sonda 105/106, MAME 0.264, NORMAL, Boxer 0x0a vs boneco, qa/v35/p105.log, p106.log)
* **`+0x1F2` = 0 em TODAS as situações medidas** (nada de golpe, hit, airborne) ⇒ não é o indicador
  de combo; o `rts` de 7f074 praticamente não roda aqui.
* **`+0x143` e `+0x14b` = 0 o tempo todo** ⇒ inúteis como indicador.
* **estado `+0x03` da vítima**: `0` em pé (e **andando** também: fase 6, P2 Left segurado, continuou
  0), `2` agachado (fase 5), **`0x0E` (=14) durante toda a reação de golpe no chão**, ~24-27 quadros
  após o hit; `atk(+0x55)` vira 2 (soco) / 12 (chute) e **fica** no valor ⇒ não serve.
* janela `+0x5C`: 40 no hit, decai 1-2/quadro → 0 em ~39 quadros; medidor `+0x5E`: +2 por jab,
  +8 por chute no pulo; zera junto com a janela ✓.
* ou seja: **o único campo que separa "primeiro golpe da sequência" de "golpe dentro de combo" é o
  byte de estado +0x03**, e a máscara que o próprio jogo usa para "neutro" é
  `andi.b #0xfd` (deixa passar 0 = em pé/andando e 2 = agachado) — a mesma do `training_refill_safe`.

## Decisão (V35)
SEMPRE passa a ser: forçar o dizzy **somente quando a vítima está neutra** (estado & 0xFD == 0).
Com o boneco em reação de golpe (0x0E e qualquer estado de ar/queda), o SEMPRE cai na rotina
**natural do jogo** — contabilidade idêntica ao NORMAL (medidor soma, janela mantém, sem zigue-zague
de barra, sem dizzy no meio da sequência). O próximo golpe depois que o boneco levanta/termina a
reação volta a stunar na hora, que é a ideia do SEMPRE.

## Implementação (patch 34 no builder; NORMAL e NUNCA intocados)
1. No `training_stun_gate`, o corpo de `.stun_always_hit` (18 bytes:
   `tst.b 0x0049(%a6)` 4 + `bne.s` 2 + `move.b #1,0x0123(%a6)` 6 + `jmp 0x0007f076` 6) vira
   `jmp gh_v35_always_v35:l` (6) + `.rept 6 / nop / .endr` (12) ⇒ **18 = 18, tamanho neutro**.
   O assert `FIXED` do builder garante que `training_input_gate` (e os outros hooks) não deslocaram.
2. Rotina nova no apêndice (`tools/v21_hud_stun.inc`, depois de `gh_v34_menu_bg_v34`):
   ```
   gh_v35_always_v35:
           tst.b   0x0049(%a6)      ; defendido -> natural
           bne.s   .v35_natural
           move.b  0x0003(%a6),%d0  ; estado da vitima
           andi.b  #0xfd,%d0        ; 0 = em pe/andando, 2 = agachado
           bne.s   .v35_natural     ; em reacao de golpe -> igual ao NORMAL
           move.b  #1,0x0123(%a6)
           jmp     0x0007f076
   .v35_natural:
           tst.w   0x01f2(%a6)      ; replica 7f06e/7f072 (comportamento NORMAL)
           beq.s   .v35_nat_go
           jmp     0x0007f074       ; rts nativo
   .v35_nat_go:
           jmp     0x0007f076
   ```
   %d0 é destruído pela rotina original em 7f09e de qualquer forma ⇒ seguro.
3. Não escreve paleta, não escreve RAM do jogo fora do flag que o próprio jogo escreve.

## QA planejado (sonda 107)
* SEMPRE + golpe espaçado (per 40): **dizzy em todo golpe** (flag 0x123=1 / estado dizzy aparece) —
  mesma taxa de antes.
* SEMPRE + sequência (jab encadeado / pulo+chute seguido de grounded): **nenhum dizzy durante a
  reação** (st=14) e medidor/janela **batendo com o NORMAL quadro a quadro** (comparar as duas
  trilhas no mesmo script).
* NORMAL e NUNCA: rodar os mesmos padrões e conferir que a saída é byte a byte a mesma do build V34
  (sem regressão) — inclusive soak p82 `bad=0`.
* Menu V34 intacto: 1 foto + contagem de registros (91/80/69) e attr-err=0.
* V8_RENDERED_PIXEL_PROOF_PASS + builder determinístico (mesmo CRC em duas rodadas).

## Estado da entrega
V34 entregue e aprovada: **ROM10 84C95661** (payload 18708 B), ROM3 CBD630E9, ROM4 F7CD4133;
romsets sincronizados. V35 vai gerar CRC novo; ao final, re-sincronizar
`qa_v20_tree/roms/ssf2xjr1d.zip` e `delivery/avalaunch_v11_reversal_pilot/romset/ssf2xjr1d.zip`
(snippet zipfile que reescreve `ssf2xjdi_training.10` dentro dos dois zips).
Cópia de segurança da ROM10 da V34: `/tmp/rom10_v34_boa.bin` (84C95661).

## Nota de processo
Tive de reverter uma tentativa de instrumentar o gate com `jsr` dentro de `training_stun_gate`:
o gate é fixo (ROM3 salta para 0x380bb2) e logo depois vem `training_input_gate`, que o builder
assertra — 6 bytes a mais dentro do gate quebram o assert. Por isso a mudança é tamanho neutro e
a lógica nova mora no apêndice.

=====================================================================
## RESULTADO (medições desta rodada, 28/11)

### P107 (qa/v35/p107_new.log, p107_v34.log) — 4 fases, 235 linhas cada
* A SEMPRE com golpes espaçados: hit em t=65 -> `st=14 f123=1 diz=1` e
  `met=0 win=0` (a cauda nativa zera) **no V34 e no V35** => "primeiro toque
  stuna" preservado.
* B SEMPRE em cadeia / C NORMAL em cadeia / D NUNCA: pico de medidor
  `met=8 win=80` em C e D, `met=0 win=0` em B — porque o **primeiro** toque já
  travou o boneco em dizzy e o `tst.b $123` manda todo golpe seguinte pela
  cauda "já dizzy" (que limpa `$5e/$5c`).  Ou seja: em SEMPRE não existe
  "acumular durante o combo" se o golpe 1 já stuna; a contabilidade passa a ser
  a do jogo para uma vítima já dizzy, que é a mesma do NORMAL naquela situação.
* Consequência de projeto: o que dá para corrigir (e é a reclamação real) é o
  **forcecamento repetido** quando a vítima está apanhando com o flag **zerado**
  (fim do dizzy / reação em andamento) — ver P109.

### P108 (qa/v35/p108.log, 739 linhas) — três fatos novos e caros de adivinhar
1. **Duração da reação (NORMAL, jab único):** hit em t=86 -> `st=14 win=40 met=2`;
   estado volta a 0 em t=109 (**23 quadros**); janela expira em t=122 e o
   medidor zera junto.  Chute forte: `st=14` por **~50 quadros** (`win=78 met=28`).
2. **Escrever `+0x123=1` com o boneco EM PÉ não faz nada** (fase P2: poke em
   t=220 -> `st=0`, `s04` parado em 02, `diz=0`, flag pendurado até t=310).
   => adiar o stun para "depois que a reação acabar" é **impossível**: o flag só
   tem efeito se estiver armado **durante** a reação, como o jogo faz.  Morre aí
   a arquitetura "stun no fim do combo" e isso casa com o pedido do usuário
   ("primeiro toque stun e depois seguir padrão normal").
3. O valor do estado da vítima **nunca** apareceu como 4/6/8 durante golpe; os
   únicos valores medidos em cinco sondas são **0 (em pé/andando), 2 (agachado),
   10 (=0x0A, o próprio boneco atacando) e 14 (=0x0E, apanhando)**; `0x14` já
   estava documentado como "apanhando em queda" (V20_NOTAS.md:518).  O estado
   continua 14 durante todo o período de dizzy.

### Decisão final do predicado (V35)
Troquei a máscara `andi.b #0xfd` (que também barrava o boneco **atacando** — no
dummy de reversão isso significaria "bati e não stunou") por duas comparações
explícitas: **só cai no caminho natural se `+0x03` for 0x0E ou 0x14**
("apanhando").  Todo o resto (em pé, agachado, atacando, no pulo, levantando)
força o dizzy na hora, como sempre.

### P109 (qa/v35/p109_v34.log x p109_v35.log) — A/B determinístico
Mesmo roteiro, duas ROMs, vítima com `+0x03` forçado em 0x0E (fase R2):
* **V34 (antes):** hit em t=228 -> `f123=1` e `diz 1->2` (**dizzy forçado no
  meio da reação**) e `met=0 win=0` a fase inteira (**não contabiliza**).
* **V35 (depois):** hit em t=257 -> `f123=0`, `diz` **não** mexe e aparece
  `win=39 met=4` decaindo quadro a quadro **igual ao NORMAL**.  Nenhum dizzy
  forçado durante a reação.
* R1 (vítima em pé): as duas ROMs idênticas (`t=65 f123=1 diz=1`) => primeiro
  toque continua stunando na hora.
* R3 (boneco socando, `st=10` visto em t=433): V35 stuna normalmente
  (`t=437 f123=1 diz=3`) => sem regressão contra o dummy de reversão.

### Integridade do binário
* Diff ROM10 V34 -> V35: **duas regiões só** — `0x380BF2..0x380C03` (18 B do
  `.stun_always_hit`: `jmp 0x384914` + 6 nop) e `0x384914..0x384947` (52 B, que
  em V34 era exatamente o **fim do payload**: 18708 = 0x4914).  Todo o resto é
  byte a byte igual: HUD, barras, menu, ghost, reversões, NORMAL e NUNCA.
* Build determinístico: duas rodadas -> **ROM10 = 5AB5C503**; ROM3 = CBD630E9;
  ROM4 = F7CD4133.  Payload 18760 B, hook 0x782A0 -> 0x382794 intacto.
* Romsets re-sincronizados com 5AB5C503: `qa_v20_tree/roms/ssf2xjr1d.zip` e
  `delivery/avalaunch_v11_reversal_pilot/romset/ssf2xjr1d.zip` (25 arquivos).
