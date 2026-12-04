# V45/V46 — tiles assados nas EPROMs gráficas (caderno de resultados)

Base: ROM10 V44 entregue (`delivery/v44_rom10_menu_espelhado/ssf2xjdi_training.10`, CRC `248E997A`).
Ferramentas: `tools/gfx_cps2.py`, `tools/gfx_bake.py`, `tools/gfx_atlas.py`, `tools/v45_gfx_proof.py`.
Zip de teste: `qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip` (só `sfx.21m/23m/25m/27m` mudam).
Notas de hardware/fontes externas: `reversal_impl/V45_NOTAS_GFX.md`.

## 1. Correção crítica na ordem dos bits (03/12, 13h08)

**Sintoma:** primeiro motor V45 montado e emulado (`qa/v37/v45a`, chip `/tmp/chip_v45.bin`) —
malha e molduras certas, mas as bordas verticais pintadas saíram em `x=55` e `x=328`
(em vez de 48/335). Perfil por coluna do tile em `x 48..63`: idêntico ao `ref44` em 15
colunas e 16 px escuros na coluna 7 → a coluna `c` do array aparecia em `7-c` (e `c+8` em
`15-c`), isto é, **invertida dentro de cada grupo de 8 colunas**.

**Causa:** `gfx_bake.decode_tiles/encode_tile` usavam `bit x` (LSB = x=0). O MAME lê o byte
por bit **mais alto primeiro** (`gfx_layout cps1_layout16x16` em `src/mame/capcom/cps1.cpp`:
plane offsets `{24,16,8,0}`, X `{STEP8(0,1), STEP8(32,1)}`, Y `{STEP16(0,64)}` + `readbit`
MSB-first). Como decode e encode eram inversos um do outro, o *roundtrip* continuava
lossless e o xadrez (simétrico) não entregava o erro — só a pintura entregava.

**Conserto:** `>> (7 - np.arange(8))` no decode e `col << (7 - x)` no encode.
**Trava added:** `python3 tools/gfx_bake.py selftest` → 101 códigos, roundtrip byte a byte +
"pixel pintado em x=k volta em x=k" (mede os dois). Resultado: **OK**.

Atlas reassado depois do conserto: `0x1c0b4(12)+0x1c094(6)` corpo, `0x1c0d1(15)+0x1c0c2(3)`
hairline, `0x1c120..0x1c170` (stride 0x10, 6) vertical, `V1=0x1c121`, `BLANK=0x1c122`,
44 códigos. Novos CRC das 4 EPROMs: 21m `9a94e4da`, 23m `0fb39952`, 25m `25ea8bb3`,
27m `c317c9b4` (as outras 8 EPROMs de gráfico e as de programa: `igual`).

## 2. Menu de treino com o motor novo (03/12, 13h10)

`bash tools/v40_build.sh 0 /tmp/chip_v45.bin 1 0 0 0` → **ROM10 CRC `4F8576C7`**,
payload 22000 B, ROM3 `CBD630E9` (inalterada, hook continua 0x782A0 → jmp 0x382794), ROM4 `F7CD4133`.
(No primeiro round o `move.l #V45_MY0 | V45_YEXT` falhou: GAS trata `|` como comentário —
trocar por `#(A + B)`. Log greppado: zero Error/Traceback.)

Régua `tools/v44_menu_ok2.py` (60 fotos, aba TREINO, `qa/v37/v45b` × controle `qa/v37/ref44`):

| região | ref44 (V44) | v45b (motor novo) |
|---|---|---|
| topo | 437 px, 0/60 fora | 438 px, 0/60 fora |
| rodapé | 445 px, 0/60 fora | 446 px, 0/60 fora |
| esquerda | 123 px, 0/60 fora | 84 px, 0/60 fora |
| direita | 124 px, 0/60 fora | 86 px, 0/60 fora |
| cabeçalho | 549 px, 0/60 fora | 549 px, 0/60 fora |
| itens | 1211 px, 0/60 fora | 1211 px, 0/60 fora |
| veredito | MENU ESTÁVEL | MENU ESTÁVEL |

