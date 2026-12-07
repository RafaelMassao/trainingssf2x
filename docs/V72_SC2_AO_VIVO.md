# V72 - SC2 ao vivo: o que foi provado, o que caiu por terra

Data: 2026-12-07 (sessao ssf2xjr1d / avalaunch). Tudo aqui foi medido neste
sandbox com MAME 0.264, Xvfb :83, arvore `qa_v20_tree/roms_v55gfx` (= estado
exato do kit entregue; CRCs abaixo).

## 1. BUG DO RUNNER invalidou sondas inteiras (corrigido)

`reversal_impl/mame_v51_play.lua`, despachante de comandos lidos de
`/tmp/ssf2x.key`:

```
if cmd and MAP[cmd] then press(...)
elseif cmd ~= nil and (MAP == nil or MAP[cmd] == nil) then
    flag('/tmp/ssf2x.cmd_unknown.'..tostring(cmd))   -- <<<< RAMO QUE ENGOLIA TUDO
elseif cmd == 'soltar' then ...
elseif cmd == 'hud'   then ...
```

Como era uma cadeia de `elseif`, o ramo "desconhecido" e verdadeiro para QUALQUER
comando que nao seja input mapeado, entao **hud, hit, sc2, sc2mos, sc2dig,
sc2probe, sc2find, sc2ok, palok, sc2atlas, qdump, qwr, vc, lc, persist, regs,
rowtbl, cyc** nunca executaram. O "mosaico SC2 nao apareceu" que registrei antes
deste conserto **nao media nada**: nenhuma celula tinha sido pintada.

Conserto aplicado: o ramo do flag foi movido para o **fim** da cadeia (agora `else`
de verdade, com comentario V63b). Consequencia practice: o que estava em
`docs/V49_NOTAS_BANCADA.md` S8 como "prova de que a SC2 e desenhada" era leitura de
fonte + render offline, **nunca foto ao vivo**. Nao confiar em conclusoes antigas
que dependem de comando do runner sem reconstruir o teste.

## 2. Medidas reais (depois do conserto, comando `sc2diag`)

Resultado de `/tmp/ssf2x.sc2diag.txt` numa luta parada (P1 vs P2, HUD off):

```
ANTES  c(2,3)=2000/0000  c(11,3)=2000/0000  c(2,5)=2000/0000
DEPOIS c(2,3)=0580/0009  c(11,3)=0580/0009  c(2,5)=3811/0009
layerctrl(804166)=ffff videoctrl(804122)=0000 sc2x=0000 sc2y=0000
pal: linha09=0000 linha49=0000  (0x914000 + L*32)
```

Achados, cada um com consequencia:

* **A area visivel da SC2 esta em branco** (`code 0x2000`, `attr 0`): o jogo NAO
  reconstr6i as celulas visiveis. As nossas escritas **permanecem** (conferido 10
  quadros depois). Ou seja, nao ha "dono da camada" brigando com a gente - o
  obstaculo nao e temporizacao.
* **Registros CPS-A sao so-escrita**: ler `0x804166` devolve `ffff` e `0x804122`
  devolve `0000`. Todo trabalho anterior que "leu" o layer control para concluir
  `0x12CE` (SC2 ligada) leu do binario da ROM, nao do hardware. Nao se pode
  inspecionar; tem que se **escrever** para testar.
* **A regiao de paleta `0x914000` tambem e so-escrita** (ler devolve 0000). Isto
  destr6i a tecnica usada nos spikes V51/V53 (`pal_fix`): copiar a linha L para
  L+0x40 lendo `0x914000` significa copiar **zeros** - painel pintado com canetas
  todas pretas sobre fundo preto, invisivel por construcao. E provavelmente por
  isso nenhum spike de cor funcionou.
* Codigo calibrado `0x0580` (arte do ceu, usada na SC3 pelo jogo) aceita passo
  1024 bytes; `0x3811` = atlas `0x1C088 / 8`. Ambos escritos, ambos persistem.

## 3. `sc2glow` - paleta escrita direto, sem ler

Comando novo no runner: escreve `0x0fff` nas canetas 1..15 da linha `0x49` e
`0xfff0` na linha `0x40` (caneta 0 = vazada), forca `cps1_build_palette`
reescrevendo `0x80410A`, zera scroll2 (`0x804110/0x804112`) e pinta 12 celulas
`0x0580` nas linhas de tela row 3 e row 7. Celas conferidas por readback
(`/tmp/ssf2x.sc2glow.txt`: `c(2,3)=0580/0009 c(2,7)=0580/0000`).

