# Contrato nativo de reversal — somente planejamento

Nenhuma rotina de reversal foi implementada, compilada ou executada. Base atual: V9S cujo menu com sombra foi confirmado na placa pelo usuário em 21/11/2026. Os levantamentos de consumidores nativos usam as ROMs de programa preservadas da v8/v9.

## Pedido ao motor do jogo

A extensão futura solicitará um especial nativo no P2. O jogo deverá construir seu ataque e executar seus frames. Não se escreverá artificialmente estado, subestado, animação, posição, velocidade, hitbox ou recuperação do personagem.

P1 tem base `FF844E`; P2, `FF884E`. O contrato identificado usa flag geral `+169`, ID `+16A`, força `+16B` e flag especial do Boxer `+16D`. Os offsets são hexadecimais. Arremessos e playback gravado não usam simplesmente esse mesmo contrato.

A prioridade é **menu/EXIT guard > solicitação de reversal > direção forçada P2 > input físico**. No backend de especial nativo, isso não significa soltar automaticamente a direção mantida: ele não necessita fabricar uma sequência de manche. Um executor futuro de inputs precisará assumir e devolver sua própria autorização temporária de input.

## Estados propostos

**OFF:** configuração desativada; nenhuma solicitação nova. No funcionamento estável em OFF, o caminho original deve permanecer intacto.

**IDLE:** observar contato e recuperação, sem solicitação pendente.

**PENDING:** conservar a ação escolhida e a identidade do episódio de contato. Novos hits dentro do mesmo combo não sorteiam outra opção a cada frame.

**LEGAL_WINDOW:** oportunidade de recuperação autorizada pelo motor. Armar a tentativa a tempo do consumidor nativo, sem antecipar a recuperação. A ordem exata do hook ainda precisa ser comprovada.

**CONSUMED:** especial realmente iniciado ou NADA resolvido na recuperação. Impedir repetição no mesmo episódio.

**EXPIRED:** janela encerrada sem execução; retirar a solicitação própria e registrar falha, sem fingir sucesso.

**ONCE_DONE:** UMA concluída; aguardar ARMAR, troca de configuração ou reset definido. Não é uma tentativa renovada automaticamente a cada contato.

Flag escrita não comprova sucesso. Para um especial, o consumo exige início nativo compatível com o ID escolhido. Para NADA, ocorre quando a oportunidade de recuperação se encerra sem ação. Uma janela expirada sem executar não consome UMA como se o golpe tivesse saído.

## Eventos e temporização

Observar estado/subestado anterior e atual, hitfreeze e dados nativos de recuperação. HIT e BLOCK precisam de contato real; um golpe que passou no vazio não deve gerar reversal. Estado parado/abaixado `0/2`, sozinho, não identifica o primeiro frame legal de wakeup.

O modo SEMPRE contempla oportunidades após hit, bloqueio e queda. QUEDA filtra episódios de knockdown; EMPE significa sem knockdown, não obrigatoriamente estar visualmente em pé. UMA permite uma oportunidade resolvida até rearmar. Esses nomes são opções de interface propostas, não flags já implementadas.

Usar ticks do motor, não simplesmente frames de vídeo. Turbo pode produzir relação diferente entre os dois. Snapshots podem observar HP alterado antes da escrita do estado de dano; a validação futura deve respeitar essa ordem, não inventar frames de recuperação.

## Carga: decisão ainda aberta

Separar duas políticas possíveis: **FORÇADO**, com intenção semelhante ao treinamento por flag nativa do Fightcade, e **CARGA REAL**, que exige a carga efetivamente obtida pelo dummy. Ainda não foi comprovado quanto o consumidor nativo contorna ou exige da carga em cada movimento.

Não assumir que só escrever ID/força respeita a carga normal. Também não preencher contadores de carga silenciosamente. A política deve ser escolhida e comprovada antes da implementação; a carga do P1 continua intocada. CARGA REAL exige mapa por movimento/personagem e não entra como funcionalidade garantida na primeira etapa.

## Cancelamento e propriedade

Abrir menu, sair da luta, trocar personagem/New–Old ou desligar invalida a intenção pendente. Uma tentativa não pode ficar armada por acidente após fechar o menu.

O módulo precisa identificar solicitações que ele próprio escreveu. Na transição para OFF, só poderá retirar uma solicitação própria ainda pendente; não limpar indiscriminadamente uma flag que o input natural do jogador ou outro caminho nativo acabou de atualizar. Sem solicitação própria, preservar completamente os campos nativos.

## Pontos identificados e pendências de integração

O disassembly registra consumidores em `7F87A`, `7F880`, `7F896`, `7F97C`, `7F982`, `7F988`, `7F998`, `80BAC`, `80CD6..80D02`, `82152..821A0` e `827B0..82806`. Os pontos de limpeza levantados são `782A2` e `8E94E`. Isso comprova consumo dos campos, não um hook aprovado nem timing pronto.

A integração preferida aloja o módulo/tabelas na ROM10. Ganchos estreitos nas ROMs 3/4 podem ser necessários para controlar limpeza e consumo na ordem correta. Não prometer atualização apenas da ROM10 para reversal.

A IPS/ASM externa não foi localizada. É possível desenvolver integração própria baseada no motor original; a IPS de terceiros não é dependência obrigatória. Não substituir instruções por NOP apenas a partir dos comentários do script.

## RAM e limites

Prever bloco lógico de 64–96 bytes para configuração, máscara de seleção, RNG próprio, episódio, snapshots, ownership, menu e métricas. O endereço físico continua **não atribuído**. Não presumir que `FF7F80` esteja livre nem reutilizar os backups de paleta em `FF7F00..FF7F7F`.

O RNG deve ser independente do RNG do jogo. Sortear uma entrada selecionada por episódio; preservar a escolha até resolver a oportunidade. Variantes selecionadas individualmente participam individualmente do sorteio. A distribuição e o método para evitar viés ainda precisam ser definidos antes de codificar.

## Fora do núcleo inicial

THROW exige backend de direção/botão, borda do input anterior, facing e exceções. CUSTOM exige formato de gravação, buffer e relógio de playback. Ambos já têm tipos separados no catálogo, mas não possuem executor nesta base. Não confundir receber um arremesso com escolher um arremesso como resposta.

## Condições para autorizar código depois

Fechar hook/ordem de limpeza e consumo, primeira janela legal, RAM física, ownership/cancelamento, política de carga e semântica de UMA. Preservar os endereços existentes e a base V9S. Depois implementar numa candidata separada e validar antes da expansão por personagem. Nenhum desses passos de implementação foi executado nesta etapa.
