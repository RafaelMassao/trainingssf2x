# V19 — slow down do record/replay: CAUSA, BISECT, CONSERTO, MEDIÇÕES

## Sintoma (verbatim do usuário)
"toda vez que gravamos ou rodamos o ghost há uma queda brusca de frames... no emulador
essa queda é muito considerável... não devemos ter slow down no record e no replay"
"usei um script lua no meu mame para medir o fps e por ele não cai mas é nítido que tem
algum tipo de slow down: grave um replay com soco fraco várias vezes por uns 5 s, encerre,
fique pulando com o P1 sem rodar o replay — ele toca o chão em velocidade X; ative o replay
e veja o slow down, agora ele atinge o chão X mais lento"
"nas outras situações com HUD com reversal e tudo mais que foi feito não notei slowdown
somente ao gravar e executar o replay do ghost"

## Métricas (MAME 0.264, -nothrottle -video none -sound none; chip V18j = antes, V19 = depois)
Sempre sem contato (vida P1 127→127 em todas as fases), duas métricas independentes:

A) relógio do round (endereço do script do POF: **0xFF8DCE**) — VBlanks por decremento.
   Velocidade cheia ≈ 22,5; slow down ≈ 26 (motor 19% mais lento).
   V18j (qa/v19/gate.log VAR=0): W1_sem_ghost 22,58 | W2_gravando 26,92 | W3_tocando 25,93 | W4 27,27
   V18j (clock/tick2): C1 22,45 (padrão 33,33,1) | C2 gravando 25,96 (39,40,1) | C3 tocando 25,74 |
     C4 parado 22,29 (volta) | C5 tocando 25,63  → 100% reversível.
   V19 (qa/v19/v19_gate_build.log): W1 23,33 | **W2_gravando 22,58 | W3_tocando 22,58** | W4 22,50.

B) tempo de voo do pulo do P1 em VBlanks (no ar = wd(0xff8458) != 0x28).
   V18j: sem ghost 36–40 | gravando/tocando 44 | parou 36–39 | religou 44.
   V19 (mame_v19_jump.lua, EXATAMENTE o roteiro do usuário — 5 s de LP spam, parar, pular,
   ativar replay): A_sem_ghost 39,39,39,40 | **C_tocando_loop 40,40,40,40** |
     D_sem_tocar 39,39,40,39 | E_tocando_de_novo 40,41,40,41  (antes 48,48,48,48 / 44,48,48,48).
   ticks_de_Y 37–39 e pico idêntico (63616/63696) em todas as fases; ticks/quadro 0,949–0,951.

C) vazão de host (mame_v19_perf.lua): 7,4991 → 7,4268 maq/s (~1%) — o fps NÃO cai.
   SEQ do ghost = +600 em 600 VBlanks em todas as fases (tick do ghost 1×/VBlank).
   Dump do objeto (mame_v19_dump.lua): +0x12 timer de animação, +0x16 ponteiro de animação,
   +0x04/-0x06 subpixel; Y do pulo não está em 0x00–0x3E (a sonda de pulo usa 0xff848c por
   excursão — ruído, por isso a métrica A/B é a que vale).

## Bisect em tempo de execução (poke de ROM/payload, SEM rebuild) — qa/v19/gate.log e hk.log
Símbolos (prototypes/ssf2xjr1/training_candidate_avalaunch_v11_reversal_pilot/payload.elf):
  gh_v18_tick_v18 0x383b4c | gh_v18_coin_v18 0x383c3c | gh_v18_gate_in2_v18 0x383e52 |
  gh_v18_gate_in2_step_v18 0x383e62 | gh_v18_gate_in2_live_v18 0x383fd4 |
  gh_v18_gate_in0_v18 0x384010 | gh_v18_gate_in1_v18 0x38404e | gh_v18_gate_in2b_v18 0x38408c |
  gh_v18_banner_v18 0x384142 | gh_v18_str_v18 0x3841c2 | rev_object_hook_v11 0x3827a6 |
  rev_engine_v11 0x382a2a | draw_text 0x380b0a | emit_char 0x380b6a
Sítios no jogo (MANIFESTO_V11.json): ROM3 0x782A0 (orig 70001d400169 → jmp 0x3827a6);
  ROM3 0x1BB4 (orig 303900804020 → jmp 0x383fd4); ROM4 0xE9962 = offset do arquivo 0x69962
  (orig 363900804020 → jmp 0x383e52); ROM3 0x1C26 aux IN1 (stub 0x384002).
