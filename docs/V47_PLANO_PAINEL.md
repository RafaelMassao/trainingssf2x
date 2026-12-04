# V47 — plano: assar o PAINEL do Boxer (barras, rótulos, fundo)

Registrado 03/12 15h52. Estado anterior: V46 validada (ROM10 `9A72BB6E`), caixas assadas
(`.v46_hline`/`.v46_vline`), Δ de caixas +128 → **+80**, menu 376 → **250**, `PLOW` 146 → **80**.
Precisão das caixas **idêntica** ao V44 (régua `tools/v46_prec2.py`: estático 90/90, 78/78,
270/270 nas laterais, mesmo resíduo 180/270 nos dois). Bateria toda verde (ver
`reversal_impl/V45_NOTAS.md` seção 6). Repo `RafaelMassao/trainingssf2x` público, commits
`2f0f7b9` + `e7f8510` (mudou **só** 21m/23m/25m/27m nas gráficas: `9a94e4da`/`0fb39952`/
`25ea8bb3`/`c317c9b4`; ROM3 `CBD630E9` intacta).

## 1. Métrica — o que NÃO serve (medido hoje)

`reversal_impl/mame_v46_mhud.lua` (varre por faixa de slots, HUD off × on no MESMO quadro):

```
hud-off  painel421=109   menu621=0  caixas774=0   jogo=0
hud-on   painel421=109   menu621=0  caixas774=0
DELTA    tudo 0
```

⇒ **contar palavra não-zerada em object RAM é métrica ruim**: os entradas do painel ficam
lá mesmo com HUD desligado (o pool não é limpo), e a faixa `jogo=0` está errada (o jogo usa
outra janela/terminador). A sonda nova `reversal_impl/mame_v47_cost.lua` (µs de CPU por quadro
+ palavras não-zeradas, 5 momentos) **reproduz** o custo relativo porque compara fases uma
contra a outra, mas o número honesto de trabalho escrito por quadro é o **contador interno**:

* `PREV = 0xff7f19` — registros emitidos pelo painel/menu (HUD ligado: **113**)
* `PLOW = 0xff7fb8` — azulejos escritos pelas caixas (V46: **80**; V44: 146)
* `GH_V40_CALLS = 0xff7fac`, `GH_V40_TILES = 0xff7fa8` — chamadas/tiles (zerados por quadro
  pelo próprio cinto `mame_v40_engine3.lua`)

**Meta da V47: `PREV` de 113 para ≤40 com o mesmo visual.**

## 2. Onde o painel gasta (código vivo: `tools/v21_hud_stun.inc`)

* Fundo quadriculado do painel: escrito azulejo por azulejo pelo emissor velho (V33/V37) — a
  maior fatia do `PREV`. O **body assado da V45 já existe**: `V45_B0_CODE` 12 tiles +
  `V45_B1_CODE` 6 tiles (0x1c0b4 / 0x1c094), hairline `V45_H0_CODE` 15 + `V45_H1_CODE` 3
  (0x1c0d1 / 0x1c0c2), vertical `V45_VCOL` stride 0x10 com 6 (0x1c120..0x1c170). O menu usa
  exatamente isso (`gh_v34_menu_bg_v34`, ~linha 1141 do .inc).
* Barras (`V21_SEG = 12` pastilhas por barra, passo **8 px**):
  * `V21_TILE = 0xe7a4` = **recheio** (o mesmo azulejo da barra de vida/HP, sólido, com o
    degrade do próprio medidor do jogo) — pedido explícito do Massao.
  * `V30_TILE0 = 0xf08a`, `V30_RAMPC = 6` = rampa de cor estilo POF (6 baldes, cor do
    medidor inteiro, verde→amarelo→laranja→vermelho; linhas de paleta **0x16/0x17**).
  * y das barras: `V21_Y_M = 0x40` (medidor) e `V21_Y_L = 0x4c` (cronômetro), eixo x a partir
    de 264.
* Rótulos/números: `emit_char` (1 registro por glifo, **avança x em +8** ⇒ glifo de 8 px
  dentro do azulejo de 16). Números de carga: 2/4/6/8/10/12.
* Divisória: azulejo da linha `F1E0` colunas 0..3 (escolhido pelo Massao), ainda por azulejo.

## 3. Decisões de projeto da V47

1. **Fundo do painel com as faixas da V45** (2 registros por fileira de 17 tiles: 12+6), e
   a moldura/divisória com `V45_H*`/`V45_VCOL`. Reaproveitar as rotinas de faixa que a V46
   criou para as caixas (`.v46_hline`/`.v46_vline` funcionam com qualquer código base; o
   painel usa body, então `.v45_*`-faixa com `nx = n-1`).
2. **Barras**: corpo em faixa com `nx` usando o recheio assado em **rodízio contíguo**
   (16 px por azulejo) + **1 pastilha fina de 8 px no rabo** para manter a resolução que o
   Massao aprovou (a pergunta '1 ponto × azulejo' continua pendente; resposta padrão: rabo
   fino, sem pedir confirmação). Custo por barra: ≤4 faixas de cor + 1 rabo ≈ 5 registros
   contra 12 hoje.
3. **Rótulos**: o bolso do grupo C tem ~114 códigos livres sobrando ⇒ assar **dígrafos**
   (2 glifos de 8 px num azulejo de 16) para as strings fixas do painel (Headbutt,
   G.Straight, G.Upper, Super, STUN, etc.) e o banner GRAVANDO/TOCANDO — 1 registro por
   rótulo. Números voláteis ficam no `emit_char` (2 registros) ou dígrafos dedicados para os
   6 valores de carga.
