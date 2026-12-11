# V92 — memo `{ponteiro do frame → ids}` na chave das caixas

Chip candidato: ROM10 CRC **`8190E45E`**. Controle: **`063E2518`** (V91 entregue).
Estado em 2026-12-10: **rota do memo morta por medida** (§5.2) e o quadro
atribuído ao corpo da chave (§5.4). ROM recomendada continua `063E2518`.

## 1. O que falta e por que é essa leitura

Oráculo V54 (Boxer, mesma janela, 3 rodadas na V91): `0000=41 1000=41 0100=42
1100=42`. HUD já custa zero; **resta 1 quadro nas caixas** (fase `0100` = 42,
meta 41 = o custo do nada ligado).

As ablações da V88 (`docs/V88_CAIXAS_ZERO.md`, knob `GH_V88_DIAG`) delimitaram o
quadro: pular a chave inteira = 41; não ler a ROM + não conferir porteiros + não
conferir translado = 41; cada uma dessas peças sozinha = 42. O spin de +5400
ciclos custa +1 MED e +1800 não custa nada, então o quadro está mesmo nas
**leituras de ROM da chave**, não no volume de ciclos.

## 2. Ideia

A ROM é um espelho do ponteiro: `.v86_key` derefere `8(%a5)`, `9(%a5)`,
`0A(%a5)`, `0C(%a5)` (os 4 ids que viram K0) e `0D(%a5)` (o empurrão, empacotado
nos bits 24..31 de K5) a partir de `%a5 = 0x1a(%a6)`, que é endereço de script de
animação em ROM. **Ponteiro igual ⇒ ids iguais**, sempre. Então:

```
memo = RAM 0xFF7B00 + ( (ptr >> 1) & 31 ) * 16
  +00  long  ponteiro do frame da última gravação
  +04  long  K0 empacotado (4 ids da ROM)
  +08  long  empurrão já deslocado para os bits 24..31
  +12  long  sentinela 0x0000A923 (entrada válida)
```

Acerto = 2 `cmp.l` + o `bra` e devolve K0 e empurrão prontos; faltam 5 leituras de
ROM e ~9 `lsl`/`or`. Erro = exatamente o código da V91 mais 3 escritas.
Custo de montagem do índice: `lsr #1`, `andi.l #31`, `lsl #4`, `adda.l`.

Janela de RAM: 32 entradas × 16 B = `0xFF7B00..0xFF7BFF`. Com NREC=104 (o caminho
da entrega) os blocos de pose terminam em `0xFF77DF`, `GH_V87_R3` mora em
`0xFF7800..0xFF78DF` e `GH_V86_KBUF` em `0xFF7D28` ⇒ **sem colisão** ✓.

## 3. Registradores e contrato

`.v86_key` só pode usar o scratch declarado (`docs` do próprio módulo): `%d0..%d2`,
`%d5`, `%d6`, `%a0`, `%a4`, `%a5`, além dos vivos `%a1 %a3 %a6 %a2 %d4`. O memo usa:

* `%d6` — marcador de acerto (0 = ler a ROM, 1 = usar o memo). `%d3` — valor do
  empurrão memoizado. Ambos são reatribuídos por `.v86_try` logo depois do
  `jsr .v86_key` (linhas com `moveq #0,%d6` e `move.l GH_V86_KBUF+4,%d3`), então
  não vazam para o desenho.
* `%a4` — endereço da entrada do memo. **Não pode ser `%a0`**: o cálculo da trava
  da amarela (`GH_V38_YSAV`) faz `movea.l #GH_V38_YSAV,%a0` no meio da rotina e
  destruiria o endereço. `%a4` é livre dentro de `.v86_key` (só é reatribuído em
  `.v86_try`, depois do `jsr`).
* O caminho de saída de rota (`bcc .v86_k_ruim`) salta direto para `.v86_k_ruim:`,
  que cai em `.v86_k_k0:` — ou seja, **não passa pelo memo** ⇒ entrada nenhuma é
  gravada com K0 inválido.

Patch aplicado por `tools/v92_patch.py` (três âncoras, todas dentro de
`.if GH_V92_MEMO`), com `GH_V92_MEMO` default 0.

## 4. Gates

* **Inércia**: `bash tools/v92_build.sh 0 <saida>` ⇒ CRC **`063E2518`** ✓ APROVADO
  (o fonte patcheado com o knob em 0 gera a entrega bit a bit; ver
  `docs/V91_CAIXAS_ZERO.md` §13 para o comando-canônico da V91 — NREC=104, LN=9).
