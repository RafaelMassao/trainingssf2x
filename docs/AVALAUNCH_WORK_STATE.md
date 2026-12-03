# Avalaunch training v3 — validada em MAME 0.264 — 21/11/2026

Usuário pretende usar placa convertida/desuicidada que já roda Avalaunch sem criptografia. Novo ZIP `/home/ubuntu/upload/ssf2xjdi.zip`: seis chips 03–08, cada512KiB, SHA256 `6ff77f0c4e37f5aae39b331d31f3e88a7398d9737f4768e92b20149e2882f6c0`. Não alterar esse ZIP nem o dump anterior. Branch criptografada v3 e seus snapshots intactos.

Novo candidato `prototypes/ssf2xjr1/training_candidate_avalaunch_v3/`. Build `tools/build_training_avalaunch.py` usa diretamente chips Avalaunch e payload3188bytes idêntico ao v3preservado. **Não chama decriptação/encriptação.** Os sete hooksites têm bytes originais idênticos na base enviada, portanto mesmo wrapper/endereços:19A8/19DE→380000;7F06E→380BB2;1C12/1C26→380C04/380C1E;E9972/E9986→380C38/380C56.

Modifica somente existentes **sfxjdi.03c e sfxjdi.04a**, acrescenta `ssf2xjdi_training.10`. Preserva Avalaunch05..08 exatamente; preservar esses chips instalados, não trocá-los pela versão criptografada anterior. Todas as imagens físicas têm512KiB e word-swap conforme os dumps. ROM9/gráficos/áudio inalterados. Boot, vetores e patches Avalaunch intactos fora dos sete hooks. `PATCH_MANIFEST.json` documenta diff permitido e hashes.

**ROM9 não veio no ZIP novo.** Os testes usaram `sfx.09` do dump anterior do usuário, CRC642fae3f, conforme declaração de que enviou somente chips diferentes. Não usar Phoenix ROM09 externo. MAME Phoenix stock espera sfxd.09 CRC0b3a6196; aviso preservado. A combinação do usuário com ROM9original passou baseboot/luta e gameplay, mas ainda é necessário conferir hash/dump do chip09 realmente instalado na conversão antes de recomendação física.

Emulação correta: `ssf2xjr1d/dead_cps2` com chave canônica PhoenixFF*20, CRC2cf772b0/SHA1eff33c65a4f3862c231f9e4d6fefa7b34398dbf2. Config põe faixa criptografada emFF0000..FFFFFF, fora dos4MiB; mainprog jádecriptado. Não confundir o setcustomAvalaunch com Phoenixstock sópor nome do driver. NativeZIP usa nomes esperadosMAME mas os bytes Avalaunch reais. Há `baseline_romset/ssf2xjr1d.zip` semhooks e `romset/ssf2xjr1d.zip` comhooks.

`mame_avalaunch_loader.lua` **sócarrega ROM10 emprogram e cacheopcodes**, sem alterar ROM3–09 ou suas regiões de opcodes. MAME mantémcache separado mesmo no deaddriver, então ROM10 precisa das duas escritas idênticas. Requer `-autoboot_delay 0` (antesIRQ). Não faz reset, desenho, controles ou writesgameplay.

Tentativa inicial de drivercriptografado+carga4MiB+softreset entrouemciclo porqueautobootscriptreexecutaemreset; interrompida/superada, não é resultado final. TentativaROM10semcacheopcodesfalhouassert; corrigida, os três logs finais foramreexecutados comsucesso. Não ressuscitar essesprobes como lacunas atuais.

Provas finais:
- `MAME_AVALAUNCH_BASE_VALIDATION.log`: boot nativo da base, sem writesROM/opcodeLua; Boxer/Ken2humanos, assinatura treinozero, chegou à luta.
- `MAME_AVALAUNCH_TABS_VALIDATION.log`:24 checkpoints,60framescapturados, semLUAERROR/FAIL.
- `MAME_AVALAUNCH_INPUT_VALIDATION.log`: failures0/attacksopen0/jumpsopen0/positionpinused0, HUD4,4,4,4,4,4, saídaB2segura/controlesrestaurados.
- `MAME_AVALAUNCH_GAMEPLAY_VALIDATION.log`: positions3/alwayshits1/neverhits10/nevermaxmeter0, coordenadas esquerda01A8/0128, meio0200/0280,direita0358/03D8.
- `MAME_AVALAUNCH_CONTINUITY.log`: checagem dos60frames, gerada por `tools/check_avalaunch_continuity.py` antesdaentrega.

Capturas reais emscreenshots/. A baseAvalaunch escolheu cenárioKen noensaio2P; não usar imagens do candidatocriptografado para representar esta adaptação. Fonte68000desenha tudo, Luaensaios sóinputs/readbacks/snapshots. Bloqueio decontroles nãoépausa geral; CPUsegueem1P, dummyneutrousa2Phumanos. AddonsSuperWalknãoimplementados.