4. Nada de mudar cor: cor continua vindo da **linha de paleta no byte baixo do atributo**
   (custo zero em registros) — inclusive os 6 baldes da rampa, que já são linha de paleta.
5. Manter invariantes já provados: `V45_YEXT` (bit 13 do y vale o bit 16 do code), ordem de
   bits **MSB = x=0**, `nx/ny` consome códigos consecutivos (não replica), prioridade 7
   (`0xE0000000`), teto `GH_V38_LIM`, contador `PREV/PLOW`.

## 4. Roteiro de execução

1. `python3 tools/gfx_atlas.py plan` → ver bolso livre; adicionar entradas: recheio (run de 8
   contíguos), dígrafos das strings do painel, divisória. Reassr com `build` e **rodar
   `python3 tools/gfx_bake.py selftest`** antes de confiar.
2. Reescrever o fundo do painel + barras em `tools/v21_hud_stun.inc` (novo
   `GH_V47_BAKED`), mantendo a velha emissor atrás do flag para controle.
3. `bash tools/v40_build.sh 0 /tmp/chip_v47.bin 1 0 0 0` e **grep Error/Traceback**.
4. Medir `PREV` (sonda `mame_v47_cost.lua` já imprime calls/tiles; vale ler `PREV` direto).
5. Validar: `mame_v40_flick.lua` + `v43_flick.py` (meta 0/140), `mame_v40_dark.lua`,
   `mame_v40_stress.lua`, `mame_v40_repro.lua`, MED `mame_v40_engine3.lua`, e **diff visual do
   painel V47 × V44** com fundo/menu fechados (`tools/v46_prec.py` adaptado ou `v44_sig.py`).
6. Registrar em `reversal_impl/V45_NOTAS.md` (seção 7) e push no repo.

## 5. Pendências do Massao (não bloqueiam)

* Quantas EPROMs de gráfico ele topa regravar (hoje: 4).
* Resolução das barras: 1 ponto × azulejo por faixa (padrão adotado: faixa + rabo fino).
* Quais das 6 caixas ele realmente usa (cortar as que não usa é o próximo Δ grande).
* Placa deve ser pública? (repo já está público — confirmar).

---

## 6. RESULTADO MEDIDO (03/12, rodada de entrega)

**Chip final:** ROM10 `59FAA84E` (md5 `24ab56507f206c18b0e0e5f6f035e29e`, 524288 B),
hook `0x382794`, ROM3 `CBD630E9` / ROM4 `F7CD4133` inalteradas. Atlas **89 códigos**;
EPROMs gráficas que mudam: `sfx.21m B2146802`, `sfx.23m 0C755DA1`, `sfx.25m 2E40BD33`,
`sfx.27m F51C5F19`.

**Contra a meta do roteiro:**

| item | plano | medido |
|---|---|---|
| `PREV` (painel) | ~36 | **34** ✅ |
| `PLOW` (caixas) | — | **48** (V44 148 → V46 88 → V47 48) |
| registros HUD | — | 269 → **188** |
| registros HUD+HITBOX | — | 357 → **243** |
| registros menu | — | 319 → **269** |
| µs/quadro | não piorar | 3387 (V44) → 3372 (V47) ✅ dentro do ruído |
| flicker painel | 0/140 | **0/140** ✅ |
| flicker menu (3 abas + luta real) | 0/60 | **0/60** ✅ |
| MED | 45/54 | **45/55**, DEC 0/900 ✅ |
| escuro | idêntico | `SHA[ffff×8]` = controle ✅ |
| stress / repro | VIVO | **VIVO** (fora=0, stuck=0, resets=0) ✅ |
| ghost | vivo | **GHOST VIVO**, idêntico ao V44 ✅ |
| prova dos azulejos | 0 px | **IDENTICO** ✅ |
| A/B painel (140 fotos, inclui barras) | sem diferença estrutural | **0 px em ≥80 % dos quadros** ✅ |

**Etapa 1 do roteiro (barras em cena real):** a varredura com cena real
(`mame_v47_bars.lua`) casa fotos pelo valor do medidor. Como o stun tem RNG, poucas
amostras caem no mesmo valor — a varredura foi repetida com 300 fotos nos dois chips
(`br47b` / `br44b`) para engrossar o pareamento. O que vale como prova dura é:
(a) `tools/v47_proof.py` (azulejo assado × tile nativo decodificado) **0 px**;
(b) o A/B do painel cobre a faixa das barras e não acha diferença sistemática;
(c) pokear o medidor **não** desenha barra nos dois chips ⇒ mesma fonte, mesmo caminho.

**Prova do pacote entregue (sem injeção):** as sondas injetam o chip em `0x380000`, o que
não prova o zip. Criada `reversal_impl/mame_v47_zip.lua` — o roteiro do flick **sem**
injetar nada, lendo a ROM10 de dentro do `ssf2xjr1d.zip` reassado: corrida `zc47`.

**Regras 68000/GAS confirmadas no caminho:** `move.b %a4,%d1` ilegal; `|` é comentário e
`or`/`and` não são operadores (usar `+` para bits disjuntos, `&` para máscara);
`addi.l` não aceita `%aN` (usar `addq.l`); corpo do loop de etiquetas = **14 B/volta**
(7 instruções de 2 B), folga de 53 linhas = 656 B = `bra.w` + 326 `nop`.