RAM ghost: GH_SET0 0xFF3014, GH_SET1 0xFF3016, GH_SET2 0xFF3018, GH_LIVE 0xFF301A,
  GH_SEEN 0xFF300E, GH_SEQ 0xFF300C, GH_STATE 0xFF3002, GH_MAGIC 0xFF3000.

Resultados (V18j; poke aplicado na janela W4; referência W1 sem ghost = 22,58 / ar 36–37):
  VAR=1 gates IN0/IN1/IN2b → rts                     27,27  airs 44  (não é o OR da injeção)
  VAR=2 sítio ROM3 0x1BB4 restaurado                 27,27  airs 44  (não é o poller da luta)
  VAR=3 gates inertes + ROM3 + ROM4 restaurados      23,08  airs 36–37  >> velocidade cheia
  VAR=4 SET0/1/2 forçados em "tudo solto" por frame  27,27  airs 44  (é código, não dado)
  VAR=5 SET1=0xFFFF                                  27,27  airs 44
  round-1 (bisect.log, 9 pulos por variante, tudo idêntico): tick rts / step rts / banner rts /
    4x clr.b REV_* NOPados / tudo junto = 36,36 depois 44,44,44 em todas as variantes.
  hk.log (record de HK spam): VAR=0 26,09/25,93 | **VAR=6 só ROM4 restaurada 21,88** |
    VAR=7 ROM4+ROM3 restauradas 21,88 (pos=0 = replay parado, esperado).
Conclusão: **o gancho de 6 bytes na ROM4 em 0x0E9962** fica num poller secundário de UI,
visitado muitas vezes dentro do mesmo quadro; cada visita pagava `bsr gh_v18_gate_in2_step_v18`
(movem de 6 registradores + 3 testes). Isso comia ~19% do tempo de máquina do 68000; o jogo
estourava o deadline do quadro e perdia tick — o comportamento clássico de placa CPS2 sem
fôlego (tela a 60 Hz, jogo lento). HUD/reversal sozinhos não custavam nada (confirmado pelo
usuário: "somente ao gravar e executar o replay").

## Conserto (V19)
1. `tools/patch_v19_rom4.py` — o builder para de patchear a ROM4: o chip volta a ser o arquivo
   original do dump (CRC **F7CD4133**), com asserts novos (diff4 vazio; 04a pristine no romset).
2. `tools/ghost_v18.inc` — `gh_v18_gate_in2_live_v18` testa GH_STATE e GH_SEEN **antes** de
   chamar o passo (visita repetida no mesmo quadro custa ~8 instruções, sem movem). Desmontagem:
     383fd4: 3039 0080 4020  move.w $804020,%d0
     383fda: 4a39 00ff 3002  tst.b GH_STATE | 383fe0: 6700 002c beq $gh_g4_out
     383fe4: 3239 00ff 300c  move.w GH_SEQ,%d1 | 383fea: b279 00ff 300e cmp.w GH_SEEN,%d1
     383ff0: 6700 0012 beq $gh_g4_inject | bsr passo | andi #$bfff | or GH_SET2 | jmp $1bba
3. `tools/patch_v19_text.py` — título V19 do LEIA_ME, seção "V19 - O SLOW DOWN DO RECORD/REPLAY",
   bullets de chips (só ROM3 + ROM10 para gravar; ROM4 = original do dump).
4. Build novo: **ROM10 ADFEC19D** (payload 16947 B), **ROM3 6956863B (inalterada)**,
   **ROM4 F7CD4133 (original)**. Prova estática: arquivo da ROM4 em 0x69962 = `363900804020`
   e nenhum `4ef90038…` no chip; chip == romset (F7CD4133 nos dois).

## Validação no chip V19 (qa/v19/v19_validacao.log + qa/v18f/)
- V18I ACEITACAO VEREDITO true; V18J CADENCIA VEREDITO=True (PLIM-PLIM de 8 frames grava;
  par espaçado de 45 grava; trinico de 2 frames descartado); SESSAO_LONGA VEREDITO=True
  (S8 5 replays alternando metades 0/4664; S9 4 replays em loop, 7 wraps, 0 toques perdidos).
- NOBOX VEREDITO PASS; menu V17M 10/10; V18G FORÇA PASS (agarrao[2,4,2,4,2,4], comum[2,4,0,2]);
  V18K kick len=200 dbnc=0; thrf ok/ff/fa trav=1/0/0; blk2 TOQUES=2 AGARRAES=2;
  def A/B/C/D sem_contato=0; ghost rec/loop/cross fiel 1,00 (A/B/C.log da rodada).
