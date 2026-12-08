# V86 - caixas com cache de pose por lutador (andamento)

Meta pedida: fase `0100` (so caixas) cair de 46 para <= 42 e `1100` de 51 para
<= 47, com as seis caixas precisas e sem flicker. Baseline/controle:
`41/44/46/51`, chip `/tmp/chip_blk1.bin` CRC `D5AF5DF5`. O build default
(`bash tools/v49_build.sh 0 out 1 1 0`) com as edicoes desta sessao continua
reproduzindo `D5AF5DF5` (conferido: `/tmp/chip_ctrl_v86b.bin`).

## O que ja estava provado (nao redescobrir)
- Escrever registro na fila = gratis (sonda PWRITE: `rec` 233->153 e MED parado).
- Numero de azulejos por registro nao compra nada (BLK 1/4/8 identicos).
- Marcar POR ENTRADA piorou (53 vs 51): a chave tem de ser por POSE.
- Ablacao das tarefas nativas e das classes de objetos nativos libera zero quadro.
- A fila nao persiste: tem de reemitir tudo todo quadro (senao flicker).
- Custo esta na aritmetica antes da escrita (tabelas, 5 passadas, clamp, nx/ny).

## Implementacao desta rodada (tools/v37_boxes.inc)
Knob novo `GH_V86_POSE` (default **0** => chip continua `D5AF5DF5`), knob de
execucao `GH_V86_ON` em `0xFF7A3C` (piado por ENV), janela do cache
`0xFF7100..0xFF775F`, apoio em `0xFF7D28..0xFF7D7B`.

Blocos (por lutador, `GH_V86_BLK` = 816 B = 48 de cabecalho + 96 registros):
`+0 posx`, `+4 base_y`, `+8..35 K0..K6`, `+36..43 bbox (minL,maxR,minT,maxB)`,
`+44 nrec`, `+46 assinatura`.

Chave (o que a geometria le, nada alem): K0 anim `0x1a`, K1 hbox `0x34`,
K2 campo `0x64`, K3 campo `0x68`, K4 campo `0x6c`,
K5 = amarela_viva<<16 | flip(0x12)<<8 | modo(0x03),
K6 = 0x143 | 0x181<<8 | 0x1a1<<16 | 0x1bf<<24.

Posicao NAO esta na chave: vira um delta `(dx<<16)|(dy&0xFFFF)` somado ao long de
coordenada de cada registro (o long de code/attr e copiado reto). So pode
deslocar bloco gravado sem nenhum clamp/rejeicao (o bbox prova: L<0 => minL<0,
R>383 => maxR>383, T<0 => minT<0, B>223 => maxB>223, e rejeicao arrasta um
destes porque L<=R e T<=B) **e** `GH_V38_C2 == GH_V38_C3` (guarda atomica nao
cortou retangulo). Com `dx=dy=0` o hit e exato e o clamp nao importa.

Ordem de desenho mudou de intercalada-por-passada para POR LUTADOR (P1 e depois
P2) para o stream de cada lutador sair contiguo na fila. Justificativa medida:
com arestas assadas 14 retangulos x `GH_V46_COST`=14 = 196 <= `GH_V38_LOWN`=224,
entao a ordem das passadas deixou de sacrificar retangulo (unico efeito: quando
duas linhas se cruzam, o traco do P1 fica por cima).

`GH_V86_OK` = POSE != 0 && MIR == 0 && BAKED != 0. Amarela: no hit, se o campo do
jogo (`0x64/0x68`) esta zerado e a trava estava viva, `.v86_try` desconta
`GH_V38_YTMR` para a caixa amarela nao virar eterna.

## Censo de RAM (prova da janela)
- Historico (`reversal_impl/mame_ram_free_scan.lua`, 0xFF7800..0xFF7FFF): LIMPO
  de 0xFF7800 ate 0xFF7F7E, sujo so em 0xFF7F00..0xFF7F7E (flags).
- Novo (`reversal_impl/mame_v86_ramscan.lua`, 0xFF7000..0xFF7800, chip entregue):
  a 1a rodada nao chegou a luta (`luta_em=nil`, varreu so boot/attract); os 16
  blocos de 128 B sairam limpos mas SEM prova de luta. Roteiro corrigido (moeda
  1100/1120, 1P 1160, 2P 1240, personagens forcados em 1250, HUD+HITBOX a cada
  15q, soco/chute/pulo, reporte em 1400q de luta). **PENDENTE**: relancar e
  conferir 0xFF7100..0xFF775F limpos DURANTE a luta. Se sujo, mover a janela
  (candidatos limpos: 0xFF7800..0xFF7926, 0xFF7970..0xFF79FF,
  0xFF7A40..0xFF7ABF, 0xFF7C00..0xFF7CFF = sombra morta do carimbo) e reduzir
  `GH_V86_NREC`.

