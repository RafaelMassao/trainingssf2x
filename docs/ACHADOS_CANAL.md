# Achados do canal nativo de reversal (sessão de implementação)

Escopo: SSF2X japonês 940223 em dumps Avalaunch, base física V9S. Este arquivo registra evidência
estática e dinâmica obtida nesta sessão, antes de escrever o asm do executor.

## 1. Janela de ROM e chips físicas

A imagem de CPU usada no QA (`prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/ssf2xjdi_training_cpu.bin`,
4 MiB) corresponde ao espaço do 68000. As chips físicas são essa janela com cada par de bytes trocado
(`chip[2k],chip[2k+1] = cpu[2k+1],cpu[2k]`). Verificado byte a byte:

| EPROM | janela CPU | arquivo no conjunto |
|---|---|---|
| 03c (ROM3) | `0x000000..0x07FFFF` | `sfxjd.03c` |
| 04a (ROM4) | `0x080000..0x0FFFFF` | `sfxjd.04a` |
| 05..08, 09 | `0x100000..0x37FFFF` | `sfxjd.05`, `.06a`, `.07`, `.08`, `sfxd.09` |
| 10 (nossa) | `0x380000..0x3FFFFF` | `ssf2xjdi_training.10` |

O conjunto já gravado na placa contém os patches antigos nas ROMs 3 e 4 (não são o dump original;
MAME reporta CRC divergente e continua). Conclusão prática: um hook em `0x782A0` cai na **ROM3**.

## 2. ABI: entradas do payload chamadas pelo código nativo

Varredura por `jsr abs.l`/`jmp abs.l` apontando para `0x38xxxx` na imagem nativa:

| sítio nativo | destino no payload | uso |
|---|---|---|
| `0x19A8`, `0x19DE` | `0x380000` | wrapper de INT2/VBlank (`movem.l %d0-%fp`, `rte`): todo o código de treino roda aqui |
| `0x1C12`, `0x1C26` | `0x380C04`, `0x380C1E` | portão de input e aux |
| `0xE9972`, `0xE9986` | `0x380C38`, `0x380C56` | input core / aux do P2 (direção forçada) |
| `0x7F06E` | `0x380BB2` | portão de stun (ROM3) |

Como o wrapper é rotina de **interrupção**, qualquer escrita em flag de objeto feita por ele é
sobrescrita pela limpeza nativa do frame seguinte. Isso é a causa do item 5.

## 3. Campos do objeto de personagem

`%fp` = ponteiro do objeto. P1 em `0xFF844E`, P2 em `0xFF884E`. Campos relevantes:

| offset | absoluto P1/P2 | significado observado |
|---|---|---|
| `+0x03` | `FF8451`/`FF8851` | estado (0 normal, 2 agachado, 4 pulo, 8 bloqueio, 0A golpe normal, 0C especial, 0E levando dano, 14 arremesso) |
| `+0x04` | `FF8452`/`FF8852` | subestado (6 = pouso/queda) |
| `+0x2A` | `FF8478`/`FF8878` | HP (e par `+0x2C` usado como igualdade de repouso no portão) |
| `+0x47` | `FF8495`/`FF8895` | contador de hitfreeze |
| `+0x49` | `FF8497`/`FF8897` | verificador de freeze no portão |
| `+0x86`,`+0x88` | — | ID do especial em execução (dois consumidores) |
| `+0x11D` | `FF856B`/`FF896B` | hitstun |
| `+0x169` | `FF85B7`/`FF89B7` | flag geral de reversal |
| `+0x16A` | `FF85B8`/`FF89B8` | ID pedido |
| `+0x16B` | `FF85B9`/`FF89B9` | força pedida |
| `+0x16D` | `FF85BB`/`FF89BB` | flag de reversal do Boxer |
| `+0x391` | `FF87DF`/`FF8BDF` | personagem |
| `+0x392`,`+0x394` | — | input atual / anterior |

## 4. Fluxo nativo do pedido

* Limpeza por frame: `0x782A0` é `7000` (`moveq #0,%d0`) seguido de `1D40 0169`
  (`moveb %d0,%fp(+0x169)`). É o único ponto que zera `+0x169` em toda a ROM (varredura por opcode:
  1 ocorrência de escrita de constante, 0 de `clrb +169`). Existem 170 leituras de `+0x169`.
* Leituras de `+0x16D` são limpas em cabeçalhos de manipuladores por personagem
  (`0x7F862`, `0x80B94`, `0x82136`, `0x8E94E`, 32 sítios).
* Consumidores: `0x7F87A` (flag → `jsr 0x452A` para ID 8, senão `jsr 0x4542`; copiam `+0x16A`
  para `+0x88` e saltam em tabela), `0x80BAC`, `0x827B0` (copiam `+0x16A`→`+0x86`, força para
  `+0x88`/`+0xB2`/`+0xBF` conforme o ID), `0x82152` (Boxer TAP escreve `+0x16A`/`+0x16B`).
