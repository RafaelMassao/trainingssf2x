# Revisão read-only — SSF2X: Pof/FBNeo versus Avalaunch v3

**Escopo:** somente `ssf2xjr1`/SSF2X. Leitura estática dos arquivos locais fornecidos; nenhum fonte ROM/Lua/ASM foi modificado, nenhum arquivo foi baixado e não houve pesquisa web.

## Conclusão executiva

- **Pof/FBNeo:** usa `0x7FFF` como `trainingmaxhealth` e `0x30` como super cheio, mas o refill de vida é condicionado ao estado do personagem e ao fim do combo. O HUD de vida pode ser escalado separadamente. O módulo lê hitstun/stun/dizzy; não há escrita direta nos campos de hitstun/stun/dizzy do ator. O selector de dizzy é somente para **P2** e começa em **Normal**.
- **Avalaunch v3:** no estado inicial, vida e super de P1/P2 ficam ligados, `DIZZY_MODE=1` (Off), posição dummy no meio e HUD ligado. Durante a luta, `apply_training_options` é chamado pelo wrapper e, com HP ligado, grava `0x7FFF` em vida, backup e HUD de ambos os jogadores; com super ligado, grava `0x30` no meter.
- A v3 tem um gate separado (`training_stun_gate`) que tenta decidir o dizzy no momento do golpe, enquanto o Pof controla apenas os words de timeout/damage `FF88AA/FF88AC`. No arquivo v3 analisado, o símbolo do gate está definido, mas não aparece uma instalação explícita que substitua/chame `7F06E`; portanto, a leitura estática **não prova a alcançabilidade em runtime**.
- O relato de falta de animação de tomar golpe, recuo ou combo não pode ser atribuído somente a estas políticas sem evidência de execução/trace. A recomendação abaixo separa as prioridades de vida, super, dizzy e posição, sem afirmar causalidade.

## 1. Pof/FBNeo — defaults e selectors

### Defaults relevantes

- `games/ssf2xjr1/ssf2xjr1.lua:578-582` define `trainingmaxhealth = 0x7FFF`, `p1/p2maxhealth = 0x7FFF` e `p1/p2maxmeter = 0x30`.
- `games/ssf2xjr1/ssf2xjr1.lua:70-106` define, para P1 e P2, `refillhealthenabled=true`, `instantrefillhealth=false`, `instantrefillmeter=true` e `refillmeterenabled=true`. O HUD de combo e vida começa habilitado; o HUD de meter começa desabilitado.
- `games/ssf2xjr1/customconfig.lua:1-20` define `dizzy_selector = -1` por padrão.
- `games/ssf2xjr1/guipages.lua:73-95` confirma os três estados do selector P2: `-1 = Normal`, `0 = Off (never dizzy)`, `1 = On (always dizzy)`.

**Resultado:** o default efetivo do Pof é vida com refill não-instantâneo/condicionado, super instantâneo cheio e dizzy P2 normal. Não há selector Pof de “posição inicial dummy”.

### Posição no Pof

O único lock de posição encontrado é outro recurso: `games/ssf2xjr1/ssf2xjr1.lua:2686-2717`. Ele captura a posição atual uma vez e continua escrevendo `pos_x` enquanto P1/P2 estiverem marcados como locked. Isso não é uma política de “pin inicial uma vez e depois livre”.

## 2. Pof — como vida/refill e super funcionam

### Refill de vida do módulo SSF2X

`games/ssf2xjr1/ssf2xjr1.lua:641-687` implementa `writePlayerOneHealth`/`writePlayerTwoHealth`. A função recebe um argumento `health`, mas o caminho de escrita aprovado grava `p1maxhealth`/`p2maxhealth` nos três campos `life`, `life_backup` e `life_hud`; o argumento incremental não é usado diretamente.

As condições são state-gated:

- vida muito baixa (`<16`): refill de emergência independentemente do estado;
- vida `<33`: refill em uma condição menos restrita, desde que o oponente não esteja em special e o próprio jogador não esteja `being_hit`;
- caso normal: só quando a vida está abaixo do máximo, o jogador não está `being_thrown`, `being_hit` ou `blocking_attempt`, o oponente está parado/agachado e `projectile_ready` está ativo.

`games/ssf2xjr1/ssf2xjr1.lua:730-861` contém `neverEnd_p1/p2`, chamado a cada frame por `ST_Training_basic_settings` em `:4436-4444` e pelo `Run` em `:4475-4482`:

- com `instantrefillhealth=false`, calcula uma vida escalada para o HUD (`:758-780` e `:820-842`) e preserva a aparência da barra durante o dano;
- marca refill pendente quando a vida chega ao limite ou quando o jogador sai de hit/throw/landing (`:747-789` e `:809-849`);
- efetiva o refill pelos mesmos writers state-gated de `:641-687`.

