# V90 — painel do HUD para os 16 personagens (estado real)

Chips desta etapa (CRC32 do arquivo ROM10, `python3 -c zlib.crc32`):

| chip | arquivo | CRC32 | papel |
|---|---|---|---|
| V86 | `/tmp/chip_v86.bin` | `255D11D3` | controle (HUD custa 3 quadros) |
| V89 | `delivery/v89_rom10_hud_ok/ssf2xjdi_training.10` | `04208527` | **ROM segura, entregue e validada** |
| V90 etapa 1 | `/tmp/chip_v90a.bin` | `6B4B4C0B` | QUEBRADA (painel do Boxer recredentado) |
| V90b (esta sessão) | `/tmp/chip_v90b.bin` | `6F04A141` | candidato: Boxer volta ao golden + painel por personagem |

Build: `bash tools/v88_build.sh v89 /tmp/chip_v89c.bin` → `04208527` (o default do
fonte continua reproduzindo a ROM entregue, byte a byte) e
`bash tools/v88_build.sh v90 /tmp/chip_v90b.bin` → `6F04A141`.

## 1. Por que a etapa 1 quebrou o Boxer (causa raiz medida, não hipótese)

O ramo próprio do Boxer criado na etapa 1 (`.gh_v90_nk`, em
`tools/v87_hud_zero.inc`) parecia uma cópia do corpo da V89, mas **faltava o
`moveq #0,%d0`** que a V89 fazia no topo de cada volta:

```
V89 (ok)                       V90 etapa 1 (quebrada)
  moveq #0,%d4                   move.w  (%a5)+,%d0      <-- palavra alta viva
  move.w  (%a5)+,%d4             move.b  (%a2,%d0.w),%d0
  move.b  (%a2,%d4.w),%d4        andi.w  #0x00ff,%d0     <-- limpa SÓ bits 8-15
  andi.w  #0x00ff,%d4
```

No 68000 `move.w`/`move.b` para registrador de dados **preservam as palavras
altas** e `andi.w` só alcança os bits 0-15. O `PUT87` do campo anterior devolve
`%d0 = 0xe0XX_YYYY` (é o próprio registro de posição que ele acabou de escrever).
Então, do 2º campo em diante, o índice entregue a `.gh_v90_n2` era da ordem de
2^24, o `lsl.l #1` dobrava o lixo e o par de bytes era lido **fora** da tabela
`gh_v87_dec` (512 bytes). Os campos 1 e 5 escapavam porque `%d0` ainda estava
limpo pelo `lsl.l #3` do prefixo do `gh_v87_bnum`.

Prova na bancada, chip `6B4B4C0B`, Boxer (id 0x0a) em P1, HUD=1 HIT=0, luta
real com P2 atacando (`tools/v90b_char_shot.sh` / despejo de RAM):

* as seis cargas do ator estavam **certas**: `GH_V87_SNAP` = KSA `00020200`,
  KSB `00020202` → 2/2/0/2/2/2, exatamente o golden;
* os pares lidos da tabela de dígitos saíram `(ff,ff)` no campo 2,
  `(57,51)` = `WQ` no campo 3, `(00,00)` = `00` no campo 4 e `(ff,ff)` no campo
  6 — **nenhum desses pares existe dentro dos 512 bytes de `gh_v87_dec`**;
* no bloco `GH_V87_R3` ficou `8002 / 80ff / 8057+8051 / 8000+8000 / 8002 / 80ff`
  = a foto `logs/V90_BOXER_PAINEL_QUEBRADO_ZOOM.png` (`G.STRAIGHT 2 STRAIGHT 00`,
  `G.UPPER 1 ...`, `HEADBUTT ?@ SUPER 1`).

Sobre o `0/50` que virou `0/30`: **não é regressão da V90**. O texto `0/NN` é
desenhado por `gh_v87_btst` a partir do limite resolvido (`V21_LIMITAB[step]`,
`KLIM = 0x1e = 30`), e o dump golden commitado da própria V89
(`delivery/v89_rom10_hud_ok/EVIDENCIA_dump_V89.txt`) também traz `x15e:3`, ou
seja `0/30`. O valor muda com o nível de apanhado do P2 entre as gravações.

## 2. O que foi corrigido (V90b)

* **Boxer não tem mais ramo**: `gh_v87_bnum` testa o bit 1 da word 6 da linha
  do personagem (`btst #1,13(%a5)`, big-endian) e salta para `.gh_v87_nstart`,
  o corpo da V89 **congelado, instrução por instrução**. Com
  `GH_V90_CHAR=0` o código é o mesmo, então `04208527` continua reproduzível.
