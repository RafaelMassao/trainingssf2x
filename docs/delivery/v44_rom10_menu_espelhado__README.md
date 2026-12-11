# V44 — menu de treino sem flicker (painel continua igual à V42)

**Arquivo:** `ssf2xjdi_training.10` — 524 288 bytes — **CRC32 248E997A** —
md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`

## Onde instalar

- **Slot 10** (a EPROM do soquete da ROM10 na placa Avalaunch/Phoenix, revisão
  93646B-6). É o único arquivo que muda.
- **ROM3 (`sfxjd.03c`) e ROM4 (`sfxjd.04a`) continuam as mesmas da V42/V39:**
  CRC32 `CBD630E9` e `F7CD4133`. Não regrave essas duas.
- No kit do MAME (Windows), troque apenas o `ssf2xjdi_training.10` dentro da
  pasta/zip do set `ssf2xjr1d`; o `.bat` continua igual.

## O que mudou em relação à V42

Uma única coisa: o fundo quadriculado e a moldura do menu de treino (aba TREINO,
DUMMY e MISC) passaram a ser escritos **nos dois bancos de objetos**, todo quadro.
+68 bytes de payload, nenhum endereço de hook mudou (o builder continua conferindo
`training_wrapper=0x380000`, os cinco gates e `hook_addr=0x382794`).

## Causa medida do flicker

O jogo troca o banco de objetos exibido durante a IRQ. Qualquer registro escrito em
um banco só aparece apenas nos quadros em que esse banco está na tela. A sonda
`reversal_impl/mame_v44_mprobe.lua` mediu o primeiro registro do fundo do menu
(`0xe0700040 / 0xf2700109`) presente no banco espelhado em **0 de 240 quadros** na
V42, contra o painel do Boxer — que já era espelhado desde a V42 e nunca flickou.
O texto do menu já era espelhado pelo `emit_char` nativo (linha 271 do `.s`:
"*The game swaps object banks during IRQ; keep the overlay in both*"), por isso
nos quadros ruins apareciam as letras sem a caixa preta atrás.

## Validação (MAME 0.264, set `ssf2xjr1d`, mesmo palco)

| Medidor | V42 (entrega anterior) | V44 |
|---|---|---|
| `tools/v44_menu_ok2.py`, menu **parado** (140 quadros) | oscila em 8/140 (topo, rodapé, laterais, cabeçalho, itens) | **0/140 em todas as 6 regiões** |
| `tools/v44_menu_ok2.py`, menu + **luta de verdade** | topo 8/140, rodapé 8/140 | **topo 0/140, rodapé 0/140, cabeçalho 0/140** |
| `tools/v43_flick.py` (painel do Boxer) | 0/140 | **0/140** |
| MED (`mame_v40_engine3.lua`, fases 00/10/01/11) | 41 / 45 / 46 / 54 | **41 / 45 / 46 / 54** (idêntico ao controle V42 medido na mesma hora) |
| Stress 4000 quadros com soco real | VIVO, `fora=0`, `maxstuck=0` | **VIVO, `fora=0`, `maxstuck=0`, `timeovers=7`** |
| Repro (menu/rounds/transições) | `resets=0`, `stuck=0`, `PREV=113` | **`resets=0`, `stuck=0`, `PREV=113`** |
| Caixas (HITBOX) | PLOW 82–88 | **PLOW 82–88** |
| Escurecimento (`mame_v40_dark.lua`) | SHA sempre `ffff` | **SHA sempre `ffff`** |
| Ghost (`mame_v21_ghost43.lua`) | log X | **log idêntico ao da V42** |

Observação de bancada corrigida nesta versão: a régua antiga (`v44_menu_ok.py`)
pedia o `N` da aba na linha de comando. Em combate o cinto aperta botões e a aba
muda (TREINO = 4 linhas ⇒ N=5, DUMMY/MISC = 3 linhas ⇒ N=4), o que fazia o rodapé
parecer ausente em 96/140 quadros. A `tools/v44_menu_ok2.py` detecta o `N` por
quadro a partir da própria moldura, e o resultado acima usa essa régua.
