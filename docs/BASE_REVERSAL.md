# Base de reversal — SSF2X japonês 940223 / Avalaunch

A V9S com sombra igual à do HUD é a base preservada. Você confirmou que o menu funcionou na placa. Esta entrega organiza o reversal, mas **não implementa nada no código ou nas ROMs**. Não houve montagem, execução MAME ou geração de uma nova candidata nesta etapa. [1]

## Caminho escolhido para preparar

Preparar um executor de especiais nativos do P2: escolher o golpe e a força, solicitar ao consumidor original e deixar o próprio jogo iniciar o movimento no momento legal. Não reproduzir Lua dentro da placa, não trocar animação manualmente e não antecipar a recuperação do dummy.

Os campos identificados são flag geral `+169`, ID `+16A`, força `+16B` e flag específica do Boxer `+16D`, relativos ao objeto do personagem. Há consumidores e limpezas nativas identificados, mas o hook exato e sua ordem de execução ainda precisam ser fechados. Integração própria é viável; não depender obrigatoriamente de uma IPS externa que não foi localizada. [3]

O dummy deve continuar sofrendo impacto, recuo, hitfreeze, hitstun e combos normalmente. Não congelar coordenadas ou estados. Manter vida/super, NUNCA dizzy, posicionamento aplicado uma vez, HUD de carga, Start P1 e as oito direções de P2 como já funcionam. A carga do Boxer P1 não será modificada pelo reversal.

## Catálogo preparado por adversário

O catálogo reúne os 16 personagens, com New e Old separados: 32 conjuntos e 447 entradas expandidas da referência, incluindo os arremessos catalogados. Cada especial conserva ID, força resolvida, linha de origem, variante, informação de carga e restrição New-only. Foram adicionados aliases compactos para o menu. Tudo permanece marcado como apenas catalogado, sem homologação runtime. [2]

NADA tem um tipo próprio com ID/força nulos. THROW e CUSTOM possuem tipos separados, sem executor inicial. Golpes especiais de comando, como SPD, não devem ser confundidos com o tipo THROW usado para arremessos normais.

A maior lista do núcleo proposto é Boxer New: 24 especiais expandidos mais NADA, totalizando 25 slots. Uma máscara de 32 bits comporta essa seleção. O catálogo original desse caso tem 26 entradas porque também contém dois arremessos normais. NADA não altera essa contagem histórica. [2]

Old Honda preserva a mudança de strength-set da referência, sem sobrescrevê-la com os dados New. Old Dictator não recebe Devil's Reverse. Para Zangief, Lariat Punch e Kick convergem ao mesmo ID/força nas duas variantes; a diferença de execução ainda não foi comprovada. Não apresentar essas opções como dois resultados distintos ou duplicar seu peso no sorteio antes de resolver o contrato. [2]

## Modos e oportunidades

MODO terá OFF, FIXO e ALEAT. FIXO conserva uma opção selecionada. ALEAT sorteia entre as entradas marcadas usando gerador próprio, sem avançar o RNG do jogo. O sorteio deve ser uniforme entre entradas expandidas, não entre famílias de movimentos: três forças de Headbutt mais NADA dão 75% de Headbutt e 25% de NADA. A escolha fica presa ao episódio de contato, sem sortear de novo a cada frame.

EVENTO terá SEMPRE, QUEDA, EMPE e UMA. SEMPRE contempla recuperação após hit, bloqueio ou queda. QUEDA filtra knockdown. EMPE significa contatos sem queda, inclusive quando o personagem estava abaixado. UMA permite uma oportunidade resolvida e depois aguarda ARMAR. Um golpe que passou no vazio não cria oportunidade.

Uma flag escrita não é sucesso. Para especial, UMA só é consumida quando o movimento escolhido realmente começa. Para NADA, a oportunidade é consumida ao resolver a recuperação sem injetar ação. Expirar sem conseguir executar não equivale a sucesso. Nenhuma opção libera o dummy durante hitfreeze ou no meio de um combo. [3] [4]

## Menu sem voltar ao problema visual

Manter TREINO/DUMMY/BOXER e a sombra quadriculada aprovada. REV entra como quarta opção lógica da DUMMY através de rolagem de três linhas, não como quarta guia. O submenu identifica personagem P2 e New/Old e usa catálogo de três opções por página. [5]

O limite continua em 81 objetos. A configuração está orçada em 81 e o catálogo em 78, ambos já incluindo os 27 blocos da sombra. Não há autorização para reintroduzir apagamento dos objetos nativos, fundo opaco gigante ou desativação CPS-B. Estes são limites calculados de projeto, não testes de um menu novo. [5]