`v45b`: sólidas verticais em **x=48 e x=335**; `ref44`: **x=47 e x=336** — a moldura lateral
agora mora **dentro** dos tiles das pontas do corpo, então a caixa fecha 1 px para dentro e o
retângulo fica perfeitamente alinhado com o hairline (topo y=47 e rodapé y=128 idênticos).
Contagem de pixels menores em esquerda/direita = 1 px de diferença de posição na janela de
medição da régua (46..49 / 335..338), não é linha faltando: as duas estão cheias (16 px × 5
fileiras).

## 3. Segurança do atlas reassado (03/12, 13h10)

`qa/v37/seg45` (chip V44 `ref44`, rompath **com** o atlas) × `qa/v37/ref44` (chip V44, roms
originais), 60 fotos, mesmo roteiro determinístico:

```
fotos diferentes: 0 /60   pixels diff totais: 0   max por foto: 0
```

⇒ nenhum dos 44 códigos assados é referenciado pelo jogo; o set `roms_v45gfx` é seguro para
todos os 44 códigos.

## 4. Quanto cada recurso custa (registros de objeto por quadro)

Sonda nova: `reversal_impl/mame_v45_mrec.lua` (varre 0x700000 e 0x708000, 1024 slots, mediana
de 90 quadros por fase) e `reversal_impl/mame_v46_mhud.lua` (por faixa de slots).

| momento | ref44 | v45 |
|---|---|---|
| nada (só hack) | 110 | 110 |
| HUD ligado | 110 | 110 |
| HITBOX ligada | 238 | 238 |
| HUD + HITBOX | 238 | 238 |
| menu aberto (+HUD+HIT) | **376** | **299** |

* **Menu: 138 → 61 registros/quadro (−77)**; o fundo/moldura caiu de 91 para 14 e o resto é o
  texto das abas (`emit_char`, ainda por assar).
* **Caixas: +128 registros/quadro** ← o alvo da V46. Faixa dos slots: o painel fica em
  421..620 (110 registros, mesmo número com HUD=0 ⇒ o jogo já usa essa faixa; HUD não
  acrescenta registro) e as caixas somam no pool baixo.
* MED (duração do pulo do P1, saudável 36-40; `mame_v40_engine3.lua`, 8 fases de 600 quadros):
  `v45` = 41/44/46/53 e 40/45/47/54 — **idêntica ao controle `v44r`** (sem regressão). O menu
  não aparece aqui porque a MED mede com o menu FECHADO; o ganho do menu é em registros.

## 5. V46 — arestas assadas nas caixas (implementação)

`tools/v37_boxes.inc`: `GH_V46_BAKED=1` (só quando `GH_V40_MIR==0`), rotinas novas
`.v46_hline` / `.v46_vline` no fim do arquivo (1 registro por faixa de 15 azulejos H /
6 azulejos V, com o rabo alinhado na direita/embaixo como na V37b), `.v37_rect` chama as
novas e o carimbo (`GH_V40_MIR==0` + sombra) fica desligado no caminho assado; guarda de
custo passa a `GH_V46_COST=14` registros por retângulo (antes: 1 azulejo a cada 16 px).

Cadeia vertical máxima no bolso: **6** (0x1c120+0x10·k pára em 0x1c170; 0x1c180 já é do jogo).
Existe uma cadeia de 9 em 0x1c05d, mas ela cruza os códigos do corpo/HL — mantida em 6.

## 6. V46 montada e validada (03/12, 13h38)

`bash tools/v40_build.sh 0 /tmp/chip_v46.bin 1 0 0 0` → **ROM10 CRC32 `9A72BB6E`**
(md5 `cff7fc2b7a2efda5fa82ea4ebf785ee9`), payload 21908 B, ROM3 `CBD630E9`, ROM4 `F7CD4133`.
Log greppado: zero Error/Traceback.

Erros de 68000 puro da primeira montagem (regras que valem para qualquer rotina futura):

* `lsl.l #16,%d1` / `lsr.l #12,%d7` **não existem** no 68000 — shift imediato vai de 1 a 8.
  Trocado por `swap %d1` (== `<<16` quando a palavra baixa está zero) e `lsl #8; lsl #4`.
