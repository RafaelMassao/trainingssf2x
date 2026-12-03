# V30 - BARRA DE STUN ESTILO POF (rampa de cor) - descobertas da rodada

Data: 27/11/2026. Pedido do usuario (verbatim, resumido): "funcionou [V29 sem flicker].
Agora vamos falar da barra de stun que voce criou: eu gostaria que ela ficasse desse
jeito ou proximo a isso (primeiro anexo). Pense que e uma barra que comeca verde e depois
fica amarelo, laranja e quando ta prestes a estourar, faltando pouco para chegar no
limite (34), ela fica vermelha e zera, igual acontece no script lua do POF real."
Anexos: print do jogo com as duas barras amarelas atuais (upload/pasted_file_XM98GM_image.png,
965x699), 4 prints da tela de teste de objetos da CPS-2 apontando familias de tiles, e o
video upload/exemplopoforiginal.mp4 (1200x900, 60 fps, 21,24 s, 639 quadros) com o POF real.

## 1) VERDADE DO POF - arquivo local pof-ssf2xj/lua/pof-ssf2x-training2020.lua

Ordem de cor no FightCade: 0xRRGGBBAA (linha 1338 usa 0x0000FF = azul, 0xFF0000 = vermelho).

funcao `diz_col(val,type)` (linhas 501-545) - RAMPA DE 6 CORES:
  type==0 (medidor de stun, valor 0..~34):            cor:
    val <= 5.66                                        0x00FF5D = rgb(0,255,93)   VERDE
    5.66 < val <= 11.22                                0x54FF00 = rgb(84,255,0)   VERDE-LIMA
    11.22 < val <= 16.88                               0xAEFF00 = rgb(174,255,0)  LIMA-AMARELO
    16.88 < val <= 22.44                               0xFAFF00 = rgb(250,255,0)  AMARELO
    22.4  < val <= 28.04                               0xFF5400 = rgb(255,84,0)   LARANJA
    val > 28.04                                        0xFF0026 = rgb(255,0,38)   VERMELHO
  (ou seja, 6 baldes iguais de 34/6 = 5,667 unidades; alpha A0 = 160 em todos)
  type==1 (contador/link, word 16 bits): MESMAS 6 cores com baldes em
    10922,5 / 21845 / 32767,5 / 43690 / 54612,5 (sextos de 65535).

`draw_dizzy()` (linhas 547-615):
  leituras: p1_s = byte 0xFF84AD, p1_c = word 0xFF84AB, p1_d = word 0xFF84AE, p1_f = word 0xFF863E
            p2_s = byte 0xFF88AD, p2_c = word 0xFF88AB, p2_d = word 0xFF88AE, p2_f = byte 0xFF8A3E
  BARRA 1 (medidor, só desenha se > 0): gui.box(35,45, 35+3.38*p_s, 49, diz_col(p_s,0), 0x000000FF)
     -> P1 em x 35.., P2 em x 233..;  ALTURA 4 px; ESCALA 3,38 px por unidade (34 -> 115 px)
  BARRA 2 (link/contador, só desenha se > 0): gui.box(35,49, 35+0.001754*p_c, 53, diz_col(p_c,1), ...)
     -> colada embaixo da primeira, 4 px, escala 0,001754 px por unidade de word
     -> na pratica o p_c do jogo vai de ~0x2D..0x4B (45..75) caindo ~1/quadro, e a largura
        medida antes por nos: janela max 105 (nossa sombra) - escala nossa = 128 quadros
  BARRA VERTICAL (duracao do dizzy, so se p_f > 0): fundo 0x00000040 em (3,100)-(11,190)
     e cheio VERMELHO puro 0xFF0000B0 de baixo para cima: gui.box(3,190, 11, 190-0,428*p_d, ...)
     -> P1 na borda esquerda, P2 em x 370..378; 0,428 px por unidade; numero embaixo
  Contorno de todas as barras horizontais: 0x000000FF = preto opaco.

FONTE no video (qa/v30/full-03.png, 1200x900): barras horizontais coladas abaixo do nome
de cada lutador (na tela de 384x224 ficam em y ~18..21 = screen y 45..53 no espaco do
FightCade, que e 384x224 tambem); a barra do P2 esta a direita; a vertical fica na borda
direita, com o numero (ex.: 71) embaixo. Tambem aparecem "0/34" ao lado de cada barra.

## 2) TILES DA CPS-2 MEDIDOS (v6_gfx_analysis/cps2_tiles.npy, 16x16, pen 15 = transparente)

