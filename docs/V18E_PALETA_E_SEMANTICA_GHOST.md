> **V18e (ghost grava o P1; cor estranha era artefato da sonda) - ver bloco no fim do arquivo.**
# V18e - dois pontos levantados pelo usuário em 23/11 23:03

## 1) REGRESSÃO VISUAL REAL (cores dos lutadores)
Evidência (recortes 3x, mesmos frames de teste):
- V17C_MENU_PROVA.png (antes do ghost): Ryu e Ken com paletas normais
  (Ken de gi branco/cabelo loiro, Ryu de gi escuro) - ver /tmp/L_ref_v17.png.
- V18 ghost rec/gravando/tocando/travado.png: os DOIS lutadores aparecem
  carecas, pele pálida com manchas amarelas, corpo com gráficos de
  figurante da plateia - ver /tmp/L_tocando.png (crop x0..240, y60..200).
Conclusao: a aparéncia "esquisita" NAO e intencional; nenhum codigo meu pede
transparencia/sombra. Suspeita imediata: o caminho do banner (patch 14 do
builder) faz `bne.w .gh_v18_skip_labels`, pulando o laco das 53 etiquetas.
Esse laco avanca o cursor de registros de overlay (%a1/%a2) que o restante do
HUD (e possivelmente o pool compartilhado com objetos do jogo) usa para
escrever. Pular o laco sem consumir os mesmos slots deixa o cursor em lugar
errado e as escritas seguintes caem em registros de sprite -> personagem
desenhado com indice de graphic/paleta de outro objeto.
Proximos passos: ler training_hud / draw_boxer_hud_fast_v7 no shadow v9 e
verificar o que o laco incrementa (%a1 em particular), entao fazer o banner
consumir os mesmos slots (ou desenhar banner + etiquetas sem estourar os 81
registros, ou ainda desenhar o banner APOS as etiquetas sem pular nada).
Criterio de aceite: screenshot do rec/tocando/cross com Ryu e Ken normais
comparado com /tmp/L_ref_v17.png + HUD do boxer ainda legivel + aviso
GRAVANDO/TOCANDO visivel.

## 2) O QUE E "GHOST" PARA O USUARIO (correcao de semantica)
Usuario: "eu como P1 tomo controle do P2 por um momento e realizo os golpes
que eu quero que esse personagem repita". OU SEJA: durante a GRAVACAO, o
manche do P1 tem que controlar o DUMMY (P2), e o P1 (Ryu/Boxer) fica parado;
depois, ao tocar, o dummy repete e o P1 volta a ser controlado normalmente.
Implementacao atual (V18..V18d) grava os espelhos do P2 (0xFF808B/0xFF808A),
ou seja, exige mexer o manche do P2 - NAO e o fluxo pedido.

Mapa necessario para gravar do P1 (medido, mesma rotina da ROM3 0x1B60..0x1C60):
- IN0 (0x804000): byte baixo = P1 (dir 0x01/0x02/0x04/0x08, LP/MP/HP
  0x10/0x20/0x40), byte alto = P2. Em 0x1C18 o byte alto vira 0xFF808B (P2) e
  o byte baixo vira 0xFF8087 (P1).
- IN1 (0x804010): bits 0..2 = LK/MK/HK do P1 (viram 0xFF8086 em 0x1C34);
  bits 4/5 = LK/MK do P2; HK do P2 vem de IN2 bit14 (0x1BB4 -> %d3 em 0x1BE6).
- Espelhos, apertado=1: P1 0xFF8087 (dir+socos) e 0xFF8086 (chutes);
  P2 0xFF808B e 0xFF808A.
Conversao para o buffer do ghost (que e em coordenada RELATIVA do boneco):
- byte0 = espelho de P1 com frente/costas trocados (XOR 0x03 dos bits 0/1),
  porque P1 e P2 estao de frente um para o outro: o que e 'frente' para P1 e
  'costas' para P2. Socos (bits 4..6) passam igual.
- byte1 = espelho de chutes do P1 (bits 0=LK, 1=MK, 2=HK), mesma codificacao
  que o playback ja espera (IN1 bits4/5 + IN2 bit14).
- durante GH_STATE==1 (gravando) os gates precisam ZERAR a parte do P1 nas
  portas (IN0 byte baixo, IN1 bits0..2) para o lutador controlado nao mexer;
  hoje gate_in0 so toca o byte alto e gate_in1 so toca bits4/5.
Gatilho continua sendo fichas (2 toques gravam, 1 toca, 1 para) e LOOP no menu.

## Estado dos chips neste ponto (V18d, sem V18e)
ROM10 B6569D7F / ROM3 D4D2D780 / ROM4 36C74664 - payload 16369 B.
QA: menu 10/10, ghost rec/loop/cross PASS, thrf ok/ff/fa trav=0, blk2 ok,
def A=1 B=1 C=0 D=0, bateria 6 cenarios com dados.
(ou seja: funcionalmente o ghost tocava certo, mas com o bug de paleta e com
a origem errada da gravacao.)

