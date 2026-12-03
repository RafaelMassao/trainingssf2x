# Viabilidade de autoreversal em SSF2X — análise somente

**Escopo.** Esta análise foi feita somente a partir dos arquivos locais em `/home/ubuntu/work/ssf2x_analysis/user_training_reference/fbneo-training-mode`, do disassembly/dumps já existentes e dos manifestos locais. Não houve edição de ROM, builder ou testes, e não há alegação de validação em MAME. O ZIP de exemplo não foi usado como fonte de um novo script.

## Conclusão executiva

A referência possui **dois mecanismos diferentes**:

1. **Branch patched (native flag):** seleciona uma ação por personagem e escreve a intenção no estado nativo do jogador P2. Para golpes especiais, escreve `flag`, `id` e `strength` nos campos do objeto do personagem; o jogo é quem consome a flag no timing de reversal. Para throw, o script não usa o native flag: ele manipula o input anterior (`+0x394`) para forçar cada entrada como nova e injeta direção/botão no timing observado.
2. **Branch unpatched (input playback):** não escolhe ID/força nativos. Reproduz a sequência gravada no Replay Editor (`togglePlayBack`) em janelas inferidas a partir de `hitstun_counter`, `animation_frames_left`, frameskip e transições de estado. O `reversal_flag` é lido principalmente para diagnosticar sucesso, não para executar a sequência.

A viabilidade é **alta e bem especificada para o caminho patched**, desde que exista a IPS/patch externo correto para a variante de ROM que o detector espera. A árvore local **não contém essa IPS nem bytes correspondentes às três assinaturas esperadas**. Os dumps locais continuam stock nos três offsets, portanto não demonstram a branch patched. O caminho unpatched é viável como aproximação para golpes gravados curtos, mas é uma solução de playback temporal, com limitações claras para charge characters, Boxer e ações cujo metadado local é apenas declarativo.

## Fontes locais e ordem por frame

- `games/ssf2xjr1/ssf2xjr1.lua:4417-4434` salva P1/P2 anterior, relê o estado atual e calcula transições.
- `games/ssf2xjr1/ssf2xjr1.lua:4436-4444` chama `autoReversal()` no bloco de treinamento básico.
- `games/ssf2xjr1/ssf2xjr1.lua:4462-4472` exibe/recarrega menus contextuais e restaura o tratamento de input.
- `games/ssf2xjr1/customconfig.lua:4,11` deixa `autoreversal_selector` e `reversal_trigger_selector` em `-1` inicialmente.
- `games/ssf2xjr1/constants.lua:23-31` define `standing=0x00`, `doing_normal_move=0x0A`, `doing_special_move=0x0C`, `being_hit=0x0E` e `being_thrown=0x14`.

O fluxo por frame é importante: o script primeiro congela o snapshot anterior, depois lê P2 atual, executa `autoReversal`, e só então atualiza menus/controles auxiliares. Não há um evento separado chamado “after BLOCK”; o código usa estados/counters compartilhados por hitstun/blockstun e transições.

## Native state e diferença para playback

`games/ssf2xjr1/memory_addresses.lua:34-72` constrói os endereços dos jogadores a partir de `P1=0xFF844E` e `P2=0xFF884E`. Os campos relevantes são:

| Campo | Offset no objeto | Leitura/escrita no Lua |
|---|---:|---|
| `reversal_flag` | `+0x169` | flag de especial para a maioria dos personagens |
| `reversal_id` | `+0x16A` | ID do movimento |
| `reversal_strength` | `+0x16B` | variante/força |
| `reversal_flag_boxer` | `+0x16D` | flag separado usado pelo Boxer |
| `prev_input` | `+0x394` | input anterior usado pelo caminho de throw |
| `hitstun_counter` | `+0x11D` | janela temporal usada pelo playback/throw |
| `animation_frames_left` | `+0x19` | ajuste fino de wakeup playback |

`games/ssf2xjr1/gamestate.lua:148-176` lê `is_old`, `hitstun_counter`, `reversal_id` e `reversal_strength`; para Boxer, `gamestate.P2.reversal_flag` vem de `+0x16D`, não de `+0x169`. O mesmo arquivo (`:42-50`) define `gamestate.patched` apenas pela comparação de três dwords de ROM.

