# SSF2X Avalaunch v7 — final validada no MAME0.264 Linux, pacote pronto

21/11/2026 17h36 BRT. Usuário PT-BR. Etapa visual v7 concluída; ainda não afirmar Windows/placa v7 testados. Snapshots v3/v4/v5/v6 intocados. V3 placa confirmada pelo usuário, v4/v5 Windows confirmadas; v6 entregue antes. Não gravar EPROM agora.

## Arquivos finais e entrega

Workspace `/home/ubuntu/work/ssf2x_analysis`.
Snapshot NOVO criado: `prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated/`. Não sobrescrever.
Candidata de trabalho: `prototypes/ssf2xjr1/training_candidate_avalaunch_v7/`; contém ensaios antigos/falhos NÃO entregues. Final e ZIP selecionam apenas provas atuais.
ZIP: `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v7/SSF2X_AVALAUNCH_V7_ATUALIZACAO_MAME0264.zip`.
ZIP bytes **13169178**, SHA256 **5ecae365f16842b98ecbe026dfea1fd6b084e9379dfb1af91b114e5331213f62**.
ROM10 524288 bytes, payload **7738 bytes**, SHA256 **f95d10635b2ab03a23a62b052cee9234ed367e491d3987427025a36a353a1f5d**, CRC32 **03e0278b**.
ROMset diff vs v6 SOMENTE ROM10. Chips03/04, GFX, áudio e demais programas byte iguais à v6. Entry points legacy e helpers de gameplay/refill/impacto/inputs/posição/stun preservados (assertions builder). HUD/menu renderers não são byte iguais à v6; glifos/posições/formatter de cargas são semanticamente preservados.

Capturas finais reais ampliadas somente nearest3×, visualmente conferidas:
- `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v7/HUD_V7_REAL_3X.png`
- `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v7/MENU_V7_REAL_3X.png`
ZIP contém quatro capturas nativas HUD/menu/12/cenário claro. Não são mockups. Menu canônico foi copiado da imagem realmente validada `continuity/menu-60.png`.

Packager novo `tools/package_avalaunch_v7_update.py --expected-sha f95d...`, não rodar novamente: snapshot/STAGE/ZIP existem e recusam sobrescrita. Stage `windows_v7_update_build/`. README fonte `V7_README_DRAFT.txt` incorporado como LEIA_ME_PRIMEIRO.txt. Final inclui fontes ASM completas, helpers, builder, provas selecionadas; sem cfg/nvram/emulador/áudio/BIOS adicionais ou controles. Monitor empacotado em treino/mame_v7_palette_monitor.lua; UI empacotada como treino/validar_controles.lua. Loader Lua SOMENTE ROM10/opcodecache; funções de treino 68000 nativas, sem Lua de gameplay/renderização.

Aplicação: fechar MAME, backup da pasta v5/v6, extrair TODO ZIP na pasta existente que tem INICIAR_TREINO.bat aceitando substituir, abrir mesmo BAT. Continua SEM SOM. Rollback pelo backup. Não extrair em pasta vazia. Final resposta breve PT-BR com ZIP e capturas reais; declarar testes Linux0.264, não Windows/placa v7.

## Aparência final e correção do fundo de menu

HUD branco nativo ROMCPU2E4C00, contorno pen7 preto, sobre checker cinza RGB17/17/17 de paleta9 nativa F111. Pens8..14 brancos. Duas colunas×3 linhas screenY48/60/72, passo12. Sem BOXER P1/P2 e sem zero à esquerda. Tarjas F270/F271/F280/F281, attr1109,10records,50% opaco e50% vazado estáticos, não alpha/flicker.
Menu **cinza escuro opaco/quase preto**, opções brancas e seleção/guia verdes com cursor>. Não chamar RGB17 preto puro. O helper preto v5 sozinho deixava trechos do cenário reaparecer em11/60 quadros na7682, embora layoutRGB/inputs passassem. Corrigido por DOIS objetos opacos nativos fullscreen antes dos glifos em7738: (X E040,Y2010,tile29C0,attrDF09) e (E140,2010,29C0,D709), espelhados em ambos bancos. Native Y bit13 estende tile para129C0; blocos256×224+128×224 cobrem384×224. Tile range129C0..12A9F (224tiles) todos sem pen15, verificado decoder correto. Todas as cores de paleta9 são cinza. GFX e paleta9 NÃO alteradas. Ordem reverse CPS2 mantém glifos posteriores em cima; backplate esconde objetos nativos inferiores. `tools/v7_menu_opaque_asset.json` registra escolha. Menu60frames passou com fundo uniformemente17 inclusive160..223.