* `or.l %a4,%d3` dá *operands mismatch*: AND/OR/EOR **não aceitam registrador de endereço**
  como origem (diferente de MOVE/ADD/CMP). Passa por `move.l %a4,%d7` e então `or.l %d7,%d3`.
* `blt.s` para rótulo a 130 bytes: ramo curto é -128..+127 → `blt`.
* Os `V45_*` sumiam na conferência solo do builder (`cat /tmp/stub.txt tools/v37_boxes.inc`),
  porque o bloco do atlas só estava splicado em `v21_hud_stun.inc`. Agora o bloco entra **nos
  dois** `.inc`, protegido por `.ifndef V45_YEXT`. `V45_HNT` (teto de 15 azulejos por faixa H)
  também passou a ser emitido pelo `gfx_atlas.py` — antes só existia na minha cabeça.

### Custo, medido com a MESMA sonda nos dois motores (`reversal_impl/mame_v47_cost.lua`)

Palavra não-zerada por quadro nas duas janelas de object RAM (mediana de 90 quadros):

| momento | V44 (motor velho) | V46 (assado) | ganho |
|---|---|---|---|
| nada | 153 | 153 | 0 |
| hud | 269 | 269 | 0 |
| hit (só caixas) | 314 | **253** | −61 |
| juntos (HUD + caixas) | 424 | **357** | −67 |
| menu aberto + tudo | 425 | **319** | −106 |
| azulejos escritos/quadro (PLOW) | 146 | **80** | −45% |

Pela sonda antiga (`mame_v45_mrec.lua`, outro filtro de contagem): caixas de **+128 para
+80** registros/quadro e menu de 299 para **250**. O tempo de CPU por quadro (`us/q`) ficou
praticamente igual entre os dois motores (3231/3277/3308/3274/3332 contra
3235/3375/3331/3377/3322): o que o novo motor tira é trabalho de **objeto**, que é justamente
o que halta o 68000 na placa.

### Precisão: IDÊNTICA ao motor validado (a prova que faltava)

Sonda nova `reversal_impl/mame_v46_prec.lua` — fotografa e, no MESMO quadro, despeja em CSV os
retângulos calculados com a fórmula do `.inc` (GH_V37_TBL, tipos 0/1/2, trava de 30 quadros da
amarela em GH_V38_YSAV, clamp 0..383 / 0..223, INSET=0). Régua nova `tools/v46_prec2.py` —
procura a linha pintada numa janela de ±4 px em cada borda e devolve o erro.

Cenário **estático** (`V38_LUTA=0`, os dois bonecos parados; sem o atraso de 1 quadro entre a
foto e a leitura de RAM), `p46s` contra o controle `p44s` (motor velho + roms originais):

| caixa | V46 — top/bot/esq/dir no lugar exato | V44 |
|---|---|---|
| EMPURRAO (verde) | 90/90, 90/90, 90/90, 90/90 | **idêntico** |
| GRAB chão (branca) | 78/78, 78/78, 78/78, 78/78 | 76/76, 76/76, 76/76, 76/76 |
| VULNERO (azul) | 180/270, 180/270, **270/270, 270/270** | 180/270, 180/270, 270/270, 270/270 |

Zero diferença: as laterais batem 100% e o mesmo resíduo de topo/rodapé da azul (2 de cada 3)
existe nos dois motores, logo é propriedade da mídia/jogo (sprite cobrindo o traço), não do
motor novo. A caixa PRETA não é desenhada nesse cenário em nenhum dos dois (os dois estão no
chão) — a sonda conta 12/14 casos por engano, e o número é o mesmo dos lados ✓ sem regressão.

Cenário **real** (os dois batendo, chutes, pulos e tentativas de agarrão, 40 quadros): mesmas
bordas no lugar, `PLOW=80` (contra 146 do V44 no mesmo roteiro). Fotos em `qa/v37/p46`,
overlay com a caixa esperada desenhada por cima em `qa/v37/v46_overlay_p46.png`.

### Bateria completa com o chip V46 (rompath com o atlas)

