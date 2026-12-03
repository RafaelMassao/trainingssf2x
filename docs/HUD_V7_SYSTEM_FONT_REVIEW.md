# SSF2X Japão 940223 — revisão da fonte nativa de SYSTEM CONFIGURATION para HUD/menu V7

**Escopo.** Rastreamento read-only do texto de serviço, fonte 16×16, emissor de objetos, códigos GFX, preparação runtime de palettes e opções de reaproveitamento para HUD/menu de treino. Foram usados o CPU de V6, `ssf2xjr1_disasm_all.txt`, `v6_gfx_analysis/cps2_tiles.npy` e o decoder validado `tools/inspect_cps2_native_patterns_v6.py` (CPS2 unshuffle oficial). Não foram modificados snapshots, ROMs, chips, scripts existentes ou dados gráficos.

## Conclusão executiva

1. **Textos confirmados no CPU.** A entrada do menu de testes está em `0x0D07EA`: `SYSTEM CONFIGURATION/`; a tela específica usa `SYSTEM CONFIGURATION MENU/` em `0x0D1335`; a mensagem de persistência é `SAVING NEW CONFIGURATION...` em `0x0D1970`. O texto é ASCII com bytes de controle posicionais, não uma fonte bitmap independente.
2. **Fonte sprite confirmada para reaproveitamento V6.** O caminho validado usa um registro de objeto de 8 bytes com tile `0x8000 + ASCII`, portanto `G = 0x8047` e dígitos `0 = 0x8030` … `9 = 0x8039`. A palavra em `object+6` é `0x000D` (palette D). `pen 15` é transparente no caminho normal CPS2.
3. **A fonte atual não é branca plana.** `0x8047` contém exatamente os pens `{7,9,10,11,12,13,14,15}`: 32 pixels desenhados e 224 transparentes; os 32 pixels formam o contorno/gradiente. Os dígitos têm a mesma família de pens, com suas próprias máscaras. A busca por cópia de máscara exata no array V6 encontrou `G` somente em `0x8047`; não há cópia flat branca segura para substituir a fonte. Os dígitos têm duplicatas de bitmap em `0x8000..0x8009`, mas continuam usando os pens do gradiente, não branco plano.
4. **Palette D é compartilhada.** Ela fica em `0x9001A0..0x9001BF` em runtime, ou grupo `13` da tabela ROM em `0x0D3E3C`. Há emissores nativos que escrevem `#13` e rotinas dinâmicas que também carregam/geram essa palette. Não recolorir D globalmente e não chamá-la de reserva.
5. **Recomendação segura.** Para V7, manter os glyphs nativos em D; usar apenas tiles/palettes existentes para underlay/background. Para preto, o tile checker `0xF270` com o pen 0 da palette 6 é uma opção de reaproveitamento a confirmar no runtime (`0x0000`); para cinza, palette 9 é uniforme `0x0111`. O padrão continua dither/pen15, não alpha. Não introduzir writes de palette até haver trace/readback runtime que prove posse do grupo.

## 1. Texto e estrutura do menu de serviço

### Endereços de texto confirmados

| Endereço CPU | Conteúdo | Observação |
|---|---|---|
| `0x0D07EA` | `SYSTEM CONFIGURATION/` | Entrada 3 do `TEST MENU`, precedida por `3 ` e seguida por controle `10 3C 00`. |
| `0x0D1335` | `SYSTEM CONFIGURATION MENU/` | Cabeçalho da tela de configuração. |
| `0x0D1352` | `COIN/` | Item em `x/y` de controle `03 1C`. |
| `0x0D135A` | `GAME DIFFICULTY/` | Controle `03 24`. |
| `0x0D136D` | `SOUND/` | Controle `03 2C`. |
| `0x0D1376` | `DEMO SOUND/` | Controle `03 34`. |
| `0x0D1384` | `CONTINUE/` | Controle `03 3C`. |
| `0x0D1390` | `START MODE/` | Controle `03 44`. |
| `0x0D139E` | `MONITOR FLIP/` | Controle `03 4C`. |
| `0x0D13AE` | `GAME SPEED/` | Controle `03 54`. |
| `0x0D13BC` | `FACTORY SETTING/` | Controle `03 5C`. |
| `0x0D13CF` | `EXIT/` | Seguido pelas instruções de controle 1P. |
| `0x0D1970` | `CONFIGURATION...` | Parte de `SAVING NEW CONFIGURATION...`. |
| `0x0D1990` | `PRESS 1P START TO RESET ALL SETTING` | Reset de configurações. |
| `0x0D19BB` | `PRESS 1P START TO RETURN TO MAIN MENU` | Retorno ao menu. |

