# ESTADO V81 - 2026-12-07 (gravado as 03:08, logo apos a prova visual da ablacao)

Projeto: rom hack de treino Super Street Fighter II X, set `ssf2xjr1d` (Avalaunch/Phoenix,
driver MAME `dead_cps2`). Codigo em `/home/ubuntu/work/ssf2x_analysis`, git em
`/home/ubuntu/trainingssf2x` (push ok; ultimos commits: `b319cb7` V78, depois V79/V80/V81
desta rodada). Sandbox `sandbox:root:4gT7NVWRjgfzprGWR94nGN`, sessao exec `default-6`,
MAME 0.264 em `/usr/games/mame`, Xvfb `:83`.

## ENTREGA VIGENTE (nao mudou)
- EPROM 10: `/home/ubuntu/work/ssf2x_analysis/delivery/v49a_rom10_cauda_delta/ssf2xjdi_training.10`
  CRC32 `881EF4A0`. Soquete 10 da placa / pasta `ssf2xjr1d` no MAME.
- ROM 3 (hook): CRC `CBD630E9`, `0x782A0 -> jmp 0x382794`. NAO precisa regravar.
- Graficos do kit: sfx.21m `B2146802`, 23m `0C755DA1`, 25m `2E40BD33`, 27m `F51C5F19`,
  zip `645F880B`. NAO precisa regravar.
- Nada desta rodada virou ROM: os builds alternativos mediram o MESMO que a V49a.

## FATOS NOVOS VERIFICADOS (com instrumento funcionando)

1. Fila de objetos da CPS-2 tem DOIS bancos: `0x700000` e `0x708000` (troca por `0x8040E0`).
   Ler so `0x700000` devolve tudo zero (banco inativo). Banco ativo deste set = `0x708000`.
2. Formato do registro (8 bytes, conferido no dump e identico ao que nosso V67 escreve):
   word0 = x com prefixo 0xE000 (bits altos = tamanho/flip), word1 = y, word2 = code do tile
   (ex. `0x7EA4`, `0xE8C5`), word3 = attr/paleta. Amostra real: `e03f 004f 7ea5 001f`.
3. Ablacao implementada no runner (`v80_abl`, chamada dentro de `emu.register_frame_done`),
   modo lido de `/tmp/ssf2x.abl` no boot (para o oraculo nao precisar de encanamento).
   Classes: topo `y<0x50`; hud `y<0x80 e code nibble alto 7`; cod7 `code nibble alto 7`;
   meio `0x50<=y<0xC0`; chao `y>=0xC0`; codeE `nibble alto E ou F`.
   Zerar registro = escrever `0000 / 0100 / 0000 / 0000`.
4. Contagem correta (log `/tmp/ssf2x.abl.log`, so durante a luta): no modo `meio`,
   `vivos=297`, `z=101..103` por quadro, `maxz=161`. Ou seja a ablação mexe em mais da
   metade da fila.
5. PROVA VISUAL (`/tmp/v81meio.png`, HUD=1 caixas=1, modo meio): painel do Boxer inteiro
   legivel (G.STRAIGHT 2 STRAIGHT 2 / G.UPPER 2 UPPER DASH 2 / HEADBUTT 0 SUPER 2 / 0/50 0),
   caixas azuis, verdes e brancas dos dois lutadores desenhadas certinho, e os CORPOS dos
   lutadores sumiram (sobraram so as botas e as sombras), porque a classe `meio` tambem
   pega sprite de personagem. Logo a ablação tem efeito real de pixel.
6. RESULTADO DECISIVO e NEGATIVO: com ate 161 registros nativos mortos POR QUADRO,
   `MED` nao se moveu em classe nenhuma: `0000 MED=41 rec=153` e `1100 MED=55 rec=244`
   identicos em off/topo/hud/cod7/meio/chao/codeE. Conclusao: **o numero de objetos na
   fila nao e o que custar quadro**; a alavanca "cortar item nativo para liberar tempo",
   que estava na lista, esta desmentida com numero. NAO repetir essa ablação atras de ganho.
   (Nota: `rec` nao caiu porque a metrica amostra antes do nosso zero no frame_done; o
   numero que importa e `MED`.)

## PENDENCIA DE ARVORE (importante para nao mentir em comparativo)
- As 01:11 desta sessao, `chip_v49a` na tag `v55` (roms_v55gfx) mediu `41/44/46/53`
  com `rec 153/186/289/322`. Depois de eu copiar zip+4 EPROMs do kit por cima da arvore,
  o MESMO chip mede `41/.../55` com `rec 153/186/244` (assinatura de atlas). Os dois
  numeros nao podem estar certos ao mesmo tempo: a arvore `qa_v20_tree/roms_v55gfx`
  agora carrega arte com atlas (o zip do delivery parece trazer EPROMs de graficos ja
  assadas, apesar do CRC esperado `645F880B`).
