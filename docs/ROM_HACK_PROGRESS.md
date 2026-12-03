# Protótipo de training mode para SSF2X — progresso técnico

## Base de trabalho

O ZIP original recebido permanece preservado em `/home/ubuntu/upload/ssf2xj.zip` e não foi alterado. Seu SHA-256 registrado é `95fe9fb5b3d2632f5edb3667135498bd0a787f08063dc35febce2459c79e28a2`. Os chips correspondem à revisão japonesa **940223**, set MAME `ssf2xjr1`; a chave fornecida é a esperada como `ssf2xj.key` nesta revisão. O protótipo usa cópias em `prototypes/ssf2xjr1/`.

Foi feito um round-trip de decifrar/recriptografar sem modificações; os seis chips de programa específicos da revisão foram recriados byte a byte e a cópia iniciou no driver MAME `ssf2xjr1`. A execução de teste do Boxer também confirmou que os endereços de RAM dos scripts do Pof continuam válidos. O candidato atual é a **v3 validada no MAME**, em `prototypes/ssf2xjr1/training_candidate_v3/`; a v2 está preservada para rollback. Não é seguro chamá-la de gravável: a ROM10 física não foi confirmada. As seções anteriores abaixo são histórico; a seção v3 ao final registra o estado atual.

## Camadas de vídeo e prova de texto

A implementação MAME descreve Scroll 1 como tilemap de tiles 8×8, Scroll 2 como 16×16 e Scroll 3 como 32×32. O registrador CPS-A de Scroll 1 observado na partida foi `0x804102`, com valor `0x90C0` (base de VRAM `0x90C000`), X `0xFFC0` (-64) e Y `0`. Uma escrita temporária ampla em Scroll 1 produziu artefatos visíveis no cenário, provando que a layer é gravável em memória, mas a decodificação independente da GFX ROM continua inconclusiva e não foi usada para desenhar texto. [1]

A fonte usada pelo HUD foi validada por outro caminho: a object RAM CPS-2 contém sprites em registros de quatro palavras (X, Y, código, atributos), com bank selecionada por `0x8040E0` e atualização/latch no VBlank. [5] Uma sonda MAME substituiu temporariamente os sprites de “BATTLE 01” por “TRAINING”; a captura `prototypes/ssf2xjr1/screenshots/font-test-training-later.png` confirma a troca visível. Para o texto testado, os códigos de letras e dígitos seguem `0x8000 + caractere` e o espaçamento é 8 pixels.

Depois, a sonda `mame_menu_overlay_probe.lua` acrescentou `TRAINING`, `LIFEON`, `SUPERON` e `CHARGE48` nos registros de objetos 621–649. A captura `prototypes/ssf2xjr1/screenshots/menu-overlay-test-margin.png` mostra as quatro linhas durante a luta sem substituir o HUD principal. Os índices não tinham entradas não nulas na lista observada, mas ainda não foram provados como área segura em todos os estados/personagens. A escrita é mantida por Lua após o frame 2190, para acompanhar a seleção/latch da object RAM.

Isto valida somente apresentação de texto em memória volátil do MAME. `LIFEON`, `SUPERON` e `CHARGE48` são rótulos estáticos; não ativam funções, não há navegação por controles e nenhuma alteração foi gravada em ROM. As folhas do decodificador de gráficos e o viewer F4 continuam sem validar uma fonte do Scroll 1; a prova de conceito visual, no entanto, não depende dessa layer.

## Fluxo do 68000 e ponto de integração

A imagem `ssf2xjr1_decrypted.bin` tem 4 MiB. O vetor de reset fornece PC `0x00000332`; a desassemblagem nesse endereço é coerente (por exemplo, `MOVE #$0600,SR` e escritas nos registradores CPS em `0x400000`/`0x8040xx`). Isso confirma que o arquivo é adequado para a análise de opcodes nesses trechos, mas não transforma automaticamente áreas lineares desassembladas em código alcançável.

A amostragem Lua do PC ao fim dos frames usa o estado MAME `CURPC` e encontrou o processador principalmente perto de `0x023C–0x0254`. A desassemblagem dessa faixa mostra uma espera por interrupção seguida de um dispatcher; portanto, esses endereços observados são referências ao loop/espera, não o PC da rotina que decrementa vida ou atualiza super.

O mapa de vetores lido em runtime pelo MAME aponta o autovetor nível 2 (vetor 26, endereço `0x68`) para `0x197C`; os níveis 4 e 6 apontam para `0x19EA` e `0x19FE`. A entrada `0x197C` testa uma flag e segue para `0x1982` ou, em caminho alternativo, `0x19B4`; ambos os ramos salvam/restauram registradores, chamam `0x1A6C` e `0x10EFC`, e terminam em `RTE`. Em uma captura de 4 segundos, o vetor `0x197C` e o ramo `0x1982` tiveram 194 hits contra 240 callbacks de tela; em 10 segundos, tiveram 552 hits contra 600 callbacks. Os totais são compatíveis com uma janela inicial de 46–48 frames sem esse handler e, em seguida, uma chamada por frame; como são totais agregados, a sequência 1:1 ainda não foi provada frame a frame. O ramo `0x19B4` também foi alcançado em uma partida completa. Isso dá evidência forte de um caminho de IRQ de alta frequência, provavelmente apropriado para o hook de frame, mas a fase exata em relação ao VBlank e a segurança do ponto de inserção ainda precisam ser avaliadas. Nenhum desses endereços foi patchado.