* Portão `0x4542`: retorna Z=1 (aceito, `d1=0`) apenas se sem pause global, estado ≠ `0x0C`,
  estado ≠ especial/normal quando `+0x38E` setado, `+0x2A == +0x2C` (repouso) e `+0x49 == 0`
  (sem freeze). Nos estados `0x0E`/`0x14` ele **religa** `+0x169` em `0x45FA` e retorna recusado,
  ou seja, o próprio motor segura o pedido durante o hitstun e libera na recuperação.
  `0x452A` faz o mesmo com o byte global `0x??8A51` = 1 (caminho de super).
* O portão não consulta contadores de carga: a exigência de carga, se existir, está no iniciador
  de especial de cada personagem. Ainda a ser medido (item 6).

## 5. Sondas dinâmicas (MAME 0.264, `-video none -sound none -nothrottle`)

Sonda: `reversal_impl/mame_rev_channel_probe.lua`, roteador `reversal_impl/run_probe.sh`.
A ROM10 V9S é carregada do caminho de entrega e o NOP em `0x782A2` é aplicado só no espaço do
emulador; nada em disco foi alterado.

| caso | resultado |
|---|---|
| `nop-once` (P2 Ken, Shoryuken id 4 força 0) | **disparou**: sequência de estados `0E → 0C → 00`, golpe 23 frames após levar dano |
| `nop-every` | disparou igual |
| `nop-noflag` (controle, sem pedido) | não disparou (`0E → 00`) |
| `clear-every` (limpeza nativa intacta, Lua escrevendo todo frame) | **não disparou** |

Conclusões: o canal `flag + ID + força` funciona; a escrita precisa acontecer **depois** da limpeza
nativa, dentro do update do objeto, o que exige hook em ROM3 (`0x782A0`, 6 bytes exatos para
`jsr abs.l`). A referência Fightcade consegue isso NOPando a limpeza; nosso desenho escreve a flag a
cada frame somente para o objeto do P2, preservando a semântica nativa para P1 e para o input real.

Sonda adicional em neutro (`ken-neutral`, flag escrita sem levar golpe): **não disparou**. O canal
só produz especial quando há episódio de dano, o que limita o risco de efeitos colaterais das 170
leituras de `+0x169`.

## 6. Pendências imediatas

* Carga real vs forcada: medir com personagem de carga (Guile Sonic Boom, Boxer Headbutt, Honda
  Headbutt). A seleção do P2 pelo manche não respondeu aos toques injetados (`P2 Right`), enquanto o
  botão do P2 respondeu; provavelmente o portão de input do treino segura a direção fora da luta.
  Plano alternativo já definido: usar **P1 como dummy** (cursor do P1 é navegável, visto em `FF87DF`)
  e P2 Ken como atacante, porque o canal é por objeto.
* Canal do Boxer (`+0x16D`) só pode ser satisfeito depois do cabeçalho do manipulador do Boxer; se
  o canal geral não cobrir, existe espaço para um segundo trampoline com `jmp abs.l` + réplica da
  instrução seguinte (exemplo: `0x8E94E`).
* Bloco de RAM novo ainda sem endereço comprovado (proposta inicial `0xFF7E80..0xFF7EBF`);
  `0xFF7F00..0xFF7F7F` já está todo usado pelo V9S.

## 7. Reprodutibilidade

Comando usado nas sondas (o separador de `-rompath` neste build é `;`):

```
REV_CASE=nop-once /usr/games/mame ssf2xjr1d \
  -rompath "prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/romset;windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
  -autoboot_script reversal_impl/mame_rev_channel_probe.lua -autoboot_delay 0 \
  -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 380
```

Logs e CSVs: `reversal_impl/probe/<caso>/`. Tabela de golpes não carregados por personagem:
`reversal_impl/move_testaveis.lua` (gerada de `reversal_base/CATALOGO_REVERSAL.json`).

## 8. Achados da implementação V10 (2026-11-22)

* **Formato do ponteiro de objeto**: o jogo usa `%a6 = 0xFFFF884E` (palavra alta `FFFF`),
  medido em 3605 amostras em luta real. Qualquer comparação em hook precisa usar
  `0xffff884e`, não `0x00ff884e`. P1 = `0xFFFF844E`.
* **Canal de ID do especial tem dois consumidores**: Ken escreve o id em `+0x88`
  (visto `+0x88=04` com `+0x86=00`). A detecção de "disparou de verdade" tem que
  aceitar `+0x86` **ou** `+0x88` (`.equ REV_F_SPID2, 0x88`).
* **Sequência canônica de um reversal** (medida): `+0x03` vai `0E` (dano) → `0C`
  (especial) **21 frames depois** → `00` (recuperação), com dano real no P1
  (`HP` cai de `7FFF` para `7FD3`). Idemprito: o `flag(+0x169)` lida pelo Lua fica 0 na
  maioria das amostras porque o próprio sítio limpa todo frame ✓ esperado.