Os bytes após `/` são comandos de posicionamento/controle do renderer. Exemplo do cabeçalho específico:

```text
0D1335: 53 59 53 54 45 4D 20 43 4F 4E 46 49 47 55 52 41
0D1345: 54 49 4F 4E 20 4D 45 4E 55 2F 03 14 00
```

Isto é compatível com uma string interpretada por um renderer nativo; não é evidência de que o texto use Scroll1. A busca estática não encontrou um ponteiro absoluto direto para `0x0D1335`, porque o jogo acessa o conjunto de strings por tabelas/estados e não por um `LEA` isolado facilmente identificável no disassembly bruto.

## 2. Emissor nativo de objetos e formato do registro

A rotina concreta de string→sprite identificada no disassembly fica em `0x18352..0x183B4`:

```asm
18352: moveq   #0,%d0
18354: moveal  %fp@(10),%a1       ; ponteiro corrente da string
18358: moveb   %a1@+,%d0          ; um byte por caractere
1835A: movel   %a1,%fp@(10)
1835E: tstb    %d0
18360: beqs    0x183B6
1836A: cmpiw   #32,%d0            ; espaço
18370: addiw   #-32640,%d0        ; caminho nativo aqui forma 0x8080+byte
18374: movel   %d5,%a0@(0)        ; X/Y/controle empacotados
18378: movew   %d0,%a0@(4)        ; tile code
1837C: movew   #13,%a0@(6)        ; palette D
18382: addal   #0x207050,%a0       ; segundo buffer/visão nativa
18388: movel   %d5,%a0@(0)
1838C: movew   %d0,%a0@(4)
18390: movew   #13,%a0@(6)
18396: subal   #0x207050,%a0
1839C: addal   #8,%a0             ; próximo registro
183A6: addil   #0x000C0000,%d5     ; avanço do próximo glyph
```

Essa rotina prova o formato nativo de sprite — `+0` coordenadas/controle, `+2` dentro do long de coordenadas, `+4` tile, `+6` palette — e a emissão em duas áreas. **Não transplante automaticamente o `0x8080+byte` de `0x18370` para o HUD V7:** o caminho V6 validado e observado usa explicitamente `0x8000+ASCII`, e a ligação estática desta rotina de `0x183xx` ao estado específico de `SYSTEM CONFIGURATION` não foi provada sem captura MAME runtime. O dado seguro para o HUD atual é o emitter V6 em `emit_char`:

```asm
move.w  %d3,(%a1)       ; X/priority, com 0xE000
move.w  %d1,2(%a1)       ; Y
move.w  %d2,4(%a1)       ; 0x8000 + ASCII
move.w  #0x000D,6(%a1)   ; palette D
```

Ele replica os quatro words no banco espelhado `A1 + 0x8000`, preservando a propriedade validada de funcionamento durante a troca de bancos de objetos. O intervalo de overlay V6 reservado é `OBJ_FIRST=0x00701368` (registro 621) até, exclusivamente, `OBJ_END=0x007015F0` (81 registros; último registro 701). O marcador original do jogo fica fora dessa faixa.

### Emitter de configuração versus Scroll1

O caminho acima é **sprite/object**, não tilemap Scroll1. Não há um código Scroll1 8×8 equivalente 1:1 demonstrado para `SYSTEM CONFIGURATION` nos artefatos locais. Um tile Scroll1 é uma unidade 8×8 e um glyph 16×16 exigiria quatro tiles/posições e outra convenção de código/atributo. Portanto:

- usar `0x8047`/`0x8030..0x8039` como códigos de sprite;
- não escrever esses valores diretamente no mapa Scroll1;
- caso V7 escolha Scroll1, fazer uma análise separada do mapa 8×8 e validar quatro códigos por glyph; não inferir a equivalência a partir do decoder sprite antigo.

## 3. Códigos GFX e máscaras da fonte

Arquivo de referência: `v6_gfx_analysis/cps2_tiles.npy`, produzido pelo decoder V6 com unshuffle CPS2. Shape confirmada: `(131072, 16, 16)`, `dtype=uint8`.

### Mapeamento seguro do texto ASCII

| Caractere | Código sprite |
|---|---:|
| `G` | `0x8047` |
| `0`…`9` | `0x8030`…`0x8039` (`0x8000 + ASCII`) |
| `A`…`Z` | `0x8041`…`0x805A` (`0x8000 + ASCII`) |

Há bitmaps duplicados para os dígitos em `0x8000..0x8009`, mas a convenção ASCII do emitter validado continua sendo `0x8030..0x8039`. Não usar a duplicata para alterar a interpretação do código.

