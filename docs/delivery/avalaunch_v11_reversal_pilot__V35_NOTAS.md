# V35 — opção **SEMPRE** do stun: primeiro toque stuna, reação de golpe segue o padrão NORMAL

Pedido (28/11, depois da V34 aprovada):

> "percebi um bug na opção sempre, a ideia é stunar assim que tocar qualquer golpe, porém se
> estiver na janela de um combo o contador de stun não contabiliza igual no normal, o problema que
> ele está stunando também no meio de um combo aí ficou esquisito demais"

> "lembre-se que essa mudança é exclusiva do 'Sempre'; opção 'Normal' e 'Nunca' estão perfeitos"

> (durante a rodada) "acho que o caminho mais simples é seguir o caminho do script pof ou seguir
> uma regra primeiro toque stun e depois seguir padrão normal, drop de combo stun e por aí segue.
> acho que está sendo muito purista sem necessidade"

A restrição foi respeitada ao pé da letra: **só o ramo `DIZZY_MODE == 2` mudou**. `NORMAL` e `NUNCA`
continuam byte a byte os mesmos da V34 (prova no fim deste arquivo).

---

## 1. O que a V34 fazia (causa medida, não suposição)

O gate de stun mora em `0x00380BB2` (a ROM3 salta para ele nos 6 bytes de `0x007F06E`). Dentro dele,
o ramo do SEMPRE era:

```
.stun_always_hit:
        tst.b   0x0049(%a6)         /* golpe defendido não conta */
        bne.s   .stun_original
        move.b  #1,0x0123(%a6)      /* força o flag de dizzy */
        jmp     0x0007f076          /* entra na rotina de acumulação do jogo */
```

Problema: isso **não perguntava se a vítima já estava apanhando**. Na rotina do jogo, o primeiro
degrau depois de `0x007F076` é

```
0x007F086  tst.b $123(a6)
0x007F08A  bne.w $7F214            /* cauda "já dizzy" */
0x007F214  addq.b #1,$256(a6)
0x007F218  move.b #1,$123(a6)
0x007F21C  clr.w   $5e(a6)         /* <- medidor zerado */
0x007F220  clr.w   $5c(a6)         /* <- janela (o "link" do combo) zerada */
```

Ou seja: se um golpe chegasse enquanto o boneco ainda estava na reação do anterior, o flag já
estava em 1, o jogo pulava direto na cauda de "já está dizzy" e **zerava o medidor (+0x5E) e a
janela (+0x5C) no meio da sequência** — sem nem somar o dano do golpe. Isso é literalmente as duas
queixas do Massao: *"não contabiliza igual no normal"* e *"stunando no meio de um combo"*.

## 2. Medições da rodada (sondas 105–109, `reversal_impl/qa/v35/`)

Desmontei a máquina de stun real do chip (ROM3 íntegra do conjunto de teste, palavras trocadas no
arquivo) e depois medir tudo em MAME com lutadores vivos. Base do boneco = `0x00FF884E`.

| campo | o que é | medido |
|---|---|---|
| `+0x03` | estado do objeto | **0** em pé (e andando), **2** agachado, **0x0A** o próprio boneco atacando, **0x0E** apanhando |
| `+0x04` | fase da máquina de estados | 02 parado, 04/06/08 avançando durante o dizzy |
| `+0x49` | golpe defendido | 1 = a rotina original já ignora (não acumula) |
| `+0x5C` | **janela** (a segunda barra) | 40 no jab, 78 no forte; decai 1–2/quadro |
| `+0x5E` | **medidor** (a primeira barra) | +2 (jab), +4, +8 (chute no pulo); zera quando a janela expira (`0x0077EE8`) |
| `+0x123` | flag "vai dizzy / está dizzy" | escrito só na cauda dizzy; consumido na saída do estado de reação (`0x0079420`) |
| `+0x256` | contador de dizzy | +1 a cada aplicação do dizzy |
| `+0x2B1` | índice da tabela de limites | tabela do chip = 30, 34, 35, 35… (o "34" do POF) |
| `+0x1F2` / `+0x143` / `+0x14B` | candidatos a "indicador de combo" | **sempre 0** em todas as fases medidas ⇒ inúteis |

Fatos novos que mudaram o projeto:

1. **Duração da reação**: jab simples → `+0x03 = 0x0E` por **23 quadros** (t=86→109); chute forte →
   ~50 quadros. O mesmo `0x0E` cobre golpe no pulo, knockdown e **todo o período de dizzy** (p108,
   p107). Os únicos valores de estado vistos em cinco sondas para "apanhando" são `0x0E` e `0x14`
   (o `0x14` já estava anotado como "apanhando em queda" em `V20_NOTAS.md:518`).
2. **Não dá para adiar o stun.** Escrever `+0x123 = 1` com o boneco **em pé** não produz nada: a
   flag fica pendurada, a animação não anda (`+0x04` parado em 02) e nenhum dizzy aparece
   (p108 fase P2, poke em t=220 → flag ainda 1 em t=310, `st=0`, `diz=0`). O flag só tem efeito se
   estiver armado **durante a reação**, do jeito que o jogo faz — então a arquitetura "stunar só
   quando o combo acabar" está fisicamente fora de jogo, o que casa com a regra que ele pediu.

## 3. A correção

O corpo de `.stun_always_hit` virou um salto de tamanho neutro:

