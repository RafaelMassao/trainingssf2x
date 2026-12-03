# V43 - VEREDITO: IMPLEMENTADA, MEDIDA, REJEITADA (revertida em 03/12 03h35)

**Por que nao ficou.** A fila de objetos NAO persiste: o motor limpa a area da fila a cada
quadro. Medido com `reversal_impl/mame_v43_persist.lua` (leitura no FIM do quadro):
na V42 o rec621 do banco A (0x701368) = 00000000 e o do banco B (0x709368) =
e0580058/f2700109 (o banco B e o que aparece); na V43, ao parar de regravar os 75 registros
fixos, **os dois bancos ficaram zerados** (n=60..300). Ou seja: bloco estatico = painel apagado.
Sintoma na tela: sobravam numeros e barras, sumiam moldura, tarja e etiquetas
(`vid/v43_painel_p01_v42topo.png`, `vid/v43_painel_p06_v42topo.png`).

**O que a V43 provou de util.** (1) O mecanismo de sentinela funcionou: GH_V43_CLEAN=1
estavel, PREV=113, PAL=0x1d, invalidacao correta no HUD off->on. (2) O ganho de custo era real
(MED 40/43/46/51 vs V42 41/44/46/53, flicker 0/140) - mas vem de **menos registros escritos**,
e isso da para obter sem pular reemissao: blocos nx=2/ny=2 na moldura e nos tracos das caixas.
(3) Fato novo e obrigatorio: `lea rotulo,%a0` monta como PC-relativo curto (**4 bytes**), entao
`.rept 10` = 124 bytes e `.rept 53` = 746; forro simetrico do patch = **60 e 371 nops**.

**Regra permanente (nae negociar mais):** o que nos desenhamos vai SEMPRE para os dois bancos,
TODO quadro. Performance so pode vir de reduzir o NUMERO de registros por quadro.

**Reversao provada:** `bash tools/v40_build.sh 0 /tmp/chip_v43rev.bin 1 0 0 0` -> CRC32 51D96FAA,
md5 d255b326fb5a8d6b5bc8d0672e2b7548, **0 bytes diferentes** do `/tmp/chip_v42.bin` da entrega.
Detalhes completos em `reversal_impl/V40_NOTAS.md` PARTE 24/25.

---

# V43 - PAINEL EM BLOCO FIXO (reescrita pedida pelo Massao em 02/12 11:42)

## Estado de entrega hoje
- V42 = ROM10 CRC 51D96FAA, md5 d255b326fb5a8d6b5bc8d0672e2b7548
  delivery/v42_rom10_painel_espelhado/ssf2xjdi_training.10 (slot 10)
  ROM3 sfxjd.03c CBD630E9 / ROM4 sfxjd.04a F7CD4133 inalteradas.
  flicker 0/140 | MED 41/44/46/53 | palco min 121,6 | stress 4001 VIVO | menu VIVO
- V41 = CRC 5D0ABC8B (V39 + laco curto de limpeza) 41? nao: MED 40/44/47/59, 0 flicker
- V39 = CRC A3D0B23B (base boa) MED 40/44/49/60, 0 flicker
- ROM da outra IA = CRC 09379FCD = V39 + 131 bytes no corpo de gh_v37_trim (0x50BE..0x5148):
  lacos viram 4x move.l %d0,(An)+ + dbra, resto NOP. Nada no HUD/menu. 0 flicker.
- Regra criada na V42 (ja aplicada no fonte): o que nos desenhamos vai SEMPRE para os
  dois bancos (.gh_v21_solid e gh_v28_painel sem .if GH_V40_MIR). MIR so para as caixas.

## Composicao do painel (113 registros/quadro, todos NO TOPO da fila, record 621 = 0x701368)
fonte: relatorio do subagente sobre tools/build_training_avalaunch_v11_catalog.py
- 12  gh_v28_painel (v21_hud_stun.inc:758)        -> records 621..632  ESTATICOS
- 10  fast_hud_underlay_v7 (.rept no asm base)    -> records 633..642  ESTATICOS
- 53  fast_hud_labels_v7 (.rept FAST_HUD_LABEL_COUNT_V7) -> 643..695   ESTATICOS
      (word3 = %a4 = linha de paleta branca alocada em runtime; precisa entrar na assinatura)
