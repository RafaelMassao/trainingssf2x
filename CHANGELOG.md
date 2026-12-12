# CHANGELOG — hack de modo de treino, SSF2X `ssf2xjr1d`

História do projeto por versão, com o que foi **medido** (não o que parecia).
CRC32 são das ROM10 geradas; `delivery/` no laboratório guarda as que ainda existem.

Convenção das métricas (todas em MAME 0.264, mesmo palco, mesmo roteiro de input):

- **MED 00/10/01/11** — mediana do pulo do P1 em quadros emulados, com nada / só HUD /
  só HITBOX / os dois ligados. Sano = ~40. Quanto maior, mais o recurso está comendo
  orçamento do quadro.
- **FLICK** — quadros com painel instável em 140 snapshots (região y66..94, x0..272). Bom = 0.
- **PALCO** — brilho mínimo da faixa do fundo em 2400 quadros. Se afunda, é escurecimento.
- **STRESS** — 4000+ quadros alternando HUD/HITBOX, abrindo menu, batendo e forçando
  TIME OVER. `fora` = quedas fora da luta (reset). Bom = 0 e veredito `VIVO`.

---

## Fase 0 — estudo da carga do Boxer (sem ROM alterada)

Objetivo original do Massao: entender por que algumas cargas enchem mais rápido e achar
jeito de carregar mais rápido (base do jogo dele são safe jumps: voadora → soco médio
abaixado → ground straight, e a janela é curta).

- Mapeamento dos registros de carga a partir do script de treino do FightCade (POF) e
  confirmação no dump: carga 2/4/6/8 aparecem por estado, 10/12 só com super e com o
  boneco se movendo (diagonal para trás / frente para baixo).
- Bug documentado do Boxer: soco fraco em pé → abaixar → chute, mantendo o botão, deixa a
  carga de baixo com o boneco em pé. Não é a solução pedida; é evidência de que há
  caminhos escondidos no motor de charge.
- Varredura de técnicas avançadas e de fontes japonesas (fóruns, o "Crazy Buffalo" japonês)
  registrada em `ssf2x_charge_research.md`, `ssf2x_charge_japanese_findings.md`,
  `ssf2x_boxer_advanced_techniques.md`.
- Conclusão de viabilidade: em vez de caçar macete, entregar a ferramenta de treino.

## V1 → V3 — primeiro wrapper de treino

- `bsr` num gate do modo de treino, painel de texto, controle de vida/super do P2.
- Validação em MAME e primeira constatação: dá para viver dentro da janela `0x380000`.

## V4 → V9 — menu em abas, fonte e contraste (a placa expôs o problema)

- Menu estilo script do POF: **abas** (TREINO/DUMMY/BOXER), entrada segurando **Start**
  (era ficha), cursor por direcional, B1 muda valor, B2 fecha, B3 troca aba.
- Trava de navegação: no fim da lista o cursor **não rotaciona** (pedido explícito).
- Fundo quadriculado com sombra tipo "azul do super" para contraste; espaçamento de linhas
  reduzido; remoção do rótulo "BOXER P1" e subida do texto.
- **Problema real da placa**: menu preto com o sistema HUD funcionando. Causa: a fonte
  escolhida não estava garantida na placa. Rota segura = **fonte branca do sistema**
  (`avalaunch_v5_verified_helpers.s`, verificado em hardware). ROM10 `v9` = `4FE3568A`,
  `v9_shadow` = `BB8AEA9E`.
- Placa: Avalaunch/Phoenix rev **93646B-6**, jumpers `COOC / OCOCOC / COCOCOCO / COCOCOCO`.
  Slot 10 livre para EPROM 27C512 — confirmado em bancada que só a ROM10 precisa ser
  regrava quando o hook da ROM3 já está lá.

## V10 → V11 — reversal do dummy (piloto e catálogo)

- Estudo do mecanismo de reversal do script do POF e prova de capacidade nativa
  (`reversal_feasibility/VIABILITY_DECISION.md`): cabe na EPROM 10.
- Catálogo gerado (`tools/gen_rev_catalog_v11.py` → `rev_catalog_v11.inc`) por personagem,
  com especiais, supers e agarrões. ROM10 `v10` = `6870D535`.