## Estado do build (pendencia imediata)
1. Default com as edicoes: **OK**, `D5AF5DF5` reproduzido.
2. Variante ON falhou no assembler; causas achadas:
   - `lsl.l #16` / `lsl.l #24` nao existem no 68000 (shift imediato 1..8) ->
     trocar por duas/tres voltas de `lsl.l #8`.
   - ramo sem sufixo virava `.s` e estourava -> 30 ramos ja trocados para `.w`.
   - o init que eu pus no caminho da sentinela (110 B) estourou o `beq.s
     .v37_vivo` da V36 -> init reduzido a `clr.b GH_V86_ON`; a validade do bloco
     passou a morar na assinatura `GH_V86_FLAG` (0xA500 = pode deslocar, 0xA501 =
     so posicao exata; RAM sobe 0xFF no boot => bloco ja nasce invalido) e os
     contadores de diagnostico viraram todos `addq.l #1` (0xFFFFFFFF vira 0 na
     primeira volta, entao o lixo do boot se cura sozinho).
3. Depois de montar: medir com oraculo emparelhado (mesmo chip, ENV 0 vs 1)
   acrescentando o 6o digito do codigo de fase em
   `reversal_impl/mame_v48_engine4.lua` (funcao `abre`, junto do poke de
   `0xff7d10`), entao flick real, print de precisao e bateria V47; so depois
   tocar `delivery/`.

## Como medir (comandos exatos)
```
bash tools/v86_build.sh 1 /tmp/chip_v86.bin             # variante com o cache
bash tools/v49_build.sh 0 /tmp/chip_ctrl_v86.bin 1 1 0  # controle D5AF5DF5
# no lua do oraculo, dentro de abre():
#   prog:write_u8(0xff7a3c, tonumber(os.getenv('V86_POSE') or '0')
#                 + 16*(tonumber(c:sub(6,6)) or 0))
V51_CHIP=/tmp/chip_v86.bin V54_FASES="0000,1000,0100,1100" timeout 900 bash tools/v54_med.sh "v55#v86a"
bash tools/v83_flick_real.sh /tmp/chip_v86.bin
bash tools/v53_shot.sh /tmp/chip_v86.bin "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v86box "soco,forte,p2soco,p2chute" 0 1
bash tools/qa_v47_battery.sh all /tmp/chip_v86.bin roms_v55gfx 86
```

## MEDICAO (rodada 1 emparelhada, mesma janela, 2026-12-08 01:56)
Chips: controle `/tmp/chip_ctrl_v86.bin` CRC `D5AF5DF5` (identico byte a byte a
`/tmp/chip_blk1.bin`) e novo `/tmp/chip_v86.bin` CRC `EEFB3F45` (ROM3 nao muda,
`CBD630E9`).  Arvore `roms_v55gfx`, tag `v55#v86b` / `v55#v86b0`.

| fase | controle | novo | rec controle | rec novo | til controle | til novo |
|------|----------|------|--------------|----------|--------------|----------|
| 0000 | 41 | 41 | 153 | 153 | 39168 | 39168 |
| 1000 | 44 | 44 | 186 | 186 | 47616 | 47616 |
| 0100 | 46 | **43** | 233 | **233** | 59648 | **59649** |
| 1100 | 51 | **47** | 266 | **266** | 68096 | **68096** |

`rec` e `til` IGUAIS nos dois chips: prova de que o cache emite os mesmos
registros (nao e ganho por parar de desenhar).  `PREV`/`PLOW` iguais (0/80 e
34/80).  Estatisticas da fase 0100: `exato=797 desloca=63 miss=338 grande=0
overflow=0 stores=340` => 72% dos quadros-por-lutador saem do cache.  Meta
`1100<=47` ATINGIDA; `0100<=42` falta 1.

## DIAGNOSTICO QUE QUASE MATOU O TRABALHO (prova)
A primeira versao gravava o bloco LENDO o pool de volta depois do desenho.  O
dump mostrou `nrec=40`, `ass=a500` e os 40 registros TODOS ZERO, e `rec` caindo
233 -> 154: a leitura da fila devolve zero enquanto o banco esta inativo (fato ja
documentado na V81: `Ler so 0x700000 devolve tudo zero (banco inativo)`).  A
correcao e o **espelho no PWRITE**: quem escreve o long na fila tambem entrega o
mesmo long para `(%a2)+`, que `.v86_um` aponta para o bloco do lutador.  %a2 e o
registrador morto deste build (`GH_V40_MIR=0` => o espelho `GH_V38_LOWB` nunca e
escrito) e a base do bloco fica em `GH_V86_CURBLK` (0xFF7D78).  Com isso `rec`
voltou para 233/266.

