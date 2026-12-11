V49a - ROM10 com CAUDA EM DELTA (mesmo visual da V47, HUD um quadro mais barato)
=================================================================================

O QUE MUDA EM RELAÇÃO À V47
---------------------------
Mudou SÓ o código da ROM10 (ssf2xjdi_training.10). As quatro EPROMs de gráfico
(sfx.21m / sfx.23m / sfx.25m / sfx.27m), a ROM3 (sfxjd.03c) e a ROM4 (sfxjd.04a)
sao EXATAMENTE as mesmas da V47 - nao precisa regravar nada alem da 10.

A cauda do HUD parou de varrer a fila de objetos inteira todo quadro. Antes,
depois de desenhar o painel, o codigo zerava de ~34 registros ate o fim dos dois
bancos (~145 registros x 2 longs x 2 bancos ~ 1160 longs, ~5 mil ciclos de 68000)
para apagar todo dia a mesma coisa. Agora ele lembra onde a fila parou
(GH_V49_TAILPC) e limpa apenas [cursor, fim do quadro anterior]. Quando outro
sistema mexe na fila (menu de treino), o rastro e invalidado e o quadro seguinte
varre tudo, igual a V47.

MEDICAO (mesma metodologia de sempre: mesmo estagio, Boxer nos dois lados, P1
parado, duracao do pulo em quadros emulados, MAME 0.264, -nothrottle -video none;
41 = piso sem nada ligado):

  cenario              V47    V49a
  nada ligado          41     41
  so HUD               45     44
  so HITBOX            47     45
  HUD + HITBOX         55     55

VALIDACAO (bateria completa na V49a, reversal_impl/qa/v37/*49a*):
  - flicker do painel (140 quadros, faixa do HUD): 0 ruins  -> igual V47
  - flicker das 3 guias do menu de treino (60 quadros cada): identico a V47
  - sem escurecimento (2400 quadros, sombra de paleta intacta)
  - stress 4000 quadros: maxstuck=0, sem reset
  - repro (HUD desligado com HITBOX ligada): VIVO, sem travar
  - combate com P2 atacando + menu abrindo: VIVO
  - ghost: gravando / tocando / regravando - GHOST VIVO, banner visto
  - precisao das caixas: 45 fotos, PLOW 80/88 como na V47
  - ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas (o hook em 0x782A0 -> jmp 0x382794
    continua no lugar; o build confere isso por assert)

COMO INSTALAR (Windows, kit que voce ja tem)
--------------------------------------------
1. chips\ssf2xjdi_training.10  -> substitua pelo ssf2xjdi_training.10 desta pasta
   (CRC32 881EF4A0, 524288 bytes). E o unico arquivo que muda.
2. Se for rodar pelo MAME do kit com o zip: roms\ssf2xjr1d.zip -> use o
   ssf2xjr1d.zip desta pasta (ja vem com a ROM10 nova e o resto igual).
3. NAO e preciso mexer em: sfxjd.03c (ROM3), sfxjd.04a (ROM4), sfx.21m/23m/25m/
   27m - seguem as da V47. Se a sua placa ja esta com as EPROMs da V47 gravadas,
   regrave apenas a da posicao 10.

Para gravar na placa, a imagem direta da EPROM e o arquivo ssf2xjdi_training.10
desta pasta (binario puro, 512 KB, same layout das versoes anteriores).

COMO TESTAR NA PLACA (2 minutos)
--------------------------------
a) Abre luta, HUD do Boxer aparece completo (cargas 2/4/6/8/10/12) e nao pisca.
b) Segura START: menu abre e fecha sem deixar sombra nem rastro do painel.
c) Dois toques rapidos em COIN: aparece GRAVANDO; mova o P2; um toque: TOCANDO.
d) MISC > HITBOX ligada com HUD ligada: caixas com as 6 cores, sem engasgo.
e) Dano no P2 ate stun: as duas barras continuam enchendo/caindo normalmente.

OBSERVACAO HONESTA SOBRE O MEU AMBIENTE DE TESTE
------------------------------------------------
No sandbox eu nao consigo dar boot nesse set Avalaunch lendo os arquivos de ROM
(testei sem poke: tela preta, inclusive com o conjunto da V47). Todas as midias
acima saem do seguinte roteiro: o chip e carregado em 0x380000 (a janela da ROM10
no espaco do 68000) por sondas Lua e entao medido. Isso prova o CONTEUDO do
payload, que e o que muda aqui; a embalagem (zip/EPROM) e a mesma da V47, que ja
rodou na sua placa e no seu Windows.