* **Bug que matava o boot**: `move.b #32-1,%d1` só escreve o byte baixo; os bits altos
  de D1 vinham sujos do chamador e o `dbra` varria milhares de bytes de RAM do jogo.
  Regra para todo o restante do projeto: **contador de loop é sempre `moveq`**.
* **Sonda de posse de RAM que vale**: escrever exatamente a janela em todos os frames e
  exigir luta real (`mame_zero_probe.lua`, com controle `ZERO_WIN=none`). Canary de
  `0xA5` e varredura por "bytes que mudam" **não** provam nada (escrita de zero é
  invisível ao detector de mudança e flags transitórias escapam da amostragem).
* Diagnósticos rearranjados para não se sobreporem (`REV_D_SKIP` estava dentro do
  `long` do ponteiro em `0xFF7964`): ver tabela em `FALHA_BOOT_V10.md`.
* MAME continua sem mapear `ssf2xjdi_training.10`; todo QA injeta o chip via
  `poke16(0x380000+i)` a partir do arquivo da entrega.

## 9. V11 — catálogo por personagem, matriz medida e o canal na CPU

### 9.1 Estrutura do catálogo (ROM10, apêndice)

`tools/gen_rev_catalog_v11.py` lê `reversal_base/CATALOGO_REVERSAL.json` e emite três
tabelas indexadas pelo byte de personagem (`+0x391`) mais as candidatas:

| tabela | tipo | conteúdo |
|---|---|---|
| `rev_cat_count_v11` | byte | nº de candidatas (0 ⇒ não arma) |
| `rev_cat_defer_v11` | byte | candidata padrão do modo FIXO |
| `rev_cat_index_v11` | **palavra** | desloc em bytes até a lista do personagem |
| `rev_cat_entries_v11` | 12 B/candidata | `id`, força padrão, máscara de força, nome[8], folga |

Armadilhas pagas em tempo de QA: a tabela de índice é de **palavras**, então o
deslocamento precisa de `lsl.w #1,%d1` antes de somar (sem isso o Ken lia o bloco do
Blanka); e `rev_cat_pick_v11` usa `%a0`, o mesmo registrador onde o motor já tinha o
ponteiro do objeto — sem `movem.l %d0-%d2/%a0-%a1` o motor passava a ler estado em
endereço errado e nenhum episódio armava (`apply=0`).  Também não existem
`moveq #0,%a1` nem `tst.l %a1` no 68000; o teste de "tem candidata" virou
`tst.b REV2_NCAND`.

### 9.2 O canal só é consumido por objeto com controle humano

Sítio `0x782A0` da ROM3 (limpeza nativa de `+0x169`) roda ~2,45×/frame para o objeto de
um jogador humano e ~1,24×/frame em partida de 1 jogador: a CPU do jogo **não** passa
por ele — ela regrava o próprio comando a cada frame.  Prova: escrevendo o canal dentro
do VBlank do motor, `apply` chegou a 1492 e **12/12 sementes** terminaram sem disparo.
Conclusão operacional: o dummy precisa ser o **P2** de uma partida de 2 jogadores
(mesmo modelo do modo treino de referência).  Em 1 jogador, menu, HUD, stun, posição e
direção seguem funcionando; só o reversal não sai.  O código de canal no motor foi
revertido depois desse teste.

### 9.3 Como varrer personagem no MAME

Os campos do segundo manche ficam no **`:IN0`** (`P2 Right`, `P2 Down`, `P2 Button 1`),
não em `:IN1`.  Na tela de seleção, cada toque em `Down` troca de linha e cada toque em
`Right` anda uma coluna; o byte em `+0x391` do P2 mostra o cursor.  Mapeamento medido
(linha, coluna → personagem): r0 = 04 Ken, 05 Chun-Li, 06 Zangief, 07 Dhalsim, 0C Cammy,
0F Dee Jay, 0B Claw, 08 Dictator; r1 = 00 Ryu, 01 Honda, 02 Blanka, 03 Guile, 0D Thawk,
0E Feilong, 0A Boxer, 09 Sagat.  Confirmação com `P2 Button 1` leva à luta.

### 9.4 O que o contador `fired` enxerga

O motor conta disparo como **estado 0C** com `+0x86`/`+0x88` igual ao id pedido.  Golpes
que o jogo executa em estado **0A** (Hundred Slaps, Electric Thunder, Psycho Crusher) ou
como agarrão **14** (Bear Grab) **executam mas não são contados**.  A evidência real é o
`st2` do dummy e o dano no P1; a matriz usa os dois critérios.

### 9.5 Matriz (16 personagens × candidatas do catálogo)

