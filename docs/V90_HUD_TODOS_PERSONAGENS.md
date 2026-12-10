# V90 — painel do HUD para os 16 personagens (estado real)

Chips desta etapa (CRC32 do arquivo ROM10, `python3 -c zlib.crc32`):

| chip | arquivo | CRC32 | papel |
|---|---|---|---|
| V86 | `/tmp/chip_v86.bin` | `255D11D3` | controle (HUD custa 3 quadros) |
| V89 | `delivery/v89_rom10_hud_ok/ssf2xjdi_training.10` | `04208527` | **ROM segura, entregue e validada** |
| V90 etapa 1 | `/tmp/chip_v90a.bin` | `6B4B4C0B` | QUEBRADA (painel do Boxer recreditou) |
| V90b | `/tmp/chip_v90b.bin` | `6F04A141` | **candidato desta entrega** |

Build (a árvore reproduce tudo a partir do fonte):

```
bash tools/v88_build.sh v89 /tmp/chip_v89c.bin   # -> 04208527 (default, ROM entregue)
bash tools/v88_build.sh v90 /tmp/chip_v90b.bin   # -> 6F04A141 (GH_V87_HUD=1 GH_V90_CHAR=1)
```

## 1. Por que a etapa 1 quebrou o Boxer — causa raiz com a instrução errada

O ramo próprio do Boxer criado na etapa 1 (`.gh_v90_nk`, em
`tools/v87_hud_zero.inc`) era uma cópia "aparente" do corpo da V89. Faltava o
`moveq #0,%d0` (na V89, `moveq #0,%d4`) que abre cada volta do laço:

```
V89 (ok)                       V90 etapa 1 (quebrada)
  moveq #0,%d4                   move.w  (%a5)+,%d0      <-- palavra alta viva
  move.w  (%a5)+,%d4             move.b  (%a2,%d0.w),%d0
  move.b  (%a2,%d4.w),%d4        andi.w  #0x00ff,%d0     <-- limpa SÓ bits 8-15
  andi.w  #0x00ff,%d4
```

No 68000, `move.w`/`move.b` para registrador de dados **preservam as palavras
altas** e `andi.w` alcança apenas os bits 0-15. O macro `PUT87` devolve
`%d0 = 0xe0XX_YYYY` (é o próprio registro de posição que ele acabou de montar).
Então, do 2º campo em diante, o índice entregue a `.gh_v90_n2` chegava da ordem
de 2^24, o `lsl.l #1` dobrava o lixo e o par de bytes era lido **fora** da
tabela `gh_v87_dec` (512 bytes). Os campos 1 e 5 escaparam porque `%d0` ainda
estava limpo pelo `lsl.l #3` do prefixo de `gh_v87_bnum`.

Medido no chip `6B4B4C0B` vivo (Boxer id 0x0a em P1, HUD=1 HIT=0, luta com P2
atacando; `tools/v90b_char_shot.sh` + `tools/v90b_r3_view.py`):

* as seis cargas do ator estavam **certas**: `GH_V87_SNAP` = KSA `00020200`,
  KSB `00020202` → 2/2/0/2/2/2, exatamente o golden; as fontes lidas direto do
  ator (`+0x0ce,+0x0d6,+0x10e,+0x12b,+0x124,+0x122`) também deram 02/02/00/02/02/02;
* os pares saíram `(ff,ff)` no campo 2, `(57,51)` = `WQ` no campo 3,
  `(00,00)` = `00` no campo 4 e `(ff,ff)` no campo 6 — **nenhum desses pares
  existe dentro dos 512 bytes de `gh_v87_dec`** (varredura do arquivo ROM10);
* no bloco `GH_V87_R3` ficou `8002 / 80ff / 8057+8051 / 8000+8000 / 8002 / 80ff`
  = a foto `logs/V90_BOXER_PAINEL_QUEBRADO_ZOOM.png` que o Massao conferiu.

Sobre o `0/50` que virou `0/30`: **não é regressão da V90**. O texto `0/NN` é
montado por `gh_v87_btst` a partir do limite resolvido
(`V21_LIMITAB[step do P2]`, `KLIM = 0x1e = 30`), e o dump golden commitado da
própria V89 (`delivery/v89_rom10_hud_ok/EVIDENCIA_dump_V89.txt`) também traz
`x15e:3`, ou seja `0/30`. O número depende do nível de apanhado do P2 no momento
da foto.