## O que o script de treino do Pof faz

A rotina local `pof_training_logic()` roda uma vez por frame enquanto o treino está ativo; não é uma rotina de CPU nem prova de um hook ROM. O estado de treino alterna entre desligado e dois modos ativos; um deles também limpa campos de dizzy/stun. Para recarga de vida, o script escreve words em `0xFF8478`, `0xFF847A`, `0xFF860A` para P1 e `0xFF8878`, `0xFF887A`, `0xFF8A0A` para P2, sob condições de estado do lutador, timer e thresholds; não é simplesmente congelar o byte `0xFF8479`. Para o super, quando `readword(0xFF8008) == 0x000A`, grava byte `0x30` em `0xFF8702` e `0xFF8B02` por frame. A rotina Lua é uma referência funcional; suas condições completas ainda precisam ser adaptadas para código 68000.

Uma prova MAME-only usou `mame_training_ram_both_sides_probe.lua` para escrever esses campos de RAM a cada frame, sem editar ROM nem opcodes. Com Boxer confirmado no frame 1601, os valores de vida de P1/P2 foram restaurados para `0x0090`; leituras antes da escrita observaram dano em 7 frames de P1 e 2 de P2. Quando o estado do jogo chegou a `0x000A`, os dois medidores foram restaurados a `0x30` e permaneceram nesse valor nos readbacks. Isso confirma o comportamento das escritas em ambos os lados no emulador, mas não é ainda uma implementação 68000 gravável.

## Rastreamento dinâmico dos escritores de RAM

Uma sonda read-only sem debugger iniciou luta com Boxer e leu P1/P2 com vida `0x90` no frame 2130; em uma execução, P1 caiu a `0x7D` e o medidor P2 chegou a `0x15`. Essas leituras confirmaram mudanças durante a partida, mas os taps Lua não capturaram o PC das alterações.

O debugger MAME foi então usado com watchpoints alinhados e histórico de instruções. As escritas de inicialização `0x90` passam por `0x3EB6–0x3EC8` (`MOVE.W #$90` para os words de vida P1/P2); esse não é o caminho de dano. Na luta prolongada, as escritas de P1 `0x7B` e `0x66` em `0xFF8478` aparecem no histórico do watchpoint em `0x0BE646`, instrução `SUB.W D6,($2A,A2)`, seguida da lógica de limite/KO próxima. O aumento do super P2 para `0x05` e `0x0A` passa pelo dispatcher `0x0BE6FC–0x0BE702` e chega a `0x4052`, que faz `ADD.B D0,($2B4,FP)` e limita o medidor a `0x30`. O histórico no instante do watchpoint confirmou esses PCs; `pcatmem` chamado dentro da ação ainda reportou o escritor anterior em alguns eventos, então não foi usado como evidência do PC atual.

Esses PCs são caminhos reais para uma futura intervenção em vida/super, mas ainda não resolvem o menu. A busca na faixa descripta coberta pelos sete chips de programa (`0x000000–0x37FFFF`) encontrou três runs de `0x00` com 41 bytes: `0x0CCB2C–0x0CCB54`, `0x0CCB9C–0x0CCBC4` e `0x0CCC0C–0x0CCC34`. A desassemblagem confirmou que não são espaço livre: rotinas em `0x0CCB08`, `0x0CCB78` e `0x0CCBE8` usam esses endereços como tabelas indexadas por PC. Não há runs longos de `0xFF` na faixa dos chips instalados. A faixa `0x380000–0x3FFFFF` não tem chip listado no set MAME; capacidade da placa para expansão não foi confirmada. Portanto, ainda não existe code cave seguro identificado. [6] [7] [8]

Os dois ramos do handler nível 2 chamam `0x10EFC` duas vezes. O candidato corrigido redireciona somente o segundo `JSR` absoluto de 6 bytes em `0x19A8` e `0x19DE` para `0x380000`; as chamadas anteriores em `0x19A2` e `0x19D8` permanecem intactas, para que o wrapper aplique as escritas depois do processamento original. O payload anterior à correção do menu tinha 1.806 bytes, foi encriptado em cópia separada e descriptografado de volta byte a byte. Os bytes nos quatro callsites foram conferidos. A validação é de build/round-trip, não de gameplay: o driver MAME padrão não carrega a ROM10 adicional e a placa física ainda não foi identificada.