Resultado em `qa/v11/MATRIZ_V11.md` (16 execuções, 80 linhas).  **15 de 16** revertem no
padrão do FIXO: Ken/Ryu/Chun-Li disparam todas as candidatas; os demais disparam um
subconjunto, que é o que a linha GOLPE mostra.  Guile (carga) reverte Sonic Boom e Flash
Kick sem contador de carga, confirmando que o portão nativo não consulta carga.  Zangief,
Dhalsim e Sagat foram reconfirmados com o harness corrigido (`st2=0C` com `idnow=2`).

**Boxer** continua fora: `apply=1829`, 66 episódios armados, 66 expirados, **0** saídas.
A flag `+0x16D` dele é zerada no cabeçalho dos manipuladores de especial, então o canal
não é suficiente.  Plano V12: segundo trampoline (ex.: `0x8E94E`) ou injetar o input em
`+0x392`/`+0x394` como se fosse um humano.

### 9.6 Ferramentos de QA da V11

`mame_v11_menu.lua` (6 linhas, scroll, GOLPE/FORCA/REV, abrir-fechar),
`mame_v11_char2p.lua` + `run_v11_char2p*.sh` (varredura por personagem em 2P),
`mame_v11_idmatrix.lua` + `run_v11_matrix*.sh` (matriz id × personagem),
`mame_v11_char_qa.lua` (canal na CPU), `mame_v11_inputs.lua` / `mame_v11_selprobe.lua`
(sondas de input e cursor).  Todos apontam para `delivery/avalaunch_v11_reversal_pilot`.

## 10. V12/V13 — queda, fim de combo e o canal B (injeção de input)

### 10.1 O que a medição mostrou (`mame_v12_diff.lua`, `mame_v12_probe.lua`)
O dump não usa um único estado para "apanhar". Capturando o objeto do P2 quadro a quadro:

| situação | sequência de `+0x03/+0x04` |
|---|---|
| dano comum (soco) | `0E` (~22 frames) → `00` |
| queda (forte, pulo-forte, varrida e **ser agarrado**) | `14/02` (no ar) → `14/04` (rolando) → `14/06` (no chão) → `06/00` (levantando) → `00/02` |

`+0x49` ficou `00` em todos os casos, então não é flag de queda. A queda **branda e a
árdua** (headbutt × straight forte do Boxer, informado pelo usuário) percorrem os mesmos
estados; muda duração/velocidade da animação, não o código de estado — uma única regra
serve às duas. Consequência direta: a V11 só reconhecia `0E`/`08`, então em golpe que
derruba o motor **nem armava** (`epis=0`, `apply=0`). A V12 trata `{0E, 08, 14, 06}`
como "contato" (`rev_hurt3_v12`) e o hook voltou a escrever nesses estados.

### 10.2 Fim de combo
A janela vencia no meio do combo. Agora ela é **renovada a cada VBlank enquanto o contato
dura** (`REV_WIN_DEFAULT=50`) e, quando o estado vira livre, abre uma segunda graça de
`REV_WIN_WAKE=40` escritas — exatamente o instante em que o jogo volta a aceitar comando,
então o golpe sai na levantada. A detecção de disparo passou a aceitar estado `0A`
(multipunch/electric/psycho) além de `0C`, e só conta com `REV_ARM` ligado.

### 10.3 Canal B — fingir um humano no segundo manche
O agarrão não tem id no canal de especial; a referência o executa como borda de input.

* `rev_inject_req_v13` (chamado pelo hook quando `REV2_KIND != 0`) monta a **direção de
  aproximação** (para o lado do oponente) e, em outra máscara, o **botão da força pedida**
  (P2: direção `0x0100`/`0x0200`, LP `0x1000`, MP `0x2000`, HP `0x4000`; IN0 é
  **ativo-baixo**, então "apertar" = nível 0 — erro que custou duas rodadas de QA).
* `rev_p2_input_v13` entrou como 8º ponto de edição, substituindo o bloco que travava a
  direção do P2 em `read_held_p2_input_v8` (usado pelos dois gates, `0x1C18`/`0xE9978`).
  Sem injeção ativa o comportamento DIRECAO da V10 está intacto.
* A pressão é cíclica: `INJ_FRAMES=24` leituras, das quais as 14 primeiras só andam e as 10
  finais apertam o botão (`INJ_BTN_AT`), seguidas de `INJ_GAP=8` leituras de folga para o
  jogo ver uma **nova borda**. Sem folga o botão ficava "segurado" e nada saía.
* Campos novos: `0xFF7AFA` INJW (direção invertida), `0xFF7AFC` INJCNT (positivo =
  pressionando, negativo = folga), `0xFF7AFD` KIND, `0xFF7AFE` INJB (botão invertido; o
  contador de telemetria que estava aí foi sacrificado).

Provas (`mame_v13_tap.lua`, com o engine parado e só o canal): direção injetada fez o
dummy andar 43 unidades de X; `0x4000` levou a estado `0A` com id `0x0500` em `+0x86`
(FORTE) e `0x2000` a `0x0300` (MÉDIO), com dano real no oponente. A corrida de referência
(`mame_v13_ref.lua`), usando **input humano de verdade no P1** com a mesma sequência
(frente + FORTE), deu o mesmo perfil de dano/knockdown — a injeção equivale a um manche.

