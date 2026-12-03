# V18g — FORÇA sem FRACO no AGARRÃO em modo FIXO (causa raiz)

Data: 24/11/2026 ~04:35 UTC. Build em teste: **ROM10 `193B2AB7` / ROM3 `AA1CE86D` / ROM4 `F138CE22`**
(payload deslocou porque voltaram a existir duas instruções que estavam perdidas;
CRCs antigos do V18f: 3D7130D1 / A8287C00 / A0CA8BCE).

## Relato do usuário (24/11 01:23)
> menu dummy / reversal fixo / golpe agarrao ainda aparece fraco na lista, deve
> aparecer somente medio e forte

## Diagnóstico medido (não foi inferência)
1. Sonda nova `reversal_impl/mame_v18g_forca.lua` (+ `run_v18g_forca.sh`): abre o menu
   com P1 START, entra na aba DUMMY com B3 (a sonda gira as abas até `MENU_TAB==1`),
   lê o catálogo na RAM do payload (`REV2_TBLBASE=0xFF7AD0`, 12 bytes por candidata,
   `tipo` em `+11`, `máscara` em `+2`) para descobrir sozinho qual índice é o agarrão,
   seleciona esse índice em `REV2_GOLPE`, põe `REV2_FORCA=0` (FRACO — pior caso),
   cursor `MENU_SEL=5` (linha FORÇA) e aperta direita/esquerda com o manche real.
2. Antes da correção (build 3D7130D1): `AGARRAO_dir = 2,4,0,2,4,0` ⇒ **FAIL**, FRACO
   listado. Controle com golpe comum: `2,4,0,2` (esse é o comportamento certo).
3. Desmontagem do `payload.o` em `rev_cycle_forca_v11+0x30` mostrava:
   `movem.l %d1-%d3/%a0-%a1,-(%sp)` → `cmpi.b #1,11(%a1)` → `bne .rev_cycle_forca_3v`,
   ou seja, **`bsr.w rev_entry_v11` e `beq.w .rev_cycle_forca_3v` não existiam**.
   Sem a chamada, `%a1` era o ponteiro que o chamador deixou, então o teste de
   "é agarrão?" praticamente nunca dava 1 e a linha FORÇA ia pelo caminho de três
   valores (FRACO/MÉDIO/FORTE).
4. Motivo: o comentário em `tools/rev_engine_v11.inc` foi escrito assim

   ```
   movem.l %d1-%d3/%a0-%a1,-(%sp)      /* V17E: no AGARRAO a linha FORCA so
   bsr.w   rev_entry_v11               /* tem MEDIO e FORTE (pedido do usuario
   beq.w   .rev_cycle_forca_3v            depois do travamento com fraco) */
   ```

   Em GAS, `/*` aberto continua no fim da linha: as linhas seguintes inteiras
   (incluindo as instruções) viraram texto. Foi erro meu de formatação, e a V17e
   tinha "corrigido" o travamento do agarrão só no sorteio, nunca aqui.

## Correção
`tools/rev_engine_v11.inc`: comentário moved para linhas próprias (`/* ... */` fechado
em cada linha) e as três instruções voltaram ao bloco `.rev_cycle_forca_old`.
Desmontagem depois: `bsrw rev_entry_v11` + `bnew .rev_cycle_forca_3v` + `cmpi.b #1,11(%a1)` ✓.

## Resultado medido depois da correção
`V18G VEREDITO PASS agarrao_sem_fraco=true comum_com_3=1 agarrao[2,4,2,4,2,4] comum[2,4,0,2]`
- boneco medido: **Ken** (7 entradas: HADOUKEN, HURRICAN, SHORYUKE, CRAZY KI x3,
  AGARRAO; mascaras `15,15,15,01,01,01,14`, tipo `1` so no agarrão). Print com
  P1 = M.Bison e P2 = Ken;