SOLIDOS DE PEN UNICA (familia apontada pelo usuario como "possibilidade 4 - bolinhas"):
  0xF08A pen2   0xF08B pen3   0xF08C pen4   0xF08D pen5   0xF08E pen6   0xF08F pen7
  0xF09A pen8   0xF09B pen9   0xF09C pen2   0xF09D pen3   0xF09E pen4   0xF09F pen5
  0xF0AA pen6   0xF0AB pen7   0xF0AC pen8   0xF0AD pen9   0xF0AE pen14  0xF0AF pen1(,14)
  -> CORRECAO MEDIDA NA SONDAGEM DESTA RODADA: nao e 16x16 cheio.  Cada um desses
     tiles e um quadradinho de 8x6 px (bbox x4..11, y5..10, fill 0,14) com UMA
     caneta so - por isso no teste de objetos eles aparecem como BOLINHAS.  Com o
     passo de 8 px que a barra ja usa, os quadradinhos ficam encostados e viram uma
     faixa continua de 6 px de altura.  Na tela de teste do jogo elas aparecem coloridas
     porque a paleta do teste pinta pen2..pen9 com verde/vermelho/amarelo/azul etc.
     Para nos: escolhemos a LINHA de paleta, entao pen2..pen9 = as cores que nos quisermos.
     (Se 6 px ficar feio, a alternativa e o solido 0xE7A4 com canetas 8..13 iguais
     na nossa linha = barra de 16 px; ou a familia 0xF96x/0xF97x/0xF9Ax.)
FAMILIA "possibilidade 1" (linhas F960/F970/F9A0, colunas 8..F): solidos com 1-2 canetas
  e alguns com 15 ou 14 px de largura (0xF97B, 0xF97C, 0xF97F, 0xF9A9, 0xF9AE) - util para
  ponta/fechamento de barra. Ex.: 0xF978 pen6, 0xF97A pen1, 0xF9AA pen1, 0xF9AC pen3.
"possibilidade 2" (linha 81F0 = barra de vida): 0x81F0..0x81FE usam pens 1..6 (+15) - e a
  barra listrada vermelho/amarelo que aparece no teste; 0x81FF = pens 1,2.
  0x81DE pens 1,2,5,6 | 0x81DF pens 7,10,11 | 0x81EE pens 1,2,3,4 | 0x81EF pens 7.
"possibilidade 3" (linhas EEC0/EED0): 0xEECC..0xEECF e 0xEED2..0xEED7 solidos com pens
  1,5,6 (a barra amarela/oliva segmentada do teste); 0xEED0/0xEED1 tem 0,95/0,72 de solido
  (borda + separador).
ATUAL: 0xE7A4 (recheio da barra de vida, usado hoje nas barras de stun) = solid 16x16 com
  pens 8..13 -> e por isso que ela parece a barra de HP (tem degradne proprio dentro).
  0xE7EF = pens 12,15 (extremidade). 0xF270 = quadriculado (mural 2x2, nunca nx>2/ny>2).

## 3) COMO AS BARRAS SAO DESENHADAS HOJE (tools/v21_hud_stun.inc)

Constantes (linhas ~90-105): V21_TILE=0xe7a4, V21_TILE_OFF=0xf270 (trilha vazia = dither),
  V21_X=0x0148, V21_Y_M / V21_Y_L (linhas das duas barras), V21_Y_T=0x0058 (numeros),
  V21_TXT_M=0x014e, V21_TXT_WIN=0x017e, V21_SEG=12, V21_ATTR_M=0x0000, V21_ATTR_L=0x0007,
  V21_P2_METER / V21_P2_LINK (campos do jogo), GH20_P2M / GH20_P2L (sombras), limite lido
  da tabela do proprio jogo (.gh_v21_limit, V21_LIMITAB + passo V21_P2_STEP, teto 34).
gh_v21_bars_v21 (linha 196): movem d0-d7/a0/a2/a4-a6; guarda %a4 em -( %sp) (PEEK, nao
  POP - corrigido na V21 porque dois pops para um push travava a placa); exige
  0xFF8008==0x000a (luta); chama .gh_v21_bar duas vezes (medidor com %d6=V21_ATTR_M e
  janela com %d5=V21_POOL_FULL limite e %d6=V21_ATTR_L) e depois os numeros.
.gh_v21_bar (linha 270): ENTRADA %d4=valor, %d5=limite(>0), %d6=paleta do cheio, %d7=x da
  primeira pastilha, %d1=y; SEGMENTOS = 12 pastilhas de 16x8 com passo de 8 px
  (comentario da linha 266); valor>=limite -> cheia; valor==0 -> zerada; senao
  seg = valor*12/limite (mulu/divu); %d4 = i do laco. Trilha vazia = V21_TILE_OFF (0xF270).