Uma checagem de hardware torna essa expansão plausível, mas não confirmada para esta placa: o driver MAME reserva 4 MiB para `maincpu` e carrega sete chips de 512 KiB entre `0x000000` e `0x37FFFF`; não há chip listado em `0x380000–0x3FFFFF`. Um guia de conversão CPS-2 descreve ROM1–2 como QSound e posições ROM3–10 como programa, com EPROMs de 4 Mbit/512 KiB e exigência de PAL/jumpers/pinout corretos. Isso sugere uma oitava posição física potencial, não prova que a placa do usuário tenha o footprint/soquete ou roteamento necessário. [9] [10]

O wrapper em `prototypes/ssf2xjr1/experimental/ssf2x_training_wrapper.s` usa Coin segurada por mais de 30 frames para abrir e por pelo menos 10 frames para fechar, com base no `coinleniency=10` padrão do script atual; Up/Down selecionam, Left/Right ou Button 1 alteram, Button 2 fecha. As sete opções são vida/super para P1 e P2, dizzy do P2 (normal/off/always), posição inicial do dummy (meio/esquerda/direita) e HUD Boxer. Vida e super começam ativos; dizzy off e HUD começam ativos; o HUD alterna duas páginas e cobre seis contadores. As coordenadas de início do dummy e a execução deste payload ainda não foram verificadas em gameplay.

Em 21/11/2026 foi executado um ensaio MAME descartável com o driver padrão: como ele não carrega ROM10, o wrapper foi temporariamente relocacionado para `0x37F8F0` dentro de ROM9 e os hooks de teste apontaram para esse endereço; isso não é o candidato nem um build gravável. A automação iniciou a luta com Boxer e segurou Coin; o log registrou estado `0x000A`, assinatura `0x5452`, `MENU_OPEN=1` e buffer preenchido. A tela real não mostrou o menu. A leitura anterior em `0x701368` era inválida porque o mapa MAME define `0x700000–0x701FFF` como write-only. No segundo ensaio, uma sonda Lua instalou write tap nessa faixa e leu pelo alias `0x708000` com seletor 1; ao confirmar o menu, reportou zero eventos e zeros nos oito words dos registros 621–622. Isso ainda não prova que o 68000 não escreveu: a instalação do tap e a leitura da janela ainda precisam ser validadas independentemente. Resultado firme daquele ensaio: a entrada e o estado do menu funcionavam, mas o menu não aparecia. Esse resultado foi superado pela correção e validação descritas abaixo; a gravação física continua não validada. Captura sem menu: `prototypes/ssf2xjr1/screenshots/mame-wrapper-menu-not-rendered.png`. Log diagnóstico: `/tmp/ssf2x-menu-mame-diag2-bankprobe.log`.

## Menu corrigido e validado em MAME — 21/11/2026

A falha principal era a área scratch `FFB100–FFB12B`: ela se sobrepunha ao pool de atores do jogo. O trace após abrir o menu mostra a rotina de atores em `0x02823E–0x02850A` chegando a código inválido em `0x0242D2–0x0242D6`, seguido pelo reset de software em `0x0002FE` e limpeza da RAM em `0x00082C`. Mover as opções/assinatura/buffer para `FF7F00–FF7F2B` eliminou esse reset no ensaio. Um watchpoint no jogo original, sem hack, não observou escritas de gameplay em `FF7F00–FF7F7F` durante 52 segundos de seleção/luta; isso é evidência para este ensaio, não uma prova de alocação segura em todos os modos.

As coordenadas também foram corrigidas para compensar o offset X de 64 pixels do CPS-2. O título agora é `TRAINING`; a janela mostra três opções e cursor `X`. A rotina emite os mesmos registros nas janelas `0x701368` e `0x709368`, sem alterar o seletor de banco do jogo, e limpa apenas a cauda dos 29 registros em ambos os bancos. Isso eliminou os quadros sem menu vistos no teste anterior. `emit_char` ganhou limite explícito de fim da área reservada.

O candidato final foi executado no endereço real `0x380000`, sem sobrescrever ROM9. Como o driver MAME padrão ignora o chip adicional, `tools/mame_training_menu_validate.lua` funciona apenas como adaptador de carga: instala os bytes físicos de ROM3/ROM10 em `program` e os bytes descriptografados correspondentes em `opcodes`. Depois disso, a Lua só simula entradas, lê memória e salva capturas. Não escreve sprites, opções de treino ou RAM de gameplay. O menu é desenhado pelo wrapper 68000.

A execução de 55 segundos passou por onze checkpoints: abertura por Coin, Down para seleção, alteração de super P1 para OFF, scroll até dizzy, ciclo always/normal/off, scroll até HUD e mudança para OFF, fechamento por Coin, reabertura e manutenção da luta por mais 450 frames desde a abertura. Foram conferidos `state=000A`, personagem `0A`, assinatura intacta, vida `7FFF` dos dois lados e super `30` enquanto habilitado. Isso valida a interface e as escritas observadas; não demonstra ainda todos os efeitos de combate, posições do dummy ou ausência de conflitos em todos os personagens/estados.

