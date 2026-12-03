# HUD V6 — revisão read-only de contraste

**Escopo.** SSF2X Japão 940223 / CPS2 / 68000. Esta revisão trata somente da apresentação do HUD V5. Não executei MAME/browser e não alterei ROMs, snapshots, scripts, fonte V5 preservada ou decoders.

## Conclusão executiva

A fonte V5 continua usando registros de sprite de 16×16 com tile `0x8000 + ASCII` e palavra de palette `+6 = 0x000D`. O caminho seguro, sem alterar a cor do jogo inteiro, é pôr atrás dos glyphs um sprite/tile já existente que desenhe uma máscara azul usando **um pen real de cor diferente de 15**; a fonte pode continuar em palette D. Isso evita clonar ou modificar a palette compartilhada.

A clonagem da palette D é possível em termos de endereço, mas **não há palette de sprites reservada/segura provada** no disassembly. Portanto não recomendo escolher arbitrariamente `0x17`, `0x18`, `0x1E`, `0x1F` ou outro índice e chamá-lo de reserva. Um clone só deve ser usado depois de um readback/trace de runtime que prove a posse do slot em todos os estados relevantes.

## Evidência do caminho da fonte e da palette

- Os emissores nativos em `0x0FFA6`, `0x10034`, `0x1004A`, `0x1837C` e `0x18390` escrevem `movew #13, object+6`. O V5 reproduz isso em `emit_char` (`ssf2_training_avalaunch_v5.s`, `+6 = 0x000D`) nos dois bancos de objetos.
- A rotina nativa em `0xC90AE–0xC90CC` calcula endereços de palette com stride de `0x20` bytes: `0x900000 + (field40 << 10) + (field41 << 5)`. Assim, para o banco/base usado pela fonte, palette D (13) corresponde a `0x9001A0–0x9001BF` — 16 words/pens, não uma paleta de 32 words.
- A carga nativa em `0x16900–0x16976` escreve um grupo de `0x20` bytes em `0x900000 + d2*0x20`; a rotina de inicialização em `0x13926–0x1394A` copia 23 grupos (`0..22`) da tabela ROM `0x0D3E3C` para `0x900000`. Isso confirma o layout de grupo de 16 pens e a localização de D, mas não transforma os grupos 23–31 em reserva.
- O reset inicial em `0x7FE–0x818` limpa `0x900000–0x903FFF`; depois o jogo mantém regiões de palette em `0x900000`, `0x900400`, `0x900800` e `0x900C00`. O código de manutenção de palette itera/endereça grupos inteiros e não fornece uma marca de “livre para hack”.

## Por que palette D não pode ser recolorida globalmente

D não é demonstravelmente exclusiva da fonte. Além dos emissores de texto, o caminho nativo em `0xC7CFE–0xC7D50` e `0xC7D5A–0xC7D92` gera objetos derivados de dados dinâmicos e grava `#13` em seus registros (`0xC7D40` e `0xC7D88`). Logo, modificar `0x9001A0–0x9001BF` para criar o fundo mudaria outros sprites/efeitos que usem D, contrariando o requisito de contraste restrito ao HUD.

O mesmo impede afirmar que o grupo 23 é seguro: ele seria endereçado em `0x9002E0–0x9002FF` (`0x900000 + 23*0x20`), mas o gerenciador nativo pode escrever grupos da página e o disassembly já usa índices altos, inclusive `+6 = 0x001F` em `0x1856C/0x18580` e `0xBE3A0/0xBE3B4`. A tabela inicial ter 23 grupos não é prova de reserva em runtime.

## Pens e transparência

- **Pen 15 é transparente** no caminho normal de sprite CPS2 (`prio_transpen`/pen transparente); não usar pen 15 como preenchimento de tarja.
- O fundo precisa usar um pen de cor efetivamente desenhado, por exemplo o pen azul que o readback MAME identifique na palette D ou na palette do tile escolhido. O número RGB exato do azul não foi inventado aqui porque esta etapa é read-only e não tem readback novo; deve ser confirmado pelo parent na fonte/readback de palette.
- A palette não cria opacidade nem converte pixels transparentes em sólidos. Ela apenas muda a cor dos pens que já existem no tile. Um tile cujo padrão seja majoritariamente pen 15 continuará vazado.

## Solução recomendada para V6

1. **Não alterar `0x9001A0–0x9001BF` e não trocar a palette D dos 59 glyphs V5.** Manter `+6 = 0x000D` no texto.
2. Usar um tile/padrão GFX já existente, após o decoder CPS2 oficial/unshuffle corrigido pelo parent, como sprite underlay atrás de cada linha/agrupamento do HUD. O padrão deve ter área de máscara com um pen azul não-15 e deixar pen 15 apenas nos vazios desejados.
3. Emitir o underlay antes dos glyphs, na mesma camada/prioridade que o parent confirmar, para que os caracteres permaneçam legíveis. A geometria do HUD V5 é 2 colunas × 3 linhas, 12 px; o orçamento comunicado é cerca de 20 sprites para o underlay, enquanto os 59 glyphs continuam nos slots reservados 621–701.
4. Se o tile escolhido usar um pen de D, isso é aceitável **somente** como uso da palette existente: não se deve recolorir D. Se o azul necessário não existir em D, selecionar outra palette já usada pelo próprio tile, sem declarar que ela é reservada; ou abandonar esse padrão e manter o fallback preto já validado.

Essa abordagem muda somente objetos adicionais do HUD e pixels dos tiles que o parent selecionar. Não altera palette global, `pen15`, tilemap, mecânica, registradores de gameplay ou a fonte original.

## Opção de clonagem — condição e limitação

Em tese, um clone de D faria:

```text
origem:  0x9001A0..0x9001BF   (palette D, 16 words)
destino: 0x900000 + N*0x20    (grupo N)
objeto:  +6 = N                (nos objetos V5 que usarem o clone)
```

Mas isso só é seguro se um trace/readback provar que `N` não é usado por sprites nativos, efeitos, loaders de palette ou outro banco de objetos durante o jogo e que o conteúdo não é sobrescrito. A análise estática disponível **não fornece essa prova**. Também não há alpha nativo demonstrado que transforme o clone em uma tarja “meio transparente”; a aparência translúcida só pode ser simulada por padrão/dither/pen15 e deve ser descrita como tal.

## Limites importantes

- Não usar “23 grupos carregados na inicialização” como sinônimo de “palette 23 reservada”.
- Não usar pen 15 como azul sólido.
- Não afirmar que o padrão de tile é uniforme/opaco até o decoder CPS2 oficial/unshuffle do parent validar os pens; o decoder auxiliar existente não prova isso.
- Duplicar/contornar o HUD com sprites doubled não cabe no orçamento de 81 registros se a solução exigir mais de aproximadamente 20 sprites de fundo; uma borda/outline por glyph também não cabe para os 59 glyphs.

**Resultado:** solução preferida = underlay azul com tile existente e pen não-15, mantendo fonte/palette D intactas. Clone de palette D = possível apenas como experimento posterior com prova de reserva runtime; não aprovado nesta revisão.