LIcao da V29 (nao regredir): QUALQUER rotina que avance %a1 tem de manter a base do banco
  B igual a 0x1368 + (bytes escritos antes das etiquetas). As barras usam %a1/%a1+0x8000
  direto por registro, entao estam seguras.

## 4) PLANO V30 (decisoes ja tomadas nesta rodada)

- Rampa identica ao POF: 6 baldes (verde, verde-lima, lima-amarelo, amarelo, laranja,
  vermelho) com cortes em limite/6 -> no nosso limite dinamico (34 por default) = 5,667.
- Cor por VALOR (barra inteira muda de cor com o level), como no POF - nao rampa fixa
  por posicao.
- Mecanica escolhida: tile SOLIDO de pen unica (0xF09C pen2, 0xF09D pen3, 0xF09E pen4,
  0xF09F pen5, 0xF08D pen5?, ...) -> melhor: usar UMA familia de solidos cujas canetas
  sejam pen2..pen7 (6 cores) assim cada balde tem um tile com caneta diferente, e todos
  compartilham UMA linha de paleta nossa (0xF08A/8B/8C/8D/8E/8F = pens 2,3,4,5,6,7 ✓✓✓
  EXATAMENTE 6 cores em 6 tiles consecutivos ✓).
- Pinta-se a linha de paleta no boot/init com os 6 RGB do POF (ja existe mecanismo no
  ghost: GH_PAL_BASE + GH_PAL_BLK*32 + deslocos; verificar qual linha e nossa e se
  podemos fixar outra linha para as 6 cores + trilha escura + borda).
- Trilha vazia: manter 0xF270 (quadriculado, igual ao resto do painel) ou solido escuro.
- Manter 12 pastilhas de 16x8 passo 8 px (nao mexer na geometria nem no orçamento).
- Numeros "medidor/limite" e janela continuam como estao.
- Se a rampa por valor ficar pobre visualmente, opcao B: degradne por posicao (cada
  pastilha cheia usa o balde correspondente a sua posicao no limite), que e o que
  usuario descreveu como "comeca verde e depois amarelo/laranja/vermelho".

## 5) RESULTADOS DAS SONDAS 95/96/97 (fatos novos, custaram 6 execucoes)

A) **objeto(cor=c) usa a LINHA c da paleta** e **nada reescreve a paleta depois
   da nossa passada no HUD**.  A sonda 95 pintou a caneta 2 das linhas 0..63 com
   um codigo do indice da linha e leu 0x900004+i*32 no fim do quadro: as 64
   linhas seguraram o valor EXATO.  A conclusao da V23/V24 ("linhas reescritas
   depois da nossa passada") estava errada porque la foram pintadas 0x080 e
   0x1A0, que sao linhas de CEU/BG, nao de objeto.  Palavra de cor CPS: 0x0BGR
   (nibbles 0..15 -> 0..255 por x17), caneta 15 = transparente.
   => linhas 0x12..0x1F sao nossas para pintar em todo quadro.

B) **Escrever registro de objeto em endereco FIXO NAO funciona: quem manda e o
   cursor %a1.**  Sonda 95, em tres tentativas: 0x701720 fixo (zerado),
   0x701830 fixo (zerado), e escrevendo pelo %a1 que o `clear_overlay_tail`
   devolvia em OBJ_END (0x701900, fora da lista -> nada no video).  O banner
   so funciona porque ele reposiciona %a1 no GH_BN_BLOCK antes de escrever.

C) Implementacao V30 feita (tools/v21_hud_stun.inc): V30_TILE0=0xf08a,
   V30_RAMPC=6, V30_PAL_M=0x0016, V30_PAL_L=0x0017, V21_ATTR_M/L apontando para
   as linhas nossas; gh_v30_pal regrava as linhas (e, nesta rodada-software,
   tambem pinta 0x12/0x13/0x14/0x15/0x1E/0x1F com cores exclusivas para medir
   colateral); .gh_v21_bar calcula balde = valor*6/limite (preso em 5), soma em
   V30_TILE0 e leva o tile no ALTO de %d6 (todos %d0..%d7 ja tem funcao no
   laco), lendo com `move.l %d6,%d2 / swap %d2`.  68000 NAO aceita
   `lsl.l #16,%d3` -> usar dois `lsl.l #8`.  Payload 18350 B, hook 0x382794,
   ROM3 CBD630E9 inalterada, ROM4 F7CD4133 original, ROM10 37BC13CD.

