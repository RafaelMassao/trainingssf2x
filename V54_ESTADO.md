# V54 — estado desta tacada (06/12 01:28)

## O que a V53 provou (ver V51_NOTAS_SC2.md secoes 7 e 8)
* Camada de scroll 16x16 (SC2) NAO serve de overlay: ela e o fundo opaco do
  palco.  Nenhuma formula code->azulejo deu transparencia (corrida D).  A
  linha 'HUD na camada de scroll' esta MORTA.
* Lua nao escreve registrador CPS-A de forma util; payload 68k escreve.
* Marcadores assados em area VIRGEM do census: 0x1C0D8..0x1C0DB (roms_v53gfx).

## Dump da fila de objetos (ferramenta: comando 'qdump' / 'qdumpon N' no runner)
* Banco lido = 0x708000 (o 0x700000 le zero: escrita-only).
* Jogo sozinho: 183 registros vivos, indices 393..620 (runs contiguos
  393-502 = decoracao; 516-533; 537-542; 546-565; 591-620).
* HUD+HIT: 259..295 vivos. Os 80 registros das caixas ficam em 800..879
  (codes 0xc0d1/0xc120, colour 0x11/0x111/0x1011/0x2011) SEMPRE; os ~33 do
  painel aparecem em algumas amostras (294/295) e em outras nao (259/261).
* OBJ_FIRST = registro 621 = 0x701368 (banco A) / 0x709368 (banco B).
  Teto das caixas 0x701830 (registro 774) e pool 0x701900 (registro 800).

## ABLACAO (chip /tmp/chip_abl.bin CRC 3C599484, knob GH_V50_ABLK=1,
##  maquina em 0xFF7A20, medida por V38_ABL no mame_v48_engine4.lua;
##  oráculo: bash tools/v54_med.sh <tag> com V54_FASES="códigos de 5 dígitos")
bit0 font, bit1 painel, bit2 numeros, bit3 barras, bit4 caixas, bit5 banner.

| máscara | 00 | 10 (HUD) | 01 (HIT) | 11 |
|---|---|---|---|---|
| 0  | 41 | 44 | 46 | 53 |
| 2 (sem painel)  | 41 | 44 | 46 | 53 |
| 4 (sem números) | 41 | 44 | 46 | 54 |
| 8 (sem barras)  | 41 | 44 | 46 | 53 |
| 32 (sem banner) | 41 | 43 | 46 | 51 |
| 1 (sem font)    | 41 | MEDIÇÃO QUEBRADA (MED=-1, 5 quadros) |

* Fases com SKIP_PAL=1 e SKIP_DRAW=1 (V54_FASES="0000,1000,1010,1001"):
  TODAS do HUD marcaram 44.  Ou seja: pular o desenho do painel NAO devolve
  os 3 quadros.
* Controle (mesma fase repetida 4x): 0000 -> 41,41,41,41 e 1000 -> 43,44,44,45.
  A métrica é estável; o +3 é real e reproduzível.
* Contadores AZU (rec/til) do payload são IDÊNTICOS entre 00 e 10
  (rec=153, til=39168): o painel nao emite nada a mais nessa medição.
* Consequência: o +3 do HUD NAO vem do painel desenhado.  Vem de trabalho do
  68000 que roda sempre que HUD_ON=1, fora dos 6 corpos ablacionáveis:
  candidatos claros = caminho de entrada do gate (cmpi do personagem),
  save_context/restore_context, e clear_overlay_tail (que anda ~34 registros
  quando o HUD esta ligado -- PREV=34 contra PREV=0).  Proximo passo medido:
  ciclos de 68000 por quadro com HUD 0 x HUD 1 (comando 'cyc <tag>' instalado
  no runner; grava /tmp/cyc_<tag>.txt; precisa de ~240 quadros ANTES de parar).

## Ferramentas novas desta tacada
* tools/v53_shot.sh: roda jogo+foto com chip/rompath/comando.
* tools/v53_marker.py: agora assa em 0x1C0D8..0x1C0DB.
* tools/v53_sc2.inc (PATCH 53, GH_V53_SC2=1): LC|=4, VC|=4, SCROLL2 X/Y=0, com
  push/pop de %d0.  NAO usar para entrega: liga a camada e apaga o palco.
* tools/v54_med.sh: oráculo com fases configuráveis (V54_FASES).
* runner: comandos qdump/qdumpon/qdumpoff/cyc e correções (parser aceita
  argumento alfabético; pal_bright só escreve canetas 0x40..0x5F da SC2 =
  CPU 0x914080..0x9140BE; antes escrevia em PAL+L*32 e apagava o palco).

## Entregável
V49a continua: ROM10 CRC 881EF4A0, ROM3 4314153A em
delivery/v49a_rom10_cauda_delta.  Repo em e8bfc8d (push ok).

## CONCLUSÃO DA ABLAÇÃO (06/12 01:25) -- ONDE ESTÃO OS 3 QUADROS
* Nenhum corpo isolado devolve os 3 quadros: painel(bit1)=44, números(bit2)=44,
  barras(bit3)=44, banner(bit5)=43. SKIP_DRAW=1 e SKIP_PAL=1 tambem = 44.
* Os contadores do payload (rec/til) sao identicos entre 00 e 10 e o dump da
  fila mostra os 33 registros do painel presentes em POUCAS amostras (294/295
  de 41) -> os registros vivos acima de 620 somem; hoje o payload re-emite
  quase todo quadro e a EMISSAO (33..75 registros) e o preco, distribuido
  entre os corpos (nenhum sozinho fecha a conta).