| teste | resultado |
|---|---|
| `mame_v44_mflick.lua` + `tools/v44_menu_ok2.py` (60 q, aba TREINO) | MENU ESTÁVEL, **0/60 fora nas 6 regiões** (topo 438, rodapé 446, cabeçalho 549, itens 1211 — iguais ao controle `ref44`) |
| `mame_v44_mcombat.lua` (menu ABERTO em luta real, caixas ligadas, 3 abas) | MENU ESTÁVEL, **0/60 fora**; N por quadro 3/4/5 detectado pela própria moldura |
| `mame_v40_flick.lua` + `tools/v43_flick.py` (painel, 140 quadros seguidos) | **OK, 0 flicker** (pior quadro 29 px = telemetria do jogo) |
| `mame_v40_engine3.lua` MED (8 fases 00/10/01/11) | 41/44/46/54 e 41/45/45/53 — **idêntico ao V44**, DEC=0 e host=luta (nenhum quadro perdido) |
| `mame_v40_stress.lua` (4000 quadros, rounds trocando) | `maxstuck=0 fora=0 timeovers=7` → **VIVO** |
| `mame_v40_repro.lua` (3 sintomas) | `stuck=0 resets=0` → **VIVO** |
| `mame_v40_dark.lua` (2400 quadros, HUD ligado) | SHA `ffff…` o tempo todo e brilho médio por foto **idêntico** ao controle V44 (123,1 / 128,4 / 124,1 / 126,8 / 127,8 / 128,3 / 126,9 / 126,5 / 120,3) → sem escurecimento |
| `mame_v21_ghost43.lua` | mesmo veredito do histórico (`estado_final=0 len=0 seq=4313 banner=0 err=0`) — a sonda não liga gravação neste ambiente; nada mudou |
| prova de segurança do atlas | já feita nesta sessão (`seg45` × `ref44`: 0 px em 60 fotos); os 44 códigos seguem livres |

### O que ainda falta assar (próximo passo)

Painel do Boxer continua custando Δ+116 palavras na contagem crua (barras de stun + texto das
linhas). Para chegar ao "menu/HUD que não custa nada" que o Massao pediu: azulejo de recheio +
níveis como códigos consecutivos nas duas barras, glifos (`0x8000 | ASCII`, copiados 1:1 para
os ~90 códigos livres) no texto do menu/painel, e a divisória.

---

## 7. V47 — painel, rótulos, barras de stun e fundo assados (entregue)

Chip `59FAA84E` (ROM10), md5 `24ab56507f206c18b0e0e5f6f035e29e`, 524288 B, payload 22164 B,
apêndice 12076 B, hook **0x382794**. ROM3 `CBD630E9` e ROM4 `F7CD4133` **inalteradas**.
Atlas com **89 códigos** (44 da V45 + 45 da V47) em `qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip`;
dentro do zip só mudam `sfx.21m b2146802`, `sfx.23m 0c755da1`, `sfx.25m 2e40bd33`,
`sfx.27m f51c5f19`.

### 7.1 O que foi assado

| peça | como era | como ficou |
|---|---|---|
| texto do painel (6 linhas fixas) | `emit_char` glifo a glifo | **dígrafo** (2 letras/azulejo), 1 registro por par |
| fundo quadriculado do painel | reemitido a cada quadro | run de 8 contíguos + recheio; 6 registros no total |
| duas barras de stun | bolinha a bolinha (12 registros) | azulejo por faixa com **6 baldes** de rampa (códigos consecutivos) |
| divisória HUD/stun | bloco de registros | **1 registro** (attr `0x2009` = ny=3, nx=1) |
| etiquetas do ghost (GRAVANDO/TOCANDO/loop) | tabela com **53 linhas** (47 mortas) | tabela de **6 cadeias reais** + `bra.w` sobre 326 `nop` |

### 7.2 Números medidos (`reversal_impl/qa/v37/cost-v4{4,6,7}.log`)

