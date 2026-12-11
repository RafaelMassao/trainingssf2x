#!/usr/bin/env python3
"""V92: experimentos no caminho quente do cache de pose das caixas.

`GH_V92_MEMO` (memo RAM {ponteiro do frame -> ids})
--------------------------------------------------
A ideia era trocar as cinco leituras de ROM de `.v86_key` (bytes 8, 9, 0A, 0C e
0D do roteiro do frame, que sao funcao pura do ponteiro porque a ROM nao muda)
por 2 `cmp.l` numa tabela de 8 entradas x 16 B.

MEDIDO (2026-12-10, `docs/V92_CAIXAS_ZERO.md` §5.2): **nao ganha nada** --
`C8ED9FF6` = 41/41/42/42 com `rec`/`til`/`PLOW` identicos ao controle
`063E2518`.  Motivo, ja registrado em `docs/V91_CAIXAS_ZERO.md` §1.1 para
`GH_V88_KEY=1`: durante o pulo -- que e o que a sonda do MED cronometra -- **o
ponteiro do frame de animacao muda quase todo quadro**, entao o memo chaveado no
ponteiro erra quase sempre e so paga o custo do indice.

A janela original do memo (0xFF7B00) COLIDIA com `GH_V87_R2`
(`tools/v87_hud_zero.inc:76`, 32 registros = 256 B).  Realocado para
0xFF7960..0xFF79DF, o vao entre os contadores do `GH_V87_DIAG` (terminam em
~0xFF7958) e `GH_V40_SIGB` (0xFF7A00).  0xFF7D80..0xFF7EF0 NAO esta livre: e a
pilha privada `GH_V40_SBOT..GH_V40_SSTK`.

`GH_V92_HIT` (sonda de atribuicao)
----------------------------------
Monta a chave e roda os sete `cmp.l`, mas IGNORA o veredicto e sai pelo caminho
do acerto com delta zero: mantem o trabalho da chave e elimina os rebuilds.
MEDIDO: `0100 = 42` nas duas rodadas (chip `3E1EE95F`), contra 41 de
`GH_V88_DIAG=2` (que nem monta a chave).  Conclusao: **o quadro esta no corpo da
chave, nao nos rebuilds** (`docs/V92_CAIXAS_ZERO.md` §6).

`GH_V92_RAW` (encurtar a chave sem mudar a semantica)
-----------------------------------------------------
A sonda acima aponta as ~105 instrucoes de `.v86_key` como o preco.  Tres delas
sao carissimas por causa das correntes de `lsl.l #8`:

* K0 empacota os bytes 8, 9, 0A e 0C em cinco `move.b` + sete `lsl.l` + tres
  `or.l` (~260 ciclos).  Como o 68k escreve so o byte baixo num registrador de
  dados, da para obter o MESMO valor com duas instrucoes: `move.l 8(%a5),%d0`
  (traz 8, 9, A e B) e `move.b 0x0c(%a5),%d0` (troca o byte baixo por C).
  Isso tambem limpa uma poluicao que existia no K0 atual -- os bits altos de
  `%d0`/`%d1` sobreviviam aos shifts de 8 e 16 e carregavam `base_y` e `0x34`
  dentro de K0.  K0 deixa de ser mais restritivo do que o necessario, o que
  so AUMENTA a taxa de acerto; a geometria continua coberta por ids + 0x34 +
  0x64/0x68/0x6C + porteiros + modo/flip/amarela + translado.
* Os quatro porteiros (0x143, 0x181, 0x1A1, 0x1BF) viram quatro
  `move.b ... ,GH_V86_KBUF+32..35` (byte store direto, sem shift nem or).  A
  palavra comparada muda de ordem, mas continua biunivoca com os quatro flags,
  e e o mesmo valor nos dois lados (bloco gravado e KBUF) -- o que vale para a
  chave e a consistencia, nao a codificacao.
* O empurrao (byte 0x0D, bits 24..31 de K5) sai de `move.b`+3 `lsl.l` (~88) para
  `move.l 0x0a(%a5),%d1` + `ror.l #8` + `andi.l #0xff000000` (~56), com o mesmo
  valor final.

Economia prevista: ~415 ciclos por lutador por quadro (~830 no quadro).

Todos os knobs valem 0 por default => build identica ao chip entregue.  Gate
medido: `MEMO=0 HIT=0 RAW=0` -> `063E2518`.
"""
import pathlib
import sys

P = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc')
src = P.read_text()
if 'GH_V92_MEMO' in src:
    print('patch V92 ja aplicado (idempotente)')
    sys.exit(0)

# --- knobs ---
anc_knobs = """        .ifndef GH_V88_KEY
        .equ    GH_V88_KEY,     0
        .endif"""
if anc_knobs not in src:
    sys.exit('ANCORA dos knobs nao encontrada')
add_knobs = anc_knobs + """
        .ifndef GH_V92_MEMO
        .equ    GH_V92_MEMO,    0           /* V92: memo {ptr -> ids} na chave     */
        .endif
        .ifndef GH_V92_HIT
        .equ    GH_V92_HIT,     0           /* V92: sonda, faz a chave e NAO refaz */
        .endif
        .ifndef GH_V92_RAW
        .equ    GH_V92_RAW,     0           /* V92: chave sem correntes de shift   */
        .endif
        .equ    GH_V92_MEMO_BASE, 0x00ff7960  /* 8 entradas x 16 B (vao livre)     */
        .equ    GH_V92_MARK,  0x0000A923    /* sentinela de entrada valida        */"""
src = src.replace(anc_knobs, add_knobs, 1)

# --- A: empacotamento dos ids (K0) ---
old_a = """        move.b  8(%a5),%d0
        move.b  9(%a5),%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0a(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0c(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        bra.w   .v86_k_k0"""
if old_a not in src:
    sys.exit('ANCORA A (ids) nao encontrada')
new_a = """        .if     GH_V92_MEMO
/* V92 - a ROM e so um espelho do ponteiro do frame: ponteiro igual => ids
   iguais.  Acerto do memo custa 2 cmp.l e devolve K0 e o empurrao prontos.
   MORTO POR MEDIDA (docs/V92_CAIXAS_ZERO.md 5.2): o ponteiro muda todo quadro
   durante o pulo, entao o memo erra e nao sobra nada. */
        move.l  %a5,%d1
        lsr.l   #1,%d1
        andi.l  #0x00000007,%d1
        lsl.l   #4,%d1
        lea     GH_V92_MEMO_BASE,%a4
        adda.l  %d1,%a4
        cmp.l   (%a4),%a5
        bne.s   .v92_m_miss
        cmp.l   #GH_V92_MARK,12(%a4)
        bne.s   .v92_m_miss
        move.l  4(%a4),%d0
        move.l  8(%a4),%d3                /* empurrao ja nos bits 24..31   */
        moveq   #1,%d6                    /* acerto: nao ler o 0x0D        */
        bra.w   .v86_k_k0
.v92_m_miss:
        moveq   #0,%d6
        moveq   #0,%d3
        .endif
        .if     GH_V92_RAW
/* V92 - K0 = 8,9,A,C SEM correntes de shift.  `move.b` em registrador de dados
   escreve so o byte baixo, entao dois acessos dao exatamente o valor que a V86
   montava com cinco leituras, sete shifts e tres ors. */
        move.l  8(%a5),%d0
        move.b  0x0c(%a5),%d0
        .else
        move.b  8(%a5),%d0
        move.b  9(%a5),%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0a(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0c(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        .endif
        .if     GH_V92_MEMO
        move.l  %a5,(%a4)
        move.l  %d0,4(%a4)
        move.l  #GH_V92_MARK,12(%a4)
        .endif
        bra.w   .v86_k_k0"""
src = src.replace(old_a, new_a, 1)

