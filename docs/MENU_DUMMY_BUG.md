# Defeito das linhas da aba DUMMY (V10) — diagnóstico

Loop nativo do menu (payload V9S desmontado, endereços da imagem V10):

    38149a: jsr  rev_menu_rows_v10        ; substituiu bloco que fixava d7/d6 por aba
    3814a0: ...  DIR_CAPTURE_V8 -> d7=7, d6=1
    3814ac:      move.b REV_SCROLL,%d5    ; d5 = indice RELATIVO da linha (cursor)
    3814bc:      move.w #0x58,%d1
    3814c0:      jsr  rev_map_row_v10     ; converte linha -> indice GLOBAL em %d7
    381500:      jsr  rev_menu_label_v10  ; usa %d7
    381514:      jsr  rev_menu_value_v10  ; usa %d7
    381528:      addi.w #12,%d1 ; addq.b #1,%d5 ; addq.b #1,%d7 ; subq.w #1,%d6 ; bne 3814c0

Cadeia de nomes nativa (menu_shadow_names_v9s, 8 bytes por entrada):
    0 VIDA1  1 SUP1  2 VIDA2  3 SUP2  4 STUN  5 POS  6 HUD  7 DIR
Valores: indices >= 4 vao para build_option_value (STUN -> NUNCA/SEMPRE etc.).

Bug: rev_map_row_v10 usava %d7 como indice relativo e o loop incrementa %d7 DEPOIS do
mapeamento. Iteracoes: d7=0 -> table[0]=4 (STUN); d7 vira 5 -> 5>3 -> table[0]=4; d7=6 ->
idem. Resultado observado: tres linhas "STUN" e o botao ciclava as tres para SEMPRE,
porque as tres linhas leram a opcao global 4.

Correcao: mapear a partir de %d5 (contadores relativoses usads pelo cursor e que o
incremento nativo mantem coerentes), nao de %d7.

Tambem precisa recheque: rev_menu_rows_v10 deve deixar %d7 = %d5 inicial? (nao e lido
antes do primeiro map_row) e o despacho de selecao (que chama rev_cycle_option_v10)
precisa receber o indice GLOBAL 8 para a linha REV.

## RESOLVIDO (build com ROM10 CRC32 6870D535)

* `rev_map_row_v10` passou a mapear a partir de `%d5` (indice relativo) em vez de `%d7`.
* QA de menu (reversal_impl/qa/v10/menu4): aba DUMMY com `sel=0` mostra
  STUN/NUNCA, POS/MEIO, DIR/LIVRE; com `sel=3` a janela desce (`REV_SCROLL=1`) e mostra
  POS/MEIO, DIR/LIVRE, REV/DESLIGA com o cursor '>' na linha REV.
* Botão na linha REV: `REV_MODE` 0 -> 1 (FIXO) -> 2 (ALEAT) -> 0 ✓; linha STUN continua
  no caminho legado (NUNCA <-> SEMPRE) e as abas TREINO/BOXER não mudaram.
* `%d6` do loop nativo é o NÚMERO de linhas (TREINO=4, DUMMY=3), não o contador-1:
  por isso a janela rolada continua com 3 linhas (POS/DIR/REV) sem precisar mexer em `%d6`.
* Motor revalidado no mesmo run depois de fechar o menu: epis=4, apply=78, fired=3,
  id do especial em +0x88 = 4.
* Efeito colateral achado de graça: com STUN=SEMPRE o dummy fica stunado, o estado
  para em 0E e a janela de 50 frames expira sem disparar (apply=150, fired=0).
  Providência para a V11: cancelar/estender o armo quando o objeto entra em stun.
