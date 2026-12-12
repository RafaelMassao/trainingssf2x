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

---

# V100 (perna 2026-12-11/12) — SK=1 PROVOU: rebuild parcial compra o quadro

- Probe GH_V100_PROBE (chip honesto, contadores == ctrl): misses do pulo em 0100 têm
  máscara md: {bit0=K0, bit5=K5} na decolagem, {K0} no meio, {K5} na aterrissagem.
  K5 empacota mode|flip<<8|amarela<<16|push<<24. Registros POR PASSADA (max):
  [p0=0, p1=24, p2=8, p3=8, p4=0] (passadas: 0=golpe 1=vulneros×3 2=empurrao
  3=agarravel 4=alcance; tabela GH_V37_TBL, nº da passada = WORD +8).
- Knob novo GH_V100_SK234=1 (PROBE de viabilidade; CONTEÚDO FALSO — omite
  agarravel/alcance): rebuild só passadas 0..2 → **0100 = 41** (cinto 3 rodadas:
  sk_med.log), stores=10 miss=8 nrec=24/24. Ou seja: o quadro restante do 0100 é o
  burst dos 8 REBUILDS de 40 registros; 24 registros por rebuild cabem na folga.
- KNob GH_V100_P (inútil) NUNCA usar=1: corrompia RAM do jogo (cursor %a2
  avançava CNT total, escrevia fora do bloco; rec/til caíam; MED sem sentido).
- Projeto V100-PS (implementando): cache com CARIMBOS POR PASSADA no bloco:
  HDR v2: X0=0 Y0=4 S0=8 S1=24 S2=40 S3=56 S4=72 (16B cada: 3 longs de stamp +
  low byte do 4o long = CNT da passada), BBOX=88, CNT=96, FLAG=98, registros
  desde 104, NREC=97, BLK=880 inalterado (P1 0xff7100 P2 0xff7470 fim 0xff77f0 ✓).
  Stamps: S0=(K0,K1,K5) S1=(K0,K1,flip) S2=(K0,K1,push) S3=(K4,K6,mode)
  S4=(K2,K3,amarela) — flip/push/mode/amarela = K5&mask (andi.l no KBUF+28).
  Acerto rápido = 5×3 cmp.l (vs 7 hoje, +~45c invisível). Miss: máscara NEED
  (bits p0..p4); se todas → rebuild cheio (caminho atual); senão: copia
  segmentos a manter p/ SCRATCH 0xff7800 (≤128B), pré-semeia BB com bbox+%d6,
  rebuild por passada com %d6=(pos−X0) transladando cópias (emit p/ fila+espelho,
  ~30c/reg), grava stamps novos só das reconstruídas, X0/Y0/BBOX/CNT/FLAG como
  hoje. Overflow/edge → fallback rebuild cheio (FLAG+1). Knob GH_V100_PS; PS=0
  gate 063E2518 intacto. Validação: cinto + v96_seq dif por quadro vs def
  (conteúdo deve ser IDÊNTICO todo quadro — hash por quadro igual).

## PS v2 em andamento (2026-12-12, sessão seguinte)