# --- B: leitura do empurrao (0x0D) ---
old_b = """        bne.w   .v86_k_ruimk                  /* pose fora: nao derefere, marca K5   */
        move.b  0x000d(%a5),%d1              /* id do empurrao                      */
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        bra.w   .v86_k_k5"""
if old_b not in src:
    sys.exit('ANCORA B (empurrao) nao encontrada')
# ATENCAO: `.v92_p_hit` cai DENTRO de `.v86_k_ruimk:` se nao houver o `bra.w`
# final -- e `.v86_k_ruimk` faz `ori.l #0x00ff0000,%d0`, que contamina a chave.
# A primeira versao deste patch omitiu o bra e mediu 41/41/45/45 (rec 241,
# til 61696 = chave nunca casava).  Esta corrigido.
new_b = """        bne.w   .v86_k_ruimk                  /* pose fora: nao derefere, marca K5   */
        .if     GH_V92_MEMO
        tst.l   %d6
        bne.s   .v92_p_hit                    /* V92: empurrao ja memoizado          */
        .endif
        .if     GH_V92_RAW
/* V92 - long em 0x0A (alinhado): 0A 0B 0C 0D.  ror.l #8 poe 0D nos bits 24..31
   e a mascara limpa o resto.  Mesmo valor de `move.b 0x0d` + tres `lsl.l #8`. */
        move.l  0x000a(%a5),%d1
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        .else
        move.b  0x000d(%a5),%d1              /* id do empurrao                      */
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        .endif
        or.l    %d1,%d0
        .if     GH_V92_MEMO
        move.l  %d1,8(%a4)
        .endif
        bra.w   .v86_k_k5
        .if     GH_V92_MEMO
.v92_p_hit:
        or.l    %d3,%d0
        bra.w   .v86_k_k5
        .endif"""
src = src.replace(old_b, new_b, 1)

# --- C: sonda de atribuicao (chave feita, rebuild pulado) ---
old_c = """.v86_t_miss:
        addq.l  #1,GH_V86_STAT+8
        moveq   #0,%d0"""
if old_c not in src:
    sys.exit('ANCORA C (.v86_t_miss) nao encontrada')
new_c = """.v86_t_miss:
        addq.l  #1,GH_V86_STAT+8
        .if     GH_V92_HIT
/* V92 - sonda: a chave foi montada e comparada de verdade (o contador de miss
   acima tambem), mas em vez de refazer as cinco passadas nos vamos pelo caminho
   do acerto com delta zero.  Isola o preco dos REBUILDS do preco da CHAVE. */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        moveq   #0,%d0"""
src = src.replace(old_c, new_c, 1)

# --- D: porteiros (K6) por byte store, sem shift ---
import re as _re
_pat_d = _re.compile(r"        move\.b  0x0143\(%a6\),%d0\n(?:.*\n)*?        move\.l  %d0,GH_V86_KBUF\+32[^\n]*")
if not _pat_d.search(src):
    sys.exit('ANCORA D (porteiros) nao encontrada')
new_d = """        .if     GH_V92_RAW
/* V92 - os quatro porteiros vao direto para os quatro bytes do long +32: mesma
   informacao, mesma consistencia bloco/KBUF, nenhuma corrente de shift.  A
   ordem dos bytes dentro do long inverte (o 0x143 vira o byte mais alto), o
   que nao importa: a chave so precisa bater com ela mesma. */
        move.b  0x0143(%a6),GH_V86_KBUF+32
        move.b  0x0181(%a6),GH_V86_KBUF+33
        move.b  0x01a1(%a6),GH_V86_KBUF+34
        move.b  0x01bf(%a6),GH_V86_KBUF+35
        .else
"""
_m = _pat_d.search(src)
new_d += _m.group(0).replace('        move.b  0x0143(%a6),%d0\n', '        move.b  0x0143(%a6),%d0\n') + """
        .endif"""
src = src[:_m.start()] + new_d + src[_m.end():]


P.write_text(src)
print('patch V92 aplicado (MEMO/HIT/RAW)')
