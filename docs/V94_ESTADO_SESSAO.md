# Estado da sessao 2026-12-11 (V94/V95) — registro para nao perder nada

Entrega vigente continua **V91 `063E2518`**
(`delivery/v91_rom10_caixas_zero/ssf2xjdi_training.10`). Nenhuma sonda desta
sessao foi entregue.

## 1. Cinto de medicao

* `tools/v93_med.sh <chip> <lbl> [...]` — uma tag por (chip,rodada,fase);
  `V93_RODADAS`, `V93_FASES`, `V93_STATS=1` (anexa a linha `V86` no log da fase).
* `tools/v94_dump.sh <fase> <chip> <lbl> [...]` — prova de CONTEUDO do pool no
  instante do desenho (`V86_DUMP=1`), ~30 s por chip, saida `/tmp/v94_dump.log`.
* As linhas `V86` / `RES` / `MARK` ficam em
  `reversal_impl/qa/v37/<tag_sanitizada>.log`; sanitizacao de `v54_med.sh` corta a
  tag em `#`, vira o sufixo em `-` e depois `-`->`_`
  (ex.: `v55#i123_ctrl_0100` -> `v55_i123_ctrl_0100.log`).
* **SEMPRE** olhar `reversal_impl/qa/v51med/<tag>.mame.log` atras de `[LUA ERROR]`
  antes de confiar numa medicao.

## 2. Ablacoes DIAG na fase (3 rodadas identicas, `/tmp/v93_diag_fase.log`)

| ablate | 0100 | 1100 |
|---|---|---|
| ctrl | 42 | 43 |
| d1 (laco sem escrever) | 42 | 43 |
| d2 (pula `.v86_key` + 7 `cmp.l`) | **41** | 43 |
| d32 | 42 | 43 |
| d63 (modulo todo fora) | **41** | **42** |

Leitura: em 0100 o quadro extra esta na CHAVE; em 1100 nenhuma ablate parcial mexe
— so d63 (43->42), ou seja o resto esta no caminho que d63 nao cobre.

## 3. Regua V93_STATS (3 rodadas, fases isoladas)

* ctrl: 0100 = 42 (`exato=1088 desloca=72 miss=8 stores=10`, nrec 40/40,
  rec=233 til=59648); 1000 = 41 (rec=187 til=47872); 1100 = 43 (rec=267 til=68352)
* zd: 0100 = 41 (rec=195); 1000 = 41; 1100 = 43 (rec=229)
* slim: 0100 = 42; 1100 = 42 (3/3)
* piso 0000 = 41, rec=153, til=39168

A cache NAO piora com o painel ligado (miss=8 em todas as fases). O ganho do ZD nao
aparece no 1100 porque la faltam ~2 degraus, nao 1.

## 4. RETRATACAO: o ZD e truque (pool nao persiste)

`tools/v94_dump.sh` mede o conteudo do pool em `register_frame_done`
(instante do desenho). Banco B: def `141d1768/80`, **zd `3c291d34/40`**,
slim `c7bedaba/78` (0100) e `c92d0931/79` (1100); `MARK hi=879` (def) vs
`hi=839` (zd). Com ZD metade dos registros desaparece da fila => as caixas de um
lutador param de ser desenhadas.

**Consequencia geral:** toda a familia "nao escrever" (RAW, FORCE, OFF, ZD) mediu 41
porque parou de desenhar, nao porque economizou. **ZD esta morto.**

## 5. Atribuicao de custo por fase (2 rodadas)

* `1101` (pula geometria + escrita) = **41** no ctrl e no slim => todo o custo das
  caixas esta em geometria+escrita; hook, gate e fila nativa nao custam nada.
* `1110` (pula `.v38_pal`) = **42** no ctrl => a chamada da paleta custa um quadro
  no caso combinado.

## 6. V95 `GH_V95_PALDIV` (paleta periodica) e a grade do 1100

`tools/v95_patch.py` + `tools/v95_build.sh <saida> [SLIM] [ZD] [PALDIV] [SPIN]`
(gate `063E2518` OK). Chama `.v38_pal` 1 a cada N quadros, so com HITBOX ligado,
menu fechado, luta (`0xff8008==0x000a`) e `GH_V38_EST != 0`; semente
`move.b #1,GH_V95_PALCNT` (RAM `0xff7a3c`) no bloco de 1a passada.