Assim, a política Pof não é “gravar 7FFF incondicionalmente em todos os campos após cada golpe”. É: manter a partida viva, mostrar dano escalado e restaurar a vida inteira quando o estado permite, com exceções de emergência para evitar o fim do round.

### Camada genérica de combo/refill do core

Além do `neverEnd` específico, o core registra handlers genéricos:

- `fbneo-training-mode.lua:1085-1098` e `:1165-1190`: contam dano como combo somente quando há diferença de vida e `modulevars.*.inhitstun`; zeram o combo quando não há hitstun.
- `fbneo-training-mode.lua:1100-1121` e `:1192-1213`: iniciam o refill quando o combo muda e o alvo já não está em hitstun; cancelam o refill enquanto há hitstun; depois chamam os writers de vida.
- `fbneo-training-mode.lua:1124-1149` e `:1216-1241`: fazem a política análoga para meter.
- O registro ocorre em `fbneo-training-mode.lua:3182-3250`; o `Run` fica no callback GUI e os handlers `registerafter` rodam depois, conforme `fbneo-training-mode.lua:3408-3423`.

O core tem velocidade configurável 10 no default geral (`fbneo-training-mode.lua:156-174`), mas, no SSF2X, os writers do módulo Pof descritos acima gravam o máximo quando autorizados. Portanto, ao comparar “refill após combo”, é importante não interpretar a variável de incremento do core como prova de uma escrita incremental efetiva no ROM.

### Super

- `games/ssf2xjr1/ssf2xjr1.lua:689-717` lê/escreve o meter; fora da luta a leitura retorna `0x30`, e dentro da luta a escrita vai ao byte `special_meter` apenas se o estado for `in_match`.
- O default `instantrefillmeter=true` para os dois jogadores está em `games/ssf2xjr1/ssf2xjr1.lua:94-105`.

## 3. Pof — diferenciação hitstun/dizzy e o que não é tocado

Há duas camadas de leitura distintas:

1. Os writers/combos usados pelo core chamam `playerOneInHitstun`/`playerTwoInHitstun` (`fbneo-training-mode.lua:1051-1067`).
2. O analisador de frame do SSF2X calcula `gamestate.*.in_hitstun`/blockstun em `games/ssf2xjr1/ssf2xjr1.lua:2895-2909`, usando mudança do contador, hitfreeze e estado `being_hit`.

As funções específicas do Pof são assimétricas (`games/ssf2xjr1/ssf2xjr1.lua:591-617`):

- P1: se `gamestate.P1.dizzy` for verdadeiro, retorna **false**; caso contrário, retorna verdadeiro somente para `state == being_hit`.
- P2: ao entrar em dizzy, retorna **true somente na primeira leitura** usando `p2dizzy`; enquanto o dizzy persiste, retorna false. Fora do dizzy, usa `state == being_hit`.

Isso é uma adaptação para o contador de combo, não uma limpeza do estado de hitstun. Os campos são apenas lidos no modelo de memória: `memory_addresses.lua:42-65` declara `stun_counter`, `stun_meter`, `destun_meter`, `hitstun_counter` e `dizzy_flag`; `gamestate.lua:118-159` lê esses campos.

Na varredura de escritas do módulo SSF2X não aparecem writes para esses campos de ator. A única escrita explicitamente ligada ao controle de dizzy é `FF88AA/FF88AC` em `games/ssf2xjr1/ssf2xjr1.lua:2559-2573`:

- selector `-1`: retorna sem escrever, preservando o comportamento normal;
- selector `0`: escreve zero nos dois words;
- selector `1`: escreve `0x40` nos dois words.

`p2DizzyControl` roda a cada frame em `ST_Training_basic_settings` (`:4436-4444`). Portanto, no Pof, “Off/On” é uma política sobre os words de timeout/damage; não é uma rotina que zera `+5C/+5E`, globais via `A5` ou o contador de hitstun do ator.

## 4. Avalaunch v3 — vida, super e dizzy/hitstun

### Defaults e aplicação por frame

- `ssf2x_training_avalaunch.s:78-103`: primeiro estado liga `P1_HP_ON`, `P1_METER_ON`, `P2_HP_ON`, `P2_METER_ON`, define `DIZZY_MODE=1`, `DUMMY_POS=0`, `HUD_ON=1` e limpa flags de menu/posição.
- `ssf2x_training_avalaunch.s:49-58`: ao primeiro frame de luta, marca `FIGHT_SEEN` e `POS_PENDING`, depois chama `apply_training_options` e `apply_dummy_position`.
- `ssf2x_training_avalaunch.s:315-340`: enquanto a luta está no estado verificado, `apply_training_options` roda pelo wrapper; com HP ligado, escreve `0x7FFF` em `life`, `life backup` e `life HUD` para P1 (`:324-326`) e P2 (`:334-336`) em cada passagem. Com meter ligado, escreve `0x30` em `FF8702`/`FF8B02` (`:328-340`).