A checagem visual de continuidade comparou os 36 pixels brancos do título com sessenta quadros consecutivos renderizados pelo MAME e passou em todos. As capturas reais estão em `screenshots/menu-validated-open.png`, `menu-validated-toggle-off.png`, `menu-validated-lower-options.png`, `menu-validated-closed.png` e `menu-validated-reopened.png`. As variantes `*-3x.png` são só ampliações nearest-neighbor dos mesmos pixels. Logs: `training_candidate_v2/MAME_MENU_VALIDATION.log` e `MAME_MENU_CONTINUITY.log`.

## Estado da etapa v2 — preservada

O menu do candidato atualizado em `training_candidate_v2/` aparece e navega no ensaio MAME com ROM10 carregada pelo adaptador descrito acima. Build/round-trip exato conferido. O ZIP não é diretamente compatível com o driver stock sem esse adaptador. A placa física, socket/jumpers/PAL da ROM10 e gravação de EPROM ainda não foram validados; não recomendar gravação neste estado.

Checksums após a correção: ROM3 `4e0a68de43a4bfba5cbf905c2b770e779886add209df97cf9818d69ad12dbb4b`; ROM10 `73c5ad60a628f89b0bd41af9a423a5b90123396f245e93239beadd62cf54b7a0`; ZIP `ed40e39fea196732eb4c9aa4d1c04aa0b20e9a8afb3b247a5bc4862f6502f20f`. O ZIP original permanece com SHA-256 `95fe9fb5b3d2632f5edb3667135498bd0a787f08063dc35febce2459c79e28a2`, intacto.

## V3 final validada — 21/11/2026

O fonte separado `experimental/ssf2x_training_tabs.s` implementa guias TREINO / DUMMY / BOXER e opções com nomes completos. TREINO mostra VIDA P1, SUPER P1, VIDA P2 e SUPER P2 simultaneamente. DUMMY oferece STUN DUMMY e POSICAO DUMMY. BOXER controla HUD CARGAS, com os seis estados simultâneos em luta, sem alternar páginas. A apresentação é overlay transparente com fonte nativa, não cópia fullscreen azul do menu Pof.

Cima da primeira opção foca a barra de guias; esquerda/direita troca guia; baixo entra nas opções. Cima/baixo escolhe linha; B1 ou esquerda/direita altera valores; B2 fecha; B3 é atalho de próxima guia. Coin segurada e solta abre/fecha, mantendo opções durante execução. Timer infinito integrado pelo clamp Pof `FF8DCE < 98` → word `9928`.

O payload final tem **3.188 bytes** em `380000`. A v3 modifica **ROM3 e ROM4**, além de adicionar ROM10; não altera ROM9. Roundtrip descriptografado exato e diff restrito aos sete hooks mais payload. Hooks: IRQ segundos JSR `19A8/19DE` → `380000`; stun ativo `7F06E` → `380BB2`; input `1C12/1C26` → `380C04/380C1E`; cópias ativas `E9972/E9986` → `380C38/380C56`. Os primeiros JSR da IRQ permanecem intactos. Wrapper preserva SR e D0–D7/A0–A6 e retorna RTS; o caller IRQ retorna RTE. Scratch final `FF7F00..FF7F3F`, assinatura `5453`, EXIT_GUARD em `FF7F14`.

O isolamento de controles atua nos ports físicos realmente usados pelo jogo, inclusive nas cópias ativas. O menu lê os inputs reais, mas os caminhos de gameplay recebem FFFF neutro. EXIT_GUARD espera soltura dos controles de P1 ao sair, impedindo B2 de virar golpe. **Não é pausa geral**: em 1P a CPU segue ativa; dummy parado usa partida 2P humana.

O anti-stun foi corrigido na rotina realmente executada em `7F06E`, identificada por watchpoints. A cópia antiga `4F1C` não foi alcançada nos golpes testados. A6/FP é a vítima. NUNCA limpa timeout/meter e retorna antes da acumulação/decisão; SEMPRE força dizzy no golpe conectado não guardado; NORMAL reproduz o caminho original. Escritores ativos observados em `7F10C`, `7F1EE`, `7F21E/7F222`.

Os presets usam os limites nativos de câmera `FF8C54/FF8C56`, não os valores absolutos antigos 0060/0200/03A0. No cenário testado, P1/P2: esquerda `01A8/0128`, meio `0200/0280`, direita `0358/03D8`. Prévia reaplica o par enquanto o menu está aberto após mudança, deixa a câmera original assentar e aplica uma última vez ao fechar. Não escreve câmera nem campos lastx não comprovados.

HUD P1: `FF84CE`, `FF84D6`, `FF850E`, `FF852B`, `FF8524`, `FF8522`; P2 usa +400. Rótulos G STRAIGHT, G UPPER, B HEADBUTT, STRAIGHT, UPPER DASH, CRAZY BUFFALO. São **estados de comando/carga**, não contadores de frames. O super meter é separado. Objetos 621..701, 81 slots, limite exclusivo `7015F0`, última escrita espelhada `7095EE`; não alcança registro 702. O marcador Y original é dinâmico, não exigir Y=8000 fixo.

### Provas finais preservadas