Chips: p2 `268936EA`, p4 `60E718ED`, p8 `EC3B44E3`, p16 `2EF2FABE`, p32 `70108045`,
sp8 (SLIM+8) `3397CF73`, sp16 `F15E712E`, slimp4 `BF4B937D`.

Grade fase 1100 (2 rodadas, identicas): ctrl 43 | **slim 42** | **p4 42** |
**p8 42** | **p16 42** | p32 43 | **sp8 42** | sp16 43. Em 0100 todos = 42.
Tres rotas independentes para 42 no combinado; nenhuma chegou a 41; os cortes NAO
somam.

## 7. Layout real verificado

* `BANCOS = {0x700000, 0x708000}`; no build entregue a fila inteira do jogo mora no
  **banco 1** (`MARK b0 nz=0 | b1 hi=879`); os registros do overlay estao em
  **0x709900** (V86HASH "B"); **0x701900 ("A") fica zerado sempre**.
* Cache geometrico em RAM `0xFF7100` / `0xFF7470` (+44 nrec, +46 assinatura a5xx).
* `azulejos()` varre os 1024 registros dos dois bancos somando nao-zero de `attr`
  (+6) e pixels `(nx+1)*(ny+1)`.

## 8. Pendencias desta perna

1. `tools/v95_foto.sh` (escrito, **nunca executado**): captura deterministica com
   `-aviwrite` + ffmpeg em quadro exato. Validar `-video soft -window` sob Xvfb
   `:83` nao travar no start.
2. Validar IMAGEM dos candidatos a 42 no 1100: **slim** (por que 78/80 registros?) e
   **p8/p16** (conferir as 6 cores; risco = canetas velhas durante fade/KO).
3. Se nao houver 41 honesto no 1100: atacar ciclo no caminho quente na ordem —
   (a) encolher os `movem` da entrada e de `.v38_pal`; (b) `.v86_t_cp` com
   autoincremento puro / `movem`; (c) assinatura crua de 8 longs antes de `.v86_key`
   com fallback integral quando a amarela estiver no cache.
4. Antes de qualquer outra medicao: snapshot + commit + push.

## 9. Comandos

```
bash tools/v95_build.sh <saida> [SLIM] [ZD] [PALDIV] [SPIN]   # gate 063E2518
bash tools/v93_build.sh <force> <saida> [halfsh] [never] [off]
bash tools/v94_diag.sh <DIAG> <saida>
V93_RODADAS=3 V93_FASES="0100,1100" V93_STATS=1 bash tools/v93_med.sh <chip> <lbl> ...
bash tools/v94_dump.sh <fase> <chip> <lbl> [<chip> <lbl> ...]
bash tools/v95_foto.sh <chip> <lbl> [nfase]
bash tools/v91_rodada_real.sh <chip> nome              # relativo, nao absoluto
cp /home/ubuntu/trainingssf2x/src/asm/modules/v37_boxes.inc tools/v37_boxes.inc
```

Chips em `/tmp`: `chk_def.bin` `063E2518`, `chip_v94_slim.bin` `B213C510`,
`chip_v94_zd.bin` `DBCFF43F` (morto), `chip_v94_sz.bin` `D5B4595D`,
`chip_v93_h10.bin` `2F57D1B1`, `chip_v93_h10.bin` e os 8 chips V95 da secao 6.

---

# RETORNO DA SESSÃO (mesmo dia, depois do resumo) — V96 e a chave

## Sonda de conteúdo validada e ampliada

* **Determinismo provado**: duas rodadas do MESMO chip (`063E2518`) na fase 0100
  dão `V86HASH B=141d1768/80` e `V86ACC pool_acumulado=d4e56530` idênticos.
  A sonda é oracle de conteúdo, não ruído. (Arquivo: `tools/v94_dump.sh`.)
