# V91 — o último quadro das caixas (piso provado) e os rótulos inteiros no painel

Chip desta entrega: **ROM10 CRC `063E2518`** (`delivery/v91_rom10_caixas_zero/`).
Controles usados na mesma janela: V90 `6F04A141` (entregue), V89 `04208527`,
V86 `255D11D3`. Gate estrutural `D5AF5DF5` intacto; build default `04208527`
reproduzido; modo `v90` reproduz `6F04A141` byte a byte.

## 1. MISSÃO 1 — o quadro das caixas: o que foi medido e por que ele não caiu

> **RETRATAÇÃO (2026-12-11, `docs/V93_FILA_E_CURVA.md`).** O cinto de medição
> reaproveitava `cfg$tag`/`nvram$tag` de execuções anteriores, e isso desloca a
> fase `0000` em 1 MED e o `rec` em +8.  A linha da V86 abaixo **estava errada**
> (o real é 41/44/42/45) e as atribuições de §1.1/§1.2 à chave de pose **não se
> sustentam**: com o harness limpo, `DIAG=2` (`B9658F65`) e `DIAG=56` (`21DAE5FE`) dão 42,
> e a sonda que impede o rebuild (`GH_V93_FORCE`, `75922F16`) também dá 42.  A
> substituta ("o quadro é a contagem de registros: ~20 = grátis") **caiu no dia
> seguinte**, quando se descobriu que a tag precisava ser isolada por FASE e não só
> por execução (`tools/v93_med.sh` reescrito): com 3 rodadas, 10/20/40/80 registros
> dão todos 42.  O piso 42 permanece e o único corte que funcionou até aqui foi
> `GH_V94_ZD` (não reescrever o que não se moveu): 0100 = 41 em 3/3 rodadas.  Ver
> `docs/V93_FILA_E_CURVA.md` §1-§4.

Estado medido hoje, Boxer (id 10), pulo neutrality, MED = quadros até o primeiro
frame em que `0xFF87C9` volta a ser par:

| chip | 0000 nada | 1000 só HUD | 0100 só caixas | 1100 HUD+caixas |
|---|---|---|---|---|
| V86 `255D11D3` (linha corrigida em 2026-12-11) | 41 | 44 | 42 | 45 |
| V90 `6F04A141` (entregue) | 41 | 41 | 42 | 43 |
| **V91 `063E2518` (esta)** | 41 | 41 | 42 | **42** |

Ou seja: o HUD passou a custo zero **também junto com as caixas** (§3), e sobrou
exatamente **um quadro**, que é o das próprias caixas (fase `0100` = 42 em todos
os chips com o cache ligado). Esse quadro não caiu nesta sessão; abaixo o que foi
provado sobre ele, para a próxima iteração não redescobrir o mesmo.

### 1.1 A chave v2 (`GH_V88_KEY=1`, "ponteiro de animação antes dos ids") LIGA, mas é PIOR

A nota da sessão anterior (`docs/V90_HUD_TODOS_PERSONAGENS.md` §9) dizia que a
variante v2 nunca entrava em `.v88_fill` — `GH_V86_STAT` lido todo zero, MED
`41/41/46/47`. **Isso era artefato do cinto de medição, não do fonte.**
`tools/v88_diag.sh` sobe o runner com `jogo.sh start 300 1 0`, isto é, **HITBOX
desligada**: sem hitbox o módulo `.v86_um` nunca é chamado, então nenhum
contador do cache se move e a MED sai igual à do cache desligado. Refeito com
`tools/v91_build.sh` + `tools/v91_probe.sh` (mesmo caminho da entrega,
`GH_V90_CHAR=1`, **com HIT=1** e os dois lutadores mexendo antes da leitura):

| chip | exato | desloca | miss | >64 | overflow | stores |
|---|---|---|---|---|---|---|
| `9A618905` (KEY=1, rótulos 8) | 4331 | 4011 | 80 | 0 | 0 | 82 |
| `6F04A141` (V90, KEY=0) | 2256 → 4404 | 1681 → 3829 | 57 | 0 | 0 | 59 |