- Ajustes pedidos em uso real: reversal também em **golpe que derruba** e no **fim de
  combo**; força sorteável no modo aleatório; em `Agarrao` o menu **não** oferece Fraco
  (só Médio/Forte) porque Fraco travava o jogo.

## V12 → V17 — correções de gameplay do reversal

- **Reversal-throw de 1 frame** (o item essencial): o gatilho é sofrer hit — em carne, na
  defesa, knockdown leve, knockdown pesado, ou o frame em que o agarrão do adversário
  termina. **Não** é "estar perto": a versão "anda e agarra" foi reprovada e substituída.
- Filtro de falso gatilho: pular nas costas do adversário com golpe e soco com baixo+
  defesa **não** podem disparar agarrão. Assimétrico (lado esquerdo/direito do stick) foi
  tratado por estado de defesa e direção de origem do hit, não por espelhamento ingênuo.

## V18 → V19 — ghost record/replay do dummy

- V18: viabilidade medida (buffer, janela, RAM disponível) e primeira implementação.
- V18h/i/j — fluxo de ficha: **toque duplo rápido** grava (PLIM-PLIM), **um toque** toca;
  anti-rebote de 12 quadros; janela do segundo toque 45 → 60 → **75** quadros; buffer
  dividido em **duas metades de 4 664 quadros** (~78 s) para a regravação não destruir o
  take anterior; gravar menos de 45 quadros + ficha **desfaz** em vez de apagar tudo.
  Sessões longas S8/S9 sem reset: 5 e 4 replays distintos, 0 toques perdidos.
- **Slowdown do ghost** (V19): a métrica do pulo nasceu aqui — pulo saudável 36–40 quadros,
  com o bug de gravação caía para 44. Causa: trabalho no caminho do replay, não no FPS do
  emulador (`Average speed` não caía). Corrigido na V19.

## V20 → V22 — HUD limpo, barras de stun e o painel condensado

