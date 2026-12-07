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