No caminho patched, `ssf2xjr1.lua:1895-1931` documenta a intenção: uma patch NOPa a limpeza periódica de `+0x169`; se a flag for `0x01`, o jogo executa o especial em `+0x16A` com força em `+0x16B`. `clearReversal()` limpa a flag; `setReversal()` escreve flag, ID e força, usando `+0x16D` para Boxer. Portanto, esse mecanismo é **native flag**, não input playback.

No caminho unpatched, `ssf2xjr1.lua:2215-2245` retorna em modo `REPLAY`, exige uma gravação de 1 a 8 frames e usa `recording.playback`/`togglePlayBack`. As condições de execução em `:2341-2406` incluem explicitamente `not recording.playback`; o `reversal_flag` é apenas lido na linha 2241 e testado para imprimir sucesso nas linhas 2310-2318. Isso não deve ser descrito como “setar a flag nativa”.

## Branch patched: seleção, triggers e ações

### Seleção e aleatoriedade

`ssf2xjr1.lua:1852-1892` limpa as seleções quando o menu abre e, ao fechar, guarda os `reversal_id` selecionados. O seletor interno fica:

- `patched_autoreversal_selector=0`: nenhum item ou somente “Nothing”;
- `=1`: uma opção;
- `=2`: mais de uma opção, escolhida com `math.random(1,#reversal_options_checked)`.

`ssf2xjr1.lua:2130-2188` implementa a seleção:

- um especial usa `setReversal(P2, {id,strength})` e mantém a escolha até a ação terminar;
- uma seleção múltipla sorteia de forma uniforme entre as entradas marcadas;
- `do_not_reversal` limpa a flag;
- `custom_sequence` limpa a flag e usa playback do slot gravado;
- ao detectar entrada em especial, throw, “Nothing” após hit ou playback concluído, marca `reversal_reroll=true`; com trigger `Once`, marca `once=true` e encerra a próxima tentativa.

Há um ponto de risco não validado: o vetor de opções mistura tabelas `{id,strength}` com strings (`"do_not_reversal"` e `"custom_sequence"`). Os branches principais tratam esses tipos, mas a expressão de reroll em `:2170` também indexa `reversal_options_checked[random_reversal][1]`; isso merece teste antes de tratar a combinação aleatória com strings como robusta.

### Trigger `reversal_trigger_selector`

O menu é definido em `guipages.lua:506-536`:

| Valor | Texto do menu | Efeito no código |
|---:|---|---|
| `-1` | Always | não restringe por knockdown |
| `0` | Knockdown only | só prossegue quando `substate==0x06` marcou `knockdown_reversal` |
| `1` | Non-Knockdown only | limpa em knockdown; arma em hitfreeze não-knockdown |
| `2` | Once | depois da primeira ação entra em `once` e limpa |
| `3` | Off | limpa imediatamente |

Em `ssf2xjr1.lua:2093-2125`, knockdown é inferido por `P2.substate == 0x06` enquanto P2 não está executando normal/special. O branch hit-only encerra o modo de knockdown quando há transição de `being_hit`/`being_thrown` para fora desses estados; em seguida arma a tentativa se `hitfreeze_counter != 0`.

A tabela é semântica, não uma medição independente de “blockstun”: `hitfreeze_counter` é usado para preparar uma tentativa em hit/block e os estados `being_hit`/`being_thrown` são usados para transições. Assim, “after BLOCK” e “after HIT” não são discriminados por um campo explícito no script. Para `custom_sequence`, `ssf2xjr1.lua:2031-2073` diz explicitamente que `hitfreeze_counter` é mais confiável para detectar combos e chama playback ao sair de hitstun/throw; também não separa blockstun de hitstun.

### Throw reversal

`ssf2xjr1.lua:1934-2024` descreve a segunda patch: NOPar a escrita nativa de P2 previous-input em `+0x394`. Quando a janela é atingida, o script escreve `0x0000` em `prev_input`, fazendo cada input parecer novo, e injeta direção + botão do throw.

