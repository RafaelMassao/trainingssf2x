# VALIDAÇÃO — como nenhuma ROM é entregue sem provar em cenário real

Regra do projeto (definida pelo Massao depois de entregas ruins): **"faça funcionar, não me
entregue nada sem funcionar e validar"**, e validar significa **cenário real** — P2 atacando,
golpes acertando, rounds, transições de menu. Testar com o dummy imobilizado **não conta**.

---

## 1. Como se roda um cinto

Os cintos são scripts Lua injetados no MAME 0.264. O chip montado (ordem de CPU) é mapeado em
`0x380000`, então **não é preciso remontar a ROM inteira** para testar uma variante:

```bash
cd <arvore-qa>                       # ex.: qa_v20_tree (roms/ + dependencia_HLE_SEM_SOM_NAO_GRAVAR/)
export V37_CHIP=/abs/caminho/chip.bin
export V38_TAG=meu_tag
export V38_CAM=/abs/caminho/qa/v37/meu_tag
timeout 400 /usr/games/mame ssf2xjr1d \
  -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
  -cfg_directory cfgmeu_tag -nvram_directory nvrammeu_tag \
  -autoboot_script ../test/mame/mame_v40_engine3.lua -autoboot_delay 0 \
  -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 120 \
  </dev/null > ../docs/qa/meu_tag-mame.log 2>&1
```

Armadilhas reais já pagas:

- `-nvram_directory X Y` com espaço no argumento → rc=6 e log vazio. Passe um caminho só.
- 60–110 s emulados ≈ 20–40 s de parede. Para a **luta abrir** é preciso
  `-seconds_to_run >= 90` (a luta começa no frame ~3457); para o stress completo
  (`n >= 4000` depois da luta) use **>= 150**.
- Escrever flag do jogo em Lua: use **`prog:write_u8(addr, v)`**. `write_direct_u16(addr, 0x0001)`
  escreve o byte ALTO em `addr` — foi assim que um poke em `0xff7f06` zerou `HUD_ON` e abriu o
  menu "misteriosamente".
- Ler `0xff8100..` retorna `ffff` (não confiável). Valide por snapshot de imagem.
- Nomes de campo do MAME 0.264 para o set: IN0 = `P1 Button 1..3`, `P1 Up/Down/Left/Right`,
  `P2 Button 1..3`, `P2 Up/Down/Left/Right`; IN1 = `P1 Button 4..6`, `P2 Button 4..5`;
  IN2 = `1 Player Start`, `2 Players Start`, `Coin 1`, `Coin 2`, `Service 1`, `P2 Button 6`.
  **`'P1 Strong Punch'` NÃO EXISTE.** Strong Punch = `P1 Button 3`, HK = `P1 Button 6`.
  Durante meses o cinto de stress usou o nome inexistente: **o boneco nunca socava** e o teste
  de "stress com golpe" era falso. Corrigido (ver `docs/V40_NOTAS.md`, PARTE 25).

## 2. Os cintos

| Arquivo | O que mede |
|---|---|
| `mame_v40_engine3.lua` | **MED** — mediana do pulo do P1 por fase. Envs `V38_FASES=00,10,01,11`, `V38_NF=600`, `V38_CHAR=10`. A métrica que funciona: pulo sano = 36–40; cada quadro de lógica estourado vira +1 no pulo |
| `mame_v40_flick.lua` | **FLICK** — 140 snapshots `sNNN.png` do painel |
| `v43_flick.py` | Lê os snapshots e conta pixels instáveis (mediana por pixel na faixa y66..94, x0..272). Quadro ruim se > 50 px |
| `mame_v40_dark.lua` | **PALCO** — brilho da faixa do fundo `y110..215, x200..380`; afundar = escurecimento |
| `mame_v40_stress.lua` | **STRESS** — 4000+ quadros: alterna HUD/HITBOX a cada 30 quadros (é exatamente o caminho do menu), segura Start 90 quadros para abrir o menu de verdade, aperta Strong Punch, força TIME OVER. Conta `maxstuck`, `fora` (caiu do estado de luta = reset) e `timeovers`. Veredito `VIVO` ou `TRAVOU` |
| `mame_v40_repro.lua` | **REPRO** — transições HUD/menu; conta resets |
| `mame_v40_boxes.lua` | **CAIXAS** — `PLOW` de registros desenhados + fotos das canetas |
| `mame_v43_persist.lua` | **PERSISTÊNCIA** — lê a fila no FIM do quadro nos dois bancos. Foi ele que provou que a fila é limpa todo quadro (matou a V43) |
| `mame_v43_probe.lua` | Sonda A/B com snapshots `p00..p08` + leitura de sentinela/`PREV`/paleta |
| `mame_v40_cost.lua` | Custo no host por fase (proxy fraco — subestima; usar MED) |
| `mame_v40_bank.lua` / `mame_v40_mir.lua` | Qual banco o jogo usa e efeito do espelho |
| `pens_v40.py` | Conta pixels das canetas (verde/azul/branco) por snapshot, para checar precisão da caixa |

