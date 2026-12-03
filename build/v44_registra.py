#!/usr/bin/env python3
# Registra a V44 (flicker do menu) no CHANGELOG e nos cadernos, sem reescrever nada.
import pathlib

ROOT = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')

V44 = '''## V44 — menu de treino espelhado nos dois bancos (entrega atual)

**ROM10 `248E997A`** (md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`, 524 288 B) em
`delivery/v44_rom10_menu_espelhado/`. ROM3 `CBD630E9` e ROM4 `F7CD4133` inalteradas.

**Pedido**: "quem ainda flicka é o menu de treino (aquele do Start)".

**Causa medida.** O motor troca o banco de objetos exibido durante a IRQ — está escrito no
código nativo do wrapper (linha 271 do `.s`): *"The game swaps object banks during IRQ; keep
the overlay in both"*. `emit_char` (texto/números) obedece e escreve nos dois bancos; o
`WREC2` usado por `gh_v34_menu_bg_v34` (fundo quadriculado + moldura) escrevia em **um só**.
Prova quantitativa (`reversal_impl/mame_v44_mprobe.lua`, que varre o banco espelhado em
0x709368 procurando o primeiro registro do fundo, `0xe0700040 / 0xf2700109`):
presente em **0 de 240 quadros** na V42 e em **133 de 140** na V44. Complementos:
`v44_shift.py` mostrou que no quadro ruim o palco e o HUD são pixel-idênticos (erro 0, sem
deslocamento) — só a área da caixa muda; e a sonda de estágio (`mame_v44_mstage.lua`) provou
que a rotina do fundo roda em 140/140 quadros, ou seja, não era caminho de desenho faltando.

**Concerto.** Macro `WREC2M` (mesmo corpo do `WREC2` + 2 `move.l` no banco de `%a3` e
`addq` paralelo), aplicada nos 5 laços de `gh_v34_menu_bg_v34` (fundo, linha de cima, linha
de baixo, lateral esquerda, lateral direita). `%a3 = %a1 + 0x8000` inicializado na entrada.
Custo: +68 bytes de payload e ~26 ciclos por registro **somente com o menu aberto**; as
barras (`WREC2` nas linhas 371/479) não foram tocadas.

**Medição (`tools/v44_menu_ok2.py`, régua de caneta sólida com N detectado por quadro).**

| cenário | V42 | V44 |
|---|---|---|
| menu parado, aba TREINO, 140 quadros | topo 8/140, rodapé 8/140, laterais 8/140, cabeçalho 8/140 | **0/140 em todas as regiões** |
| menu + P1/P2 batendo de verdade | topo 8/140, rodapé 8/140 | **topo 0/140, rodapé 0/140** |
| menu + P1/P2 + flag de caixas reafirmado | — | 1/140 (apenas o quadro em que o menu abre) |

**Regressão completa na candidata:** MED 41/45/46/54 — **idêntico ao controle V42 medido na
mesma sessão** (o 41/44/46/53 gravado na V42 era variância de execução, não número fixo);
`v43_flick.py` painel 0/140; stress 4000 quadros com soco real `VIVO fora=0 maxstuck=0
timeovers=7`; repro `resets=0 stuck=0 PREV=113`; caixas `PLOW 82–88`; dark `SHA=ffff`
(sempre); ghost `mame_v21_ghost43.lua` com log byte a byte igual ao da V42.

**Artefatos de bancada derrubados nesta rodada (ficam documentados para não repetir):**
1. O `tools/v40_build.sh` roda o python dentro de um pipe (`| tail`), então **falha do
   montador não interrompe o script** e ele entrega a ROM antiga com aparência de sucesso —
   aconteceu duas vezes (o chip "v44fix" chegou a ser o V39). Toda build agora confere
   `grep -c "Error|Traceback"` no log antes de usar o chip.
2. `tools/v44_menu_ok.py` pedia `N` fixo: em combate o cinto aperta botões e a **aba muda**
   (TREINO = 4 linhas ⇒ N=5; DUMMY/MISC = 3 linhas ⇒ N=4), o que fazia o rodapé parecer
   ausente em 96/140 quadros. A V44 tem 80 registros (N=4) e 91 (N=5) exatamente por isso.
3. Marcador de sonda colocado no *fall-through* do rótulo do teto (`wg\\@:`) marca "perda"
   em todo registro: o `clip=PERDEU` dos 140/140 quadros era a sonda, não o hack.
4. Campos de input do `ssf2xjr1d` no MAME 0.264 são espalhados: B1..B3 dos dois jogadores em
   `IN0`, B4/B5/B6 do P1 em `IN1`, **B6 do P2 em `IN2`** — daí os `nil` nos cintos; resolvido
   com lookup por nome em todas as portas (`qa/v37/ports.txt` é o dump).
5. No 68000 mínimo, `addi.l #imediato,%aN` não existe (montador: *operands mismatch*);
   espelho de banco usa `adda.l`.

**Pendência observada, não alterada:** ao abrir o menu o flag de caixas vai a 0
(`tools/v37_boxes.inc:415` é o único `clr.b GH_V37_HIT_ON`), então menu e caixas ligadas não
coexistem nesse momento — comportamento idêntico ao da V42, deixado como está.

'''

ch = ROOT / 'CHANGELOG.md'
t = ch.read_text()
assert '## V44 —' not in t
marc = '## Próximos passos (backlog, não implementado)'
i = t.index(marc)
assert i > 0
t = t[:i] + V44 + t[i:]
t = t.replace('- **V44 (candidata)**: menos **registros** por quadro',
              '- **V45 (candidata)**: menos **registros** por quadro')