| métrica | V44 | V46 | **V47** |
|---|---|---|---|
| `PREV` (registros/quadro do painel) | 113 | — | **34** |
| `PLOW` (registros/quadro das caixas) | 148 | 88 | **48** |
| quadro vazio | 153 | — | 161 |
| só HUD | 269 | — | **188** |
| só hitbox | 314 | 253 | **234** |
| HUD + hitbox | 357 | 357 | **243** |
| menu aberto | 319 | 319 | **269** |
| µs/quadro (HUD+hitbox) | 3387 | 3340 | 3372 |
| µs/quadro (menu) | 3372 | 3340 | 3434 |

`PREV` 113 → **34** era a meta (~36). µs/quadro dentro do ruído de 3 MAME em paralelo.

### 7.3 Descobertas de 68000/GAS que custaram a rodada

* **Corpo do loop de etiquetas mede 14 B/volta** — as 7 instruções têm 2 B cada
  (`move.l (%a0)+,%dN` = `2018/2218`, `move.l %dN,(%aN)+` = `22C0…`, `move.l %a4,%d3` = `260C`,
  `or.w %d3,%d1` = `8243`). Logo 53×14 = **742 B**; novo 2+6×14 = **86 B**; folga **656 B** =
  `bra.w` (4) + **326 `nop`** (652). A conta antiga (“47×14=658”) assumia instrução de 4 B.
* **`move.b %a4,%d1` é ILEGAL** (MOVE.B não aceita An como origem). Adotado:
  `move.l %a4,%d3` antes do loop + `or.w %d3,%d1` dentro — mesmo 14 B e o byte alto do attr
  (nx) do azulejo preservado. Justifica porque `a4` só carrega a **linha**:
  `FONT_DRAW_WORD 0x00ff7f1e` (byte baixo) e `FONT_DRAW_SLOT 0x00ff7f1f` (byte alto), então
  `movea.w FONT_DRAW_WORD,%a4` = `0x000L`; `%d3` não é usado em nenhuma linha 1000..1200.
* **`|` no GAS m68k é comentário** e `or`/`and` não existem como operadores
  (“found 'o', expected ')'”). Regra prática: **`+` para bits disjuntos**, `&` para máscara.
* Máscara obrigatória em imediato de 32 bits: `(code & 0xffff) << 16`, porque os códigos têm
  17 bits e o bit 16 vem do `V45_YEXT` no y.
* `addi.l #4,%a2` **não existe** → `addq.l #4,%a2` (ADDQ/ADD aceitam An, ADDI/ORI não).

### 7.4 Bateria V47 (todas com `roms_v45gfx`)

| teste | resultado |
|---|---|
| `mame_v40_flick.lua` + `v43_flick.py` (painel, 140 q) | **0/140** (`fk47`) |
| `mame_v44_mflick.lua` aba TREINO/DUMMY/MISC (60 q × 3) | **0/60 fora nas 6 regiões**, MENU ESTÁVEL (`mf47`, `mf47b`, `mf47c`, `mc47`) |
| menu aberto **em luta real** | **0/60 fora** (`mc47`) |
| `mame_v40_engine3.lua` MED | **45/55** (controles 45/54), DEC 0/900, luta 900/900, PREV 34 (`med47`) |
| `mame_v40_stress.lua` 4000 q | fora=0 **VIVO** (`st47`) |
| `mame_v40_repro.lua` | stuck=0 resets=0 **VIVO** (`rp47`) |
| `mame_v40_dark.lua` | `SHA[ffff×8]` idêntico a `dk_v44fix` (`dk47`) |
| `mame_v46_mhud.lua` / `v46_prec2.py` (caixas) | razões de borda equivalentes (EMPURRÃO 87/90 vs 77/80; GRAB-chão 67/67 top) (`p47` vs `p46`/`p44`) |
| `mame_v47_ghost.lua` (**sonda nova**) | **GHOST VIVO**: `st=1 gravando len 25→75 banner=1`, `st=2 tocando pos 28→68`, toque simples → `st=0`, regravar → `st=1 len=35`; **idêntico ao V44**, PREV 34 vs 113 (`gh47`, `gh44`) |
| `tools/v47_ab.py` (painel, 140 fotos faixa x20..330 y38..92) | 104 px já diferiram, **0 px em ≥80% dos quadros, 0 px em todos** → sem diferença estrutural |
| `tools/v47_proof.py` (azulejos × tiles nativos) | **IDENTICO** (0 px) |
| `tools/v47_barruler.py` (barras pareadas por `med=`) | `med=0` padrão por coluna **difer=0**; demais valores não coincidem porque a cena real tem RNG e os medidores avançam em tempos diferentes — as barras estão cobertas pela faixa do A/B acima |

