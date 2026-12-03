# Auditoria estática de viabilidade — ROM10 / reversals Fightcade

**Data da auditoria:** 2026-11-21  
**Workspace:** `/home/ubuntu/work/ssf2x_analysis`  
**Base somente-leitura:** `prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated`  
**Escopo:** confirmar capacidade física/endereço, ocupação v8, limite de objetos/menu e se o CPU nativo consome os campos de reversal da referência local. Não foram implementados patches, não houve escrita de ROM/RAM, não foram executados builders nem validação runtime nesta auditoria.

## Veredito executivo

**Cabe fisicamente na EPROM10 e é tecnicamente viável em espaço de ROM; não é viável declarar “reprodução Fightcade completa por personagem” como pronta apenas com o v8 atual.**

A EPROM10 tem 0x80000 (524288) bytes e o payload atual tem 9812 bytes. A janela CPU é exatamente `0x380000..0x3FFFFF`; o payload ocupa `0x380000..0x382653` e a faixa posterior é FF. A folga de ROM é ampla. O limitante real é integração: o v8 já reserva conservadoramente toda a scratch RAM `FF7F00..FF7F7F`, já usa o orçamento máximo de **81 objetos** no pior menu e não contém a máquina de estados Fightcade para hit/block/wakeup, throws/autofire ou custom replay.

A imagem CPU nativa confirma que o jogo já possui consumidores para os campos de reversal no objeto do lutador: `+0x169` (flag), `+0x16A` (ID), `+0x16B` (strength) e `+0x16D` (flag especial do Boxer). Isso confirma uma rota nativa de disparo de golpes especiais. **Não confirma que os triggers Fightcade estejam implementados no v8:** na referência, a decisão de quando armar/disparar é feita pelo Lua e por um patch que impede a limpeza do flag; essa lógica não aparece no assembly v8 atual.

## 1. Capacidade, hashes e endereçamento

| Artefato | Tamanho | SHA-256 | CRC32 | Interpretação |
|---|---:|---|---|---|
| `chips/ssf2xjdi_training.10` | 524288 (`0x80000`) | `7dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10` | `4d7cbbd7` | ordem física da ROM10/EPROM |
| `payload.bin` | 9812 (`0x2654`) | `d79eedee74d21a9ad29d010a700fe3892dca386c332949916e38ea9d5f812705` | — | payload big-endian lógico |
| `ssf2xjdi_training_cpu.bin` | 4194304 (`0x400000`) | `2e34e798c9274167ebb577f10e6f89b54514be8d07dc066266718fa49c21367f` | `efc6787b` | imagem CPU bruta de 4 MiB |
| janela CPU `0x380000..0x3FFFFF` | 524288 (`0x80000`) | `a367820e2206e61f9664c471e94250aded99b7cec2c5d1a1bf07b830b139885c` | — | região correspondente à ROM10 |

Verificações determinísticas feitas sobre os bytes:

- `cpu[0x380000:0x380000+9812] == payload.bin` exatamente.
- O payload ocupa CPU `0x380000..0x382653` inclusive.
- `cpu[0x382654:0x400000]` é a cauda física contígua FF.
- A representação física da EPROM é word-swapped em relação à janela CPU: para cada par, `chip[2k:2k+2][::-1]`; a sequência resultante é **idêntica byte a byte** a `cpu[0x380000:0x400000]`.
- A cauda contígua FF física é `0x7D9AC = 514476` bytes, dos offsets de chip `0x2654..0x7FFFF`; não é apenas uma inferência por “tamanho livre”. Há FFs internos no payload, portanto “bytes FF totais” e “cauda FF contígua” não são a mesma métrica.
- Ocupação nominal do payload: 9812/524288 = **1,87149%**; cauda disponível depois do payload: **98,12851%**, aproximadamente 502,418 KiB.

**Conclusão de capacidade:** sim, a EPROM10 de 524288 bytes comporta folgadamente um patch nativo adicional. Isso é uma conclusão de capacidade e mapeamento estático, não uma autorização de gravação nem uma validação elétrica da placa/socket.

## 2. Compatibilidade Avalaunch / `dead_cps2`

A árvore local documenta a base como o caminho nativo não criptografado `ssf2xjr1d/dead_cps2`, com região main CPU de 4 MiB e ROM10 como extensão em `0x380000`. O manifesto v8 registra `romset_only_changed_member: ssf2xjdi_training.10`, `fixed_entrypoints_preserved: true` e ROM3/ROM4/GFX/áudio inalterados.

O raw disassembly também confirma os pontos de integração já presentes na imagem CPU:

- `0x00001C12`: salto para `0x380C04` (entrada principal de input).
- `0x00001C26`: salto para `0x380C1E` (auxiliar IN1).
- `0x000E9972`: salto para `0x380C38` (entrada core de input).
- `0x0007F06E`: salto para `0x380BB2` (gate de stun).
- `0x380000`: wrapper v8; `0x380C04` e `0x380C38` encaminham aos helpers de direção em `0x381E86`/`0x381E8E`.

O v8 atual substitui apenas os gates de direção e preserva a política existente de input/treino. Não há, no assembly v8, um patch de reversal equivalente ao patch Fightcade que NOPa a limpeza de `+0x169`. Portanto, a compatibilidade Avalaunch/dead_cps2 é boa para **adicionar** uma extensão no tail da ROM10, mas uma implementação futura deve preservar os entrypoints acima e não assumir que os offsets locais do payload possam permanecer fixos.

## 3. Scratch RAM v8: `FF7F00..FF7F7F`

O intervalo tem 0x80 = 128 bytes. O uso explícito e conservador é:

| Faixa | Uso v8 |
|---|---|
| `FF7F00..FF7F0D` | opções, estado do menu, contador/input anterior, posição e fight-seen |
| `FF7F0E..FF7F0F` | assinatura word `0x5458` |
| `FF7F10..FF7F15` | HUD/menu/guard de saída; `FF7F15` é presentation-active |
| `FF7F16..FF7F1F` | estado de slots/paletas/fontes |
| `FF7F20..FF7F2F` | `MENU_BUF` |
| `FF7F30..FF7F33` | `FONT_NATIVE_MASK` |
| `FF7F34` | `DIR_MODE_V8` — 0 livre, 1..8 direções absolutas |
| `FF7F35` | `DIR_CAPTURE_V8` |
| `FF7F36..FF7F37` | word cache ativo-low do input P2 |
| `FF7F38..FF7F39` | validade/banco do cache de fonte |
| `FF7F3A..FF7F3F` | padding dentro da área reservada; não deve ser tratado como livre sem mapeamento |
| `FF7F40..FF7F5F` | backup de fonte branca |
| `FF7F60..FF7F7F` | backup de fonte verde |

O manifesto confirma `scratch_used_max = 0xFF7F7F`; o próprio source declara os backups até `FF7F7F`. Assim, para esta auditoria, **não há RAM livre segura dentro de `FF7F00..FF7F7F`**. Os poucos bytes sem símbolo não são uma expansão autorizada: reutilizá-los exigiria mapear escritores/leitores nativos e revalidar IRQ, menu, paleta e restauração. Também não se deve inferir que `FF7F80+` seja livre sem um mapa separado.

## 4. Objetos e menus

O source v8 define:

- `OBJ_FIRST = 0x701368` = objeto 621.
- `OBJ_END = 0x7015F0` = endereço exclusivo do marcador/terminador do objeto 702.
- `(0x7015F0 - 0x701368) / 8 = 81` registros de 8 bytes.
- Último slot autorizado: `0x7015E8..0x7015EF` (objeto 701).
- Marcador não tocado: `0x7015F0` (objeto 702).
- Banco espelhado: primeiro `0x709368`, último `0x7095E8..0x7095EF`, marcador `0x7095F0`.

`clear_overlay_tail` e `emit_char` testam o limite exclusivo e escrevem/limpam os dois bancos sem atingir o marcador. O manifesto registra `worst_case_dummy_menu_objects = 81`. Portanto, a folga de ROM **não** permite simplesmente acrescentar dezenas de linhas na mesma página: reversals exigiriam paginação/reuso de slots, labels compactos ou um submenu por personagem. O limite de renderização 81 e a RAM reservada são independentes da enorme cauda FF da ROM.

## 5. Campos de reversal concretos na RAM do lutador

A referência local `games/ssf2xjr1/memory_addresses.lua` usa bases:

- P1 base `FF844E`.
- P2 base `FF884E`.

Offsets relevantes da referência:

| Campo | Offset | P1 | P2 | Observação |
|---|---:|---:|---:|---|
| state | `+0x03` | `FF8451` | `FF8851` | estado do lutador |
| substate | `+0x04` | `FF8452` | `FF8852` | knockdown/estado auxiliar |
| hitfreeze | `+0x47` | `FF8495` | `FF8895` | marcação de impacto |
| hitstun | `+0x11D` | `FF856B` | `FF896B` | janela de hit/block |
| current input | `+0x392` | `FF87E0` | `FF8BE0` | input atual |
| previous input | `+0x394` | `FF87E2` | `FF8BE2` | edge/autofire |
| reversal flag | `+0x169` | `FF85B7` | `FF89B7` | todos menos Boxer |
| reversal ID | `+0x16A` | `FF85B8` | `FF89B8` | byte de move |
| reversal strength | `+0x16B` | `FF85B9` | `FF89B9` | byte de força |
| Boxer reversal flag | `+0x16D` | `FF85BB` | `FF89BB` | flag separado para Boxer |