- PENDENTE de esclarecer (antes de fechar a rodada): em `qa/v18f/bateria_final.log` há linhas
  `V18G rec/loop/cross VEREDITO FAIL` com `fase_dir=180 fase_mp=50 fase_hk=18` (fiel 1,00/1,00,
  err=0, stall=0, wraps=1) ao lado de PASS com fase_dir=137/136, e `V18CY RESULTADO FAIL`
  (cycle2) — conferir se são trechos antigos do mesmo arquivo (cycle2.log tem carimbo 03:59 =
  rodada V18j) ou se o chip V19 reprovou de fato; se for do V19, investigar o critério fase_dir.

## TRIAGEM dos 3 FAIL da bateria (fechada nesta rodada)
Sintoma: `qa/v18f/bateria_final.log` (rodada do chip V19) deu `V18G rec/loop/cross VEREDITO FAIL`
com `fiel 1,00/1,00`, `err=0`, `stall=0`, `fase_dir=180 fase_mp=50 fase_hk=18`, enquanto a rodada
V18j dava PASS com `fase_dir=137`. `V18CY RESULTADO FAIL` era **log velho** (cycle2.log de
11-24 03:59); rodado de novo no chip V19 deu `V18CY RESUMO pass=21 fail=0` / `RESULTADO PASS`.

Clausula que reprova (mame_v18_ghost.lua): `hk_ok >= ceil(hk_tot*0.9)` com `hk=9/12`
(DETALHE: `sh=0 hk=9/12 lk=9/9 bordas_fora=6/6`). No chip antigo era `hk=7/7`.
Diagnostico: a clausula contava **bit a bit, frame a frame** o espelho lido em `frame_done`.
Com o motor em velocidade cheia o `hk_tot` subiu de 7 para 12 (mais amostras no mesmo tempo de
parede) e a fase de leitura do byte de chutes passa a variar de um toque para o outro, porque
cada porta e congelada num ponto diferente do quadro. E defasagem de leitura, nao perda de
injecao - o `tocada_fiel` global (melhor deslocamento -1/0/+1) continuou 1,00.

Prova A/B em tempo de execucao (`mame_v19_hk5.lua`, `mame_v19_hk6.lua`; mesma gravacao de 12
pressoes de HK tocada duas vezes: gate da ROM4 OFF = chip V19, gate ON = poke em 0xE9962 com
`4ef9 0038 3e52`):
  * assinatura = ponteiro de animacao do objeto do P2 (0xFF886A); nao depende de distancia nem
    de dano (o treino esta sem dano, entao a vida nao cai - por isso o hp nao servia de metrica);
  * scripts de ataque vistos nos tres casos: 14F4 150C 1524 153C 1554 156C 1494 14AC 14C4 14DC;
  * frames de ataque por 100 frames de ghost: gravando 62 | tocando **sem** gate 54 |
    tocando **com** gate 63;
  * P1 entrou em hitstun (estado 0x0E) nas duas tocadas;
  * velocimetro novo: frames de ghost por quadro de tela **1,00 sem o gate** vs **0,70 com o
    gate** (o `pos` do ghost so avanca quando o motor roda o poller de input);
  * hk5 mostrou ainda que a fragmentacao do espelho e normal: gravando de verdade (P1 apertando,
    gate OFF) o mesmo byte apareceu como 34 episódios curtos; com gate ON, 12 episodios de
    12 frames. Logo, contar episodios do espelho tampoco e prova de injecao.

Conserto do QA (nao do chip): `mame_v18_ghost.lua` passou a verificar **pressoes** e nao
quadros. `episodes(bit)` agrupa runs de bits apertados (>= 4 frames) no stream esperado e exige
que cada run apareca no stream observado com tolerancia de +-2 frames; limite
`hk_runs_hit >= ceil(hk_runs*0.9)` (idem LK). Os numeros antigos continuam em DETALHE, agora
com `PRESSOES hk=3/3 lk=3/3`.

Teste unitario do extrator (`mame_v19_unit.lua` extrai o texto real da funcao do probe e roda
com arrays sinteticos; `qa/v19/unit.log`): 6 casos OK - iguais 3/3, pressao sumida 3/2 (reprova),
fase compensada 3/3, tolerancia 2 3/3, deslocamento de 8 sem compensacao 3/0 (reprova), pressao
curta fora da conta 0/0. `V19UNIT VEREDITO true`.

Reprova dos tres cenarios no chip V19 (`qa/v19/qa_ghost_v19b.log`):
  `V18G rec VEREDITO PASS ... PRESSOES hk=3/3 lk=3/3`
  `V18G loop VEREDITO PASS ... PRESSOES hk=3/3 lk=3/3`
  `V18G cross VEREDITO PASS ... flips=1 ... PRESSOES hk=3/3 lk=3/3`
  `V18CY RESUMO pass=21 fail=0` / `V18CY RESULTADO PASS` - bateria sem FAIL.