ch.write_text(t)
print('CHANGELOG: V44 inserida, backlog renomeado para V45')

PARTE26 = '''
---

## PARTE 26 (03/12, 04h40) — V44: o flicker do MENU era banco de objetos, e acabou

**Regra confirmada pela terceira vez:** tudo que a gente desenha vai nos DOIS bancos, todo
quadro. O painel (V42) e as caixas (MIR=1) já iam; o fundo/moldura do menu iam em um só —
por isso só o menu flickava. Ver `V44_NOTAS.md` para os medidores e `CHANGELOG.md ## V44`
para a tabela antes/depois.

Números da entrega: ROM10 **248E997A** / md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`,
+68 bytes de payload, hook seguem 0x382794, MED **41/45/46/54** igual ao controle V42
medido na mesma hora, stress VIVO (fora=0), repro resets=0, caixas PLOW 82-88,
painel flick 0/140, ghost identico a V42, menu parado 0/140 e menu em luta 0/140
(topo/rodape/cabecalho).

O que NOVA entrada de bancada vale ouro e nao deve se perder:
- `tools/v40_build.sh` **nao falha** se o python falhar (pipe com `| tail`). Sempre conferir
  `grep -c "Error|Traceback"` no log da build antes de acreditar em qualquer CRC.
- `tools/v44_menu_ok2.py` e `tools/v44_shift.py` + `tools/v44_corr.py` sao as reguas do menu.
  Em combate a aba TROCA sozinha (os cintos apertam botao), entao regua com N fixo mente:
  80 registros = N4 (DUMMY/MISC), 91 = N5 (TREINO).
- `addi.l #0x8000,%a3` nao existe no 68000; use `adda.l`.
- Dump de campos de input em `reversal_impl/qa/v37/ports.txt` (B6 do P2 esta em IN2!).
- Sondas: `GH_V44_*` em 0xff7d10/11/12/14 (area livre medida) com `tools/v44_probe2.py`;
  o chip delas esta em /tmp/chip_v44probe2.bin (CRC 84DD9123) e NAO e entrega.
- Fontes limpos desta versao: `/tmp/v21_hud_v44fix.inc` (com o WREC2M, sem sondas) e
  `/tmp/v21_hud_v42.inc` (V42) e `/tmp/v21_hud_v44probe.inc` (com sondas da rodada 1).

Pendencia que ficou registrada (nao mexi): abrir o menu zera `GH_V37_HIT_ON`
(`tools/v37_boxes.inc:415`), entao caixas + menu aberto nao convivem. Igual desde a V42.
'''

v40 = ROOT / 'reversal_impl/V40_NOTAS.md'
a = v40.read_text()
if 'PARTE 26' not in a:
    v40.write_text(a.rstrip() + '\n' + PARTE26)
    print('V40_NOTAS: PARTE 26 appended')
else:
    print('V40_NOTAS: PARTE 26 ja existia')

VER = '''
## VEREDITO (03/12 04h40) — V44 entregue

Causa provada: os registros do fundo/moldura do menu saiam por `WREC2`, que escreve num banco
so, enquanto o jogo troca o banco exibido na IRQ. Varredura da sonda no banco espelhado
(0x709368) achou o primeiro registro do fundo (`0xe0700040 / 0xf2700109`) em **0 de 240**
quadros na V42 e em **133 de 140** na V44.

Concerto: macro `WREC2M` (`tools/v44_mirror.py` faz a ediçao de forma reprodutivel) nos 5
laços de `gh_v34_menu_bg_v34`, com `%a3 = %a1 + 0x8000` na entrada. +68 bytes de payload.

Medicao final (regua com N por quadro, `tools/v44_menu_ok2.py`):

| cenario | V42 | V44 |
|---|---|---|
| parado, aba TREINO | topo 8/140, rodape 8, laterais 8, cabecalho 8 | **0/140 em tudo** |
| P1/P2 batendo | topo 8/140, rodape 8/140 | **topo 0/140, rodape 0/140** |
| batendo + flag de caixas reafirmado | - | 1/140 (so o quadro da abertura) |

Regressao: MED 41/45/46/54 identico ao controle V42 na mesma sessao; painel flick 0/140;
stress 4000 VIVO (fora=0, maxstuck=0, timeovers=7); repro resets=0 PREV=113; caixas PLOW
82-88; dark SHA sempre ffff; ghost (mame_v21_ghost43) log identico ao da V42.

Artefatos de medicao descartados no caminho (nao sao bugs do hack):
1. `clip=PERDEU` em 140/140: meu marcador foi escrito no fall-through do rotulo do teto,
   entao disparava em todo registro. Corrigir se reusar `tools/v44_probe2.py`.
2. "rodape ausente em 96/140": a aba mudava durante o cinto (N=5 -> N=4) e a regua antiga
   usava N fixo. Os 80 vs 91 registros de `R1` sao exatamente isso.
3. `v44_mflick.py` com faixa grande media o palco atraves do xadrez 50%.

ROM da entrega: `delivery/v44_rom10_menu_espelhado/ssf2xjdi_training.10`
CRC32 **248E997A**, md5 `0aaeaa9e9bcd96141db49c424e7d1bd6`.
'''

v44 = ROOT / 'reversal_impl/V44_NOTAS.md'
b = v44.read_text()
if 'VEREDITO (03/12 04h40)' not in b:
    v44.write_text(b.rstrip() + '\n' + VER)
    print('V44_NOTAS: veredito appended')
else:
    print('V44_NOTAS: ja tinha veredito')
