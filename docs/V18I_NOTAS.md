# V18i — ghost: rebote de ficha, gravação que apaga a anterior e sessões longas

Data: 25/11/2026. Build vigente: **ROM10 `F2F18566` / ROM3 `6956863B` / ROM4 `9D58118E`**
(payload 16931 B, hook da ROM3 em `0x782A0` = `jmp 0x3827a6`). Entrega reconstruída e com
LEIA_ME/MANIFESTO já na versão `V18I_FICHA_ANTI_REBOTE_E_DESVIADA`.

## Relato do usuário (verbatim, resumido)
- LOOP desligado: grava, toca 1×, para, 1 ficha → toca de novo (ok); **mais uma ficha →
  não executa e não deixa gravar**.
- LOOP ligado: roda várias vezes; entra no menu e sai e continua (ok); **1 ficha: para e
  executa mais**; **não deixa gravar de novo nem chama o replay antigo**.
- Exigência de teste antes de entregar código: **gravar 3, 4, 5 replays diferentes**
  (1: anda+soco; 2: abaixado+pula; 3: pula para trás com chute fraco; …), tocando várias
  vezes entre eles, **no modo loop e no modo loop desligado**.

## Causas (lidas na máquina da ficha, `tools/ghost_v18.inc`)
1. **Rebote de dedo**: um toque duplo humano manda bordas de menos de 12 frames na porta
   `0x804020`. Cada borda dessas abria uma GRAVAÇÃO NOVA, e abrir gravação **zerava
   `GH_LEN` na hora** — o segundo "toque" do próprio gesto apagava o record antes de
   começá-lo (visto no log: `len` caindo para 16, 15, 12).
2. **Janela mal contada**: o toque em PARADO só ARMAVA a janela (60 frames) e as bordas de
   rebate comiam o contador; a janela estourava no meio do segundo toque → "aperto de novo
   e não faz nada".
3. **Buffer de bloco único**: estourou, o record anterior ia junto com a gravação nova.

## Correções implementadas
- **Anti-rebote** `GH_DBNC = 12` (contador `GH_XDBNC` em `0xFF7944`): borda que chega
  dentro da janela é DESCARTADA; o contador só anda com a ficha solta (`.gh_coin_released`).
- **Janela do 2º toque**: 60 → **75 frames** (~1,25 s).
- **Buffer em duas metades**: `GH_HALF = 4664`, `GH_CAPREC = 4660` (~78 s cada), variáveis
  `GH_XBASE = 0xFF7940`, `GH_XPLEN = 0xFF7942`, `GH_XDBNC = 0xFF7944` (fora do alcance de
  qualquer registro; canário `0xFF794E` intacto; `REV_*` começa em `0xFF7950`).
  - `.gh_coin_start` salva `GH_XPLEN = GH_LEN` e troca a metade ativa **somente se existia
    gravação anterior**; gravador e tocador somam a metade (`add.w GH_XBASE,%d1`).
  - Estouro de capacidade confirma a gravação (`clr.w GH_XPLEN`).
- **Desfazer** `.gh_coin_undo`: `GRAVANDO + ficha` com `GH_LEN < GH_MINREC` devolve `GH_LEN`
  e a metade anteriores e **toca o record velho**; sem anterior, toca o que tem.
- **`GH_MINREC` 20 → 45**: medido na bancada (`mame_pulse_probe3.lua`) que com `GH_DBNC=12`
  e a ficha segurada ~10 frames **não existe gesto humano que produza um 2º toque válido
  antes de ~23 frames**; com 20 o abort era código morto (abortar a 39/40 frames era
  confirmado). Com 45, abortar a 39 desfaz e confirmar a 45+ grava.

## Aceitação (o teste que o usuário pediu) — `qa/v18i/aceitacao_total.log`
Cada toque é conferido quadro a quadro: a borda chegou à ROM (`GH_XDBNC != 0` na janela de
26 frames) ou o cenário é marcado `TOQUES PERDIDOS`. Trilha CSV por quadro + fila ordenada
de eventos (`mame_v18i_scen.lua` + `run_v18i_scen.sh` + `aggregate_v18i.py`).

**Duas SESSÕES LONGAS, cada uma em uma única execução, sem reset no meio:**
- `S8` (LOOP=NAO, 25 fichas): **5 gravações** alternando as metades —
  `G1 len=200 base=0`, `G2 len=209 base=4664`, `G3 len=160 base=0`, `G4 len=179 base=4664`,
  `G5 len=200 base=0` — **15 tocadas, 15 términos sozinhos, 0 toques perdidos, err=0**.
- `S9` (LOOP=SIM, 16 fichas): **4 gravações** `len=200/219/220/269` com base
  `0/4664/0/4664`, **4 tocadas, 7 voltas no buffer, 4 paradas por ficha, 0 perdidos**.

