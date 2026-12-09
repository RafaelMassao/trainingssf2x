# V87 — HUD com payload zero e HUD para todos os personagens

Estado: **implementado e medindo**. ROM10 `0ECB2C01` (knob `GH_V87_HUD=1`),
controle `255D11D3` (V86 entregue). Build default continua `D5AF5DF5`.

## 1. Onde estava o custo (premissas herdadas, não re-descobertas)

- Escrever registro na fila é graça: a sonda `PWRITE` (`GH_V83_PROBE` +
  `GH_V83_NOWRITE` em `0xff7d10`) remove 80 registros e o MED não se move.
  O custo é a **aritmética antes da escrita**.
- `41/44/46/51` → `41/44/42/45` com o cache de pose dos azulejos (V86,
  `docs/V86_CAIXAS_ZERO.md`): o HUD ainda custa 3 quadros na fase 1000 e 3 na
  1100.
- A V85 (`tools/v85_hud_img.inc`) já copiava um bloco resolvido e devolveu só
  `44 → 43`, porque deixou de pé o trabalho fixo fora do corpo do painel:
  `gh_v28_painel`, `fast_decimal_state_v7` (varredura de estado, seis chamadas
  por quadro), `gh_v21_bars_v21`, a **cauda** `gh_v49_tail_v49` (que anda por
  cima de `PREV`=34 registros) e o guarda `gh_v40_sig`.

## 2. O que o V87 faz todo quadro

`tools/v87_hud_zero.inc`, rotina `gh_v87_hud`, chamada no lugar do corpo de
`draw_boxer_hud_fast_v7` pelo PATCH 87 (`tools/build_training_avalaunch_v11_catalog.py`):

1. **Oito leituras** diretas: id do personagem (`0x3df(%a2)`, mesmo
   deslocamento para P1 `0xff87df` e P2 `0xff8bdf`), linha viva da fonte
   (`%a4`), cursor do jogo (`%a1`), as seis fontes numéricas (lidas pela tabela
   de offsets do personagem), `GH20_P2M` (medidor|janela), o **limite
   resolvido** (`V21_LIMITAB[V21_P2_STEP&0x1e]`, não o índice — a V46 provou
   que o índice separa demais e causava reconstrução quase todo quadro) e o
   estado global `0xff8008`.
2. **Oito `cmp.l`** contra a sombra em `GH_V87_SNAP`. Reconstrução só da
   seção que mudou: rótulos+numeros+barras (estrutura), números (fonte
   numérica), barras+texto (stun/limite/estado).
3. **Cópia**: 92 registros = 736 B = 23 grupos de `movem.l` de 32 B, nos dois
   bancos (`%a1` e `%a1+0x8000`).

Zero `mulu`, zero `divu`, zero varredura de tabela, zero clamp por azulejo,
zero cauda. `GH_V87_TAIL=0` por padrão: o bloco tem tamanho fixo e começa
sempre em `OBJ_FIRST`, então o intervalo entre o fim do painel e o fim do
quadro anterior é sempre o mesmo. A única varredura que existe (`GH_V87_DIRTY`)
roda **uma vez** quando a estrutura muda (personagem, linha da fonte, cursor).

O bloco tem 92 registros porque é o tamanho do desenho de hoje:
painel 6 + fundo quadriculado 10 + rótulos 48 + números 12 + barras 4 +
terceira linha 7 + divisa 1 + folga 4. A ordem de emissão é a ordem atual
(divisa por último = registro mais novo = desenhada por cima).

## 3. Janela de RAM (censo)

| Endereço | Uso | Prova |
|---|---|---|
| `0xFF7000..0xFF707F` | rótulos 0,1 (16 registros) | censo V86 `reversal_impl/qa/v87/ramscan_v86_scan.csv`: 1024 words em `0xFF7000..0xFF77FF`, **zero alterações** numa luta inteira com HUD+HITBOX |
| `0xFF7800..0xFF78DF` | números, barras, texto, divisa, folga (28 registros) | `0xFF7800..0xFF7926` declarado limpo no censo do V85/V86 (rev engine começa em `0xFF7927`) |
| `0xFF78E0..0xFF78FF` | sombra (8 longs) | idem |
| `0xFF7900..0xFF791F` | contadores de diagnóstico | idem |
| `0xFF7B00..0xFF7BFF` | rótulos 2..5 (32 registros) | censo do V85 (`mame_v49_ram.lua`, 870 quadros de luta) — `0xFF7B00/40/80/C0` livres; o dono histórico `GH_V85_IMG` está com knob 0 |

Não encosta em: pilha privada `0xFF7D80..0xFF7EF0`, knobs `0xFF7A20..0xFF7A3F`,
`GH_V40_SHA 0xFF7C00..0xFF7CFF`, `GH_V40_SLOT 0xFF7D00`, `GH_V40_CNT 0xFF7D08`,
`GH_V83_NOWRITE 0xFF7D10`, `GH_V86_KBUF 0xFF7D28..0xFF7D7B`, flags
`0xFF7F06/F37/F3C/F3D/F3E`, `GH_V37_PREV 0xFF7F19`, `GH_STATE 0xFF8008`.