## QA FINAL7738/hashf95d — TODOS primários passaram

`UI_V7.log`: INPUT_VALIDATION_COMPLETE failures=0, attacks_open=0,jumps_open=0,pin0; navegação/saída/controles/HUD/super.
`SUPER_HUD_V7.log`: HUD_LAYOUT_V7_PASS bars10,glyph59,rowstep12,titleoff; raw4/6/8/10/12,10GPU, paleta nativa/outline branco/preto; prefix e ambos bancos sem conflitos.
`V7_RENDERED_PIXEL_PROOF.json`: 60HUD +60menu +60HUD cenário claro,14frames super, semflicker. **10 nos pixels reais ages173/174/175/176;12 nos pixels reais age177**. GPUgetter12false em amostra parcial NÃO significa invisibilidade; imagem real12 provada pela fonte8001/8002 emX336/344,Y72. Hash do chip está no JSON.
`GAMEPLAY_V7.log`: V4_POSITION_STUN_COMPLETE positions3,never_hits10,never_max_meter0,always_hits1,hitreaction1,dummyfree1. Monitor físico ambos banks/prefix foi injetado em mame_v7_position_stun_validate.lua.
`V7_RESTORE.log`: V7_HUD_OFF_WHITE_GREEN_RESTORE_PASS original RGB branco+verde restaurados, overlay621..701 zerado BOTHbanks após HUD/menuOFF.
`V7_BRIGHT.log`: V7_BRIGHT_HUD_CONTRAST_COMPLETE hud_frames60,physicalmonitor1. Cenário claro REAL foi inspecionado: cenárioT.Hawk, embora lutadorP2Ken. Não dizer luta contra T.Hawk. Usou CÓPIA somenteQA `/tmp/ssf2x-v6-super/nvram/ssf2xjr1d/eeprom`; não entregue NVRAM. Script específico `mame_v7_bright_contrast_validate.lua` encerraage140 após60HUD, não exige sequência super. Ensaio bright-super anterior saltou raw6 porfasecallbackdelta2 e falhouassert; preservado sócandidate validation/bright-super-phase-sample.log, NÃO final/ZIP. Super completo principal passou e12vídeo comprovado.

Combos `validation/final-opaque-combo-{normal-full,never-full}`: ambos duas HPquedas relative0/15, vítima0E contínua entre elas SEMidlegap, nativecombo>=1, recuo>0, pin0. Um refill relative37 APENAS ambosatores0/2 e freeze0, HPend7FFF; NUNCAstun/meter/flag/duration0. `V7_TRUE_COMBO_PROOFS.json` hashf95d e detalhamento. Ensaio original chain_step6: pulsesfirstHit+6/+12, não adaptivefreeze<=2.

Timing `V7_TIMING_PROOF.json`, `validation/final-opaque-timing`:
- HUDv7 GU49/ST51/BH54/GS+UD+CB57 videoheld, ticksnativos60/62/66/70.
- V6 warm300 GU50/ST52/BH55/GS58, ticks60/63/66/70 (delta2 amostraST).
- BaseAvalaunch ORIGINAL semtreino/hook/ROM10loader GU48/ST50/BH53/GS56, mesmos ticks60/62/66/70.
- Throughput100video: **v7 122 ticks**, **v6 120**, **original semHUD127**. Não alegar igualdade exata120 nem custoCPUzero. V7 não piora v6; ainda há custoHUD vsoriginal. Cargas prontas até1videof apósoriginal, antesv6. No threshold de lógica foi alterado.
-356pares reais de swap, max17scanlines, **ZERO cruza latch240**, todos restauramACTUAL. Header CSVnative_shadow na bank_swaps na verdade guardaactual calculado; JSON explica.
- Originalbase restaurou ROM3/4 do ZIPusuário, assert targets19A8/19DE→10EFC, loader referencia NÃOescreveuROM10/RAM/GPU. Raw original CSV/log copiados dentro final-timing; referência antiga que tentouloaderFF falhou e não foi entregue.

`tools/consolidate_avalaunch_v7_qa.py` gerou provas finais e QA_RUN_PROVENANCE nas6pastas permitidas; não inventouCSV pararestore/gameplay/bright (logs+JSONdeeventos reais). Todas provas sem LUA ERROR/VALIDATION_FAILURE/NATIVE_PALETTE_CONFLICT/NATIVE_PREFIX_INVARIANT_FAILURE/FAIL.

## Pacote extraído e última tarefa em execução

