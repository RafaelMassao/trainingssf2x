V37 - ESPECIFICACAO COMPLETA E CONHEIMENTO ADQUIRIDO
====================================================
(Re-escrito de memoria, depois de um rollback do sandbox em 29/11/2026 ~03:15Z
 que apagou tools/v37_boxes.inc, o qa_v36/ inteiro, as sondas 116/118 e este
 proprio arquivo.  Servir de fonte unica para reconstruir a V37 sem repetir
 nenhum dos erros ja pagos.  Se aparecer outro rollback, este arquivo e o
 primeiro a regenerar.)

OBJETIVO (pedido original do usuario)
  Visualizador de caixas (hitbox / hurtbox / pushbox) para QUALQUER
  personagem, com LIGA/DESLIGA no menu, e a aba BOXER renomeada para MISC
  contendo HUD + HITBOX.  Nao regredir V34/V35/V36.  ROM3 e ROM4 ficam
  inalteradas; so o chip 10 e regrava.

ONDE O CONHEIMENTO ESTAVA (perdido, reconstuido aqui)
  Sonda 116 (validacao externa, Lua): enderecos, formula, numeros reais.
  Sonda 118 (validacao da ROM): poke do chip, blocos, fotos, espelho de RAM.
  Toda a conclusao delas esta nas secoes abaixo.

1. DADOS DO JOGO (ssf2xjr1d 940223, medidos, nao supostos)
   Bloco do lutador:  P1 = 0xFF844E   P2 = 0xFF884E   (espaco 0x400)
     +0x06 word  posx (mundo)
     +0x0A word  posy (mundo)
     +0x12 byte  flip_x (1 = virado para a esquerda)
     +0x1A long  ponteiro do frame de animacao (16xxxx..19xxxx)
     +0x2A word  (vida; a sonda escreve 0x0100 para nao morrer)
     +0x34 long  ponteiro das tabelas de caixa do personagem
     +0x87DF / 0x8BDF (fora do bloco): id do personagem (10 = Boxer)
   Tela: 0xFF8ED4 word screen_left   0xFF8ED6 word screen_top
   Estado da partida: 0xFF8008 word == 0x000A dentro da luta
   Timer: 0xFF8DCE   Medidor super: 0xFF8702 / 0xFF8B02 (word 0x30)
   0xFF801D le SEMPRE 0 neste set: nao serve de contador de frame.
   NAO testar o byte 0 do bloco: em luta sadia ele vale 00 (medido); um gate
   "objeto ativo?" copiado de outro jogo descarta os dois lutadores.

2. TABELAS DE CAIXA (box_list)
   Cada entrada de animacao tem os IDs das caixas em bytes espalhados; as
   tabelas ficam relativas a hbox:
     push (empurrao) tab em hbox+0x08, id em anim+0x0D, espaco 4
     vuln 1          tab em hbox+0x00, id em anim+0x08, espaco 4
     vuln 2          tab em hbox+0x02, id em anim+0x09, espaco 4
     vuln 3          tab em hbox+0x04, id em anim+0x0A, espaco 4
     attack          tab em hbox+0x06, id em anim+0x0C, espaco 0x10
   Registro de caixa em 4 bytes:
     +0 vx (byte com sinal)   +1 vy (byte com sinal)
     +2 rx (byte)             +3 ry (byte)
     +5 no ataque: se >= 0x80, o golpe e "longe" e vx = -rb(+5) (Dhalsim)
   Em big-endian, um campo de 1 byte dentro de um ARRAY DE WORDS fica no byte
   BAIXO: ao ler a tabela local, offset do id = 3(%a0) e shift = 5(%a0), nao
   2(%a0)/4(%a0).  Ler o byte alto devolve 0 e todo id vira zero (sintoma:
   rec=0, nenhuma caixa).

3. TRANSFORMADA PARA A TELA (VALIDADA, duas vias independentes batendo exato)
   px    = posx - screen_left
   cx    = px + (flip ? -vx : vx)
   cy    = 239 - posy + screen_top - vy          (239 = 224 + 15)
   L=cx-rx  R=cx+rx  T=cy-ry  B=cy+ry
   Clamp de tela: L,R em [0,383]; T,B em [0,223].
   Numeros de referencia (Boxer em pe, probe 116):
     push  L=83  R=125  T=112 B=200      (vx=0 vy=43 rx=21 ry=44)
     vuln1 L=103 R=129  T=93  B=117      (vx=-12 vy=94 rx=13 ry=12)
     vuln2 L=83  R=129  T=111 B=161      (vx=-2  vy=63 rx=23 ry=25)
     vuln3 L=83  R=129  T=162 B=200      (vx=-2  vy=18 rx=23 ry=19)
     throwable rx=27 ry=53 (bate com character_specific.boxer do POF)
   Prova de que a conta estava certa enquanto o desenho estava errado: o
   espelho de RAM (gravado ANTES do clamp) dava L=83 R=125 T=112 B=200 e o
   retangulo desenhado ia de x=0 a x=316.

4. DESENHO: REGISTROS DE OBJETO CPS-2 (mesma receita do painel V34)
   Registro = 4 words: w0 = obj_x | 0xE000 ; w1 = obj_y ; w2 = tile ; w3 = attr
   Escreve nos DOIS bancos: (%a1) e (%a1 + 0x8000), 8 bytes cada, um registro
   por azulejo (o banco alterna por quadro na CPS-2).
   Convencao de tela (medida na V34, o painel inteiro depende dela):
     screen_x = obj_x - 64      topo do azulejo: screen_y = obj_y - 16
   Traco horizontal: tile 0xF273 pinta a LINHA 15 do azulejo ->
     obj_x = X + 64 ; obj_y = Y + 1  (aparece na linha Y)
   Traco vertical: tile 0xF2A8 pinta a COLUNA 0, 16 linhas ->
     obj_x = X + 64 ; obj_y = Y + 16
   Passo 16 px = linha continua de 1 px.  Passo 32 px = tracejado (mais
   barato).  Com h=16 e v=32 medimos 24 registros para 2 caixas de empurrao.
   Cores sem escrever paleta (pares medidos na V30): attr 0x030C vermelho,
   0x0500 azul, 0x0400 verde.  Na pratica o verde do push box saiu no PNG como
   RGB (255,34,68); a caneta e identificavel por cor exata no screenshot.

5. CAPACIDADE DA FILA DE OBJETOS (regra dura, medida)
   Overlay = [OBJ_FIRST=0x701368, OBJ_END=0x00701900) = 179 registros.
   0x701900 e o registro 800 = FIM DA TABELA DE OBJETOS DO JOGO: subir o
   OBJ_END faz o limpa-overlay apagar RAM viva do jogo e a partida quebra
   (patch revertido, nao insistir).
   O painel do Boxer usa ~139 (marca medida 0x701830).  As 5 caixas dos 2
   lutadores caberiam em ~110-150 dependendo do passo, mas painel + caixas nao
   cabem juntos.  DECISAO: com HITBOX=LIGA as caixas reassumem a fila desde
   OBJ_FIRST (o painel e substituido) e a sobra do painel e apagada ate o fim
   do quadro anterior; com DESLIGA o painel reescreve tudo.  Avisar o usuario.
   Nunca escrever >= OBJ_END: descartar em silencio (cmpa.l #OBJ_END,%a1 / bcc
   descarta).