Regra que fica para o V87 nunca mais reincidir: **todo valor lido de memória que
vira índice/deslocamento precisa de `moveq #0,%dn` antes do `move.b`, ou de
`andi.l #0xff,%dn`; `andi.w` NÃO basta.** Os três locais com o mesmo erro foram
`.gh_v90_nk` (offset), `.gh_v90_super` (medidor) e `.gh_v90_arm` (força).

## 2. O que foi corrigido na V90b

* **Boxer não tem mais ramo.** `gh_v87_bnum` testa o bit 1 da word 6 da linha do
  personagem (`btst #1,13(%a5)` — big-endian, byte 13, não 12) e salta para
  `.gh_v87_nstart`, o corpo da V89 **congelado, instrução por instrução**. Com
  `GH_V90_CHAR=0` o mesmo corpo é o único caminho, e por isso o default do fonte
  continua gerando `04208527` byte a byte.
* Caminho gerado (ids sem dígrafo assado) sem lixo:
  * `moveq #0` antes de ler a força armada (`ATOR+0x16B`) e antes de ler o
    medidor (`ATOR+0x20A`) — mesma disciplina de registrador limpo;
  * o traço `-` emite **dois** registros (`PUT87` + `ZAP87`): na etapa 1 ele
    emitia um, e do traço para frente todos os campos do bloco deslocavam um
    registro (é o `x=0xc6`/`x=0x12c` que aparecia na foto);
  * slot vazio (`0xff`) = dois registros zerados, sem rótulo e sem número;
  * rótulos com laço de **8 voltas exatas** (`dbra`): a V89 fazia 7, o oitavo
    caractere não era lido e o `x` escalonava — essa é a causa real do
    "SUPE / R / DIZ / ZY" que `docs/V89_HUD_REGRESSAO.md` §6.4 atribuiu a um
    "emissor nativo residual". Não existe emissor residual: quem desenhava
    aqueles glifos eram estes próprios registros.
* Nada novo no laço de todo quadro: as tabelas por personagem (`gh_v87_off`,
  `gh_v87_lut`, `gh_v90_fam`, `gh_v90_lab`) só são resolvidas na
  **reconstrução** da chave (`.gh_v87_all` / `.gh_v87_num`), que já é
  amortecida por `GH_V87_DIV`.

## 3. Painéis lidos glifo a glifo NAS FOTOS (leitura da imagem, não do dump)

Metodologia do gate (é assim que o Massao valida): `tools/v90b_char_shot.sh
<chip> <id> <tag>` sobe MAME 0.264 com `V51_CHAR=<id>` em Xvfb `:83`, espera
`/tmp/ssf2x_fight.flag`, e salva foto + zoom do painel (recorte 100,110 →
1024,290 ampliado 2× em NEAREST) + 3 qdumps + despejo de `GH_V87_R3`, da chave
e do ator. Abaixo, o que foi **visto** na imagem ampliada:

| id | letreiro do jogo | painel lido na foto |
|---|---|---|
| 10 | M.Bison (caixa 0x0a; é o "Boxer" das tabelas) | `G.STRAIGHT 2   STRAIGHT 2` / `G.UPPER 2   UPPER DASH 2` / `HEADBUTT 0   SUPER 2     0/30 0` — **idêntico ao golden V89, glifo a glifo** (dígito único na coluna da dezena, dígrafos assados intactos, nada colado) |
| 0 | Ryu | `HADOKEN -   REDHADOU -` / `SHORYU -   SHINKHAD -` / `TATSUMAK -   SUPER - -    0/30 0` |
| 3 | **Guile** | `SONICBOO -` / `FLASHKIC -` / `DBLSOMER -   SUPER - -    0/30 0` (os dois slots vazios do Guile não desenham nada, como planejado) |
| 4 | **Ken** | `HADOKEN -   CRAZYKCK -` / `SHORYU -` / `TATSUMAK -   SUPER - -    0/30 0` |
| 6 | Zangief | `SPINPILE -   PUNALATM -` / `BEARSRAAB -   BANISHFL -` / `LARIAT -   SUPER - -    0/30 0` |
| 12 | Cammy | `CANNONSP -   SPINDRLY -` / `SPIRALAR -   HOOLIGAN -` / `SPINKNUK -   SUPER - -    0/30 0` |

