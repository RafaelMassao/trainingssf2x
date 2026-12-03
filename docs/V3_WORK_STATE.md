# Training Mode v3 — FINAL VALIDADO EM MAME — 21/11/2026

Implementação e ensaios finais concluídos. Não há investigação de input/stun pendente nesta etapa. Probes intermediários que falharam foram superados pelas correções e pelos logs finais abaixo; vários probes antigos nem carregavam ROM4 ou ativavam dois jogadores humanos corretamente.

## Resultado e preservação

Candidato: `prototypes/ssf2xjr1/training_candidate_v3/`. Snapshot final de preservação: `prototypes/ssf2xjr1/training_menu_v3_validated/`. Rollback v2 intacto: `prototypes/ssf2xjr1/training_menu_v2_validated/`.

Fonte final: `prototypes/ssf2xjr1/experimental/ssf2x_training_tabs.s`, também copiado no candidato como `ssf2x_training_wrapper.s`. Gerador: `tools/create_training_tabs_source.py`. Build: `tools/build_training_rom.sh`, com `TRAINING_OUT` e `TRAINING_SOURCE`.

Payload de **3.188 bytes** em `0x380000`, sem cave em ROM9. O build altera ROM3 `sfxj.03c` e ROM4 `sfxj.04a`, acrescentando ROM10 `ssf2xtrain.10`. Roundtrip descriptografado exato; alterações na imagem restritas aos sete hooks e ao payload. Dump original preservado, SHA-256 `95fe9fb5b3d2632f5edb3667135498bd0a787f08063dc35febce2459c79e28a2`.

## Funcionalidade validada

Guias **TREINO / DUMMY / BOXER**, opções com nomes completos e navegação por joystick. TREINO mostra quatro linhas de vida/super. DUMMY oferece stun NORMAL/NUNCA/SEMPRE e posição MEIO/ESQUERDA/DIREITA. BOXER habilita o HUD dos seis estados simultâneos, identificando P1/P2. Timer infinito segue clamp `FF8DCE < 98` → word `9928`.

Coin 1 segurada por mais de 30 frames e solta abre; com menu aberto, pelo menos 10 frames e solta fecha. B2 fecha. Cima na primeira opção foca guias; esquerda/direita troca guia; baixo entra nas opções; cima/baixo escolhe linha; B1 ou esquerda/direita altera valor; B3 avança guia. Opções persistem ao fechar/reabrir durante execução.

HUD P1: `FF84CE / FF84D6 / FF850E / FF852B / FF8524 / FF8522`; P2 usa +400. Rótulos G STRAIGHT / G UPPER / B HEADBUTT / STRAIGHT / UPPER DASH / CRAZY BUFFALO. São estados do comando, não contagem de frames nem super meter (`FF8702` é separado).

## Hooks e memória

- IRQ segundos JSR `19A8 / 19DE` → `training_wrapper=380000`. Primeiros JSR `19A2 / 19D8` intactos.
- Stun ativo `7F06E` → `training_stun_gate=380BB2`.
- Input `1C12` → `training_input_gate=380C04`, retorno `1C18`.
- Input auxiliar `1C26` → `training_aux_input_gate=380C1E`, retorno `1C2C`.
- Cópia ativa input `E9972` → `training_core_input_gate=380C38`, retorno `E9978`.
- Cópia ativa auxiliar `E9986` → `training_core_aux_input_gate=380C56`, retorno `E998C`.

Wrapper preserva SR e D0–D7/A0–A6 e retorna **RTS**; o caller IRQ retorna RTE. Strings são construídas por MOVE.L imediatos em RAM, não lidas de tabelas ROM de dados encriptados. Scratch `FF7F00..FF7F3F`: assinatura word em `0E` é `5453`; TAB `12`, FOCUS `13`, EXIT_GUARD `14`, MENU_BUF `20..3F`.

Objetos 621..701, 81 slots, `OBJ_FIRST=701368`, `OBJ_END=7015F0` exclusivo; espelhamento +8000, última escrita `7095EE`. Não toca registro 702. O Y desse registro é alterado pelo engine; não exigir Y=8000 fixo nem glifo T nos dois bancos ao callback de fim de frame. Continuidade comprovada pelas capturas renderizadas.

## Input, stun e posição corrigidos

Gates neutralizam ports físicos usados pelo jogo, alimentando o caminho original com FFFF ativo baixo neutro. O menu lê os ports reais. `EXIT_GUARD` permanece até soltura dos controles P1 após fechar. Isto isola controles, **não pausa o jogo**: CPU continua em 1P. Dummy neutro exige partida 2P humana.