Primeira extração sobre CÓPIA pacoteWindows em `/tmp/SSF2X v7 primeira extracao validada` passou CRC/hash e validadorUI+bothmonitor porLinuxMAME0.264. Template original tinha config vazio, portanto preserved_files0 não era prova útil de controles. Foi reforçado testhelper `tools/verify_avalaunch_v7_windows_overlay.py` copiando3 arquivosCFG/EEPROMREAIS de QA anterior emconfigfixture antes de overlay e comparandohashantes/depois. NÃO são controles privados do usuário, indisponíveis.
Job **job_rMzFhVyu** CONCLUÍDO com exit0 às17h36:49: nova extração `/tmp/SSF2X v7 validacao Windows com espacos`, UI input_only failures0, monitor ambos bancos/prefixsemconflito, CRC/hashpass, **três configs reais preservados byteporbyte**. Resultado final delivery/avalaunch_v7/V7_EXTRACTED_PACKAGE_PROOF.json. Nenhumjob/agentativo. ZIP e capturas conferidos e prontos para entrega. Não afirma mame.exeWindows/BATexecutados: sóequivalenteLinux comarquivosWindows epathscomEspaços.

## Guardrails técnicos preservados

GPU700000WRITEONLY, leitura708000 comswap8040E0 eIRQ7. **FF82C4 shadow FUTURO enquanto FF82C8!=0;actual=(C4&1)xor(C8!=0)** conforme native2AEE,C6A18,IRQ1988/19BA/C6740/C69FA. BitmapminlowwaterWORDFF82BE/C0; fallbackfull0..620seFF838C!=0 oulimit>=621. Bothshares8192bytesread_u16(byteoffset), prefixasserttodos4wordszeroabaixobound quando FF838C0; não margem arbitrária nem mascararassert. Overlay621..701,marker702intocado.
Paletas dinâmicas prefer26varrem32/excluemusados+9;26 NÃO reserva global. PaletaDcompartilhada não recolorida. ScratchFF7F00..7F7F,signature5457; white7F16,slot17,base18..1B,green1C/slot1D,drawword1E..1F,buf20..2F,mask30..33,valid38/bank39,backupwhite40..5F/green60..7F. Matcher16RGBcomactualpen7=0/source7normalizado0 CORRETO; agenteauditanteinverteuactual/source e recomendaçãofoirejeitada. Não ignoraractualpen7 (nativeclaim). NativepageFF8030 pode924000fade. BackuprestoreRGBpreservahighbrightness;tabledivergentenativavence.
FastHUDtemplate10underlays+53labels;6numerosshortcut0..9equivalent;10..255formatteroriginal. WRAM/gameplayhelpers idênticosv6/entrypointslegacyfixos. Builder `tools/build_training_avalaunch_v7.py`,helpersreuse+fastHUD; NÃO rerodar sobre snapshots.

Fontes externas já consultadas e cache:
- https://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps2.cpp — `/home/ubuntu/upload/raw.githubusercontent.com_mamedev_mame_mame0264_src_mame_capcom_cps2.cpp_76beed9e-19b3-4992-a67e-6218bece470a.md`. Linha gigantesca, extrairsubstring. Latch240 (não256); rendercode base+(y&6000)<<3, reverseobjordem, blockcode alinhado16colunas.
- https://docs.mamedev.org/luascript/ref-devices.html — `/home/ubuntu/upload/docs.mamedev.org_luascript_ref-devices.html_f7dcb4d4-e408-42fa-86e3-77a2be79cada.md`. vpos() NÃOexiste; frame_period/scan_period/time_until_pos usados. Antigosswaps0provadosinvalidos porerrosilenciosointap.
- Avalaunchobjdump `/tmp/v7-native-banksync.txt`, `/tmp/v7-native-object-final.txt`, `/tmp/v7-native-object-emit.txt`, `/tmp/v7-native-objects.txt`, `/tmp/v7-native-irq.txt`.
- Dumpsusuário `/home/ubuntu/upload/ssf2xj.zip` e `/home/ubuntu/upload/ssf2xjdi.zip` intocados. Pofsource em user_training_reference/fbneo-training-mode/games/ssf2xjr1/, frameFF801D/turboFF83A9.

AmbienteLinuxARM64MAME/usr/games/mame0.264, m68kGNUtools. DriverSSF2Xjr1d/dead_cps2. ROMpathcandidate/romset+windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR (dummyHLEteste, nãoEPROM). Tests -autoboot_delay0 -nothrottle -videonone -soundnone -skip_gameinfo -seconds_to_run120, cfg/nvramQAisolados. SemtrabalhoemWindowsreal/placa nesta etapa.