- V20: retrabalho do HUD depois da reprovação dura ("duas tarjas pretas enormes", "blocos
  laranja tipo Tetris"). Saíram as tarjas gigantes; entrou painel compacto no lado do P1,
  deixando o lado do P2 para as barras.
- V21: **duas barras de stun do P2** com o azulejo real da barra de vida/super, limite
  **34** marcado e contagem regressiva da janela — iguais em semantics ao script do POF.
  Texto do HUD igual ao do menu (branco do sistema), número encostado no nome.
- V22: enquadramento — área quadriculada ampliada, texto deslocado para a direita sem
  cortar laterais, fim do remendo preto embaixo.

## V23 → V35 — moldura, divisória, menu e o stun "Sempre"

- V28: painel completo em rotina única (`gh_v28_painel`, 12 registros) + tabela de 53
  etiquetas estáticas; enquadramento definitivo do painel 621..733.
- V31: rótulos curtos (`G.Straight`, `G.Upper`, `Headbutt`, `STRAIGHT`, `UPPER DASH`,
  `SUPER`), números do 2º grupo encostados no texto, divisória estreita; tamanho da tabela
  mantido **exatamente 53 linhas** com glifo ESPACO `0x8020` para o payload não mudar de
  tamanho (hook e ROM3 intocados).
- V32 → V33: lição medida — **azulejo de objeto na CPS-2 não recorta**: as peças da linha
  `F1E0/F1F0` são 16/16 opacas e viraram um tarugo preto de 16×48. A linha fina real é
  **1 azulejo = 1 px** (`0xF2A8`, uma coluna cheia), um registro por segmento de 16 px.
- V34: menu (aba MISC) — rodapé removido (bsr→nop, 4 bytes), fundo adaptativo por aba
  (N=5/4/3), cabeçalho e cursor 6 px mais baixos, moldura preta de 1 px por fora. Lição
  registrada: `nx/ny` do atributo **não replica** azulejo, consome azulejos consecutivos.
- V35: stun na opção **Sempre** respeitando janela de combo (stunar só quando o golpe abre
  combo legítimo); `Normal` e `Nunca` ficaram como estavam.
- ROM10 de referência dessa era: payload ~18,0–18,7 KB, sempre `51D96FAA`-free (mudou nas
  V4x); hook `0x782A0 → 0x382794` imutável desde então.

## V36 → V38 — visualizador de caixas e a caçada ao custo

- V36: relatório externo (outra IA) sobre lentidão lido e traduzido em medições próprias.
- V37: **HITBOX real** — o primeiro corte ("só hitbox + empurrão") veio a tempo de provar
  que a sombra azul do super **não** é hitbox. Rotina `gh_v37_boxes_v37` desenha as caixas
  do jogo na RAM de objetos, com precisão de borda para dentro e linhas de 1–2 px.
- V38: as cinco canetas restantes (hurtbox azul, colisão verde, agarrável branca no chão /
  quase-preta no ar, alcance do agarrão amarelo só com agarrão ativo) + pool de registros
  baixos (`GH_V38_LOW`, 800..1023) para não brigar com o painel.
- Correções da mesma época: desligar HUD e ligar HITBOX juntos **reiniciava** o jogo
  (caminho do trim); amarela aparecia quando não devia.

## V39 — a base boa (e o padrão a preservar)

CRC32 **`A3D0B23B`** (preservada em `delivery/avalaunch_v11_reversal_pilot/` e
`delivery/v40q_volta_a_v39/`).

- MED 00/10/01/11 = **40 / 44 / 49 / 60**, FLICK **0/140**, sem escurecimento, sem reset.
- Foi a ROM de referência da outra IA (`09379FCD` = V39 + 131 bytes: só a rotina de limpeza
  de fila `0x50BE..0x5148` virando 4×`move.l` + `dbra`).
- Depois de várias variantes ruins, o pedido do Massao foi explícito: **manter as
  características da V39** (sem flicker de HUD/menu, sem escurecer, sem reset) e só então
  otimizar. Toda versão subsequente passou a ser julgada contra ela.

## V40a → V40q — instrumentação, knobs e o escurecimento

- Cintos novos: `mame_v40_engine3.lua` (MED), `mame_v40_flick.lua` (140 snapshots),
  `mame_v40_dark.lua` (palco), `mame_v40_cost.lua`, `mame_v40_bank.lua`,
  `mame_v40_stress.lua`.
- Fatos medidos: quadro do Boxer×Boxer chega perto do teto (**~267k ciclos** com 68000 a
  16 MHz / 59,94 Hz); **escrever menos registros não bastava** (f1→f2→f2h cortou 2/3 dos
  ciclos de escrita e o 11 ficou em 51); o custo das caixas é geometria+escrita (paleta não
  custa nada — `011` = 45); sprite **blocado** é visualmente idêntico e economiza 26% dos
  registros.
- Knobs em `.equ` (MIR/BLK/PG/ODD/LEAN) com `v40_build.sh` **abortando se o `sed` não
  aplicar** — o `sed` antigo matchava só o valor 2 e produzia chips idênticos sem avisar.
- **ODD** (desenhar só em quadro par) deu ganho e foi **rejeitado**: as caixas ficam 2
  quadros atrasadas, o que quebra o uso delas para decidir corte de golpe.
- **Escurecimento** (V40p `BADBE6D3`): palco afundava 134 → 79,7. Causa real descoberta:
  a tabela de assinatura do painel (SHA/SLOT/CNT) morava em **RAM do jogo**
  (`0xFF8100..0xFF8217`). Conserto de arquitetura: sombra própria em `0xFF7C00..0xFF7CFF`,
  pilha privada em `0xFF7D80..0xFF7EF0`. Variantes: V40j `2846A505`, V40l `4C0A2467`,
  V40m `69D28E6D`, V40n `182801BE`, V40q `6AE46031`.
- V40q com `MIR=0` deu **13/140 de flicker** — o espelho do painel não é opcional.

## V41 — limpeza curta da ROM de referência + trava de pool

CRC32 **`5D0ABC8B`**. V39 + laço curto de limpeza (estilo `tools/v41_trim.s`, lido da ROM da
outra IA) + trava de 224 registros no pool baixo.

- FLICK **0/140**, MED **40 / 44 / 47 / 59**, sem reset, sem escurecer.

## V42 — entrega atual: a regra dos dois bancos

CRC32 **`51D96FAA`** (md5 do chip em ordem de CPU `d255b326fb5a8d6b5bc8d0672e2b7548`).
Build: `bash tools/v40_build.sh 0 /tmp/chip_v42.bin 1 0 0 0`.

- Causa do flicker entendida e **corrigida por regra, não por remendo**: os
  `.if GH_V40_MIR` de `.gh_v21_solid` e `gh_v28_painel` foram **removidos**. O que é nosso
  vai **sempre** para os dois bancos, todo quadro. `MIR` continuou só para as caixas.
- Medidas: FLICK **0/140** | MED **41 / 44 / 46 / 53** | PALCO mín **121,6** em 2400 quadros
  | STRESS 4001 **VIVO** | REPRO menu/HUD **resets=0** | CAIXAS PLOW **82–88** desenhando.
- Repetido com o cinto de stress **corrigido** (o campo `P1 Strong Punch` não existe no
  MAME 0.264; o nome real é `P1 Button 3` — ou seja, os stress antigos não socavam):
  `FIM n=4000 maxstuck=0 fora=0 timeovers=7 estado=000a` → **VIVO**.
- ROM3 `CBD630E9` e ROM4 `F7CD4133` permanecem as mesmas: na placa regrava-se só a 10.

## V43 — bloco estático do painel: implementado, medido e REJEITADO

Chip `5C10D0AB` (4 435 bytes diferentes da V42, hook intacto). A reescrita estrutural que o
Massao pediu: os 75 registros fixos do painel (tarja, moldura, divisórias, 53 etiquetas,
10 pastilhas) virariam **um bloco postado uma vez** na transição de estado, com sentinela
`GH_V43_CLEAN` e invalidadores nos caminhos de HUD-off, menu, fim de luta e `.v40f_zero`.

- O mecanismo **funcionou** (limp=1 estável, PREV=113, captura da linha de paleta,
  reinvaliação correta) e o custo **melhorou**: MED **40 / 43 / 46 / 51**, FLICK **0/140**.
- Mas o **painel desapareceu**: só sobravam números e barras
  (`docs/evidence/` tem a comparação V42 em cima × V43 embaixo).
- Prova da causa, lendo a fila **no fim do quadro** (`test/mame/mame_v43_persist.lua`):
  na V42 o rec 621 do banco A está `00000000` e o do banco B traz `e0580058/f2700109`; na
  V43, **os dois bancos zerados**. Ou seja: **o motor limpa a área da fila a cada quadro**.
  Conteúdo não persiste → "não escrever hoje" é literalmente "sumir amanhã".
- **Reversão provada**: fontes limpos (builder, `v21_hud_stun.inc`, `v37_boxes.inc` sem
  nenhuma referência a `GH_V43`) e rebuild → CRC **51D96FAA**, md5 igual, **0 bytes de
  diferença** para a V42. Entrega continua a V42.
- Subprodutos úteis: `lea rotulo,%a0` monta como **PC-relativo curto (4 bytes)**, então
  `.rept 10` = 124 B e `.rept 53` = 746 B; o forro simétrico do patch é **60 e 371 nops**;
  a asserção do hook pegou a primeira tentativa errada (61/372 → `0x382798`).
- Acidente registrado para não repetir: uma substituição em Python com `b < a` duplicou um
  trecho do `v21_hud_stun.inc` (1 122 → 1 703 linhas). Como o build sobrescreve
  `/tmp/v21_hud.keep.inc`, não havia backup limpo — daí a regra de versionar cópia antes de
  experimento arriscado e de validar reversão por CRC, não por leitura visual.

## V44 — menu de treino espelhado nos dois bancos (entrega atual)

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
3. Marcador de sonda colocado no *fall-through* do rótulo do teto (`wg\@:`) marca "perda"
   em todo registro: o `clip=PERDEU` dos 140/140 quadros era a sonda, não o hack.
4. Campos de input do `ssf2xjr1d` no MAME 0.264 são espalhados: B1..B3 dos dois jogadores em
   `IN0`, B4/B5/B6 do P1 em `IN1`, **B6 do P2 em `IN2`** — daí os `nil` nos cintos; resolvido
   com lookup por nome em todas as portas (`qa/v37/ports.txt` é o dump).
5. No 68000 mínimo, `addi.l #imediato,%aN` não existe (montador: *operands mismatch*);
   espelho de banco usa `adda.l`.

**Pendência observada, não alterada:** ao abrir o menu o flag de caixas vai a 0
(`tools/v37_boxes.inc:415` é o único `clr.b GH_V37_HIT_ON`), então menu e caixas ligadas não
coexistem nesse momento — comportamento idêntico ao da V42, deixado como está.

## Próximos passos (backlog, não implementado)

- **V45 (candidata)**: menos **registros** por quadro, nunca menos reemissão — moldura com
  blocos `nx=2/ny=2` (22 → ~17 registros), traços das caixas com `nx=2`, menos pastilhas nas
  barras. Alvo do pool das caixas: `PLOW` 136 → menor, porque a fase 01 (46) é o maior
  consumidor depois do 11.
- Painel sólido sem emendas visuais; mais variedades de reversal; itens do script POF que
  ainda não entraram; moldura de 2 px como opção.
- Caixas não desenham no modo 1P vs CPU (`PLOW=0` nessa configuração) — investigar se é o
  gate de estado ou disponibilidade do P2.
- Gravação de EPROM em chip diferente do testado e leitura do menu na placa com HITBOX +
  HUD simultâneos (feedback de bancada pendente).

## 2026-12-10/11 (V93) - correcao do oraculo e morte das teorias de fila
- `tools/v54_med.sh` agora apaga `cfg<tag>`/`nvram<tag>` antes de cada execucao: dois
  chips byte-identicos (063E2518) davam 40/41/42/42 com tag herdada e 41/41/42/42 com
  tag nova.  O estado da placa desloca a fase 0000 em 1 MED e o rec em +8.  Consequencia
  direta: o "DIAG=2 = 41" e o "DIAG=56 = 41" da sessao anterior ERAM ARTEFATOS - com o
  harness limpo os chips B9658F65 e 21DAE5FE dao 42 nas duas rodadas.  A chave do quadro
  NAO e o quadro.
- Sondas novas: `GH_V92_RAW` (13A1933C) = 41/41/42/42 sem ganho; `GH_V93_FORCE`
  (75922F16, refazer nunca) = 42; `GH_V93_OFF` (4B78AC75, registros fora da tela) = 42;
  `GH_V93_HALFSH` (regua de contagem).  `tools/v93_med.sh` mede N chips com tag isolada.
- Curva de custo real (2 rodadas, fases 0000/0100/1100, pool em registro 800):
  80 registros -> 42 | 40 registros -> 42 | 20 registros -> 41.  ORCAMENTO: ~10
  registros por lutador por quadro e de custo zero.
- Teoria do comprimento da varredura da fila REFUTADA: `tools/v93_base.sh` descola o
  pool para o registro 640 (hi medido cai de 879 para 719, nz 233 -> 170) e a fase 0100
  continua 42 nas duas rodadas.  Base 736 (CD7F30E1) = 42.  Nao e o indice, e a contagem.


## 2026-12-11 (V94) - segundo defeito do cinto e o primeiro ganho real (ZD)
- `tools/v93_med.sh` reescrito: **uma tag por (chip, rodada, fase)**.  Com o defeito A
  consertado ainda sobrava contaminação entre fases da mesma tag: a variante de 10
  registros deu 41 numa ordem de fases e 42 noutra.  Cai a "curva com joelho em ~10
  registros" e, com ela, a rota do sprite blocado (que já estava morta por espaço:
  249 células livres em 131072, nenhum grupo de 16 alinhado).