**Foto: nada visivel** (`/tmp/v72glow.png`, identica ao stock). Com escrita
confirmada, paleta confirmada e sem dono na camada, a SC2 **ainda assim nao
aparece**.

## 4. Veredito e proximo passo (e nao e implementar o painel)

Nao declarar a SC2 viavel. Hip6teses que faltam eliminar, por ordem de custo:

1. **Layer control escrito por nos.** Testar `0x804166 = 0x12CE`, `0x12C2`,
   `0x09CE` (e o par de scroll) a partir do Lua, porque leitura nao vale: só
   escrevendo sabemos se a camada esta desligada pelo jogo. Comando `sc2lc` no
   runner faz isso.
2. **Alvo errado da escrita.** Confirmar que `prog:write_u16(0x904000+...)` cai na
   mesma `shared_ram` que o tilemap1 do `cps2.cpp` le (pode ser que o driver CPS-2
   use outra janela para a camada 16x16). Um `qdump`/readback nao prova isso -
   precisa comparar com o que o renderizador ve (ex.: espiaria `machine.memory`
   `gfxbank`/`tilemap` ou o dump de videoram do proprio MAME).
3. **Grupo/prioridade.** O `attr` tem bits de grupo (`(attr & 0x180) >> 7`); sem
   grupo ou com grupo 2 a celula pode cair atras da SC3 do cenario.

S6 com (1) ou (2) resolvidos e uma foto mostrando a faixa e que a escrita do
painel em 68k faz sentido. Enquanto isso, o painel continua na lista de objetos.

## 5. Ganhos JA medidos para reduzir o banco (independem da SC2)

| build | 00 | 10 HUD | 01 caixas | 11 tudo | rec 00/10/01/11 | CRC ROM10 |
|---|---|---|---|---|---|---|
| V49a na arvore do kit | 41 | 44 | 46 | 53 | 153/186/289/322 | `881EF4A0` (entrega) |
| V49a na arvore com atlas | 41 | 44 | 45 | 55 | 153/186/233/244 | `881EF4A0` |
| faixas assadas (`MIR=0`) | 40 | 43 | 46 | **51** | 161/194/241/274 | `D5AF5DF5` |
| corte do lacar 53->6 + blocos | 41 | 44 | 46 | **51** | 153/186/233/266 | `B8186CE7` / `636AE033` |

* Hook permanece `0x382794` e ROM3 `CBD630E9` em TODOS os casos acima (o erro do
  pagamento de NOP, que deslocava o hook, foi corrigido: `nop` = 2 bytes, a volta
  cortada = 40 bytes).
* Fila nativa do jogo = 153 registros (fase 00 = 41 quadros = stock). Nosso HUD
  sao +33 registros; as caixas +80~136. Dai o motivo de o teto ser o problema.
* Proximas reductions baratas: digitos de carga como par de glifos (12 -> 6),
  underlay largo (`GH_V58_WIDE`, -7 registros; o bake foi perdido quando a arvore
  voltou ao pristine e precisa ser reassado a partir do azulejo nativo `0xF270`).

## 6. Regras de azulejo que custaram fotos para aprender

* Fonte nativa das etiquetas: para um `code` de objeto `0x8xxx`, o azulejo da fonte
  esta em regiao `0x10000 + (code & 0x7FFF)` (ex.: `0x8047` -> `0x10047`), duas
  canetas, caneta 0 vazada e caneta 15 corpo. Ler `0x8047` cru devolve **arte de
  personagem** - foi exatamente o "pedaco de personagem no HUD" relatado.
* Code de destino para azulejo assado em bloco: escrever `.word 0x1C0xx` (GAS
  trunca para 16 bits) e a regiao lida pelo objeto e `0x10000 + (code & 0x7FFF)`,
  mesmo caminho do xadrez da V58 (`0x1C0C2`).