`MAME_TABS_VALIDATION.log`: **24 checkpoints**, sem FAIL/LUA ERROR. `MAME_TABS_CONTINUITY.log`: **60 frames consecutivos**, todos com 116/116 pixels de referência dos glifos TREINO.

`MAME_GAMEPLAY_VALIDATION.log`: três posições renderizadas com readbacks corretos; SEMPRE causou dizzy em **1 golpe real**; NUNCA recebeu **10 golpes reais sem dizzy**, `never_max_meter=0`. Dois jogadores humanos: Boxer P1 e Ken P2, ID=4.

`MAME_INPUT_VALIDATION.log`: `failures=0 attacks_open=0 jumps_open=0 position_pin_used=0 input_only=1`. Right60 sem andar; Up30 sem pular; B1 sem soco; B4 sem chute; Right30 de P2 bloqueado; dummy humano neutro; B2 fecha sem golpe; caminhada e soco restaurados após fechar. Os seis registradores chegaram a `4,4,4,4,4,4` ao carregar.

As capturas reais finais e ampliações 3x sem retoque ficam em `training_candidate_v3/screenshots/`. O adaptador portátil de entrega carrega ROM3/ROM4/ROM10 e opcodes uma única vez, sem callbacks, inputs ou escrita de RAM de gameplay. Seu ensaio de controles é preservado em `MAME_PORTABLE_LOADER_VALIDATION.log`. O ZIP sozinho continua insuficiente no driver stock, que não declara ROM10.

Snapshot v3: `training_menu_v3_validated/`; rollback v2: `training_menu_v2_validated/`. `V3_WORK_STATE.md` substitui a nota intermediária com lacunas já resolvidas. Probes antigos em `/tmp/` não são resultados finais. O candidato ZIP tem SHA-256 `b8d175deb4c0986a6801c6dff649b63617ddec4e9b8ad764a4300f6857d56e07`; hashes dos chips e imagem estão em `training_candidate_v3/SHA256SUMS.txt`.

**Estado atual:** v3 funcional nos ensaios MAME 0.264 descritos. Hardware da placa original, ROM10/socket/PAL/jumpers e gravação de EPROM não validados. Não recomendar gravação. Super walk e demais addons não fazem parte desta versão.

Os ensaios foram headless com áudio desativado. `roundtrip_roms/qsound_hle.zip` contém um preenchimento de zeros para a dependência HLE, não BIOS autêntico nem arquivo do dump do usuário. O pacote isola esse preenchimento em `validation/headless_dependency/` para reprodução de testes; uso normal requer a dependência QSound autêntica do MAME. O aviso de checksum de `dl-1425.bin` nos logs é desse preenchimento, não uma alteração no dump original. Áudio não validado; ROMs de áudio originais não modificadas.

## Ramificação Avalaunch sem criptografia — validada em MAME — 21/11/2026

Novo arquivo do usuário `ssf2xjdi.zip`, SHA-256 `6ff77f0c4e37f5aae39b331d31f3e88a7398d9737f4768e92b20149e2882f6c0`, contém seis chips03–08. O usuário informou que sua placa convertida/desuicidada já roda essa base e que os chips não enviados permanecem originais. 05–08 têm CRCs de940223Phoenix, mas03/04 sãoAvalaunchcustom, nãoPhoenixstock. Os sete hooks têm bytes esperados exatos.

`tools/build_training_avalaunch.py` aplica a v3 diretamente aos bytes físicos da base enviada, **sem decriptação/recriptação**. Modifica `sfxjdi.03c` e `sfxjdi.04a`, acrescenta `ssf2xjdi_training.10`; cada imagem512KiB. Preserva osAvalaunch05–08, ROM9, gráficos e áudio. Não instalar chips da ramificação criptografada anterior nessa conversão. Payload3188bytes idêntico àv3preservada; vetores/bootAvalaunch preservados fora dos sete hooks; diff permitido registrado emPATCH_MANIFEST.json.

Novo candidato `training_candidate_avalaunch_v3/`; snapshot `training_menu_avalaunch_v3_validated/`; estado em `AVALAUNCH_WORK_STATE.md`. Versões criptografadasv2/v3 e dumpsoriginais intactos. MAME nativo `ssf2xjr1d/dead_cps2`, chavecanônicaPhoenixFF*20, semdecriptarprograma. A base iniciou e chegou àluta2Phumana sem Lua escrever ROM/opcodes. O adaptador da candidata carrega **somenteROM10 e seu cache deopcodes**, com `-autoboot_delay 0`; não substituiROM3–09, não desenha nem escrevegameplay.

Provas finaisAvalaunch: baseboot/lutaBoxerKen;24 checkpoints de guias; três presetsrenderizados/readback; SEMPREdizzyem1golpe; NUNCA10golpesreais semdizzy/maxmeter0; inputfailures0/attacksopen0/jumpsopen0/positionpin0; HUD4,4,4,4,4,4.60frames decontinuidadecapturados e checados emlogpróprio. Capturas da ramificaçãoAvalaunch no cenárioKen, não reutilização dascapturas anteriores.