```
.stun_always_hit:
        jmp     gh_v35_always_v35:l
        .rept   6
        nop
        .endr
```

(4+2+6+6 = 18 bytes antes; 6+6×2 = 18 bytes depois — **nenhum endereço de hook se moveu**, e o
builder continua conferindo a lista `FIXED`, então `training_input_gate` segue em `0x00380C04`.)

A lógica nova foi anexada no fim do apêndice (`tools/v21_hud_stun.inc`, `0x00384914`):

```
gh_v35_always_v35:
        tst.b   0x0049(%a6)         /* golpe defendido: deixa com o jogo */
        bne.s   .v35_natural
        move.b  0x0003(%a6),%d0     /* estado da vitima */
        cmpi.b  #0x0e,%d0           /* 0x0E = apanhando em pe/no chao */
        beq.s   .v35_natural
        cmpi.b  #0x14,%d0           /* 0x14 = apanhando em queda */
        beq.s   .v35_natural
        move.b  #1,0x0123(%a6)      /* primeiro toque: stunar na hora */
        jmp     0x0007f076
.v35_natural:
        tst.w   0x01f2(%a6)         /* replica 0x007F06E/0x007F072 */
        beq.s   .v35_natural_go
        jmp     0x0007f074          /* rts nativo: nao acumula nada */
.v35_natural_go:
        jmp     0x0007f076
```

Regra final, exatamente a que ele descreveu:

* **primeiro toque** (boneco em pé, agachado, andando, atacando, no pulo, levantando) → stun na hora;
* **golpe chegando enquanto o boneco ainda está apanhando** → nada é forçado; a contabilidade é a do
  jogo (`+0x5C`/`+0x5E` somam, decaem e o dizzy vem quando o medidor estoura — igual ao NORMAL);
* **drop de combo** → o próximo toque volta a ser "primeiro toque" e stuna.

Obs. de registro: `%d0` é arranho — a rotina original do jogo já o reescreve em `0x007F09E`, e as
flags usadas pelos saltos são todas geradas dentro da própria rotina.

## 4. Prova A/B (sonda 109 — mesmo roteiro, duas ROMs)

`qa/v35/p109_v34.log` × `qa/v35/p109_v35.log`. Fase R2 força `+0x03 = 0x0E` (vítima "apanhando",
flag 0) e bate a cada 14 quadros:

| | V34 (antes) | V35 (depois) |
|---|---|---|
| golpe em t=228/257 | `f123=1`, `diz 1→2` — **dizzy forçado no meio da reação** | `f123=0`, `diz` parado — **nenhum stun forçado** |
| contabilidade | `win=0 met=0` a fase inteira | `win=39 met=4` decaindo 1–2/quadro, **igual ao NORMAL** |

Fases de guarda, sem regressão:

* R1 (vítima em pé, SEMPRE): `t=64 hp2 32767→32763`, `t=65 st=14 f123=1 diz=1` — **idêntico nas duas
  ROMs** ⇒ o "stunar assim que tocar" continua intacto;
* R3 (boneco socando; `st=0x0A` visto em t=433): V35 aplicou o stun no toque (`t=437 f123=1 diz=3`)
  ⇒ não perdi o caso do dummy de reversão, que é justamente o que a máscara genérica `andi.b #0xfd`
  (primeira tentativa desta rodada) teria quebrado.

## 5. Integridade do binário e validação

* **Diff da ROM10 V34 → V35: duas regiões só** — `0x380BF2..0x380C03` (18 B do gate) e
  `0x384914..0x384947` (52 B; em V34 `0x4914` era exatamente o **fim do payload**, 18708 B, então é
  acréscimo puro). HUD, barras de stun, menu, moldura, ghost/record-replay, reversões, `NORMAL` e
  `NUNCA`: **byte a byte iguais**.
* **Visual sem mudança**: as fotos da sonda 102 (menu aba TREINO, DUMMY, BOXER e menu fechado) têm
  **MD5 idêntico** entre V35 e V34 (`qa/v35/v35menu-*.png` × `v34ref-*.png`) e o log de varredura da
  tabela de objetos é **byte a byte igual** (`cmp v35menu.log v34ref.log` → sem diferença).
* **Estabilidade**: soak de golpes `mame_v26_soak82.lua` → `bad=0`, medidor até 18, janela até 103
  (mesmos números da V34), sem reset.
* **Prova estática de pixels renderizados**: `V8_RENDERED_PIXEL_PROOF_PASS`.
* **Build determinístico**: duas rodadas seguidas reproduzem `5AB5C503`.

## 6. O que gravar na placa

| EPROM | arquivo | CRC32 | mudou? |
|---|---|---|---|
| **10** (soquete livre da conversão) | `ssf2xjdi_training.10` | **`5AB5C503`** | **sim — regrave só ela** |
| 3 | `sfxjd.03c` | `CBD630E9` | não (igual à V34) |
| 4 | `sfxjd.04a` | `F7CD4133` | não (original) |

No kit do Massao é só substituir `roms/ssf2xjr1d/ssf2xjdi_training.10` (o `BAT` lê de lá); o
`romset/ssf2xjr1d.zip` entregue já vem com a ROM10 nova dentro.

## 7. Backlog anotado (não implementado, por ordem dele)

Mais variedades de reversão por personagem; painel sólido sem emendas; itens restantes do script
POF; moldura de 2 px.
