# CHANGELOG — hack de modo de treino, SSF2X `ssf2xjr1d`

## V65/V66 - diagnostico fechado: o payload e a fila de objetos, nao o nosso codigo

- Amplificados e ablationados, com o hook vigiado: fonte x16 = 0, varredura do pool x4 = 0,
  fundo zerado = 0, conteudo do texto zerado = 0, painel = 0, numeros = 0, barras = 1,
  banner = 1, corpo = 3 (e 41 exato com o corpo fora, fila voltando a 153 registros).
- A unica conta coerente: +33 registros na fila = +3 quadros (~0,09 quadro/registro);
  caixas (+50..60 registros) = +5 quadros. Quem cobra o preco e o laco do PROPRIO JOGO
  percorrendo a fila, e isso nao tem otimizacao de ciclo que resolva.
- Arquitetura que zera: assar painel rotulos e fundo na EPROM de graficos (truque da V58,
  ja validado por foto) e s6 para a fila apenas os valores que mudam; caixas com bloco largo
  (nx=8) em vez de um registro por azulejo.
- Sonda V66 (corte de 47 escritas, paga com NOP) exige ROM3 regravada: hook 0x383644.
  Build agora so permite hook movido com `GH_V66_ALLOWHOOK=1`, escrevendo o jmp calculado.


## V63/V71 - "e se tirarmos o fundo e ficarmos so com o texto?" (resposta: nao ganhamos nada)

- Knob `GH_V63_TXT=1` zera a grade do underlay inteira sem mudar o tamanho do binario
  (hook 0x382794, ROM3 CBD630E9). Chip `42AF14E7` mede 41/44/46/53 - igual ao baseline.
- Mapa de ablação obtido DENTRO de um unico chip (`AAC44B4B`, variando so 0xFF7A20):
  painel 0, numeros 0, barras 1 (so no combinado), banner 1, corpo 3. Ablacao da fonte
  quebra a cena (MED=-1), entao a fonte nao pode ser cortada.
- Decisao: o fundo quadriculado fica - custo zero comprovado, e ele e o que da contraste
  ao texto. Proximas alavancas reais: banner (varredura do bloco) e barras (mulu/divu).


## V61/V62 - rodada de cauda do banner (negativa) e validacao visual do underlay largo

- PATCH 61 (guarda da varredura ociosa do banner, 6 bytes, hook intacto): HUD puro 44 -> 43,
  mas caixas puras 46 -> 47 e combinado 53 -> 54. **Revertida** por nao melhorar o cenario
  HUD+HIT, que e o caso de uso real. Documentada em `docs/V55_ABLACAO_TOTAL.md`, adendo 4.
- Confirmado por tentativa e erro: a varredura de `[0x701830,0x701900)` nao pode ser pulada em
  geral nem compartilhada com `gh_v49_tail_v49` (marca de nivel unica) - ambas as variantes
  quebraram a cena (MED=-1 / -151 / 9).
- PATCH 58 (xadrez largo assado na ROM de graficos) **fotografado e aprovado**: padrao continuo,
  sem emenda, sem lixo no canto, texto legivel. Chips desta rodada: baseline reconstruido
  `22A1D459` = 41/44/46/53, V58 largo `C12CEDCC` = mesma medida com 7 objetos a menos.
- Entregavel vigente segue **V49a** (ROM10 `881EF4A0`, ROM3 `4314153A`) em
  `delivery/v49a_rom10_cauda_delta/`; nada novo foi entregue porque nada desta rodada ficou
  melhor que ela no cenario combinado.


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


## V53 — camada de scroll como HUD: NEGATIVO Validado (06/12)

* `tools/v53_marker.py` assa quatro azulejos-marker em area VIRGEM comprovada
  pelo census (0x1C0D8..0x1C0DB, run livre 0x1C0D1..0x1C0DF) e gera
  `qa_v20_tree/roms_v53gfx`; a verso anterior usava 0x1C100+, que estava em
  uso e corrompia arte do palco (falso positivo na sonda de bandas).
* `tools/v53_sc2.inc` (PATCH 53, knob `GH_V53_SC2=1`) faz no payload o que a
  Lua no consegue: `LC(0x804166)|=4`, `VC(0x804122)|=4`, `SCROLL2 X/Y
  (0x804110/0x804112)=0`, com `move.l %d0,%sp@-` para nao quebrar o banner.
* `tools/v53_shot.sh` padroniza a corrida com foto (chip, rompath, comando,
  HUD, HIT) e foi usado para as quatro corridas A/B/C/D de
  `docs/V51_NOTAS_SC2.md` secao 8.