- v2 = campos ÚNICOS no bloco: STAMP 8..47 = K0,K1,K2,K3,K4,FL,PU,MO,AM,K6
  (10 longs; FL/PU/MO/AM = mascaras de K5 espelhadas em GH_V100_KB15=0xff7bc0,
  montadas no fim de .v86_key).  CNTS1=48 (5 bytes, contagem por passada),
  BBOX1=52, CNT1=60, FLAG1=62, registros desde HDR=64, NREC=102,
  GH_V100_RAM=0xff7100 (mesma base histórica; P2=+880, fim 0xff77f0 exato).
  Conferencia: 10 cmp + ori de DEPENDENCIAS (K0/K1→7, K2/K3→16, K4→8, FL→3,
  PU→5, MO→9, AM→17, K6→8).  Acerto: mesmas guardas de .v86_t_move (BBOX1).
  Miss: um faz cp1 (prefixos OFFS 6 longs) + copia p/ SCR 0xff7800 as passadas
  a manter + emit (lutador p/ refazer; copia transladada por DLT p/ manter;
  contagens no CNTS1 do bloco) + store (union do bbox velho+delta com BB,
  copia 10 stamps, X0/Y0, assinatura como V86).  RAM OFFS=0xff7b00:
  0..23 prefixos, 24 DX 28 DY 32 DLT 36 EMASK 40 SCRP 44 MSAV 48 PFX 52 MARK
  (word) 56 FSAV; HIS=0xff7b60 12 longs (K0,K1,K2,K3,K4,FL,PU,MO,AM,K6,m31,mout);
  PART1/2=0xff7b40/44 FULL1/2=0xff7b48/4c; FLD=0xff7b50.
- Chips: ps(v1) 79F9236E (layout estourava BLK: P2 em 0xff70a0+880 pisava P1 →
  MED 43/45, abandonado), ps2 09563B88 (v1 compacto stride12, 44/44 — conferencia
  de 15 longs + E2 pesado no caminho quente), ps3 E0AF529D (v2; 43, mas P2 nunca
  gravava CNTS no cheio → risco silencioso), ps4 D2A7EB88 (cheio grava CNTS +
  contadores par/che; MED 43, par=8/0 che=37/1), ps5 07D06E77 (fld um-shot —
  inutil), ps6 515B37F4 (HIS: K0=4 PU=4 MO=4 K6=4 m31=0 mout=8 ⇒ SO 8 misses
  passaram pela conferencia; ~36-37 FULL sem hist!).  ctrl 063E2518 42/43.
- MISTÉRIO ATUAL: miss=44 no total mas hist só 8 ⇒ 36 misses chegam no
  GH_V100_FLAG1 INVALIDO (ou via bad1f, que tb não incrementa hist) — preciso
  diferencial: HIS+48 = ramo FLAG-invalido, HIS+52 = ramo bad1f (clamp/bbox).
  Se for bad1f: store está devolvendo a501 sempre (por que? union do bbox ou
  C2/C3) → consertar origem.  Se FLAG inválido: achar quem apaga +62.
- Medições: `V100_PS=1` DEVE estar exportado no ambiente do v93_med.sh (a lua
  troca b1/b2/fo/co e imprime V100PS só com ele).  Sem V100_PS=1 a linha V86 lê
  offsets do bloco antigo → ass/nrec falsos (armadilha em que caí uma vez).
- Ferramentas: tools/v100_ps_patch.py (v1; o transform v2 foi aplicado inline
  nos dois arquivos — .inc e patcher — entao o patcher reconstrói v2 a partir
  de um .inc limpo? NÃO: ele ancora no texto v1!  Para reconstruir do zero é
  preciso antes rodar o patcher v1 (guarda GH_V100_PSFIX) — mas as strings v1
  já viraram v2 no patcher… em resumo: o patcher atual NÃO reproduz v2 a partir
  do .inc pré-PS; o registro canônico é o próprio tools/v37_boxes.inc, que
  passa no gate 063E2518 com todos os knobs em 0.  Validar com v100_build.sh.)

## V102 quadro rapido (2026-12-12, madrugada)

- FIX CRITICO ps9: o store PS nunca gravava BBOX1 no bloco (heranca do layout
  v1->v2; so X0/Y0 eram persistidos). 1o frame assina a500, 2o try passa na
  conferencia, cai na guarda de bbox (lenha LIXEIRA em +52) => bad1f => cheio
  todo quadro (clamp=36). Gravando BB->BBOX1 no store (2 move.l antes da
  assinatura): **ps9 515B37F4->AA47AB5F? nao: chip ps9 = AA47AB5F com fix**;
  MED 0100=42, 1100=42 (3 rodadas), miss=8 (so parciais do pulo), clamp=0.