* Candidato: `bash tools/v92_build.sh 1 /tmp/chip_v92_m1.bin` ⇒ **`8190E45E`**, RC=0.
* Medição emparelhada (controle e candidato na mesma janela, 2 rodadas, Boxer
  id 10, fases 0000/1000/0100/1100) por `tools/v92_paired.sh`: resultado em §5.
* Se cair para 41: bateria sufixo 93, `v89_hud_check.sh`, `v83_flick_real.sh`
  (exige APROVADO) e rodada real com P2 atacando com a foto lida glifo a glifo.

## 5. Medição

### 5.1 A build com o bug de queda-em-baixo (primeira tentativa)

`8190E45E` — `.v92_p_hit` caía dentro de `.v86_k_ruimk:`, que faz
`ori.l #0x00ff0000,%d0`: a chave ficava contaminada, nunca casava e o módulo
refazia tudo todo quadro. Medido emparelhado (2 rodadas, Boxer id 10):

| chip | 0000 | 1000 | 0100 | 1100 | rec(0100) | til(0100) | PLOW |
|---|---|---|---|---|---|---|---|
| controle `063E2518` R1 | 41 | 41 | 42 | 42 | 233 | 59648 | 80 |
| controle `063E2518` R2 | 41 | 41 | 42 | 42 | 233 | 59648 | 80 |
| `8190E45E` R1 | 41 | 41 | **45** | **45** | 241 | 61696 | 88 |
| `8190E45E` R2 | 41 | 41 | **45** | **45** | 241 | 61696 | 88 |

O sintoma (`rec` e `til` maiores, `PLOW` 88) é exatamente "cache não casa" — e
serviu de prova de que o memo **é consultado** (o caminho de acerto estava
sendo tomado). Corrigido com `bra.w .v86_k_k5` no fim de `.v92_p_hit`.

### 5.2 O memo corrigido (`C8ED9FF6`): igual ao controle, sem ganho

`tools/v92_paired.sh`, mesma janela, duas rodadas:

| chip | 0000 | 1000 | 0100 | 1100 | rec(0100) | til(0100) | PLOW |
|---|---|---|---|---|---|---|---|
| controle `063E2518` R1 | 41 | 41 | 42 | 42 | 233 | 59648 | 80 |
| memo `C8ED9FF6` R1 | 41 | 41 | **42** | 42 | 233 | 59648 | 80 |
| controle `063E2518` R2 | 40 | 41 | 42 | 42 | 241 | 61696 | 80 |
| memo `C8ED9FF6` R2 | 41 | 41 | **42** | 42 | 233 | 59648 | 80 |

`rec`, `til` e `PLOW` idênticos aos do controle: o comportamento do cache não
mudou um grau. **A rota do memo por ponteiro está morta por medida**, pelo
mesmo motivo registrado em `docs/V91_CAIXAS_ZERO.md` §1.1 para `GH_V88_KEY=1`:
durante o pulo — que é o que a sonda do MED cronometra — o ponteiro do roteiro
de animação muda quase todo quadro, então um memo chaveado no ponteiro erra
quase sempre e só paga o custo do índice.

### 5.3 A tabela da V91 §1 sobre a V86 não se reproduz

A linha `V86 255D11D3 = 41/41/41/41` do doc da V91 estava errada. Remedido hoje
na mesma janela do controle V91 (duas rodadas, resultado igual nas duas):

| chip | 0000 | 1000 | 0100 | 1100 | rec(0100) | til(0100) | PLOW |
|---|---|---|---|---|---|---|---|
| V86 `255D11D3` | 41 | **44** | **42** | **45** | 233 | 59648 | 80 |
| V91 `063E2518` (mesma janela) | 40 | 41 | 42 | 42 | 241 | 61696 | 80 |

Ou seja: **o +1 da fase 0100 já estava na V86**, com o módulo das caixas
praticamente idêntico (o diff `4c905c4..HEAD` do `v37_boxes.inc` só adiciona
knobs inertes: `GH_V88_KEY`, `GH_V88_DIAG`, `GH_V88_SPIN` e o layout do
cabeçalho sob `GH_V88_KEY=1`). Isso sepulta a hipótese de que o quadro teria
entrado com a reescrita do painel, e reforça a leitura operacional: **caixa
desenhada custa um quadro em qualquer chip que termos**, e o ganho da V91 foi
mexer no `1100` (43 → 42), não no `0100`.

### 5.4 Sonda de atribuição `GH_V92_HIT`