As janelas codificadas em `:1970-1993` usam `hitstun_counter`: aproximadamente light `0x69-3..0x69`, medium `0x7A-3..0x7A`, strong `0x90-3..0x90`, knockdown com faixa deliberadamente maior `0x7A-0x0A..0x7A`, e caso especial de Red Hadouken em `0x6A`. Em throw recebido, a tentativa fica pronta diretamente. Para Honda e Blanka há limpezas auxiliares de estados que impedem que a sequência seja interpretada como HHS/electricidade. Isso é automação de input, não o native flag de especial.

## Branch unpatched: gravação e janelas inferidas

`ssf2xjr1.lua:2197-2409` é o “AutoReversal (Machine learning method)” original:

1. exige gravação no Replay Editor com `1..8` frames (`:2226-2238`);
2. para ground, observa `being_hit` e dispara playback quando `hitstun_counter` bate `105/104`, `122/121` ou `144/143` menos o tamanho da gravação (`:2341-2349`);
3. para wakeup, identifica entrada em `being_hit`/`being_thrown`, classifica `onair==0`/`255`, conta frames com correção de frameskip, estima `wakeup_reversal` e ajusta `framesleft_for_wakeup_reversal` (`:2247-2302`);
4. faz tentativas normal, early, late, desperate ou early-blind conforme `animation_frames_left` e `framesrecorded` (`:2351-2406`);
5. considera sucesso quando a transição sai de hit/throw e `reversal_flag==1` com `state==doing_special_move`, mas o sucesso do playback de uma gravação não prova que o native flag foi programado.

O caminho fica desligado em `REPLAY` (`:2215-2216`) e bloqueia nova execução enquanto `recording.playback` está ativo. A UI unpatched em `guipages.lua:538-562` expõe somente `AutoReversal: Disabled/Enabled`; a UI patched troca isso por `Select Reversal` (`:564-573`).

## Menu por personagem, IDs, força, super, throw, random e custom

`guipages.lua:245-337` monta o menu a partir de `character_specific[character].specials` e `throw`. O item entra somente se `reversal=true` e, em Old, se não for `new_only`. `guipages.lua:289-290` monta cada especial como `{id, determineStrengthValue(variation,strength_set)}`; throws viram `{"throw", button}`. O catálogo bruto e o resultado New/Old resolvido foram salvos em:

- [`character_reversal_catalog.json`](/home/ubuntu/work/ssf2x_analysis/reversal_feasibility/character_reversal_catalog.json)
- [`reversal_menu_options.json`](/home/ubuntu/work/ssf2x_analysis/reversal_feasibility/reversal_menu_options.json)

`character_specific.lua:1441-1488` resolve força assim:

- `strength_set=1`: LP/LK→`0x00`, MP/MK→`0x01`, HP/HK→`0x02`;
- `strength_set=2`: LP/LK→`0x00`, MP/MK→`0x02`, HP/HK→`0x04`;
- `strength_set=0`: força `0x00`; a construção de menu só exibe a primeira variação;
- `strength_set=-1`: Dhalsim Teleport usa B+K→`0x00`, B+P→`0x02`, F+P→`0x04`, F+K→`0x06`; Boxer TAP usa 1..7/Final→`0x00..0x07`.

`strength_set=0` não significa automaticamente “super”: o mesmo valor aparece em supers, dashes, lariats e outros movimentos sem variações de força. A tabela local também marca algumas supers como `reversal=false` (por exemplo Shoryureppa, Tiger Genocide e Yoga Inferno), portanto elas não entram no menu mesmo estando descritas como super na nomenclatura.

Contagens efetivas do construtor atual (especial + throws; New/Old):

| Personagem | New | Old | Observação de limite |
|---|---:|---:|---|
| Blanka | 16 | 13 | charge; dashes/rolls new-only |
| Boxer | **26** | **19** | maior menu; TAP 8 variantes |
| Cammy | 17 | 13 | supers/new-only filtrados em Old |
| Chun-Li | 15 | 11 | charge |
| Claw | 17 | 13 | charge; wall/back flip |
| Dee Jay | 17 | 13 | charge |
| Dhalsim | 15 | 12 | Teleport `strength_set=-1` |
| Dictator | 15 | 11 | Devil's Reverse removido em Old |
| Fei Long | 14 | 10 | Chicken Wing/Rekka Sinken new-only |
| Guile | 9 | 8 | charge |
| E.Honda | 14 | 12 | forças mudam em Old |
| T.Hawk | **10** | **9** | Double Typhoon new-only |
| Ken | 16 | 13 | Shoryureppa marcado false |
| Ryu | 17 | 16 | Red Hadouken é Old-compatible |
| Sagat | 14 | 14 | Tiger Genocide marcado false |
| Zangief | **16** | **12** | Lariat duplicado por input sem distinção native |

