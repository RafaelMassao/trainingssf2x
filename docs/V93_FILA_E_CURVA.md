# V93 — o oráculo estava confuso: retratação das ablações e a curva de custo real

Chip recomendado continua **`063E2518`** (V91, `delivery/v91_rom10_caixas_zero/`).
Nada desta sessão virou entrega: virou **métrica consertada** e três teorias
enterradas. Foi o que destravou o problema — a medição anterior estava errada.

## 1. O defeito do cinto (causa de todas as conclusões falsas)

`tools/v54_med.sh` cria, para cada tag, um diretório de configuração `cfg$tag` e
uma NVRAM `nvram$tag` — e **reaproveitava os diretórios de execuções
anteriores**.  O estado da placa (paleta, posição, round, contadores) entra no
tempo medido.  Prova, com dois chips **byte-idênticos** (CRC `063E2518`):

| execução | 0000 | 1000 | 0100 | 1100 | rec/til |
|---|---|---|---|---|---|
| tag herdada (cfg/nvram de outra rodada) | 40 | 41 | 42 | 42 | 161/195/241/275 |
| tag nova (cfg/nvram vazios) | 41 | 41 | 42 | 42 | 153/187/233/267 |

O estado da placa desloca a fase `0000` em **1 MED** e o `rec` em **+8**.  Correção
aplicada em `tools/v54_med.sh`: `rm -rf "$Q/cfg$tag" "$Q/nvram$tag"` antes de cada
execução (backup em `/tmp/v54_med.sh.bak`).  `tools/v92_paired.sh` ganhou
`RUNID=$(date +%s)` na tag, e `tools/v93_med.sh <chip> <rótulo> [...]` mede N chips
sempre com tag isolada (`V93_RODADAS`, `V93_FASES`, saída em `/tmp/v93_med.log`).

## 2. Retratações (o que a sessão anterior afirmou e não se sustenta)

| afirmação antiga | agora medido (harness limpo, 2 rodadas) |
|---|---|
| `DIAG=2` (`B9658F65`) = 41 na fase 0100 | **42** nas duas rodadas |
| `DIAG=56` (`21DAE5FE`) = 41, "atribui o quadro ao cache" | **42**, rec/til iguais ao controle |
| "a chave é o culpado do quadro" | artefato: as duas ablações que davam 41 eram tag herdada |
| `GH_V93_FORCE` (`75922F16`, a conferência nunca manda refazer) | 42 → rebuild também não é |
| V86 `255D11D3` = 41/41/41/41 (tabela V91 §1) | **41/44/42/45** (linha corrigida no doc V91) |

Ou seja: **a chave de pose não é o quadro.** O que restava — e restou — é o
caminho a jusante do gate de desenho.

## 3. Onde o quadro está (fases do oráculo)

Os dígitos da fase em `reversal_impl/mame_v48_engine4.lua` (`abre()`):
`HUD, HIT, SKIP_PAL, SKIP_DRAW, ND`.

| variante | 0100 |
|---|---|
| entrega (`063E2518`) | 42 |
| `SKIP_PAL=1` (fase 0110, pula `.v38_pal`) | 42 → varredura de paleta **não é** |
| `SKIP_DRAW=1` (fase 0101) | **41** |
| `SKIP_DRAW=1 SKIP_PAL=1` (fase 0111) | **41** |

O quadro está **depois** do gate `GH_V40_SKIP_DRAW`, isto é, na emissão/destino
dos registros.  As sondas abaixo fecham o que dentro dessa emissão pesa.

## 4. A curva de custo (números reproduzíveis)

`GH_V93_HALFSH = n` emite `2^-n` dos registros por bloco; `GH_V93_OFF = 1` mantém
os 80 registros na fila mas com coordenada forçada fora da tela; `GH_V93_FORCE = 1`
nunca manda refazer.  Todos com o pool em registro 800 (`0x00701900`/`0x00709900`).

