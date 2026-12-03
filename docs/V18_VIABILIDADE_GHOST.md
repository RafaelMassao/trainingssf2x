# V18 — Estudo de viabilidade: GHOST (record/replay) do dummy

**Nada foi implementado.** Nenhum chip, fonte do motor, romset ou zip foi alterado nesta rodada.
Tudo abaixo é medição em MAME 0.264 com o entregável V17d (ROM10 `08E4D277`, ROM3 `98F068E7`).

---

## 1. Veredito

**VIÁVEL.** O ghost do dummy cabe na placa, no chip e no tempo de quadro, com folga.

| Item | Veredito | Número medido |
|---|---|---|
| Memória para gravar | **SIM, com folga** | 31 KB de RAM nunca escrita numa sessão real; maior bloco contíguo **20.420 bytes** em `0xFF298C..0xFF794F` |
| Duração com esse bloco | **157 segundos** | 9.368 frames úteis a 2 bytes/frame |
| Tempo de CPU por frame | **trivial** | 2 leituras/escritas + 1 incremento ≈ 20…40 ciclos num quadro de ~197.000 ciclos (11,796 MHz / 59,6374 Hz) |
| Taxa de quadros real | **59,6374 Hz (16,768 ms)** | medido em 621 frames de luta |
| Espaço de código na ROM10 | **não é limite** | payload atual 14.612 B de 524.288 B (2,8%); ghost estimado 1,2–2 KB |
| Ponto de captura | **existe e já é usado** | espelhos de input do P2: `0xFF808A` (chutes) e `0xFF808B` (direção + socos) |
| Ponto de reprodução | **existe, mas exige escrita *antes* do lutador ler** | provado por negativa: escrever depois do handler não moveu o dummy (dx = 0 em 60 frames) |
| Avisos na tela ("GRAVANDO") | **SIM** | o render de texto do HUD/menu já existe (com sombra/transparência) |
| Gatilho por ficha | **SIM** | o poll de inputs (patch 1) já lê `Coin 1`; borda dupla é trivial de contar |

---

## 2. Onde mora o input do dummy (descoberta central)

O handler nativo de input do jogo está em `0xE9956..0xE99C8` e faz, todo frame:

```
E9956  movew %a5@(134),%a5@(136)      ; P1 atual -> anterior
E995C  movew %a5@(138),%a5@(140)      ; P2 atual -> anterior   (deteção de borda do jogo)
E9962  movew 0x804020,%d3 ; ...       ; chute FORTE do P2 (bit 0x4000 de IN2)
E9972  movew 0x804000,%d0             ; IN0: P1 (byte baixo) + P2 (byte alto)
E9978  not.w  %d0                     <<< NOSSO GATE ATUAL (patch 8) está aqui
E997E  moveb %d0,%a5@(139)            ; P2: direção + LP/MP/HP
E9982  moveb %d2,%a5@(135)            ; P1: direção + LP/MP/HP
E9986  movew 0x804010,%d0 ; ...       ; IN1: chutes
E9994  moveb %d0,%a5@(134)            ; P1: LK/MK/HK
E99A0  moveb %d2,%a5@(138)            ; P2: LK/MK/HK
E99A4  lea %a5@(-32768),%a0 ; laço de 16 objetos em 0xFF0000
```

Com **a5 = 0xFF8000** (medido, não deduzido), os espelhos são:

| Função | Endereço | Bits |
|---|---|---|
| P2 — chutes (atual) | `0xFF808A` | bit0 LK, bit1 MK, bit2 HK |
| P2 — direção + socos (atual) | `0xFF808B` | bit0 direita, bit1 esquerda, bit2 baixo, bit3 cima, bit4 LP, bit5 MP, bit6 HP |
| P2 — anterior | `0xFF808C` / `0xFF808D` | o próprio jogo reescreve todo frame |
| P2 — cópia do objeto | `0xFF8BE0` / `0xFF8BE1` (atual), `0xFF8BE2`/`0xFF8BE3` (anterior) | = objeto+`0x392`/`+0x394` |
| P1 — os mesmos quatro campos | `0xFF8086`/`0xFF8087`, cópia `0xFF87E0`/`0xFF87E1` | medidos na mesma varredura |