- Sondas novas: `GH_V94_SLIM` (copia so o long de coordenada, 58 -> ~34 ciclos) e
  `GH_V94_ZD` (translado zero => nenhuma escrita; o pool baixo nao e varrido por
  quadro, a V40 limpa so a sobra).  Gate: os dois em 0 montam 063E2518.
- Medido 3 rodadas, fases isoladas, controle na mesma janela:
  `ctrl 0100 = 42/42/42`, `SLIM 42/42/42`, **`ZD 41/41/41`**, `SLIM+ZD 42/42/42`.
  As caixas ficam de custo zero SOZINHAS.  No caso combinado nada mudou para o ZD
  (`1100 = 43`) e o SLIM baixou para 42 sem explicacao ainda - nao-aditividade
  (41 HUD + 41 caixas = 43 juntos) e o proximo objeto de medida.
- Ferramentas: `tools/v94_build.sh`, `tools/v94_diag.sh` (reabre as ablacoes da
  chave no cinto correto), `tools/v93_base.sh`.  Doc: `docs/V93_FILA_E_CURVA.md`.


## 2026-12-12 (V102 g6/g7) - snapshot fiel das caixas: 42/42 sem flicker real
- Familia V102: snapshot de pose (probe no topo do frame + gravador condicional) para
  as caixas.  Gate do `v100_build.sh` recalibrado para `D4D106E5` (o BK carrega os
  fixes do ps9 fora das guardas; zero-build nao e mais `063E2518`).
