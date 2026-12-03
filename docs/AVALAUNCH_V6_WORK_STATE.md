# SSF2X Avalaunch v6 — HUD compacto e tarja azul, final validada em emulação

21/11/2026,16h04 BRT. Usuário confirmou v5 funcionando no Windows (“aparentemente deu tudo certo”). Pediu HUD também com12px, retirar BOXER P1 e subir texto, mais tarja parcialmente transparente para contraste; autorizou azul como super. Não gravar ainda. V3 física confirmada pelo usuário; v4/v5 Windows confirmadas; v6 Windows/física ainda não confirmadas.

## Final

V3/V4/V5 snapshots intactos. Novo snapshot `prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated/`; candidato histórico `training_candidate_avalaunch_v6/`. Não sobrescrever snapshot com builders.

ROM10:524288bytes,payload4180bytes,SHA256 `eeaac85e969b73a8c71bfdb88bd9aace0e097175fbdee07837f5f71a500f0ffb`.

Entrega `/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v6/SSF2X_AVALAUNCH_V6_ATUALIZACAO_MAME0264.zip`:11865357bytes,11,9MB,SHA256 `f2e86d86deddd033523121cd6717bd91e3242c401e0fe57636123e845bb726f6`. ZIP reaberto/CRC, ROM10 extraída/hash, fotos verificadas. Imagens `HUD_V6_AZUL.png`, `HUD_V6_CENARIO_CLARO.png`, `HUD_V6_12.png` na mesma pasta. Cenário claro e12 inspecionados.

ZIP overlay da pasta Windows existente, sem outroMAME, cfg/nvram/controles/áudio. FecharMAME, copiar pasta atual para backupV5, extrair dentro da pasta INICIAR_TREINO.bat aceitando substituir, abrir mesmoBAT. Continua semsom. Não recomendarEPROM. LoaderROM10 permanece idêntico; HUD/tarja são68000, nãoLua.

## Implementação

Sócorpo draw_boxer_hud(380922..380B0A) alterado e helperapenso apósV5payload4048. Bytes antesHUD e depoisHUD atéfimV5 byte idênticos. Todos symbols/entrypointsV5 preservados. Menu, health/stun/input/position e restorehelperV5 byte iguais; ROM3/4 e demais arquivosROMset iguais (únicaentradaalteradaROM10).

RemoveBOXERP1/P2 semremovernomes originaisjogo. Camposmaisaltos: nativeY40/4C/58, screenY48/60/72; passo12px. Xs/labels/valores/campos/cargaformatterV5 iguais.

Tarja: duaspainéis160x32.10records total, blocos2x2tiles. NativeX58(onscreen24),108(onscreen200),NativeY40(onscreen48),5blocos32px porcoluna. TilebaseF270/adjF271/F280/F281, atributoblock1116(nx2,ny2,palette22), priorityE000 igualfonte. Emitidosantesdosglifos parafonteterprioridadecerta noCPS2/MAME. Registros621..630fundos, fontesdepois, tudo limitadoOBJ_END7015F0/7095F0; maximoteórico75registroscom6valores2dígitos. HUD_OFF/menu/clear_tail removem tarja normalmente.

Cada16x16tiletem128pixels pen0 e128pen15, padrãoxadrezestático. Nativepalette22pen0F118→RGB17/17/136escuro; paleta existente tambémna tabelaROMglobal. NÃOescrevepaletas, nãoescurecepersonagens/cenário nemreservaarbitrariamentepalette. NÃOalphaRGB50%; são50%pixelsazuis e50%vazados, semflickerporalternânciaframes.

## Correção técnica importante

Decoderantigo `load_gfx_region` sóintercalavaROM_LOAD64_WORD; faltava CPS2unshuffle. Portanto conclusãoprévia “nenhum solidtile0..FFFF” era inválida, nãoausênciadeasset! Decoderauxiliarnovo `tools/inspect_cps2_native_patterns_v6.py` aplicaunshuffleoficialem2MiBuint64banks (words paresseguidasdasímpares), corrigeplanes e reconstróiG0x8047visualcorreta. Descobriu28855tilessem15 echeckerboardF270. Nãoalteroudumps/GFX, sóleitura. Dados `v6_gfx_analysis/cps2_tiles.npy` eJSONpatternscached; necessárioao rebuild/teste. Fonteoficialhttps://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps2.cpp, fetchsalvo emupload/...76beed9e-19b3-4992-a67e-6218bece470a.md.