6. RAM DE TRABALHO DA ROMHACK (mapa que funciona; cada item tem motivo)
   0xFF7F21/22/23  contadores de diagnostico (rec/ok/bad) - remover na entrega
   0xFF7F24..2B    espelho sem clamp da 1a caixa (L,R,T,B) - remover na entrega
   0xFF7F2C        flag "espelho gravado neste quadro"
   0xFF7F30..33    FONT_NATIVE_MASK (LONG) - PROIBIDO usar: o HUD faz clr.l em
                   .s:573 e move.l %d7 em .s:676 e esmaga os 3 bytes seguintes
   0xFF7F34..36    DIR_MODE / DIR_CAPTURE / DIR_WORD do menu de direcao
   0xFF7F37        HITBOX_ON (livre; a sonda escreveu 0xA5 e ele ficou)
   0xFF7F38..39    FONT_MASK_VALID / FONT_MASK_BANK
   0xFF7F3A        GH_V37_MAXE - SEMPRE BYTE: 7F3B e a sentinela e uma escrita
                   em word limpa a sentinela, a ROM se ve como recem-resetada a
                   cada quadro, zera HITBOX_ON e nao desenha nada
   0xFF7F3B        sentinela 0xA5 ("ja iniciei")
   0xFF7F3C..3F    GH_V36_MARK (long) = marca d'agua do fim do overlay
   0xFF8ED4/8ED6   bordas da tela (leitura)

7. CONTRATOS DE CHAMADA
   .gh_v21_solid (v21_hud_stun.inc ~453): %d0 obj_x, %d1 obj_y, %d2 tile,
     %a4 attr, %a1 cursor; escreve nos dois bancos; descarta se %a1 >= OBJ_END.
   gh_v36_clear_v36 termina em .gh_v36_ret (~0x3849A4); e ali que entra
     "jsr gh_v37_boxes_v37" antes do "movea.l #OBJ_END,%a1".  A V37 chega com
     %a1 = primeiro registro livre da fila e %a3 nao salvo: preservar %a3 ou
     refazelo.  movem.l %d0-%d7/%a0-%a2/%a4-%a6 (nao salvar %a1/%a3 de
     proposito: sao o nosso cursor).
   Tamanho de instrucoes (para edicoes tamanho-neutras fora de V20/V37):
     move.w D,D=2  moveq=2  jsr abs.l=6  jmp abs.l=6  bra.w=4
     move.l #imm,abs=8  addq.b #1,abs=6  clr.b abs=6  move.b #imm,abs=8
     movea.l #imm,An=6

8. BUGS QUE JA CARAMOS E NAO PODEM VOLTAR
   a) PILHA: .v37_lutador empilha 16 bytes (2 longs + 4 words).  Devolver com
      "adda.l #16,%sp" e so.  Devolver 24 (16+8) comia pilha a cada lutador,
      zerava os ponteiros e matava a partida ("PONTEIRO FORA 262/262").
   b) RASCUNHO: nao usar %d6 dentro de .v37_lutador - %d6 guarda o fim da fila
      do painel no chamador (sobra + marca d'agua).  %d5 e reescrito por
      .v37_rect, entao serve de rascunho.
   c) PONTeiro DA CAIXA: os parametros estao em %a5 (hbox + tab + id*espaco).
      Ler (%a1) pega o CURSOR DA FILA = lixo e a caixa sai degenerada
      (medido: ROM L=0 R=104 T=123 B=123 vs formula L=83 R=125 T=51 B=93).
   d) CLAMP DO L: a sequencia precisa de "tst.w %d0" antes do "bge", senao os
      flags sao os do cmpi do TOPO e o ramo "moveq #0,%d0" zera a borda
      esquerda de TODAS as caixas.  Sintoma exato que o usuario viu: traco
      vermelho correndo de x=0 ate o fim da tela em vez de contornar o boneco
      (medido: 4924 px de tinta para 2 caixas que precisariam de ~260 px;
      rec=58 em vez de rec=24).
   e) ID/SHIFT lidos do byte alto da word (ver secao 2).
   f) Gate falso no byte 0 do bloco do lutador (ver secao 1).
   g) Escrita da lista de objetos na hora errada NAO e confiavel para
      medicao: lendo em register_frame ou register_frame_done a area aparece
      vazia (term=701368) mesmo com os pixels na tela.  Provas boas: marca
      d'agua GH_V36_MARK, contadores internos, espelho de RAM e PNG.
   h) A sonda precisa fazer POKE do chip em 0x380000 (word-swapped: byte i do
      arquivo vai para 0x380000 + 2*(i^1)... recipe usada:
      pw(0x380000 + i - 1, raw[i+1]*256 + raw[i]) para i par).  Sem o poke, a
      partida nunca comeca no nosso fluxo.

9. MENU MISC (o que precisa ser refeito no builder)
   Aba 2 = MISC: %d7 = id global 6 (HUD) e 7 (HITBOX), %d6 = 2.
   Renomear o rotulo da aba de "BOXER" para "MISC" (tamanho identico, 5 chars
   -> cuidado: BOXER=5, MISC=4 + espaco).
   Ganchos chamados no lugar das rotinas originais (calls trocados por
   endereco, mesmo tamanho): gh_v37_label_hook_v37, gh_v37_value_hook_v37,
   gh_v37_cycle_hook_v37 (este entra como bra.w de 4 bytes na cabeca de
   cycle_selected_option_legacy_v8).  Fora do caso delas, jmp de volta.
   Strings: "HITBOX", valores "LIGA"/"DESLIGA", alternancia com eori.b #1.
   Limite de navegacao da aba 2 = moveq #1 (cursor nao da a volta).
   HITBOX_ON precisa sobreviver ao menu: escrito so pelo ganche de ciclo.

10. FLUXO DE BUILD E QA (para nao redisser)
    builder tools/build_training_avalaunch_v11_catalog.py concatena
      V9S(.s) + INC(rev_engine_v11) + CAT(rev_catalog_v11) + GH(ghost_v18)
      + V20(v21_hud_stun) + V37(v37_boxes)
    m68k-linux-gnu-as -m68000 ; ld -Ttext=0x380000 -e training_wrapper ;
    objcopy ; chip = word_swap(payload) em 524288 B (padding 0xFF? conferir no
    builder).  REGRA DE OURO: os hooks da ROM3 (rev_object_hook_v11 0x382794 e
    gh_v18_gate_in2_live_v18 0x383FD2) ficam ANTES de V20 -> edits no .s/INC/
    CAT/GH devem ser tamanho-neutras; V20 e V37 podem crescer.
    Depois de cada build: reconstruir o chip em delivery/.../
    ssf2xjdi_training.10 e substituir a entrada nos zips de QA e do romset.
    MAME: checar onde esta o binario (qa_v20_tree ainda existe; o runhat script
    de V36 chamava -rompath com o diretorio de dependencia HLE).  Sondas novas
    precisam ser re-escritas (116 = leitura externa/validacao de luta;
    118 = poke + blocos + fotos + espelho).
    Baseline intocado: chip 5AB5C503 (V36 aprovada) em delivery/.../ e no
    romset; ROM3 CBD630E9, ROM4 F7CD4133.

11. CRITERIOS DE ACEITACAO DA V37 (medidos, nao opinados)
    - Sonda de luta (modelo 116): dumps=262 ok=262 bad=0, lw sem mudar em
      relacao a V36, sem reset, sem PONTEIRO FORA.
    - Espelho do 68000 == formula do Lua no mesmo quadro (tolerancia de 1
      quadro: +-2 px).
    - rec (registros por quadro) <= ~170 com as 5 caixas dos 2 lutadores.
    - PNG ON: retangulos CONTORNANDO cada lutador (empurrao do Boxer em pe =
      x 83..125, y 112..200), traco de 1 px, sem linha cruzando a tela.
    - PNG OFF: painel do Boxer identico ao da V36.
    - Menu: aba MISC com HUD e HITBOX, LIGA/DESLIGA no manche, cursor sem dar
      a volta, moldura V34 intacta.
    - Custo: ticksum/tickn OFF vs ON sem diferenca perceptivel; sem slowdown
      em pulo/combo (metrica da V36: frames do pulo e low-water).

