# Falha de boot da V10 — causa raiz real (fechado em 2026-11-22)

## Resumo
Nunca foi RAM realocada, nunca foi displacement de branch, nunca foi o layout do chip.
O `rev_init_v10` carregava o contador do loop de limpeza com **`move.b #32-1,%d1`**
(encoding `123c 001f`), que escreve só o byte baixo de D1 e deixa os bits 8..31 com o
**lixo do chamador**. O `dbra` então rodava muito mais que 32 vezes e a varredura
`move.b %d0,(%a0)+` percorria **milhares de bytes de RAM viva do jogo** a partir de
`0xFF7950`, matando o boot (`0xFF8008` preso em `0x0000`, sem `0x0002` no frame 1023).

Correção: `moveq #32-1,%d1` (`721f`), que zera o registrador inteiro.

Por que a biseção anterior apontou para a janela de RAM: os casos X2 (loop NOPado) e
X3 (constantes NOPadas) diferiam no *número de varreduras*, não no endereço — X2 não
varria nada e X3 varria sem limite. A sonda Lua que escreve exatamente 32 zeros por
frame em `0xFF7950`, `0xFF7F80`, `0xFF7AC0`, `0xFF7D00`, `0xFF7E80..0xFF7EE0` e até no
meio do bloco do jogo **não mata nada** (luta real no frame 2029, HP do P2 caindo),
o que refute a hipótese de posse da janela. Ferramenta: `mame_zero_probe.lua` +
`run_zero_probe.sh` (com controle `ZERO_WIN=none`).

## Segundo defeito, do hook
O jogo forma o ponteiro do objeto com a palavra alta cheia: `%a6 = 0xFFFF884E`
(medido: `D_NATIVE=FFFF884E`, 3605 amostras). O `cmpa.l #0x00ff884e,%a0` do trampoline
nunca casava, então `REV_D_APPLY` ficou em 0 por muito tempo. Correção:
`.equ OBJ_REV_P2, 0xffff884e`.

## Estado do QA após as correções (MAME 0.264, romset V10 com hook real na ROM3)
`bash reversal_impl/run_v10_qa.sh engine` → luta no frame 3506, P2 = Ken (`char=04`).

| caso | hook | apply | fired | prova visual/numérica |
|---|---|---|---|---|
| REV desligado | 1372 | 0 | **0** | nenhum disparo com modo OFF ✓ |
| FIXO id=4 forca=2 | 1502 | 26 | **1** | `0E → 0C` em 21 frames, `+0x88=04`, HP do P1 `7FFF→7FD3` |
| UMA | 3014 | 78 | **3** (+1 no caso) | um disparo por rearmação ✓ |
| ALEAT | 4148 | 181 | **7** | ids/forças sorteados (id/str voltam 0 depois do sorteio) ✓ |

`mame_v10_verify.lua` registra a sequência por episódio (`0E` dano → `0C` especial →
`00` recuperação) e o dano causado no P1, que é a prova de que o golpe é nativo de
verdade (não mockup).

## Pendência conhecida (defeito visual restante)
Aba DUMMY do menu renderiza as três linhas visíveis com o rótulo `STUN` e o ciclado
aplica `SEMPRE` em todas ✗ — o mapeamento linha→índice global nos hooks
`rev_menu_rows_v10` / `rev_map_row_v10` / label / value está errado para a 4ª linha
(REV, índice global 8). O texto cirílico que aparece no fundo das capturas é arte
nativa do cenário (presente também com o menu fechado), não é regressão.

## Mapa de RAM definitivo do apêndice
* Estado: `0xFF7950..0xFF795D` + `REV_MAGIC` em `0xFF795E` (varredura de 32 bytes em
  `0xFF7950..0xFF796F`, agora com tamanho correto).
* Diagnósticos: `0xFF7AF0` hook bruto, `0xFF7AF2` apply, `0xFF7AF4` fired,
  `0xFF7AF6` expire, `0xFF7AF8` skip; `0xFF7960` episódios, `0xFF7962` estado visto,
  `0xFF7964` long último `%a6`, `0xFF7968` long `%a6` do P2, `0xFF796C` chamadas com
  palavra baixa `884E`, `0xFF796E` chamadas em que o `cmpa.l` casou.
* `0xFF7F00..0xFF7F7F` continua sendo o bloco do V9S (intocado).

## Nota sobre o ambiente do usuário
O pacote que rodou no PC e na placa é a **V9S**
(`SSF2X_V9S_SOMBRA_HUD_NAO_TESTADA.zip`, ROM10 SHA
`2f3e2599a61e745564d597a29376165ea77e9dbe2e832ef8d8135ad4142b1338`), entregue sob o
pedido explícito de não testar. A V10 nunca foi para lá; por isso o relato dele de
"rodou tudo" e o meu de "V10 não bootava" eram ambos verdadeiros.