Arquivos: `logs/V90B_BOXER_OK.png`, `logs/V90B_RYU_id0.png`,
`logs/V90B_GUILE_id3.png`, `logs/V90B_KEN_id4.png`, `logs/V90B_ZANGIEF_id6.png`,
`logs/V90B_CAMMY_id12.png` (+ dumps `logs/V90B_dump_*.txt`,
`logs/V90B_r3_*.txt`, `logs/V90B_snap_*.txt`).

Duas coisas que a leitura em texto (`python3 tools/v89_hud_print.py <dump>`)
**esconde** e por isso a foto é obrigatória:

1. `SUPER - -`: o slot 5 dos personagens gerados usa `0xfe` = número direto do
   medidor `ATOR+0x20A`, que neste set vale `0x7f` (127). A tabela nativa
   `gh_v87_dec` define `v ≥ 100 → '-','-'` (mesma regra do caminho nativo da
   V89, causa 3), então o painel mostra dois traços. Não é lixo, é o contrato
   de fora-da-faixa; mas não é informativo. Se o Massao quiser número ali, o
   endereço certo do medidor visível precisa ser re-revertido (a chave usa
   `+0x20A` só como discriminador).
2. **Caneta (atributo) dos rótulos do caminho gerado**: quando a reconstrução
   cai num quadro em que `FONT_DRAW_WORD` não vale 2, os registros saem com
   caneta `0x1b`/`0x1d` em vez de `0x02` (Boxer e Ryu, que reconstruem mais,
   caíram em `0x02`; Guile e Ken em `0x1b`/`0x1d`). Na tela o texto continua
   branco e legível, mas o filtro de caneta do gate `tools/v89_hud_check.sh`
   não enxerga esses registros — por isso a prova por personagem é a foto.
   Este é exatamente o efeito já anotado na seção 6.4 da doc da V89
   ("attr = linha da fonte 0x001a/0x001b"). Ficou registrado, não foi
   "maquiado": mexer nisso mudaria o corpo da V89 compartilhado.

## 4. Mapeamento id → personagem, conferido no próprio jogo

O byte forçado pelo harness é `0xff87df` (P1) / `0xff8bdf` (P2). O letreiro de
nome que o **próprio jogo** desenha no topo da tela, lido nas fotos acima:

```
id 0  = Ryu      id 3 = GUILE    id 4 = KEN      id 6 = Zangief
id 10 = M.Bison  (é a linha "BOXER" das tabelas/da ROM de gráfica assada)
id 12 = Cammy
```

Ou seja: **o gerador `tools/v90_hud_chars.py` está certo (3=GUILE, 4=KEN,
10=BOXER) e o subagente anterior errou ao tratar id 4 como Guile**
(`docs/V89_HUD_REGRESSAO.md` §6.4 fala em "id 4 Guile"; as fotos desta sessão
mostram Ken no id 4 e Guile no id 3).

## 5. MED emparelhada (oráculo V54, 600 quadros por fase, controle V89 na mesma janela, 2 rodadas)

`tools/v90b_med_batch.sh` + `tools/v90b_med_table.sh`/`.py`; fases
`0000`(nada) `1000`(só HUD) `0100`(só caixas) `1100`(HUD+caixas):

| personagem | chip | 0000 | 1000 | 0100 | 1100 | caixas (PLOW / rec 0100→1100 / til) |
|---|---|---|---|---|---|---|
| **Boxer rod.1** | V90b `6F04A141` | **41** | **41** | 42 | 43 | 80 / 233→267 / 59648→68352 |
| **Boxer rod.1** | V89 `04208527` | 41 | 41 | 42 | 43 | idem, registro a registro |
| **Boxer rod.2** | V90b / V89 | **41** | **41** | 42 | 43 | repetiu exatamente |
| Ryu rod.1/2 | V90b | 40 | 40 | 41 | 41 | 80 / 166→237 / 42496→60672 |
| Ryu rod.1/2 | V89 | 40 | 39 | 40 | 40 | 166→166 (controle **não** desenha painel de não-Boxer) |
| Guile rod.1/2 | V90b | 42 | 43 | 42 | 43 | 213→269 |
| Guile rod.1/2 | V89 | 42 | 42 | 43 | 43 | 213→213 |
| Ken rod.1/2 | V90b | 42 | 42 | 44 | 44 | 227→289 |
| Ken rod.1/2 | V89 | 42 | 42 | 43 | 43 | 227→227 |
| Zangief rod.1/2 | V90b | 41 | 41 | 43 | 42 | 268→340 |
| Zangief rod.1/2 | V89 | 41 | 40 | 42 | 42 | 269→268 |
| Cammy rod.1/2 | V90b | 43 | 42 | 43 | 44 | 242→316 |
| Cammy rod.1/2 | V89 | 43 | 42 | 43 | 43 | 242→242 |

