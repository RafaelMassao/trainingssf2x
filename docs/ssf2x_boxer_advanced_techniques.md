# Técnicas avançadas de Boxer em SSF2X

## Notação para executar

Usei a notação numérica relativa ao personagem: **4 = trás**, **6 = frente**, **1 = baixo-trás**, **2 = baixo**, **3 = baixo-frente** e **8 = cima**. Se você estiver virado para a esquerda, espelhe as direções. LP/MP/HP são socos fraco/médio/forte; LK/MK/HK são chutes fraco/médio/forte.

## Melhor achado: Upper Crazy — DGU → Crazy Buffalo

Essa é a técnica avançada que consegui reproduzir no dump do usuário. A ideia é iniciar um **Dash Ground Upper fraco (DGU)** e encaixar a entrada de Crazy Buffalo enquanto o DGU ainda está na janela de movimento/recuperação. A wiki japonesa explica que o buffer do super é longo e que a recuperação curta do DGU torna a rota particularmente útil para punir alguém que tente agir; outros dash moves também podem servir, mas o DGU é a opção mais fácil segundo a fonte. [1]

**Passo a passo, olhando para a direita:**

1. Segure **4** para carregar. No ensaio usei 76 frames para garantir que a carga do DGU estivesse pronta; nos registros anteriores do dump, o limiar medido para golpes de carga horizontal ficou na faixa de cerca de 56 frames.
2. Faça **3+LK** para iniciar o DGU fraco.
3. Durante o começo do DGU, coloque **4**.
4. Em seguida, coloque **6+LP** para completar Crazy Buffalo. A entrada precisa ser contínua; não acrescente neutro entre as direções.
5. Se a última parte falhar no controle físico, a fonte japonesa recomenda tentar um pequeno “roll”/pressionamento deslocado dos botões de soco no final, soltando-os depois. A reprodução automatizada no dump funcionou com LP simples, então comece pela versão simples antes de complicar a execução. [1]

**O que vi no dump:** o parser de DGU e de Crazy Buffalo avançou durante a entrada, e a vida do dummy caiu de `FF` para `E7` — 24 pontos hexadecimais de dano. A mesma perda ocorreu no controle positivo em que executei o Crazy Buffalo convencional, sem DGU. Isso é uma boa confirmação de que o super saiu na rota combinada, não apenas de que os botões foram lidos.

Também testei sua ideia do canto. No ensaio de proximidade, o oponente começou a cerca de 80 unidades de distância; no ensaio “de canto”, foi colocado perto do limite direito do estágio, a cerca de 144 unidades. **A rota também acertou no teste do canto, mas o dano registrado foi o mesmo**. Então, para fazer o comando sair, o canto não é requisito. Na partida, canto ainda pode ajudar a manter o alvo dentro do avanço e a evitar que ele escape; o meu teste não encontrou aumento de dano nessa comparação isolada.

## Para converter a sequência do super

Crazy Buffalo pode começar com soco ou chute. A ficha japonesa diz que começar com **K** faz o primeiro golpe ser um Upper; começar com **P** inicia com Straight. Durante a animação, segurar K pode converter os golpes intermediários para Upper; P retorna a sequência para Straight. O golpe final é sempre Turn Punch. A fonte também observa que o primeiro ataque tem invulnerabilidade e que o super normalmente rende cinco acertos quando o primeiro golpe conecta. [1] [3]

Use isso como ajuste de cobertura: contra alguém que está pulando ou pode sair do chão, experimente ativar com K ou segurar K durante os golpes intermediários. Não consegui separar e medir essa variação de botões no ensaio atual do dump; aqui a confirmação é documental, não experimental.

## Pressão depois de DGU e DGS

Outra opção documentada é usar o **DGU fraco para entrar no alcance e ameaçar agarrão ou Headbutt**. DGU não acerta personagens agachados em certas situações, mas deixa pouca recuperação; por isso a ameaça seguinte pode ser o agarrão contra quem fica defendendo baixo ou o Headbutt contra quem tenta responder. O guia de Bison descreve essa mistura como uma das vantagens do DGU. [1] [2]