**7 cenários curtos (NVRAM limpa por cenário):**
- LOOP=NAO: 6 gravações, 4 `len`s distintos (169, 189, 169, 149, 39, 149), 15 tocadas,
  13 términos sozinhos, 0 perdidos, err=0.
- `REBOTE=True` (flancos a 8 frames não abriram gravação e o ghost tocou 1×).
- `DESFAZER=True` (gravação de 39 frames desfeita; `len=150 base=0` do record A voltou e tocou).
- LOOP=SIM: 2 gravações, 4 tocadas, 4 paradas por ficha, 6 wraps, 0 perdidos.
- **`V18I ACEITACAO VEREDITO true`** (inclui o critério novo `SESSAO_LONGA VEREDITO=True`).

## Coin lockout do MAME (causa bancada, contornado com opção do emulador)
- `mame_coin_capacity.lua` / `mame_pulse_probe3.lua`: `Coin 1`/`Coin 2` param de responder
  na IN2 depois de ~9 fichas acumuladas, enquanto `1P/2P Start` e IN0/IN1 seguem respondendo
  → é o **coin lockout do driver** (crédito no máximo), não a ROM.
- `mame -showusage` lista `-coin_lockout` ("ignore coin inputs if coin lockout output is
  active"); a negação correta é **`-nocoin_lockout`** (`-coin_lockout 0` e `-ncoin_lockout`
  dão *Error: unknown option*).
- Prova com o flag: `qa/cap_nolock.log` — 21 passos, `gh_coin=1` em todos (`dbnc=12`,
  `ctimer=75`), sem perda. Runners `run_v18i_scen.sh`, `run_v18_ghost.sh` e
  `run_v18_cycle2.sh` agora usam `-nocoin_lockout`.
- Na placa real o lockout desliga o contador de ficha, não o pino do switch; e o ghost não
  depende de crédito.

## Sem regressão (mesmo build `F2F18566`)
- ghost **rec** PASS: fiel 1,00/1,00, `idle=405 idle_ruim=0`, `x2_direita=63 x2_esquerda=0`,
  `push_P1 rec=0`, `wraps=1`, `err=0`, `stall=0`.
- ghost **loop** PASS: fiel 1,00/1,00, `x2_direita=64/0`.
- ghost **cross** PASS: fiel 1,00/0,99, `flips=1`.
- **cycle2: 21 checks / 0 falhas (`RESULTADO PASS`)** — antes 17/1. Dusondas foram postas na
  cadência humana: `rec()` agora usa 45 frames entre os dois toques (22 frames é rebote por
  definição em V18i) e o snap `M0` passou a amostrar **depois da soltura** do START (medido:
  `MENU_OPEN` vira 1 na soltura, nunca com o botão ainda abaixado — era a única falha fixa
  desde a V18f, e não da ROM).
- menu 10/10 · FORCA do AGARRAO só MEDIO/FORTE · thrf ok/ff/fa sem `TRAVADO` (`fired=0`;
  o campo `trav=` da sonda é o contador de frames congelados na última amostra, ruído de
  timing — varia 0/1 entre execuções do MESMO build, como em `qa/v18e` e `qa/v18f`) ·
  blk2 `AGARRAES=2 fired=0` · def A/B/D `sem_contato=0` e C `AGARRAES=0` · kick voltou a
  gravar (`len=200`) depois de corrigir a agenda da sonda (pulsos a 10 frames = rebote).
- Painéis: `EVIDENCIA_GHOST_V18I_FICHA.png` (9 linhas: S1..S9, faixas de estado, toques em
  amarelo, troca de metade em magenta, veredito no rodapé) e
  `EVIDENCIA_GHOST_V18F.png` com rodapé atualizado para os CRCs da V18i.

## Arquivos novos / alterados nesta rodada
- `tools/ghost_v18.inc` (anti-rebote, metades, desfazer, `GH_MINREC=45`, janela 75).
- `reversal_impl/mame_v18i_scen.lua` (+ S8/S9; taps gravados sob cada toque em
  `taps_Sx.part`, com fallback no agregador), `run_v18i_scen.sh` (`-nocoin_lockout`,
  `-seconds_to_run 200`), `aggregate_v18i.py` (critério `SESSAO_LONGA`, parsing hex de
  `porta/in2w`), `run_v18f_final.sh` (chainA com os 9 cenários),
  `run_v18_cycle2.sh` / `mame_v18_cycle2.lua` (cadência V18i), `mame_v18_kick.lua`
  (gesto humano + `GH_XBASE` na leitura), `mame_v18_ghost.lua` (lê `GH.XBASE`).
- `tools/montage_v18i.py` (painel novo), `tools/montage_v18f3.py` (rodapé V18i).
- `tools/build_training_avalaunch_v11_catalog.py`: `version=V18I_FICHA_ANTI_REBOTE_E_DESVIADA`,
  novidade V18i, seção V18i no readme, "COMO USAR O GHOST" com as regras novas.
- Diagnóstico: `qa/cap_nolock.log`, `mame_coin_capacity.lua`, `mame_pulse_probe3.lua`.

