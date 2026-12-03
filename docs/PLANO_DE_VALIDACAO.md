# Plano de validação — SSF2X Avalaunch reversal

**Status:** BASE/DESIGN ONLY. Este arquivo é uma especificação de aceitação futura; não é código, patch, builder ou roteiro de execução agora.
**Base protegida:** v9S confirmada na placa pelo usuário, `delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10`.
**SHA-256 da ROM10-base:** `2f3e2599a61e745564d597a29376165ea77e9dbe2e832ef8d8135ad4142b1338`.
**Payload registrado:** 10088 bytes. ROM3/ROM4 não foram alteradas nesta etapa; futuros hooks podem exigir alterações nelas.

## Gate “ready to start coding”

Só se pode começar implementação após todos os itens abaixo estarem resolvidos e documentados:

- Separar o que está catalogado do que ainda é incerto: IDs, força, New/Old e flags vêm do catálogo local; presença no menu não prova execução nativa em runtime.
- Identificar e registrar o hook nativo exato, seus bytes/alcance e seu contrato. Não inferir o patch a partir de um comentário ou de um NOP genérico.
- Provar que a decisão é exclusivamente P2 e que OFF/cancelamento preserva o caminho original, sem limpar, consumir ou reescrever o estado normal de P1/P2.
- Fechar a política de consumo: para especial, consumir somente ao início nativo compatível; para NADA, consumir a oportunidade encerrada sem ação. Flag armada sozinha e janela expirada com falha não contam como sucesso.
- Entregar mapa RAM comprovado para cada estado novo. `FF7F00..FF7F7F` já está reservado pelo v9S; bytes sem símbolo não são livres.
- Congelar e verificar o hash da ROM10-base antes de qualquer trabalho. O original protegido não pode ser alterado nem usado como saída intermediária.
- Definir como Turbo/IRQ nativo se relaciona com frames de vídeo. Não usar contagem de frames desenhados como substituta da temporização da CPU.
- Definir a política de carga, hold de direção, facing e prioridade de input antes de considerar qualquer golpe aceito.

Enquanto um gate estiver aberto, o status do projeto deve aparecer como **BLOQUEADO — NÃO PRONTO**.

## Ordem de progresso futura

### 1. Piloto mínimo

Validar primeiro uma ação não-charge conhecida: **Ken Shoryuken**, com ID e força catalogados.

Em paralelo, validar **Boxer Buffalo Headbutt**, respeitando o flag específico +16D e uma política de carga explicitamente definida. Não fabricar carga escrevendo seus contadores. O caso Boxer não pode ser tratado como um especial comum nem como “carga normal” fabricada pelo reversal.

O piloto só passa se distinguir claramente: intenção armada, início real do especial, flag consumida e retorno ao estado original. Menu, catálogo ou flag escrita isoladamente não são aprovação.

### 2. Gatilhos e eventos do núcleo

Os alvos mínimos são o primeiro frame legal após **HIT**, **BLOCK** e **wakeup**.

Hitfreeze, combo e blockstring não podem liberar o dummy cedo. Um whiff sem contato não gera evento de reversal.

A definição de “Nothing” deve ser um evento resolvido: não executar, encerrar a tentativa e não fazer reroll a cada frame enquanto o estado persistir.

`Once`/UMA só é consumido pelo início real do especial escolhido ou por NADA resolvido numa oportunidade legal. Uma mera tentativa, flag escrita ou janela expirada sem execução não consome UMA. Após consumo, aguardar ARMAR; não renovar automaticamente a cada contato.

O caminho de throw recebido deve tratar recuperação do dummy. Não se deve interpretar automaticamente “throw recebido” como “throw especial a executar”.

Direção e facing devem ter política explícita: entrada absoluta ou relativa, prioridade de hold/input e comportamento quando os dois lados mudam de orientação.

HP refill seguro nunca pode causar impacto, recoil, hitfreeze ou outro evento de combate. A restauração verde do HUD/checker e o cancelamento do menu devem permanecer intactos.

Abrir/fechar menu, Cancel, Start, Coin e retorno ao combate precisam conservar a política original de input e não deixar reversal armado por acidente.

### 3. Extensões deliberadamente marcadas

Depois do piloto, **T. Hawk com força extra** é um gate separado; a correção New/Old e os endereços específicos precisam ser aceitos individualmente.

**Zangief com Lariat duplicado** é outro gate separado: Punch e Kick podem convergir ao mesmo par native ID/strength, portanto a distinção não pode ser prometida sem prova adicional.

Esses casos são extensões avançadas, opcionais e sem promessa de aprovação junto do piloto.

### 4. Expansão do catálogo

O catálogo New/Old atual cobre os 16 personagens e deve ser usado como fonte de dados já inventariada, não como 16 pesquisas independentes.

A expansão deve preservar a separação entre IDs/forças catalogados e comportamento runtime ainda incerto. Cada entrada não comprovada permanece marcada como pendente, mesmo que apareça no menu.

## Fora do núcleo inicial

Recording/Custom Sequence fica em trilha futura separada: exige buffer, formato, playback, sincronização e critérios próprios.

O executor específico de throws fica em trilha futura separada: edge de input, `prev_input`, facing e exceções de personagem não são equivalentes ao native flag de especial.

Nenhuma dessas trilhas deve ser simulada como se fosse parte do piloto nativo.

## Critérios de release

A **release principal** pode ser aceita somente com o gate de prontidão fechado, piloto Ken + Boxer aprovado, P2-only preservado, eventos HIT/BLOCK/wakeup corretos, whiff inerte, Nothing/Once resolvidos e menu/IRQ/HP-refill sem regressão.

A release principal deve declarar como pendentes qualquer personagem, força, carga, throw ou variação cujo runtime não tenha sido comprovado; catálogo completo não significa cobertura funcional completa.

Uma ampliação futura, se aprovada, poderá buscar cobertura aceita dos 16 personagens New/Old e tratar T. Hawk, Lariats, throws e Recording/Custom Sequence em trilhas separadas. Isso é proposta de expansão, não requisito adicional já aprovado pelo usuário para o núcleo inicial.

Não é permitido chamar a release principal de “Fightcade completa” enquanto essas trilhas futuras permanecerem bloqueadas.

## Registro desta etapa

Nenhuma implementação foi autorizada ou executada nesta etapa.

Nenhuma ROM, fonte, builder ou ferramenta foi alterada.

Nenhum teste MAME/runtime foi executado agora. A aceitação acima permanece planejada, não validada.