Snapshot a preservar: `training_menu_avalaunch_v3_validated/`. Entrega deve conter candidatos com3chips +READMEavisofísico e, se útil, pacote de emulação. Não afirmar burn-ready. Pendência física: revisão/socket/EPROM/PAL/jumpers e mapeamentoROM10, alémdeconferênciaROM9installed. Áudio nãofoivalidado; qsound_hle usado é preenchimentozeros sóparaHLEheadless, não BIOS autêntico nemgravar.

Fontes/parecer externo registrado em `prototypes/ssf2xjr1/avalaunch_analysis/RESEARCH_NOTES.md`. Nenhum ROMde terceiros baixado/substituído.

## Preservação e entrega concluídas

Snapshot `training_menu_avalaunch_v3_validated/` criado. Continuidade passou116/116pixels em60frames. Pacotes de chips candidatos e emulação em `training_candidate_avalaunch_v3/delivery/`. O pacote MAME foi extraído em diretório independente e passou novamente no ensaio de input/HUD sem dependências absolutas do workspace: `MAME_AVALAUNCH_PACKAGE_VALIDATION.log`, failures0/attacks0/jumps0/pin0 e cargas4,4,4,4,4,4. Esse log também foi copiado ao snapshot.

## Informações físicas fornecidas — 21/11/2026, 13h21

Usuário informou placa revisão **93646B-6**, slot10 presente e trilhas existentes. Sequências transcritas de jumpers, sem foto/posição/orientação ainda verificadas: `COOC`, `OCOCOC`, `COCOCOCO`, `COCOCOCO`. Não inferir modelo/pinagem de EPROM nem PAL habilitando ROM10 apenas dessas sequências.

Usuário perguntou se pode instalar só03/04 do candidato e obter boot/tela antes de acrescentar10. **Não é teste válido com a v3 entregue**: JSR19A8/19DE aponta incondicionalmente para380000 nas IRQs, e os cinco outros JMPs também apontam para stubs naROM10. Wrapper é chamado antes da verificação de estado de luta/menu. SemROM10mapeada o código requerido não existe; falha/tela preta/trava/reset possíveis não indicam necessariamente incompatibilidade da placa. Para testar esse candidato,03/04/10 precisam estar presentes juntos, após conferir mapeamento/tipo doschips. Uma edição diagnóstica semdependênciaROM10 seria outro build, não osarquivosentregues. Os chips atuais e versõespreservadas nãoforam alterados nesta resposta.

## Atualização final v4 — 21/11/2026, 14h40

O usuário confirmou que a v3 Avalaunch executou na placa real e relatou impacto/recuo presos com vida cheia. Essa confirmação física supera a pendência anterior de boot, mas não representa ensaio físico feito pelo agente nem comprova uma pinagem genérica. **A v4 foi concluída e validada no MAME; ainda não foi confirmada fisicamente.**

Causa reproduzida: vida/backup/HUD7FFF escritos a cada frame na v3 impediam o fim do impacto. Os testes antigos de combate usaram HP2OFF e não capturaram o defeito em HP2FULL. A v4 recupera vida apenas em estado seguro após a sequência, seguindo o princípio do Pof para 2X; não remove hitstun. Posição foi convertida para aplicação única ao fechar o menu/entrar na luta, sincronizando câmeraFF8ED4/scrollFF8036 para impedir clamping nos cantos. Depois os atores ficam livres.

Snapshot novo e separado `training_menu_avalaunch_v4_validated/`, com a v3 intacta para rollback. Fonte/build e prova de sóROM10: `tools/build_training_avalaunch_v4.py`, payload3542bytes, entrypoints preservados. ROM10final SHA256 `18d399895f3130ebad1c167fb40512fe67ce4bb5596d81b72fd05090ce9ad182`. ROM3/4 byteidênticas àv3Avalaunch instalada, portanto atualizar somente10.

Testes finais: quatro casos de combo verdadeiro2hits, sem idle entre danos; vida cheia restaurada sóapós reação P1/P2; vida normal sem refill. Três posições corretas após40frames e movimento/recuo livres. NUNCA+FULL10hitsreais semdizzy/meter0; SEMPRE1hit; NORMAL preservoumeter>0.24checksmenu,60frames116/116pixels, inputfailures0 eHUD4,4,4,4,4,4. Nenhum LUAERROR nos logs finais.

ZIP físico entregue em `delivery/avalaunch_v4/SSF2X_AVALAUNCH_TREINO_V4_ROM10.zip`, com somenteROM10, LEIA_ME, SHA emanifesto; aberto ecomparado àimagem testada. Não contémQSound/BIOS/chave nemoutrochippagravar. Estado detalhado atual em `AVALAUNCH_V4_WORK_STATE.md`. Não retomar boot/encriptação járesolvidos nementregar a ROM10experimental anterior. Áudio não validado; SuperWalk/addons ausentes.