**A sonda de ghost antiga era quebrada**: `mame_v21_ghost43.lua` usava nomes de porta
inexistentes (`IN1` só tem botões 4..6) e estourava `attempt to index nil (field 'f')`,
devolvendo `st=0` para **todos** os chips — por isso o “nada mudou” da V46 era vazio de
evidência. `reversal_impl/mame_v47_ghost.lua` usa os nomes reais (`IN0` = joystick + botões
1..3, `IN1` = botões 4..6, `IN2` = `Coin 1`, `1 Player Start`, `2 Players Start`).

**Por que pokear o medidor não serve de teste**: escrever `GH20_P2M 0xff301c` ou as fontes
nativas `0xff88aa/0xff88ac` **não move a barra nos dois chips** (a sombra só acumula quando o
jogo vê um hit real). A varredura válida precisa de cena real — `mame_v47_bars.lua` anda para
dentro, jabs a cada 16 q e fortes ocasionais (140 fotos, `p2st=0E`, med 0..8, d≈88).

### 7.5 Corrigidos no builder (patch 60)

1. comentário `/* */` dentro de Python → `#`;
2. concatenação `_OLD_LOOP47/_NEW_LOOP47` precisava de `+` explícito entre linhas;
3. regex das linhas de etiqueta tinha de aceitar **y de 2 ou 4 dígitos**:
   `^\s+\.word 0x[0-9a-f]{4},0x[0-9a-f]{2,4},0x8[0-9a-f]{3},0x[0-9a-f]+$` → 53 linhas ✓;
4. base do espelho movida `0x007093C8` → `0x00709398` (a tabela encolheu).

### 7.6 Prova do PACOTE (não só do chip injetado) — e uma descoberta séria

Todas as sondas injetam o chip em `0x380000` antes de medir. Isso prova o código, mas **não
prova o arquivo que vai para a placa/kit**. Ao rodar o mesmo roteiro **sem injeção**
(`reversal_impl/mame_v47_zip.lua`), descobri o seguinte:

* O driver `ssf2xjr1d` do MAME 0.264 carrega **7 ROMs de programa**
  (`sfxjd.03c @0x000000`, `04a @0x080000`, `05 @0x100000`, `06a @0x180000`, `07 @0x200000`,
  `08 @0x280000`, `sfxd.09 @0x300000`) — **não existe ROM10 no driver**. O espaço
  `0x380000..0x3FFFFF` fica zerado, e por isso o jogo "de zip" nunca abre a luta: o hook da
  ROM3 salta para zeros.
* É exatamente para isso que o kit do Massao tem `ferramentas\v18i_loader.lua`: ele lê
  `chips\ssf2xjdi_training.10` e escreve em `0x380000` (com verificação de
  `0x4eb9` na origem e `0x4ef9` em `0x782a0`). Na placa real o soquete 10 já está no barramento.
* Montei o kit-fantasma `/tmp/kit47` com a **estrutura exata do kit** (`roms\ssf2xjr1d.zip`,
  `chips\`, `ferramentas\` com o loader do kit acoplado à sonda) e rodei:
  `V18I_ROM10_LOADED bytes=524288 endereco=0x380000 hook_rom3=0x782a0`,
  `LUTA 3457`, `shots=140 HUD=1 estado=000a`, **`PREV=34`**, flicker **0/140**, e a banda do
  painel **100 % idêntica pixel a pixel** à corrida injetada `fk47`
  (`reversal_impl/qa/v37/v47-kit-vs-injetado.png`).

Consequência prática para a entrega: além dos 5 arquivos que mudam, o `COMO_INSTALAR.txt`
agora diz para substituir **`roms\ssf2xjr1d.zip`** e **`chips\ssf2xjdi_training.10`** (é esse
que o `.bat` carrega) — trocar só os arquivos soltos do zip não adianta nada no kit.