## Como reproduzir
```
cd /home/ubuntu/work/ssf2x_analysis
python3 tools/build_training_avalaunch_v11_catalog.py          # CRCs F2F18566/6956863B/9D58118E
cd reversal_impl
./run_v18i_scen.sh S1:noloop S2:noloop S3:noloop S4:noloop S5:noloop S6:loop S7:loop S8:noloop S9:loop
./run_v18f_final.sh                                            # bateria (3 cadeias)
python3 ../tools/montage_v18i.py                               # painel
```

## Estado ao fechar a rodada
- Builder com S8/S9, `-nocoin_lockout` e cycle2 21/0 no LEIA_ME e no MANIFESTO; rebuildado e
  com os CRCs ainda `F2F18566 / 6956863B / 9D58118E` (chips == romset == zip, conferido).
- Painel `EVIDENCIA_GHOST_V18I_FICHA.png` regerado com as linhas das sessões longas e a
  legenda separando `reinicios_do_replay` (linha de cada execução) de `wraps` (veredito).
- `V18F_RODADA.md` e `ESTADO_SESSAO.md` com a seção V18i; CRCs antigos (`3A2BB0EE`)
  substituídos nos dois dossiês.
- Próximo passo é do usuário: testar na placa / no MAME o fluxo de fichas e apontar o
  próximo bug. Só sugerir gravação de EPROM depois que ele validar.

## Kit Windows (pedido desta rodada)
`windows_v18i_build/SSF2X_TREINO_V18I_WINDOWS/` + zip em
`../delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V18I_WINDOWS.zip` (11,78 MB, 8 arquivos,
bat em CRLF com `-nocoin_lockout` e `-autoboot_script ferramentas\v18i_loader.lua`).

Descoberta importante (e por isso o kit antigo tinha loader): o driver `ssf2xjr1d` do MAME
**só carrega os chips oficiais do romset** — o soquete 10 existe na placa Avalaunch
(mapeado em `0x380000`) mas não no romset. Sem o loader, no emulador o payload simplesmente
não está lá: medi `magic=0000 dbnc=0` sem script e `magic=4748 hook=4EF9 cap=4660` com ele.
Na placa real não existe loader — a EPROM já está no barramento (é por isso que lá o hack
funcionou sem nada).

Validação real do kit (mesmos caminhos do bat, 2 min de emulação, sem janela):
```
V18I_ROM10_LOADED bytes=524288 endereco=0x380000 hook_rom3=0x782a0
V18I_SNAP magic=4748 hook=4EF9 state=2 len=70 pos=57 cap=4660 base=0 dbnc=0 ctimer=0 err=0
V18I_BOOT_OK ROM hack viva (ghost gravou, tocou e retomou o mesmo record nesta copia)
```
Ou seja, o próprio kit faz o ciclo real: 2 fichas abrem GRAVANDO, ficha depois de 70 frames
toca, ficha para, ficha retoma o mesmo record. O `LEIA_ME_V11.txt` ganhou a seção
"KIT WINDOWS PARA RODAR NO EMULADOR (V18i)" com o passo a passo e o caminho de volta para o
kit antigo (trocar `roms\ssf2xjr1d.zip` + `treino\chips\ssf2xjdi_training.10` e acrescentar o
flag). Rebuild seguinte manteve CRCs `F2F18566 / 6956863B / 9D58118E`.

## Correcao do kit (o usuario pediu kit FECHADO, com MAME)
O primeiro kit era um overlay (pedia `emulador\mame.exe` do kit antigo) — na pratica ele nao
abria sozinho. Refeito como **`SSF2X_TREINO_V18I_KIT_COMPLETO.zip`** (108,19 MB, 15 arquivos):
dentro tem `mame0264b_64bit.exe` (md5 `d70321ff3718c82128f699012b6edece`, o mesmo do kit V4
que ele ja usou), `roms\ssf2xjr1d.zip`, `chips\`, `paraEPROM\` (03c/04a/10), `ferramentas\`
(loader, boot_ok, verificar_qsound.ps1), `dependencia_HLE...`, `audio_original\`,
`INICIAR_TREINO_V18I.bat` (CRLF, ASCII, extrai o MAME na 1a execucao, usa
`-autoboot_script ferramentas\v18i_loader.lua` e `-nocoin_lockout`, aceita
`"C:\...\mame64.exe"` como argumento e `/lockout` para reemular o lockout) e
`VERIFICAR_KIT.bat`. Funciona em qualquer pasta (o bat faz `cd /d "%~dp0"` e grava tudo em
`config\`/`logs\` do proprio kit). O zip antigo (overlay) foi removido do delivery.
Teste real com os arquivos deste kit: `V18I_ROM10_LOADED` + `magic=4748 hook=4EF9 cap=4660`
+ `state=2 len=70 pos=56` + `V18I_BOOT_OK`, err=0.