A chave v2 acerta, desloca e grava. Só que a MED piorou:

| chip | 0000 | 1000 | 0100 | 1100 |
|---|---|---|---|---|
| `9A618905` KEY=1, rótulos 8 | 41 | 41 | **43** | 44 |
| `6D45B803` KEY=1 + rótulos 10 | 41 | 41 | **44** | 44 |
| `6F04A141` controle | 41 | 41 | 42 | 43 |

Motivo: **o ponteiro do frame de animação muda quase todo quadro durante o
pulo.** Comparar o ponteiro primeiro (`move.l 0x1a(%a6)` contra o valor salvo)
quase nunca acerta; cada quadro cai no ramo lento, que lê os dois longwords da
ROM (`8(%a3)`/`c(%a3)`), compara os ids e ainda escreve o ponteiro novo no
cabeçalho do bloco. É mais trabalho por quadro do que o `jsr .v86_key` + sete
`cmp.l` da chave atual. **A rota (a) do briefing ("ponteiro primeiro") está
morta por medida.**

### 1.2 O que o quadro custa, então

As ablações da V88 (`docs/V88_CAIXAS_ZERO.md` §3, chip `505B413A`) já tinham
mostrado: pular a chave inteira dá 41; tirar **uma** peça (escrita do cache,
`add.l` da cópia, leitura da ROM, leitura dos quatro porteiros, conferência do
translado) dá 42 em cada; tirar **as três juntas** (`GH_V88_DIAG=56` = não lê
ROM, não lê porteiros, não confere translado) dá **41** mantendo a cópia
`move.l/add.l/move.l` e as 80 caixas desenhadas. O spin calibrado (+1800 ciclos
= nada, +5400 ciclos = +1 MED) fixa o valor de um quadro em ~5,4 mil ciclos: o
caminho quente da chave está ~meio quadro acima do limiar e cada uma das três
peças vale ~1,5–2 mil ciclos por quadro.

Conclusão para a próxima sessão — o único caminho que sobra é **tirar as três
leituras do caminho quente sem quebrar a semântica**, não reordená-las:

1. **ROM**: os ids da pose precisam chegar em RAM já combinados (rota b/c). No
   rebuild (`.v86_store`/`.v88_fill`) assar, além dos registros, os dois longs
   `code`+`nx/ny` prontos por caixa em uma tabela do bloco; o caminho quente
   passaria a comparar dois longwords da RAM do ator (`0x1a`, `0x34`) contra o
   salvo e **não tocar a EPROM de programa**.
2. **Porteiros (`0x143`, `0x181`, `0x1a1`, `0x1bf`)**: eles só mandam em dois
   registros (grab chão / grab ar). Ler os quatro uma vez por rebuild, guardar o
   resultado num long do cabeçalho e conferir esse long por quadro.
3. **Translado**: as quatro conferências assinadas do bbox viram uma margem
   assinada calculada no assar (`mín(x)-ESQ`, `máx(x)-ESQ`, `mín(y)`, `máx(y)`)
   e dois `cmp.w` por quadro; dx/dy já vêm do delta cru
   (`posx_now - posx_salvo`, `base_y_salvo - base_y_now`), sem `sub.w ESQ`,
   `addi.w #239` e `add.w TOP`.

Com isso o quente seria: ler 4 longs do ator (ponteiro, `0x34`, `0x64`, `0x68`),
2 `cmp.l` de ids assados, 2 `cmp.w` de margem e a cópia. Estimativa: ~700
ciclos/lutador/quadro contra os ~2 400 de hoje — folga suficiente para os
1 400 ciclos que faltam. Enquanto isso não for medido, **o piso provado das
caixas continua 42** e a ROM recomendada para quem só quer 41/41/41/41 é a V86.

## 2. MISSÃO 2 — rótulos inteiros: célula de 9 glifos, nomes do catálogo