* RESULTADO: a camada 16x16 he o fundo opaco do palco.  Nenhuma das quatro
  formulas de code -> azulejo produziu transparencia (todas os quatro quartos
  escureceram), porque o tilemap da CPS-2 no tem caneta transparente: so o
  code fora da faixa do mapper he invisivel e a faixa 0..0xffff cobre a
  palavra inteira.  A linha 'painel na camada de scroll' morre aqui, a menos
  que se reproduza o mapa inteiro do palco (risco alto, cores do fundo).
* LINHA SEGUIDA (V54): canibalizar registros de objeto decorativos do palco
  para o painel, mantendo o comprimento da varredura inalterado, e escrever o
  marcador de fim de fila no banco certo (0x700000, o que o latch copia).

## V51 — modelo de custo da fila de objetos + PATCH 51 (medido, negativo)

* Lido no fonte do MAME 0.264 (`cps2.cpp`): `find_last_sprite` para no primeiro
  registro com `y >= 0x8000` ou `colour >= 0xff00`; sem marcador, o MAME desenha
  as **1024** linhas.  Sonda nova `MARK`/`MARDUMP` em `mame_v48_engine4.lua`
  mediu `mk=-1` em todas as fases e `hi=620/653/879` (nada/HUD/HIT) — a camada
  de objeto paga o **comprimento da varredura**, não o número de registros.
* `tools/v51_mark.inc` (PATCH 51, knob `GH_V51_MK=1`) implementa o marcador
  dinâmico: varre o banco B de cima para baixo, grava `y=0x8000` oito registros
  acima do último vivo, limpa o rastro do quadro anterior e nunca esconde sprite.
* **Medição final: 41/44/46/54 contra 41/44/45/55 da V49a — sem ganho.**  O
  marcador era gravado no array errado para o latch da VBLANK
  (`cps2_objram_latch` copia `cps2_objbase`; `0x700000` é escrita-only e
  `0x708000` é `m_objram[bank^1]`).  Ficou **OFF por padrão**.
* Correções de infraestrutura que valem para o resto do projeto:
  `0xFF7A00..0xFF7A1F pertence ao sled da V49` (não é RAM livre), e o 68000
  puro não aceita `cmpi.l #imediato,%a1` nem deslocamento `0x8002(%a0)`.
* Spike SC2 ao vivo: a escrita em VRAM chega (`sc2probe` lê de volta) e nada é
  desenhado, inclusive forçando o layer control 0x12FF.  As condições de
  habilitação da camada 16x16 no 0.264 são `(layercontrol & mask[1]) &&
  BIT(videocontrol,2)` — as máscaras são por jogo (`CPS1config.layer_enable_mask`)
  e as leituras dos registradores CPS-A/CPS-B pela Lua não são confiáveis.
* Entregável continua **V49a** (ROM10 CRC `881EF4A0`, ROM3 `4314153A`).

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

## V45/V46 — azulejos ASSADOS nas EPROMs gráficas (03/12, 13h43)

Direção pedida pelo Massao: primeiro um menu/HUD que **não custe nada** no ciclo, depois as
caixas compartilhadas entre personagens; tudo testado em emulação antes de gravar a mask.

**Motor.** Em vez de escrever azulejo por azulejo no quadro, 44 azulejos de malha/traço foram
**assados dentro das EPROMs gráficas** (`sfx.21m/23m/25m/27m`) num bolso de códigos que o jogo
nunca usa, e o painel/caixas agora emitem **faixas** com `nx`/`ny`: 1 registro cobre até 15
azulejos na horizontal e 6 na vertical. Ferramentas novas: `build/gfx_cps2.py`,
`build/gfx_bake.py` (com `selftest`), `build/gfx_atlas.py` (`plan`/`emitinc`/`build`, e o
`splice` que injeta os `.equ` do atlas nos dois `.inc`), `build/v45_gfx_proof.py`,
`build/v46_prec.py`, `build/v46_overlay.py`, `build/v46_boxes.py`; sondas
`test/mame/mame_v45_mrec.lua`, `mame_v46_mhud.lua`, `mame_v46_prec.lua`, `mame_v47_cost.lua`.
Cadernos: `docs/V45_NOTAS.md` e `docs/V45_NOTAS_GFX.md`.