**Evidência (4 prensas independentes, todas dentro de uma luta real):**

```
prensa P2_HP   esperado=40 candidatos [FF808B FF808D FF8BE1 FF8BE3 FF8BF5 FF8BF7]
prensa P2_DIR  esperado=01 candidatos [FF0A31 FF808B FF808D FF8364 FF8BE1 FF8BE3 FF8BF5 FF8BF7 FF9550 FFFFD0]
prensa P2_LK   esperado=01 candidatos [FF808A FF808C FF89D9 FF8BE0 FF8BE2 FF8BF4 FF8BF6 FFFF81 FFFFC2]
prensa P2_HK   esperado=04 candidatos [FF808A FF808C FF8BE0 FF8BE2 FF8BF4 FF8BF6]
prensa P1_LP   esperado=10 candidatos [FF7F0B FF8087 FF8089 FF87E1 FF87E3 FF87F5 FF87F7 FFFF99 FFFFDB]
```

Consequência prática: **o estado completo de um humano segurando o manche do P2 cabe em 2 bytes por
frame** (10 bits usados), incluindo os chutes — que no `:IN0` não existem (LK/MK estão em `:IN1`
bits 4/5 e HK em `:IN2` bit 14, medidos). Nada de "segunda porta esquecida".

### Por que escrever depois do frame não funciona (medido)

A sonda escreveu `0xFF808B = 0x01` durante 60 frames no fim de cada quadro (`register_frame_done`)
e o dummy **não andou** (`dx = 0`), embora o byte "anterior" tenha recebido o valor (`prev = 0x40`
no teste do soco). Ou seja: o jogo reescreve os espelhos a partir das portas no *começo* do handler
do quadro seguinte, apagando a escrita antes de o lutador consumi-la. A reprodução precisa acontecer
**depois do handler de input e antes do update do lutador P2** — exatamente a janela em que o nosso
hook por-objeto (`0x782A0`, ~2,5 disparos/quadro) já vive. Isso é a única parte que ainda não está
provada ao vivo e vira o primeiro experimento de uma implementação.

Plano B já mapeado: substituir 6 bytes em `0xE9962` (`movew 0x804020,%d3` = 6 bytes exatos) e
terminar em `0xE9972`. Esse endereço está no **primeiro bloco de 512 KB depois da ROM3** (área da
ROM4, onde o próprio modo treino da Avalaunch já tem um patch em `0xE9978`) — custaria regravar
também a ROM4, por isso é plano B, não plano A.

---

## 3. Capacidade de memória (medido em sessão real)

Sessão varrida: boot → attract → **luta 2P a partir do frame 3447** → uso do menu de treino
(frame 5048, com navegação) → segunda luta (frame 5648) → relatório no frame 6048. Varredura de
`0xFF0000..0xFFFFFF` (64 KB) em longwords, **todo** frame, comparando com o snapshot anterior.

```
V18W blocos_256B_escritaveis=256 de 256 (= 64 KB de RAM escrita)   [escreve e lê de volta, atomicamente]
V18R blocos_256B_de_RAM_nunca_alterados=124 (= 31 KB)
V18R span 1: FF298C..FF794F = 20420 bytes
V18R span 2: FFE874..FFFF27 =  5812 bytes
V18R span 3: FF2218..FF2813 =  1532 bytes
V18R span 4: FF1BDC..FF212F =  1364 bytes
V18R span 5: FFE3B8..FFE86F =  1208 bytes
V18R span 6: FF7AF4..FF7EFF =  1036 bytes
```

Sanidade dos números: os controles positivos mudaram (`0xFF8008`, `0xFF8854`, `0xFF8454`) e o nosso
próprio bloco `0xFF7950..0xFF7AFF` aparece como **usado** — a varredura enxerga o que o hack escreve.
Não há alias entre metades: escrever em `0xFF0100` não aparece em `0xFF8100`, `0xFF4000`/`0xFFC000`
idem, `0xFF7E00`/`0xFFFFE0` idem (testado endereços a endereços).

Tabela de duração (2 B/frame, 59,6374 Hz):