`tools/v87_hud_zero.inc` ganhou o knob de montagem `GH_V91_LN` (8 = V90 entregue,
9 e 10 = célula larga). Com 9 ou 10 o layout fica simétrico: rótulos 0,1,2 em
`GH_V87_LAB0` e 3,4,5 em `GH_V87_R2`, cada rótulo com `GH_V91_LN` registros de
8 B. Teto geométrico = 10 glifos: `0x66 + 10*8 = 0xB6` contra o número em
`0xBE`, e `0xCE + 80 = 0x11E` contra o número em `0x124` — com 11 colaria no
número. Nada foi movido: alinhamento das quatro colunas, passo de linha
(0x0c) e cor/fonte do menu de treino ficaram como foram aprovados.

Custo medido (Boxer, duas rodadas por chip, controle na mesma janela):

| célula | registros do bloco | 1000−0000 | 0100 | 1100 |
|---|---|---|---|---|
| 8 glifos (V90) | 92 | 0 | 42 | 43 |
| **9 glifos (V91)** | **98** | **0** | **42** | **42** |
| 10 glifos | 104 | 0 | 42 | **44** |

- **9 glifos é o layout que fica em custo zero**: `1000 = 41` (painel sozinho não
  custa nada) e, o que a V90 não conseguia, `1100 = 42 = 0100` — o painel junto
  com as caixas voltou a não acrescentar nada. Medido duas vezes (`c9r3`,
  `c9r4`) contra o controle dando 43 duas vezes (`c0r3`, `c0r4`) na mesma janela.
  `rec` 153/187/233/267, `til` 39168/47872/59648/68352 e `PLOW` 0/0/80/80 ficaram
  **idênticos ao controle registro a registro**, então o ganho não veio de
  desenhar menos: as caixas continuam sendo as mesmas 80 caixas.
- 10 glifos (nomes com espaço: `SONIC BOOM`, `FLASH KICK`, `KNEE PRESS`)
  **custa um quadro** na fase combinada (44, reproduziu em três rodadas) — ficou
  de fora da entrega por isso. A tabela continua gerada (`PAINEL10`) e montar o
  chip é `LN=10 bash tools/v91_build.sh <saida> 0 0 0 104 1 10` (CRC `E8F6A266`).

Os nomes vêm do `move_family` de `reversal_base/CATALOGO_REVERSAL.json` — o
mesmo catálogo que gera `tools/rev_catalog_v11.inc`; `tools/v90_hud_chars.py`
monta as três tabelas (`PAINEL8`/`PAINEL9`/`PAINEL10`) com assert cruzado de que
as **famílias não mudaram** entre as larguras, então trocar a largura não troca
o que o número mostra. O que não coube em 9 é abreviado em limite de sílaba.