12. MAPA DE INTEGRACAO RECONQUISTADO (arvore que sobrou, 29/11 03:25Z)
    MAME: /usr/games/mame 0.264 (apt; nao esta no PATH). Reinstalar com
      sudo apt-get install -y --reinstall mame
    Dependencia Q-Sound HLE: qa_v20_tree/dependencia_HLE_SEM_SOM_NAO_GRAVAR
      e roms/qsound_hle.zip (stub de 24576 B de dl-1425.bin; sem ele:
      "Fatal error: Required files are missing").  Romset completo em
      delivery/avalaunch_v11_reversal_pilot/romset/ssf2xjr1d.zip (25 arquivos,
      com o chip 10 = 5AB5C503 = V36 aprovada).
    Smoke test que funcionou: mame ssf2xjr1d -rompath /tmp/qa/roms
      -cfg_directory /tmp/qa/cfg -nvram_directory /tmp/qa/cfg -video none
      -sound none -nothrottle -skip_gameinfo -seconds_to_run N
      -autoboot_script <lua> -autoboot_delay 0
      -> ligou, rodou a 960% e a Lua le a RAM (regions['maincpu']).
      AVISO: as sondas antigas (116/118) e o qa_v36/ FORAM PERDIDOS; o script
      de teste precisa ser re-escrito (o poke do chip em 0x380000 com
      word-swap era necessario la porque o romset estava desatualizado; com o
      romset certo no -rompath NAO precisa de poke).
    Builder: tools/build_training_avalaunch_v11_catalog.py (147 KB, patch
      numerado "# NN) ..."; reproduz ROM10 = 5AB5C503 bit a bit, ROM3
      CBD630E9, ROM4 F7CD4133.  Modulos concatenados (linhas ~652):
      V9S(.s) + INC + CAT + GH + V20, e era aqui que V37 entrava.
    Simbolos que a V37 usa e EXISTEM na arvore atual: rev_menu_label_v11,
      rev_menu_value_v11, copy_menu_string_v8, cycle_selected_option_legacy_v8,
      MENU_TAB, MENU_OPEN, OBJ_FIRST/OBJ_END (.equ no .s),
      clear_training_overlay e clear_overlay_tail (.s:194, loop que sobe %a1
      ate OBJ_END e limpa os dois bancos; sai com %a1 = OBJ_END).
    >>> DIFERENCA IMPORTANTE <<< A arvore que sobrou NAO tem GH_V36_MARK nem
      rotulo .v36_ret (grep 'v36' nos fontes = 0): a contabilidade do fim da
      fila do painel (marca d'agua) era MAQUINARIA DA V36 QUE TAMBEM SE PERDEU
      no .inc/v21.  Antes de religar a V37, decidir:
        (a) reconstruir a marca d'agua (necessaria para saber onde o painel
            terminou sem varrer a lista, que a medicao mostrou nao ser
            confiavel), OU
        (b) usar o caminho barato: com HITBOX=LIGA, limpar o overlay inteiro
            [OBJ_FIRST, OBJ_END) e reescrever so as caixas (o painel e
            substituido de qualquer forma) -- sem precisar do fim anterior.
      (b) e mais simples, mais barata em ciclo e nao depende de estado: 179
      registros = 358 longs para zerar nos dois bancos, uma vez por quadro,
      medido na V36 como ~8 quadros de custo quando feito do jeito ingenuo ->
      preferir (a) com um limite: limpar so ate onde da fila anterior existir,
      guardando o fim anterior em RAM NOSSA (0xFF7F28 de outro jeito? nao:
      usar 0xFF7F40..43, fora do mapa da secao 6, checar).
    Estado do codigo da V37: tools/v37_boxes.inc REESCRITO DO ZERO
      (monta limpo: m68k-linux-gnu-as -m68000 sem erro, 3192 B de objeto),
      com os 6 consertos ja embutidos: (%a5) nos parametros, tst.w %d0 antes
      do clamp de L, adda #16 na saida, HITBOX_ON/MAXE/espelho em 7F37/7F3A/
      7F24 sem colidir com 7F30..33 nem 7F3B, obj_y corrente na coluna
      vertical, portao do byte 0 removido, id/shift lidos dos bytes baixos.
      Falta: decidir (a)/(b), religar no builder, refazer sondas, validar.

====================================================
ANEXO 29/11 - O QUE MUDOU DEPOIS DO ROLLBACK (sessao de reconstrucao)
====================================================

A1. CONTRATO DE INTEGRACAO (corrigido; medir antes de discordar)
   clear_overlay_tail ANDA COM %a1 ate OBJ_END: na saida %a1 == OBJ_END.
   Portanto o "jsr gh_v37_boxes_v37" TEM de ficar ANTES do
   "bsr.w clear_overlay_tail" no patch 19 (NUMEROS_NEW), nunca depois -
   depois ele nasceria com %a1 no teto e nao desenharia nada.
   Sequencia final do rabo do HUD:
        jsr gh_v21_bars_v21 / jsr gh_v37_boxes_v37 / bsr.w clear_overlay_tail
        / jsr gh_v18_banner_v18:l / rts

A2. A FILA NAO TEM SOBRAS (numero que decide o design)
   Overlay = registros 621..799 (179).  O painel do Boxer chega ate
   GH_BN_BLOCK = 0x701830 = registro 774 (e por isso o bloco do banner comeca
   la: 774..799 = 26 registros do GRAVANDO/TOCANDO).
   -> sobra real depois do painel = 774 - ini.  O byte 0xFF7F22 (GH_V37_INI)
      mede isso quadro a quadro.  Se ini ~ 153 (=774-621), sobram ~26
      registros e painel + caixas NAO COEXISTEM: a politica passa a ser
      "HITBOX substitui o painel" (limpar de OBJ_FIRST ate GH_BN_BLOCK e
      desenhar desde OBJ_FIRST) e o usuario e avisado.  MEDIR ANTES de
      escolher; a primeira tentativa falhou justamente por assumir sobra.

A3. ATTR DO REGISTRO (o erro que encheu a tela de vermelho)
   Bits 0-4 = base de caneta; bit 5/6 = flip x/y; bit 7 = offset fix;
   bits 8-11 = nx de BLOCO; bits 12-15 = ny de BLOCO (cps2_render_sprites).
   0x030C = nx 4 => 64 px de azulejo por registro; 0x0400 = nx 5 => 80 px.
   Nada disso e translucencia nem "cor fixa": foi a tinta espalhada da
   primeira tentativa.  TRACO FINO = bloco 1x1 (bits 8..15 LIMPOS), um
   azulejo por registro, passo 16 px (regra ja gravada no painel V34).
   Attrs comprovados no build entregue: 0x001A = branco da fonte do HUD,
   0x0009 = preto do painel/trilha/moldura, 0x000C = da barra de vida,
   0x0000 e 0x0007 = dos baldes das barras.  A cor final depende da caneta
   do azulejo, entao a tabela esta com 0x001A (empurrao) e 0x000C (golpe) e
   o RGB deve ser conferido no screenshot.

A4. MENU: ONDE MEXE (tudo tamanho-neutro)
   - Linhas e ids por aba NAO estao no .s: vem de rev_menu_rows_v11
     (rev_engine_v11.inc).  Aba 2 era "moveq #6,%d7 / moveq #1,%d6" (1 linha,
     id 6 = HUD).  Agora "moveq #2,%d6" -> duas linhas, ids 6 e 7.
   - Teto de navegacao da aba 2 em .row_check_down: "moveq #0,%d1" ->
     "moveq #1,%d1" (patch 38b do gerador).
   - Nome da aba: os imediatos do MENU_BUF, 0x424f5845 / 0x52000000 ("BOXER\0")
     viraram 0x4d495343 / 0x00000000 ("MISC") (patch 38a).
   - Rotulo e valor: o gerador aponta as CHAMADAS (patches menu-label e
     menu-value) para gh_v37_label_hook_v37 / gh_v37_value_hook_v37, que
     tratam aba 2 + id 7 e caem em rev_menu_label_v11 / rev_menu_value_v11
     nos outros casos.  Sem truque de cabeca nem de flags.
   - Ciclo: a cabeca "cycle_selected_option:" (bra.w, 4 bytes) aponta para
     gh_v37_cycle_hook_v37, que NAO TOCA NENHUM REGISTRADOR (o original usa
     %d0 como as teclas do manche) e devolve para cycle_selected_option_v8.
   - Caixa de fundo do menu (gh_v34_menu_bg_v34, v21_hud_stun.inc): aba 2
     passou de 3 para 4 fileiras, acompanhando TREINO (5 p/ 4 linhas) e
     DUMMY (4 p/ 3 linhas).

A5. RAM: MENU_BUF = 0xFF7F20
   Os diagnosticos (7F21/22/23) e o espelho (7F24..2B, flag 7F2C) ficam
   DENTRO do buffer de string do menu.  So escrevemos neles com o menu
   FECHADO (a rotina sai cedo quando MENU_OPEN != 0), entao nenhuma etiqueta
   e pisada.  Instrumentacao: sairao na entrega.

A6. CONTABILIDADE DO BUILD (regra pratica)
   Qualquer instrucao nova no corpo da V9S desloca rev_object_hook_v11, que
   fica no apendice (INC) - se ele mexer, a ROM3 muda de CRC e a placa passa
   a exigir a EPROM 3 tambem.  Absorcao da V37: o sled de folga logo depois
   de "jsr gh_v34_menu_bg_v34:l" em draw_training_menu_v7 passou de .rept 25
   para .rept 23 (-4 bytes, o preco do jsr das caixas).  O sled fica depois
   do ultimo endereco fixo (training_core_aux_input_gate = 0x380C56), entao
   nao afeta nenhum hook.  O gerador agora TRAVA:
        assert hook_addr == 0x382794
   Se falhar, recontar os nop do sled (cada nop = 2 bytes).
   Estado desta rodada: payload 19704 B, ROM10 88C09905, ROM3 CBD630E9
   (byte a byte a da V22/V35), ROM4 F7CD4133 (original).

A7. REGISTRADORES DO MODULO (o bug que quase voltou)
   %d4 e o contador de registros: o corpo das caixas usa %d0-%d3 e %d6 para
   cx/cy/L/R/T/B e as linhas usam %d6 como limite.  Na versao perdida o
   mesmo %d4 fazia de cy/B e de fim de linha e a contagem saia furada.
   movem de entrada/saida: %d0-%d7/%a0/%a2-%a6 (%a1 de proposito fora, porque
   e o cursor).  68000 nao aceita ori/andi/eor com immediato em (An) nem
   shift em registrador de endereco: o x|0xE000 passa por %d7 e o indice da
   fila (diag) sai de move.l %a1,%d0 / sub.l #OBJ_FIRST,%d0 / lsr.l #3,%d0
   UMA unica vez (8 bytes por registro; triplicar o shift foi erro real).
   A variavel GH_V37_MAXE (0xFF7F3A) saiu do codigo: o limite das entradas
   agora e constante (24 = 2 entradas de 12 bytes).
   Montagem isolada: 964 bytes de .text (shim /tmp/t37.s, 4 stubs).

====================================================
ANEXO 29/11 (noite) - PALETA DECIFRADA PELO METODO DA ESCADA
====================================================

U1. REGRA EXATA (medida, nao teoria)
   A cor de um azulejo de traco (0xF273 horizontal e 0xF2A8 vertical, ambos
   com a MESMA caneta) e a palavra de paleta no indice:

        palavra = RAM_de_paleta[ (attr & 0x1F) * 16 + 0 ]      (linha = attr, caneta 0)

   Base da RAM de paleta: GH_PAL_BASE = 0x00900000, 0x2000 words de 16 bits
   em big-endian; cada word = 1 linha de 32 bytes = 16 canetas.
   Formato da palavra: R = bits 8-11, G = bits 4-7, B = bits 0-3, cada um x17
   (ou seja 0x0RGB). Os nibbles acima do R existem no dump (ex. 0xFF24) mas
   nao contam. Conferido contra a escada pintada pela propria ROM:
     attr 0  -> word 0x000 = 0xFF24 -> (255,34,68) == pixel do PNG
     attr 16 -> word 0x100 = 0xFF50 -> (255,85,0)
     attr 10 -> word 0x0A0 = 0x7731 -> (119,51,17)
     attr 7/8-> word 0x070/0x080    -> (85,136,204)
   12 de 12 attrs bateram. Nota: os GH_RGB_* de gh_v23_pal tem R e B TROCADOS
   (0x00ff rotulado "amarelo", 0x0ff0 rotulado "ciano") - mais um motivo para
   ela continuar sem chamada desde a V25.

U2. ESTABILIDADE ENTRE PERSONAGENS E CENARIOS (5 duplas: 10/10 Boxer,
   0/4, 3/6, 1/9, 5/8; dumps de paleta no mesmo ponto da luta)
   ESTAVEIS nas 5 duplas:
     linha  0 = #FF2244 vermelho      -> ESCOLHIDA para GOLPE   (attr 0x0000)
     linha 21 = #FFFFFF branco        -> ESCOLHIDA para EMPURRAO(attr 0x0015)
     linha  7 = #5588CC azul claro    -> reservar para a atingivel (azul) futura
     linha  8 = #5588CC; linha 24 = #FFFF99; 22 = #111188; 23 = #000066
     linhas 2,6,11,14,15,25 pretas; 9,12,13 = #111111
   INSTAVEIS (mudam com o personagem/cenario): 1, 3, 4, 5, 10, 16, 17..20,
   26..31. O attr 0x001A da primeira tentativa e INSTAVEL na caneta 0: por
   isso o traco saiu (17,17,17) quase preto. A FONTE do HUD continua branca
   porque usa OUTRA caneta da mesma linha, e essa sim e fixa.

U3. ESCADA (instrumentacao; remover antes da entrega)
   GH_V37_LADDER = 0xFF7F3D (byte pokeado por Lua). Com != 0, o modulo
   desenha para cada attr 0..31: um traco horizontal em x = 11*attr,
   y = 40 + 2*attr e um vertical em x+16, y+8. Custo: 64 registros (cabe na
   sobra de 66 medida depois do painel).
   A leitura correta e por DIFERENCA de dois PNGs do mesmo instante (escada
   OFF x escada ON): o pixel que MUDOU e nosso; o que nao mudou esta OCULTO,
   porque os nossos registros ficam no FIM da fila e qualquer sprite do jogo
   passa por cima. Sem o par de fotos a leitura de cor e fraude (foi o que
   deu a primeira tabela errada).
   A escada custou um crash didatico: ela derivava antes do caminho normal e
   nao preparava %a2 (cursor do banco B); o .v37_put escrevia no ponteiro que
   o HUD deixou em %a2 e o jogo caia para o attract com RAM em 0xFF. Agora ela
   faz movea.l %a1,%a2 / adda.l #0x8000,%a2 antes de qualquer put.

U4. GEOMETRIA JA VALIDADA (V37b, Boxer x Boxer, HUD ligado, sem fantasma)
   ini = 113 (o painel para no registro 113 do overlay; sobram 179-113 = 66
   registros, dos quais 26 do banner). Empurrao dos dois lutadores = 36
   registros (18 por caixa: 3+3 horizontais, 6+6 verticais), cut = 0, e o
   espelho de RAM bateu com a regua do Lua: L=83 R=125 T=112 B=200.
   No PNG as quatro bordas sairam CONTINUAS de 1 px: colunas x=83 e x=125 com
   89/89 pixels e linhas y=112 e y=200 com 43/43.
   Conserto que destravou isso: a ordem de empilhagem dos argumentos do
   retangulo tinha de ser L,R,T,B para o callee ler 4=B 6=T 8=R 10=L. Com
   B,T,R,L invertia tudo e cada borda desenhava 1 traco so (rec=4).

U5. ENDERECAMENTO (esclarecimento que evita conclusao errada)
   O que aparece na tela vem da escrita em %a1 + 0x8000: a varredura acha os
   tracos em 0x7096xx e 0x70B6xx. Poucos registros depois, a copia em %a1
   puro (0x7016xx) le zeros - o jogo reconstrói a bank A. Isso e inofensivo
   (o painel do HUD faz o mesmo desde sempre), mas significa que o "RAW
   banco A" da sonda nao e prova de nada: prova mesmo = varredura ampla +
   diferenca de PNG.

====================================================
ANEXO 29/11 (noite 2) - VALIDACAO FECHA; LIGACAO DE CAIXAS
                        EM QUALQUER PERSONAGEM + SLOWDOWN
====================================================

V1. O BUG QUE IMPEDIA QUALQUER PERSONAGEM QUE NAO SEJA O BOXER
   O "jsr gh_v37_boxes_v37" do patch 19 fica na cauda de
   draw_boxer_hud_fast_v7 - e essa rotina COMECA com
        cmpi.b #0x0a,0x00ff87df / beq .fast_hud_p1
        cmpi.b #0x0a,0x00ff8bdf / beq .fast_hud_p2
        jmp    gh_v20_banner_rts_v20
   Ou seja: se nenhum dos dois lutadores e o Boxer, o caminho NUNCA chega na
   nossa chamada.  Medido (v37g, Ryu vs Guile): rec=0 ini=0 mir_ok=0 e nenhum
   pixel, com as tabelas do personagem perfeitamente validas na RAM.
   CONSERTO: o caminho alternativo (gh_v20_banner_body_v20, usado quando HUD
   desligado OU quando nenhum lutador e o Boxer) passou a desenhar tambem:
        .gh_v20_bb_boxes:  lea OBJ_FIRST,%a1 / jsr gh_v37_boxes_v37
   e o "beq.w .gh_v20_bb_done" virou "beq.s .gh_v20_bb_boxes" para que sem
   ghost as caixas ainda sejam desenhadas.  NAO ha risco de desenhar duas
   vezes: com o painel do Boxer ligado o fluxo nunca passa por aqui.
   Resultado medido depois (build 485E1538):
     Ryu/Guile           : rec 32 (pe) -> 42 (soco forte)  cores ok
     Boxer/Boxer         : rec 36 -> 50                   cores ok (sem regressao)
     Ken/Blanka HUD OFF  : rec 34 -> 48                   cores ok

V2. CORES CONFIRMADAS PIXEL A PIXEL (diferenca contra foto sem caixas)
   Empurrao (attr 0x0015) = (255,255,255) branco puro; golpe (attr 0x0000) =
   (255,34,68) vermelho, exatamente a palavra 0xFF24 da linha 0.
   Amostrando as BORDAS dos retangulos que a propria formula previu:
     v37i stand : L83 R125 T112 B200 -> 264/264 amostras brancas (P1) e
                  L211 R253 -> 264/264 (P2); 566 pixels novos brancos no todo
     v37i soco1 : retangulo do golpe L198 R276 T107 B123 -> 191/192 amostras
                  vermelhas (1 encoberta por sprite, esperado: nossos
                  registros vao no FIM da fila)
     v37h stand : 224/224 e 224/224 brancas; soco1 L202 R240 T106 B122 ->
                  110/112 vermelhas
   Os pixels que faltam sao sempre ocultos por graficos do jogo (a fila
   nossa e a ultima, entao o boneco/cenario passa por cima). E visual, nao
   geometrico: o contorno continua legivel, como nos prints.

V3. MENU MISC VALIDADO POR INPUT REAL (sem poke de aba)
   Segurar START 45 quadros abre; B3 troca de aba; para baixo/para cima movem
   o cursor; frente/tras mudam o valor; B2 fecha.  Texto lido da propria fila
   de objetos (decodificando os glifos 0x8020..0x805A):
     aba 2: "TREINO~DUMMY~>MISC" com exatamente duas linhas
            y58 ">~HUD~LIGADO"   y64 ">~HITBOX~DESLIGA"
     tras -> y64 ">~HITBOX~LIGA"; tras de novo -> DESLIGA; tras -> LIGA
     (ciclo de DOIS valores, sem dar a volta: o bug da V26 nao voltou)
   Cursor: na linha 1, para baixo NAO da a volta (sel fica 1); para cima
   volta para 0; para cima de novo entra na barra de abas (comportamento
   ORIGINAL do menu - por isso a amostra seguinte mostra tab trocado; nao e a
   linha HITBOX).
   Persistencia: fechado o menu (B2), HITBOX continua 1 e rec=36 ini=113
   mir=1 - as caixas voltam a ser desenhadas no mesmo instante.
   Vocabulario uniformizado: como a linha HUD diz LIGADO/DESLIGADO
   (0x4c494741 / 0x4445534c em .value_6), os valores do HITBOX passaram de
   "LIGA"/"DESLIGA" para LIGADO/DESLIGADO.

V4. SLOWDOWN DA V36 RECREADA (a correcao perdida no rollback)
   Causa medida: o caminho "sem painel do Boxer" comecava com
   clear_training_overlay = 179 registros x 2 bancos de zeros, TODO quadro,
   inclusive quando nao havia nada para apagar.  ~10 mil ciclos de 68000 por
   quadro desperdicados, no mesmo caminho que o replay do ghost usa quando o
   HUD esta desligado - bate com o sintoma que o usuario descreveu.
   Correcao (tudo dentro do apendice V37; nenhum endereco travado se moveu):
     - 0xFF7F19 (byte, par, livre - 0xFF7F40..5F NAO serve, e
       FONT_WHITE_BACKUP) guarda quantos registros da fila estavam em uso no
       FIM do ultimo quadro.  Anotam: a saida de gh_v37_boxes_v37 (%a1 e o
       primeiro registro livre) e o gancho gh_v37_menotail_v37 (bsr.w
       tamanho-neutro no lugar do "bsr.w clear_overlay_tail" do menu, e depois
       jmp para o original).
     - gh_v37_trim_v37 limpa apenas [OBJ_FIRST, OBJ_FIRST + rastro*8) e
       devolve %a1 = OBJ_FIRST.  Substituiu o clear_training_overlay em
       gh_v20_banner_body_v20.
     - Na primeira passada (sentinela) o rastro e posto em 179, para que o
       primeiro quadro limpe tudo como antes (a RAM sobe 0xFF).  A saida da
       sentinela pula o registro (.v37_saida_fim); se nao pular, o teto e
       sobrescrito pelo cursor de entrada.
   Medido (soak v37s0, HUD desligado = o caminho corrigido, 207 amostras):
     rastro medio 19,8 registros/quadro contra 179 antes; maximo 138; com
     HITBOX desligado e sem ghost o rastro e 0 e o laco nem roda.
     Saludanca: dumps=207 ptrbad=0 resets=0.
   Ruído conhecido da sonda (nao e bug):
     - "VAZIO" (hit=1, nossos=0) aparece no quadro em que o jogo troca de
       estado dentro do proprio quadro (K.O./transicao): o portao
       cmpi.w #0x000a ve estado diferente no VBlank e nao desenha; a amostra
       1/3 de quadro depois le 0x000A normalmente.
     - "STALE" aparece quando a sonda desliga HITBOX e varre a fila no MESMO
       frame_done, quando a fila ainda traz o quadro anterior; uma amostra
       depois nossos=0.
     - Com HUD ligado, nossos=3 com a opcao desligada: as tres DIVISORIAS do
       painel do Boxer usam o mesmo azulejo 0xF2A8 e ficam sempre la.  O
       detector precisa descontar 3 nesse caso (senao acusa sobra falsa).
   V37 com HUD LIGADO (caminho do painel, inalterado desde a V35): rastro
   medio 130,7 max 163, ptrbad=0 resets=0 -> sem regressao.

V5. INSTRUMENTACAO AINDA PRESENTE (remover antes de entregar)
   GH_V37_LADDER (0xFF7F3D) + .v37_ladder, e os diagnosticos 0xFF7F21..2C
   (rec/ini/cut/espelho/mir_ok).  O byte 0xFF7F19 AGORA E FUNCIONAL (rastro
   do trim): NAO remover.  Depois de remover os diagnosticos, as sondas que
   leem rec/ini so veem zero: conferir entao por PNG + replica Lua +
   nossos()/rastro.

====================================================
ANEXO 29/11 (noite 3) - CHIP FINAL DA V37 FECHADO + A/B
                        DO SLOWDOWN EM GRAMACAO/REPLAY
====================================================

W1. INSTRUMENTACAO REMOVIDA (build de entrega)
   Some do tools/v37_boxes.inc: GH_V37_LADDER + todo o bloco .v37_ladder (com
   o preparo de %a2 que era so dela), GH_V37_REC/INI/CUT/MIR/MIR_OK e os
   writes de diagnostico nos clamp (0xFF7F21..2C).  578 -> 502 linhas.
   CONTINUA FUNCIONAL e nao e removivel: GH_V37_PREV em 0xFF7F19 (rastro do
   quadro anterior, usado pelo trim).
   Build: payload 19742 B (antes 19958), apendice 9654.
   ROM10 = E62508A0 | ROM3 = CBD630E9 | ROM4 = F7CD4133 (hook 0x382794
   conferido pelo assert do gerador).  Depois de mexer so em metadados (versao
   'V37_HITBOX_TODOS_PERSONAGENS_MISC_SEM_INSTRUMENTACAO', readme, zip de
   fontes com v37_boxes.inc) o chip ficou BIT A BIT igual: cmp nao mostrou
   diferenca contra o binario validado abaixo.

W2. REVALIDACAO DO CHIP FINAL (sem nada de instrumentacao)
   Fotos + medicao de cor pixel a pixel (mesmo metodo das rodadas anteriores):
     v37k  Boxer vs Boxer, HUD LIGADO:
        empurrao L83 R125 T112 B200 -> 264/264 branco puro
        empurrao L211 R253 T112 B200 -> 264/264 branco puro
        soco forte: golpe L198 R276 T107 B123 -> 191/192 (255,34,68);
                    empurrao L167 R209 -> 262/264
     v37l  Ken vs Blanka, HUD DESLIGADO (o caminho que nao existia antes):
        empurrao L90 R150 T130 B200 -> 264/264 branco; L230 R266 -> 216/216
        colado: L206 R266 -> 264/264 e L266 R302 -> 216/216
        soco: golpe L231 R303 T137 B165 -> 200/204 vermelho
   Menu (v37n, inputs reais): aba ">MISC", linhas "HUD~LIGADO" e
   "HITBOX~DESLIGADO"->"HITBOX~LIGADO", cursor sem dar a volta nos dois
   sentidos (teto-down sel=1, teto-up sel=0), persistencia apos B2.
   Soak (v37o0/o1, 207 dumps): HUD=0 -> stale=1 ptrbad=0 resets=0
   prev_medio=19,7 max=138; HUD=1 -> stale=2 ptrbad=0 resets=0
   prev_medio=130,8 max=163.  Os bytes lidos em 0xFF7F21..23 pelo probe de
   menu agora sao texto do MENU_BUF (rec=49 ini=32 cut=66 = 'I','2','f'),
   prova de que os diagnosticos sumiram; a presenca do desenho e provada pelo
   rastro (prev=30..42, grandeza de caixas) e pelas fotos.

W3. A/B DO SLOWDOWN COM A SONDA DE MOTOR (mame_v37_gate.lua, derivada da
   sonda V19G; metrica = VBlanks gastos por queda do relogio do round:
   22,4 = motor em velocidade cheia, maior = motor mais lento)
   Janelas: W1 sem ghost, W2 GRAVANDO, W3 TOCANDO, W4 tocando em loop.

   HUD LIGADO (config padrao do usuario):
     gA baseline 5AB5C503 .... 25,00 / 23,33 / 23,33 / 23,68
     gB V37 final, HITBOX off  25,00 / 23,33 / 24,14 / 23,08
     gC V37 final, HITBOX on ... 25,00 / 23,33 / 24,14 / 23,08
     -> as caixas nao custam NADA mensuravel, e nada regride em relacao a
        baseline.  O 25,00 do W1 e o custo proprio do painel do Boxer (~140
        registros por quadro), que ja existia na V34/V35 e nunca foi
        denunciado; o clear desse caminho ja era limitado ao cursor.

   HUD DESLIGADO (o caminho que a V36 corrigiu, agora re-corrigido):
     gE baseline 5AB5C503 (limpa as 179 filas toda quadro)
                        23,33 / 25,00 / 23,33 / 23,68
     gF V37 final com trim (limpa so o rastro)
                        22,58 / 21,88 / 22,58 / 21,95
     gD = gF com HITBOX ligado: 22,58 / 21,88 / 22,58 / 21,95 (identico)
     -> na baseline o GRAVANDO era PIOR que o quadro sem ghost (25,00 contra
        23,33 = ~7% mais lento, exatamente o sintoma que o usuario descreveu:
        "o boneco bate no chão mais devagar quando o replay esta rodando");
        com o trim o gravar/tocar/loop fica em 21,88..22,58, ou seja, dentro
        do motor cheio (22,4) e SEM penalizacao em relacao ao repouso.
     -> airtime dos pulos nao e comparavel entre execucoes (os nvrams
        diferentes deram personagens diferentes: airs 34..41); usar so
        VBlank/drop, que e adimensional.
     -> "Average speed" do MAME NAO serve para este A/B (823% x 792% entre
        gE e gF, mas com outros jobs no mesmo host: jitter do host, nao do
        motor).  Nada de citar esse numero ao usuario.

W4. ENTREGA DA V37
   Arquivo unico para regrava: delivery/avalaunch_v11_reversal_pilot/
   ssf2xjdi_training.10 (CRC32 E62508A0, 524288 B) -> soquete 10 da placa
   93646B-6.  Soquetes 3 e 4 continuam com os chips originais do conversor
   (CBD630E9 / F7CD4133, inalterados desde a rodada anterior).
   Provas em delivery/.../: EVIDENCIA_V37_HITBOX_TODOS.png (zoom Boxer/Boxer
   em pe, Boxer soco forte, Ken/Blanka), EVIDENCIA_V37_MENU_MISC.png (aba
   MISC desligado/ligado + luta com caixas depois de fechar o menu),
   EVIDENCIA_V37_TELA_CHEIA_BOXER.png e ..._OUTROS.png.
   Romset de QA (qa_v20_tree/roms, delivery/.../romset/ssf2xjr1d.zip) e o zip
   de fontes ja contem E62508A0 e tools/v37_boxes.inc.

W5. PENDENCIAS ASSUMIDAS (nada escondido)
   - Hurtbox/atingivel (azul) e a 2a camada pedida no item original: ficou de
     fora por decisao do usuario ("versao enxuta primeiro").  Attr reservados
     7/8 = #5588CC medidos; as tabelas vuln1/2/3 ja estao mapeadas na secao 2.
   - O painel do Boxer e as caixas competem pela mesma fila: com HUD LIGADO as
     caixas usam a sobra (medido prev ate 163 de 179).  Em cena com muitos
     objetos do jogo, alguma borda pode faltar (descarte silencioso no guarda
     de OBJ_END).  Com HUD DESLIGADO ha folga total.
   - O custo do painel em si (W1 = 25,00) nao foi atacado: e trabalho real de
     desenho, nao o bug de limpeza.  Reduzi-lo exigiria trim no caminho do
     painel tambem (nao pedido).

====================================================
ANEXO 29/11 (noite 4) - PRECISAO DE BORDA MEDIDA + CONCERTO
                        DO "LINHA PASSANDO"
====================================================

X1. A CONVENCAO DE BORDA E INCLUSIVA (medido, nao opinado)
   Sonda reversal_impl/mame_v37_prec.lua: P1 e P2 com posx regravado TODO
   quadro (para o empurrao nao separar os dois), P1 da UM golpe, e em cada
   quadro ativo calcula-se a penetracao horizontal
        M = (borda direita da caixa de golpe de P1) - (borda esquerda da
            caixa atingivel de P2)
   usando as TABELAS DO PROPRIO JOGO (mesma formula do .inc).  Hit = byte
   +0x03 da vitima em 0x0E/0x14.  Calibracao devolve C = alcance e a varredura
   percorre M = +6 .. -6 (d = C-M, 1 px por tentativa).
   Resultado (Boxer soco fraco, cx do golpe id1 vx=49 rx=39; vitima V1 id4
   vx=-13 rx=12 => C=113):
        M=+3 d=110 hit=20 | M=+2 d=111 hit=20 | M=+1 d=112 hit=21
        M= 0 d=113 hit=20 | M=-1 d=114 hit=0  | M=-2..-6 hit=0
   => o jogo acerta em M >= 0: a caixa e INCLUSIVA, o pixel em cx+rx PERTENCE
      a caixa.  O traco desenhado EM CIMA de L/R/T/B esta correto;
      GH_V37_INSET fica 0 (o knob existe para inverter se alguma medicao futura
      mostrar o contrario).  Resolucao de 1 px na fronteira, com 20+ quadros de
      hitstun em cada tentativa que acerta e zero nas que nao acertam: nao e
      ruido.
   Isso e o que o usuario precisa para "cortar": a borda vermelha que voce ve e
   exatamente ate onde o jogo registra o golpe, nem 1 px a mais.

X2. O "LINHA PASSANDO" ERA BUG MEU DE AZULEJO (e nao erro de caixa)
   Causa: .v37_hl_lp/.v37_vl_lp andavam de 16 em 16 px enquanto x <= R (e
   y <= B).  O azulejo 0xF273 pinta 16 COLUNAS a partir de x e o 0xF2A8 pinta
   16 LINHAS a partir de y: o ultimo azulejo comecava DENTRO da caixa e pintava
   ate 15 px FORA dela.  Medido no PNG contra a foto sem caixas (vaz_v37.py):
     chip E62508A0 (antes): P1 EMP VAZ_DIR=30 px (colunas 210..219 nas linhas
     112 e 200) e VAZ_BAIXO=14; P1 HIT VAZ_BAIXO=30 (linhas 124..139).
   Era exatamente a impressao de "retangulo fechado com linhas sobrando".

X3. CONCERTO (v37b) E A REGRA DE VIÉS
   Os lacos agora testam ANTES de desenhar: "x + 15 <= R?" - desenha azulejo
   alinhado por dentro; quando o azulejo ja nao cabe inteiro, fecha a borda com
   UM azulejo alinhado na DIREITA (x = R-15).  Consequencias:
     - nenhum pixel desenhado passa de R nem de B (fronteira da frente exata);
     - se a caixa tem menos de 16 px de largura/altura, sobra apenas o caso
       especial cair direto na rabicca: um azulejo em R-15 / B-15, ou seja, a
       sobra VAZA PARA TRAZ (para dentro do boneco), nunca para o alcance.  E
       uma escolha deliberada: o usuario usa a caixa para medir alcance.
     - NAO existe azulejo de linha mais curta que 16 px nesta folha (varrido na
       V33/V34: 0xF273 = 1 linha cheia, 0xF2A8 = 1 coluna cheia), entao ou
       vaza atras, ou a borda fica aberta.
   LACAO SEM REGISTRADOR: a primeira versao do conserto guardou o teto do laco
   em %d7 - e .v37_put USA %d7 como arranho (move.w %d0,%d7 / ori.w #0xe000).
   O limite virou 0xE147, o laco rodou ate estourar a fila e a borda caiu para
   129/264 (era 264/264).  Licao: nenhum laco que chama .v37_put pode guardar
   estado em %d7.  Reescrito sem nenhum registrador extra.

X4. BUILD
   E62508A0 = V37 final sem instrumentacao (aprovada nas cores/menu/soak/A/B
   de slowdown).  914EC5FC = + conserto do vazamento (payload 19832 B, apendice
   9744).  ROM3 CBD630E9 e ROM4 F7CD4133 seguem inalteradas; assert hook
   0x382794 passa.  Medicao do conserto no PNG (v37q/v37r, chip 914EC5FC com o
   %d7 quebrado) ainda nao e a valida: revalidar depois do rebuild com os
   lacos novos (esperado: VAZ_DIR/VAZ_BAIXO = 0 fora de cruzamentos legitimos
   de outras caixas e de arte do cenario; borda 264/264).
   Cuidado ao ler vaz_v37.py: a janela de vazamento de uma caixa pode conter a
   BORDA LEGITIMA da caixa vizinha (Boxer/Boxer: P1 R=209 e P2 L=211) e pixels
   brancos do proprio cenario, porque o baseline e uma foto de outro instante.
   Por isso o script imprime as coordenadas: conferir uma a uma.

X5. REGRESSOES DA RODADA (mesmo chip E62508A0)
   - ghost: sonda mame_v37_gate.lua rodou gravar/tocar com o chip novo e
     st=1 (GRAVANDO) e st=2 (TOCANDO) com pos/seq avancando; o toque duplo e o
     toque simples seguem funcionando.
   - stun "Sempre": mame_v35_probe109.lua (qa/v35/p109_v37fin.log) -> diz
     subindo (3->4) nos tres roteiros, inclusive com o boneco atacando, e
     f123/win/met nos valores que a V35 definiu.
   - injecao de input do ghost: mame_v19_hk5.lua (qa/v37/hk5.log) -> episodios
     de pressao batendo com as 12 gravadas nos dois casos.
   - menu MISC + cores + soak: verifies acima (v37n/v37k/v37l/v37o0/v37o1).


---

# Anexo 30/11 (madrugada) — o corte por fora, a defasagem da sonda e o chip final

## X6 — O segundo defeito não era o rabinho: corte por fora da fila

Com o rabinho de 16 px consertado (laços novos + azulejo de fechamento em
`R-15`/`B-15`), ainda restava um retângulo aberto **no meio da lateral** no caso
mais pesado. Medido na fila (`mame_v37_fila.lua`, caso Boxer/Boxer com painel
ligado):

* saíamos do gancho com `PREV=164`, isto é, escrevendo até o **registro 785**;
* no fim do quadro, o último azulejo de traço que **sobrevivia** era o **773**;
* os ~12 registros seguintes eram **reescritos por outro desenhista do próprio
  jogo depois de nós** (a fila de objetos é compartilhada; nós somos a cauda do
  painel, mas existe escrita depois da cauda).

Consequência: `EMP V x=211 y=112..127 n=1` — uma lateral de 1 azulejo em vez de
6, retângulo aberto e `cantoD=ABERTO`, com a fila **sem** ter estourado
(`PREV=164 < 179`). Não era estouro de fila nem o laço.

Correção (duas peças, as duas necessárias):

1. **Teto real das caixas**: `.equ GH_V37_LIMIT, 0x00701830` (primeiro registro
   proibido = 774; útil até 773), usado tanto em `.v37_put`
   (`cmpa.l #GH_V37_LIMIT,%a1`) quanto no guarda. `OBJ_END` (registro 800)
   continua intocado — é o teto do limpa-sobra do jogo; mexer nele apagaria RAM
   viva da luta.
2. **Guarda atômico por retângulo** em `.v37_rc4`:
   `livre = (GH_V37_LIMIT − %a1) >> 3` (com `bcs` de proteção) comparado com
   `custo = 2·ceil(largura/16) + 2·ceil(altura/16)`. Se não couber **inteiro**,
   não desenha nada daquele retângulo — nunca mais meio retângulo.

Ordem de prioridade passou a ser **duas passadas** sobre os dois lutadores, com
`%a3` como filtro (0 = só golpe, 1 = só empurrão; `CMPA.L #1,%a3` — **não**
existe `TST`/`CMP` com registrador de endereço no 68000; `%a3` não é tocado por
`.v37_lutador`/`.v37_rect`/`.v37_put` e está no `movem` da entrada): primeiro o
**golpe dos dois** (é o que o usuário usa para ver corte/whiff), depois o
**empurrão**.

## X7 — Armadilha: a sonda lê o estado um quadro depois do desenho

Nos quadros em que o lutador se move, a fila traz o retângulo **transladado** do
passo do frame (medido: `dx=+4` no Boxer caminhando, `dx=−6`/`−2` no knockback,
`dx=+3/+27` em Ken/Blanka). Largura e altura continuam exatas. Isso **não é**
erro do traço: o gancho desenha com a posição do momento do desenho e a Lua só
lê `0xFF87xx` em `frame_done`, depois de o motor andar. Por isso:

* métrica imune ao lag = **tamanho do retângulo desenhado** (`ret_v37.py`);
* `canto_v37.py` (fechamento contra o próprio retângulo) também é imune;
* `fila_v37.py` ganhou o fallback "bloco anterior" só para não confundir quem
  reler os logs velhos.

## X8 — Prova geométrica final (direto da fila, sem PNG)

`ret_v37.py` reconstrói cada retângulo a partir da lista de azulejos
(`TILES a=XXXX H[n]: x,y …`), corta trechos pelo passo de 16 px, casa as duas
linhas horizontais pelo mesmo `[x0,x1]` e exige verticais contíguas de `T` a `B`
nas duas colunas. Quatro configurações do chip final:

| caso | config | retângulos | fechados | abertos | tamanho exato |
|---|---|---|---|---|---|
| `v37e1` | Boxer×Boxer, painel LIGADO | 16 | 16 | 0 | 15 (1 = caixas encostadas, fundidas pelo agrupador) |
| `v37e2` | Boxer×Boxer, painel desligado | 18 | 18 | 0 | 18 |
| `v37e3` | Boxer×Ken, painel LIGADO | 12 | 12 | 0 | 12 |
| `v37e4` | Ken×Blanka, painel LIGADO | 14 | 14 | 0 | 10 (4 = encostadas) |
| **total** | | **60** | **60** | **0** | **55** |

Contraste com o chip velho (`E62508A0`), mesmo roteiro: `H_fora_dir=76 px`,
`V_fora_baixo=242 px`, 20 lados H e 34 lados V sem canto, 654 px de sobra.

## X9 — Reproduções com o chip que vai para a placa (`10C8FFF1`)

* **Precisão** (`mame_v37_prec.lua`, varredura de 1 px, Boxer jab × Boxer,
  golpe `HIT id1 vx49 rx39`, vítima `V1 id4 vx-13 rx12`, C=113):
  `M=+6`→20 hits, `+5`→21, `+4`→20, `+3`→21, `+2`→21, `+1`→21, **`M=0`→21**,
  **`M=−1`→0**, `−2…−6`→0. Hit iff `M ≥ 0` ⇒ caixas **inclusivas** ⇒ traço em
  cima de `L/R/T/B` (`GH_V37_INSET = 0`) e a borda desenhada é exatamente a
  linha onde o jogo registra o toque.
  *Obs. honesto:* a mesma sonda não calibra com chute
  (`V37_BTN="P1 Button 4/6"`) — limite da sonda (janela de "quadro ativo" em
  `PADRAO`), não da ROM.
* **Cores** (pixel a pixel, PNG do chip final): empurrão **264/264** px
  `(255,255,255)`; golpe **190/192** px `(255,34,68)` — os 2 px que faltam são
  o canto onde o branco cruza o vermelho.
* **Menu** (`v37m-*.log`): abas `TREINO/DUMMY/MISC`, MISC com
  `HUD=LIGADO/DESLIGADO` e `HITBOX=DESLIGADO/LIGADO`, cursor da aba sem dar
  volta, valor preservado ao fechar.
* **Reversal/ghost/stun** (`mame_v19_hk5.lua`): Q0=0 episódios (sem agarrão
  infinito ao aproximar), Q1=25 (frames_ON=128, len=467), Q2=31 (st=2,
  len=469), Q3/Q4/Q5=0 — idêntico ao validado no chip anterior.
* **Slowdown A/B** (`mame_v37_gate.lua`, VBlank por drop): chip novo com HITBOX
  **ligada** e painel ligado = `25,00 / 23,33 / 24,14 / 23,08`, idêntico ao chip
  novo com HITBOX desligada e ao chip anterior na mesma configuração; sem painel
  = `22,58 / 21,88 / 22,58 / 21,95`, idem. Desenhar caixa não custa quadros.

## X10 — Builds da rodada

`485E1538` (instrumentado) → `E62508A0` (V37 aprovada, com rabinho) →
`914EC5FC` (bugado: `%d7` consumido por `.v37_put` virava teto de laço) →
`C5A556D8` (laços + `*/`) → `17C55AAA` (laço alinhado + guarda em `OBJ_END`) →
**`10C8FFF1` = CHIP FINAL** (teto real 774 + duas passadas; payload 19888 B,
apêndice 9800 B, ROM3 `CBD630E9` e ROM4 `F7CD4133` inalteradas; build
determinístico: `cmp` com a cópia testada é byte a byte idêntico).

## Pendências anotadas (não feitas nesta rodada)

* Atingível (azul) — 3 entradas a mais por lutador, fora do orçamento da fila.
* Com o **painel do Boxer ligado** sobram ~39 registros por quadro: em quadros
  pesados (dois Boxer com hitbox ativa) a última caixa que não coube inteira
  fica de fora — nada é desenhado pela metade, e com o painel desligado cabem as
  quatro caixas. Recuperar isso exigiria encolher o próprio painel (113
  registros) ou achar um ponto de desenho posterior ao do jogo.
* Hurtbox completa, moldura de 2 px, variedades extras de reversão, itens
  restantes do script POF (backlog do usuário).

> Ver tambem V38_ESPEC.md (seis cores do FightCade/POF, 30/11).
