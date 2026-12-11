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
