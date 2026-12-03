# AVISO — por que não há ROM, binário ou imagem aqui

Este projeto é um **patch** aplicado sobre o dump do arcade **Super Street Fighter II X
(Champion Edition)** — código e gráficos pertencem à **Capcom**. O dono deste repositório usa o
dump da **própria placa** (conversão Avalaunch/Phoenix Edition) e um gravador de EPROM.

Por isso, **nada de binário de jogo é distribuído aqui**. Concretamente, estão fora do repositório:

- `.10`, `.03c`, `.04a` e qualquer outro arquivo de ROM;
- `.zip` de romset, `ssf2xjdi_training_cpu.bin` (imagem de CPU) e `payload.bin`/`payload.elf`;
- `.npy` com azulejos decodificados da ROM de gráficos;
- vídeos e despejos de memória do jogo;
- `CATALOGO_REVERSAL.json` (catálogo de reversals), por ser derivação direta do script de terceiro;
- cópias do script de treino de terceiro (POF/FightCade) — ele foi usado como **referência de
  comportamento**; a reimplementação em 68000 é nossa, mas o arquivo de terceiro não é nosso para
  redistribuir.

Nota de transparência: alguns logs em `docs/qa/` contêm **pequenas leituras pontuais** de RAM
(paleta de uma linha, 16 bytes de uma tabela de hitbox por pose) usadas como evidência de medição
— o mesmo tipo de anotação que se vê em qualquer documento de ROM hacking. Não há despejo de ROM.

O que este repositório entrega é o que dá para publicar e reconstruir: **todo o assembly
escrito, os builders, os cintos de teste, os cadernos de engenharia, os logs de medição e as
checksums das ROMs geradas**.

## O que falta para compilar

O builder lê a base do seu próprio dump:

```
prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/ssf2xjdi_training_cpu.bin
prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/romset/ssf2xjr1d.zip
```

Coloque esses dois arquivos localmente (obtidos do seu próprio hardware) e rode
`bash tools/v40_build.sh 0 chip.bin 1 0 0 0` — veja [docs/BUILD.md](docs/BUILD.md).

## Conferir que a sua ROM é a mesma que foi validada

```bash
python3 scripts/verify_checksums.py /caminho/para/ssf2xjdi_training.10
```

A V42 que está em uso na placa tem CRC32 `51D96FAA` (524 288 bytes). Se a sua bater, é a mesma.

## Uso

Uso pessoal, em hardware próprio, para estudo e treino. Nada aqui é afiliado à Capcom.