| id | lutador | rótulos de 8 (V90) | rótulos de 9 (V91) |
|---|---|---|---|
| 0 | Ryu | HADOKEN SHORYU TATSUMAK REDHADOU SHINKHAD | HADOKEN SHORYUKEN TATSUMAKI REDHADOU SHINKHADO |
| 1 | E.Honda | FLYHEADB BUTTDROP DBLHEADB HANDS OICHTHRO | FLYHEADBT BUTTDROP DBLHEADBT 100HANDS OICHTHROW |
| 2 | Blanka | ROLLING VERTROLL ELECTRIC RAINBOWR SHAVEROL | ROLLING VERTROLL ELECTRIC RAINBOW SHAVEALL |
| 3 | Guile | SONICBOO FLASHKIC DBLSOMER | SONICBOOM FLASHKICK DBL SOMER |
| 4 | Ken | HADOKEN SHORYU TATSUMAK CRAZYKCK | HADOKEN SHORYUKEN HURRICANE CRAZYKICK |
| 5 | Chun-Li | SPINNING HYAKURET KIKOUKEN UPKICKS SENRETSU | BIRDKICK HYAKURETS KIKOUKEN UPKICKS SENRETSU |
| 6 | Zangief | SPINPILE BEARGRAB LARIAT FINALATM BANISHFL | SPINPILED BEARGRAB LARIAT FINALATOM BANISHFL |
| 7 | Dhalsim | YOGAFIRE YOGAFLAM YGATELEP YOGABLST | YOGAFIRE YOGAFLAME YOGATELEP YOGABLAST |
| 8 | Balrog | PSYCHOCR SCISSORK HEADSTMP DEVILREV KNEEPRES | PSYCRUSH SCISSOR HEADSTOMP DEVILREVS KNEEPRESS |
| 9 | Sagat | TIGERSHT TIGERUPP TIGERLOW TIGERKNE | TIGERSHOT TIGERUPP TIGERLOWK TIGERKNEE |
| 10 | Boxer | (digrafos assados, inalterados) | G.STRAIG G.UPPER HEADBUTT STRAIGHT UPPERDAS |
| 11 | Vega | CRYSTFLS WALLDIVK BACKFLIP FLIPKICK IZUNAROL | CRYSTAL WALLDIVE BACKFLIP FLIPKICK IZUNAROLL |
| 12 | Cammy | CANNONSP SPIRALAR SPINKNUK SPINDRIV HOOLIGAN | CANNONSPK SPIRALARR SPINKNUCK SPINDRIVE HOOLIGAN |
| 13 | T.Hawk | TOMAHOAK MEXTYPHO DBLTYPHO | TOMAHAWK TYPHOON DBLTYPHO |
| 14 | Fei Long | REKKA FLAMEKIC REKKASIN CHICKWNG | REKKA FLAMEKICK REKKASINK CHICKWING |
| 15 | Dee Jay | SOBATKIC MACHGUNN AIRSLASH JACKKNIF SOBATCAR | SOBATKICK MACHGUN AIRSLASH JACKKNIFE SOBATCAR |

Correção de conteúdo aproveitada: na V90 o slot 2 do Ken dizia `TATSUMAK` para a
família `0x02`, que no catálogo do Ken é **Hurricane Kick** — passou a
`HURRICANE`. (Tatsumaki é do Ryu; o catálogo tem razão.)

## 3. Gates e provas

Todos lidos, nenhum inferido. Pasta: `delivery/v91_rom10_caixas_zero/`.

| prova | comando | saída lida |
|---|---|---|
| painel do Boxer (golden V89/V90) | `bash tools/v89_hud_check.sh /tmp/chip_v91_ln9.bin ln9` | `VEREDITO: OK`, `candidato: letrasASCII=0 digrafosAssados=8`, `golden: ... 7`, digrafos `c0b5 c06b c131 c171 c161 c141 c094 c120` (mesmo padrão da V90) |
| comparação byte a byte do despejo | cmp das 54 células da faixa do painel (`evidencia/dump_painel_V91_Boxer.txt` x `delivery/v90_rom10_hud_todos/evidencia/dump_painel_V90_gate.txt`) | `comuns 54  so V91 0  so V90 0` — **sem diferença** |
| painel por personagem | `bash tools/v90_hud_check.sh --cmp <dump> <id>` | id0 Ryu `VEREDITO: OK` (47 células esperadas, 59 no despejo); id6 Zangief e id12 Cammy estavam `REPROVADO` por **dois bugs do gate**, não do chip (ver §4) — corrigidos, agora batem |
| MED Boxer | 4 rodadas emparelhadas, controle na mesma janela | V90 `41/41/42/43` quatro vezes; V91 `41/41/42/42` três vezes; LN10 `41/41/42/44`; KEY=1 `41/41/43..44/44` |
| MED por personagem | id0 e id3, mesma janela | Ryu V90 `40/40/41/41` → V91 `40/39/41/41` (DELTA 0 → −1); Guile V90 `42/43/42/43` → V91 `42/42/43/43` (DELTA +1 → 0). `rec` do HUD 157→162 (Ryu) e 189→191 (Guile) = os glifos a mais entrando; `til` 40192→41472 e 48384→48896. Uma rodada cada: Ruim é o número, não o chip |
| fotos (texto visto) | `tools/v90b_char_shot.sh` | Boxer: `G.STRAIGHT 2 STRAIGHT 2` / `G.UPPER 2 UPPER DASH 2` / `HEADBUTT 0 SUPER 2` com `97` e `0/30 0`. Cammy: `CANNONSPK — SPINDRIVE —` / `SPIRALARR — HOOLIGAN —` / `SPINKNUCK — SUPER —`. Zangief: `SPINPILED — FINALATOM —` / `BEARGRAB — BANISHFL —` / `LARIAT — SUPER` |
| flicker | `bash tools/v83_flick_real.sh /tmp/chip_v91_ln9.bin` | VEREDITO: APROVADO (sem flicker, sem escurecimento, sem reset) |