| variante | chip | 0000 | 0100 | 1100 |
|---|---|---|---|---|
| 80 registros (entrega) | `063E2518` | 41 | **42** | 43 |
| 40 registros (HALFSH=1) | `889A9A88` | 41 | **42** | 43 |
| 20 registros (HALFSH=2) | `9109F70D` | 41 | **42** | 43 |
| **10 registros (HALFSH=3)** | `2F57D1B1` | 41 | **41** | 42 |
| 0 registros (HALFSH=6) | `05E2673E` | 41 | 43 | 43 (sonda suja: deixa rastro no pool) |
| 80 registros fora da tela (OFF) | `4B78AC75` | 41 | **42** | 43 |

Leituras:

1. **Custo zero ainda com a chave inteira rodando** (HALFSH=3 = 41): a chave, o
   `cmp.l`, os porteiros e o `move.l` de cópia são grátis.  O que pesa é a
   **quantidade de registros emitidos**.
2. **Não são os pixels**: com os 80 registros existindo na fila e nenhum pixel
   desenhado (OFF) continua 42.
3. **Orçamento medido: ~10 registros por lutador por quadro (≈20 no total) é de
   custo zero.** Entre 20 e 40 o quadro volta.
4. A régua cruzada com `GH_V88_SPIN` (0/600/1200 × h0/h3/h6, chips
   `chip_s<spin>h<h>.bin`) saiu **não-monótona** (42/43/44): o MED não é linear
   nesse regime, então não se pode somar ciclos para prever quadro — só medir.

## 5. Teoria do comprimento da varredura da fila — REFUTADA

O comentário no fonte (`tools/v37_boxes.inc:330`) documenta: o jogo usa até o
registro 620, o painel até 733, `734..1023` está sempre livre, e as caixas moram
em 800..879 — haveria um vão de ~67 registros vazios e a fila varreria até 879.
`tools/v93_base.sh <índice> <saída>` descola a base do pool:

| base | chip | hi medido | nz medido | 0000 | 0100 | 1100 |
|---|---|---|---|---|---|---|
| 800 (controle) | `063E2518` | 879 | 233 | 41 | 42 | 43 |
| 736 | `CD7F30E1` | 815 | 233 | 41 | 42 | 43 |
| 640 | `5C9A3600` | 719 | 170 | 41 | 42 | 43 |

Diminuir a fila em 160 registros não compra nada. **Não é o índice, é a
contagem.**  (Base 640 colide com o painel e com os sprites do jogo — `hi=719`
mostra o pool troncado — então não é caminho seguro de qualquer forma.)

## 6. Consequência para o projeto

Chegar a zero com as 6 caixas exige sair de ~80 para **≤20 registros por
quadro**, ou seja, 4× menos, mantendo a precisão e as linhas de 1–2 px.
Dois caminhos, ambos já apontados pelo usuário:

* **`GH_V40_BLK` (sprite blocado da CPS-2)**: um registro cobre `nx` colunas ×
  `ny` linhas de 16 px (`attr>>8` = nx−1, `attr>>12` = ny−1, `cps2.cpp`).  Os
  laços de linha horizontal (`.v37_hl_blk`) e vertical (`.v37_vl_blk`) já
  implementam o passo `16*BLK`.  Com BLK=4 uma borda de 64 px vira **um**
  registro.  Morreu na V40 porque a condição `code+1..code+3` (e `code+0x10..`)
  serem **o mesmo desenho** não existia na folha de azulejos do jogo — os códigos
  vizinhos são outros desenhos (lição da V34).  **Isto é exatamente o que se
  conserta na EPROM de gráficos**, que o usuário autorizou regravar.
* Cortar caixas do conjunto exibido (menos retângulos = menos registros),
  o que degrada a ferramenta e não é desejável.

## 7. Como reproduzir

```
bash tools/v93_base.sh 736 /tmp/chip.bin          # gate: GATE base=800 CRC=063E2518
V93_RODADAS=2 V93_FASES="0000,0100,1100" \
  bash tools/v93_med.sh /tmp/chk_def.bin ctrl /tmp/chip.bin teste
bash tools/v93_build.sh <force> <saida> [halfsh] [off]   # V93_SPIN=<n> para spin
```

Fontes desta sessão: `tools/v93_patch.py` (reescrito com cada seção guardada pelo
próprio símbolo), `tools/v93_build.sh`, `tools/v93_med.sh`, `tools/v93_base.sh`,
`tools/v92_patch.py`, `tools/v92_build.sh` e o cinto corrigido `tools/v54_med.sh`.
