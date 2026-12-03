# SSF2X Avalaunch training v4 — concluída e validada em emulação

21/11/2026. Usuário Massao, PT-BR. Foco exclusivo em Super Street Fighter II X japonês 940223, base Avalaunch fornecida em `ssf2xjdi.zip`. A v3 já foi executada na placa real segundo o usuário. A v4 ainda não tem confirmação física. Placa informada: 93646B-6, slot10/trilhas existentes, jumpers transcritos `COOC`, `OCOCOC`, `COCOCOCO`, `COCOCOCO`; não inferir nova pinagem, tipo de EPROM ou PAL dessas informações.

**Atualização de 21/11/2026:** o usuário executou o pacote v4 no seu Windows e confirmou: “estou rodando e esta funcionando muito bem”. A limitação de execução nativa pelo agente permanece; a confirmação no Windows é do usuário. V4 física ainda não confirmada. A v5 está separada e melhora somente apresentação do menu/HUD, preservando os helpers de gameplay v4 e ROM3/4.

## Artefatos finais

Snapshot preservado: `prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated/`. V3 preservada e intocada em `training_menu_avalaunch_v3_validated/`, para rollback. Candidato v4 de desenvolvimento separado em `training_candidate_avalaunch_v4/`.

Entrega física: `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v4/SSF2X_AVALAUNCH_TREINO_V4_ROM10.zip`. Contém somente `chips/ssf2xjdi_training.10`, `LEIA_ME_V4.md`, `SHA256SUMS.txt` e manifesto. Nenhuma ROM3/4, BIOS, chave ou dependência de QSound neste ZIP. O pacote foi reaberto e sua imagem comparada byte a byte com a ROM10 testada.

ROM10 FINAL: 524288 bytes; payload3542 bytes; SHA256 `18d399895f3130ebad1c167fb40512fe67ce4bb5596d81b72fd05090ce9ad182`. O hash anterior experimental `f4ddceaec4da3bfec39a5c215aa1943a493dcf9a47d6e443ab60360ec1b625a5` era a primeira v4 sem sincronização de câmera: não é a entrega final.

ROM3 e ROM4 idênticas à v3 Avalaunch que o usuário instalou, portanto atualizar somente ROM10 na mesma instalação. SHA256 ROM3 `416d619828c6807bb0e3c7fa40adf30941bbed13e93b24a0583a2e7276f2d690`; ROM4 `e121e10f0f9d11f47c899b04c415da9e9bf66c268003fcdfe50591908681db8c`. Todos os entrypoints fixos preservados: wrapper380000, apply_training_options3803DC, apply_dummy_position380474, clear_training_overlay3804E4, stun380BB2, input380C04, aux380C1E, coreinput380C38, coreaux380C56. Build e manifesto fazem asserts.

## Causa e correção

A v3 escrevia vida/life_backup/life_hud=7FFF a cada frame. Isso foi reproduzido no MAME: NORMAL-FULL/NUNCA-FULL presos no impacto (101 frames amostrados de freeze, hurt0/recuo0); VIDA NORMAL/disabled permitia hurt44/45 e recuo60. O ensaio antigo de gameplay v3 usou HP2 OFF e não detectou o defeito de VIDA CHEIA. Não atribuir esse bug ao anti-dizzy ou às posições.

Referência recebida `fbneo-training-mode.zip`, analisada somente SSF2X e componentes comuns necessários. Pof usa trainingmaxhealth7FFF e reposição condicionada ao fim da sequência; projectile_ready é byte+1D4==0. V4 implementa política própria equivalente no princípio: recupera somente se ambos atores standing/crouching, freezes zero, atacante sem projétil e alvo sem duração de dizzy. Vida normal reduz excesso a0090 em estado seguro e não recupera dano. Anti-dizzy continua separado da reação/hitstun.

Posição agora fica pendente no menu e é aplicada uma única vez ao fechar/entrar na luta; POS_PENDING é limpo. A primeira tentativa one-shot sem câmera falhou nos cantos: clamping deslocava e aproximava os atores. Corrigido sincronizando câmera nativa FF8ED4 e scroll FF8036=cam-C0 junto aos atores. Câmera de seleção é minFF8C54, maxFF8C56 ou média desses bounds para meio. Nenhum write contínuo ou trava dos atores/câmera. Disassembly fornecido: round-init4F94, câmeraCC4A6–CC4C8, clampsCC5B2–CC616. Agente read-only `job_kKWYphEh` concluído; não há trabalho pendente.

## Testes FINAIS com o hash acima

MAME0.264 `ssf2xjr1d/dead_cps2`, cada ensaio com cfg/nvram próprio. Loader só escreve ROM10 e cache de opcodes com bytes idênticos antes da IRQ, usando autoboot_delay0. Scripts de prova apenas entradas físicas, readbacks e capturas, sem writes de RAM de gameplay/desenho Lua. Áudio não validado (`-sound none`); QSound de preenchimento do laboratório permanece fora da entrega física.

Quatro provas em `hit_reaction_analysis/v4/final-*` e no snapshot `validation/`. `TRUE_COMBO_PROOFS_V4.json` e `MAME_V4_COMBO_ANALYSIS.log` confirmam duas quedas reais de vida com estado0E entre os hits, não apenas dois hits separados; não depender do hitstun_counter+11D nem inventar contador Lua.