## 4. Dois bugs de gate que foram corrigidos (e a pendência da caneta)

`tools/v90_hud_expect.py` reprovava painéis **corretos** por dois motivos,
ambos agora consertados e este é o motivo pelo qual o `REPROVADO` do id6/id12
não era do chip:

1. **caneta**: o filtro de atributos só aceitava `0x02/0x09`. Fora do Boxer os
   rótulos saem com a caneta da família (`0x1b/0x1d`) — visíveis na foto,
   invisíveis ao gate. Agora `PENS = (0x02, 0x09, 0x1b, 0x1d)`. **Fica a
   pergunta aberta**: a cor dos rótulos de Guile/Zangief/Cammy é a da linha de
   paleta 0x1b/0x1d, não a do Boxer; legível, mas não idêntica. Harmonizar é
   mexer em `gh_v87_fam_pen` (uma linha por família), sem custo de quadro.
2. **radix**: `cid = int(sys.argv[1], 16)` fazia `v90_hud_check.sh <chip> 12`
   comparar a **Cammy** com a linha do id **0x12 = 18**, que não existe → caía
   na linha 0 (Ryu). Agora decimal.

Medidor de super: o shot do Boxer desta rodada pegou `super=7f` no ator e o
slot SUPER mostrou **2** (número), enquanto Cammy/Zangief pegaram medidor fora
da faixa e mostraram **traço**. O `0x7f` fora da faixa continua sem mapeamento:
para o slot SUPER numerar sempre é preciso escolher o que desenhar quando
`0x020a` ≥ 100 (saturar em `99`+ ou dividir por 2 e mostrar meia-barra); é
decisão de produto, não de medida, e ficou pendente de propósito.

## 5. O que resta, na ordem

1. **Caixas a custo zero (fase 0100 = 42 → 41)**: só a rota §1.2 — assar ids +
   porteiros + margem de translado em RAM no rebuild e deixar o caminho quente
   com 2-3 `cmp.l`, sem ler ROM. As sondas `GH_V88_DIAG` (`tools/v88_diag.sh`,
   agora com HIT=1 em `tools/v91_probe.sh`) já separam as três peças; a
   ferramenta de contadores é `tools/v91_probe.sh <chip> <id> <tag> <frames> <nrec>`.
2. **Guile**: a V91 mediu `0100 = 43` para ele (controle 42) numa rodada. Se
   confirmar em duas rodadas, o DELTA das caixas por personagem não é uniforme
   e isso é informação útil para a rota 1 (o pulo do Guile tem outra duração).
3. **Caneta 0x1b/0x1d** e **medidor fora da faixa** (§4).
4. Baterias assíncronas (`tools/qa_v47_battery.sh all`) re-corridas na V91 se o
   próximo passo mexer no bloco de novo; nesta rodada o bloco mudou de tamanho
   (92 → 98) e o contrato de rastro (`GH_V37_PREV`) acompanhou pelo knob.

Ferramentas desta rodada: `tools/v91_build.sh` (7º argumento = LN),
`tools/v91_check.sh` (gates + fotos sequenciais), `tools/v91_probe.sh`
(contadores do cache com hitbox ligada), `tools/v90_hud_chars.py` agora gera
`PAINEL8`/`PAINEL9`/`PAINEL10` com assert cruzado de famílias, e
`tools/v87_hud_zero.inc` ganhou o knob `GH_V91_LN` (8 = caminho da V90
intocado; 9/10 = layout simétrico com cauda de cópia em `movem`).