Falta calibrar o **alcance** da tentativa: na bancada os lutadores param a ~26–32 unidades
de X (limite do empurra-empurra) e o jogo devolve soco forte em vez de agarrão, inclusive
quando um humano faz a mesma sequência. Ou seja, o canal está correto e o que falta é
tratar distância/janela como condição da fase de botão.

### 10.4 Matriz V13 (MAME 0.264, partida de 2 jogadores, `mame_v12_kd.lua`)
* queda (`kd`): **12 de 16** personagens revertem (`FIRED` 8–17 por corrida). Sem disparo:
  duas células por alcance da bancada, Dhalsim (executa mas o id não casa no canal) e
  Boxer (limitação conhecida do canal de flag).
* dano comum (`leve`, Ken) **OK**, fim de combo (`combo`, Ken) **OK**, menu de 6 linhas
  com GOLPE/FORCA/AGARRAO **OK** (regressão V11 mantida).
* Build entregue: payload 13 388 B, **ROM10 CRC32 `65C74ED4`**, **ROM3 CRC32 `49D91772`**
  (hook em `0x782A0` → `0x382776`), catálogo 96 candidatas / 1152 B.

## 11. V13b - como o agarrão virou instantâneo (autofire por +0x394)
O script da Fightcade que o usuário enviou (`upload/raw.githubusercontent.com_peon2_fbneo-training-mode_master_games_ssf2t_ssf2t.lua_*.md`)
resolve o reversal throw **sem golpear por id**: ele NOPa a linha que grava o
input anterior do boneco (`+0x394`) e escreve `0x0000` ali.  Com esse campo em 0,
toda leitura do controle passa a valer como "recém-apertada" (autofire), então
segurar frente+botão produz o agarrão no primeiro frame controlável — nenhum
passo de aproximação.

Implementação nativa (no nosso hook de `0x782A0`, que roda ~2,45x/frame pelo
objeto do P2):

| sítio | o que faz agora |
|---|---|
| hook, pedido de agarrão vivo (`REV2_INJCNT>0`) | `move.w #0,REV_F_PREVIN(%a0)` = autofire em **todo** frame, inclusive os livres |
| `rev_inject_req_v13` | uma única palavra com **frente + botão** juntos (`REV2_INJW`), renovada a cada frame de contato |
| janela | nos estados `14`/`06` (queda / sendo agarrado / levantada) `REV_WINDOW` é reabastecido com `REV_WIN_GRAB=250`, senão o pedido morria no meio da animação (~20 frames reais) |

Duas armadilhas medidas, que foram a causa do "anda e agarra" residual:
1. **janela consumida no hook**: `subq.b #1,REV_WINDOW` roda 2,45x/frame, então
   `50` durava ~20 frames; um agarrão do adversário dura ~90.  No frame da
   subida não havia nada armado (`cnt=0` nos logs).
2. **autofire só no contato**: enquanto o boneco estava em `0E/08/14/06` o campo
   era zerado, mas no frame livre o jogo refaz a cópia `+0x392 -> +0x394` e a
   pressão contínua deixa de ser borda — o agarrão não saía na subida.

Critério de validação novo no harness (`mame_v12_kd.lua`): a queda do P1 é
registrada no frame exato em que o estado dele vira `14` (`PDROP`), com a
distância entre os dois (`dx`), o deslocamento do boneco desde a última subida
(`xmove`) e os frames desde a subida (`desde`).  Agarrão de verdade = queda com
`dx<=60` e **`xmove<=6`** (o boneco nunca andou).  Soco forte derruba de longe
(`dx=127`, Ken com `id2=0500`) e não conta.  Print de Chun-Li (`dx=40`,
`xmove=0`) mostra o adversário no chão com a Chun-Li colada.

As caixas citadas por Sako existem e são lidas: `+0x64` (throw) do objeto que
agarra e `+0x6C` (throwable) do que pode ser agarrado; valores observados
variam por personagem (`FFE8` Ken/Chun-Li, `FFE0` Zangief/Honda) — servem de
referência para calibrar alcance quando necessário.

### 11.1 Terceiro defeito (o que virou "agarrao infinito ao chegar perto")
O ramo de autofire chamava `rev_inject_req_v13`, que regravava `REV2_INJCNT=24`
a cada visita - e como o proprio ramo roda enquanto `INJCNT != 0`, o contador se
auto-alimentava para sempre.  Separar em `rev_inject_mask_v13` (alcance/mascara,
sem tocar no contador) + `rev_inject_req_v13` (renova, so nos frames de contato)
resolveu.  Ganhou-se ainda `.rev_hook_free`: em estado livre o pedido conta
`REV_WIN_HOLD=16` visitas (~6 frames) e entao zera `REV_ARM`, `REV_EPISODE` e
`REV2_INJCNT` juntos.  Com isso o unico gatilho do agarrão voltou a ser o
contato, exatamente como no reversal por especial.  Teste de bancada `idle`
(P1 cola no boneco sem apertar nada): 0 quedas / 0 dano em 6 personagens.
Chip dessa correcao: ROM10 CRC32 `C0BBD40D`, ROM3 `49D91772`.