A referência declara explicitamente, em `ssf2xjr1.lua`:

- Linhas 1895–1897: o patch Fightcade NOPa a linha que limpa `+0x169` a cada frame; `+0x169 = 1` faz o personagem tentar o ID em `+0x16A`.
- Linhas 1908–1917: `setReversal` arma flag/flag Boxer e escreve ID e strength.
- Linhas 1959–2023: throws exigem manipulação de `+0x394` para autofire, direção relativa ao facing e exceções de personagem.
- Linhas 2031–2074: custom sequence usa hitfreeze, being-hit/being-thrown e playback do replay.
- Linhas 2093–2188: seleção de trigger, reroll e distinção hit-only/knockdown/wakeup.

## 6. Disassembly raw independente: consumo nativo confirmado

Os arquivos passivos gerados com `m68k-linux-gnu-objdump -b binary -m m68k:68000` usam a imagem CPU bruta big-endian, sem símbolos ELF nem o assembly como fonte de decodificação:

- [`native_disasm_cpu_raw_v8.txt`](native_disasm_cpu_raw_v8.txt)
- [`native_disasm_reversal_windows_cpu_raw_v8.txt`](native_disasm_reversal_windows_cpu_raw_v8.txt)

Evidências principais nas janelas de `native_disasm_reversal_windows_cpu_raw_v8.txt`:

| CPU | Bytes/instruções relevantes | Leitura |
|---:|---|---|
| `0x7F862` | `422E 016D` — `CLR.B (A6+0x16D)` | rotina nativa limpa o flag especial do Boxer |
| `0x7F87A` | `4A2E 0169` — `TST.B (A6+0x169)` | flag é condição de entrada |
| `0x7F880` | `0C2E 0008 016A` — compara ID | ID seleciona dispatch |
| `0x7F896` | `1D6E 016A 0088` — copia ID | ID alimenta o estado nativo do golpe |
| `0x7F97C` | `4A2E 016D` | trata caminho do Boxer |
| `0x7F982` | `1D7C 0002 016A`; `0x7F988` `1D41 016B` | preenche ID/strength nativos |
| `0x7F998..0x7F99E` | testa `+0x169` e arma `+0x16D` | ligação entre flag geral e Boxer |
| `0x80BAC` | `TST.B +0x169`; compara `+0x16A` 6/8; copia ID | outro dispatch de personagem |
| `0x80CD6..0x80D02` | testa `+0x16D`, escreve `+0x16A/+0x16B`, testa `+0x169` | consumidor de força/flag |
| `0x82136` | `CLR.B +0x16D` | segundo caminho que limpa Boxer |
| `0x82152..0x821A0` | lê `+0x392/+0x394`, escreve `+0x16A/+0x16B` | input/edge e seleção de golpe |
| `0x827B0..0x82806` | testa `+0x169`, lê `+0x16A/+0x16B` | dispatch adicional por ID/força |

**Conclusão do disassembly:** existe consumo nativo real e repetido dos quatro campos. A forma menos invasiva de reproduzir especiais é preservar o contrato desses bytes e adicionar uma rotina de trigger no tail ROM10, não simular o golpe escrevendo estado/X/Y/animation.

**Limite da conclusão:** o raw nativo mostra o consumidor/dispatcher, mas não mostra o orquestrador Fightcade “depois do hit”, “depois do block” ou “no wakeup”. Na referência, esses eventos são detectados no Lua por `hitfreeze_counter`, `hitstun_counter`, transições de `state`/`substate` e replay state. Logo, a prova é “native entry consumes the fields”, não “v8 já executa reversals”.

## 7. Inventário determinístico por personagem

A tabela abaixo foi obtida por uma varredura determinística do único `character_specific.lua` local; não é uma rodada de pesquisa individual por lutador. `specials=true` conta declarações de especial com `reversal=true`, não a expansão final de cada variação/strength no menu.

| Personagem | specials `reversal=true` | `new_only=true` | `charge_move=true` | throws |
|---|---:|---:|---:|---:|
| Blanka | 7 | 3 | 3 | 1 |
| Boxer | 7 | 3 | 6 | 2 |
| Cammy | 5 | 2 | 0 | 4 |
| Chun-Li | 5 | 2 | 1 | 2 |
| Claw | 7 | 2 | 5 | 2 |
| Dee Jay | 5 | 2 | 5 | 4 |
| Dhalsim | 4 | 2 | 0 | 2 |
| Dictator | 5 | 1 | 5 | 2 |
| E. Honda | 5 | 2 | 3 | 3 |
| Fei Long | 4 | 2 | 0 | 4 |
| Guile | 3 | 1 | 3 | 2 |
| Ken | 6 | 4 | 0 | 4 |
| Ryu | 5 | 1 | 0 | 4 |
| Sagat | 4 | 1 | 0 | 2 |
| T. Hawk | 3 | 1 | 0 | 3 |
| Zangief | 6 | 2 | 0 | 4 |
| **Total da varredura** | **81** | **31** | **31** | **45** |