D) VALIDACAO INCOMPLETA: as fotos das sondas 96 e 97 sairam SEM lutadores e SEM
   HUD no video (panoramica de inicio de round ou attract), embora a leitura da
   RAM de objetos desse 22/22 pastilhas e estado 0x000A.  Na sonda 97 os
   ponteiros pararam em p1x=0200 / p2x=0280 e nao se moveram por 1440 quadros.
   Passo decisivo: rodar a SONDAS 93 (que na V29 mostrou HUD no video) contra o
   romset V30 atual, para separar "build V30 quebrou o HUD" de "cronometria da
   sonda nova errada".  Se a 93 falhar, o bug e do build (olhar %a1/%d6 e o
   tamanho novo do payload); se a 93 passar, e so refazer a sonda 97 com a
   cronometria da 93.

## 6) DIAGNOSTICO FINAL DESTA RODADA (medido, nao suposicao)
- Build V30 original "congelava" no pan de inicio de round: a culpa era o BLOCO
  TEMPORARIO de sondagem que gravava as linhas 0x12..0x15 e 0x1E/0x1F da paleta a
  cada quadro. Removido o bloco (mesmo codigo, mesmas bolinhas), a luta voltou a
  rodar viva (p1x/p2x andam, hp2=3000, medidor sobe com soco) => NAO mexer em
  linhas de paleta que o jogo usa como dados/scratch.
- O JOGO REGRAVA TODA A PALETA DE OBJETO (linhas 0x00..0x1F) depois do nosso hook,
  a partir da tabela dele. Prova: build com "impressao digital" de 16 cores na
  linha 0x16 (verde/azul/magenta/amarelo puros) NAO apareceu em lugar nenhum,
  enquanto o MESMO tile com atributo 0x00/0x07 apareceu com as cores do jogo
  (#00aa00 = word F0A0 = exatamente linha 00 caneta 4). Dump de 0x900000 em
  t=150 e t=300: as 32 linhas ficaram IDENTICAS (paleta estavel dentro do round).
- Consequencia: nao da para ter cor propria. A rampa tem de ser montada LENDO a
  paleta do proprio jogo e escolhendo, para cada balde, a melhor
  (linha, caneta) ja existente. Como o tile de bolinha so usa UMA caneta, o par
  (tile, atributo) por balde e suficiente: tile = 0xF08A + (caneta-2), canetas
  validas 2..7 (familias 0xF08A..0xF08F, medidas: quadrado de 8x6 px).
- Confirmado em RAM (scan de objetos): as pastilhas cheias saem com o tile do
  balde e o atributo certo, ex. 4x "F08C/0016" + 8x "F270/0009" na y=0x40 (medidor)
  e y=0x4C (cronometro), x de 0xE148 em passo de 8. Ou seja: o calculo do balde e
  a emissao estao CERTOS; so a cor que nao chegava.
- Cores disponiveis medidas nesta cena (Pal Dhalsim/Fight): verde #00aa00 (linha00
  pen4), lima #aadd11 (linha0B pen4), lima-escura #88bb00 (0B pen5), amarelo-claro
  #ffff88 (06 pen4), âmbar #ffaa44 (0C pen9), laranja #ff4400 (linha15 pen7,
  distancia 16 do alvo do POF!), vermelho #bb0000 (06 pen14) e #aa0000 (00 pen5).
- Plano V30 final: `gh_v30_scan` roda 1x por round (dirty no entrar em luta e
  reciclagem a cada 120 quadros), varre linha 0..31 x caneta 2..7, escolhe o par
  mais perto de cada alvo (sem preto, sem cinza, sem repetir), grava 6 pares
  (tile,attr) em uma cache em 0xFF30xx. `.gh_v21_bar` so le a cache. Zero escrita
  de paleta, zero mudanca na ROM3 (hook segue 0x382794, ROM3 CBD630E9, ROM4
  F7CD4133 originais).

## 7) DUAS VERDADES NOVAS (medidas nesta rodada, depois do scan)
- O scan adaptativo LIA A PALETA ERRADA: no comeco do VBlank (gh_v20_decay) o jogo
  ainda nao gravou a paleta que fecha o quadro. A sonda 100 (pc2.log) dumpou os 6
  pares escolhidos pelo ROM e a paleta no frame_done: o ROM escolheu linha 0x19
  caneta 4 (d 20 pelo nosso metro) quando a melhor da paleta FINAL era linha 0x00
  caneta 4 (d 10). A aritmetica do scan esta certa (desmontagem conferida byte a
  byte com capstone - adda.l/movea.l/movew estao validos no 68000); o que estava
  errado era o MOMENTO da leitura. Para consertar seria preciso um segundo hook
  depois da gravacao de paleta do jogo -> fora do escopo. As barras ficaram com
  TABELA ESTATICA (mesmos pares, agora lidos da paleta final medida).