- `crc32` NAO existe no PATH deste sandbox (erro visto). Usar python para checar CRC:
  `python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" ARQ`
- Antes de qualquer proxima comparacao: imprimir CRC dos 4 EPROMs + zip da arvore e bater
  contra os valores do kit listados acima. Se divergir, nao comparar; refazer arvore.

## PROXIMA ETAPA JA PLANEJADA (executar nesta ordem)
1. Gate de CRC da arvore (python acima). Decidir a arvore de referencia e o baseline
   esperado: sem nada = 41, HUD = 44, caixas = 46, dois = 53 (kit puro) OU 45/55 (com
   atlas). Registrar qual assinaturado que se esta medindo.
2. Varredura do unico knob que ja mostrou ir na direcao certa: blocos largos nas caixas.
   Compilar e medir na MESMA arvore, com o gate de CRC feito:
   `bash tools/v49_build.sh 0 /tmp/chip_blk1.bin 1 1 0`
   `bash tools/v49_build.sh 0 /tmp/chip_blk4.bin 4 1 0`
   `bash tools/v49_build.sh 0 /tmp/chip_blk8.bin 8 1 0`
   `V51_CHIP=/tmp/chip_blkX.bin V54_FASES="0000,0100,1100" timeout 900 bash tools/v54_med.sh "v55#blkX"`
   (V49a foi compilada com `bash tools/v49_build.sh 0 saida 1 1 1` = MIR 0, BLK 1, TAIL 1, PG9 1;
   `v49_build.sh` tem trap que restaura boxes/hud/master/delivery na saida. Knobs GH_V66_PAD
   devem ficar DESLIGADOS para nao mexer o hook 0x382794.)
3. Se cair `rec` E `MED` de verdade: fotografar (`tools/v53_shot.sh`) com caixas ligadas em
   golpe real e verificar as 6 cores (hitbox vermelha, hurtbox azul, colide verde, grab cho
   branca, grab ar preta, alcance amarela s6 com agarrao ativo) e o desenho da borda real
   para dentro, linhas de 1 a 2 px.
4. Gate de entrega antes de mandar ROM: `bash tools/qa_v47_battery.sh`, FLICK 0/140,
   STRESS 4000q VIVO, resets=0, e print real via `bash tools/jogo.sh` com P2 atacando
   (P2 imobilizado nao vale). Parar MAME com `bash tools/jogo.sh parar` (pkill bloqueado).
5. Entregar por link Markdown de caminho absoluto (nunca Git), so as ROMs mudadas + onde
   instalar. NAO compactar o kit de ~100 MB.

## ARMADILHAS JA PAGAS (nao refazer)
- Runner: o ramo de comando desconhecido precisa ficar NO FIM da cadeia de elseif (bug V63b
  engolia hud/hit/sc2*/qdump/vc/lc/persist/regs). stdout do MAME nao chega ao harness:
  sonda tem que escrever arquivo em /tmp.
- `prog:install_write_handler` nao existe no Lua do MAME 0.264; `machine.time:periodic`
  tambem nao. Usar `emu.register_frame_done` (ja existe no runner, ~linha 891).
- Registros CPS-A/CPS-B e a regiao de paleta `0x914000` sao so-escrita: ler devolve lixo
  (`0x804166`->ffff, `0x804122`->0000, paleta->0000). Copiar linha de paleta lendo `0x914000`
  copia ZEROS.
- Camada 16x16 (scroll2) fechada por 7 configuracoes independentes: base correta do driver e
  `0x804104 = 0x90c0` (=> 0x90C000, porque base = registrador*256 em endereco de CPU),
  habilitacao = mascara CPS-B AND bit2 do `video control 0x804122`, janela de code do PAL
  4000..6FFF varrida com 640 amostras: nada. Driver `dead_cps2` nao tem PAL dumpado.
- Camadas de estrelas (`m_stars_enabled`, mascaras 0x30, cps1_v.cpp:2334) = UNICA hipotese
  de camada nunca testada.
- Conteudo nao custa, alcance custa: zerar as 47 etiquetas (`GH_V64_LAB`), zerar a grade do
  underlay (`GH_V63_TXT`), fonte x16, varredura `clear_overlay_tail` x4 = 0 quadro.