- **Bug raiz do fast=0 (g1)**: FP cresceu a 48 B/lutador mas FP2 ficou em FP1+40 =>
  YTMR/COLL do P1 pisavam em L8/w0C do P2 todo quadro; o gravador corrompia o proprio
  snapshot.  Bissect g1e/f/g + intersecao provaram; fix `v102_pack.py` (FP compacto,
  40 B; no g7: COLL em +24, FP1=0xff7dc0, FP2=0xff7de8).
- **Flicker real reprova congelamento ingenuo** (f8/g1h: delta painel 17.9, ALTERR 5-8):
  o painel do boxer reescrito todo quadro congela atrasado.  Fix g6: gate
  `tst.b GH_V37_HUDON / bne normal` no topo do probe (HUD ligado => V102 e no-op de
  2 instrucoes) + `GH_V40_COLL` no snapshot (super/efeito invalida o freeze no mesmo
  quadro) + unroll x4 virou knob `GH_V102_UNRL`.
- g7 = g6 menos FLAG1 no probe.  MED (2 rodadas, mesmo estagio): 0100=42, 1100=42,
  0000=41; fast-hits 510/511.  Flicker real APROVADO nos dois modos (3.67 com HUD;
  4.52 so caixas, ALTERR=0).  v96_seq limpo; rodada real OK; v89 OK; v90 ids 01/04 OK
  (id 10 falha identico ao baseline - golden velho).
