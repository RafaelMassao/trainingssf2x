# INSTALAÇÃO — gravar e rodar no kit / na placa

## 1. O que gravar

| EPROM | Arquivo | Slot na placa | CRC32 | Quando precisa regravar |
|---|---|---|---|---|
| ROM10 | `ssf2xjdi_training.10` | **10** | **`248E997A`** (V44) | sempre: é onde mora todo o modo de treino |
| ROM3 | `sfxjd.03c` | 3 | `CBD630E9` | só uma vez (contém o hook em `0x782A0`) |
| ROM4 | `sfxjd.04a` | 4 | `F7CD4133` | **nunca** — é a original |

Tamanho do arquivo: 524 288 bytes = EPROM **27C512** (512 KiB, 32 pinos), que é o que o slot 10
da conversão aceita. A V44 **não exige** tocar em 3 e 4 se elas já são dessas CRCs: grave só a 10.

Checksums completas (inclusive md5 do chip em ordem de CPU) em `data/CRC32.txt`. **Os binários não
estão neste repositório** — veja `AVISO-SOBRE-ROMS.md`.

## 2. Ordem de teste recomendada (foi a que usamos na bancada)

1. Gravar **3 e 4** e conferir se o jogo sobe (tela de título/attract). Sobe → a placa é
   compatível com o conjunto base.
2. Gravar a **10** no slot livre. Com a 3 já hookada, o menu de treino aparece segurando **Start**.
3. Conferir no leitor de EPROM que o conteúdo gravado bate com a CRC esperada. `dl-*.bin` com
   `WRONG CHECKSUMS` no MAME indica dump/eprom com byte errado — não é bug do hack.

## 3. Testar no emulador antes de gravar

- MAME **0.264**, set **`ssf2xjr1d`** (Super Street Fighter II X, Japan 940223, Rev D).
- Coloque os três arquivos dentro da pasta do set (o kit do Massao usa um `.bat` que aponta o
  `rompath`; o nome do zip/set deve ser `ssf2xjr1d`).
- Comando usado na bancada (sem som, HLE):

```bash
mame ssf2xjr1d -rompath "<pasta-do-set>;<dependencia_sem_som>" \
  -video none -sound none -skip_gameinfo -nothrottle
```

- Para o modo sem crédito/lockout chato nos testes de ghost: `-nocoin_lockout` (é comportamento de
  gabinete, não da ROM — com lockout ligado o MAME para de responder à IN2 depois de ~9 fichas).

## 4. Como usar dentro do jogo (resumo do que foi acordado)

- **Segurar Start** abre o menu de treino; soltar com B2; **B3** troca de aba. Cursor não rotaciona
  no fim da lista.
- Abas: **TREINO** (vida/super cheias, stun do dummy `Normal/Nunca/Sempre`), **DUMMY** (posição
  inicial em 8 direções travadas no manche do P2, reversal `Fixo/Aleatório`, golpe e força),
  **MISC** (HUD do Boxer, HITBOX).
- **Ghost**: 2 fichas **rápido** (PLIM-PLIM) = gravar o movimento do P2; 1 ficha = tocar;
  `LOOP` na aba MISC/TREINO mantém rodando; em loop, 1 ficha para e toca de novo, 2 fichas
  rápidas regravam por cima (a metade seguinte do buffer preserva o take anterior).
- **Reversal**: o dummy responde a hit, hit bloqueado, knockdown leve/pesado e no 1º frame do
  agarrão (reversal-throw instantâneo). Com `Agarrao` sorteado, a força só pode ser Médio/Forte.
- **Caixas**: vermelho hitbox, azul hurtbox, verde colisão, branco agarrável no chão,
  quase-preto agarrável no ar, amarelo alcance do agarrão (apenas enquanto ativo).

## 5. Diagnóstico rápido (sintomas que já aconteceram)

| Sintoma | Causa confirmada | Correção |
|---|---|---|
| Menu preto na placa, HUD ok | fonte escolhida não existia na placa | usar a **fonte branca do sistema** (`avalaunch_v5_verified_helpers.s`) |
| HUD pisca só na parte nova | painel espelhando em banco único | V42: painel sempre nos dois bancos |
| Menu do Start pisca (caixa preta some, texto fica) | fundo/moldura do menu escritos em banco único; o jogo troca o banco na IRQ | V44: `WREC2M` espelha os 5 laços do fundo do menu |
| Tela escurecendo aos poucos | tabela de assinatura em RAM do jogo (`0xFF8100..`) | sombra movida para `0xFF7C00..` |
| Jogo reinicia com HUD off + HITBOX on | caminho do trim/estado | corrigido antes da V39; `mame_v40_repro.lua` mede `resets=0` |
| Lento com HUD + HITBOX juntos | orçamento do quadro (113 + 136 registros) | em aberto: reduzir **registros** (V44), nunca pular reemissão |
| Queda de FPS ao gravar/tocar ghost | trabalho no caminho do replay | V19 |