* Novas linhas na sonda (`reversal_impl/mame_v48_engine4.lua`): `V86NZ`
  (amostras, `nzB_min`, `nzB_soma`, `cheios` = quadros com os 80 registros),
  `V96ST` (destino/validade/saltos do ZD2) e `V86S` (hash POR QUADRO, env
  `V86_SEQ=1`, para diff quadro a quadro entre chips).
* Consertado digitação que eu mesmo introduzi no hash (`429494967296`), que teria
  quebrado a comparação com as assinaturas antigas.

## Tabela de conteúdo (fase 0100, 120 amostras)

| chip | CRC32 | B final | nzB_soma | cheios | ACC |
|---|---|---|---|---|---|
| def (entrega) | `063E2518` | `141d1768/80` | 9360 | 117 | `d4e56530` |
| zd (morto) | `DBCFF43F` | `3c291d34/40` | 6440 | 58 | `bb3f1e34` |
| slim | `B213C510` | `c7bedaba/78` | 9242 | 54 | `52114588` |
| **zd2 (V96)** | **`10F29E7E`** | **`141d1768/80`** | **9360** | **117** | `b3c4cdc8` |

⇒ **ZD2 é completo em todo quadro amostrado** (mesma soma e mesmos 117 quadros
cheios do controle, mesmo hash final). O `ACC` diferente é diferença posicional
transitória, não caixa ausente; o diff quadro a quadro (`V86S`) está marcado
para confirmar.

**VEREDITO DO DIFF POR QUADRO (mesma sessão, `tools/v96_seq.sh`)** — a frase
acima está superada. Quadro a quadro, o zd2 **alterna** `141d1768` (igual ao
controle) com `208c1e78` (conteúdo velho) do quadro ~40 até o fim, MESMO EM PÉ,
com `nzB=80` nos dois tipos de quadro. Pular a escrita corrompe um dos bancos a
cada dois quadros: a premissa "os registros do quadro anterior ainda valem no
destino de agora" é falsa no banco em exibição. **ZD2 vai para a prateleira
junto com o ZD.** Isso fecha a pergunta "por que pular escrita não comprou
quadro": a escrita não é o gargalo **e** não pode ser pulada — tem de acontecer
todo quadro.

## ZD2 (V96): honesto, e NÃO compra quadro

3 rodadas, fases isoladas: `0000` 41, `1000` 41, `0100` **42**, `1100` **43** —
idêntico ao controle em MED, rec e til. `skips=1088` de 1200 blocos-quadro (91%),
`st1=701900/40/0xa5`, `st2=701a40/40/0xa5`, `coll=0`.

⇒ **A escrita dos registros não é o gargalo.** O que valia quadro na ablação d2
era a CHAVE (`.v86_key` + 7 `cmp.l`), e d2 é desonesto por construção: o próprio
fonte diz "assume acerto com delta zero (desenha os registros gravados na posição
de quando foram gravados)" ⇒ caixa congelada, não caixa certa.

## Por que o ZD perdia 40 registros e o ZD2 não

O destino do bloco 2 é `base + n1*8`. O ZD pulava a escrita sempre que delta=0,
inclusive quando a base/contagem tinha se movido — nessas quadros o destino novo
nunca foi escrito ⇒ zeros ⇒ 40 registros. O ZD2 compara destino e contagem antes
de pular ⇒ nunca escreve em buraco. Ou seja: **a guarda de destino é o que separa
"não escrever" de "apagar caixa"**.

## Calibragem de orçamento (em andamento)

Chips `GH_V88_SPIN` queimam ciclos no caminho do desenho para descobrir quantos
ciclos valem um quadro. Medido (2 rodadas idênticas, fases 0100/1100,
`job_sBE2s9os`):

| chip | CRC32 | 0100 | 1100 |
|---|---|---|---|
| ctrl | `063E2518` | 42 | 43 |
| sp350 | `898376C2` | 42 | 44 |
| sp1000 | `65F52847` | 43 | 43 |
| sp2500 | `F0C01410` | 44 | 46 |

⇒ na fase 0100, **350 ciclos não compram nada e 1000 compram um quadro**: a
folga do quadro 0100 é menor que ~900 ciclos. Em 1100 o sinal é sujo (sp1000
repete o ctrl), porque lá o estouro já veio de outro lugar (paleta/menu).