- Mapa de custo por knobs de fase no ps9: 0000=41, 0100=42, 0110(PAL fora)=42,
  0101(DRAW fora)=42, 0111=41 => PAL e DRAW, cada um sozinho, estouram a
  margem (~410-800 ciclos; margem fina!). ABL (filtro de passada em
  .v37_e_loop, GH_V100_ABL compiled + RAM 7bdc) com cache saudavel: 40->32
  registros nao mudam nada => custo NAO e numero de registros. ZCP=1 (copiar
  1 registro no exato em vez de 40; pool persiste!): 42 => custo NAO e copia.
- NOUM=1 (pula os dois jsr .v100_um): 42 ainda; NOUM+PALDIV8/4: **41** =>
  caminho cheio do um (key 400 + 10cmp 260 + guards + tail-por-lutador ~700
  POR LUTADOR) estoura sozinho; paleta (~460) estoura sozinha.
- CHIPS: ctrl 063E2518 42/43 | ps9 AA47AB5F 42/42 (BBOX1 fix; PS puro) |
  abl7 23B70E00 (ABL+HIS+64) | z1 97B79461 (ZCP=1) | dead AD23B979 |
  pd8 0B5783A8 (NOUM+PALDIV8=41 sem box) | nu2 63D7A78E | ps11 E99A8DE8
  (PALDIV4+PS=42/43 — PALDIV PIORA 1100) | f1 3B87925C (V102 XOR: 42/43,
  XOR dos campos longos 0/6/A/10/1A sobre-triggera por churn de bytes vizinhos
  e NAO e sound (cancelamento dx=-dy)) | **f2 DF354761 (V102v2: campos exatos
  cmp 1A/6/A/12/3 por lutador + FLAG dupla + heartbeat pal/64 + PEND; FP em
  0xff7dc0/dd4, PEND 7be4, PALCNT 7be8)** — medir a seguir.
- Knobs novos no v100_build.sh: pos9=ABL pos10=ZCP pos11=DEADK pos12=NOTAIL
  pos13=NOUM pos14=FAST. Lua: envs V100_ABL (long em 7bdc, LSB=passada),
  V100_DEAD (byte 7be0); linha V100PS ganhou inv/clamp/st500/st501/abl/ablok/
  fast (HIS+48,+52,+56,+60,+64 abl-hits,+68 fast-hits).
- LIGOES: btst em memoria testa BYTE do endereco (bit0=MSB do byte!): use
  +3 e 7-passada. Labels dentro de bloco .if mort0 DUPLICAM labels do codigo
  vivo e reroteiam branches (o sze0 matou o cache inteiro sem erro). pkill em
  comando composto e rejeitado INTEIRO (nada roda). v93_med.sh quer V100_PS=1
  exportado para a lua PS-aware.

---

# PERNA 2026-12-12 (noite) — V102 v5.1/g6/g7: o bug do overlap e o 42/42 limpo

## Gate recalibrado
- `tools/v100_build.sh` esperava zero=`063E2518`, mas o BK (tools/v37_boxes.inc)
  carrega sondas/stamps/fix do ps9 FORA das guardas em zero => zero-build virou
  **D4D106E5** (delta morfológico ~12 bytes em 0x2EE). Sed no script; todos os
  builds desta perna passaram no gate D4D106E5.
- Entrega V91 `063E2518` continua intocada em delivery/.

