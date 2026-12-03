# Balrog/Boxer (M. Bison) em SSF2X: técnicas japonesas de charge e validação no dump

## Resultado direto

Até aqui, **não encontrei nem confirmei no dump uma falha que faça o contador do Ground Straight avançar mais de um frame de jogo por frame**. O que encontrei na comunidade japonesa são técnicas de cancelamento/combinação que **sobrepõem o tempo normal da carga ao pulo e aos golpes**, além de um cancelamento de Crazy Buffalo que é descrito como dispensando uma pré-carga separada. Isso pode reduzir a espera percebida numa sequência, mas não é a mesma coisa que acelerar o temporizador.

## O que medimos no dump do usuário

O programa decifrado e executado localmente no MAME registra, nos campos de treino de Boxer que já havíamos mapeado, os limiares seguintes em ensaios repetidos:

- Ground Upper: pronto em aproximadamente **48 frames**;
- Ground Straight: aproximadamente **56 frames**;
- tentativas com outros golpes, pulsações de botão e carga diagonal não reduziram de forma consistente esses limiares.

Uma validação automatizada da rota japonesa `cr.LP ×3 → st.LP → DGS` manteve P2 como alvo e confirmou que os jabs acertaram. Tentamos DGS por volta de 21 frames após começar a segurar trás/baixo-trás; o campo Ground Straight permaneceu em `02` e o dash não foi reconhecido. Portanto, **essa rota não demonstrou carregar do zero em apenas três jabs no dump desta revisão**. O guia japonês pode estar descrevendo uma sequência com carga prévia/tempo acumulado antes dos jabs ou outra condição de execução; não a trato como prova de aceleração.

Também reproduzimos automaticamente a entrada publicada para `cr.LP ×5 → 3136 → LP+LK`, mas o teste executou jabs sem ativar Crazy Buffalo nem mudar o campo correspondente. Logo, essa técnica ainda fica **não confirmada na nossa reprodução**; não a apresento como um resultado verificado da ROM.

## Técnicas japonesas encontradas

1. **Rota para Ground Straight após jump-in:** a página japonesa de Bison lista `J.HP → cr.MP → DGS` ou `DGU`, e recomenda fazer o cancelamento um pouco mais tarde para ganhar tempo de charge. É a recomendação mais próxima do combo que o usuário descreveu. A fonte especifica jump heavy punch; não afirma que jump medium punch seja equivalente.
2. **Jabs como parte da janela de charge:** a mesma página lista `cr.LP ×3 → st.LP → DGS` e diz que o tempo de charge do DGS equivale a cerca de três LPs mais um pouco. Isso deve ser lido como um jeito de encaixar/continuar a carga dentro da sequência, não como prova de que a ROM acelera o contador.
3. **Cancelamento tardio após chain-cancel:** a FAQ japonesa explica que, depois de uma sequência de rapid-cancel, ainda é possível cancelar mais tarde em certas situações. Para Balrog, cita especificamente `cr.LP` seguido de DGS como caso em que o cancelamento tardio é útil.
4. **Soltar a carga sem passar pelo neutro:** a análise de sistema de T. Akiba explica que, ao soltar uma carga, qualquer direção diferente da direção carregada pode cumprir o passo de liberação; neutro não é obrigatório. Para DGS, a aplicação prática é manter trás/baixo-trás e mudar diretamente para baixo-frente + soco, sem gastar um frame deliberado no neutro. Isso otimiza a entrada, mas não reduz os 56 frames de charge medidos.
5. **Atalho comunitário para Crazy Buffalo:** a wiki japonesa descreve `cr.LP ×5 → 3136 → LP+LK` como um rapid-cancel de dez hits que dispensaria uma pré-carga separada. Como nossa tentativa automática não executou o super, permanece uma hipótese comunitária a reproduzir com o timing/hit-cancel exato, não uma descoberta confirmada neste dump.

## Próximo teste prático recomendado

Para a rota do safe jump, a hipótese mais forte é **começar a acumular trás antes do momento em que começa a pequena janela do combo** e usar a janela do jump-in e do cr.MP para completar a carga. A sequência japonesa publicada é `J.HP → cr.MP → DGS`, com cancel um pouco atrasado. No dump desta revisão, a referência de DGS é cerca de 56 frames; por isso, o plano não é “dar um golpe para carregar mais rápido”, e sim começar a carga antes e deixar que o tempo do pulo/golpe conte enquanto se prepara o cancel. A entrada final pode ir de trás/baixo-trás diretamente para baixo-frente + P, sem neutro.

## Fontes japonesas consultadas

- [Street Fighter II Wiki — página de Bison](http://sf2.gamedb.info/wiki/?%A5%D0%A5%A4%A5%BD%A5%F3): rotas de combo para SSF2X, incluindo `J.HP → cr.MP → DGS/DGU`, o cancel tardio e `cr.LP ×3 → st.LP → DGS`.
- [Street Fighter II Wiki — FAQ sobre rapid-cancel e cancelamento tardio](http://sf2.gamedb.info/wiki/?%A4%E8%A4%AF%A4%A2%A4%EB%BC%C1%CC%E4): explica o cancelamento tardio após rapid-cancel e menciona DGS de Bison.
- [T. Akiba — análise de sistema](https://games.t-akiba.net/sf2/theo_sys.html): regras de entrada de movimentos de carga, liberação sem neutro e princípios de cancelamento.
- [T. Akiba — página de Bison](https://games.t-akiba.net/sf2/m_bison.html): especiais, mudanças entre versões e estratégia de Bison.
- [T. Akiba — tópico arquivado sobre combos de Bison (2007)](https://bbs.t-akiba.net/sf2/bbs.cgi?log=data&tree=c12080): discussão de rapid-cancel/standing LP → DGS; o próprio participante observa que a rota é difícil e questiona sua vantagem prática.