**A lição que quase custou o dia:** o `gfx_bake` decodificava com **bit 0 = x=0**, mas o MAME
lê **bit 7 = x=0** (`cps1_layout16x16`, `STEP8`). Decode e encode eram inversos um do outro,
então o *roundtrip* continuava lossless e o xadrez simétrico do menu não entregava o erro -
só a pintura entregou (linha em x=0 aparecia em x=55, x=15 em x=328). Corrigido e agora
**preso** pelo `selftest`. Detalhes de 68000 mínimo aprendidos na montagem da V46: shift
imediato não passa de 8 (usar `swap`/dois passos), AND/OR/EOR não aceitam registrador de
endereço como origem, ramo curto é ±127, e `V45_HNT` precisou entrar no atlas emitido.

**Medido (mesma sonda nos dois motores, `cost-*.log`):**

| momento | V44 | V46 | ganho |
|---|---|---|---|
| nada | 153 | 153 | 0 |
| só HUD | 269 | 269 | 0 |
| só caixas | 314 | **253** | -61 |
| HUD + caixas | 424 | **357** | -67 |
| menu + tudo | 425 | **319** | -106 |
| azulejos escritos/quadro (`PLOW`) | 146 | **80** | -45% |

Pela sonda de registros (`mrec-*.log`): caixas de **+128 para +80** por quadro; menu de
**376 (V44) para 250 (V46)**. MED 41/44/46/54, **idêntica** ao controle (nenhum quadro
perdido, DEC=0) - o ganho está no trabalho de objeto, que é o que halta o 68000 na placa.

**Precisão das caixas: idêntica ao motor já validado.** Sonda nova fotografa e despeja, no
mesmo quadro, os retângulos calculados com a fórmula do `.inc`; a régua procura a linha
pintada em ±4 px. Cenário estático: empurrão 90/90 nas 4 bordas, grab chão 78/78, vulnero
270/270 nas laterais - **número por número igual ao V44**, inclusive o mesmo resíduo de
topo/rodapé da azul (180/270, presente nos dois). Overlay em `docs/evidence/`.

**Bateria V46 (chip `9A72BB6E`, rompath com o atlas):** menu estável 0/60 fora nas 6 regiões
(aba TREINO e nas 3 abas em luta real com caixas ligadas), painel **0 flicker em 140 quadros**,
stress 4000 quadros com 7 TIME OVER `fora=0` → **VIVO**, repro `resets=0` → **VIVO**, dark com
bruito **idêntico ao controle** e SHA `ffff…`, ghost com o mesmo veredito do histórico.
Segurança do atlas: `seg45` × `ref44` = **0 px diferentes em 60 fotos** (nenhum dos 44 códigos
pertence ao jogo).

**Só mudam** as 4 EPROMs de gráfico do grupo C (21m `9a94e4da`, 23m `0fb39952`, 25m `25ea8bb3`,
27m `c317c9b4`) + ROM10/ROM4 quando a rotina cresce. ROM3 segue `CBD630E9`.

## V47 — painel, rótulos, barras e etiquetas assados (entrega atual, 03/12)

Depois de V45 (menu) e V46 (caixas), faltava o maior bloco: o **painel do Boxer** e as
**barras de stun** do P2, que ainda eram emitidos glifo a glifo. Azulejos novos foram
assados nas mesmas 4 EPROMs gráficas (atlas passa de 44 para **89 códigos**).

**Números medidos (mesmo palco, mesmo roteiro, `cost-v4*.log`):**

| métrica | V44 | V46 | **V47** |
|---|---|---|---|
| `PREV` registros/quadro do painel | 113 | — | **34** |
| `PLOW` registros/quadro das caixas | 148 | 88 | **48** |
| só HUD | 269 | — | **188** |
| só HITBOX | 314 | 253 | **234** |
| HUD + HITBOX | 357 | 357 | **243** |
| menu aberto | 319 | 319 | **269** |
| µs/quadro (HUD+HITBOX) | 3387 | 3340 | 3372 |

O que mudou de técnica:

- **dígrafo** (2 letras de 8 px num azulejo de 16) para as strings fixas do painel;
- **runs contíguos** para o fundo quadriculado e para as rampas das barras: os 6 baldes de cor
  da barra viram códigos consecutivos consumidos por `nx`, i.e. a faixa inteira sai em 1 registro;
- **divisória HUD/stun em 1 registro** (attr `0x2009` = ny=3, nx=1, linha de paleta);
- as **etiquetas do ghost** estavam numa tabela de 53 linhas, das quais 47 estavam mortas;
  viraram 6 cadeias reais + `bra.w` saltando 326 `nop` (742 B de folga, corpo do loop = 14 B/volta).