Agentejob_BDjFK1Kk concluído, `HUD_V6_CONTRAST_REVIEW.md`: palDcompartilhada,nãomodificar; nenhumareserva depaletteprovada; usarunderlaypalexistente. Palette23tambémazul,masfinalusa22semwrites. Suaanálisenãoafirmaafterimageexato; efeitooriginalcontinuanãocompletamenterastreado.

## Validação final

MAME0.264LinuxARM64/ssf2xjr1d/dead_cps2, inputs/readbacks/screenshots semwritesRAMgameplay/desenhoLua. Autoboot_delay0, loaderROM10/opcodecache.

- SUPER_HUD_V6.log: HUD_LAYOUT_V6_PASS bars10,glyphs59,step12,title_removed1,palette22original1. Raw4/6/8/10/12, rendered10/12, max_digits2. Capturaage177mostra12; rawnesseframe2porlatênciavídeo. TambémrodoucenárioT.Hawkclaro porreusarNVRAMdeteste, logSUPER_HUD_V6_BRIGHT_STAGE.log ePNGv6-hud-blue-bright-stage.pngpreservados. Últimaruncontroladafreshcfg/nvramcenárioKen.
- HUD_PIXELS_V6.log/V6_HUD_PIXEL_PROOF.json:60framesconsecutivospreservamletrasbrancasepixelsazuis;14quadrosdesuperconfirmazulopaquecorretoevazioscommúltiplascoresdocenário,nãosolidfill; nenhumaalternânciaframe dopadrão.
- UI_V6.log: menu preto/12pxmenu, restauração3frames, inputsfailures0/attacks0/jumps0/pin0. MenuV5inalterado.
- GAMEPLAY_V6.log:3posições,dummy livre,10NUNCA comhurt274/recuo344/meter0;1SEMPRE.
- V6_TRUE_COMBO_PROOFS.json: NORMAL-FULL e NUNCA-FULL2HPquedasrel0/15, vítima0Eentresemidle;refill38emambos,sóambosatores0/2/freeze0;hp_end7fff,recuo42. Nãousar+11Dcomoúnicaprova.
- ZIPextraído sobrecópia de pacoteem `/tmp/SSF2X v6 pacote final` (espaços) erodadonovamentecomMAME0.264Linux/validadorempacotado. PassouUI/menu/restore/inputs. Log `windows_v6_update_build_validation/PACKAGED_V6_MAME0264_LINUX.log`. Binário/BATWindows NÃOexecutadosnativamentepeloagente.

QAinicialassertsingleframealiaslayoutfalhou,latch-safeamostragem80..139corrigida semmudarROM(hashigual). Histórico INITIAL_SINGLE_FRAME_READBACK.logretidocandidatoexcluídoFinal. Tentativacomparação screenshotsV5/V6identicasinteirasera inadequada: NVRAMreusadomudoucenário;depoisfreshconfigs,fasedevídeodasanimacõestambémvaria pormaiortrabalhoGPU. NãoprometerRGBidênticodeatores emmesmocallback. Prova finalfocapadrãoazul/transparente/continuidade;preservaçãogameplay/paletas ébytecompare+regressãocombates, semfalsaasserção exigindoidentidadefullframe.

## Ferramentas e próxima resposta

Build:tools/build_training_avalaunch_v6.py. QA:tools/create_mame_v6_validators.py, check_avalaunch_v6_hud_pixels.py, mame_ssf2x_hit_reaction_compare.lua(chain_step6,REACTION_ROOT/OUT/CASE). Pacote:tools/package_avalaunch_v6_update.py(recusafinalexistente).

EntregarZIPeumaimagemreal. Explicarbrevemente tarjaazulporpixelsvazados(nãoalpha/nãopiscaframes), HUD12px/semBOXERP1/maisalto,vidas/combosinalterados. Usuáriodevetestarv6noWindows. Nãoorientargravação.
