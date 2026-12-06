# Tabela de quadros — custo de HUD / Hitbox
Super Street Fighter II X (CPS-2, conjunto `ssf2xjr1d`, placa Avalaunch/Phoenix)
Massao Okumura — 05/12/2026, MAME 0.264 no sandbox.

## Métrica

`reversal_impl/mame_v48_engine4.lua` — a sonda calibrada desde a V19: mede a
**duração do pulo neutro do P1 em quadros emulados** (mediana de 3 saltos por
fase). O 68000 tem 1/60 s de tempo real por quadro; quando sobra menos tempo
para a lógica, o pulo fica mais longo. Faixa saudável: **36–40 quadros**.

* 600 quadros por fase, fases `00` nada · `10` só HUD · `01` só Hitbox · `11` os dois.
* Personagens forçados: P1 = P2 = M.Bison (`V38_CHAR=10`); boot por fichas/start
  nos quadros 1100/1120/1160/1240 → luta sempre no quadro **3457**.
* **Estágio sempre o mesmo** (regra que você pediu): conferido pela impressão
  digital de objetos do cenário no quadro 0 — `rec=153 / til=39168` em todas as
  corridas abaixo. Uma corrida antiga da V49a dava `rec=161 / til=41216` =
  outro cenário e por isso foi descartada (era ela que produzira o 51).
* Com vídeo aberto (Xvfb + `-video soft`) a mesma configuração deu o mesmo
  número do modo sem vídeo → a janela não perturba a medição.

## Resultados (3 corridas por configuração, sempre o mesmo estágio)

| Configuração | corrida 1 | corrida 2 | corrida 3 | mediana | Δ vs "nada" |
|---|---|---|---|---|---|
| **V49a** — só HUD (`roms_v45gfx`) | 44 | 44 | 44 | **44** | +3 |
| **V49a** — só Hitbox | 45 | 45 | 45 | **45** | +4 |
| **V49a** — HUD + Hitbox | 55 | 55 | 55 | **55** | **+14** |
| **V49a** — nada ligado | 41 | 41 | 41 | **41** | 0 |
| **V51gfx** — só HUD | 44 | 44 | 44 | **44** | +3 |
| **V51gfx** — só Hitbox | 45 | 45 | 45 | **45** | +4 |
| **V51gfx** — HUD + Hitbox | 55 | 55 | 55 | **55** | **+14** |
| **V51gfx** — nada ligado | 41 | 41 | 41 | **41** | 0 |
| **conjunto da placa sem o nosso hook principal** | 44 | 44 | 44 | 44 | — |
| **idem, Hitbox** | 47 | 47 | 47 | 47 | — |
| **idem, HUD + Hitbox** | 54 | 54 | 54 | 54 | — |
| **idem, nada ligado** | 40 | 40 | 40 | 40 | — |

Repetibilidade é excelente (±0 quadro entre corridas da mesma configuração).
Ou seja: **+14 quadros com HUD e Hitbox juntos é reprodutível, e o piso com
tudo desligado é 40–41 quadros.**

## O que a terceira linha ensina (e por que ela não é "ROM stock")

Eu chamava `qa_v20_tree/roms_stock/ssf2xjr1d.zip` de baseline puro. Caça de
`jmp #$38xxxx` nas ROMs de programa mostrou que **o dump da sua placa já traz
cinco hooks próprios para o slot da EPROM 10**:

| ROM | offset CPU | destino | em quais conjuntos |
|---|---|---|---|
| sfxjd.03c | 0x1C12 | 0x380C04 | todos |
| sfxjd.03c | 0x1C26 | 0x380C1E | todos |
| sfxjd.03c | 0x7F06E | 0x380BB2 | todos |
| sfxjd.04a | 0x69972 | 0x380C38 | todos |
| sfxjd.04a | 0x69986 | 0x380C56 | todos |
| sfxjd.03c | 0x1BB4 | 0x383FD2 | só nossos builds |
| sfxjd.03c | 0x782A0 | 0x382794 | só nossos builds (hook principal) |

Nessa linha o hook principal está ausente, mas os cinco hooks da placa ainda
chamam o payload que está no slot — e ela desenha exatamente os mesmos
objetos (153 → 186 → 233 → 244 registros, igual ao hack). Então ela mede o
mesmo trabalho, não o jogo original. Diferença real entre as duas: 1 quadro.

**Conclusão honesta:** o custo de +14 quadros está no ato de desenhar (HUD e
caixas viram dezenas de registros de objeto a mais por quadro), e não em um
caminho que dá para simplesmente desligar. É por isso que o plano V51 continua
sendo o certo: **mover o painel para a camada SC2 (tiles de 16×16)**, que o
jogo já desenha de graça, em vez de criar registros de objeto por quadro.

## Linha "ROM stock" de verdade

Falta um arquivo para isso. O set legítimo `ssf2xj` (Japan 940223, que você
mandou) carrega, mas o MAME 0.264 exige o BIOS QSound `dl-1425.bin` com CRC
`d6cf5ef5`; no nosso kit só existe a versão `6ebed2ee` (24 576 bytes). Esse
arquivo fica na instalação do seu MAME do Windows (dentro de `qsound_hle.zip`,
ou da pasta de BIOS ao lado do `mame.exe`) se você já rodou qualquer CPS-2 com
som. Com ele, eu mediria o original puro na mesma sonda e a tabela fica completa.

Enquanto isso, o valor de referência histórico para o jogo sem código de treino
é **36–40 quadros** (`abctl`/`abcp` = 40, `abff8300`/`abff8500` = 36), e nosso
"nada ligado" já está em 40–41.

## Meta

| Coluna | Hoje | Meta V51 | Meta V52 |
|---|---|---|---|
| nada | 41 | 41 | 41 |
| só HUD | 44 | **41–42** (painel em SC2) | 41 |
| só Hitbox | 45 | 45 | **42–43** (cache de geometria) |
| HUD + Hitbox | 55 | **42–45** | **≤ 43** |

## Prints reais (jogo rodando com vídeo, mesma configuração da tabela)

Pasta: `qa/v37/v51shot3/` — 1024×768, capturados com `ffmpeg x11grab` sobre Xvfb.

* `probe30.png` — **a luta com HUD + as 6 caixas ligadas** (é o print bom)
* `probe15.png`, `shot1.png`, `shot2.png`, `shot3.png` — ROUND 1 e arredores
* `shot4..6.png` — tela preta (MAME já tinha encerrado; descartar)