- ROM10 `A4180FAF` md5 `4a21dffe...`; entrada do payload byte a byte identica a V91
  (hook ROM3 `0x782A0 -> jmp 0x382794` vale; so regrava a EPROM 10).
- Entrega: `delivery/v102_rom10_caixas_g7/`.  Documentacao completa da perna em
  `docs/V94_ESTADO_SESSAO.md` (secao PERNA 2026-12-12 noite).

## 2026-12-12 (V102b g8) - caixas solo no piso: 41, e HUD solo 41; combinado 42
- `tools/v102_g8.py` (sobre g7): probe com par posx+posy num so `cmp.l` (campos
  adjacentes em 6(a6)) e COLL como `cmp.w` do word baixo (bit 15 distingue os dois
  bancos do pool); gravador espelha os dobs.  ~26 ciclos/quadro de hit a menos.
- CRC `2C354E82`.  MED 2 rodadas: 0000=41 | 1000=41 | **0100=41** | 1100=42.
  fast 0100: 576 (g7: 510).  Flicker real APROVADO nos dois modos (4.00/3.69,
  ALTERR=0); v96_seq limpo; rodada real OK (fotos na entrega); v89 OK, v90 id01 OK.
- A/B com g7 reconstruida: transitorio de fim de round identico (nao-regressao).
- Entrega: `delivery/v102b_rom10_caixas_g8/ssf2xjdi_training.10` - so regrava ROM10.