**ROM9 não veio no novo ZIP.** Os ensaios conservaram sfx.09 do dumpanterior, CRC642fae3f. OdriverPhoenixstock esperasfxd.09CRC0b3a6196, aviso preservado; nenhumchip09externo foi baixado/substituído. A combinação testada passou, mas o chip09 efetivamente instalado precisa ser conferido. HardwareROM10/socket/PAL/jumpers/revisão/EPROM ainda não confirmado; não recomendargravação. Áudio não validado, preenchimentoQSound apenasHLEheadless.

Referências técnicas e hipóteses em `avalaunch_analysis/RESEARCH_NOTES.md`, incluindo MAME0.264, FBNeo e Avalaunch. Ensaios intermediários de softreset/carga4MiB e ROM10semcache falharam por configuração do adaptador e foram superados pelo driver nativo e pelos logs finais; não são lacunas atuais da implementação.

## Fontes

[1]: https://github.com/mamedev/mame/blob/master/src/mame/capcom/cps1_v.cpp "MAME source — video hardware CPS-1/CPS-2"
[2]: http://gendev.spritesmind.net/forum/viewtopic.php?t=1359 "SpritesMind — discussão técnica sobre hardware CPS-2"
[3]: https://wiki.mamedev.org/index.php/Using_MAME's_tilemap_system "MAME Developer Wiki — tilemap system"
[4]: https://docs.mamedev.org/usingmame/defaultkeys.html "MAME documentation — Default Keyboard Controls"
[5]: https://github.com/mamedev/mame/blob/master/src/mame/capcom/cps2.cpp "MAME source — CPS-2 object RAM bank selection and latch"
[6]: https://docs.mamedev.org/debugger/index.html "MAME debugger — debugging options and scripts"
[7]: https://docs.mamedev.org/debugger/watchpoint.html "MAME debugger — watchpoint commands"
[8]: https://github.com/mamedev/mame/blob/master/src/emu/debug/debughlp.cpp "MAME source — trackmem and pcatmem commands"
[9]: https://github.com/mamedev/mame/blob/master/src/mame/capcom/cps2.cpp#L9453-L9461 "MAME CPS-2 driver — ssf2xjr1 program ROM layout"
[10]: https://www.arcade-projects.com/threads/the-definitive-guide-to-cps2-conversions.10778/ "CPS-2 conversion guide — program ROM positions and EPROM requirements"

## V4 Avalaunch — correção de impacto e posição one-shot — 21/11/2026

A v3 Avalaunch foi executada na placa 93646B-6 conforme confirmação do usuário. Ele relatou que os golpes não completavam animação/recuo e pediu que o dummy só fosse posicionado inicialmente, sem ficar travado. O arquivo `fbneo-training-mode.zip` foi recebido; a análise ficou restrita ao SSF2X e ao core compartilhado necessário.

A falha foi reproduzida: VIDA CHEIA v3 escrevia life/life_backup/life_hud7FFF a cada frame, mantendo hitfreeze sem hurt/recuo. Não era o gate de anti-dizzy. Os ensaios de combate anteriores estavam com HP2OFF, por isso não validaram essa combinação. V4 usa helpers de refill seguro: ambos atores0/2, freezes0, sem projétil do atacante e sem duração de dizzy do alvo; VIDA NORMAL reduz excesso a90 e não repõe dano. Não é port integral do Lua, mas incorpora o princípio de recuperar após a sequência.

Posição é aplicada uma vez após fechar/entrar na luta e limpaPOS_PENDING. A primeira tentativa sócom X falhou nos cantos por clamping da câmera; corrigida com writes únicos de câmeraFF8ED4 e scrollFF8036. Depois os atores ficam livres. Esquerda01A8/0128 cam0100; direita0358/03D8 cam0280; meio0200/0280 cam0198 apósassentar, cenário testado. MovimentoP2 e recuo sobgolpes confirmados, semtrava contínua.

Buildfinal payload3542bytes emROM10, SHA256 `18d399895f3130ebad1c167fb40512fe67ce4bb5596d81b72fd05090ce9ad182`. Todos osentrypointsROM3/4 mantidos porpadding e asserts; esses dois chips byteidênticos àv3Avalaunch física. Snapshot finalseparado `prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated/`; v3originalintacta. Dumporiginais eversõescriptografadasintactos.

MAME0.264 comdriver nativo/cache ROM10 e inputs físicos, sem writesdegameplayLua. QuatroprovasCSV/JSON decomboreal2hits, semvítimavoltaridleentrequedasdevida. P2NORMAL-FULL refill38/recuo38; P2NUNCA-FULL refill37/recuo38; P1NORMAL-FULL refill39/recuo42; P2VIDANORMAL semrefill, HPfinal86. Temposrelativos ao primeirodano. NUNCA+FULL10hitsreais semdizzy/maxmeter0; SEMPREdizzy1hit. NORMALpreservaacumulostun3, NUNCA0.24checkpointsguias;60frames116/116pixels;inputfailures0/HUD4,4,4,4,4,4. Logsfinais semLUAERROR.