Há ainda 7 declarações `reversal=false` no inventário local. A referência expande variações, força, old/new character e throws em opções de GUI; portanto 81 não deve ser tratado como “81 bytes de tabela” nem como o número final de botões.

## 8. Estimativa hipotética de tamanho (não compilada)

Estimativa de engenharia, **não** um tamanho de build:

- trigger/estado mínimo, seleção de personagem e escrita de flag/ID/strength: aproximadamente 1–3 KiB;
- tabela compacta de moves/strength/flags para os 16 personagens: aproximadamente 0,5–2 KiB se codificada, sem labels longos;
- menu paginado, labels e seleção de variações: aproximadamente 2–8 KiB;
- exceções de throws, Boxer, old/new e charge: aproximadamente 2–6 KiB;
- total plausível de um primeiro protótipo nativo sem custom replay: **8–20 KiB**;
- uma implementação mais completa com labels, paginação robusta e buffers auxiliares: **16–32 KiB**.

Mesmo um envelope hipotético de 64 KiB cabe na cauda FF atual. Isso não prova que caiba em RAM nem que a temporização seja correta. Custom replay, sobretudo, não é apenas “mais ROM”: requer formato/buffer de entradas, estado de playback, sincronização de frame e integração com o input/edge path.

## 9. Riscos principais, em ordem

1. **Primeiro frame legal / off-by-one — risco máximo.** A referência dispara em janelas específicas de `hitstun_counter` (por exemplo 0x69/0x7A/0x90), em hitfreeze e em transições de wakeup. O consumidor nativo limpa/recicla flags em vários caminhos. Um patch pode acertar o ID e ainda sair um frame cedo/tarde, perder blockstun ou disparar durante knockdown.
2. **Throws/autofire — risco muito alto.** Fightcade NOPa a atualização de `+0x394` e escreve 0 para fazer cada input ser uma nova borda; também usa direção relativa ao facing e exceções Blanka/Honda. O v8 atual preserva o input normal e não implementa essa alteração. Só escrever `+0x169..+0x16B` não reproduz throws.
3. **Custom sequence/replay — risco muito alto.** A referência depende de `recording.playback`, replay editor, hitfreeze/being-thrown e buffers de input. Não há correspondente nativo no v8; não deve ser prometido como extensão ROM10 simples.
4. **Charge moves — risco alto.** Há 31 entradas `charge_move=true`, com endereços de carga e sequências que variam por personagem. O disparo precisa respeitar a carga já existente, força e o momento legal; um setter de ID/strength isolado não garante a carga.
5. **Boxer/old-new/IDs especiais — risco alto.** Boxer usa flag separado `+0x16D`; vários caminhos nativos limpam esse byte. Old/new altera opções e há correções específicas de RAM na referência.
6. **Menu e RAM — risco alto de interface.** O espaço de ROM é abundante, mas o pior menu já consome 81 objetos e a scratch v8 inteira está reservada. A solução precisa paginar e mapear RAM nova, não apenas adicionar linhas/bytes no menu atual.
7. **Placa/EPROM — risco não medido nesta tarefa.** A equivalência de bytes/endereço foi confirmada estaticamente, mas Windows real, placa e socket não foram testados neste trabalho.

## Confiança e limites

- **Alta:** tamanho/hash/CRC, cauda FF contígua, mapeamento word-swapped, janela CPU e contagem de objetos; confirmados por leitura byte a byte e aritmética de endereços.
- **Alta:** que o CPU nativo consome `+0x169/+0x16A/+0x16B/+0x16D`; confirmado por disassembly raw independente em múltiplas rotinas.
- **Alta:** semântica do script Fightcade local e endereços P1/P2; confirmados diretamente em `memory_addresses.lua` e `ssf2xjr1.lua`.
- **Média:** tamanho hipotético e rota de integração de um futuro patch; são estimativas de engenharia, não compilação nem teste.
- **Baixa/indeterminada:** comportamento runtime de reversals no v8, frame-accuracy, placa e EPROM gravada; **não validados** nesta auditoria.

Nenhum patch foi implementado, nenhuma ROM foi escrita, nenhuma RAM foi escrita/testada e nenhum builder foi rerun. Os únicos artefatos novos desta auditoria são este relatório e os dois disassemblies passivos na pasta `reversal_feasibility/`.