- Glifo da fonte: regiao `0x10000 + (code & 0x7FFF)` (ex. `0x8047` -> `0x10047`). Ler `0x8047`
  cru devolve arte de personagem (foi o "pedaco de gente no HUD"). Nunca assar dentro do
  atlas: `0x1C094`, `0x1C0B4`, `0x1C0C2`, `0x1C0D1`. Runs livres no kit: `1C000-07`,
  `1C00E-17`, `1C01F-28`, `1C02F-38`, `1C085-91`, `1C09A-A0`, `1C0C5-CF`, `1C0E1-E7`.
- O MAME da arvore le os EPROMs de DENTRO do `ssf2xjr1d.zip`; arquivos soltos serao ignorados.
- Knobs do construtor que so valem com `GH_V65_MODE=amp|win` dentro do `if` do construtor:
  cuidado, `GH_V65_MODE` e sonda que apaga o texto de proposito.

## BACKLOG DO USUARIO (nao implementar sem pedido)
moldura nx=2/ny=2; mais variedades de reversao; painel solido sem emendas; itens do script
POF; caixas nao desenham em 1P vs CPU; caixas suprimidas quando o menu abre; mancha escura
no ombro/bbraco do P1 nas fotos.

## REGRAS DE OURO DO USUARIO (vigentes)
delay zero validado em cenario real; nada de ROM sem passar no gate; nao entregar relatorio
parcial, continuar ate concluir; agir sem perguntar; pode mexer em qualquer EPROM; entregar
por link absoluto com local de install; manter V39-like (sem flicker, sem escurecer, sem
reset); nao refazer o que ja foi validado nem gastar tokens em sonda negativa conhecida.

## RODADA V82 (03:11-03:18) - gate de CRC passou, BLK e inerte, PG e a alavanca viva

### Gate de arvore (agora confiavel)
`qa_v20_tree/roms_v55gfx`, `delivery/v49a_rom10_cauda_delta/` e a referencia do kit batem
identicos: `sfx.21m B2146802 / sfx.23m 0C755DA1 / sfx.25m 2E40BD33 / sfx.27m F51C5F19 /
ssf2xjr1d.zip 645F880B`. A arvore medida E o kit. A deriva procurada nao estava nos EPROMs.

### Medicoes na arvore verificada (ordem de fases 0000,0100,1100)
| chip | knobs | CRC ROM10 | 00 | 01 | 11 | rec 00/01/11 |
|---|---|---|---|---|---|---|
| chip_v49a (entrega) | MIR0 BLK1 TAIL1 PG1 | 881EF4A0 | 41 | 45 | 55 | 153 / 233 / 244 |
| chip_blk1 | MIR0 BLK1 TAIL1 PG0 | D5AF5DF5 | 41 | 46 | 51 | 153 / 233 / 266 |
| chip_blk4 | MIR0 BLK4 TAIL1 PG0 | 88878F84 | 41 | 46 | 51 | identico |
| chip_blk8 | MIR0 BLK8 TAIL1 PG0 | 32B3B9C1 | 41 | 46 | 51 | identico |

