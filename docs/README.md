# Índice da documentação

Os arquivos desta pasta são o acervo real do projeto: cadernos de engenharia escritos durante as
rodadas de medição, com datas, números e reprovações. **Eles mantêm o texto original do
laboratório**, então caminhos escritos dentro deles (`reversal_impl/qa/...`, `prototypes/...`,
`vid/...`) referem-se à árvore de trabalho de onde foram gerados. No repositório:

| No laboratório | Aqui |
|---|---|
| `reversal_impl/qa/<v>/*.log` | `docs/qa/<v>_<arquivo>.log` (863 logs de medição) |
| `reversal_impl/*.lua` e `tools/*.lua` | `test/mame/` |
| `tools/*.py`, `tools/*.sh`, `tools/*.inc`, `tools/*.s` | `tools/` e `src/asm/` |
| imagens de evidência escolhidas | `docs/evidence/` |
| ROMs das entregas | **não publicadas** — só `data/CRC32.txt` |

## Manuais escritos para o repositório

- [ARQUITETURA.md](ARQUITETURA.md) — mapa da fila de objetos, RAM própria, hook, orçamento de
  ciclos, atributo de sprite e as regras que já custaram versões.
- [VALIDACAO.md](VALIDACAO.md) — como cada ROM foi medida, os cintos, o gate de aceite e a tabela
  de resultados por versão.
- [BUILD.md](BUILD.md) — toolchain, knobs, asserções do builder e armadilhas de bancada.
- [INSTALACAO.md](INSTALACAO.md) — o que gravar em qual slot, e diagnóstico de sintomas reais.
- [ROADMAP.md](ROADMAP.md) — V44 proposta e backlog.

## Cadernos por fase (originais)

- [V40_NOTAS.md](V40_NOTAS.md) — a caçada à lentidão: 25 partes, do discovery do orçamento de
  ciclos até o veredito da V43. **O documento mais denso do projeto.**
- [V43_PLANO.md](V43_PLANO.md) — plano e veredito do experimento de bloco estático.
- [V37_ESPEC_E_CONHEIMENTO.md](V37_ESPEC_E_CONHEIMENTO.md) e [V38_ESPEC.md](V38_ESPEC.md) —
  especificação do visualizador de caixas e o conhecimento de motor adquirido no caminho.
- [V30_NOTAS_PESQUISA.md](V30_NOTAS_PESQUISA.md), [V31..V35_NOTAS.md](V35_NOTAS.md) — HUD,
  rótulos, divisória, menu, stun.
- [V18_VIABILIDADE_GHOST.md](V18_VIABILIDADE_GHOST.md) → [V19_NOTAS.md](V19_NOTAS.md) — ghost e a
  descoberta do slowdown (que deu origem à métrica do pulo).
- [V11_PLANO.md](V11_PLANO.md), [BASE_REVERSAL.md](BASE_REVERSAL.md),
  [CONTRATO_NATIVO.md](CONTRATO_NATIVO.md) — reversals.
- [../CHANGELOG.md](../CHANGELOG.md) — a linha do tempo V1 → V43 com CRC e números.
