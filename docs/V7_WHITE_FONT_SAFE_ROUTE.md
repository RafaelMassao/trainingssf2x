# SSF2X Japão 940223 — V7: rota segura para fonte branca/compacta

**Escopo:** análise somente leitura do estado V6, do dump de serviço, do disassembly 68000 e de `v6_gfx_analysis/cps2_tiles.npy`. Não foram alterados ROMs, snapshots, chips, fontes, GFX, palettes ou arquivos existentes. Este relatório é uma auditoria da rota dinâmica proposta; não é uma aprovação para gravar/testar ROM.

## Conclusão executiva

A rota mais segura para V7 é **alocação dinâmica por frame**, não uma palette fixa presumida como livre:

1. Antes da IRQ nativa, restaurar somente uma palette emprestada no frame anterior, e somente se o readback ainda coincidir com a assinatura RGB que o wrapper escreveu.
2. Chamar a IRQ original.
3. Depois da IRQ original, construir um bitmap de palettes realmente referenciadas por objetos nativos nos dois bancos CPS2 (`0x700000` e `0x708000`), excluindo explicitamente os registros V6 `621..701`.
4. Escolher dois grupos livres por readback/bitmap, começando pelos candidatos `26..28` apenas quando a varredura confirmar que estão livres. Não chamar `23..31` de reserva.
5. Copiar uma palette nativa de origem para cada grupo livre, preservando o nibble superior/brightness atual do destino; emitir os glyphs com os índices escolhidos.
6. Guardar página/base, grupo, backup completo de 32 bytes, assinatura RGB emprestada e flags. Na IRQ seguinte, restaurar apenas se a assinatura continuar presente; se uma rotina nativa tiver alterado a palette nesse intervalo, deixar a nova palette nativa intacta e abandonar aquele backup.

Há duas ressalvas importantes:

- O grupo `32` do Scroll1 tem `pen8..14 = FFFF`, mas o glyph sprite ASCII usa também **pen7**. Como `palette32[7] = F008`, copiá-la não produz branco integral: produz branco nos pens 9..14 e azul no pen7. Para branco plano, o candidato de cor mais forte é o grupo nativo `64`, observado como `FFFF` nos pens `0..14` e `F000` no pen15; ainda assim, a rota deve confirmar por readback que esse formato é apropriado para o caminho sprite antes de escolhê-lo como fonte.
- O campo `0xFF8030`/cálculo de página proposto pelo parent não está identificado de forma suficiente no disassembly local. A implementação não deve assumir que `FF8030 << 8` é a base ativa. Deve salvar e validar a página/base que efetivamente foi usada no copy e no objeto.

Se não houver dois slots seguros, a saída conservadora é usar a palette D nativa sem escrever nela, ou não desenhar a variante branca/verde naquele frame. **Não recolorir D como fallback.**

## 1. Prova de que a fonte do TEST MENU é Scroll1, não o emitter sprite V6

O probe de serviço (`tools/mame_v7_service_font_probe.lua`, linhas 18–26) captura:

- object RAM em `0x708000 + i*8`;
- palettes em `0x900000 + group*0x20 + pen*2`;
- VRAM `0x900000..0x92FFFF`.

No dump big-endian `/tmp/ssf2x-v7-service/service-vram-1500.bin`, o mapa começa em `0x90C000` e cada célula observada ocupa quatro bytes: **tile word, attr word**. Exemplos concretos:

| Endereço | Valor | Leitura |
|---|---:|---|
| `0x90C798` | `0x0054` | tile `T` |
| `0x90C79A` | `0x000D` | atributo de título |
| `0x90C7A4` | `0x0041` | tile `A` |
| `0x90C7A6` | `0x0003` | atributo selecionado |
| `0x90CF34` | `0x0047` | tile `G` |
| `0x90CF36` | `0x0000` | atributo normal/branco |

O preenchimento da tela é majoritariamente `tile=0x0020, attr=0`. Isso confirma o caminho Scroll1 ASCII 8×8 e os atributos `0`, `3` e `0D` descritos no dump. Não se deve escrever `0x8000+ASCII` nesse mapa: os glyphs sprite V6 são 16×16 e usam registros de object RAM.

Os CSVs de GPU de serviço não são prova de que o jogo inteiro não usa sprites: a captura mostra o caminho de serviço/Scroll1 e lê somente o banco `0x708000`. Ela não substitui a varredura dos dois bancos de objetos durante gameplay.