* **Nunca assar dentro do atlas das caixas**: `V45_B1_CODE 0xc094`,
  `V45_B0_CODE 0xc0b4`, `V45_H1_CODE 0xc0c2`, `V45_H0_CODE 0xc0d1` (+0x10 nas
  colunas verticais). Runs livres medidos na arvore do kit:
  `0x1C000..07`, `0x1C00E..17`, `0x1C01F..28`, `0x1C02F..38`, `0x1C085..91`,
  `0x1C09A..A0`, `0x1C0C5..CF`, `0x1C0E1..E7`.
* Objetos nao alcancam regiao acima de ~`0x1C200` (testado em `0x1F53A`: bloco e
  posicionado certo mas o conteudo sai ampliado).
* Fundo de azulejo novo em bloco de objeto: caneta 0 vazada, caneta 15 opaca (com
  15 virava tarja branca no painel).
* O MAME da arvore le os EPROMs de graficos de DENTRO de `ssf2xjr1d.zip`; arquivos
  soltos ao lado sao ignorados. Baker que so mexe nos soltos nao muda foto nenhuma.

## 7. Estado de entrega

**ROM instalavel continua a V49a**: EPROM 10 `881EF4A0`
(`delivery/v49a_rom10_cauda_delta/ssf2xjdi_training.10`), EPROM 3 `CBD630E9`,
graficos do kit `B2146802 0C755DA1 2E40BD33 F51C5F19` (zip `645F880B`). Nenhum
chip desta rodada foi entregue: os que tem melhor numero (51 no pior caso) ou
perdem o texto do painel ou dependem de bake ainda nao aprovado em foto.

## 8. Adendo V77 - decodificamento dos registradores no fonte do driver (2026-12-07)

Baixei cps2.cpp + cps1_v.cpp do MAME (mesma gerao do 0.264 do sandbox) e li a
decodificao real em vez de chutar. Fatos extrados do cdigo, com nmero de linha:

* cps2.cpp:1292 - `map(0x804100, 0x80413f).w(cps1_cps_a_w).share(m_cps_a_regs)`:
  os registradores que importam so CPS-A, no CPS-B. O que se l em 0x804166 no
  serve de nada porque a camada decidida por CPS-A + CPS-B juntos.
* cps2.cpp:1293 - `map(0x804140, 0x80417f).rw(cps1_cps_b_r, cps1_cps_b_w)`.
* cps2.cpp:1295 - `map(0x900000, 0x92ffff).ram().w(cps1_gfxram_w).share(m_gfxram)`:
  a RAM de vdeo tem 192 KB, no 64 KB. Escrever 0x904000 vlido, mas o tilemap
  no obrigado a ler l: ele l em `registrador * 256`.
* cps1_v.cpp:2101 - `int base = m_cps_a_regs[offset] * 256;`  <<< a base um
  ENDEREOO DE CPU completo dividido por 256, no um offset dentro da janela.
* cps1_v.cpp:2307-2310 - valores padro do driver: videocontrol 0x3e,
  SCROLL2_BASE 0x90c0 (= 0x90C000), SCROLL3_BASE 0x9100 (= 0x910000),
  PALETTE_BASE 0x9140 (= 0x914000). Isto confere com o nosso PAL medido e prova
  que a tabela da scroll2 no 0x904000: 0x904000 filler porque a scroll2 do
  jogo est apontada para outro lugar (e o bloco que achvamos 'tabela SC2'
  provavelmente outra camada/rowscroll).
* cps1_v.cpp:2332 - `m_bg_tilemap[1]->enable((layercontrol & layer_enable_mask[1])
  && BIT(videocontrol, 2))`: a camada 16x16 s desenha se a mscara de camada do
  CPS-B E o bit 2 do video control estiverem ligados, ao mesmo tempo.
* cps1_v.cpp:2333 - idntico para a scroll3 com bit 3.
* cps1_v.cpp, tabela de endereamento (linhas ~390): sprite `000ccccccccccccccccyyyy`,
  scroll2 `010ccccccccccccccccyyyy`, scroll3 `011ccccccccccccccyyyyyx`; e o aviso
  de que quando o code cai fora do alcance do PAL da placa nenhuma ROM lida e o
  pullup pe tudo 1, ou seja TILE TRANSPARENTE. O cdigo de 16x16 tem campo de
  16 bits, mas o alcance vlido vem do PAL - que nos bootlegs (ssf2xjr1d = driver
  `dead_cps2`) no foi dumpado, ento o MAME usa tabela fixa.