## V97 — bypass HONESTO do cache (a sonda que decide)

Escrita é obrigatória e não custa; a chave custa (d2=41 pula chave+`cmp.l` e
ganha o quadro). Então o experimento decisivo é **pular a chave sem trapacear**:
`GH_V97_FMISS` (`tools/v97_patch.py`, `tools/v97_build.sh <saida> [FMISS]
[PALDIV] [KEY] [SPIN]`, gate `063E2518` ✓):

* `fM1` `6A1AD73D` — `.v86_try` cai sempre em `.v86_t_miss` **sem montar KBUF e
  sem os 7 `cmp.l`**: rebuild todo quadro (caixa sempre fresca = honesto);
  espelho `.v86_store` continua rodando.
* `fM2` `51DEA78C` — fM1 **sem espelho**: caminho original puro
  (`.v37_lutador`×5), zero cache, zero escrita de cabeçalho.
* `ck` `684DBEC6` — `GH_V88_KEY=1`: chave crua `.v88_ck` (sem KBUF, sem laço de
  comparação, sem leitura de ROM no caminho rápido), NREC=100 porque o cabeçalho
  de 68 B empurraria o bloco P2 para cima de `GH_V87_R3`.

Leitura esperada: se `fM1`/`fM2` = 41 em 0100 ⇒ o cache inteiro (chave+cmp+
espelho) É o quadro perdido e a V97 final é "nunca usar cache" (mais simples e
mais honesto que qualquer otimização da chave). Se os dois = 42 ⇒ o rebuild
também pesa e o alvo passa a ser a emissão `.v46_*` e os `movem` da entrada.
Medindo em `job_vrVe0vJK` (3 rodadas × 0100/1100, ctrl incluso).

## Custo real conhecido da chave

`.v86_key` tem ~110 instruções no caminho vivo (as correntes de shift de K0 e K6,
o gate da amarela com endereço calculado, dois ranges de ROM, o `move.b` do
empurrão). Desperdício identificado: `GH_V86_KBUF+32..+35` é escrito byte a byte
e logo sobrescrito pelo `move.l %d0,GH_V86_KBUF+32` de K6 — 4 writes inúteis por
quadro. Próximas sondas honestas: comparar os campos CRUS contra o bloco com
saída antecipada (sem montar KBUF), e encolher os `movem` de entrada/`.v38_pal`.

## Chips V96 prontos

| knob | CRC32 | arquivo |
|---|---|---|
| ZD2 | `10F29E7E` | `/tmp/chip_v96_zd2b.bin` |
| ZD2+PALDIV4 | `183692AD` | `/tmp/chip_v96_zp4.bin` |
| ZD2+PALDIV8 | `D9EB8B4B` | `/tmp/chip_v96_zp8.bin` |
| ZD2+PALDIV16 | `8120BEC6` | `/tmp/chip_v96_zp16.bin` |

Git: `3144c92` pushado (probe nova, V95/V96, docs). Entrega segue **`063E2518`**.

---

# PERNA V99/V100 (mesma sessão) — o quadro é o REBUILD

## Medidas novas (cinto B, fases isoladas, rodadas idênticas)

| chip | CRC32 | 0100 | 1100 | honesto? |
|---|---|---|---|---|
| ctrl | 063E2518 | 42 | 43 | sim |
| **INLINE (V99: chave fundida, sem KBUF no acerto)** | **B0FADAFF** | 42 | 43 | sim |
| INLINE+PALDIV8 | 9F58044F | 42 | **42** | sim |
| INLINE+skip porteiros (SKIP&1) | 517AA2DD | 42 | - | sonda |
| INLINE+skip K1..K4 (SKIP&2) | B87AEE48 | 47* | - | (*d3/d5 lixo→miss total) |
| INLINE+delta-forçado zero (SKIP&8) | 3E5DFADC | 42 | - | não |
| INLINE+skip bbox/pack (SKIP&16) | 58294D22 | 42 | - | meio-tela sim |
| INLINE+8+16 (SKIP&24) | 6C5D53E7 | 42 | - | não |
| fM1/fM2 (rebuild todo quadro) | 6A1AD73D/51DEA78C | 48/47 | 48/47 | sim |
| ck (chave crua .v88_ck) | 684DBEC6 | 43 | 44 | sim |