* Logo: nao adianta mudar o INDICE alvo (canibalizar decoracao continua
  exigindo emissao por quadro) e nao adianta pular desenho.  O unico caminho
  de custo zero e o jogo PAGAR pela emissao: regravar registros que o proprio
  jogo ja emite todo quadro (digito de pontuacao, cronometro, icones de round)
  trocando apenas code/colour/palavra por registro = ~15 escritas de palavra,
  ordem de 150 ciclos.  Com isso o painel passa a existir de graca e a
  marcacao esperada e 41.
* Implementacao prevista (PATCH 54): tabela fixa de indices de UI por palco
  (medidos por qdump), escrita no mesmo ponto do gancho atual, sem loop de
  emissao novo.  Digitos 2/4/6/8/10/12 viram glifos assados no atlas; o
  rotulo vira parte do tile (sem registro extra).

## MODELO DE CUSTO (confirmado 06/12 01:33)
Custo ~ 0,07 quadro por REGISTRO por quadro (contenção da 68k na gfxram).
Painel hoje ~34 registros (underlay 10 inline + gh_v28_painel 6 + etiquetas 6
(Ja viraram 6 no PATCH 47) + digitos 6 + barras 2-4 + banner 14) -> +3.
Caixas = 80 registros -> +5.  Ablacao nao viu os +3 porque nenhum corpo
isolado passa de ~1 quadro (banner=1,2 medido; resto 0,4-0,9 cada).

## PATCH 54 -- PLACA ASSADA (objetivo: painel 34 -> ~11 registros)
1. Assar no atlas um bloco UNIFORME de xadrez: 16 colunas x 3 linhas (codes
   X..X+0x2f, pitch 0x10) com o mesmo padrao do azulejo virgem 0x1C0E2 / do
   nativo 0xF270.  Um registro com nx=15,ny=2 cobre 256x48 px; 2 registros
   cobrem o painel inteiro (x 24..376).  Fundo: 16 registros -> 2.
2. Assar as palavras GRAVANDO e TOCANDO como 4 azulejos cada (glifos
   existentes, recortados tile a tile) -> banner 14 -> 2 registros.
3. Manter digitos (6) e barras (2-4): sao a unica parte dinamica do painel.
Total prevista: ~11 registros/quadro -> MED 41 (ou 42 no pior caso).
Depois: mesma tecnica para as caixas (80 -> ~14) para HIT=41.
Ferramentas: tools/gfx_bake.py (bake_tiles, TILE_BYTES=0x80, unshuffle_region),
tools/gfx_atlas.py, tools/v45_atlas.json, arvore roms_v51gfx/roms_v53gfx.

## LOCALIZADO (06/12 01:59) -- custo das CAIXAS, medido com as flags certas
As flags GH_V40_SKIP_PAL / GH_V40_SKIP_DRAW sao do MODULO DAS CAIXAS (v37),
nao do painel.  Por isso a tentativa anterior (fase 1010/1000) nao mexeu no
numero do HUD: ela desligava trabalho que nem roda quando HIT=0.
Chip /tmp/chip_v55lean.bin (MIR=0 + GH_V40_LEAN=1 + PATCH 55), CRC ROM10
D2BA1E38, ROM3 CBD630E9 intacta, hook 0x382794 preservado.  Oraculo:
V54_FASES="0000,0100,0110,0101,0111" (digito1=HUD, digito2=HIT,
digito3=SKIP_PAL, digito4=SKIP_DRAW):

  0000 = 41   nada ligado                     (baseline)
  0100 = 46   so HIT                          (+5)
  0110 = 45   HIT + pula varredura de paleta  (paleta custa 1)
  0101 = 42   HIT + pula geometria+escrita    (geometria+escrita custam 4)
  0111 = 41   HIT + pula as duas coisas       => ZERO, prova o teto

Ou seja: o +5 das caixas esta INTEIRO em (1) varredura de paleta .v38_pal e
(2) calculo de geometria + escrita dos registros.  NAO esta no espelhamento
de banco: com MIR=0 caem 80 registros e 14336 tiles por quadro e o MED de
01 nao se move (46 -> 46).  Escrita bruta em gfxram, portanto, e barata; o
caro e o CALCULO por azulejo.

## O QUE FALTA MEDIR (proximo passo exato)
O +3 do HUD nao foi localizado porque falta um par de flags analogas para o
CAMINHO DO PAINEL (hoje os bits 1/2/3 pulam gh_v28_painel, os digitos e as
barras e cada um sozinho nao devolve quadro inteiro; os blocos inline de
underlay (10 registros, .rept em draw_boxer_hud_fast_v7) e de etiquetas
(6 registros, PATCH 47) NAO tem bit nenhum).  Passo: bit6 = pula underlay+
etiquetas juntos, bit7 = pula o corpo inteiro depois do gate.  Se bit7 der
41, o +3 e a soma dos corpos e a unica saida e reduzir azulejos por corpo
(placa assada); se bit7 continuar 44, o +3 esta fora do corpo (gate/contexto)
e ai a saida e baratear o caminho de entrada.

## NOTA SOBRE O PATCH 55 (ja no catalog, ligado por padrao)
Trocada a validacao da cache do bitmap de paleta nativa: ela era indexada pelo
banco ativo, que alterna todo quadro, entao a varredura dupla das duas banks
errava a cache 100% dos quadros.  Agora vale enquanto FONT_MASK_VALID estiver
1 (o proprio codigo limpa ao mudar pagina de paleta ou ao ver assinatura RGB
diferente).  Medido: nao muda o resultado (41/44/46/51) -- ou seja, a
varredura nao era o gargalo; fica por corretude (menos trabalho por quadro) e
por custo zero.  GH_V55_TICK=0 desliga.

## ENTREGAVEL
Continua V49a (ROM10 881EF4A0, ROM3 4314153A) em
delivery/v49a_rom10_cauda_delta.  Nenhuma ROM nova enviada: nada ainda bate
41 com HUD ou HIT ligados.