O código de `insertReversalSettingsFunctions()` em `guipages.lua:339-457` só fornece handlers explícitos para índices 1..28. O máximo atual é Boxer New=26; portanto o catálogo presente cabe, mas o limite efetivo para expansão futura é 28, não um limite genérico ilimitado.

## Casos de limite solicitados

### New/Old

`gamestate.lua:148-150` lê `char_old` em `base+0x3B6`. `makeReversalSettingsButtons()` chama `updateForOldChar()` antes de filtrar (`guipages.lua:249-258`). Em `character_specific.lua:1524-1541`:

- Old Dictator torna Devil's Reverse `reversal=false`;
- Old Honda reduz os três primeiros `strength_set` de 2 para 1;
- todos os personagens Old removem os itens `new_only`.

### T.Hawk

O bloco local é `character_specific.lua:1037-1087`: Tomahawk `id=0x00`, Mexican Typhoon `id=0x04`, Double Typhoon `id=0x06`, com a última marcada `new_only=true`. Não há override Old específico além do filtro geral. `setReversal()` tem uma correção especial em `ssf2xjr1.lua:1919-1931`: para Hawk e `id==0`, escreve a força também em `0xFF88DE/0xFF88DD` (New) ou `0xFF88F0/0xFF88F1` (Old). Os comentários da própria tabela dizem que Mexican/Double Typhoon funcionam somente de um lado; isso é uma limitação declarada, não uma validação.

### Zangief

`character_specific.lua:1347-1437` oferece Spinning Pile Driver `id=0x02`, Bear Grab `0x04`, Banishing Flat `0x0A`, Lariat Punch e Kick ambos `id=0x00,strength=0`, e Final Atomic Buster `id=0x08`. Lariat Punch/Kick produzem o mesmo par native `{0x00,0x00}`; a diferença é somente a entrada/tabela, então `+0x16A/+0x16B` não a preserva. Final Atomic Buster está com `memory_map` TODO, embora `reversal=true`; a presença no menu não prova que o jogo stock o execute como esperado.

### Boxer

`character_specific.lua:137-291` marca Straight/Upper Dash/Buffalo Headbutt e variantes Ground, TAP e Crazy Buffalo. TAP usa `id=0x04` e força `0..7`, mas o comentário local diz que negative edge ainda é difícil. TAP Punch e TAP Kick estão explicitamente `reversal=false`, logo não aparecem.

No patched branch, `gamestate.lua:168-176` e `setReversal()/clearReversal()` usam corretamente `+0x16D` como flag do Boxer. No unpatched branch, porém, `autoReversal()` cria `local reversal_flag = rb(gamestate.P2.addresses.reversal_flag)` em `ssf2xjr1.lua:2241`, isto é, lê o endereço genérico `+0x169`, enquanto a leitura de gamestate para Boxer usa `+0x16D`. A linha de debug do Boxer em `:2305` está comentada. Isso torna a detecção de sucesso do playback unpatched para Boxer uma limitação/risco concreto.

### Charge characters

`isChargeCharacter()` em `ssf2xjr1.lua:227-233` consulta `character_specific[...].infos.charge_character`. A tabela marca como charge: Blanka, Boxer, Chun-Li, Claw, Dee Jay, Dictator, E.Honda e Guile. O patched native-flag branch não precisa reproduzir a carga via input; já o unpatched depende de uma gravação de no máximo 8 frames. Além disso, os fallbacks “desperate” e “early blind” do wakeup só rodam quando `p2charge == false` (`ssf2xjr1.lua:2370-2380`), de modo que charge characters perdem essas tentativas de recuperação. `do_special_move()` (`character_specific.lua:1666-1712`) é outra rotina de injeção de input/easy-charge para treino de projétil, não é o executor do native reversal.