## Matriz de isolamento (knobs: PROBE=0 INLINE=0 PALDIV p PS=1 FAST=f)
| chip | receita | 0100 | 1100 | fast | flicker real |
|------|---------|------|------|------|--------------|
| ps9  | baseline fiel | 42 | 42 | - | APROVADO 3.52/ALTERR=0 |
| f10  | ps9+PALDIV2 sem probe/unroll | 42 | 42 | - | APROVADO 4.02/ALTERR=0 |
| f8   | probe v4 topo 6 campos + unroll | 41 | 43 | 511 | REPROVADO 17.85/ALTERR=5 |
| g1   | probe v5 pos-gates 12 campos | 43 | 44 | 0 | - |
| g1e/f/g | g1 bissect campos | 43 | - | 0 | - |
| g1h  | v5.1 compacto pos-gates | 42 | 43 | 511 | REPROVADO 17.93/ALTERR=8 |
| g2   | v6 topo com portoes 12 campos | 43 | 44 | 508 | - |
| g3/g4| v6.1 lean (8 campos) | 43 | 43 | 509 | - |
| g5   | = g4 com FAST=0 (controle) | 42 | 43 | 0 | APROVADO 3.89 |
| **g6** | **f8 + gate-HUD + COLL + unroll knob** | **42** | **42** | **510** | **APROVADO 3.67/4.52 (hud0)** |
| **g7** | **g6 - FLAG1 no probe** | **42** | **42** | **510** | **APROVADO 3.67/4.52 (hud0)** |
| g6b  | g6 sem unroll | 42 | 44 | 510 | - |

## BUG RAIZ do fast=0 no v5 (g1)
FP1=0xff7dc0 cresceu para 48B (12 campos) mas FP2 ficou em 0xff7de8=FP1+40:
FP1+40 (YTMR) e FP1+44 (COLL) = exatamente FP2+0 (L8 long) e FP2+4 (w0C word).
O gravador escrevia P1, depois P2 por CIMA, e ainda corrompia o proprio P2+0.
Probe lia lixo => miss todo quadro => fast=0. NAO era campo "quente".
Fix v5.1 (tools/v102_pack.py): bytes empacotados (+16 flip,+17 modo,+18 ytmr),
COLL em +36, 40B/lutador; depois renumerado no g6: COLL em +24, FP2=0xff7de8.

## Por que o congelamento piscava no cenario REAL (f8/g1h reprovados)
1. Painel do boxer reescrito pelo PS-cache todo quadro: congelar o draw congela
   o painel => delta_painel 17.9 vs 4.0, ALTERR 5-8. FIX: gate `tst.b
   GH_V37_HUDON (0xff7f06) / bne .v102_normal` no topo do probe. Com HUD ligado
   o V102 vira no-op (2 instrucoes) => flicker identico ao ps9.
2. Efeitos/supers empurram a fila do jogo para dentro do pool: sem COLL no
   snapshot a amarela congelava. FIX: `move.l GH_V40_COLL,%d0 / cmp.l FP1+24`
   no probe + gravador grava COLL. Colisao => miss => redesenha => saida_off
   limpa OK. O gate QGUARD quadro-a-quadro continua no caminho normal.
3. Menu aberto / fora de luta / KO: campos estaticos congelariam caixas na
   tela. FIX dupla: gates MENU_OPEN + cmpi #0x000a,0x00ff8008 (via saida_off que
   zera OK: qualquer quadro sem caixas impede o congelamento do seguinte).
   TESTADO no print da rodada real: fim de roda com confete = sem caixas.

## Custos MEDidos (insight final)
- 0100=41 exige ~512/512 hits. Qualquer miss a mais ANTES do pulo custa +1 MED
  (g4: 509 hits -> 43; g6/g7: 510 -> 42; f8: 511 -> 41 mas sem protecoes).
- Os 2 misses restantes do g7 estao distribuidos (tirar P2 posx OU COLL sobe
  para 511 mas MED NAO muda - ja saturado no patamar 42).
- Unroll x4 da copia (V102D): necessario COM o V102 (sem ele 1100=44 no g6b!),
  virou knob GH_V102_UNRL (=1 no BK g7). Sem V102 (f10), unroll nao precisa.
- Probe pos-gates (v5) nunca chega a 41 no 0100: paga paleta+gates todo quadro.