## Síntese decisiva

- INLINE tem os MESMOS contadores do ctrl (exato=1088 desloca=72 miss=8 stores=10,
  rec=233 til=59648) e mesmo hash final B=141d1768/80, nzB_soma=9360, cheios=117.
  O diff por quadro diverge só nos quadros de transição de pose (32,35..38):
  reconstrução fresca vs espelho do cache — geometria do cache defasava 1 quadro.
- SKIP&8/16 não mexem no MED ⇒ nem o translado nem as conferências de bbox são
  o quadro. SKIP&1 também não.INLINE=42 e d2=41 ⇒ **o quadro são os ~8 REBUILDS
  da janela do pulo** (a pose muda de verdade; fm1=rebuild-todo-quadro=48 marca o
  custo unitário ~2800 ciclos: +7 MED com ~600 rebuilds ⇒ ~8 rebuilds = +1).
- Consequência: para 41 honesto tem que restar ~1 reconstrução por pulo. O caminho
  é **cache por PASSADA** (5 segmentos por lutador com carimbo da chave): numa
  mudança de animação, reconstruir só as passadas cujo carimbo divergiu; as
  demais são copiadas do espelho (cópia é provadamente grátis, d1/ZD2).
- Custo hoje por bloco: HDR=48 + 104 registros × 8 = 880 B em 0xff7100/0xff7470.
  Projeto de memória V100 SEM nova RAM: NREC 104→96 (BLK=48+96*8=816, P2 em
  0xff7440, fim 0xff7770 < buraco 0xff77f0 ✓), e carimbos de passada em
  GH_V86_HDR+48.. (5×(7 longs + word cnt)=160 B... CABE? 48+160+96*8=976 > 880-48.
  Alternativa: carimbo por passada = 2 longs (K0' com byte de golpe mascarado +
  misc) = 5×(8+2)=50 B → 48+50+96*8=870 ≤ 880 ✓).

## Instrumento V100 (em construção agora)

- Knob `GH_V100_PROBE` em tools/v37_boxes.inc (padrão 0; gate 063E2518 tem de
  continuar de pé): RAM no buraco 0xff77f0..0xff77fd (V96 morto, endereços são
  os mesmos mas só escritos com PROBE=1):
  MD=77f0 (byte: bit i = longo i da chave divergiu no miss; bit7=FLAG inválida),
  MFR=77f2 (word: misses no quadro), PP=77f4..f8 (5 bytes: máx de registros por
  passada), SNAP=77fa (long: snapshot de %d4 entre passadas).
- Lua (reversal_impl/mame_v48_engine4.lua, bloco V86_SEQ ~linha 307): com
  env V100_STATS=1 anexa ` md=%02x mfr=%d pp=a,b,c,d,e` na linha V86S e limpa
  MD/MFR via prog:write_u8/write_u16 a cada quadro amostrado.
- Pergunta que o probe responde: nos ~8 misses do pulo, QUAIS dos 7 longs mudam
  (só K0? K0+K5? K6 sozinho?) e quantos registros tem cada passada. Com isso o
  V100 final reconstrói só o necessário.

## Estado de arquivos

- tools/v37_boxes.inc = base + V92..V99 + probes SKIP&8/16 aplicados (gate ✓ com
  tudo zero). v99_build.sh aceita SKIP (5º arg). v99_skip_patch.py aplica os bits
  1/2/4; bits 8/16 entraram por edição direta (se o inc for restaurado do repo,
  REAPLICAR: python3 tools/v99_patch.py && python3 tools/v99_skip_patch.py &&
  editar de novo os bits 8/16 — ou commitar o estado atual primeiro).
- Git: último commit e02cf1d pushado ANDES dos chips V99; pendente commit com
  v99_patch/v99_skip_patch/v99_build/v96_seq + docs desta perna.
- Chips: /tmp/chip_v99_{in,in8,s1,s2,s4,s8,s16,s24}.bin.