## 12. Vereditos lidos da bateria 92 (chip 063E2518, sufixo 92)

| sonda | veredito |
|---|---|
| st92 | VIVO - n=4000 maxstuck=0 fora=0 estado=000a |
| rp92 | VIVO - stuck=0 resets=0 PREV=0 PLOW=0 |
| gh92 | GHOST VIVO - st_final=1 banner_visto=1 len=55 shots=7 |
| mf92 | MENU=1 estado=000a, 60 fotos, sem A621/A700 escrito |
| mc92 | MENU=1 estado=000a, 60 fotos, PLOW=0 |
| dk92 | 2400 quadros estado=000a, SHA sem escurecimento |
| fk92 | 140 fotos HUD=1 estado=000a |
| p92 | PLOW 72/88/80/96 (pool vivo nas 4 janelas) |
| med92 | 00=42 10=42 01=42 11=43 (harness de 900 quadros, nao comparavel ao oraculo V54) |

Rodada real (HUD=1 HIT=1, P2 atacando): foto `FOTO_V91_RODADA_REAL_P2_ATACANDO.png` lida
glifo a glifo - `G STRAIGHT 2 STRAIGHT 2 / G UPPER 2 UPPER DASH 2 / HEADBUTT 0 SUPER 2 0/50 0`
e caixas nas 6 cores com linha fina. Oraculo V54 emparelhado, 3 rodadas: 41/41/42/42
(controle V90 6F04A141 = 41/41/42/43).

## 11. Gates independentes (rodados pelo agente principal, sufixo 92, chip 063E2518)

Bateria completa com `pgrep -c -f 'mame ssf2xjr1d'` = 0 antes da leitura:

```
FIM-BATERIA-all
```

Rodada real (HUD=1 HIT=1, P2 atacando, Boxer id 0x0a): painel lido na foto como
`G STRAIGHT 2 STRAIGHT 2 / G UPPER 2 UPPER DASH 2 / HEADBUTT 0 SUPER 2 0/50 0`
e caixas nas 6 cores com linha fina - prova em `FOTO_V91_RODADA_REAL_P2_ATACANDO.png`.

## 13. Reprodução: qual comando gera 063E2518 (correção de 2026-12-10)

A nota de "build reproduzível" desta entrega estava desalinhada do script. A grade
completa rodadas hoje (KEY=0 DIAG=0 SPIN=0 CACHE=1, sempre por
`bash tools/v91_build.sh <saida> 0 0 0 <NREC> 1 <LN>`):

| NREC | LN=8 | LN=9 | LN=10 |
|---|---|---|---|
| 96 | 97083A91 | FE32BEC8 | 10FA39B6 |
| 100 | AAAEA508 | C3942151 | 2D5CA62F |
| 104 | 6F04A141 (V90) | **063E2518 (V91)** | E8F6A266 |

O chip entregue é portanto **NREC=104 com célula de rótulo de 9 glifos** — não o
default antigo do script (100/8, que dá `AAAEA508`). Os defaults de
`tools/v91_build.sh` foram corrigidos para 104/9: agora `bash
tools/v91_build.sh <saida>` reproduce `063E2518` byte a byte. Isso não é preciosismo
— todo candidato tem de passar pelo gate *"knob novo em 0 ⇒ 063E2518"* antes de
qualquer medição, e com o default errado o gate reprova chips inocentes (foi o que
quase matou a V92).

Confirmação de RAM com NREC=104 (que o memo da V92 usa): `BLK = 48 + 104*8 = 880 =
0x370`, bloco P1 em `0xFF7100..0xFF746F`, bloco P2 em `0xFF7470..0xFF77DF`, `GH_V87_R3`
em `0xFF7800..0xFF78DF` ✓, memo `0xFF7B00..0xFF7BFF` ✓, `GH_V86_KBUF` em `0xFF7D28` ✓.