Entrega `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v4/SSF2X_AVALAUNCH_TREINO_V4_ROM10.zip`: ROM10somente+instruções+SHA+manifesto. Conteúdoreabertoecomparadobyteabyteàimagemtestada. Atualizar sóROM10 na instalação v3Avalaunch quejáfuncionou; nãooutrobyte-swap. A v4 ainda não foi testadafisicamente, apenas ememulação. Áudionãovalidado einalterado; nãoincluída dependênciaQSounddezeros/chave/BIOS. Estado atualdetalhado em `AVALAUNCH_V4_WORK_STATE.md`, quesuperaafirmaçõeshistóricasdependência/combateacima.


## 21/11/2026 — Avalaunch v5, menu preto compacto e HUD sem zeros à esquerda

Usuário confirmou v4 funcionando muito bem no Windows. V5 final separada preservada em `prototypes/ssf2xjr1/training_menu_avalaunch_v5_validated/`. Somente ROM10 alterada;524288bytes,payload4048,SHA256 `9321808cea199ae061d92567f096c7021a30309b24b8acd2f59d50c1faf4a0bb`. Helpers de gameplay v4 byte idênticos, ROM3/4 e demais chips preservados.

Menu preto nativo, linhas24→12px e restauração canônica do vídeo em3frames. HUD decimal sem zeros; estados reais4/6/8/10/12,capturas10/12. Não modifica a carga nem simula estados. Passaram UI/inputs,24 checkpoints,60frames de texto/fundo negro,2combos reais2hits/refill após reação,3posições/dummy livre,10NUNCA/1SEMPRE. Assertions iniciais inválidas de instrumentação ficam no histórico candidato, não são falhas materiais da ROM.

Sombras azuis: caminho CPS2/MAME examinado usa pixels indexados/prioridade/pen15 transparente, nãoalpha fracionário. Criação exata do afterimage não completamente rastreada; não inventar dither/flicker ou atribuir com certeza à paleta. Fundo preto permanece alternativa autorizada.

Entrega de atualização do pacoteWindows existente,11,9MB:`delivery/avalaunch_v5/SSF2X_AVALAUNCH_V5_ATUALIZACAO_MAME0264.zip`,SHA256 `d580475351e26ebee69357665f2df9833475548fcb6600fe84fc163c9101fb94`. ZIP extraído sobre cópiaV4 e reexecutado MAME0.264Linux em pasta com espaços. Controles/config não fazem parte da atualização, áudio permanece desligado. V5Windows/física aguardam confirmação do usuário; não gravar ainda. Estado:`AVALAUNCH_V5_WORK_STATE.md`.

## Avalaunch v7 final — contraste revisado e validado, 21/11/2026

Etapa atual concluída. Snapshot novo `prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated/`; v3/v4/v5/v6 preservadas. Payload7738bytes, ROM10SHA256 `f95d10635b2ab03a23a62b052cee9234ed367e491d3987427025a36a353a1f5d`. Somente ROM10 difere da v6, entrypointsfixos e helpers de gameplay byteidênticos. HUD branco/contornopreto sobre checker cinzaRGB17 com50%pixelsvazados; menu cinzaescuro opaco/quasepreto, branco/seleçãoverde, passo12. Dois blocos sprites nativos opacos cobrem menu384×224 e impedem reaparecimento do cenário; nenhumGFX modificado.

MAME0.264Linux: HUD60+menu60+cenárioclaro60semflicker;10/12 provados nos pixels reais, combosNORMAL/NUNCA duas HPquedas0/15 com vítima0E contínua e refill37sóambosidle/freeze0;3posições/dummy livre,10NUNCA/1SEMPRE, restoreRGBwhitegreen e overlaybothbankszerado. Monitor físico ambosshares/prefixsemconflito. Fórmula de banco real C4xor(C8!=0) corrigida.356pares swap,max17scanlines,zero cruzalatch240. Cargas60/62/66/70ticks nativos; até1videof depoisbaseoriginal. Throughput100vídeo:V7122,V6120,originalsemHUD127—não alegarcustoCPUzero ouigualdadeexataàbase.

ZIP `delivery/avalaunch_v7/SSF2X_AVALAUNCH_V7_ATUALIZACAO_MAME0264.zip`,13169178bytes,SHA256 `5ecae365f16842b98ecbe026dfea1fd6b084e9379dfb1af91b114e5331213f62`. Overlay pacoteWindows existente,semMAME/cfg/nvram/áudio/BIOSnovos,semSom. CRC/hash e validadorempacotado passaram extraídos sobCÓPIApacoteWindows empathcomEspaços peloLinuxMAME0.264;3arquivosCFG/EEPROM reais deQA preservados byteporbyte (não arquivosprivadosusuário). Windowsv7/placaNÃOtestados, aguardar confirmação usuário; nãoEPROMagora. Capturas reais ampliadas3×semretoque emdelivery/avalaunch_v7/HUD_V7_REAL_3X.png e MENU_V7_REAL_3X.png. Estado técnico completo atualizado emAVALAUNCH_V7_WORK_STATE.md.