### Pens usados pela fonte nativa

`0x8047` (`G`) contém:

```text
pen 7:  16 pixels
pen 9:   3 pixels
pen 10:  2 pixels
pen 11:  2 pixels
pen 12:  4 pixels
pen 13:  1 pixel
pen 14:  4 pixels
pen 15: 224 pixels (transparente)
```

Em outras palavras, o glyph tem 32 pixels de foreground e não é um preenchimento sólido. A busca de máscara `A[tile] != 15` em todos os 131072 tiles encontrou:

- `G`: máscara exata somente em `0x8047`;
- dígitos: `0x8030..0x8039` e duplicatas `0x8000..0x8009`, todas com o mesmo conjunto de pens do gradiente;
- nenhuma cópia exata flat branca equivalente para `G`.

`one_pen_patterns.json` contém candidatos de um pen + `pen15`, mas são padrões gerais de sprites/underlay; não há base para chamá-los de uma segunda fonte ASCII. Um padrão de uma só cor pode ser reaproveitado apenas como background/máscara se sua geometria e prioridade forem validadas, não como fonte branca.

## 4. Palette D: valores e uso runtime

### Tabela ROM e destino RAM

A rotina de inicialização em `0x13926..0x1394A` faz:

```asm
moveal #0x000D3E3C,%a0
lea    0x00900000,%a1
movew  #22,%d7
; 23 grupos × 0x20 bytes, grupos 0..22
```

Logo, o grupo D (13) é carregado em:

```text
RAM palette D = 0x900000 + 13*0x20 = 0x9001A0..0x9001BF
```

Cada grupo possui 16 words/pens (`0x20` bytes). Os valores nativos de D na tabela em `0x0D3E3C` são:

| Pen | Word | RGB 12-bit expandido | Papel observado |
|---:|---:|---|---|
| 0 | `0x0111` | `#111111` | escuro/cinza |
| 1 | `0x0DDD` | `#DDDDDD` | claro |
| 2 | `0x0BBB` | `#BBBBBB` | claro médio |
| 3 | `0x0999` | `#999999` | cinza |
| 4 | `0x0777` | `#777777` | cinza |
| 5 | `0x0FF0` | `#FFFF00` | amarelo |
| 6 | `0x0F00` | `#FF0000` | vermelho |
| 7 | `0x0008` | `#000088` | azul escuro; usado pela borda/foreground G |
| 8 | `0x0F68` | `#FF6688` | rosa |
| 9 | `0x0F85` | `#FF8855` | rosa/laranja |
| 10 | `0x0FA2` | `#FFAA22` | laranja |
| 11 | `0x0FC1` | `#FFCC11` | amarelo quente |
| 12 | `0x0FD6` | `#FFDD66` | amarelo claro |
| 13 | `0x0FEA` | `#FFEEAA` | creme |
| 14 | `0x0FFF` | `#FFFFFF` | branco |
| 15 | `0x0000` | — | pen transparente no renderer de sprite; não tratar como tinta |

A fonte `G` usa `7,9..14` e não usa os pens 1..6. Portanto a aparência é um gradiente azul→rosa/amarelo→branco com transparência, não `white` plano. A etiqueta informal “white/green/blue/pink” do dump de serviço não constitui uma palette livre independente; os grupos e controles precisam ser observados no estado de serviço para atribuir cada seleção com segurança.

### Preparação dinâmica de palettes

Há três caminhos relevantes no disassembly:

1. **`0x16900..0x1697E`:** lê três bytes de um stream. O primeiro escolhe a página (`<<10`), o segundo escolhe o grupo de origem (`<<5` em `0x0D3E3C`) e o terceiro o grupo destino (`<<5` em `0x900000`). Copia oito longs/32 bytes, preservando nibbles altos já presentes no destino com máscara `0xF000F000`. Este é um carregador runtime de palettes; não é uma reserva para HUD.
2. **`0xC9072..0xC90CC`:** prepara ponteiros para fonte e destino. A seleção de página/grupo usa strides de `0x400` e `0x20`; a parte `0xC90AE..0xC90CC` calcula o destino como `0x900000 + (field40 << 10) + (field41 << 5)`.
3. **`0xC90D2..0xC9142`:** copia oito longs da fonte para o destino, preservando as partes superiores do destino com `ANDI.L #0xF000F000` antes do `OR`. Isso confirma o grupo de 16 pens/32 bytes.

Qualquer HUD que escreva `0x9001A0..0x9001BF`, ou chame um caminho que o recarregue, pode alterar lutadores, efeitos e menus nativos. Para V7, manter `palette index = 13` nos glyphs e fazer zero writes de palette.