Com DGS, a ideia é preservar a carga baixa: **1 segurado → 3+P para DGS → 8+P para Buffalo Headbutt** assim que a recuperação permitir. A wiki japonesa aponta que DGS pode manter a carga baixa e que Headbutt pode sair imediatamente depois. Isso é uma sequência de pressão/mix-up, não um atalho para carregar mais rápido. Eu ainda não a testei como sequência completa contra um adversário que esteja defendendo no dump. [1]

## Turn-to-Dash-to-Turn

A wiki japonesa chama essa técnica de “Turn to Dash to Turn”. A descrição é dar um dash usando os três botões de uma mesma família ao mesmo tempo para selecionar a versão fraca e começar a carregar Turn Punch junto ao início do dash. O objetivo é continuar avançando sem soltar um golpe vazio que denuncie a carga. A mesma ideia pode ser usada com Dash Upper como anti-aéreo; a fonte cita preparar um Turn Punch de nível baixo para coincidir com a recuperação do adversário. [1]

**Forma de experimentar:** faça o input do dash com os três botões correspondentes juntos — por exemplo, **4 segurado → 6+PPP** para um Dash Straight fraco — e mantenha a família de botões de Turn Punch pressionada enquanto avança; solte-a quando quiser liberar o Turn Punch. Para DGU, teste **4 segurado → 3+KKK**, mantendo KKK depois do início do Upper e soltando no nível que você escolheu. A descrição japonesa indica que o dash de três botões deve sair fraco; não confirmei esse encadeamento específico de Turn Punch nos meus testes do dump, então trato o passo a passo como reprodução da técnica publicada, não como resultado local confirmado.

Uma referência japonesa de SSF2X lista os níveis de Turn Punch por contagens internas do jogo: nível 1 em torno de 0,5–3 contagens; nível final a partir de 60. Não confunda essas contagens com frames medidos pelo cronômetro real. Use primeiro o áudio/nível visual do jogo para reconhecer quando soltar, sem tentar memorizar o número como frames. [3]

## Aplicação ao seu safe jump

Para sua rota de jump-in seguida de Ground Straight, a referência japonesa sugere **J.HP → cr.MP → DGS/DGU**, atrasando um pouco o cancel para dar à carga mais tempo. Você vinha usando jump MP; a rota publicada especifica jump HP, então essa é a primeira variação que eu compararia. O ponto é sobrepor o tempo de carga ao pulo e ao cr.MP, e não esperar parado depois de aterrissar. [1]

A execução final pode mudar diretamente de trás/baixo-trás para baixo-frente + soco. A análise de sistema de T. Akiba explica que a liberação de carga não exige passar pelo neutro. Isso remove uma pausa desnecessária, mas não diminui o limiar de carga que medimos na ROM. [4]

## Conclusão dos testes

A técnica que recomendo priorizar é **DGU fraco → Crazy Buffalo**: documentada em fonte japonesa e reproduzida no dump contra dummy próximo e em uma configuração de canto. Para seu jogo de aproximação, pratique primeiro em espaço aberto até o comando sair com consistência; depois use o canto para estudar alcance e possibilidade de manter os cinco hits. O teste não demonstrou que o canto seja necessário.

As rotas de DGS seguido de Headbutt, o Turn-to-Dash-to-Turn e as variações internas de botões do super são boas opções avançadas, mas ainda não foram confirmadas por ensaio específico no dump. Nenhuma delas, até agora, é evidência de aceleração real do contador de carga.

## Referências

[1]: http://sf2.gamedb.info/wiki/?%A5%D0%A5%A4%A5%BD%A5%F3 "Street Fighter II Wiki em japonês, ficha de Bison"
[2]: https://games.t-akiba.net/sf2/m_bison.html "T. Akiba, guia japonês de Bison"
[3]: https://pskakuge.com/game/capcom/ssf2x/m_bison_ssf2x/ "PS4 de Kakukge, guia japonês de M. Bison em SSF2X"
[4]: https://games.t-akiba.net/sf2/theo_sys.html "T. Akiba, análise japonesa do sistema de Street Fighter II"