- 6..12 digitos das cargas (fast_decimal_state_v7 -> 1 rec; draw_decimal_state_v5 -> 2)
                                                     -> 696..701/707   DINAMICO
- 24  gh_v21_bars_v21 (2 barras x V21_SEG=12)      -> depois          DINAMICO (ocioso ~estatico)
- 5  texto da 3a linha das barras                   ->                DINAMICO
- 3  divisa 0xF2A8/attr 0x0009 (dentro de gh_v21_bars) -> ate rec 733 ESTATICO
- clear_overlay_tail varre [cursor, OBJ_END=0x701900=rec 800) nos dois bancos DEPOIS
  -> NAO alcanca 621..733 enquanto o cursor estiver la => bloco fixo sobrevive
- banner do ghost mora em bloco fixo GH_BN_BLOCK 0x00701830 (rec 774) -> nao colide
- pool das caixas: GH_V38_LOW 0x701900 (rec 800), teto 0x702000, PLOW medido 136

## Quem apaga a cabeca da fila (=> precisa invalidar o bloco)
1. gh_v37_trim_v37 (v37_boxes.inc:1722) com GH_V40_TSWEEP=1: varre os 179 registros
   desde OBJ_FIRST no caminho banner-only (sem painel). INVALIDAR aqui.
2. gh_v37_menotail_v37 (v37_boxes.inc:1778) / caminho do menu: desenha desde OBJ_FIRST.
   INVALIDAR aqui.
3. Primeiro quadro: GH_V37_PREV=179 pre-carregado (v37_boxes.inc:435). INVALIDAR.
4. saida com HUD desligado (.v37_saida_off) -> o painel nao e reemitido; INVALIDAR ao
   religar (sentinela zero em HUD_ON 0->1).

## Ganhos medidos que justificam
- custo do painel hoje: MED fase 10 = 44 vs 41 limpo (+3 quadros). 78 de 113 registros
  sao estaticos => alvo ~1 quadro de custo e PREV caindo de 113 para ~35 nos quadros
  sem mudanca. Nao mover NADA de endereco: hook 0x382794 e as 6 ancoras FIXED
  (0x380000/0x380BB2/0x380C04/0x380C1E/0x380C38/0x380C56) e payload 18098 B.

## Como implementar (passo a passo)
A. Novo include tools/v43_static.inc com:
   - GH_V43_DIRTY (byte em RAM livre, ex. 0x00ff7f40) e assinatura GH_V43_SIG (3 longs
     em 0x00ff7f44: entradas + %a4/FONT_DRAW_WORD + estado)
   - gh_v43_band: 12 estaticos (mesmo corpo de gh_v28_painel) nos dois bancos
   - gh_v43_back: 10 estaticos do underlay (tabela de dados lida por pointer)
   - gh_v43_labels: 53 etiquetas
   Regra de cada uma: se DIRTY=0 e assinatura igual => apenas avanca %a1 (e %a3 quando
   o chamador usa banco B) sem escrever; senao escreve nos DOIS bancos e atualiza a
   assinatura. Ao final das tres, DIRTY fica 0.
B. Na builder, trocar os dois blocos `.rept` (underlay e labels) por `bsr.w` nas rotinas
   novas + NOP para manter o MESMO numero de bytes (a builder asserta o hook; conferir
   payload e 0x382794 depois do build).
C. Em v37_boxes.inc: zerar GH_V43_DIRTY em (1) gh_v37_trim_v37, (2) gh_v37_menotail_v37,
   (3) pre-carga do primeiro quadro, (4) .v37_saida_off / transicao de HUD_ON.
D. Manter digitos, barras e texto da 3a linha emitindo todo quadro (como hoje).

## Validacao obrigatoria antes de entregar qualquer ROM
python3 reversal_impl/... cintos: mame_v40_flick.lua (flash deve ser 0/140),
mame_v40_engine3.lua (V38_FASES=00,10,01,11 V38_NF=600; MED nao pode PIORAR que 41/44/46/53),
mame_v40_stress.lua (4001 quadros VIVO fora=0), mame_v40_repro.lua (resets=0),
mame_v40_boxes.lua (PLOW>0 caixas desenhando), mame_v40_dark.lua (palco min > 118).
Comparar tambem uma foto do painel (mesma moldura/padrão) contra fk_v42.
Rodar MAME: cd qa_v20_tree; export V37_CHIP=... V38_TAG=... V38_CAM=/abs;
 /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" ...