Leitura honesta:

* **Boxer (o personagem com que o Massao valida): 41/41/42/43 = exatamente o
  controle V89, nas duas rodadas, inclusive `rec`/`til`/`PLOW` fase a fase.**
  Ou seja, o painel por personagem **não custa quadro nenhum** para o Boxer e
  os `+34 registros` do HUD (153→187) continuam lá: nada foi ganho por deixar
  de desenhar.
* Para os outros ids, o oráculo **não vale 41**: a duração do pulo medida é
  própria de cada personagem (Ryu 40, Guile 42, Ken 42, Zangief 41, Cammy 43).
  O que importa é 1000 − 0000: Ryu 0, Ken 0, Zangief 0, Cammy −1, Guile **+1**.
* Esse ±1 é banda do próprio oráculo quando o lutador não é o Boxer: o
  **controle, que não desenha painel algum para esses ids**, também se move
  ±1 ao ligar o bit do HUD (Ryu 40→39, Zangief 41→40) e difere do candidato
  ±1 até em fase onde o painel está desligado (Guile 0100: 42 vs 43; Ken 0100:
  44 vs 43). As duas rodadas reproduziram todos os números, então não é
  instabilidade de medição: é a luta divergindo um quadro quando o conteúdo da
  fila de objetos muda.
* O único caso em que o +1 aparece nas duas fases de HUD (1000 **e** 1100) é o
  **Guile**, reproduzido nas duas rodadas. Está sinalizado aqui; se o Massao
  quiser risco zero por personagem, o caminho é `GH_V90_CHAR=0` (= V89
  `04208527`, painel só no Boxer), que continua sendo o default do fonte.
* Prova de que o painel é desenhado de fato em cada id: `rec` cresce ~24
  registros entre 0100 e 1100 (Guile 213→269, Ken 227→289, Cammy 242→316,
  Zangief 268→340, Ryu 166→237) e `til` sobe junto.

## 6. Gates de segurança do candidato `6F04A141` (todos lidos, nenhum inferido)

* **Prova byte a byte do painel do Boxer.** O despejo da faixa do painel feito
  pelo gate estrutural (`/tmp/v89_panel_v90b.txt`, copiado em
  `delivery/v90_rom10_hud_todos/evidencia/dump_painel_V90_gate.txt`) é
  **idêntico, byte a byte**, ao golden commitado da V89:

  ```
  cmp  dump_painel_V90_gate.txt  delivery/v89_rom10_hud_ok/EVIDENCIA_dump_V89.txt   -> igual
  md5  de0af6de4f8421e7a26cd39f9c0b80a0   crc32 F9071BF3   (os dois arquivos)
  ```

  e também é idêntico ao despejo do chip controle V89 rodado HOJE nesta bancada.
* Gate estrutural — `bash tools/v89_hud_check.sh <chip> v90b`:
  `candidato: letrasASCII=0  digrafosAssados=8` / `golden: letrasASCII=0
  digrafosAssados=7` / digrafos `c0b5 c06b c131 c171 c161 c141 c094 c120` /
  **`VEREDITO: OK`**. O controle V89 rodado na sequência deu a MESMA saída.
* Flick — `bash tools/v83_flick_real.sh /tmp/chip_v90b.bin`:
  `fotos=20 brilho[inicio=134.8 fim=135.1 min=134.8 max=136.0] QUEDA=0.3`,
  `diff_painel: mediana=3.28 max=6.15 fotos com delta>12=0/19 ALTERR=0`,
  `estado=000a` em todas as 20 amostras (DISTINTOS=1) ⇒
  **`VEREDITO: APROVADO (sem flicker, sem escurecimento, sem reset)`**.