Descobertas de 68000/GAS presas em `docs/V45_NOTAS.md` §7:

- `move.b %a4,%d1` é **ilegal** (MOVE.B não aceita An como origem). A solução que mantém o
  tamanho é `move.l %a4,%d3` antes do loop + `or.w %d3,%d1` dentro — e é segura porque
  `FONT_DRAW_WORD (0xff7f1e)` só carrega a **linha** no byte baixo, então o byte alto do
  atributo do azulejo (nx) sobrevive.
- No GAS m68k **`|` é comentário** e `or`/`and` **não existem** como operadores: bits
  disjuntos somam-se com `+`, máscara com `&`.
- Imediatos de 32 bits precisam de `(code & 0xffff) << 16` — os códigos têm 17 bits e o bit 16
  vem do `V45_YEXT` (bit 13 do y) já no campo do y.
- `addi.l #4,%a2` não existe; `addq.l`/`adda.l` sim.

**Bateria V47** (todas com o set `roms_v45gfx`, logs em `docs/qa/`): flicker do painel
**0/140** (`fk47`); menu TREINO/DUMMY/MISC e menu **em luta real** **0/60 fora nas 6 regiões**,
`MENU ESTÁVEL` (`mf47`, `mf47b`, `mf47c`, `mc47`); MED **45/55** com DEC 0/900 e luta 900/900
(`med47`); stress 4000 q fora=0 **VIVO** (`st47`); repro stuck=0 resets=0 **VIVO** (`rp47`);
dark `SHA[ffff×8]` idêntico ao controle V44 (`dk47`); caixas com razões de borda equivalentes
(`p47` vs `p46`/`p44`); **ghost validado de verdade** (`gh47` vs `gh44`): `st=1` gravando
len 25→75 com banner, `st=2` tocando pos 28→68, toque simples para, regravar funciona,
veredito `GHOST VIVO`, PREV 34 vs 113.

Correção importante de metodologia: a sonda de ghost antiga (`mame_v21_ghost43.lua`) usava
nomes de porta inexistentes e estourava em `attempt to index nil (field 'f')`, devolvendo
`st=0` para **todos** os chips — os "nada mudou" anteriores não significavam nada.
`test/mame/mame_v47_ghost.lua` usa os nomes reais das portas CPS-2 do MAME 0.264. Também
ficou provado que **pokear o medidor não desenha barra** (`GH20_P2M 0xff301c` e as fontes
nativas `0xff88aa/0xff88ac` não movem nada nos dois chips): a sombra só acumula quando o jogo
vê hit real, então a varredura válida é em cena real (`mame_v47_bars.lua`, 140 fotos, med 0..8).

A/B pixel do painel (`tools/v47_ab.py`, 140 fotos, faixa x20..330 y38..92 — inclui as barras):
104 px já diferiram em algum quadro, **0 px diferem em ≥80 % dos quadros e 0 em todos** ⇒
sem diferença estrutural; são o palco passando pelo vazado do xadrez. Prova dos azulejos
(`tools/v47_proof.py`): **IDENTICO** (0 px) contra os tiles nativos decodificados.

**ROM10 `59FAA84E`** (md5 `24ab56507f206c18b0e0e5f6f035e29e`, 524288 B), hook **0x382794**,
payload 22164 B, apêndice 12076 B. **ROM3 `CBD630E9` e ROM4 `F7CD4133` inalteradas.**
EPROMs gráficas que mudam: `sfx.21m b2146802`, `sfx.23m 0c755da1`, `sfx.25m 2e40bd33`,
`sfx.27m f51c5f19`.