## 2. Palettes observadas no serviço e significado para V7

### 2.1 Palette D compartilhada

A inicialização em `0x13926..0x1394A` carrega 23 grupos, `0..22`, a partir de `0x0D3E3C` para `0x900000`. O grupo D fica em:

```text
RAM palette D = 0x900000 + 13*0x20 = 0x9001A0..0x9001BF
```

Readback bruto de `service-palette-1500.csv` em group 13:

```text
F111 FDDD FBBB F999 F777 FFF0 FF00 F008
FF68 FF85 FFA2 FFC1 FFD6 FFEA FFFF F000
```

No formato de cores da máquina, isso é a família cinza/azul/rosa/laranja/amarelo/branco já documentada. O glyph ASCII 16×16 usa foreground:

```text
{7, 9, 10, 11, 12, 13, 14}; pen15 é transparente.
```

Portanto, a aparência atual é gradiente, não branco plano.

### 2.2 Ownership estática concreta de D

Stores diretos para o quarto word de registros de objeto com `#13` aparecem em:

- `0x0FFA6` e `0x0FFB6`;
- `0x10034` e `0x1004A`;
- `0x1837C` e `0x18390`;
- `0xC7D40` e `0xC7D88`.

Também há muitos emissores que carregam `d3=13` antes de chamar o emissor comum, entre eles `0x65B4`, `0x681E`, `0x6A84`, `0x6A8E`, `0x6A98`, `0x6AA2`, `0x6B30`, `0x6B5C`, `0x6B88`, `0x7912`, `0x796E`, `0xFECA` e `0xFEFE`. Isso prova que D não é propriedade exclusiva do HUD novo.

### 2.3 `0xC7CFE..0xC7DA0`: renderer de texto/objetos

O bloco pedido é concreto:

```asm
C7CFE: move.w  (a2)+,d0
C7D00: addi.w  #$40,d0
C7D04: or.w    $02C2(a5),d0
C7D08: move.w  d0,6(a1)
C7D0C: move.w  (a2)+,d1
C7D0E: not.b   d1
C7D10: addq.w  #1,d1
C7D12: move.w  d1,10(a1)
C7D16: move.w  (a2)+,d4
...
C7D36: move.w  6(a1),(a0)+
C7D3A: move.w 10(a1),(a0)+
C7D3E: move.w  d4,(a0)+
C7D40: move.w  #13,(a0)+
...
C7D78: move.w  (pc,$C7D9A,d4.w),d4
C7D7E: move.w  6(a1),(a0)+
C7D82: move.w 10(a1),(a0)+
C7D86: move.w  d4,(a0)+
C7D88: move.w  #13,(a0)+
C7D9A..C7DA0: tabela de códigos para controles/espaços
```

`C7D40` e `C7D88` escrevem D no quarto word de cada objeto emitido, inclusive no caminho alternativo para controles. Eles não são prova de que D seja exclusiva de caracteres: são apenas stores de objetos desse renderer. A conclusão segura é que D é compartilhada por fontes, setas/UI e outros objetos.

### 2.4 `0x10034` e `0x1837C`

Em `0x10034`:

```asm
1002E: move.w  #$815F,4(a0)
10034: move.w  #13,6(a0)
1003A: add.l   #$207050,a0
10044: move.w  #$815F,4(a0)
1004A: move.w  #13,6(a0)
```

Em `0x1837C`:

```asm
18374: move.l  d5,0(a0)
18378: move.w  d0,4(a0)
1837C: move.w  #13,6(a0)
18382: add.l   #$207050,a0
18388: move.l  d5,0(a0)
1838C: move.w  d0,4(a0)
18390: move.w  #13,6(a0)
```

Esses dois blocos mostram duplicação nos dois buffers/bancos e eliminam a hipótese de que `palette D` seja “apenas o texto do HUD”.

## 3. Palettes nativas de origem e o que elas realmente provam

A tabela de palettes do serviço contém valores nativos relevantes:

```text
Group 32 @ 0x900400:
F111 FDDD FBBB F999 F777 FFF0 FF00 F008 FFFF FFFF FFFF FFFF FFFF FFFF FFFF F00A

Group 36 @ 0x900480:
F111 FDDD FBBB F999 F777 FFF0 FF00 F008 F2F2 F4F4 F6F6 F8F8 FAFA FCFC FEFE F00A

Group 37 @ 0x9004A0:
F111 FDDD FBBB F999 F777 FFF0 FF00 F008 FF2A FF4B FF6C FF8D FFAE FFCF FFEF F00A

Group 64 @ 0x900800:
FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF FFFF F000

Group 66 @ 0x900840:
F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F0F0 F000
```