* Bateria — `bash tools/qa_v47_battery.sh all /tmp/chip_v90b.bin roms_v55gfx 90`
  (esperado `pgrep -c -f 'mame ssf2xjr1d' = 0` antes de ler; lido de
  `reversal_impl/qa/v37/*90.log`):
  * `st90 FIM n=4000 maxstuck=0 fora=0 timeovers=7` ⇒ **`st90 >>> VIVO <<<`**;
  * `rp90 FIM stuck=0 resets=0 estado=000a` ⇒ **`rp90 >>> VIVO <<<`**;
  * `gh90 VEREDITO st_final=1 banner_visto=1 len=55 shots=7` ⇒
    **`gh90 >>> GHOST VIVO <<<`**, linha a linha igual a `gh89`/`gh89b` da V89;
  * `mf90`/`mf90b`/`mf90c` `FIM shots=60 n=249 MENU=1 estado=000a` (menu de
    treino abrindo e fechando dentro da luta, sem reset) e `mc90 MENU=1
    estado=000a`; `fk90 FIM shots=140 estado=000a`; `p90 PLOW=78..96`
    (caixas pintando); `dk90 FIM estado=000a` sem escurecer;
  * `rec90`: fase 0100 `rec=189`, juntos `rec=260`, menu `rec=250`, `PLOW=80`
    ⇒ as caixas continuam desenhando no caminho novo;
  * `med90` dentro da bateria: fase `10` (só HUD) `MED=41`, fase `01` `MED=42`,
    juntos `MED=42` — bate com a tabela da seção 5.
* Rodada real de janela — `bash tools/v90b_rodada_real.sh /tmp/chip_v90b.bin 10 real`
  (HUD=1 HIT=1, P1 e P2 trocando golpe): banner de **KO** visível em
  `FOTO_V90_RODADA_REAL_CAIXAS_KO.png`, caixas desenhadas ao redor dos dois
  lutadores (azul = hurtbox, verde = colide, branca = grab de chão, linha fina
  1-2 px da borda para dentro), painel lido na mesma foto
  `G.STRAIGHT 2 STRAIGHT 2 / G.UPPER 2 UPPER DASH 2 / HEADBUTT 0 SUPER 2 0/30 0`,
  e o dump da rodada (`evidencia/painel_rodada_real_em_glifos.txt`) com as
  mesmas quatro linhas do golden. **Foto do menu do Start aberta não foi
  capturada nesta janela**: quando o Start foi segurado o jogo estava na
  transição pós-KO, e o letreiro `KO` continuava na tela; a abertura/fechamento
  do menu em luta está provada programaticamente por `mf90`/`mf90b`/`mf90c` e
  `mc90` (`MENU=1`, `estado=000a`, sem reset).

## 7. Fatos que não podem sumir (conferidos nesta ROM10)

| fato | como foi visto |
|---|---|
| cargas do Boxer em 2/4/6/8/10/12 | painel dourado reproduzido byte a byte (seção 6) e `G.UPPER 2 / STRAIGHT 2 / SUPER 2` na foto |
| duas barras de stun do P2 | `p90 PLOW=78..96` + linhas `0/30` e glifos `{c094}`/`[f270]` no dump da rodada real |
| ghost record/replay | `gh90 >>> GHOST VIVO <<<` (st_final=1, banner_visto=1, len=55) |
| reversais, incluindo reversal throw em 1 quadro | `st90 VIVO maxstuck=0 fora=0` e `rp90 VIVO resets=0` (as duas sondas exercitam os 4 canais de reversão e os agarões) |
| menu de treino segurando Start | `mf90/mf90b/mf90c MENU=1 estado=000a`, `mc90 MENU=1` |
| caixas nas 6 cores, linha fina 1-2 px para dentro | foto da rodada real (azul/verde/branca visíveis com KO na tela) + `rec90` 189/260/250 e `p90 PLOW=80` |

## 8. Tarefa 4 — último quadro das caixas (0100 = 42 → 41)