## V8 FINAL — entregue após QA, 21/11/2026 18h24 BRT
ROM10 payload9812/SHA2567dbe6fb024741c431c468c1daf8c99412304f8293129e3470d40324f79d17d10/CRC4d7cbbd7. Final snapshot prototypes/ssf2xjr1/training_menu_avalaunch_v8_validated (preservar). ZIP delivery/avalaunch_v8/SSF2X_AVALAUNCH_V8_ATUALIZACAO_MAME0264.zip,13782521bytes,SHA256cecd1eb5937e045240526aa92f16fe79dfe5eec93d08c5d4d4a659071374260b. SóROM10difvsV7;03/04/GFX/audioiguais. Stagewindows_v8_update_build.
STARTP1segurar~1s eSOLTARabre,COINsomentecrédito,Startcurtonãoabre. B2fecha;DUMMY/DIRECAO B1abreSEGUREMANCHE,P1direção+B1confirma,neutro+B1LIVRE,B2capturacancela.8absolutassemturnside, ataquesP2preservados;mancheP2exato ignorasóP2direçõesfísicasquandoativo,nãoXY/state/animação/recuo.
ALLQA PASS atualhash: UI,8helddirections,LIVREmanual,captureUpRight/cancel/NEUTRO,eCoin/Startentry;positions3/stunNUNCA10SEMPRE1,combosBAIXOcomHPpre-hit7FFFlogPASS:normalquedas0/14,recuo38,refill38;neverquedas0/15,recuo42,refill38; vítima0Econtínua,combo>=1,1refillambosatores0/2freeze0,pin0. Consolidatorcorrigido:hp_backupprimeiraCSVjáPOSTDANO,nãoHPinicial; exigePRE_HIT_HPlog. Nãofixa37frame/recuo38artificialcomTurbofase;valida semânticaeobservadosatuais. Timing121vs122V7/120V6/127original,cargasGU50/ST51/BH55/GS58,thresholdsample61/62/67/70,345bankswapscross0,max17linesactualrestore;originalsemHUDpode2framesmaisrápido,nãoigualCPUzero. Pixels60HUD/60MENU/60bright,10/12renderedrealPASS;white/greenrestorePASS. Removed4oldCoin screenshots notcurrentrunbeforefinalcopy;24directionPNGsreaisatuais.
ZIPextraídosobrecópiapacoteWindowsv4emPATHwithspaces PASS Linux0.264 bundledUI+loader+monitor e3CFG/EEPROMfixturespreservados,CRCZIPeROMsetok,semcfg/NVRAMnoZIP. Reportdelivery/avalaunch_v8/V8_EXTRACTED_PACKAGE_PROOF.json;NÃO rodouWindowsmame.exe/BATnemplacav8. NãoEPROMagora. Nenhumjobativo. V3..V7intocadas. Finalprint screenshots/MENU_V8_DUMMY.png eMENU_V8_CAPTURA_DIRECAO.png,copiados24screensMAME,não mocks.

## 21/11/2026 — V9 MENU OVERLAY: MAME PASS, PLACA PENDENTE

Usuário autorizou às19h06 adaptar o caminho HUD ao menu. Candidata v9 só136bytes gráficos, payload9812, todos258símbolos antigos preservados, sóROM10. Retira native-objecterase/layerdisable/oversizedBG; font/HUD/controls/combat byteidenticalv8. CRC4FE3568A SHA6c6bed5f4ea8c6af41af6edae30700ce32a1b13df64062014a591b503f7f4292. UI/8dir/captures/native-video-readback/pixels60HUD60MENU/10e12/stunposições/combos0Econtínuos-recoil38-safeHPrefill/timing346swaps0cross17lines PASS no MAME0.264Linux. ZIPextraídotambémPASS econfigfixturepreserved; NÃO Windowsbinary nemPLACAconfirmada. Snapshottraining_menu_avalaunch_v9_mame_checked e delivery/avalaunch_v9/ssf2xjdi_training.10 + SSF2X_AVALAUNCH_V9_MENU_OVERLAY_ATUALIZACAO.zip. ReversalsADIADAS;V8FINALeZIPintocados. Detalhes AVAlAUNCH_V9_WORK_STATE.md (nome real AVALAUNCH_V9_WORK_STATE.md).


## 21/11/2026 — base de reversal organizada, sem implementação

V9S com sombra confirmada pelo usuário na placa. Organizados catálogo 16 personagens/32 variantes (447 entradas de referência), contrato nativo, configuração, menu paginado e plano de validação. Código, builders e ROMs não alterados; nenhum MAME/runtime executado. SHA-256 ROM10-base permanece 2f3e2599a61e745564d597a29376165ea77e9dbe2e832ef8d8135ad4142b1338. Catálogo é declarativo, não homologação funcional. Permanecem pendentes hook/timing, RAM física, política de carga e ownership. Índice: reversal_base/BASE_REVERSAL.md. Pacote contém somente Markdown/JSON. Próxima implementação exige autorização futura.