## 11.2 - o estado 06 tem dois donos (achado do chip 73FBF049)
06 nao e so "levantando do chao": o boneco **agachado defendendo** tambem fica
em 06 (com sub diferente).  Enquanto o classificador de contato aceitava 06
sozinho, qualquer guarda baixa mantinha REV2_INJCNT/REV_WINDOW vivos
permanentemente, e o agarrao disparava no momento em que o adversario entrava na
caixa de 88 unidades - que e exatamente o "agarra assim que eu pressiono um
botao" relatado.
Correcao: aceitar 06 como contato somente com REV_PREV_STATE == 0x14 (transicao
real de levantar de queda).  Implementado nos dois lugares que classificam
contato: o hook (0x782A0) e rev_hurt3_v12.
Medicao apos a correção (mesmo harness, 4 modos):
  idle  (P1 colado, sem botao)            0 quedas / 0 wakes / 0 dano
  guard (P2 de guarda baixa, P1 colado)   0 quedas / 0 wakes / 0 dano
  jump  (P1 pula por cima, sem botao)     0 quedas / 0 wakes / 0 dano, com
        cruz=50 passagens reais por cima e P1 em 1923-1994 frames no ar
        (estado 04) - codigos de personagem 00, 01 e 0D do seletor.
        Atencao ao metodo: a primeira versao desse teste era falsa (near=-400
        fazia P1 segurar frente+tras juntos = parado, e near=30 o deixava
        pulando no mesmo lugar).  So vale com o cruzamento medido.
  cross (guarda baixa + hit na defesa)    2-4 quedas  -> agarrao vem do 08 OK
Regressao: kd 12/16 (mesma dos chips anteriores; sem disparo 06 Zangief,
07 Dhalsim, 09 Boxer, 0A Sagat), leve OK, combo OK, thr Chun-Li 8 quedas /
7 com dx<=60 e xmove<=6.

## 12 - contrato de registradores no sorteio (V14, chip 43968C24)
Os dois unicos bugs de sorteio da casa sao o mesmo erro em camadas:
1. `rev_rng_v11` usa **%d0 e %d1**.  O sorteio guardava a contagem de candidatas
   em %d1 antes de chama-lo -> o `sub.w` do modulo recebeu o seed do LFSR.  O
   resto saia maior ou igual a NCAND, `rev_entry_v11` nao encontrava a candidata
   e usava DEFPICK.  Resultado visivel: o ALEAT so mudava a FORCA.
2. `rev_rng_mod_v14` precisa devolver o valor, mas o chamador tambem precisa que
   a **mascara do pool** sobreviva.  Na primeira versao o chamador colocou o
   resto da divisao em %d3 - o mesmo %d3 da mascara - e a caminhada das
   candidatas passou a interpretar o resto como se fosse a lista (por isso saia
   sempre indice 0 ou 2).
Regra adotada: helper de sorteio usa %a0/%d0/%d1/%d2/%d4 e nao toca %d3/%a1;
%a1 e a entrada do catalogo e %d3 a mascara, nos dois pontos de sorteio.
Uniformidade: rejeicao de cauda com tabela `65536 % n` (n=1..8 -> 0,0,0,1,0,1,4,
2,0), ate 8 tentativas.  Sem isso, 6 candidatas dariam probabilidade 43/256 para
os quatro primeiros indices e 42/256 para os outros dois.
UI: nao criamos pagina nova.  Quando REV=ALEAT, a linha FORCA (id 10) passa a se
chamar USAR e mostra SIM/NAO da candidata no cursor de GOLPE; o `bchg` no bit
REV2_GOLPE e o unico caminho que escreve no pool, alem do reset por personagem.
O papel do "amarelo" da referencia (qual seria usado) e coberto por duas coisas:
o nome em GOLPE (que o motor atualiza com o ultimo sorteado) e o SIM/NAO.

## 13. Contrato de registradores do laco de desenho do menu (%d1 e o Y da linha)
Medido no codigo base preservado (`.menu_row_v7` em ssf2x_training_avalaunch_v8.s):

| reg | papel | pode destruir? |
|---|---|---|
| %d0 | X do texto (o laco refaz 0x80 rotulo / 0x150 valor antes de cada draw_text) | sim |
| %d1 | **Y da linha**: 0x58, +0x0C por linha | NUNCA |
| %d2 | glifo do cursor '>' (62) | evite (usado no mesmo frame) |
| %d5 | indice relativo da linha (0..2 na janela) | nao |
| %d6 | contador de linhas a desenhar | nao |
| %d7 | id global da opcao (dispatch de rotulo/valor/acao) | nao |
| %a4 | ponteiro do slot de fonte | nao |

