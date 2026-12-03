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
