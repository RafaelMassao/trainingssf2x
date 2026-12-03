# V18j — cadência do duplo toque de ficha (PLIM‑PLIM)

## Reclamação do usuário (verbatim, 25/11/2026 00:25)
> "consegui rodar e aparentemente está ok, porem os tempos do coin estão confusos é o
> seguinte se eu apertar rapido dois toque o lua script do fightcade grava o ghost se eu
> apertar lento ele só toca, o seu parece que esta ao contrario ele esta pedindo pra eu
> APERTAR LENTO (MEIO ESPAÇACO DEMAIS) NÃO É ASSIM SÃO TOQUES RAPIDOS TIP(PLIM-PLIM)"

Contexto: ele **conseguiu rodar o kit completo** (após a reescrita "plana" dos bats, sem
blocos `if (...)`, sem `|` em `echo`, sem acento em `goto`, ASCII+CRLF) — o erro anterior era
`".` foi inesperado neste momento`, ou seja, parse do cmd, não MAME/ROM.

## Diagnóstico
`GH_DBNC=12` (V18i) = 200 ms a 60 Hz. Um duplo toque rápido de verdade fica em 6–11 frames
(100–180 ms) → a segunda borda caía DENTRO da janela de rebote e era descartada → a ROM via
um toque simples → TOCAVA em vez de gravar. Só par lento (>200 ms) gravava. Invertido em
relação ao Lua do FightCade.

## Correção (feita)
- `tools/ghost_v18.inc`: `GH_DBNC` 12 → **3** frames (50 ms). Comentários novos (V18j)
  explicando o comparativo com o FightCade e por que 12 estava errado. `GH_WIN_COIN=75`
  mantido (o piso estava errado, não o teto). `GH_MINREC=45` mantido (desfazer < 0,75 s).
- Rebuild: **ROM10 `F824D954`** / ROM3 `6956863B` / ROM4 `9D58118E` (só a ROM10 mudou).
  Prova estática: padrão `13fc000300ff7944` em `0x383c6a` (antes `13fc000c...`); payload BE
  extraído do chip em `0x27a6` com bytes de cada word trocados (o loader faz
  `valor = byte[i+1]*256 + byte[i]` — **o arquivo da EPROM é byte-swapped por word**).

## Sondas atualizadas (feitas, ainda não reexecutadas)
- `reversal_impl/mame_v18i_scen.lua`:
  - `tap()` agora segura **4 frames** (antes 10) — PLIM real;
  - `pair(f)` = `tap(f); tap(f+8)` (duplo rápido, é o que grava);
  - novo `slowpair(f)` = gap 45 (tem de gravar também);
  - **S4**: movimento de B em +718 e abort em **+745** (~37 frames < 45 → desfaz);
  - **S5** reescrito com três provas: (a) re-borda a **2 frames** = descartada (1 toque);
    (b) **PLIM-PLIM a 8 frames** = abre gravação; (c) par espacado a 45 frames = abre gravação.
- `tools/patch_v18j_agg.py` (script pronto, **executar**): ajusta
  `reversal_impl/aggregate_v18i.py` — `check_taps` passa a tratar gap ≤ 3 como rebote
  (antes 15); S5 ganha `rapido`/`lento`; S4 usa `5 < dur < 45`; veredito exige
  `bounce and undo and rapido and lento`; imprime
  `V18J CADENCIA VEREDITO=...` logo após `REBOTE/DESFAZER` (o token
  `V18I ACEITACAO VEREDITO` continua igual para não quebrar painel/runners).

## Pendências desta rodada (nesta ordem)
1. `python3 tools/patch_v18j_agg.py`
2. Rodar bateria com os chips NOVOS (não rebuildar enquanto as sondas leem
   `delivery/.../ssf2xjdi_training.10`):
   `cd reversal_impl && ./run_v18f_final.sh` (chainA = S1..S9 com `-nocoin_lockout`,
   `-seconds_to_run 200`) e depois `python3 aggregate_v18i.py > qa/v18i/aceitacao_total.log`
   + `./run_v18_cycle2.sh` (rec() ainda com 45 frames entre toques → **trocar para 8**) +
   `./run_v18_ghost.sh` (rec/loop/cross) + menu/thrf/kick.
3. Reescrever ciclo `rec()` de `reversal_impl/mame_v18_cycle2.lua` para o par rápido (8) e
   manter um caso espacado; o M0 continua amostrado depois da soltura do START.
4. Atualizar `mame_v18_kick.lua`/`mame_v18_ghost.lua` se lerem `GH_XDBNC`/`dbnc` como 12
   (o painel `tools/montage_v18i.py` tem rótulos "S4/S5" e a legenda de rebote → atualizar
   texto para 3 frames e PLIM-PLIM; `crc10()` lê o CRC do chip, então o cabeçalho já muda).
5. Builder: `version` → `V18J_...`, novidade V18j em `novidades[0]`, seção de cadência no
   readme (hoje fala em "anti-rebote de 12 frames" em vários lugares: LEIA_ME,
   `LEIA_ME_WINDOWS.txt` do kit e `v18i_boot_ok.lua`/`v18i_loader.lua`), rebuildar,
   conferir chips == romset == zip, rezipar o kit Windows
   (`windows_v18i_build/SSF2X_TREINO_V18I_KIT_COMPLETO` → zip → copiar para delivery) e
   testar o boot_ok do kit de novo (a sonda do kit usa par em 60/105 = 45 frames → trocar
   para gap 8 e revalidar).
6. Docs: `V18I_NOTAS.md` (nota de que DBNC=12 estava invertido), `V18F_RODADA.md`,
   `ESTADO_SESSAO.md` com a seção V18j e os CRCs `F824D954`.
7. Responder em PT-BR: explicando o erro (200 ms > 100–180 ms do PLIM-PLIM), o novo número
   (3 frames), o veredito da cadência, CRCs novos (só ROM10 mudou) e o kit reempacotado.

## Ambiente / armadilhas
- sandbox `4gT7NVWRjgfzprGWR94nGN`; workspace `/home/ubuntu/work/ssf2x_analysis`; MAME 0.264
  em `/usr/games/mame`; `-seconds_to_run` é em segundos de máquina; logs têm `\\0`
  (`tr -d '\\000'`); sem `lua` standalone (validar sintaxe rodando MAME ~12 s).
- Não existe `crc32` no shell — usar python `zlib.crc32`.
- `pkill` em comando composto é bloqueado pelo ambiente; matar via `job kill`.
- Kit Windows: bats **planos** (sem parênteses de bloco, sem `|`, ASCII, CRLF) — foi o que
  resolveu o flash de janela; `DIAGNOSTICO.bat` existe para o próximo erro.
- Entrega: `delivery/avalaunch_v11_reversal_pilot/` com
  `SSF2X_TREINO_V18I_KIT_COMPLETO.zip` (108,19 MB, 16 arquivos, MAME md5
  `d70321ff3718c82128f699012b6edece`) e `SSF2X_V11_REVERSAL_PILOT.zip` (chips EPROM).
- Idioma das respostas: PT-BR. Usuário: Massao, joga de Boxer, grava EPROM na placa
  (revisão 93646B-6, soquete 10).