## ENTREGA V19 (empacotada e conferida)
* Kit: `tools/pack_v19_kit.py` -> `windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO` e
  `delivery/avalaunch_v11_reversal_pilot/SSF2X_TREINO_V19_KIT_COMPLETO.zip`
  **108.202.522 B, md5 `f552f8ee52c69085127f66e23c4f610e`**, com `MEDIR_SLOWDOWN.bat` +
  `ferramentas/v19_medidor_slowdown.lua`. Chips dentro do zip: `paraEPROM/sfxjd.03c 6956863B`,
  `paraEPROM/sfxjd.04a F7CD4133`, `paraEPROM/ssf2xjdi_training.10 ADFEC19D`,
  `chips/ssf2xjdi_training.10 ADFEC19D`, `roms/ssf2xjr1d.zip` (conteudo 6956863B/F7CD4133/ADFEC19D).
* Concordancia provada: chips == `SSF2X_V11_REVERSAL_PILOT.zip` == `romset/ssf2xjr1d.zip`; e o
  `sfxjd.04a` entregue e **byte-identico ao dump do usuario** (`roms_avalaunch/sfxjd.04a`,
  F7CD4133; o do kit V18i era 9D58118E).
* Medidor do kit validado de ponta a ponta (`qa/v19/medidor_kit*.log`, rodando da arvore do kit
  com o MAME do sandbox e um driver de moedas so para o teste sem tela): ROM10 carregada em
  0x380000, `hook_rom3=0x4ef9`, GRAVANDO 24,75 / 22,50 / 22,17 / 20,60 / 22,50 = VELOCIDADE CHEIA.
* Painel: `delivery/avalaunch_v11_reversal_pilot/EVIDENCIA_V19_SEM_SLOW_DOWN.png`
  (1660x1900, 6 secoes, tabela de equivalencia + rerun da bateria).
* Sondas novas da rodada: `mame_v19_hk2.lua` (hp/estado), `mame_v19_hk3.lua` (A/B com distancia),
  `mame_v19_hk4.lua` (histograma de estados), `mame_v19_hk5.lua` (episodios do espelho),
  `mame_v19_hk6.lua` (animacao do boneco = prova), `mame_v19_unit.lua` (unit do checker),
  `qa/v19/medidor_autoplay.lua` (medidor + driver). Logs: `qa/v19/{hk2,hk3,hk4,hk5,hk6,unit,
  qa_ghost_v19b,qa_cycle2_v19,medidor_kit,medidor_kit_loop,pack_kit}.log`.

## Artefatos V19
- sondas: mame_v19_perf.lua, mame_v19_jump.lua, mame_v19_dump.lua, mame_v19_tick.lua,
  mame_v19_tick2.lua, mame_v19_clock.lua, mame_v19_bisect.lua, mame_v19_gate.lua, mame_v19_hk.lua,
  ferramentas_v19_medidor.lua (kit: ferramentas/v19_medidor_slowdown.lua = loader da ROM10 + medidor)
- logs: qa/v19/{bisect.log, gate.log, hk.log, v19_gate_build.log, v19_validacao.log}
- scripts: tools/patch_v19_rom4.py, tools/patch_v19_text.py, tools/pack_v19_kit.py,
  tools/montage_v19.py (painel EVIDENCIA_V19_SEM_SLOW_DOWN.png 1660×1400)

## Comandos úteis
- sonda: `timeout N /usr/games/mame ssf2xjr1d -rompath "<delivery/avalaunch_v11_reversal_pilot/romset;<windows_v4_build/SSF2X_AVALAUNCH_V4_WINDOWS/dependencia_HLE_SEM_SOM_NAO_GRAVAR>" -cfg_directory qa/v19/cfgX -nvram_directory qa/v19/nvX -autoboot_script mame_v19_X.lua -autoboot_delay 0 -nocoin_lockout -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run N </dev/null 2>&1 | tr -d '\000' | grep -a PREFIXO`
- variante por env: `V19V=3` ou `echo 3 > qa/v19/variant.txt`
- build: `python3 tools/build_training_avalaunch_v11_catalog.py` (NÃO rebuildar com sondas rodando)
- kit: `python3 tools/pack_v19_kit.py` → windows_v19_build/… e delivery/…/SSF2X_TREINO_V19_KIT_COMPLETO.zip
- CRC sem crc32 no PATH: `python3 -c "import zlib;print(format(zlib.crc32(open(f,'rb').read()),'08X'))"`
