# SSF2X Avalaunch v5 — final validada em emulação

21/11/2026, 15h38 BRT. Usuário confirmou v4 funcionando muito bem no Windows10; não quer gravar ainda. Foco exclusivo em SSF2X japonês940223/baseAvalaunch fornecida. V3 física confirmada pelo usuário, v4/v5 físicas não confirmadas. V5 Windows aguarda confirmação dele.

Atualização 21/11/2026,15h47: usuário confirmou v5 no Windows: “aparentemente deu tudo certo”. Pediu compactar HUD em12px, remover BOXER P1, subir indicadores e tarja parcialmente transparente; autorizou azul. V6 separada usa padrão nativo quadriculado com50%pen0 azul e50%pen15 transparente, sem flicker ou writes de paleta. Estado detalhado em AVALAUNCH_V6_WORK_STATE.md. V5 física continua não confirmada.

## Artefatos finais

V3 e V4 snapshots intocados. Novo snapshot `/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_menu_avalaunch_v5_validated/`. Candidato histórico separado `training_candidate_avalaunch_v5/`. Não sobrescrever snapshots validados com builders.

Entrega `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v5/SSF2X_AVALAUNCH_V5_ATUALIZACAO_MAME0264.zip`:11856846bytes,11,9MB. SHA256 `d580475351e26ebee69357665f2df9833475548fcb6600fe84fc163c9101fb94`. Imagens reais `delivery/avalaunch_v5/MENU_V5_PRETO.png` e `HUD_V5_12.png`. ZIP reaberto/CRC verificado; ROM10 extraída/hash correto; imagens verificadas.

ROM10:524288bytes, payload4048, SHA256 `9321808cea199ae061d92567f096c7021a30309b24b8acd2f59d50c1faf4a0bb`. Única entrada diferente na ROMset contraV4:`ssf2xjdi_training.10`. ROM3/4 e demais chips byte idênticos. Helpers de health/stun/input/position byte idênticosV4 e todos entrypoints preservados. Builder `tools/build_training_avalaunch_v5.py`; pacote `tools/package_avalaunch_v5_update.py` (recusa sobrescrever snapshot).

ZIP é overlay para o pacote WindowsV4 existente: roms/ssf2xjr1d.zip, treino/chips/ROM10, loader idêntico, validadorUI atualizado, launcher títuloV5, README/manifestos/fotos. NÃO contém outroMAME, config/cfg, nvram, emulador, áudio ou dependênciaQSound. FecharMAME, fazer cópia da pasta atual, extrair dentro da pasta INICIAR_TREINO.bat aceitando substituição. Controles permanecem. Áudio permanece desligado. Não propor EPROM nesta etapa.

## Alterações nativas

Menu preto real enquanto aberto, cenário/atores/HUD voltam ao fechar. Opções24→12px; inícioy70→58; dicaD0→98; B1MUDA B2SAI. Fontes nativas mantidas. Sem paleta ou mecânica de carga modificadas.

Helper lê shadowFF804E, máscaraFFC1, escreveCPSB804166. Stage observado shadow0B4E→hardware0B40. FlagFF7F15. Limpa objetosGPU0..620 nas janelas700000/708000, preserva fonte621..701 e marker702. PollUI chamaoriginal e restaura controle canônico atual ao fechar. 804166 é WRITE-ONLY noMAME, leituraFFFF; teste correto é write-tap passivo.

Formatterdecimal sem zeros,1/2dígitos0..99, acima disso--. EndereçosP1 FF84CE/84D6/850E/852B/8524/8522, P2+400, sem alteração. 10/12 são estados transientes nativos doCrazyBuffalo, nãoframes.

## Provas finais

MAME0.264 LinuxARM64, ssf2xjr1d/dead_cps2. Loader somenteROM10/opcodecache, autoboot_delay0. Inputs/readbacks/capturas sem writesRAMgameplay nem desenhoLua.

- UI_V5.log passou PASS_BLACK_MENU_CONTROL_AND_12PX_ROWS, PASS_NATIVE_VIDEO_RESTORED_THREE_FRAMES, INPUT_VALIDATION_COMPLETE failures0 attacks_open0 jumps_open0 pin0. Hardware0B40/shadow0B4E; restauração exata em3frames; imagem restaurada inspecionada.
- TABS_V5.log:24 checkpoints completos semLUAERROR.
- CONTINUITY_V5.log:60frames preservam116/116 pixels de glifo. Prova adicional60imagens: mínimo0.9661225818452381 dospixels pretos. V5_BLACK_PIXEL_PROOF.json.
- GAMEPLAY_V5.log:3posições esquerda01A8/0128, direita0358/03D8, meio0200/0280 assentadas; dummy livre; NUNCA10hits/hurt272/recuo344/meter0; SEMPRE1hit.
- V5_TRUE_COMBO_PROOFS.json: NORMAL-FULL e NUNCA-FULL dois danos relativos0/15, estado0E entre ambos, semidle. Refill37/38 respectivamente, somente ambosatores0/2 e freeze0, vida final7fff. CSV/logs em validation/combos-*.
- SUPER_HUD_V5.log:raw4_6_8_10_12=1 rendered10=1 rendered12=1 max_digits2. Inputs carregarback;forward4;back4;forward1 SEMsoco;LPpróximoframe. Raw10age171/raw12age175; vídeo e objetos latched têm atrasos. Capturaage175 realmente mostra10; capturaage177 mostra12 apesarrawjá2. Não usar nomePNG como valor exibido; imagens já lidas visualmente. Não latch artificial ou estadosforçados.
- ZIP extraído sobre cópia do pacoteV4 em `/tmp/SSF2X v5 atualizacao final` (pasta com espaços) e arquivos empacotados reexecutados MAME0.264Linux. UI/12px/black/restore/inputs passaram novamente. Log `windows_v5_update_build_validation/PACKAGED_UPDATE_MAME0264_LINUX.log`. Executável/BATWindows não executados nativamente pelo agente; V4Windows confirmada pelo usuário.

Assertions iniciais inválidas de write-onlyFFFF, aliasVRAM repopulado depoisframe e filtroCPU-PC emtap produziram falhas da INSTRUMENTAÇÃO. Logs INITIAL_* preservados no candidato, excluídos das provas finais. A ROM4048/hash932... NÃO mudou para satisfazer assertions; QA foi corrigida. Não esconder erro material, mas não chamar isso de regressão da ROM.

## Sombra azul

Agentejob_vVjR6Qxy concluído. Documento `SUPER_AFTERIMAGE_TRANSPARENCY_REVIEW.md` raiz/snapshot. Caminho CPS2/MAME observado usa prio_transpen(bitmap_ind16), cores indexadas/prioridade/pen15 transparente, semblend RGBfracionário. Alpha/prio_alpha são primitivasRGB separadas não demonstradas nesse caminho.

Criação específica do afterimage NÃO completamente rastreada até registro/paleta exclusiva. Não afirmar como fato dither/flicker/recoloração apenas, nem impossibilidade de toda simulação translúcida. Esse caminho não demonstrou alpha selecionável para reaproveitar numa janela. V5 mantém alternativa preta autorizada e validada, sem alterar paletas/gameplay.

## Próxima ação

Entregar ZIP atualização com instruções3passos, imagens reais menu/HUD12, explicar descoberta da transparência com limites precisos. Não afirmar V5Windows/placa validada até usuário confirmar, nem orientar gravar agora. V3/V4 e dumps permanecem preservados.