Cuidado descoberto aqui: o cache de pose do V86 mora em
`GH_V86_RAM = 0xFF7100` com dois blocos de `GH_V86_BLK = 880` B, ou seja
`0xFF7100..0xFF77DF`. O censo foi feito com o knob desligado, por isso a
janela parecia inteira livre — o V87 usa apenas `0xFF7000..0xFF70FF` (abaixo)
e `0xFF7800+` (acima).

## 4. Meta B — todos os personagens

- O gate do painel não exige mais Boxer: com `GH_V87_CHAR=1` o PATCH 87 aceita
  qualquer id de lutador válido (id ≠ 0 no slot do P1; 0 = slot vazio) e o
  painel é desenhado para o ator escolhido.
- `gh_v87_off` (16 linhas × 8 words) traz, **por personagem**, os seis campos do
  ator que alimentam os seis números, e `gh_v87_lut` (16 × 64 B) traz os
  rótulos desses campos (8 caracteres, fonte do jogo em `0x8000|ascii`,
  dígitos em tiles `0..9`, espaço = registro zerado — mesma regra de
  `draw_text`/`prepare_font`).
- **Boxer (id 10)**: bit 1 ligado na linha de offsets → usa os seis azulejos
  dígrafos já assados na gráfica (`fast_hud_labels_v7`), então o painel dele é
  byte a byte o de hoje (`00/10/01/11` não muda por causa de rótulo).
- **Demais lutadores**: os seis campos usados são genéricos e verificados no
  projeto — `+0x16A` (id do especial armado no canal de reversão), `+0x16B`
  (força), `+0x169` (flag do canal), `+0x20A` (super meter), `+0x123` (flag de
  dizzy), `+0x5F` (byte baixo do medidor de stun) — com rótulos que dizem isso.
- Limite honesto: os seis campos de **carga por especial** do Boxer
  (`+0xCE/+0xD6/+0x10E/+0x12B/+0x124/+0x122`) são scratch do jogador e a
  sonda `reversal_impl/mame_v87_cargas.lua` **não conseguiu provar** o
  comportamento deles em outro lutador: os três cenários (`V38_CHAR=10,3,5`)
  produziram traços byte a byte idênticos (mesma posição X, mesmo conjunto de
  campos alterados), ou seja o poke de personagem em `0xff87df/0xff8bdf` no
  quadro 1250 não chegou a valer para a luta e os inputs de P1 não moveram o
  lutador.  A escolha dos campos genéricos é portanto **por segurança** (são
  campos cuja semântica o projeto já verificou para todo lutador), não por
  medição.  Mapear a carga de cada especial dos outros 15 personagens exige RE
  por personagem (segurar trás e ver qual byte sobe); a tabela
  `gh_v87_off`/`gh_v87_lut` recebe isso linha por linha, sem tocar em código.

## 5. Knob novo de medição (os despachantes `V38_ABL` estão inertes)

`GH_V87_ABL` é máscara de ablação em tempo de montagem, injetada pelo PATCH 87:
1 `prepare_font`, 2 painel, 4 fundo, 8 rótulos, 16 decimais, 32 barras,
64 caixas, 128 cauda, 256 banner. Cada pulo é um `bra.w` de 4 B pago pelo sled
de NOPs do próprio HUD (contabilidade por diferença de rótulos), então a
ablação não desloca endereço travado. Uso:
`GH_V87_ABL=<máscara> bash tools/v49_build.sh 0 /tmp/x.bin 1 1 0`.
Com `GH_V87_ABL=0` e `GH_V87_HUD=0` o texto montado é idêntico ao de antes
(gate `D5AF5DF5`).

## 6. Medições

(tabela preenchida pelas rodadas emparelhadas `v87r1v87 / v87r1v86 /
v87r2v87 / v87r2v86`, log `/tmp/v87/meds.log`)

## 7. Pendências para validar antes de entregar

1. `bash tools/qa_v47_battery.sh all <chip> roms_v55gfx 87` — esperar
   `pgrep -c mame` = 0 e **ler** os vereditos em
   `reversal_impl/qa/v37/*87.log` (stress `VIVO`/`maxstuck=0`/`resets=0`,
   ghost `VIVO`, menu `estado=000a`).
2. `bash tools/v83_flick_real.sh <chip>` → `APROVADO`.
3. Foto real com P2 atacando em 3 personagens (`V38_CHAR=10,3,5`).
4. `delivery/v87_rom10_hud_zero/` + `LEIA-ME_V87.txt`.

## 6. Fechamento (sessao seguinte, chip reconstruido do fonte commitado)
Build default reproduz D5AF5DF5 (gate de integridade ok). Os dois chips do subagente
(0ECB2C01 / 8D3B1B63) nao sairam byte a byte na recomposicao (sai C0E1A4BB / 8F66E5ED)
por causa do knob de throttle/divisor acrescentado no fim; entao re-medi o chip
reconstruido no oraculo e validei flicker/foto/bateria NELE. Ver logs/V87_VALIDACAO.txt.