Trocar P2 ou New/Old invalida seleção e pedido pendente e volta a OFF. Abrir menu, sair da luta ou desligar também cancela a intenção. O cancelamento precisa retirar somente pedidos pertencentes ao módulo, preservando os campos que o jogo/input humano acabou de gerar. NADA e OFF não anulam a direção mantida escolhida no menu. [3]

## Carga: ainda precisamos decidir

Há duas políticas possíveis. FORÇADO busca a resposta automática de treinamento pelo caminho de flags, semelhante à intenção da referência Fightcade. CARGA REAL exigiria a carga efetivamente obtida pelo dummy e verificações próprias por movimento.

Ainda não foi comprovado em cada consumidor quanto escrever a flag contorna ou exige da carga. Portanto nenhuma dessas políticas está escolhida nem garantida. Não preencher contadores de carga silenciosamente, não anunciar respeito automático à carga normal e não afetar P1. Essa decisão fica explicitamente pendente antes do código. [3]

## Espaço e integração

A ROM10 tem 524288 bytes; o payload V9S usa 10088 e sua cauda contém 514200 bytes `FF`, cerca de 502,15 KiB. Isso deixa folga de armazenamento para módulo e tabelas, mas não comprova sozinho o timing ou todos os hooks necessários. [1]

A proposta de estado novo é um bloco lógico de 64–96 bytes: configuração, seleção, RNG, episódio, snapshots, ownership, menu e métricas. Nenhum endereço físico foi atribuído. Não presumir que `FF7F80` esteja livre nem ocupar a reserva atual `FF7F00..FF7F7F`. O módulo pode ficar na ROM10, mas futuras correções estreitas nas ROMs 3/4 podem ser necessárias. Não prometo atualização apenas da 10 para reversal. [3]

## Piloto e exceções futuras

O piloto proposto combina **Ken Shoryuken: ID 4, forças 0/2/4**, com **Boxer Buffalo Headbutt: ID 6, forças 0/1/2**. São dados catalogados, ainda não execuções aprovadas. Ken Shoryuken não é ID 0; esse ID corresponde ao Hadouken no catálogo do Ken. [2]

TAP precisa verificar interação com negative edge. Tomahawk do Hawk precisa tratar os campos extras de força. Lariats do Zangief e o TODO de Final Atomic Buster exigem atenção separada. Supers que a referência exclui de reversal não foram acrescentados artificialmente à lista. [2] [4]

Throws normais exigem direção/botão e borda do input anterior. CUSTOM precisa de gravação, buffer, duração e playback por tick nativo; não deve gravar Coin/Start ou controles de sistema. Essas duas trilhas estão previstas como extensão, não como funcionalidade implementada nem requisito adicional já aprovado por você. [6]

## O que falta antes de escrever código

A organização da base está concluída. Para declarar a implementação pronta para começar, faltam fechar: hook e ordem de limpeza/consumo, região RAM física comprovada, primeiro tick legal após hit/block/wakeup, política de carga e cancelamento com ownership seguro. A relação entre ticks do motor e frames de vídeo/Turbo também deve ser respeitada. [4]

Depois de resolver esses pontos e receber sua autorização para implementar, a candidata será criada separadamente. Primeiro validar Ken e Boxer, preservar a V9S e só então expandir a cobertura. Catálogo completo não significa reversal funcional em todos os personagens.

## Arquivos desta base

`CATALOGO_REVERSAL.json` contém os dados normalizados. `RESUMO_CATALOGO.json` registra contagens e duplicações. `MENU_E_CONTROLES.md` e `LAYOUT_MENU_PROPOSTO.json` descrevem navegação e orçamento. `CONTRATO_NATIVO.md` define o pedido ao motor; `CONTRATO_CONFIGURACAO.json` separa modos e tipos. `PLANO_DE_VALIDACAO.md` contém os critérios futuros. `BASE_PLACA_CONFIRMADA.json` identifica a ROM preservada, e `STATUS_IMPLEMENTACAO.json` registra que nenhum reversal foi implementado.

## Referências

[1]: ./BASE_PLACA_CONFIRMADA.json "Identidade V9S e confirmação do menu na placa"
[2]: ./CATALOGO_REVERSAL.json "Catálogo normalizado com linhas da referência Lua do usuário"
[3]: ./CONTRATO_NATIVO.md "Campos nativos, consumidores levantados e pendências de integração"
[4]: ./PLANO_DE_VALIDACAO.md "Critérios de prontidão e validação futura"
[5]: ./MENU_E_CONTROLES.md "Menu proposto e orçamento calculado de objetos"
[6]: ./CONTRATO_CONFIGURACAO.json "Configuração e contratos reservados para futuras extensões"