## CENSO DE RAM COM LUTA (prova da janela, rodada 2)
`reversal_impl/mame_v86_ramscan.lua` com o chip entregue, HUD+HITBOX ligados,
luta real (luta em q3458, varridos ate q4859, 1400 quadros de luta com soco,
chute e pulo): **todos os 16 blocos de 128 B de 0xFF7000..0xFF7800 com
`alterados=0`**.  Janela do cache entao 0xFF7100..0xFF77DF (2 blocos de 880 B,
`GH_V86_NREC=104` > 98 que e o teto real por lutador = 7 retangulos x
`GH_V46_COST`=14) e apoio em 0xFF7D28..0xFF7D7B (fora do alcance da pilha
privada, que mora em 0xFF7D80..0xFF7EF0).

## PROXIMO PASSO (refino da chave, ainda nao validado)
A chave atual usa o ponteiro de animacao (`long@0x1a`) como K0.  Isso desperdica
acertos: duas frames de animacao diferentes com os MESMOS ids dao as MESMAS
caixas, porque .v37_lutador so le do frame de animacao os bytes `+8 +9 +0A +0C
+0D` (tabela GH_V37_TBL: golpe id em +0C, vulneros em +8/+9/+A, empurrao em +0D,
agarravel gated por +8/+9/+A) e todo o resto vem de `long@0x34` (hbox, ja na
chave) + dados estaticos da tabela.  Refino: K0 = os quatro bytes
`anim[8]|anim[9]<<8|anim[0A]<<16|anim[0C]<<24` e K5 ganha `anim[0D]<<24`; quando
anim ou hbox caem fora de 0x100000..0x400000, o campo da amarela (bits 16..23 de
K5) recebe 0xFF, valor que nunca aparece num bloco gravado (so 0 ou 1), entao
pose invalida nao casa com cache gravado.  Custo: 5 leitura de byte (~100 ciclos)
no lugar de um recomeco de ~2000.  Espera-se miss cair de 28% para ~15% e a fase
01 ir de 43 para 42.

## V86c - CHAVE POR GEOMETRIA (ids do frame), RESULTADO
Trocar K0 (ponteiro do roteiro) pelos cinco bytes do frame de animacao que
.v37_lutador consulta (+8/+9/+A/+0C no K0 e +0D nos bits 24..31 de K5), com
pose fora de 0x100000..0x400000 marcada por amarela=0xFF (valor que nunca existe
num bloco gravado, entao nunca casa):

rodada emparelhada 2026-12-08 02:07, chip `/tmp/chip_v86c.bin` CRC `9B47E3B6`
vs controle `D5AF5DF5`:

| fase | controle | V86b (chave-ponteiro) | V86c (chave-ids) |
|------|----------|----------------------|------------------|
| 0000 | 41 | 41 | 41 |
| 1000 | 44 | 44 | 44 |
| 0100 | 46 | 43 | **42** |
| 1100 | 51 | 47 | **45** |

`rec`/`til` identicos ao controle em todas as fases (153/186/233/266 e
39168/47616/59648/68096) => desenha tudo, sempre.  Estatisticas V86c na fase
0100: `exato=1119 desloca=71 miss=8 stores=10` (99,3% de acerto; 8 misses em
1200).  Na fase 1100: `exato=2234 desloca=148 miss=16`.  Metas `0100<=42` e
`1100<=47` ATINGIDAS com folga de 2 na fase jogada.

## ENTREGA V86 (2026-12-08 02:39)
Chip `255D11D3` entregue em `delivery/v86_rom10_caixas/ssf2xjdi_training.10` com
`LEIA-ME_V86.txt` do lado.  So ROM10 muda; nenhuma EPROM de grafica foi tocada;
ROM3 continua `CBD630E9`.  Default do fonte reproduz `D5AF5DF5` (knob de
compilacao `GH_V86_CACHE` desligado).

Validado: 4 rodadas emparelhadas (41/44/42/45 vs 41/44/46/51, rec/til/PREV/PLOW
identicos), flick real APROVADO nos dois chips, foto das caixas correta e
simetrica.  Bateria v47 rodou as 12 sondas sem abort nem reset, mas os vereditos
de texto das sondas (stress/ghost/menu) nao sairam nos logs desta rodada -
pendencia formal registrada no LEIA-ME.
