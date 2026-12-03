# Parecer de viabilidade — reversão nativa SSF2X Avalaunch

21/11/2026. Pedido do usuário: analisar se a função de reversão do modo de treino Fightcade cabe na EPROM 10 e pode ser reproduzida. **Implementação não autorizada nesta etapa. A v8 permanece intacta.**

**Status em 21/11/2026 às 18h49 BRT: ideia salva e adiada a pedido do usuário. Retomar somente quando ele solicitar; não iniciar implementação, agendamento ou alterações na ROM por conta própria.**

## Conclusão para a decisão

**Capacidade comprovada: sim.** A ROM10 física tem 524.288 bytes; o código e os dados da v8 ocupam 9.812 bytes. A cauda contígua vazia, verificada como FF, tem 514.476 bytes, aproximadamente 502,42 KiB (98,13%). O endereçamento CPU já utilizado é 0x380000..0x3FFFFF. Não há indicação de que uma EPROM adicional seja necessária por falta de espaço para esta função. O tamanho final do módulo de reversão ainda não foi compilado.

**Reprodução nativa: tecnicamente viável, ainda não implementada nem validada.** O script local oferece uma rota por flag/ID/força do próprio jogo. O disassembly da ROM Avalaunch confirma consumidores nativos desses campos, inclusive um flag específico do Boxer. Portanto há uma base concreta para portar o controle para 68000 e deixar o jogo executar os golpes, em vez de escrever coordenadas, animação ou estado artificial de ataque. A parte nova deve respeitar o primeiro momento de recuperação permitido pelo jogo, sem libertar o dummy artificialmente de um combo ou blockstring.

O script também possui um caminho distinto de playback de inputs quando o patch de reversão não é detectado. Não confundir as duas implementações. A tela Select Reversal do exemplo corresponde à interface contextual por personagem do caminho com patch. O ZIP novo contém duas imagens, não um novo arquivo Lua; a análise usa a referência SSF2X enviada anteriormente pelo usuário.

## Funcionalidade e escopo

O catálogo é escolhido pelo personagem do P2 e pela versão New/Old; a interface expõe somente movimentos elegíveis e as variações de força declaradas. A seleção pode ser única ou múltipla, com sorteio uniforme entre as entradas selecionadas; Nothing permite tentativas sem ação. O controle de gatilho oferece Always, Knockdown only, Non-Knockdown only, Once e Off. Hit e bloqueio compartilham preparação por hitfreeze/recuperação no script: um golpe que passa no vazio não deve ser tratado automaticamente como um contato que ocorreu.

Especiais e suas forças, lista por personagem e sorteio têm uma rota nativa identificada. Arremessos usam outro caminho, baseado em direção/botão e manipulação da borda do input anterior, com exceções de personagens. Custom Sequence é playback gravado e exige um subsistema separado de gravação, armazenamento e reprodução; não é equivalente a apenas selecionar um ID de especial.

## Pontos pendentes antes de afirmar equivalência funcional

- A v8 não contém o patch/orquestrador de reversão do Fightcade. A IPS/ASM desse patch não foi localizada na árvore enviada. Não afirmar que os bytes esperados pelo detector já estão instalados. Uma implementação futura pode estudar esse patch externo ou construir integração própria a partir do código nativo; não é obrigatório depender eternamente de uma IPS de terceiro.
- A lógica e as tabelas podem residir na ROM10, mas não está demonstrado que apenas trocar a ROM10 seja suficiente. Dependendo do ponto escolhido para interceptar limpeza/consumo das flags, pequenos ganchos adicionais nas ROMs de programa 3/4 podem ser necessários.
- A janela exata de hit/block/wakeup, Turbo/frameskip, prioridades com hold-direção e menu, movimento de carga, Boxer e New/Old precisam de validação real no MAME. Não executar um especial no meio da recuperação nem alterar seus frames.
- Os 81 objetos reservados pelo overlay da v8 são um limite independente do espaço da EPROM. A lista extensa do Fightcade precisa de um submenu compacto/paginado, não de simplesmente acrescentar todas as linhas à página atual.
- A área FF7F00..FF7F7F está reservada para a v8. Memória temporária adicional deve ser mapeada antes de usar, sem presumir que bytes sem símbolo estejam livres.

Recomendação de escopo: se o usuário autorizar, iniciar com especiais/força por personagem, seleção única ou sorteada e condições de recuperação; tratar arremessos como caminho específico e decidir separadamente se Custom Sequence entra no projeto. A análise atual não é uma alegação de que todos os itens da tabela já funcionam; alguns comentários do script registram exceções e limitações.

## Evidências locais

- `rom10_capacity.json`: medida do chip/payload/cauda FF e hash da v8.
- `example_observations.json`: conteúdo do ZIP e leitura das duas telas fornecidas.
- `script_reversal_findings.md`: funções, condições e referências de linha da implementação Lua SSF2X.
- `native_capacity_findings.md`: capacidade/endereço, limites RAM/menu e consumo nativo confirmado.
- `native_disasm_reversal_windows_cpu_raw_v8.txt`: janelas de disassembly independente dos consumidores.
- Fontes originais: `user_training_reference/fbneo-training-mode/games/ssf2xjr1/ssf2xjr1.lua`, `guipages.lua`, `character_specific.lua`, `memory_addresses.lua`, `gamestate.lua`.

Referência da v8 preservada: ROM10 SHA256 `7dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10`, payload 9.812 bytes. Nenhum patch de reversão foi produzido e nenhum builder foi executado nesta missão.