* Caminho gerado (ids sem dígrafo assado) sem lixo:
  * `moveq #0,%d7` antes de ler a força armada (`+0x16B`) e `moveq #0,%d0`
    antes do medidor (`+0x20A`) — mesma regra de registrador limpo;
  * o traço `-` agora emite **dois** registros (`PUT87` + `ZAP87`) para não
    deslocar o resto do bloco (a etapa 1 emitia um, e os campos seguintes
    caíam em `x=0xc6`/`0x12c`);
  * slot vazio (`0xff`) = dois registros zerados, sem rótulo e sem número;
  * rótulos: laço de 8 voltas exatas (`dbra`), então o oitavo caractere é lido
    e o `x` não escalona (a V89 fazia 7 voltas; é a causa real do
    "SUPE / R / DIZ / ZY" que a seção 6.4 de `docs/V89_HUD_REGRESSAO.md`
    atribuiu a um emissor nativo residual — não há emissor residual, o que
    desenhava eram estes registros, com a caneta da linha viva da fonte).
* Nada no laço de todo quadro: as tabelas por personagem só são resolvidas na
  **reconstrução** da chave (`.gh_v87_all` / `.gh_v87_num`), que já é
  throttled por `GH_V87_DIV`.

## 3. Painéis lidos glifo a glifo nas fotos (gate obrigatório)

Metodologia: `tools/v90b_char_shot.sh <chip> <id> <tag>` sobe MAME 0.264 com
`V51_CHAR=<id>`, espera `/tmp/ssf2x_fight.flag`, tira foto + zoom do painel
(região 100,110..1024,290 ampliada 2×) + 3 qdumps + despejo de `GH_V87_R3`,
da chave e do ator. A leitura abaixo foi feita **na imagem ampliada**.

* **Boxer id 10 — V90b `6F04A141`** (`/tmp/v90b_v90b_boxer_zoom.png`):
  `G.STRAIGHT 2  STRAIGHT 2` / `G.UPPER 2  UPPER DASH 2` /
  `HEADBUTT 0  SUPER 2    0/30 0` — **igual ao golden V89 glifo a glifo**
  (dígito único na coluna da dezena, dígrafos assados intactos, nada colado).
* **Ryu id 0 — V90b** (`/tmp/v90b_v90b_ryu_zoom.png`):
  `HADOKEN -  REDHADOU -` / `SHORYU -  SHINKHAD -` /
  `TATSUMAK -  SUPER - -   0/30 0`. Nome no letreiro = Ryu ✓. Rótulos de 8
  caracteres no lugar certo, traço onde não há especial armado ✓.
* **id 3 — V90b** (`/tmp/v90b_v90b_id3_zoom.png`): letreiro **GUILE** ✓
  (`id 3 = GUILE`; o subagente anterior que chamou id 4 de Guile estava
  errado), painel `SONICBOO -` / `FLASHKIC -` / `DBLSOMER -  SUPER - -  0/30 0`
  — os dois slots vazios da linha do Guile não desenham nada ✓.
* **Ken id 4 — V90b**: pendente desta bateria (foto `/tmp/v90b_v90b_id4_zoom.png`).

Pendencia registrada: a caneta (byte baixo de `FONT_DRAW_WORD`) usada pelos
rotulos/números do caminho gerado sai `0x1b`/`0x1d` em vez de `0x02` quando a
reconstrucao cai num quadro em que o jogo deixou outra linha de fonte viva
(mesmo efeito descrito na secao 6.4 da doc da V89). Na foto do Guile o texto
continua legivel, mas o filtro de caneta do gate (`tools/v89_hud_check.sh`) nao
enxerga esses registros; por isso a leitura abaixo e sempre pela imagem.

## 4. Gates (a preencher nesta sessão)

* MED emparelhada `V54_FASES="0000,1000,0100,1100"`.
* `tools/v83_flick_real.sh`.
* `tools/qa_v47_battery.sh all`.
* Fatos que nao podem sumir: cargas 2/4/6/8/10/12, duas barras de stun do P2,
  ghost record/replay, reversais (incluindo reversal throw em 1 quadro), menu
  de treino segurando Start, caixas nas 6 cores com linha fina 1-2 px.

## 5. Tarefa 4 (ultimo quadro das caixas)

Nao tentada ate 1-3 fecharem. Estado conhecido: a chave v1 (42/42) so existe
desassemblada em `docs/evidence/V89/chave_v1_desassemblada.txt`
(`.v88_ck` 0x3857B8, `.v88_fill` 0x3858C4, `.v88_bake` 0x3859E8).