Só depois de 1-3 fecharem. Estado conhecido: as sondas de ablação da V88 atribuem
o quadro inteiro à construção da chave do cache de pose; a chave v1 (que deu
42/42) só existe desassemblada em `docs/evidence/V89/chave_v1_desassemblada.txt`
(`.v88_ck` 0x3857B8, `.v88_fill` 0x3858C4, `.v88_bake` 0x3859E8), e a variante do
fonte (`GH_V88_KEY=1`, chip `87BD58C6`) não liga o cache (`GH_V86_STAT` zerado).
Há autorização explícita para mexer nas 4 EPROMs de gráfica
(`21m B2146802  23m 0C755DA1  25m 2E40BD33  27m F51C5F19`, baker
`tools/v67_apply_gfx.py`, atlas só em `roms_v72gfx`).

## 9. Tarefa 4 — ponto de partida exato para a V91 (NÃO tentada nesta sessão)

Status honesto: os itens 1-3 fecharam e foram entregues; o último quadro das
caixas (0100 = 42 → 41, 1100 = 43 → 42) **não foi tentado** aqui, para não
arriscar a ROM10 `6F04A141` já validada. O que existe na árvore:

* O código de máquina da chave v1 (a que mediu 42/42) está em
  **`/home/ubuntu/trainingssf2x/docs/evidence/V89/chave_v1_desassemblada.txt`**
  — atenção: esse arquivo **só existe no repositório git**, não em
  `/home/ubuntu/work/ssf2x_analysis/docs/evidence/` (a pasta de trabalho é um
  espelho parcial). Entradas: `.v88_ck` 0x3857B8, `.v88_fill` 0x3858C4,
  `.v88_bake` 0x3859E8, `rts` final 0x385ACA.
* A leitura da v1 (34 primeiras linhas) mostra a regra real: pega
  `move.w 50(%a2),%d1; andi.w #-256,%d1; cmpi.w #-23296,%d1` (filtro de estado),
  chama `.v88_fill`, e usa `0xff7d28/0xff7d2c` (posição anterior) subtraídos de
  `%a2` e `%a2+4`, com `move.l/ext.l` dos campos `40,42,44,46` do ator e limite
  `cmpi.l #383`. Ou seja, a chave v1 **não consultava a tabela de poses por
  quadro**: era um punhado de aritmética sobre o ator — por isso dava 42/42.
* No fonte, o knob é `GH_V88_KEY` em `tools/v37_boxes.inc` (`.equ` na linha
  553, layout do cabeçalho 558-615, corpo 2461-2540; contadores em
  `GH_V86_STAT` = `0xff7d60`, linhas 2561/2564/2587/2964). A variante atual
  (`GH_V88_KEY=1`, chip `87BD58C6`) **não liga o cache** — `GH_V86_STAT` fica
  zerado em runtime e a MED sai 41/41/46/47. Primeiro passo da V91: descobrir
  por que o caminho `GH_V88_KEY=1` nunca chega em `.v88_fill` (comparar o ramo
  2461-2540 com as linhas 1-34 do desassemblado acima), e não antes.
* Prova obrigatória depois de mexer (não vale ablação): `rec` da fase 0100
  ≈ 233, `PLOW=80`, `til` igual ao controle e foto conferida — exatamente os
  critérios que a V90b já cumpre (seção 5).
* Autorização explícita do usuário para esta tarefa: qualquer EPROM, inclusive
  as 4 de gráfica (`21m B2146802 23m 0C755DA1 25m 2E40BD33 27m F51C5F19`);
  baker `tools/v67_apply_gfx.py`; atlas só em `roms_v72gfx`.

---

## 10. Depois da V90: V91 (063E2518)

A V91 trocou a célula de rótulo de 8 para 9 glifos (nomes inteiros) e, com o layout simétrico que isso exigiu, a fase HUD+caixas do Boxer voltou de 43 para 42 = o painel passou a não custar nada nem junto com as caixas. O quadro das próprias caixas (0100 = 42) continua de pé; a chave 'v2' (GH_V88_KEY=1) foi medida e é PIOR, não melhor. Números, gates e o próximo passo exato: `docs/V91_CAIXAS_ZERO.md`. ROM recomendada enquanto você valida no emulador: **V91 063E2518** (painel do Boxer byte a byte igual ao dump da V90, cmp sem diferença). Se algo na sua bancada discordar da MED da V91, volte para **6F04A141** (V90), que continua 100% reproduzível por `bash tools/v88_build.sh v90 <saida>`.