Isto é mais agressivo que o refill state-gated do Pof: a vida interna, o backup e a vida exibida são mantidos coerentes por gravação de máximo em cada frame enquanto os toggles permanecerem ligados.

### Dizzy e gate de stun

- `DIZZY_MODE` é documentado como `0 normal, 1 off, 2 always` em `ssf2x_training_avalaunch.s:19` e ciclado em `:283-297`.
- `apply_training_options` (`:342-354`) deixa Normal passar; em Off (`1`) limpa `FF88AA` e `FF88AC` (`:348-350`); em Always (`2`) deixa a decisão para `training_stun_gate` (`:352-354`).
- `training_stun_gate` (`:777-803`) testa A6 como vítima, reproduz o teste original em `0x01F2(%a6)` e, no caminho Off, contém as limpezas de `0x005C(%a6)`, `0x005E(%a6)`, `-22294(%a5)` e `-22292(%a5)` (`:793-798`). No caminho Always, preserva hit guardado (`0x0049(%a6)`) e força o byte `0x0123(%a6)` antes do salto original (`:799-803`).

**Limite de conclusão:** o arquivo v3 contém essas instruções de limpeza, mas a busca no próprio arquivo mostra apenas a declaração global de `training_stun_gate` e os saltos internos; não há, neste arquivo, um patch/instalação explícita no endereço `0x7F06E`. Logo, não é correto concluir apenas pela fonte que a rotina “nunca limpa” ou que o gate esteja efetivamente alcançado no hardware. O que pode ser afirmado é: a lógica de limpeza existe no corpo do gate, e a alcançabilidade do gate não está demonstrada no arquivo fornecido.

## 5. Avalaunch v3 — posição dummy

- Na primeira entrada em luta, `FIGHT_SEEN` gera `POS_PENDING` (`ssf2x_training_avalaunch.s:49-55`).
- A seleção de posição também gera `POS_PENDING` (`:298-313`).
- `apply_dummy_position` calcula meio/esquerda/direita usando os limites nativos de câmera e grava P2/P1 em `FF8854`/`FF8454` (`:356-382`).
- Enquanto `MENU_OPEN` está ativo, a rotina não limpa `POS_PENDING`; após o menu fechar, a próxima passagem limpa o pending (`:383-385`).

Em outras palavras, a v3 não é um lock permanente de movimento normal; ela mantém a posição pendente durante a prévia/menu e consome o pending depois do fechamento. O Pof, por sua vez, só oferece lock explícito contínuo (`ssf2xjr1.lua:2686-2717`) e não o pin inicial da v3.

## Recomendações restritas às prioridades solicitadas

1. **Vida:** escolher explicitamente entre (a) a política Pof, com refill inteiro somente após o alvo sair de hit/throw/block e com exceções de vida baixa, ou (b) a política v3 de `0x7FFF` por frame. Para preservar a leitura de hitstun/recuo durante o teste, não misturar refill de vida com limpeza de campos de stun. Se o objetivo for vida infinita, manter `life`, `life_backup` e `life_hud` coerentes, mas tratar a barra/HUD como uma camada separada da decisão de refill.
2. **Super:** manter `0x30`/full meter como toggle independente de vida e dizzy. O comportamento Pof (`instantrefillmeter=true`) é o baseline mais direto; a v3 já o reproduz com `FF8702`/`FF8B02` por frame.
3. **Dizzy:** alinhar o default ao teste desejado antes de qualquer gravação em CPS2: Pof começa Normal; v3 começa Off (`DIZZY_MODE=1`). Para Off/Always, validar primeiro a instalação real do gate em `7F06E`; não assumir que o corpo de `training_stun_gate` está ativo apenas porque o símbolo existe. Manter o ramo original para Normal e preservar o filtro de golpe guardado do ramo Always.
4. **Posição:** para “dummy inicial apenas 1x e depois livre”, usar `POS_PENDING` somente na primeira aplicação fora do menu (ou em uma transição explícita de fechamento do menu), consumir o flag imediatamente após essa escrita e não escrever `pos_x` no loop normal. Mudanças futuras no menu devem apenas rearmar `POS_PENDING` quando o usuário selecionar uma nova posição; não transformar o pending em lock contínuo.

**Caveat final:** esta nota é uma comparação de código e não uma validação de execução na CPS2 real. Ela não atribui a falta de animação de golpe, recuo ou combo a uma causa única.