Testes feitos com essa correo, todos com escrita conferida por readback:

| sonda | o que escreveu | resultado na foto |
|---|---|---|
| `sc2lc` + `sc2glow` | 0x804166=12ce, clulas 0x904000, paleta 0x49/0x40 direta | nada |
| `sc2full` | 40x16 clulas em 0x904000 + base no tocada | nada |
| `v75blitz` | as 16 tabelas de 4K de 0x900000 a 0x90FFFF + 128 linhas de paleta | **tela virou caos** (camadas vivas, paleta escrita funciona) |
| `v75v` | uma faixa por bloco, code 0x0800, linha 0x49 | artefatos pretos no cu e no cho, nenhuma faixa vermelha |
| `sc2own` | base CPS-A 0x804104=0x0100, tabela minha, grupo 0x180, vctrl forado **todo quadro** | nada (nomes 1P/2P e o cronmetro estragaram = efeitos colaterais de paleta/base) |
| `sc2own` corrigido | base 0x90c0 (0x90C000, o valor do driver) | **nada, e a tela voltou ao normal** |

Veredito: com cdigo do driver na mo, a camada 16x16 no reproduz escrita nossa
nenhuma no set `ssf2xjr1d` emulado, em cinco configuraes independentes de base,
cdigo, grupo, paleta e habilitao. O ponto cego real o mapa de ROMs do PAL da
placa (no dumpado para bootleg), que decide que cdigos so tiles de verdade.
Concluso operacional: **no h rota de custo zero comprovvel neste emulador**;
o painel continua na fila de objetos (que o caminho da V49a, com os +3/+5/+12
quadros j medidos). Registrar como negativo e no repetir estas seis sondas.

Efeito colateral da investigao: um replace global no runner para ajustar a base
tambm tocou em outros probes; revertido (0x0100/0x910000 restaurados, sobrando
apenas os trs usos da sonda `sc2own`, agora com a base certa documentada).

## 9. Adendo V78 - fechamento da rota 16x16 por varredura da janela do PAL

Teste que faltava, feito em 2026-12-07 com `sc2sweep` no runner: base da scroll2
posta em 0x804104 = 0x90c0 (ou seja 0x90C000, convencao do driver conferida no
fonte), `video control` 0x804122 = 0x3e (bit 2 ligado) reescrito **todo quadro**
pelo `register_frame_done`, layer control 0x12ce, scroll2 x/y zerados, e 640
celulas (16 linhas x 40 colunas) pintadas com codigos varrendo a janela inteira
que a tabela de pinos da placa reserva para a camada 16x16: `code = 0x4000 +
(i*19) % 0x3000`, primeiro 0x4000, ultimo 0x6f6d, readback `4bf3/0181`.

Criterio de leitura nao depende de cor nem de paleta: se qualquer code caisse num
tile real (personagem, HUD, chao), ele substituiria o azulejo do cenario naquela
posicao e a foto mostraria arte estrangeira. Foto `v78sw.png`: **quadro
completamente normal**, sem faixa, sem arte solta, sem dano. Com o grupo 0x180
nos atributos, tampouco houve mudanca de prioridade visivel.

Somando com o adendo 8, sao sete configuracoes independentes testadas com escrita
conferida: celulas na tabela do jogo em 0x904000; pintura 40x16 sem tocar a base;
blitz nas 16 tabelas de 4K (esta danificou o cenario, provando que a gfxram e lida
pelo renderizador e que a paleta escrita a mao funciona); faixa por bloco; base
errada 0x0100 com forcamento por quadro; base correta 0x90c0; e agora a varredura
sistematica da janela de codigo do PAL. Nenhuma produziu um unico tile.

**Rota encerrada.** A camada 16x16 nao e um alvo utilizavel neste set emulado, e
o motivo e estrutural: `ssf2xjr1d` usa o driver `dead_cps2` e o mapa de ROMs que
decide que codigo vira tile vem do PAL da placa, que nao existe dump para
bootleg. Sem esse mapa, mesmo que acertassemos um codigo por sorte, nao ha como
garantir o comportamento na placa real, que e onde o hack vai rodar. Isso invalida
de vez a ideia de "painel escrito uma vez na camada de tiles, custo zero".