(Em andamento — chip `3E1EE95F`. A chave é montada e comparada de verdade, mas o
resultado é ignorado e o caminho é o do acerto com delta zero: elimina os
*rebuilds* mantendo o trabalho da chave. `41` ⇒ o quadro está nos rebuilds;
`42` ⇒ está na própria chave.)

## 6. Para onde vai o quadro (atribuição fechada em 2026-12-10)

Duas sondas, mesmo oráculo, mesma janela:

* `GH_V88_DIAG=2` — **não monta** a chave e não compara: `0100 = 41`.
* `GH_V92_HIT=1` — monta a chave, roda os sete `cmp.l`, conta o miss, mas ignora
  o veredicto e vai pelo caminho do acerto: **`0100 = 42`** (duas rodadas).

A diferença entre as duas é exatamente o corpo de `.v86_key` + o laço de
comparação. Como `GH_V92_MEMO` (que tira as cinco leituras de ROM do caminho,
`C8ED9FF6`) também ficou em 42, o quadro **não está nas leituras de ROM**: está
no volume de instruções da própria chave — **105 instruções montadas**, chamadas
duas vezes por quadro (um `jsr .v86_um` por lutador), onde as correntes de
`lsl.l #8` (empacotar 5 bytes em 2 longs) e os `move.l` reg→mem dos campos
`0x34/0x64/0x68/0x6c` + dos quatro porteiros são a maior parte. Com o orçamento
calibrado pela V88 (+1800 ciclos = nada, +5400 = +1 MED), isso vale ~2,7 mil
ciclos/quadro — o quadro inteiro que sobra.

Consequência prática, registrada para a próxima rodada: não existe atalho de
*cache* para 41 (o memo por ponteiro morre porque o ponteiro muda todo quadro, e
os rebuilds já são grátis: 57 num janela de ~4.800 quadros-lutador). As rotas que
sobram são estruturais:

1. **Encurtar a chave trocando empacotamento por máscara** — ler `8(%a5)` e
   `0xc(%a5)` como longs, `andi.l #0xffffff00` / `andi.l #0xffff0000`, e
   comparar dois longs no lugar de `K0`+empurrão+9 shifts. Chave fica mais
   restritiva ⇒ nunca reusa bloco errado (só rebuild a mais), então é segura por
   construção. Knob `GH_V92_RAW`.
2. **Capturar os objetos de caixa que o próprio jogo monta** (hook na rotina que
   lê os ids do roteiro) em vez de rederivar — aí o caminho quente vira um flag.
3. Aceitar 42: é ~2,7 mil ciclos de folga perdida num quadro de ~66 mil, e o
   usuário não percebe slowdown (o sintoma original era 43-46).

## 7. Retratação e fechamento (2026-12-11, ver `docs/V93_FILA_E_CURVA.md`)

O §5.4 e o §6 atribuíam o quadro a peças da chave com base em ablações medidas
pelo cinto antigo.  **Essas medições eram artefato**: `tools/v54_med.sh`
reaproveitava `cfg$tag`/`nvram$tag`, e o estado herdado da placa move a fase
`0000` em 1 MED.  Com o harness corrigido (`rm -rf` por execução, duas rodadas,
tag isolada):

* `GH_V92_RAW` (`13A1933C`, chave sem as correntes de shift) = **41/41/42/42** —
  sem ganho, como o memo;
* `DIAG=2` (`B9658F65`) = **42**, `DIAG=56` (`21DAE5FE`) = **42** — os "41" não
  existiam;
* `GH_V93_FORCE` (`75922F16`) = 42, `GH_V93_OFF` (`4B78AC75`, registros fora da
  tela) = 42;
* régua de contagem: 10/20/40/80 registros dão todos **42** quando a tag é
  isolada por fase (`tools/v93_med.sh` reescrito). A "curva com joelho em ~10
  registros" foi a última medição herdada a cair - ver `docs/V93_FILA_E_CURVA.md`
  §2. Não existe orçamento de contagem, e a rota do sprite blocado morre junto:
  as EPROMs gráficas não têm espaço (varrido 2026-12-11: das 131072 células do
  espaço endereçado pelo `code`, 130823 estão usadas, as 249 livres não formam
  NENHUM grupo de 16 alinhado, e o bloco CPS-2 consome grupo por linha).

Conclusão substituta: o quadro vem do **trabalho por quadro** do caminho quente,
e o primeiro corte que funcionou foi não refazer trabalho redundante - ver a
sonda `GH_V94_ZD` (translado zero => nenhuma escrita), 0100 = 41 em 3/3 rodadas.
