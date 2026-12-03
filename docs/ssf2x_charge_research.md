# Pesquisa externa: carga do Boxer em Super Turbo

## Fontes e achados verificados

- **SuperCombo Wiki — Balrog:** https://wiki.supercombo.gg/w/Super_Street_Fighter_2_Turbo/Balrog (consulta e extração em 2026-11-18; a primeira leitura retornou o trecho relevante, uma repetição foi bloqueada). A página documenta “Headbutt charge while mashing Standing Jab”: depois de um Standing Jab, o cancel em cadeia de Crouching Short para Crouching Jab pode produzir outro Standing Jab mesmo com o direcional em baixo; repetindo o timing de chain, Boxer continua dando jabs em pé enquanto mantém down-charge. A página chama isso de bug de programação e diz que permite carregar Headbutt e outros especiais enquanto mantém pressão. Isso corresponde ao bug descrito pelo usuário; a vantagem descrita é guardar carga e atacar em pé, não reduzir o tempo do contador.

- **T. Akiba / tradução NKI — SF2 Data:** https://zachd.com/nki/ST/data.html. A página afirma que os tempos foram testados em *Street Fighter Collection* de PlayStation, Turbo 1. Para ST, lista tempos mínimos com chance de sucesso: 56 frames para Boxer charge B, D/F + kick rush; 60 para shoulder charge; 63 para B, F + punch rush, low rush e super. Explica que o sucesso pode variar em ±1 frame: mais um quadro que o limiar listado é quase sempre suficiente, mas um quadro a menos pode funcionar às vezes. Estes dados não são uma especificação de uma placa CPS2 japonesa em particular.

- **YouTube — “Street Fighter II(Video Tutorial): How to have Down Back Charge while Stand Jabbing”:** https://www.youtube.com/watch?v=BeWEMu5E52o. A transcrição extraída descreve a sequência: standing jab, crouching light kick com down-back e depois repetir jab; o bug faz Boxer voltar a standing jab enquanto continua segurando down-back, para manter carga e pressão. O vídeo explica que o uso é principalmente defensivo/pressão contra Honda e T. Hawk, não carga acelerada.

- **EventHubs — Balrog guide, HD Remix:** https://www.eventhubs.com/guides/2008/oct/27/balrog-boxer-character-guide-super-street-fighter-2-turbo-hd-remix/. O texto descreve preservar carga entre especiais: low dash punches terminam em down-forward e mantêm down-charge para Headbutt; Headbutt com up-back pode manter back-charge. Também menciona buffers de Super. É HD Remix, então serve como pista de charge management, não como prova de equivalência exata com o dump CPS2.

- **GameFAQs — Balrog Guide (arcade SSF2T):** https://gamefaqs.gamespot.com/arcade/583631-super-street-fighter-ii-turbo/faqs/59131. O autor descreve cargas como aproximadamente dois segundos, comenta que Standing Fierce dá tempo para carregar Dash Punch/TAP e registra caminhos de carga para os especiais. É guia estratégico, não medição quadro-a-quadro.

- **Hit Box — ST charge motions:** https://www.hitboxarcade.com/blogs/hit-box/st-charge-motions-on-hit-box. Mostra execução por down-back e movimentos direcionais finais sem soltar componentes da carga. Ajuda a explicar input/conservação, mas não afirma que a duração interna diminua.

## Síntese cautelosa

As fontes sustentam dois tipos de vantagem distintos: (1) **manter/transportar charge** enquanto se ataca ou executa outro especial; e (2) **menor intervalo percebido** entre golpes por buffers/cancels. Não foi encontrada fonte confiável afirmando que o standing-jab glitch faça o timer interno de Balrog avançar mais rápido. A medição direta no dump permanece necessária, especialmente porque T. Akiba testou a versão de PlayStation Collection e o dump CPS2 pode ter diferenças de revisão/regionais.

## Validação automatizada no dump CPS2 recebido

O dump foi executado no MAME a partir da ROM do usuário. Medindo valores de RAM e testando o próprio comando contra o segundo personagem, uma carga simples em down-back deu os estados funcionais observados: **Ground Upper = 48 frames; Buffalo Headbutt = 52; Ground Straight = 56**. Os campos do script Lua do Pof são bytes brutos, não contadores de frames; portanto o teste usou o deslocamento e o acerto do golpe, além do byte, como verificação.

Reproduzi a sequência de standing jab → down-back + crouching LK → chain de LPs enquanto mantinha down-back. No dump, os mesmos limiares continuaram: Headbutt em 52 e Ground Straight em 56. **Não houve aceleração do timer**; o bug só permite ficar em pé e continuar pressionando enquanto a carga acumula.

Em varredura independente do Ground Straight, entradas após 48, 50, 52, 54 e 55 frames não iniciaram dash nem causaram dano no alvo. Após 56 frames, o dash iniciou e acertou. É evidência experimental do limiar neste dump/revisão sob a configuração testada; não prova que toda cópia ou versão de SSF2X seja idêntica, nem exclui variação de um frame sob outras condições. Isso difere dos 63 frames publicados para low rush na página de T. Akiba, cuja medição foi na versão de PlayStation *Street Fighter Collection*, Turbo 1; a diferença de plataforma/revisão deve ser tratada como real até teste direto em outra ROM, e não “corrigida” por suposição.