Consequencia operacional, explicita para nao ser refeita: o custo do HUD e das
caixas e o custo da **fila de objetos**, medido como +3/+5/+12 quadros na arvore
do kit (rec 153/186/289/322 contra 41/44/46/53). Ja foram provados sem efeito:
conteudo dos 53 slots de texto, varredura do underlay, fonte 16x, copia de
paleta, atlas de faixas, corte do laco de etiquetas com blocos assados, e agora
qualquer variante de camada de tiles. O unico item da lista de hipoteses que
nunca foi testado e o par de camadas de estrelas (`m_stars_enabled`, mascaras
0x30 nos dois ultimos elementos de `layer_enable_mask`, `cps1_v.cpp:2334-2335`),
que desenha a partir da mesma gfxram mas com geracao propria; se um dia for
tentar, comecar por ahi e nao pela scroll2.

Entrega permanece V49a (ROM10 881EF4A0, ROM3 CBD630E9, hook 0x782a0 -> 0x382794).

## 10. Adendo V79 - fila nativa: dois bancos e formato de registro

`nativeq` em 0x700000 devolveu 702 registros TODOS zero: a CPS-2 tem dois bancos
de object RAM (0x700000 e 0x708000, espelhados, troca via 0x8040E0) e o banco
inativo fica vazio. `nativeq2` le os dois e achou o banco ativo = 0x708000, com
amostras reais:

```
bancoB[393] e03f 004f 7ea5 001f     bancoB[395] e00f 0060 e8d6 001e
bancoB[394] e02f 004f 7ea4 001f     bancoB[397] e3ff 0060 e8d5 001e
```

Formato conferido (bate com o que nosso proprio V67 escreve): word0 = x com
prefixo 0xE000 (tamanho/flip nos bits altos), word1 = y, word2 = code de tile
(nibble alto 7 ou e = faixas diferentes de arte), word3 = attr/paleta. As amostras
em y=0x4F/0x50/0x60 com code 0x7EA4/0x7EA5 e 0xE8C5/0xE8D5 sao a faixa do topo da
tela, ou seja HUD nativo, e code alto 0xE com attr 0x1E/0x1F = paginas de sprite.

Pendencia do proximo passo, ja que a sonda existe: o resumo classificado de
nativeq2 (contador por faixa de code e por faixa de y) nao chegou ao arquivo por
causa da ordem de escrita, entao rodar de novo escrevendo o resumo ANTES das
amostras. A partir dai, a ablacao e simples: zerar word0/word2 de uma classe por
vez (plateia animada do palco, sombras, HUD nativo, efeitos) no banco ativo e
medir MED/rec com HUD e caixas ligados, para ver qual item nativo libera quadro.

## 11. Adendo V80 - ablacao executou mas casou zero registros; baseline derivation

- Varredura das 7 classes nativas (off/topo/hud/cod7/meio/chao/codeE) deu `MED 55 / rec 244`
  identica em todos os modos. O contador interno corrigido (`abl.log`) mostra
  `zerados=0` em 360 quadros: o predicado de classe nunca casou, entao **a varredura e
  nula por motivo de sonda, nao por resultado sobre os itens nativos**. Nao concluir que
  HUD/plateia/sombras custam zero.
- Suspeita do zerados=0: durante o `register_frame_done` a janela de leitura dos dois
  bancos nao esta no mesmo estado do momento em que `nativeq2` foi chamado como comando
  (amostras reais em banco B indices 393..398). Antes de repetir, varrer e contar por
  banco separadamente e logar `vivos` por quadro, nao so `zerados`.
- DERIVA DE BASELINE: `chip_v49a` na tag `v55` mediu 41/44/46/53 com rec 153/186/289/322
  as 01:11 e agora mede 41/-/55 com rec 153/186/244 sob o MESMO prefixo de arvore. Nada
  no chip mudou; entao `qa_v20_tree/roms_v55gfx` nao esta mais no estado do kit (o bake
  de etiquetas rodou com arvore default e/ou o zip foi regrava). Consequencia: **todas as
  medidas desta rodada de ablacao precisam ser refeitas contra uma arvore verificada por
  CRC antes**. Registrar CRCs do kit antes de medir: sfx.21m B2146802, 23m 0C755DA1,
  25m 2E40BD33, 27m F51C5F19, zip 645F880B.
- Entrega permanece V49a (ROM10 881EF4A0).
