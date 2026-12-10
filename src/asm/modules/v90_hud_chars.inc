/* ========================================================================
 * GERADO POR tools/v90_hud_chars.py -- NAO editar a mao.
 * Painel do HUD por personagem (V90/V91).
 *   gh_v87_off  17 x 16 B : 6 words = fontes da chave; word6 bit1 =
 *                          digrafos assados (Boxer); word7 = 0
 *   gh_v87_lut  17 x 64 B : 6 rotulos; a variante segue GH_V91_LN
 *                          (8 = V90 entregue, 9/10 = nomes inteiros V91)
 *   gh_v90_fam  17 x  8 B : familia do especial por slot, 0xfe = numero
 *                          direto no ator, 0xff = slot vazio
 *   gh_v90_lab  17 x  8 B : 1 = numero he a forca da familia armada
 * 17a linha = reserva (id fora da tabela cai nela, linha 0 de fato).
 * ======================================================================*/

        .if GH_V90_CHAR          /* V90: tabelas por personagem           */

        .align  2
gh_v87_off:
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  0 RYU      */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  1 EHONDA   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  2 BLANKA   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  3 GUILE    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  4 KEN      */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  5 CHUNLI   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  6 ZANGIEF  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  7 DHALSIM  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  8 DICTATOR */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  9 SAGAT    */
        dc.w    0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122, 2, 0             /* 10 BOXER    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 11 CLAW     */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 12 CAMMY    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 13 THAWK    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 14 FEILONG  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 15 DEEJAY   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 16 RESERVA  */

        .if     GH_V91_LN == 8   /* 8 glifos por rotulo (V90 entregue) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN SHORYU  TATSUMAKREDHADOUSHINKHADSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  0 RYU      */
        .ascii  "FLYHEADBBUTTDROPDBLHEADBHANDS   OICHTHROSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING VERTROLLELECTRICRAINBOWRSHAVEROLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONICBOOFLASHKICDBLSOMER                SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN SHORYU  TATSUMAKCRAZYKCK        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  4 KEN      */
        .ascii  "SPINNINGHYAKURETKIKOUKENUPKICKS SENRETSUSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPINPILEBEARGRABLARIAT  FINALATMBANISHFLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGAFIREYOGAFLAMYGATELEPYOGABLST        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCHOCRSCISSORKHEADSTMPDEVILREVKNEEPRESSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGERSHTTIGERUPPTIGERLOWTIGERKNE        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIGG.UPPER HEADBUTTSTRAIGHTUPPERDASSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTFLSWALLDIVKBACKFLIPFLIPKICKIZUNAROLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNONSPSPIRALARSPINKNUKSPINDRIVHOOLIGANSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHOAKMEXTYPHODBLTYPHO                SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA   FLAMEKICREKKASINCHICKWNG        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBATKICMACHGUNNAIRSLASHJACKKNIFSOBATCARSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN SHORYU  TATSUMAKREDHADOUSHINKHADSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 16 RESERVA  */


        .elseif GH_V91_LN == 9   /* 9 glifos por rotulo (V91 economica) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN  SHORYUKENTATSUMAKIREDHADOU SHINKHADOSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  0 RYU      */
        .ascii  "FLYHEADBTBUTTDROP DBLHEADBT100HANDS OICHTHROWSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING  VERTROLL ELECTRIC RAINBOW  SHAVEALL SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONICBOOMFLASHKICKDBL SOMER                  SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN  SHORYUKENHURRICANECRAZYKICK         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  4 KEN      */
        .ascii  "BIRDKICK HYAKURETSKIKOUKEN UPKICKS  SENRETSU SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPINPILEDBEARGRAB LARIAT   FINALATOMBANISHFL SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGAFIRE YOGAFLAMEYOGATELEPYOGABLAST         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCRUSH SCISSOR  HEADSTOMPDEVILREVSKNEEPRESSSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGERSHOTTIGERUPP TIGERLOWKTIGERKNEE         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIG G.UPPER  HEADBUTT STRAIGHT UPPERDAS SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTAL  WALLDIVE BACKFLIP FLIPKICK IZUNAROLLSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNONSPKSPIRALARRSPINKNUCKSPINDRIVEHOOLIGAN SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHAWK TYPHOON  DBLTYPHO                   SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA    FLAMEKICKREKKASINKCHICKWING         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBATKICKMACHGUN  AIRSLASH JACKKNIFESOBATCAR SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN  SHORYUKENTATSUMAKIREDHADOU SHINKHADOSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 16 RESERVA  */


        .else                    /* 10 glifos por rotulo (V91 cheia, teto geometrico) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN   SHORYUKEN TATSUMAKI RED HADOU SHINKU HADSUPER     "
        .byte   0,0,0,0   /*  0 RYU      */
        .ascii  "FLY HEADBTBUTT DROP DBL HEADB 100 HANDS OICHO THR SUPER     "
        .byte   0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING   VERT ROLL ELECTRIC  RAINBOW   SHAVE ROLLSUPER     "
        .byte   0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONIC BOOMFLASH KICKSOMERSAULT                    SUPER     "
        .byte   0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN   SHORYUKEN HURRICANE CRAZY KICK          SUPER     "
        .byte   0,0,0,0   /*  4 KEN      */
        .ascii  "SPIN BIRD HYAKURETSUKIKOUKEN  UP KICKS  SENRETSU  SUPER     "
        .byte   0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPIN PILE BEAR GRAB LARIAT    FINALATOM BANISH FL SUPER     "
        .byte   0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGA FIRE YOGA FLAMEYOGA TELEPYOGA BLAST          SUPER     "
        .byte   0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCRUSHERSCISSOR   HEAD STOMPDEVILS REVKNEE PRESSSUPER     "
        .byte   0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGER SHOTTIGERUPPERTIGER LOW TIGER KNEE          SUPER     "
        .byte   0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIG  G.UPPER   HEADBUTT  STRAIGHT  UPPERDAS  SUPER     "
        .byte   0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTAL   WALLDIVEK BACKFLIP  FLIP KICK IZUNA ROLLSUPER     "
        .byte   0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNON SPKSPIRALARW SPIN KNUCKSPIN DRIVEHOOLIGAN  SUPER     "
        .byte   0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHAWK  MEXTYPHOONDBLTYPHOON                    SUPER     "
        .byte   0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA     FLAME KICKREKKA SINKCHICK WING          SUPER     "
        .byte   0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBAT KICKMACHINEGUNAIRSLASHERJACK KNIFESOBAT CAR SUPER     "
        .byte   0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN   SHORYUKEN TATSUMAKI RED HADOU SHINKU HADSUPER     "
        .byte   0,0,0,0   /* 16 RESERVA  */
        .endif

        .align  2