- P2 NORMAL-FULL: hits2, hurt37, freeze26, recuo38; segundo dano relativo14; refill38, HPfinal7FFF.
- P2 NUNCA-FULL: hits2, hurt35, freeze24, recuo38; segundo dano15; refill37, HPfinal7FFF.
- P1 NORMAL-FULL, atacado por P2 humano: hits2, hurt37, freeze25, recuo42; segundo dano16; refill39, HPfinal7FFF.
- P2 NORMAL-OFF/VIDA NORMAL: hits2, hurt37, freeze26, recuo38; segundo dano14; nenhum refill; HPfinal0086.

O primeiro dano ocorre em relativo0, onde estado ainda0 mas freeze já ativo; estado0E em todos os frames entre primeiro e segundo dano. Refills apenas com vítima0/2, atacante0/2 e freeze0, depois da reação. Contador nativo máximo1 nos quatro ensaios é apoio, não a única prova. NORMAL preserva acúmulo nativo de stun máximo3; NUNCA máximo0.

`MAME_V4_POSITION_STUN.log`: após40frames esquerda P1/P2=01A8/0128 cam0100; direita0358/03D8 cam0280; meio0200/0280 cam0198, já assentada pelo jogo. Posição não muda enquanto menu aberto, pending1; pending0 após fechar. P2 caminhou livre após preset. NUNCA + AUTO:10 quedas reais de vida, hurt274/recuo344, nenhum dizzy, máximo stun0. SEMPRE: dizzy em1hit. Sem LUAERROR.

`MAME_V4_TABS.log`:24 checkpoints. `MAME_V4_INPUT.log`: failures0, attacks_open0, jumps_open0, position_pin_used0; B2 não vaza golpe, controles restaurados e seis estadosHUD4,4,4,4,4,4. `MAME_V4_CONTINUITY.log`:60 frames consecutivos com116/116 pixels das letras preservados.

`DELIVERY_VALIDATION_V4.json` registra integridade do ZIP e os resultados. Scripts raiz `tools/build_training_avalaunch_v4.py`, `tools/mame_ssf2x_hit_reaction_compare.lua`, `tools/analyze_avalaunch_v4_combo_proofs.py`, `tools/package_training_avalaunch_v4.py`; cópias de fonte/ELF/payload/provas preservadas. Não sobrescrever o snapshot final por novo teste experimental.

## Limites e próxima resposta

Não afirmar v4 testada fisicamente até Massao confirmar. Na instalação v3 Avalaunch funcional, regravar somente ROM10, sem novo byte-swap; conservar03/04 e todos os outros chips. Menu não é pausa geral; em1P CPU continua, dummy neutro em2P humano. HUD mostra estados, não frames. SuperWalk/addons não implementados. Entregar o ZIP de ROM10, não um relatório como substituto do hack.

## Pacote Windows solicitado após a entrega de ROM10 — 21/11/2026, 14h54

Usuário decidiu NÃO gravar ainda, quer testar no Windows10. Confirmou explicitamente preparar SEM SOM por enquanto. Pacote completo de jogo+MAME oficial+BAT: `delivery/avalaunch_v4/SSF2X_AVALAUNCH_V4_WINDOWS_MAME0264.zip`, cerca108MB. ArquiteturaWindowsx64, mesmoMAME0.264/driverSSF2XJR1D. SFXoficial incluído intacto eextraídoautomaticamente peloBAT na primeiraexecução; não precisaMAME/7Zippréinstalados. Reserva1GBlivre. User abre `INICIAR_TREINO.bat`, nãoROMpelo browsersemloader.

ROMset completa dosdumps+ROM10final, loaderportátil sóROM10/cache, cfg/nvram/capturasisolados, semqualquergravaçãofísica. DependênciaQSoundzerada isolada em `dependencia_HLE_SEM_SOM_NAO_GRAVAR`, explicitamente NÃOéBIOS e NÃOéROMda placa. FonteoficialQSound0.264confirma leiturasruntime deDSP parafiltros/pan/ADPCM; zeros não suportam áudio correto. Relatóriointerno `windows_v4_qsound_review.md`. Não prometeraudio. Pasta `audio_original` permiteBIOSautênticofuturousuário; PowerShell comparaSHA1esperadoantesdehabilitarDirectSound. No pacoteatualnenhumBIOSautênticoexternobaixado.

MAMEWindows SFXSHA256oficial `886b23cda98a71bf1e9a4aeb7d89d5e7cbc0d1adba2ac3f91c969ee840d90b94`, URLmamedevGitHubtagmame0264. Toda licençaoficialpreservada. BATASCII/CRLF, rendererGDIjanelaevitaD3DX9legado, controlemenu5hold/ALT B2, configuraçãoTAB; P2RFDG eAconfirma. `VERIFICAR_PACOTE.bat` fazdiagnósticoautomáticoopcionaldeinputs/HUD.

Validação: ZIPextraídoem diretóriocomespaços; MAME Linux0.264reexecutado sócomarquivosdesse pacote, passouINPUT_VALIDATION_COMPLETEfailures0/attacks0/jumps0/pin0 e6cargas4. ROM10 eSFXhashes conferidos eZIPreabertosemerro. **Executável/BATWindows NÃOexecutados nativamente**: sandboxéARM64Linux, WineARM64incompatívelcomWindowsx64. Tentativainterrompidaeprocessoslimpos; nãoatribuirsucessopeloWine. LogsJSON em `windows_v4_build/validation/`. Script `tools/build_avalaunch_v4_windows_package.py`. TesteuserWindowsainda necessário; v4físicanãotestada. NãoentregarROM10ouproporgravarnestaetapa atéusuáriovalidarnoPC.
