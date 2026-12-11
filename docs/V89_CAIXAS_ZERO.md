# V89 — Caixas: por que o piso continua 42 e o que a versão entrega

Chip entregue: `delivery/v89_rom10_hud_ok/ssf2xjdi_training.10`, CRC32
**04208527**, reproduzido pelo fonte com `bash tools/v88_build.sh <saida>`
(modo default `v89`, sem knob exótico). Controle: V86 `255D11D3`.

## 1. O que a V89 ganhou

| fase | 0000 | 1000 (só HUD) | 0100 (só caixas) | 1100 (HUD+caixas) |
|---|---|---|---|---|
| controle V86 | 41 | 44 | 42 | 45 |
| **V89 `04208527`** | 41 | **41** | 42 | **43** |
| V88 `505B413A` (painel quebrado) | 41 | 41 | 42 | 42 |

Dois rodadas na mesma janela, números idênticos chip a chip. O ganho vem do
painel por cópia do V87 (bloco fixo de 92 registros, chave de 8 `cmp.l`, sem
cauda: `PREV=34 → 0`), depois de corrigidas as três causas que corrompiam o
painel (docs/V89_HUD_REGRESSAO.md §6). As caixas por si não mudaram: fase 0100
com `rec=233`, `til=59648`, `PLOW=80` iguais ao controle.

## 2. Por que 42 ainda é o piso das caixas

* As sondas de ablação (`GH_V88_DIAG/SPIN/KEY`, já documentadas na V88) mostram
  42 em todas as ablações parciais e **41 quando a chave inteira é pulada** —
  ou seja, o último quadro está distribuído na própria construção da chave do
  cache de pose (ROM dos ids + 4 bytes porteiros + conferência do translado),
  não em um único `add.l` ou escrita.
* `GH_V88_KEY=1` hoje no fonte é a variante v2 "ponteiro primeiro" (build
  `87BD58C6`), que **não liga o cache em runtime**: MED 41/41/46/47 e
  `GH_V86_STAT` zerado. Ela não é caminho de entrega.
* A chave v1 (que mediu 42/42 com HUD por cópia) foi apagada do fonte pelo
  patcher destrutivo `tools/v88_routine.py` e nunca foi commitada. Recuperei o
  **código de máquina** dela a partir do binário entregue:
  `docs/evidence/V89/chave_v1_desassemblada.txt` (`.v88_ck` em 0x3857B8,
  `.v88_fill` em 0x3858C4, `.v88_bake` em 0x3859E8, `rts` em 0x385ACA), com o
  mapeamento conferido (arquivo = endereço − 0x380000, pares de bytes
  trocados). Reescrever isso em assembly legível e ainda provar que não é
  "ganho por deixar de desenhar" não coube no resto da sessão.
* Nota da V84 que continua valendo: cortar tarefas nativas do jogo libera zero
  quadros — não é por aí.

## 3. Estado dos gates (lidos, não inferidos)

* `tools/v89_hud_check.sh <chip>`: **VEREDITO: OK** (0 letras ASCII soltas, 8
  dígrafos assados ⊇ golden com 7). A V88 dá **REPROVADO** (36 letras soltas,
  3 dígrafos).
* `tools/v83_flick_real.sh <chip>`: **VEREDITO: APROVADO** — 20 fotos, brilho
  134.9→134.4 (QUEDA −0.5), `diff_painel` mediana 3.35 / máx 5.53, 0/19 fotos
  com delta > 12, ALTERR = 0.
* Bateria `all <chip> roms_v55gfx 89b`: `st89b VIVO` (n=4000, maxstuck=0,
  fora=0), `rp89b VIVO` (stuck=0, resets=0), `gh89b GHOST VIVO` (st_final=1,
  banner_visto=1, len=55), `mf89b` (shots=60, estado=000a), `dk89b`
  (n=2400, estado=000a).
* Foto real conferida glifo a glifo: `delivery/v89_rom10_hud_ok/FOTO_V89_PAINEL.png`
  e o zoom `FOTO_V89_PAINEL_ZOOM.png` contra `FOTO_CONTROLE_V86_PAINEL.png`.

## 4. Multi-personagem (TAREFA C) — o que foi provado e o que falta

Fotos em `delivery/v89_rom10_hud_ok/PAINEL_*.png`, chip `4BA7C471`
(`GH_V87_CHAR=1`, o mesmo código, portão aberto):

* Boxer (id 10): painel completo, glifos idênticos ao golden ✓.
* id 4 e id 6 (Guile/Zangief nos slots testados): rótulos genéricos
  (`GOLPE/FORCA/FLAG/SUPER/DIZZY/STUN`) saem **escalonados** — `SUPE` linha 0,
  `R` linha 1, `DIZ`/`ZY` trocando de linha — e os despejos da fila não mostram
  esses glifos nas linhas do painel, logo quem desenha aquilo não é o bloco do
  V87: é caminho nativo residual. Precisamos descobrir o emissor antes de
  mexer em `gh_v87_off`/`gh_v87_lut`.
* id 0 (Ryu): `tst.b 0x00ff87df` lê 0 como "slot vazio" ⇒ nenhum painel; o
  portão precisa de um discriminador melhor (ex.: estado de luta 000a).

Por isso a V89 entrega com `GH_V87_CHAR=0`: o não-Boxer fica sem painel, como
já ficava no controle V86 — sem introduzir lixo novo. O harness `tools/jogo.sh`
agora aceita `V51_CHAR` (escreve 0xff87df/0xff8bdf pelo runner), o que serviu
para a varredura; a navegação real pela tela de seleção continua pendente.