- CANETA NO ATLAS != CANETA DA PLACA: o atlas (cps2_tiles.npy) rotula as bolinhas
  0xF08A..0xF08F como canetas 2..7, mas a paleta e indexada com +1. Prova 1 (A/B da
  rodada anterior): tile 0xF08B com atributo linha 0x00 renderizou #00AA00, que e a
  POSICAO 4 da linha 0 (rotulada 3 no atlas). Prova 2 (agora): tabela pedindo
  "caneta 5, linha 00" (#AA0000 no dump) renderizou #0000AA, que e a POSICAO 6 da
  linha 00 -> o tile emitido foi 0xF08D = rotulo atlas 5 = posicao real 6. Ou seja,
  posicao_real = rotulo_atlas + 1, e tile = 0xF08A + (posicao_real - 3).
- Tabela final (posicao_real, linha) -> cor medida no frame_done:
  balde0 (4,0x00)=#00AA00 verde        tile 0xF08B  palavra 0x0300
  balde1 (5,0x0B)=#88BB00 verde-lima   tile 0xF08C  palavra 0x040B
  balde2 (4,0x0B)=#AADD11 lima-amarelo tile 0xF08B  palavra 0x030B
  balde3 (4,0x06)=#FFFF88 amarelo      tile 0xF08B  palavra 0x0306
  balde4 (7,0x15)=#FF4400 laranja      tile 0xF08E  palavra 0x0615
  balde5 (5,0x00)=#AA0000 vermelho     tile 0xF08C  palavra 0x0400
  (a palavra empacotada e (tile-0xF08A+2)<<8 | linha, formato que o scan usava.)
- FOTO zoom-v30-b5.png: as 12 bolinhas de 8x6 em passo de 8 px formam UMA FAIXA
  CONTINUA (x264..360, y48) - o desenho pedido na "possibilidade 4" esta pronto;
  so faltava acertar a cor, que e esta tabela.

## 8) RETIFICA A SECAO 7 (e aqui que a rodada fecha)
- A secao 7 estava certa sobre o scan (lia a paleta do momento errado) e errada
  sobre a cor. O erro era NOSSO, no parser do dump: a palavra CPS-2 e 0x0RGB, com
  o VERMELHO nos bits 11..8 e o AZUL nos bits 3..0; o script decodificava com R e
  B invertidos. Entao o que parecia "#AA0000 na linha 00 caneta 5" e na verdade
  #0000AA (azul), e a tabela antiga nunca esteve deslocada: caneta = tile - 0xF08A + 2,
  exatamente como o atlas rotula (F08A=c2 ... F08F=c7).
- Confirmado no pixel, nao no dump: F08B/L06 -> #888877 (palavra F887 = c3),
  F08B/L0B -> #77EECC (F7EC = c3), F08C/L00 -> #00AA00 (F0A0 = c4),
  F08D/L00 -> #0000AA (F00A = c5).
- Tabela final (palavra = indice_da_bolinha<<8 | linha), com o par medido na
  paleta final do quadro e o render conferido foto a foto:
  0x0200 verde #00AA00 | 0x040c oliva #AAAA00 | 0x030c amarelo #FFFF00 |
  0x030e ambar #FFBB00 | 0x040e laranja #FF8800 | 0x010c vermelho #FF0000.
- Medida no MAME (sonda mame_v30_ramp.lua, valores forçados 4/8/12/16/21/27/33):
  cada balde saiu com a cor prevista e com 1,2,3,5,6,7,9,11 bolinhas na ordem.
  A barra de janela (forçada em 96/128) saiu laranja com 9 bolinhas no mesmo frame.
  Verde medido em x269..276, y53..58 (1 bolinha) - geometria confere com a conta
  x = 0x0148 - 64 = 264, y = 0x40 - 16 + 5 = 53.
- "Flicker": das 38 amostras desta rodada, 6 tem painel=0/22 e TODAS as 6 tem
  glifos=0, ou seja o HUD inteiro (nosso e do jogo) nao e desenhado nesses quadros.
  Nao e regressao da V30.
- ROM10 final: 10047818 (payload 18480 B). ROM3 CBD630E9 (inalterada) e ROM4
  F7CD4133 (original). So a EPROM 10 regrava.