- **Prova do pacote (não só do chip):** o driver `ssf2xjr1d` do MAME carrega só 7 ROMs de programa e **não tem soquete 10** — rodar o zip sem o loader dá `0x380000` zerado e o jogo nunca abre a luta. Reproduzi a estrutura exata do kit (`roms\ssf2xjr1d.zip` + `chips\` + `ferramentas\v18i_loader.lua` do próprio kit): `V18I_ROM10_LOADED`, `LUTA 3457`, `PREV=34`, flicker `0/140`, e a banda do painel **100 % igual pixel a pixel** à corrida de bancada (`docs/qa/kt47.log`). Por isso a entrega manda trocar o **zip** e o **chips\** da ROM10, não só arquivos soltos.
- Mesmo caminho com **HUD + HITBOX os dois ligados** (`docs/qa/kt47-hud-hitbox.log`):
`LUTA 3457`, `shots=60 HUD=1 HIT=1`, `PREV=34`, `PLOW=80` com as duas lutas na tela e as
seis caixas desenhadas (`docs/evidence/v47-kit-hud-hitbox.png`).

## Próximos passos (backlog, não implementado)

- ~~V45/V46/V47: menos registros por quadro~~ **feito** (azulejos assados: menu 376 → 299,
  caixas PLOW 146 → 48, painel PREV 113 → 34, HUD+HITBOX 357 → 243 registros/quadro).
  Atlas com 89 códigos; sobem ~90 ainda livres.
- Painel sólido sem emendas visuais; mais variedades de reversal; itens do script POF que
  ainda não entraram; moldura de 2 px como opção.
- Caixas não desenham no modo 1P vs CPU (`PLOW=0` nessa configuração) — investigar se é o
  gate de estado ou disponibilidade do P2.
- Gravação de EPROM em chip diferente do testado e leitura do menu na placa com HITBOX +
  HUD simultâneos (feedback de bancada pendente).

## V49a — cauda do HUD em delta (2026-12-05)

**Achado que fechou a linha do “custo zero por cache”:** a fila de objetos da CPS‑2 é
reconstruída pelo jogo a cada quadro. O guarda que pulava a emissão do painel (V49b)
funciona do ponto de vista de contagem — os registros caem do piso (186 → 153, azulejos
47616 → 39168) — mas o painel some da tela: medido com `test/mame/mame_v49_flick2.lua`,
o bloco do banco B só existe nos quadros em que o guarda deixa desenhar (a cada 64) e
volta a zero nos 63 seguintes. O flick probe confirmou no pixel: o painel aparece 2
quadros por ciclo. **Guarda do painel = morto, documentado, knob fica em 0.**

**O que ficou:** `gh_v49_tail_v49`, a cauda em delta. A V47 zerava de `%a1` até `OBJ_END`
os dois bancos todo quadro (~145 registros × 2 longs × 2 ≈ 1160 longs, ~5 mil ciclos só
para apagar sempre a mesma coisa). Agora o rastro em `0xFF7A1C` diz onde a fila parou e
só o trecho que encolheu é limpo; menu/round novo invalidam o rastro (varredura completa
no quadro seguinte, como antes).

**Bug histórico corrigido:** a sombra do guarda (`GH_V40_SIGB`) morava em `0xFF7F60`, que
é o `FONT_GREEN_BACKUP` (32 bytes) do fonte mestre — por isso o guarda da V40j nunca
funcionou de verdade. Movida para `0xFF7A00`, janela provada livre pela sonda
`test/mame/mame_v49_ram.lua` (870 quadros de luta com HUD+HITBOX).

**Médias (mesmo estágio, engine4/engine3, NF=600/900):** nada 41 · só HUD 44 (V47: 45) ·
só HITBOX 45 (V47: 47) · HUD+HITBOX 55 (V47: 55). Ablação de custo (V50,
`scripts/v50_ablate.inc` + `test/mame/mame_v50_abl.lua`) mostra que o que sobra do HUD é
a emissão em si: 33 registros de painel ≈ +3–4 de MED e ~47 registros de caixa ≈ +4–5.

**Entrega:** `delivery/v49a_rom10_cauda_delta/` — muda **só a ROM10** (`881EF4A0`);
ROM3 `CBD630E9` e ROM4 `F7CD4133` seguem as da V47. Bateria completa verde (flicker 0/140,
menu idêntico à V47, sem escurecimento, stress 4000q sem travar, ghost gravando/tocando,
caixas com as 6 cores). Nota honesta no `COMO_INSTALAR.txt`: no sandbox este set Avalaunch
não dá boot lendo os arquivos de ROM (testado inclusive com o pacote da V47 → tela preta);
todas as mídias vêm do payload pokeado em `0x380000`, que é exatamente o conteúdo que grava
na EPROM.

## 06/12 02:00 - arquivos desta tacada
* tools/build_training_avalaunch_v11_catalog.py: PATCH 55 (cache do bitmap de paleta) + dispatcher gh_v50_d_fontc
* tools/v50_ablate.inc: bit6 (cache da fonte) - medido, congela o jogo, NAO usar
* reversal_impl/mame_v51_play.lua: fila de comandos com "#n" (espera n iteracoes), comando qwr (escreve registro de objeto), cyc desativado (cpu.total_cycles = nil no MAME 0.264 do sandbox)
* docs/V54_ESTADO.md: tabelas de ablabao e localizacao do custo