Consequencia pratica: qualquer rotina de rotulo/valor que precise de registradores
de dados tem de fazer `movem.l %d0-%d2/%a0-%a1,-(%sp)` (como ja faz
`.rev_value_golpe`). O `movem` nao afeta flags, entao ele pode envolver um `btst`
cujos flags ainda serao usados por um `beq` depois do restore - foi exatamente a
correcao da linha USAR na V14b. Sintoma classico de violar %d1: o valor da linha
desaparece (pintado atras do painel), enquanto o rotulo continua certo.

## 14. Estados +0x03 do boneco: o que cada um REALMENTE significa (MAME 0.264, chip V16f 58DDF1AA)
Medido com sondas proprias (modos pbtn/pfar/pnone/pstand/xatk/cross do harness):

| codigo | o que e | prova |
|--------|---------|-------|
| 00/02  | livre (anda, agachado livre) | no 'guard'/'idle' o boneco passa aqui |
| **08** | **POSTURA de guarda** (agachado segurando tras), NAO stun de bloqueio | 2373 frames seguidos em 08 com `+0x47 == 0` e sem nenhum dano no boneco; so aparece quando o P1 aperta botao (pnone, sem aperto: 0 frames em 08) |
| 0E     | dano real (hurt) | aparece junto com hit-freeze |
| 14     | queda / estando agarrado | 109 frames numa unica queda (xatk) |
| 06     | agachado/levantando - virou gatilho so depois de 14 | ver secao do 06 |

Consequencia: **armar o pedido de agarrao pelo 08 e arma-lo sem contato nenhum**.  Esse
era o bug 2 relatado ("agarrra antes de sair o soco"), e a assimetria esquerda/direita
e so questao de lado: com o manche travado em baixo-FRENTE o P1 nao e bloqueado (o
golpe passa) e o 08 nem chega; com baixo-TRAS o 08 fica vivo o round inteiro.

## 15. Contador de hit-freeze (informacao externa: pof-ssf2xj/lua/Sako.lua:338)
```
local function p2_is_on_hitfreeze()
    if memory.readbyte(0xFF8895) ~= 0x00 then --hitfreeze counter
```
- `0xFF8895 = 0xFF884E + 0x47` -> **offset +0x47 do objeto = contador de hit-freeze**.
  Equivalente do P1: `0xFF844E + 0x47 = 0xFF8495`.
- No MAME, um golpe que CAUSA dano marca o contador nos dois objetos (kd: 192 frames
  com fz2 != 0, max 14); um golpe BLOQUEADO pode nao marcar nada no defensor, entao
  o freeze sozinho NAO serve de criterio para o bloqueio (usar a caixa de agarrar).

## 16. Trava de borda no motor (REV2_ARMST, 0xFF7963)
- O hook agora grava em 0xFF7963 o +03 que armou; 0xFF7963 era buraco livre do bloco
  V10 (0xFF7950..6F esta todo mapeado, menos o 63: 62 = REV_D_STATE byte, 64..67 =
  REV_D_NATIVE long).  Lembre: REV_D_STATE (0xFF7962) e POLUIDO - o sitio 0x782A0 e
  chamado ~2,5 vezes por frame (um por objeto), entao so a rota do alvo escreve em
  ARMST e em D_APPLY.
- Regra vigente (V16f): 0E arma na borda; 08 arma na borda **e dentro de
  REV2_THR_RANGE (88)**; 14 rearma todo frame (agarrao de subida); 06 so depois de 14.
- Matrizes: kd 9/10, leve 16/16, combo 14/14, pool 10/10, thr 8 agarroes com 4 frames
  desde a subida, cross 24 agarroes vindos de bloqueio real, e 0 armo em
  pbtn/pfar/pnone/pstand/idle/guard/jump (50 passagens por cima sem contato).

## 17. Teclas do menu de treino (fonte .s, linha 1386 em diante)
B2 = fecha; B3 = proxima aba (atalho, funciona de qualquer linha); com MENU_FOCUS=0
(cursor numa linha) B1/esq/dir = cycle_selected_option da linha; Up na linha 0 poe
MENU_FOCUS=1 (barra de abas) e so entao esq/dir trocam aba; Down/B1 na barra desce
para as linhas com MENU_SEL=0.  Teto nativo de MENU_SEL: aba 0 = 3, aba 1 = 6,
aba 2 = 0.  O clamp da 7a linha (FORCA) esta em rev_menu_rows_v11 (6 -> 5 quando
REV_MODE != 2).