1. **GH_V40_BLK e knob inerte**: CRC muda, seis metricas nao mudam. Nao reabrir.
2. **GH_V49_PG mexe o MED**: PG=0 derruba a fase 11 de 55 para 51 (-4) e sobe a 01 de 45 para
   46, com rec subindo de 244 para 266. Contraintuitivo (desenhar todo quadro deveria custar
   mais) e a tabela historica (`docs/V49_NOTAS_BANCADA.md:104-112)` diz o contrario, entao pode
   ser ruido de ESTADO. Pareado em duas repeticoes: `tools/v82_ab.sh`, saida `/tmp/v82_ab.txt`.
3. **Baseline correto do kit hoje**: `00=41, 10=44, 01=45, 11=55`, `rec=153/186/233/244`.
   Comparar sempre contra estes numeros, nunca contra o 41/44/46/53 antigo.

### Hipoteses historicas ja encerradas (ler antes de reabrir)
- `GH_V40_LEAN=1`: 106 -> 58 ciclos/azulejo no papel, zero ganho medido; linhas de caixa tem
  2 a 8 azulejos e a montagem fora do laco come o desconto (`docs/V40_NOTAS.md` 12.2). Fica 0.
- `GH_V49_FONTC=1` desliga o guarda (rec volta a 186), reprovado por medida
  (`docs/V49_NOTAS_BANCADA.md:122`).
- Tilemap do painel, carimbo NOST, desenho duplo, marcador de fim de lista: mortos.
- O MAME nao permite ler a RAM de objetos (mapa sem handler de leitura): fidelidade de
  azulejo so se confere por screenshot (`docs/V40_NOTAS.md` 12.3).
- Armadilha do oraculo: o PREFIXO da tag escolhe o rompath (`tools/v54_med.sh:38-46`); tag que
  nao comeca com `stock|v51gfx|v49a|v55|v72|v73` nao roda nada e o FEITO vem vazio.

## V83 - A ESCRITA NAO CUSTA NADA; O CALCULO ANTES DELA Custa (03:51, sonda PWRITE)

Sonda: macro `PWRITE` em `tools/v37_boxes.inc`, atras de `GH_V83_PROBE` (default 0, com
0 o chip sai byte a byte igual ao da entrega: CRC `D5AF5DF5` reproduzido ✓✓). A sonda abla
**somente a escrita dos dois longs** de cada aresta `.v46_hline`/`.v46_vline` (8 sitios),
mantendo o cursor do pool avancando igual - geometria, passadas, paleta, sombra e cauda
rodam identicos. O byte fica em `0xFF7D10` (janela livre) e o oraculo pokea por
`V38_NOWRITE` em `reversal_impl/mame_v48_engine4.lua`.

Medida na arvore verificada do kit, mesmo chip, mesma ordem de fases:

| modo | 00 | 10 | 01 | 11 | rec 00/10/01/11 |
|---|---|---|---|---|---|
| NOWRITE=0 (escrevendo) | 41 | 44 | 46 | 54 | 153 / 186 / 233 / 266 |
| NOWRITE=1 (sem escrever) | 41 | 44 | **46** | **54** | 153 / 186 / **153** / **186** |

`rec` cai exatamente os 80 registros das caixas (233 -> 153 ✓✓ prova de que a ablacao
rodou), e `MED` nao se move **um quadro sequer**. Primeira sonda tambem passou no WREC
(caminho que as arestas assadas NAO usam) e por isso nao mudou nada - armadilha registrada.

Consequencia direta: os +7 das caixas estao no CALCULO anterior a escrita (tabelas de
caixa dos lutadores, cinco passadas por lutador, clamp, aritmetica de nx/ny), nao na
emissao. Isso tambem explica porque `GH_V40_BLK` (mudar azulejos por registro) e inerte:
mudar o numero de escritas nao muda nada.

## ENTREGA V83 (feita, validada)
`delivery/v83_rom10_pg0/ssf2xjdi_training.10`, CRC `D5AF5DF5` = build
`v49_build.sh 0 out 1 1 0` (MIR0 BLK1 TAIL1 **PG0**). Muda so a ROM10; ROM3 `CBD630E9`
(hook `0x782A0 -> 0x382794`) e os 4 EPROMs de graficos seguem os do kit.
Ganho: fase 11 de **55 para 51** (-4), medido duas vezes para cada chip, com o outro no
meio, mesma arvore com CRC conferido. Fases 00/10/01 identicas (41/44/46).
Validacao: bateria V47 inteira (stress 4000q VIVO, maxstuck 0, resets 0, ghost VIVO, menu
sem saida de estado) + `tools/v83_flick_real.sh` (20 fotos com P1 e P2 trocando golpe em
video real): flicker 0 (max delta 6,6 contra limiar 12), brilho 135,1 -> 135,6, 20 amostras
com `estado=000a`.

## PROXIMA ETAPA (onde o trabalho continua, com a descoberta em cima)
A escrita de registros vale zero ✓✓, entao o alvo agora e o CALCULO das caixas. Roteiro:
1. Sondar a linearidade por lutador: knob que desenha so o P1 na passada (2 linhas no laco
   de passadas de `gh_v37_boxes_v37`, por volta da linha 660 de tools/v37_boxes.inc, onde
   GH_V40_SLOT e zerado por quadro). Se fase 01 cair de 46 para ~43,5, o custo e ~550
   ciclos por retangulo (10 retangulos por quadro).
2. Dentro de um retangulo, ablar em dois pontos com knobs novos no mesmo espirito da PWRITE:
   (a) troca da leitura das tabelas de caixa do lutador por coordenadas constantes (mantem
   desenho); (b) pula as quatro chamadas `.v46_hline/.v46_vline` e mantem so o pre-calculo
   atomico de `.v37_rect`. A diferenga diz se o preco esta na leitura das tabelas ou na
   aritmetica de aresta.
3. So depois de saber onde esta, decidir entre: enxugar aritmetica (ganho possivel ~2
   quadros), reduzir a quantidade de tipos de caixa calculados por quadro (round robin
   real, com atraso de N quadros para os tipos frios - precisa do aval do Massao porque
   mexe em precisao), ou mover o calculo para dentro de uma rotina chamada pelo desenho do
   proprio jogo (aproveitar trabalho que o 68000 ja faz).
Nota de higiene: `GH_V83_PROBE` fica 0 no fonte; com 0 o build reproduz o chip da entrega
byte a byte (D5AF5DF5). Nao subir probe=1 para dentro do kit por acidente.