## 3. Gate de aceite (o que uma ROM precisa marcar para virar entrega)

1. **FLICK 0/140** no painel e no menu.
2. **MED** não pior que a entrega atual (V42 = 41/44/46/53); meta ≤ 40/43/45/50.
3. **STRESS 4000 quadros com golpe real** → `VIVO`, `maxstuck < 30`, `fora = 0`.
4. **REPRO** de transições HUD/menu → `resets = 0`.
5. **CAIXAS** desenhando (`PLOW > 0`) e **palco** sem afundar (≥ ~118).
6. **Comparação visual** do painel contra a referência (`pb_v42`) nos **mesmos frames**.
7. Hook ainda `0x382794`, âncoras intactas, ROM3 `CBD630E9` / ROM4 `F7CD4133` inalteradas.
8. CRC32 + md5 da ROM10 registrados (e iguais aos esperados se for reversão).

## 4. Resultados por versão (a tabela que decide)

| Versão | CRC32 ROM10 | FLICK | MED 00/10/01/11 | Notas |
|---|---|---|---|---|
| V39 (base boa) | `A3D0B23B` | 0/140 | 40 / 44 / 49 / 60 | referência de comportamento |
| ROM da outra IA | `09379FCD` | 0/140 | — | = V39 + rotina de limpeza curta (131 bytes) |
| V40q (MIR=0) | `6AE46031` | **13/140** | — | rejeitada: painel pisca |
| V41 | `5D0ABC8B` | 0/140 | 40 / 44 / 47 / 59 | limpeza curta + trava de 224 registros |
| **V42 (entrega)** | **`51D96FAA`** | **0/140** | **41 / 44 / 46 / 53** | regra dos dois bancos; stress 4000 VIVO com soco |
| V43 (rejeitada) | `5C10D0AB` | 0/140 | 40 / 43 / 46 / 51 | mais rápida, **mas o painel some**: fila não persiste |
| V40p (endurecida) | `BADBE6D3` | — | — | palco afundou a 79,7 (causa: tabela em RAM do jogo) |

Escurecimento (PALCO mínimo em 2400 quadros): V42 = **121,6** | V43 = 140,9 (ok, mas painel
errado) | V40p = **79,7** (reprovada).

## 5. Como se provou que a V43 estava errada (método, não opinião)

1. A sonda mostrou o mecanismo funcionando (`limp=1`, `PREV=113`, paleta capturada, reinvaliação
   no HUD off→on) → o bug não era de lógica de sentinela.
2. A foto mostrou o sintoma (moldura/etiquetas sumidas) → comparação V42×V43 no mesmo frame.
3. O cinto de persistência leu a fila **no fim do quadro**: na V42, banco A = `00000000` e
   banco B = `e0580058/f2700109`; na V43, **os dois zerados**. Conclusão: o motor limpa a área da
   fila a cada quadro, logo "parar de regravar" = "apagar o painel".
4. Reversão validada **byte a byte** (CRC + md5 + contagem de bytes diferentes = 0), não por
   inspeção visual do fonte.

## Sonda de imagem - correcao (V63)
`tools/v53_shot.sh` consome a fila de comandos do runner (`reversal_impl/mame_v51_play.lua`).
Os nomes de botao validos sao os do `MAP`: `fraca media forte jk mk hk` (P1), `p2fraca ...
p2hk` (P2), `frente tras cima baixo`, `coin start start2`, `soltar`, `#<n>` para esperar.
**Nao existe `soco`** -- e esse erro fez duas fotos saírem identicas (HUD e HUD+caixas), porque
a fila era lida sem apertar nada: nenhum golpe, portanto nenhuma hitbox ativa na cena.
Adicionados apelidos (`soco`, `chute`, `socoforte`, `p2soco`, ...) e um aviso em arquivo quando
um nome de comando nao existe, para a sonda nunca mais passar mudinha.
Prova da sonda consertada, caixas com dois jogadores golpeando, HUD desligado (fase 0100):
![caixas com golpes](prints/v63_caixas_golpe.png)
Hurtbox azul, colide verde, grab de chao branco, 1-2 px, contorno da borda real para dentro.
Foto de consenso (chip BD286FD4, HUD e caixas LIGADOS, apelido `soco` ativo): painel com
G.STRAIGHT / G.UPPER / HEADBUTT e as cargas 2/2/2/0/2 legiveis sobre o xadrez continuo, e as
caixas dos dois Boneco com hurtbox azul, colide verde e grab de chao branco. As duas sondas
(imagem e ablasao) estao funcionando no mesmo cenario.

Anotacao de backlog, vista nesta foto e na anterior, presente tambem fora do contexto de
mediido: ha um mancha escura no ombro/brazo do P1 (Boxer azul), acima da caixa verde. Nao e
da sonda: aparece com HUD ligado e desligado. Registrar para investigar depois, sem misturar
com a caada de delay.