gh_v90_fam:
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /*  0 RYU      */
        .byte   0x00, 0x04, 0x06, 0x02, 0x08, 0xfe, 0, 0                         /*  1 EHONDA   */
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /*  2 BLANKA   */
        .byte   0x00, 0x02, 0x04, 0xff, 0xff, 0xfe, 0, 0                         /*  3 GUILE    */
        .byte   0x00, 0x04, 0x02, 0x08, 0xff, 0xfe, 0, 0                         /*  4 KEN      */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /*  5 CHUNLI   */
        .byte   0x02, 0x04, 0x00, 0x08, 0x0a, 0xfe, 0, 0                         /*  6 ZANGIEF  */
        .byte   0x00, 0x02, 0x04, 0x08, 0xff, 0xfe, 0, 0                         /*  7 DHALSIM  */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /*  8 DICTATOR */
        .byte   0x00, 0x02, 0x04, 0x06, 0xff, 0xfe, 0, 0                         /*  9 SAGAT    */
        .byte   0xfe, 0xfe, 0xfe, 0xfe, 0xfe, 0xfe, 0, 0                         /* 10 BOXER    */
        .byte   0x00, 0x02, 0x04, 0x0c, 0x0a, 0xfe, 0, 0                         /* 11 CLAW     */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /* 12 CAMMY    */
        .byte   0x00, 0x04, 0x06, 0xff, 0xff, 0xfe, 0, 0                         /* 13 THAWK    */
        .byte   0x00, 0x02, 0x04, 0x06, 0xff, 0xfe, 0, 0                         /* 14 FEILONG  */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /* 15 DEEJAY   */
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /* 16 RESERVA  */

        .align  2
gh_v90_lab:
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  0 RYU      */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  1 EHONDA   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  2 BLANKA   */
        .byte   1, 1, 1, 0, 0, 0, 0, 0                         /*  3 GUILE    */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  4 KEN      */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  5 CHUNLI   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  6 ZANGIEF  */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  7 DHALSIM  */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  8 DICTATOR */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  9 SAGAT    */
        .byte   0, 0, 0, 0, 0, 0, 0, 0                         /* 10 BOXER    */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 11 CLAW     */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 12 CAMMY    */
        .byte   1, 1, 1, 0, 0, 0, 0, 0                         /* 13 THAWK    */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /* 14 FEILONG  */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 15 DEEJAY   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 16 RESERVA  */

        .endif  /* GH_V90_CHAR */