- agarrão (índice 6, `mask=14 tipo=1`): somente MÉDIO e FORTE, nas duas direções;
- golpe comum (Hadouken, `mask=15`): continua listando FRACO/MÉDIO/FORTE (sem regressão);
- prints em `reversal_impl/qa/v18g/` (`NN-fixo-agarrao-medio.png`, `NN-fixo-agarrao-forte.png`,
  `NN-fixo-comum-fraco.png`).

## Auditoria sistêmica (mesma classe de erro)
`tools/audit_comments.py` percorre os fontes acompanhando o estado de `/* */` e marca
qualquer linha que começa dentro de comentário com um mnemônico 68k. Resultado:
- `*.inc` / `*.s` de `tools/`: **0** (depois da correção);
- `prototypes/ssf2xjr1/training_candidate_avalaunch_v11_reversal_pilot/ssf2x_training_avalaunch_v11_reversal.s`
  (asm gerado): **0**.
O gerador do builder e o `.inc` do ghost usam comentários abertos só em linhas que
começam com `*`, que é o padrão seguro.

## Bateria rerodada no build novo (log `qa/v18f/bateria_final.log`)
| sonda | resultado |
|---|---|
| menu V17M | **10/10 checks OK** |
| forca agarrão FIXO (V18g) | **PASS** `agarrao[2,4,2,4,2,4] comum[2,4,0,2]` |
| ghost rec / loop / cross | PASS, fiel 1,00 / 1,00-0,99 / 1,00, `banner=1`, `err=0`, `idle_ruim=0`, `x2_direita=63/64/64`, `x2_esquerda=0` |
| nobox | PASS `ids=00/04 boxer_em_campo=false banner=1 len=478 err=0` |
| cycle2 | `pass=15 fail=1` — identico à baseline do build antigo (`qa/v18f/cycle2.log`, 3D7130D1); a falha é `SNAP M0`, ficha sintética que não chega a `0x804020` no MAME |
| thrf ok/ff/fa | `trav=1/0/0`, agarrão 93/93/94 pressões, `apply=116` |
| blk2 | `TOQUES=2 BLOQUEIO=2 AGARRAES=2 lag[55,54]` |
| def | A/B `AGARRAES=1 lag_min=37/36`, C `AGARRAES=0 sem_contato=0`, D `AGARRAES=1 lag_min=36` |
| kick | `FIM len=180` |
| batch 6 cenários | kd/grab `fired=9`, frc `NOFIRE` (condição antiga, não regressão), pbtn `armed=0`, guard `epis=0`, thr `apply=233` |

## Detalhe descoberto pelo próprio QA (critério, não ROM)
A primeira versão dos checks item3/item4 da sonda de menu usava a **máscara** do
catálogo como regra da linha FORÇA e acusou 3 candidatas (`mask=01`). Lendo
`tools/rev_catalog_v11.inc` viu-se que a máscara não é a regra do menu: no Ken as
três variantes do CRAZY KEN são três entradas de máscara `0x01`, e o usuário pediu
explicitamente que o FIXO liste FRACO/MÉDIO/FORTE. A regra de menu é por **tipo**:
`tipo 0` (comum/especial/super) = três forças; `tipo 1` (AGARRÃO) = MÉDIO e FORTE.
O check foi reescrito assim (com o nome da candidata no log) e fechou 10/10. A ROM
não mudou nesse passo — mudou só a sonda.

## Entrega
Builder atualizado (`version = V18G_AGARRAO_SEM_FRACO`, novidades e LEIA_ME com a
causa e a medição). Reconstruir apenas com texto manteve `193B2AB7 / AA1CE86D /
F138CE22` (determinístico). Painel novo `EVIDENCIA_V18G_AGARRAO.png`
(`tools/montage_v18g.py`); rodapé do painel do ghost atualizado para os CRCs
vigentes. Chips soltos == entradas de `romset/ssf2xjr1d.zip` == `chips/` do zip
principal, conferido byte a byte.