## 5. Underlay/background seguro sem palette livre

O V6 já validou um padrão nativo para contraste:

```text
tiles:   0xF270, 0xF271, 0xF280, 0xF281
pens:    pen 0 = 128 pixels; pen 15 = 128 pixels em cada tile
records: 10 para dois painéis 160×32
attr V6: 0x1116  (palette 22, mantendo prioridade/tamanho)
```

É dither estático de 50%: `pen15` vaza o cenário e não existe alpha fracionário nem alternância temporal. Os dez registros são emitidos antes dos glyphs, e os glyphs vêm depois para preservar legibilidade/prioridade. O orçamento V6 aceita no máximo teórico 75 registros com seis valores de dois dígitos; não adicionar contorno por glyph sem recalcular o limite.

Para a variante V7 que o parent está tratando, os reaproveitamentos de cor já existentes são:

- **preto:** manter o padrão `0xF270`/família e selecionar grupo 6, cujo pen 0 é `0x0000`; se o restante do atributo continuar `0x11`, o atributo equivalente é `0x1106`;
- **cinza escuro:** grupo 9 é uniforme `0x0111` em todos os 16 pens; atributo equivalente, sob a mesma convenção, `0x1109`;
- **azul existente V6:** grupo 22, pen 0 `0x0118` (`#111188`), atributo validado `0x1116`.

Esses são usos de cores já presentes. Não são prova de que os grupos 6, 9 ou 22 estejam livres; não alterar suas palavras. Também não usar pen 15 para “preencher” uma tarja.

## 6. Limites e riscos que permanecem

- **Palette D não é exclusiva da fonte.** Há stores `#13` em `0x10034`, `0x1004A`, `0x1837C` e `0x18390`, além de stores dinâmicos em `0xC7D40` e `0xC7D88`. Recolorir D para branco/verde/azul/rosa mudaria outros sprites/efeitos.
- **23 grupos carregados não significam 23–31 reservados.** A rotina inicializa grupos `0..22`, mas o gerenciador runtime endereça grupos por página/grupo e há usos nativos de índices altos, inclusive `#0x1F` em `0x1856C/0x18580` e em `0xBE3A0/0xBE3B4` conforme o disassembly. Não escolher palette 23, 24, 30 ou 31 como “livre” sem readback/trace durante todos os estados.
- **Não há alpha nativo demonstrado.** A única transparência segura nesta análise é `pen15`; a aparência de faixa “meio transparente” deve ser descrita como padrão/dither.
- **Não afirmar uma fonte flat branca nativa.** A análise unshuffled não encontrou cópia da máscara de `G` com foreground uniforme. Outros tiles de um pen existem, mas sem prova de serem glifos ASCII e sem prova de palette/uso seguro.
- **Scroll1 não é sprite equivalente.** Não escrever `0x8000+ASCII` no mapa Scroll1 sem decompor em tiles 8×8 e validar atributos/ordem de camadas.
- **Sem MAME runtime neste agente.** O binário `mame` não está disponível no ambiente desta revisão; por isso a atribuição exata de cada cor selecionável dentro do fluxo interativo do menu de serviço continua estática. Os valores da tabela ROM e os endereços de preparação runtime são concretos; a seleção de UI deve ser confirmada pelo parent com readback/trace se for necessária.

## Recomendação operacional para V7

1. Reutilizar `emit_char` V6: `tile = 0x8000 + ASCII`, `object+6 = 0x000D`, replicação nos dois bancos, faixa de registros 621–701.
2. Manter a fonte nativa em palette D; não tentar transformar a D compartilhada em “white flat”.
3. Para contraste, emitir primeiro o underlay com `0xF270`/`0xF271`/`0xF280`/`0xF281` e uma palette já existente, depois emitir a fonte; descrever o resultado como dither 50% e não como alpha.
4. Se o parent quiser experimentar um font block alternativo, exigir prova de três itens antes de usar: máscara completa ASCII (ao menos `G` e `0..9`), foreground uniforme/cores desejadas e uso/palette em runtime sem conflito. Esta revisão não aprova nenhum candidato flat além da fonte atual.

**Arquivos-base consultados:**

- `/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated/ssf2xjdi_training_cpu.bin`
- `/home/ubuntu/work/ssf2x_analysis/ssf2xjr1_disasm_all.txt`
- `/home/ubuntu/work/ssf2x_analysis/v6_gfx_analysis/cps2_tiles.npy`
- `/home/ubuntu/work/ssf2x_analysis/tools/inspect_cps2_native_patterns_v6.py`
- `/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated/ssf2x_training_avalaunch_v6.s`
- `/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated/PATCH_MANIFEST_V6.json`