## RESOLVIDO (PROBLEMA 1) - causa confirmada por bisect
Sonda `reversal_impl/mame_v18_pal.lua` + `run_v18_pal.sh` roda o ghost e, em
tres fases, desliga por poke cada suspeito no payload (0x380000+):
  A como esta (banner + salto das etiquetas)   -> pal_a_as_is.png
  B `bne.w .gh_v18_skip_labels` virou 2 nop    -> pal_b_noskip.png
  C primeira instrucao de gh_v18_banner_v18 virou rts -> pal_c_nobanner.png
As TRES saem com a figura estranha (montagem_pal.png). Refazendo sem escrever
0xFF87DF/0xFF8BDF = 0x0A: as mesmas tres fases saem com os lutadores normais
(montagem_pal2.png: linha 1 banner+pulo OK, linha 2 sem banner OK, linha 3 a
antiga com poke, estranha). Conclusao:

  * NAO ha regressao de paleta/objeto na ROM: o banner e o salto das 53
    etiquetas estao inocentes.
  * A "cor estranha" e artefato da SONDA: ela escreve o byte de id do
    personagem depois que a luta ja carregou Ryu/Ken. O jogo entao desenha os
    frames do personagem carregado com a tabela de graficos/paleta do id novo
    (Boxer) = hibrido careca com manchas amarelas. A sonda V17 (cujo print
    V17C_MENU_PROVA.png esta correto) nunca fez esse poke.

Correcao da sonda: o poke de id passou a acontecer no frame do "2 Players
Start" (antes da inicializacao da luta) e as provas visuais do ghost agora
vem com o texto `origem=P1`. Para impressao honesta, nunca escrever id depois
de 0xFF8008 = 0x0A.

## RESOLVIDO (PROBLEMA 2) - V18e grava a partir do P1
Cinco edições em tools/ghost_v18.inc (payload; ROM3/ROM4 so recompilam por
deslocamento):
1. `.equ GH_PORT_IN0, 0x00804000`.
2. Bloco GRAVANDO de gh_v18_gate_in2_step_v18: amostra as PORTAS CRUZ
   (0x804000 / 0x804010) com `not.w`, máscara 0x7F / 0x07, passa por
   gh_v18_mirror_dir_v18 (GH_FACE do boneco) e aplica `eori.b #0x03` (P1 e o
   boneco se encaram). Nao usa mais os espelhos 0xFF808B/0xFF808A, porque com
   o congelamento eles sairiam zerados do poller.
3. Fim da gravacao cai em .gh_g2_reallive: GH_POS = GH_LEN-1 e salta para
   .gh_g2_load, entao o comando gravado neste frame e injetado no P2 na hora
   (o boneco obedece enquanto voce joga, sem esperar a tocada).
4. gh_v18_gate_in0_v18 e gh_v18_gate_in1_v18 ganharam ramo GH_STATE=1:
   `andi.w #0x00ff / ori.w #0x00ff / or.w GH_SET0` (P2 recebe, P1 solto) e
   `andi.w #0xffcf / ori.w #0x0007 / or.w GH_SET1`.
5. gh_v18_gate_in2b_v18 e o stub vivo gh_v18_gate_in2_live_v18 passaram de
   `cmpi.b #2 / bne` para `tst.b / beq`, ou seja, injetam gravando e tocando.

Medicao direta (reversal_impl/mame_v18_src.lua, padrao conhecido no manche do
P1; linha = rel, estado, porta crua IN0/IN1, espelho P1, espelho P2, gravado):
  rel 185  direita  raw=FFFE/FFFF  m1=00/00  m2=03/00  rec=01/00
  rel 265  baixo    raw=FFFB/FFFF  m1=00/00  m2=07/00  rec=07/00
  rel 365  medio    raw=FFDF/FFFF  m1=00/00  m2=23/00  rec=23/00
  rel 445  LK       raw=FFFF/FFFE  m1=00/00  m2=03/01  rec=03/01
  rel 525  HK       raw=FFFF/FFFB  m1=00/00  m2=03/04  rec=03/04
  idle              m2=03/00       rec=03/00
Leituras: m1 (0xFF8087/0xFF8086) fica 00/00 em TODOS os frames da gravacao =
o P1 esta congelado de verdade; x1 do P1 para em 481 px e nao anda mais; x2 do
boneco anda (640 -> 784 -> 739 -> 784) e executa os socos/chutes. A formula da
sonda bate com o ROM em todos os casos (porta crua ativa-baixo -> not ->
mascara -> espelho por GH_FACE -> XOR 0x03).

Armadilha nova desta rodada: `read_direct_u16` em porta de input devolve
0x0000 (bypassa o handler do readport). Para ler IN0/IN1/IN2 do emulador use
`read_u16`, que devolve o valor real (FFFF = tudo solto).