| Buffer | Frames | Tempo |
|---|---|---|
| 4 KB | 2.048 | 34,3 s |
| 8 KB | 4.096 | 68,7 s |
| 12 KB | 6.144 | 103,0 s |
| **16 KB** | **8.192** | **137,4 s** |
| **0xFF3000..0xFF794F (18.768 B − 32 B de cabeçalho)** | **9.368** | **157,1 s** |
| Mesmo bloco com P1 + P2 (4 B/frame) | 4.684 | 78,6 s |
| Mesmo bloco com RLE (≈1,3 B/frame, estimativa) | ≈14.400 | ≈241 s |

O buffer sugerido (`0xFF3000..0xFF794F`) fica **dentro** do span 1, termina exatamente 16 bytes
antes do nosso bloco `0xFF7950` e não pisa em nada que a varredura viu mudar.

---

## 4. Esboço de arquitetura (sem código)

**Formato no buffer** (cabeçalho de 32 B no início):

```
+00 magic 'GH01'      +08 char_id do dummy   +10 frame count
+04 estado (vazio / gravado / travado)        +12 facing inicial do P2 (0 mesmo lado, 1 trocado)
+16 X inicial do P2   +18 X inicial do P1     +20 vida P2   +22 super P2   +24 flags (loop, cross)
+28 checksum simples  |  dados: 1 byte por frame — [dir+socos : chutes]
```

**Estados**: `DESLIGA` → (2 bordas de ficha em <32 frames) → `GRAVANDO` → (1 borda) → `PRONTO` →
(1 borda) → `TOCANDO` → (fim ou borda) → volta a `PRONTO`; `LOOP=SIM` faz `TOCANDO` reiniciar do
cabeçalho sem parar.

**Captura**: na 1ª chamada do hook por-objeto do quadro, ler `0xFF808A`/`0xFF808B` e gravar no
ponteiro; incrementar índice; parar no fim do buffer ou na segunda ficha.

**Reprodução**: na mesma janela do hook, escrever `0xFF808A`/`0xFF808B` com o byte do quadro e
deixar o jogo refazer a cópia "anterior" (bordas, autofire e o `+0x394` continuam nativos — não é
o truque do agarrão instantâneo, é input legítimo de 1 frame).

**Cross-up**: se `facing atual != facing gravado`, trocar os bits direita/esquerda (e os diagonais)
na reprodução. Um byte no cabeçalho resolve; sem isso o ghost "anda para o lado errado" quando você
pula por cima do boneco.

**Determinismo do loop**: ao reiniciar, restaurar X/facing/vida/super do cabeçalho (o hack já tem a
máquina de aplicar posição do dummy uma vez — é a mesma rotina do menu POSIÇÃO).

**Arbitragem obrigatória**: durante `GRAVANDO`/`TOCANDO`, `REV_MODE = 0` (motor de reversal parado)
e `DIR_MODE = 0` (trava de direção solta), e o menu fecha — os três canais escrevem no mesmo byte.

**Créditos**: o gatilho de 2 fichas consome 2 créditos. Compensação: salvar o contador de créditos
na 1ª borda e escrevê-lo de volta na 2ª (o endereço é localizado em ~10 min com a mesma técnica das
prensas — ainda não medido). Alternativa sem ficha: botão composto no menu.

**"GRAVANDO" na tela**: texto pelo render do HUD (sombra + transparência, sem tocar no cenário),
em vez do menu (a janela do menu ainda tem o artefato cosmético de 3 linhas).

**Menu**: uma linha nova `GHOST` com 3 valores (`DESLIGA / GRAVAR / TOCAR`) e uma linha `LOOP`
(`SIM / NAO`), respeitando a regra da V17c (lista não dá volta, frente/trás voltam aos mesmos
valores, FORCA com FRACO/MEDIO/FORTE).

**Custo de CPU**: ~20–40 ciclos/quadro (2 accesses + incremento + comparação de índice). Para
comparar, o motor atual já roda 2,5×/quadro com `movem.l`, caixa de alcance e injeção. O quadro do
jogo tem ~197.000 ciclos e a taxa medida com o hack ativo é exatamente a de vsync (59,6374 Hz), ou
seja, não há quadro sendo perdido hoje — o ghost não muda essa conta.

---