## Patch/ROM: o que existe e o que não existe localmente

### Detector da referência

`gamestate.lua:42-50` exige simultaneamente:

```text
memory.readdword(0x782a2) == 0x734AABE4
memory.readdword(0x2CC8)  == 0x3F50A405
memory.readdword(0x8e94e) == 0x9BF781C3
```

Nos dumps/disassembly stock locais, os mesmos offsets aparecem como:

- `disasm_all.txt:166438`: `0x782a2: 1d40 0169` (`moveb %d0,%fp@(361)`), correspondente aos bytes `1d400169`;
- `disasm_all.txt:3224`: `0x2cc8: 3b6d 0be0 0be2`;
- `disasm_all.txt:192232`: `0x8e94e: 422e 016d` (`clrb %fp@(365)`).

A comparação direta confirmou que `ssf2xj_decrypted.bin`, `ssf2xjr1_decrypted.bin` e `prototypes/ssf2xjr1/training_candidate_avalaunch_v8/ssf2xjdi_training_cpu.bin` têm nesses pontos, respectivamente, `1d4001696100`, `3b6d0be00be2` e `422e016d6100`; não contêm as três assinaturas esperadas em nenhuma ordem byte-swap pesquisada.

### Manifestos existentes

Os `PATCH_MANIFEST_V3..V8.json` locais documentam outro patch: menu/HUD/position/input-hold. Por exemplo, `training_candidate_avalaunch_v8/PATCH_MANIFEST_V8.json:2-8` descreve versão, ROM10 e helpers de gameplay/menu; `:44-46` descreve preservação dos helpers e gates direcionais. `:101-107` documenta scratch/input hold em RAM. Não há nesses manifestos um hook/NOP declarado para `+0x169`, `+0x16D` ou `+0x394`.

Portanto, a árvore local fornece **o detector e os comentários do mecanismo**, mas não fornece o patch de reversal com o par original→novo nem uma IPS que produza `734AABE4/3F50A405/9BF781C3`. Não é correto inventar os bytes do patch a partir do comentário “NOP”; o opcode 68k de NOP (`4E71`) é conhecido, mas a localização, comprimento e bytes exatos do patch completo não estão registrados aqui. O patch externo terá de ser identificado antes de qualquer implementação.

## Pontos incertos e riscos

1. Não foi feita execução em MAME/FBNeo nesta análise; timing, consumo real das flags e comportamento de cada ID permanecem não validados.
2. A referência não possui IPS/ASM de reversal na árvore localizada; os três signatures esperados só aparecem no detector Lua, não nos dumps examinados.
3. “After BLOCK” não é um evento explícito: o código usa `hitfreeze_counter`, `being_hit` e `being_thrown`, por isso hit/block/combo podem compartilhar a mesma preparação.
4. A tabela `reversal=true` é intenção do modo de treino. Itens com `memory_map` vazio/TODO, comentários “buggy” ou “works only on one side” não devem ser tratados como garantia de execução nativa.
5. A branch unpatched é playback temporal e exige uma gravação curta; não deve ser confundida com a branch patched native-flag, especialmente para Boxer e charge characters.
6. O menu atual cabe no limite de 28 handlers (Boxer New=26), mas adicionar opções requer revisar esse limite e a mistura de tipos na lista aleatória.

## Veredito

**Viável condicionalmente:** o mecanismo patched da referência é suficientemente especificado para servir como modelo de autoreversal native-flag por personagem, com trigger Always/Knockdown/Non-Knockdown/Once/Off, seleção única/múltipla, throw, custom playback e `Nothing`. A implementação, porém, depende de obter o patch ROM correto correspondente às três assinaturas do detector; nenhum patch desse tipo foi localizado no workspace.

**Viável com ressalvas:** a branch unpatched pode reproduzir uma ação gravada de 1–8 frames após ground hit/block compartilhado e wakeup, mas é uma heurística de playback, não uma flag nativa. Para a finalidade pedida, a conclusão correta é prosseguir somente após identificar os bytes/IPS de reversal e depois validar em runtime; esta tarefa não autorizou nem realizou essa implementação/validação.
