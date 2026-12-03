# Fontes consultadas

- Script de treino Lua do Pof para SSF2X/Fightcade: https://github.com/poliva/ssf2xj/blob/master/lua/pof-ssf2x-training2020.lua
  - Secção `determine_char`: identifica Boxer/Balrog pelo ID 0x0A e exibe seis bytes de RAM para P1 e P2: Ground Straight 0xFF84CE, Ground Upper 0xFF84D6, Straight 0xFF852B, Upper Dash 0xFF8524, Buffalo Headbutt 0xFF850E e Crazy Buffalo 0xFF8522; P2 usa +0x400.
- Repositório do Pof: https://github.com/poliva/ssf2xj
  - Inclui versões Lua e configuração FBA de watchers/cheats dos golpes.
- Modo de treino genérico FBNeo: https://github.com/peon2/fbneo-training-mode
  - Lista suporte a Super Street Fighter II X/Turbo.
- Repositório do REA, usado antes para compreender agentes de análise binária: https://github.com/morluto/rea
- MAME driver/listxml local confirma ssf2xj key ROM de 20 bytes; a chave informada pelo usuário (010002400008704380000011c0a0d68103a950a4) calcula CRC32 160d1424 e SHA1 187baff83b54acfdcedd9b9222a4cc768040c622, igual aos hashes esperados por MAME para ssf2xj.key.
- Documentação oficial do debugger MAME: https://docs.mamedev.org/debugger/index.html
  - Descreve a ativação com `-debug`, os scripts de debugger via `-debugscript` e a sintaxe geral para endereços/espaços de memória; consultar a referência de comandos antes de preparar watchpoints de RAM.
- Comandos de watchpoint do debugger MAME: https://docs.mamedev.org/debugger/watchpoint.html
  - `wpset`/`wpdset` aceitam endereço, comprimento, tipo, condição e ação; a documentação inclui `wpaddr`, `wpdata` e ações que imprimem PC/dados e retomam com `g`.
- Código oficial de ajuda do debugger MAME: https://github.com/mamedev/mame/blob/master/src/emu/debug/debughlp.cpp
  - Documenta `trackmem` (registra o PC de cada escrita) e `pcatmem` (consulta o PC que escreveu um endereço). Preferir watchpoint com ação condicionada para limitar o log ao HP/super do SSF2X.
- Referência oficial de comandos de memória do debugger MAME: https://docs.mamedev.org/debugger/memory.html

- Driver oficial MAME CPS-2: https://github.com/mamedev/mame/blob/master/src/mame/capcom/cps2.cpp#L9453-L9461
  - O bloco `ROM_START(ssf2xjr1)` declara `CODE_SIZE` (4 MiB) e sete chips de 0x80000 bytes nos offsets 0x000000–0x300000; não declara chip para 0x380000–0x3FFFFF. Isto é o mapa do set emulado, não prova por si só o socket físico da placa do usuário.
- Guia comunitário de conversão CPS-2: https://www.arcade-projects.com/threads/the-definitive-guide-to-cps2-conversions.10778/
  - Descreve ROM1–2 como QSound e ROM3–10 como posições de programa; cita EPROM 27C4096 (4 Mbit/512 KiB) para código de programa e ressalta que PAL3, jumpers e pinout precisam corresponder. A fonte torna plausível uma oitava posição física, mas não identifica a revisão nem confirma o roteamento do B-board específico do usuário.

- Framework atual de treino FBNeo/Fightcade: https://github.com/peon2/fbneo-training-mode (HEAD consultado: `bf3541e1d4f586f76f401617af4fa842447591de`; changelog em `v0.26.07`, SSF2T declara integração de Pof/Asunaro).
  - `code/input.lua`: menu interativo abre ao manter Coin por mais de `3 × coinleniency` (Coin é processada na soltura); com valor default 10 frames, limiar de hold é >30 frames; também aceita sequência de 4 Coin presses curtos. Com o menu já aberto, Coin mantida por pelo menos `coinleniency` fecha a GUI. Navegação de GUI usa edges de direções cardinais.
  - `games/ssf2t/guipages.lua`: Stun/Dizzy do P2 = Normal (`-1`), Off/nunca dizzy (`0`), On/sempre dizzy (`1`).
  - `games/ssf2t/ssf2t.lua`: “Health Always Full” usa `trainingmaxhealth=0x7FFF` e os campos de vida/backup/HUD; o wrapper antigo que escrevia `0x90` não equivale ao valor máximo do código atual. Meter máximo configurado é `0x30`. Para Boxer, o HUD usa os contadores P1 em `FF84CE` (Ground Straight), `FF84D6` (Ground Upper), `FF852B` (Straight), `FF8524` (Upper Dash), `FF850E` (Buffalo Headbutt), `FF8522` (Crazy Buffalo); P2 = +0x400.
  - `games/ssf2t/addon/addons.lua`: addons como `walkSuper.lua` e `boxerStandingDownChargeGlitch.lua` existem, mas ficam fora do escopo atual.
  - Código-fonte: https://github.com/peon2/fbneo-training-mode/tree/master/games/ssf2t e https://github.com/peon2/fbneo-training-mode/blob/master/code/input.lua

- Código oficial MAME CPS-2, mapa `0x700000–0x701FFF` como janela write-only para `cps2_objram_w<0>` — o banco físico segue o seletor, não é fixo e `0x708000–0x709FFF` como janela de leitura/escrita selecionada: https://github.com/mamedev/mame/blob/master/src/mame/capcom/cps2.cpp
  - Ler diretamente `0x701368` não valida o que foi escrito; para observar o banco físico 0, deve-se usar `0x708000 + offset` após selecionar o banco complementar apropriado. `cps2_objram_latch` copia o banco ativo para o buffer de sprites em VBlank, então a RAM CPU e a lista efetivamente desenhada podem divergir pela fase do quadro.

- Versão exata MAME 0.264 consultada para mapear `cps2_objram1_w`, `cps2_objram2_w` e `cps2_objram_bank_w`: https://github.com/mamedev/mame/blob/mame0264/src/mame/capcom/cps2.cpp
  - `0x700000` escreve no banco selecionado; `0x708000` lê/escreve no oposto. A validação do menu passou a consultar shares sem trocar seletor, e o wrapper atual espelha seu overlay nos dois bancos.
- Núcleo 68000 MAME 0.264 e os espaços program/opcodes: https://github.com/mamedev/mame/blob/mame0264/src/devices/cpu/m68000/m68000.cpp
