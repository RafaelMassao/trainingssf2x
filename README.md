# Super Street Fighter II X — Modo de Treino em ROM (hack 68000, CPS-2)

Hack de ROM do **Super Street Fighter II X: Champion Edition** (versão japonesa
`ssf2xjr1d`, placa **Avalaunch / Phoenix Edition**) que coloca um **modo de treino
completo dentro da cartridge**, sem emulator, sem script Lua, sem FightCade.
Todo o trabalho é assembly 68000 escrito do zero, montado com
`m68k-linux-gnu-as -m68000` e enxertado na **EPROM 10** da placa + um `jmp` na
ROM3.

Autor do projeto e dono do hardware: **Massao Okumura**. Engenharia, medições e
código de máquina: sessão Manus (dec/2025 – dez/2026).

---

## Estado de entrega

| Item | Valor |
|---|---|
| ROM10 (slot 10) | **V44** — CRC32 `248E997A`, 524 288 bytes |
| ROM3 | `sfxjd.03c` — CRC32 `CBD630E9` (só o hook em `0x782A0` → `jmp 0x382794`) |
| ROM4 | `sfxjd.04a` — CRC32 `F7CD4133` (intacta, original) |
| Emulador de referência | MAME **0.264**, set `ssf2xjr1d` |
| Flicker do HUD | **0 quadros ruins em 140** (desde a V42) |
| Flicker do menu de treino | **0 quadros ruins em 140** (V44: fundo/moldura espelhados nos dois bancos) |
| Custo (mediana do pulo, 00/10/01/11) | **41 / 45 / 46 / 54** quadros — idêntico à V42 medida na mesma sessão |
| Stress 4000 quadros batendo de verdade | **VIVO** (`maxstuck=0`, `fora=0`, 7 TIME OVERs) |

Instruções de gravação e instalação no kit: **[docs/INSTALACAO.md](docs/INSTALACAO.md)**.

## O que o modo de treino faz

**HUD do Boxer (P1)**, no canto esquerdo, compacto:
- carga dos especiais nos níveis **2 / 4 / 6 / 8 / 10 / 12** (G.Straight, G.Upper,
  Headbutt, STRAIGHT, UPPER DASH, SUPER), com o número encostado no nome;
- **duas barras de stun do P2**: a de cima é o contador que enche até o limite
  **34** (stun), a de baixo é o cronômetro da janela — se o próximo golpe não cair
  antes de ela zerar, o contador recomeça; a cor progride verde → amarelo →
  laranja → vermelho;
- textos **GRAVANDO / TOCANDO** do ghost;
- moldura quadriculada e divisória fina de 1 px (mesma cor do padrão do painel).

**Menu de treino** (segurar **Start**): abas **TREINO / DUMMY / MISC** com cursor
travado nas pontas (não rotaciona). Itens: vida e super cheias, stun do dummy
(`Normal / Nunca / Sempre`), posição inicial do dummy (8 direções travadas no
manche do P2), reversal do dummy (fixo ou aleatório, com escolha de golpe e
força; `Agarrao` só permite Médio/Forte), HUD do Boxer, e na aba **MISC** o
ligador de **HITBOX**.

**Reversals** (o coração do treino): o dummy responde a hit, hit bloqueado,
knockdown brandinho e knockdown pesado, e faz **reversal-throw em 1 frame** — o
instante exato em que o adversário solta ou que a caixa de agarrão abre, sem
"andar e agarrar". Aleatoriedade entre golpes e forças configurável.

**Ghost do dummy**: 2 fichas rápidas (toque PLIM-PLIM, com anti-rebote de 12
quadros e janela de 75 quadros) entram em gravação assumindo o controle do P2;
1 ficha toca o replay; menu liga/desliga o loop; buffer dividido em duas metades
de 4 664 quadros (~78 s cada) para regravações não apagarem o take anterior.

**Visualizador de caixas** (aba MISC → HITBOX): hitbox **vermelha**, hurtbox
**azul**, colisão **verde**, agarrável no chão **branca**, agarrável no ar
**quase-preta** e alcance do agarrão **amarela** (essa só enquanto o agarrão está
ativo). Linhas de 1–2 px, desenhadas **da borda real para dentro**, para a caixa
nunca parecer maior do que é.

## Por que este repositório não tem ROM

Este projeto é um patch aplicado sobre o dump da **placa do Massao**. Os bytes do
jogo são propriedade da Capcom e não são distribuídos aqui — nem os `.10/.03c/.04a`,
nem imagens de CPU, nem `.zip` de romset, nem tabelas de azulejos extraídas da ROM.
O repositório contém **todo o código que escrevemos** (assembly, builders, cintos
de teste), **todos os registros de medição** e **as checksums** das ROMs geradas,
para que qualquer build possa ser conferido byte a byte. Veja
[AVISO-SOBRE-ROMS.md](AVISO-SOBRE-ROMS.md).

## Estrutura

```
src/asm/modules/   módulos 68k vivos: v21_hud_stun.inc, v37_boxes.inc, ghost_v18.inc,
                   rev_engine_v11.inc, rev_catalog_v11.inc
src/asm/lineage/   .s do wrapper em cada etapa (v2 -> v11), para ver a evolução
src/asm/helpers/   auxiliares (fonte branca verificada na placa, paleta, HUD rápido,
                   v41_trim.s = rotina de limpeza curta lida da ROM de referência)
build/             builders Python e cascas de shell (v40_build.sh, baterias)
test/mame/         cintos Lua para MAME (flicker, MED, stress, persistência, caixas)
test/measure/      medidores (v43_flick.py, pens_v40.py)
docs/              cadernos, planos, reviews por versão (texto original do laboratório;
                   veja docs/README.md para o mapa de onde cada coisa foi parar aqui)
docs/qa/           ~860 logs de medição que sustentam cada decisão
docs/evidence/     as imagens que provam as decisões
data/              CRC32/MD5 das ROMs de entrega, manifests, catálogos de dados
scripts/           como este repositório foi montado
```

## Leitura recomendada

1. [docs/ARQUITETURA.md](docs/ARQUITETURA.md) — mapa da fila de objetos, RAM própria,
   hook, orçamento de ciclos e as duas regras que já custaram versões inteiras.
2. [docs/VALIDACAO.md](docs/VALIDACAO.md) — como cada ROM foi medida e qual é o gate
   de aceite antes de entregar.
3. [docs/BUILD.md](docs/BUILD.md) — como recompilar uma variante (knobs MIR/BLK/PG/ODD/LEAN).
4. [CHANGELOG.md](CHANGELOG.md) — a história V1 → V43 com números.
5. [docs/V43_PLANO.md](docs/V43_PLANO.md) — o experimento arquitetural mais recente e
   por que ele foi **rejeitado por medida** (a fila não persiste entre quadros).

## Requisitos de bancada

- `m68k-linux-gnu-binutils` (`as -m68000`, `objdump`), Python 3, numpy/Pillow para os
  medidores de imagem.
- MAME 0.264 compilado com o driver CPS-2 (os cintos usam a API Lua `manager.machine`).
- Dump pessoal do set `ssf2xjr1d` para servir de base ao builder.