## 5. Limitações honestas

1. **"Nunca escrito" não prova "nunca lido".** A varredura cobriu 1 casal de personagens, 1 estágio,
   menu e 2 rounds (6.048 frames). Na implementação, (a) self-test no boot: encher o buffer com
   mágica no reset e verificar antes de cada gravação — se a mágica sumiu, o ghost se recusa a
   armar e avisa; (b) repetir a varredura com os 16 personagens e estágios diferentes (a bateria de
   20 cenários já faz metade disso); (c) se algum caso corromper, cair para o span de 5.812 B
   (`0xFFE874..0xFFFF27` = 48 s) ou fatiar em dois buffers.
2. **O ponto de escrita exato ainda não foi validado ao vivo** (só a negativa do §2). É o primeiro
   experimento de implementação; plano B existe mas custa uma ROM4 regravada.
3. **O ghost repete os inputs do boneco, não o resultado.** O que acontece com o boneco continua
   dependendo do que o P1 faz — igual ao modo do POF/Fightcade. Para treino isso é o desejado
   (você treina punição/pressure), mas se você quiser "replay perfeito" do round inteiro, é gravar
   P1 também (4 B/frame ⇒ 78 s no mesmo bloco) ou congelar o P1.
4. **Ficha = crédito.** Sem a compensação do contador, cada entrada em gravação custa 2 créditos e
   cada execução 1 crédito.
5. **Chutes do P2 vêm de duas portas diferentes** (`:IN1` bits 4/5 e `:IN2` bit 14, este último no
   mesmo byte das fichas). O formato de 2 bytes já absorve isso; uma gravação de 1 byte não daria.

---

## 6. Perguntas que preciso que você responda antes de implementar

1. Buffer: aceita **157 s num único bloco** (recomendado) ou prefere 2 × 78 s (dois records
   independentes, A e B)?
2. Ao terminar o record em **LOOP**, o boneco deve **reiniciar da posição/estado gravado**
   (recomendado, determinístico) ou continuar de onde parou?
3. Gatilho: mantém **2 fichas / 1 ficha** (com devolução dos créditos), ou prefere
   combinação de botões + linha no menu (sem gastar ficha)?
4. Cross-up: espelhar frente/trás automaticamente (recomendado) ou travar o lado (grava só se o
   facing bater)?
5. Quer que o ghost grave também o **P1** (4 B/frame, 78 s, replay do round inteiro) ou só o
   dummy como pedido?

---

## 7. Artefatos desta rodada (só sondas; nada do entregável mudou)

| Arquivo | O que é |
|---|---|
| `reversal_impl/mame_v18_regions.lua` | regions/spaces expostos pelo MAME 0.264 (não há region de RAM: só `:maincpu` 4 MB, `:gfx` 16 MB, `:audiocpu`, `:qsound`, `:key`) |
| `reversal_impl/mame_v18_api.lua` | introspecção da API de memória: sem leitura em bloco (`read_u8(a,b)` devolve número), sem `machine.debug`/`memory.bytes` |
| `reversal_impl/mame_v18_ports.lua` | mapa de todas as portas/campos + custo de leitura (0,944 µs/palavra, 0,485 µs/long) |
| `reversal_impl/mame_v18_ramscan.lua` + `run_v18_ramscan.sh` | varredura de 64 KB (escrita atômica + difusão por long a cada frame) numa sessão real; log em `reversal_impl/qa/v18/ramscan/log.txt` |
| `reversal_impl/mame_v18_ghostprobe.lua` + `run_v18_ghostprobe.sh` | prensas de input (localização dos espelhos), teste de alias e teste de reprodução por escrita; log em `reversal_impl/qa/v18/ghostprobe/log.txt` |
| `reversal_impl/ESTADO_SESSAO.md` | estado da sessão atualizado com estas medições |

Armadilha descoberta e corrigida no caminho: sonda que **não** injeta o payload da ROM10 em
`0x380000` deixa o hook de `0x782A0` cair em lixo e o jogo congela em `global=0000` — as corridas
antigas (varredura de 2022, por exemplo) só mostravam attract porque a sequência de teclas rodava
antes do boot terminar; a luta real nesta ROM começa no frame 3447.