## 18. V17c - o que decide "contato" de verdade (e por que o especial precisa de reescrita)
* `+0x47` do objeto (hit-freeze; no script do Pof e `0xFF8895` para o P1) e o unico
  criterio confiavel. Guarda baixa **segurada** fica em `02` (ou `08` em muitas
  leituras) com `+0x47 = 0` o tempo todo; bloqueio de golpe verdadeiro passa a ter
  `08` **com** `+0x47` vivo (medido 72 de 300 frames com P1 colado batendo medio).
* Contador `REV2_FZLIVE` (0xFF7AC1 = byte alto da palavra `REV2_TARGET`) guarda 5
  visitas (~2 frames) de "acabou de ter toque"; o init zera o bloco e o motor so le
  `REV2_TARGET` como byte, entao o buraco e seguro.
* `bsr.s`/`bne.s` para `.rev_hook_free` estourou ±127 quando o bloco novo cresceu ->
  trocado por `bne.w`. GAS tambem recusa `bra.s` com deslocamento **zero** (dois
  rotulos colados); no fallback de forca o laço foi reescrito sem esse salto.
* Canal do especial (`+0x169/+0x16A/+0x16B`): o sítio roda ~2,5 vezes por frame e a
  limpeza nativa apaga `+0x169` **antes** do consumidor do proprio objeto. Escrever
  uma unica vez (borda) faz o pedido desaparecer sem nunca virar golpe. Medido:
  kd `apply 927 -> 66`, `fired 9 -> 0`. Portanto: especial reescreve toda visita
  enquanto o contato dura; agarrao nao (borda + freeze + caixa + uma arma por
  episodio, disparando na subida).
* `0A`/`0C` sao "o osso esta atacando", nao contato. Confundir isso com estado de
  hit (>= 0x08) reabria o pedido a cada frame e o agarrao voltaria a sair de graca.

## 19. V17d - a subida depois do bloqueio (23/11, madrugada)
* Com a DIRECAO travada no menu, o boneco **nunca** aparece em estado 02 depois de um
  bloqueio: o stun 0E termina direto em 08 de postura.  Qualquer regra do tipo "arma no
  primeiro frame livre (< 08)" nunca dispara nesse cenario -- foi exatamente o bug que o
  usuario relatou.  Sonda: `reversal_impl/mame_v17_blk2.lua` (poking DIR_MODE_V8=3 /
  DIR_WORD_V8=0xFAFF; o P1 precisa soltar a direcao antes do botao, senao o que ele faz
  e agarrão, e o trace vira outra coisa).
* Estados `>= 0x08` que chegam ao caminho "livre" **apagam REV2_ARMST** (`.rev_hook_free_cold`).
  Por isso o 08 sem congelamento tem de ser roteado antes, com a memoria consultada.
* `REV_WINDOW` nao e um contador de frames: o motor o recarrega a cada VBlank em duas
  situacoes (estado livre e estado de contato).  Sem teto proprio para o agarrão, a
  memoria de um unico bloqueio durava o round inteiro.  Teto novo: `REV_WIN_THR=40` e a
  renova so com prova de toque.
* Alcance real do agarrão medido nesta versao: **62 agarra / 86 soca** (o jogo le
  frente+botao como golpe normal quando o oponente esta longe).  Nada de pressionar fora
  do alcance: o "soco no vazio" coloca o P1 em hitstun e o agarrão nunca conectaria.
* Expirar a janela precisa limpar `REV2_ARMST` tambem: memoria velha com o mesmo codigo de
  estado faz o proximo contato real ser classificado como "repeticao" e nao armar nada.

## SSF2X Jr1 940223 - quem realmente le o manche na luta (achado da V18d)
Ao contrario do que o bloco 0xE9956..0xE99A0 (ROM4) sugere, o poller de input
usado durante a luta esta na ROM3, por volta de 0x1B60..0x1C60:

  0x1BB4  move.w 0x804020,%d0   IN2 cru  (HK do P2 = bit14; fichas bit12/13)
  0x1BE2  move.b %d2,%a5@(126)  latch de fichas/start (0xFF807E)
  0x1BE6  lsrw #8 / lsrw #1 / andi.b #4,%d3   -> %d3 = 0 ou 4 (HK do P2)
  0x1C12  (aqui o jogo chamava o leitor de IN0) -> MIRRORB 0xFF808B
  0x1C26  (leitor de IN1)       -> LK/MK
  0x1C2C..0x1C40                -> MIRRORA 0xFF808A = (IN1 & 0x30)>>4 | %d3

Espelhos em 0xFF8086/87 (P1) e 0xFF808A/8B (P2), apertado = 1; a porta e
ativa-baixo, entao a conta de %d3 usa shift com carry em vez de mascara.
Consequencia pratica para qualquer tool que injete input (ghost/reversal):
hookar so a ROM4 nao muda o byte dos chutes, porque ele nasce de 0x1BB4.
Ordem por frame: IN2 (0x1BB4) -> IN0 (0x1C12) -> IN1 (0x1C26).