Watchpoints provaram stun na rotina ativa `7F06E`, com vítima em A6/FP (`FFFF884E` para P2). A cópia antiga `4F1C` não era executada nos golpes testados. Escritores ativos: `7F10C`, `7F1EE`, `7F21E/7F222`; decaimento `77EE2/77EE8`. Campos vítima: +5C timeout, +5E meter, +123 flag, +1F0 duração. NUNCA limpa +5C/+5E e globais A5 -22294/-22292, retornando antes da acumulação/decisão. SEMPRE só força golpe não guardado (+49=0); NORMAL reproduz a entrada original.

Posições usam limites nativos `FF8C54/FF8C56`, sem escrever câmera/lastx. No cenário testado min=0100 e max=0280: esquerda P1/P2=01A8/0128; meio=0200/0280; direita=0358/03D8. Prévia reaplica o par enquanto menu aberto após mudança, deixa câmera original assentar e aplica uma última vez ao fechar. Antigos presets absolutos 0060/0200/03A0 não representam esses cantos e foram substituídos.

## Evidências finais

`MAME_TABS_VALIDATION.log`: 24 checkpoints, sem FAIL/LUA ERROR. `MAME_TABS_CONTINUITY.log`: 60 frames com 116/116 pixels dos glifos em todos.

`MAME_GAMEPLAY_VALIDATION.log`: três presets com readback/captura; SEMPRE dizzy em 1 golpe conectado; NUNCA 10 golpes reais sem dizzy, `never_max_meter=0`. Partida com dois humanos, Boxer P1 e Ken P2 (ID=4).

`MAME_INPUT_VALIDATION.log`: `failures=0 attacks_open=0 jumps_open=0 position_pin_used=0 input_only=1`. Right60, Up30, B1, B4 e Right30 de P2 bloqueados; dummy neutro; B2 fecha sem golpe; caminhada/soco restaurados. Seis estados de carga `4,4,4,4,4,4`.

Adaptadores de validação carregam **ROM3, ROM4 e ROM10**, mais opcodes correspondentes; depois só inputs/readbacks/snapshots. Não desenham menu nem escrevem RAM de gameplay. A entrega contém `mame_rom10_loader.lua` portátil, sem callbacks nem simulação de inputs; seu ensaio é preservado em `MAME_PORTABLE_LOADER_VALIDATION.log` após execução.

Capturas finais reais em `screenshots/`: `v3-final-treino`, `v3-input-menu-blocked`, `v3-final-boxer`, três `v3-position-*`, `v3-boxer-hud-charged` e stun. Variantes `*-3x.png`: apenas nearest-neighbor, sem retoques.

## Hashes do candidato

ZIP `b8d175deb4c0986a6801c6dff649b63617ddec4e9b8ad764a4300f6857d56e07`.

Decoded `7e38a0ba33c74215b4f8353f23cbbaf00694febba10493c753cfc2b2b1499873`.

ROM3 `f81ee3bb280bec25c4b0f918c9220ac7a9140f2dda33030cd4f346879ddbca99`.

ROM4 `f2f0be7b66fbc4eb95bc0fb5a4473cd3b01630665fe96018aa5c332082989403`.

ROM10 `ffd90e2d41bdaf44bfb8e33a8fe7ce1dc15bdf4a751ffcc4cacdb58b35661425`.

## Limite da entrega

MAME 0.264 validado. Driver stock não carrega ROM10 sozinho; usar adaptador incluído. Interface é overlay transparente com fonte nativa, não reprodução fullscreen azul exata. Addons como super walk fora do escopo atual. A placa original/ROM10/socket/PAL/jumpers/EPROM não foram identificados nem validados. **Não é burn-ready e não recomendar gravação agora.**

## Dependência QSound e escopo dos ensaios

O dump do usuário não contém `dl-1425.bin`/`qsound_hle.zip`. A dependência em `roundtrip_roms/qsound_hle.zip` é um **preenchimento de 24.576 bytes zero**, não BIOS autêntico nem dump da placa. Os ensaios usam MAME HLE com `-sound none`; o aviso de checksum desse arquivo é do preenchimento, não do dump original. Não afirmar que o áudio foi validado. Não alterar ROMs de áudio nem propor gravar esse preenchimento.

O pacote isola o preenchimento em `validation/headless_dependency/` apenas para reproduzir testes. O comando de uso normal pede a pasta de ROMs do MAME com dependência QSound autêntica, além do ROMset candidato e do adaptador ROM10. A primeira tentativa portátil falhou por ausência dessa dependência; ela não era falha do hack. O ensaio final portátil usa `romset;validation/headless_dependency` e conserva os avisos no log.