- `32`, `36` e `37` pertencem a um banco nativo observado no serviço; não são slots livres.
- `64` é uma palette flat-white nativa no readback, com pen15 preservado como transparente. É a melhor **fonte de cores** para branco plano, mas o dump sozinho não prova que um atributo de sprite existente selecione group64 sem alterar flip/bits de controle.
- `66` é uma palette flat-grayscale nativa no readback; a mesma ressalva de seleção/ownership se aplica.
- A rotina de inicialização carrega esses bancos em destinos concretos: `0x122A -> 0x900400`, `0x1246 -> 0x900800`, `0x1262 -> 0x900C00`, `0x127E -> 0x901000`, usando `0x129C..0x1344`. Logo, group64/66 não são lixo não inicializado; são dados nativos carregados.

Não usar `23..31` como “livres” apenas porque uma captura mostrou `F000`. O log `/tmp/ssf2x-v6-palette/PALETTE_RUNTIME.log`, linhas 42–44, mostra groups 26–28 zerados em uma leitura, mas isso é somente uma janela de runtime; não prova ausência global em outros estados.

## 4. Manager de palettes: cópia de 32 bytes e risco de corrida

### `0x16900..0x1697A`

O stream em `0x168F2` fornece três bytes. O código:

```asm
16900: lea  #$0D3E3C,a1
16906: d0 <<= 8
16908: d0 <<= 2              ; página/fonte: d0 * $400
1690C: a1 += d0
1690C: d1 <<= 5              ; grupo fonte: d1 * $20
16910: lea  #$900000,a2
16916: d2 <<= 5              ; grupo destino: d2 * $20
16918: a2 += d2
1691A..16978: oito move.l, total 32 bytes
1691C/16928/...: AND #$F000F000 no destino
16922/1692E/...: OR dos dados fonte
```

Consequências:

- o destino é um grupo de 16 pens/32 bytes e não existe lock de ownership;
- o nibble alto do destino é preservado, portanto brightness/formato não deve ser sobrescrito cegamente;
- qualquer grupo destino, inclusive D, pode ser atingido por dados dinâmicos.

### `0xC90AE..0xC90CC` e `0xC90D2..0xC9142`

```asm
C90AE: move.b  0x40(fp),d0
C90B2: d0 <<= 2
C90B4: d0 <<= 8             ; page * $400
C90B6: lea #$900000,a1
C90C0: d1 = 0x41(fp)
C90C6: d1 <<= 5             ; group * $20
C90C8: a1 += d1
C90CC: save destination pointer at 0x42(fp)
C90D2..C9140: oito move.l, total 32 bytes
             cada long preserva #$F000F000 do destino
```

Essa rotina confirma que a base ativa precisa ser tratada como **página + grupo**, não como um endereço fixo escolhido pelo HUD. O wrapper deve guardar a página/grupo exatos que usou e restaurar a mesma página; recalcular somente a partir de um campo de estado no frame seguinte pode deixar um empréstimo antigo em outra página.

## 5. Auditoria da alocação dinâmica proposta

### 5.1 Ordem temporal recomendada

O wrapper V6 atual faz `jsr 0x00010EFC` logo no início (`ssf2x_training_avalaunch_v6.s:42–47`) e desenha o overlay depois. Para a palette dinâmica, a ordem segura é:

```text
entrada IRQ
  salvar registros/SR e validar assinatura do estado
  restaurar backup do frame anterior, se a assinatura RGB ainda coincidir
  chamar IRQ original 0x10EFC
  ler a base/página de palette efetivamente ativa
  escanear os objetos nativos nos dois bancos
  escolher grupo(s) livres
  salvar 32 bytes e copiar fonte(s), preservando nibble alto atual
  desenhar HUD/menu; emitir atributo do grupo escolhido
saída IRQ
```

Restaurar antes da IRQ original evita que o renderer nativo veja o grupo emprestado ainda colorido como HUD. Escanear depois da IRQ original evita escolher um slot antes das cargas nativas do frame. O scan deve ocorrer antes de qualquer emissão do overlay.

### 5.2 Bitmap de palettes dos objetos

O formato de object RAM validado pelo V6 é quatro words: `+0` X/priority, `+2` Y, `+4` tile, `+6` palette/atributo. O overlay usa:

```text
OBJ_FIRST = 0x00701368  ; registro 621
OBJ_END   = 0x007015F0  ; exclusivo, antes do registro 702
espelho   = endereço + 0x8000
```

O scan deve:

- percorrer registros `0..620` em `0x700000` **e** `0x708000`;
- ignorar `621..701`, que são os registros reservados do V6;
- reconhecer registro ativo por X/Y/tile/terminador, não por `attr` isolado: um registro morto pode conservar um atributo antigo;
- marcar o grupo efetivamente selecionado pelo campo `+6`, usando a máscara de palette comprovada para o caminho sprite, sem contar bits de flip/controle como grupos adicionais;
- tomar a união dos dois bancos. Um grupo só é candidato quando não aparece em nenhum dos dois.

A leitura de um único banco ou a busca de qualquer word não nula é insuficiente. O scan também não prova futuras cargas nativas depois dele; por isso a ordem “restaurar → IRQ original → scan/copy → overlay” e o readback condicional no frame seguinte são necessários.

### 5.3 Escolha dos slots

A política segura é:

1. tentar `26`, depois `27`, depois `28`, mas somente se o bitmap dos dois bancos permitir;
2. reservar o primeiro grupo escolhido antes de procurar o segundo;
3. usar grupos diferentes para branco e verde/menu;
4. se não houver segundo grupo, usar apenas a variante que couber ou manter a palette nativa D;
5. nunca copiar fonte para D, nem para um grupo apenas porque aparece zerado numa captura.

O estado em `0xFF7F00..0xFF7F20` já é usado pelo V6 (`P1/P2`, menu, HUD, `MENU_BUF`); a fonte V6 não referencia `0xFF7F40..0xFF7F7F`, portanto os dois blocos de backup propostos (`0xFF7F40..0xFF7F5F` e `0xFF7F60..0xFF7F7F`) não colidem com o assembly V6 atual. Ainda assim, antes de usar em ROM, fazer readback/trace da WRAM nativa; a ausência de referência no wrapper não é prova de que o jogo inteiro nunca usa esses bytes.

Metadados mínimos fora dos blocos de 32 bytes: flag válido, página/base usada, grupo branco, grupo verde, assinatura baixa de 16 words de cada cópia. Não misturar esses metadados com `MENU_BUF` (`0xFF7F20..0xFF7F3F`).

### 5.4 Copy e restauração com brightness

Para cada word `i` do grupo destino:

```text
backup[i] = read16(dest + 2*i)
borrowed[i] = (backup[i] & 0xF000) | (source[i] & 0x0FFF)
write16(dest + 2*i, borrowed[i])
```

O nibble superior é preservado porque as rotinas nativas em `0x16900` e `0xC90D2` usam `AND #$F000F000` no destino. Na restauração:

```text
now = read16(dest + 2*i)
if (now & 0x0FFF) == borrowed_rgb[i]:
    write16(dest + 2*i, (now & 0xF000) | (backup[i] & 0x0FFF))
else:
    não restaurar este grupo; descartar backup
```

Comparar apenas o nibble RGB é deliberado: brightness pode ter sido alterado legitimamente. Se o nativo copiou outra palette e mudou os 12 bits, restaurar o backup destruiria dados novos; nesse caso deixar o readback nativo intacto é a opção segura.

A origem também deve ser lida no frame atual, não copiada de uma constante antiga: group32/group36/64 podem mudar por carga nativa. Se o readback da origem não tiver a assinatura esperada, não anunciar a cor como branca/verde.

## 6. Fonte branca, fonte verde e limite dos glyphs atuais

O `cps2_tiles.npy` confirma para `0x8030..0x8039` e `0x8041..0x805A` os mesmos pens foreground `{7,9..14}`. A busca de máscaras de transparência encontrou apenas duplicatas conhecidas dos dígitos/A–F e nenhuma cópia flat equivalente para G (`0x8047`). Não existe alternativa segura de GFX sem editar dados gráficos.

O emitter V6 atual (`emit_char`, linhas 630–649) grava `palette D` em `object+6` nos dois bancos. A mudança segura é parametrizar apenas esse emitter para o grupo escolhido, sem modificar `c7d40/c7d88`, sem modificar `0x10034/0x1004A/0x1837C/0x18390` e sem alterar palettes nativas.

Para cores:

- **Branco completo:** group32 não basta para os glyphs atuais, pois `pen7=F008`; group64 é a fonte nativa flat-white observada (`pens0..14=FFFF`, pen15 transparente), condicionada à confirmação do caminho sprite. Outra opção seria sintetizar um grupo dinâmico com pen7 também branco, mas isso é uma escrita temporária somente no slot que o bitmap comprovou livre.
- **Verde:** group36 fornece a rampa nativa observada nos pens8..14, com o mesmo pen7 `F008`; é uma rampa de foreground com o contorno/pen7 existente, não uma fonte flat integral.
- **D fallback:** usar D intacta mantém o gradiente azul→rosa/amarelo→branco; não é white flat, porém não introduz risco de palette.
- **Scroll1:** os attrs do mapa (`0`, `3`, `0D`) selecionam a aparência nativa do serviço, mas a célula é 8×8. Não resolve diretamente o HUD compacto 12px do emitter sprite: não há equivalência 1:1 entre um glyph sprite 16×16 e uma célula Scroll1; uma adaptação exigiria outro layout de tilemap e quatro posições por glyph 16×16.

## 7. Caveats que precisam ser tratados antes de qualquer teste

1. **Base/página ativa:** salvar a página/base real usada no frame. `0xC90AE` prova stride de `0x400` por página e `0x20` por grupo; `0x16900` também pode endereçar grupos dinâmicos. Não assumir `0x900000` nem `FF8030<<8` sem readback validado.
2. **Dois bancos de objetos:** object RAM troca entre `0x700000` e `0x708000`; o V6 já duplica cada record em `+0x8000`. O bitmap deve ser a união dos dois bancos.
3. **Critério de ativo:** attr não nulo em registro morto não é ownership atual. Usar X/Y/tile e limites do objeto; em dúvida, considerar ocupado (falso positivo é seguro).
4. **Páginas/tilemaps:** o scan de objetos não prova que uma palette não será usada por tilemap ou por uma carga futura da IRQ. A política dinâmica só é conservadora para o período entre o copy e a próxima restauração; manter readback/assinatura e não chamar o grupo “reservado”.
5. **Brightness:** não copiar 16 words cegamente; preservar nibble alto do destino e comparar/restaurar somente os RGB baixos, conforme as rotinas nativas.
6. **Fonte de cor:** não chamar group32 de branco integral enquanto pen7 não for tratado. Para branco plano, validar group64 como fonte de cor e copiar somente para um slot confirmado livre.
7. **D compartilhada:** mesmo que nenhum objeto nativo D apareça numa captura de serviço, os stores estáticos e os carregadores dinâmicos provam ownership compartilhada. D não é fallback de escrita.
8. **Sem espaço:** se a varredura não encontrar slots distintos, manter D intacta e não desenhar a variante que exigiria copy. A segurança vale mais que forçar white/green.

## Decisão

**Aprovada como rota de engenharia para investigação/teste readback-only:** alocação dinâmica por frame, dois bancos, grupo confirmado livre, copy de 32 bytes preservando nibble alto, restauração condicional por assinatura RGB e estado de página salvo.

**Não aprovada ainda para ROM:** uso de `FF8030<<8` sem prova de que seja a base ativa, uso de group64 como palette sprite sem validar o caminho de seleção, ou chamar `26..28` de slots livres sem bitmap nos dois bancos. Palette D permanece somente leitura/uso nativo.

## Referências locais

- `/home/ubuntu/work/ssf2x_analysis/HUD_V7_SYSTEM_FONT_REVIEW.md`
- `/home/ubuntu/work/ssf2x_analysis/AVALAUNCH_V6_WORK_STATE.md`
- `/home/ubuntu/work/ssf2x_analysis/disasm_all.txt`
- `/home/ubuntu/work/ssf2x_analysis/ssf2xjr1_disasm_all.txt`
- `/home/ubuntu/work/ssf2x_analysis/v6_gfx_analysis/cps2_tiles.npy`
- `/home/ubuntu/work/ssf2x_analysis/v6_gfx_analysis/one_pen_patterns.json`
- `/home/ubuntu/work/ssf2x_analysis/tools/mame_v7_service_font_probe.lua`
- `/tmp/ssf2x-v7-service/service-vram-1500.bin`
- `/tmp/ssf2x-v7-service/service-palette-1500.csv`
- `/tmp/ssf2x-v6-palette/PALETTE_RUNTIME.log`
- `/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated/ssf2x_training_avalaunch_v6.s`