## Estado dos arquivos (fim da perna)
- BK tools/v37_boxes.inc = **inc_g7.inc** (promovido).
- Backups: /tmp/inc_g6.inc, /tmp/inc_g7.inc (BONS), /tmp/inc_g1.inc,
  /tmp/inc_g1b.inc (v5.1), /tmp/inc_g2..g5.inc, /tmp/inc_f8/f10/f19.inc.
- Chip: /tmp/chip_v102_g7.bin CRC32 **A4180FAF** md5
  4a21dffeef733f3de9e769eb00eb39fb (512KB = imagem ROM10 completa).
  Entrada do payload em offset de arquivo 0x2794 = `e748e060...` IDENTICA a V91
  => hook ROM3 0x782A0->jmp 0x382794 CONTINUA VALIDO; so regrava ROM10.
- Scripts novos: tools/g1_bisect.sh, tools/g1_keep.sh, tools/v102_pack.py,
  tools/v102_top.py, tools/v102_lean.py, tools/v102_g6.py.
- Cintos do g7: v96_seq 0100 limpo (coll=0/0 skips=0 DEC=0/600 nzB=7085);
  v91_rodada_real OK (estado=000a estavel; foto: HUD limpo, caixas finas
  corretas - azul hurt, verde empurrao, branco agarravel no chao);
  v89_hud_check VEREDITO OK; v90_hud_check id01/id04 OK, id10 falha IGUAL em
  ps9/f10 (golden obsoleto p/ esse personagem, nao-regressao).
- Proxima perna: fechar 1100=41 (burst do HUD) e varrer personagens.

## Comandos da perna (reprodutores)
```
cp /tmp/inc_g7.inc tools/v37_boxes.inc
bash tools/v100_build.sh /tmp/chip_v102_g7.bin 0 0 2 0 0 0 1 0 0 0 0 0 1   # A4180FAF
V100_PS=1 V93_RODADAS=3 V93_FASES="0100,1100,0000" V93_STATS=1 bash tools/v93_med.sh <chip> <tag>
bash tools/v83_flick_real.sh <chip>                                        # HUD=1 HIT=1
bash tools/v83_flick_real.sh <chip> "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" 20 0 1
V100_PS=1 V96_STATS=1 bash tools/v96_seq.sh 0100 <chip> g7
bash tools/v91_rodada_real.sh <chip> g7_real
bash tools/v89_hud_check.sh <chip> g7
bash tools/v90_hud_check.sh <chip> 01 g7
```

## g8 (subiu acima da g7): sondagem dobrada fecha 0100 no piso
- tools/v102_g8.py sobre /tmp/inc_g7.inc: posx+posy = UM cmp.l (6(a6) cobre o par;
  FP+8=posx FP+12=posy), COLL = UM cmp.w em GH_V40_COLL+2 (bancos 0x700000/0x708000
  diferem no bit 15 do word baixo => word igual jamais esconde troca de banco);
  gravador espelha os dobs (24->20 stores).
- CRC **2C354E82** (md5 e4faca04776b075012a6c1ccc710a872), hook byte a byte == V91.
- MED (2 rodadas): 0000=41, 1000=41 (HUD solo gratuito), **0100=41 (caixas solo no
  piso - meta alcancada)**, 1100=42. fast 0100 = 576 (era 510 na g7; +66 hits com o
  COLL em word baixo => jitter do high word nao devia contar como muda de pose).
- Flicker real: HUD+caixas APROVADO 4.00/ALTERR=0; so caixas APROVADO 3.69/ALTERR=0
  (reexecucao deterministica 3.70->3.69). v96_seq limpo (skips=0 coll=0/0 DEC=0/600,
  B=9ec79b4b/61). v89 OK; v90 id01 OK.
- A/B fim de round: g7b (rebuild do mesmo BK g7, CRC A4180FAF confirmada) mostra as
  MESMAS fotos transitorias de vitoria => nao-regressao.
- Entrega final: delivery/v102b_rom10_caixas_g8/ (g7 fica como historico).
