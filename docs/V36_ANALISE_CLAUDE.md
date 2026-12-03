# V36 — análise da proposta do Claude (anexo `SSF2X_V18j_kit.zip`, 28/11)

Contexto do pedido: slowdown **dentro do jogo** (não é fps do MAME), "principalmente em
movimentações na tela e voadoras com golpes", parecido com o problema do ghost/ROM4 que já foi
resolvido. Base obrigatória: **nossa V35** (ROM10 `5AB5C503`), sem regredir nada do que está aprovado.

## O que o anexo contém
`/tmp/cld/v18j/` (extraído de `/home/ubuntu/upload/SSF2X_V18j_kit.zip`):

| arquivo | o que é |
|---|---|
| `TESTES_V18j_PASSO_A_PASSO.md` | diagnóstico + método + tabela de resultados (14,5 KB) |
| `patch_v18j.py` (7 KB) | aplica patch A e B **na ROM10 da V18i** (guarda por `EXPECT_MD5`) |
| `ssf2xjdi_training.10` (512 KB) | ROM10 já patchada (V18j) — **não é a nossa base** |
| `tools/cpu.py` (23 KB) | interpretador 68000 próprio, com modelo de ciclos **aproximado** |
| `tools/m68k.py`, `dis.py`, `full.py` | desassembler próprio + listagem do payload |
| `tools/build_prog.py`, `run1.py`, `matrix.py`, `difftest.py` | montagem, perfil por PC, matriz de 7 estados, teste diferencial original×patch frame a frame |

## Diagnóstico dele (a parte boa)
* Orçamento do frame: `16 MHz / 59,6376 Hz ≈ 268 mil ciclos` (CPS-2, 68000 a 16 MHz) ✓ **correto**.
* IRQ2 = VBlank, IRQ4 = raster ✓ correto.
* Conclusão: "se o gancho consome muitos ciclos por frame, o jogo perde frames → slowdown" ✓
  **correto e é exatamente o mecanismo do slowdown nativo do SF2** (o jogo pula atualização quando
  estoura o orçamento, e rolar a tela/golpes já consomem quase tudo sozinho).
* Números alegados (V18i → V18j), em ciclos/frame medidos pelo interpretador dele:

| estado | V18i | V18j |
|---|---|---|
| fora da luta | 2.594 (1,0%) | 2.664 (1,0%) |
| luta, HUD ligado | 31.908 (11,9%) | 4.040 (1,5%) |
| luta, `7F06=0` | 32.194 (12,0%) | 4.396 (1,6%) |
| ghost gravando | 71.534 (26,7%) | ~22.300 (8,3%) |
| ghost tocando | 71.446 (26,6%) | ~21.900 (8,2%) |
| menu aberto | 47.502 (17,7%) | 31.950 (11,9%) |
| média aleatória | ~40k (15%) | ~10,4k (3,9%) |

## O que os patches fazem (nível de byte)
* **Patch A — limpeza do overlay do HUD.** Substitui o laço em `0x003804F0` (`4EB9 0038 10A6`-era,
  laco lento que zerava a cauda da fila de sprites) por `jmp 0x00385000` + `nop`s (mesmo tamanho).
  A rotina nova usa **marca d'água** em `$FF7F3C` (fim do que foi desenhado no frame anterior):
  se nada foi desenhado além de `a1`, **não limpa nada**; senão limpa em blocos de 32 bytes com
  `movem.l d0-d7` nos DOIS bancos (`a3` e `a3+0x8000`), `lea -32(a3),a0` andando para trás.
  Também patcha o init em `0x00380100` (`jsr $3810A6` → `jsr $00385100`) para semear
  `$FF7F3C = $00701900` ⇒ primeiro frame limpa tudo.
* **Patch B — cache de paletas.** Em `0x003811C8` mata a checagem de paridade do banco
  (`B839 00FF 7F39 660A` → 4 `nop`) para o cache valer entre frames, e em `0x00381094` troca
  `clr.b $FF7F38` (invalidava **todo** frame) por `jsr $00385200`, que invalida **1 a cada 8 frames**
  (contador em `$FF7F3B & 7`). O frame que refaz a varredura custa ~59 mil ciclos.
* Área nova usada: `0x385000`, `0x385100`, `0x385200` — na V35 o payload termina em
  `0x00384948` (18760 B), então **essa área continua livre e 0xFF** ✓ (o patch exige 0xFF).

## Ressalvas / riscos (o que eu precisaria conferir)
1. **Base errada.** Foi feito sobre a **V18i** e o `patch_v18j.py` se recusa a rodar em outra ROM
   (`EXPECT_MD5`). Nossa linha foi reescrita 17 vezes depois (V20 HUD condensado, V21/V25/V30
   barras e rampa, V33/V34 divisa/moldura, ghost V18→V19, reversões V11→V17, e o `gh_v30_scan` no
   VBlank). **Preciso verificar os 4 anchors byte a byte na V35** (`0x3804F0`, `0x380100`,
   `0x3811C8`, `0x381094`) — se algum mudou, o patch não vale para nós e tem que ser refeito no
   `.inc` com o builder, mantendo os asserts `FIXED`.
2. **Instrumento aproximado.** O `cpu.py` é um interpretador escrito por ele com tabela de ciclos
   chutada (`MOVE = 4 + EA + EA`, `BSR 18`, `MULU 70`, `DIVU 140`), não cycle-exact, e o
   `difftest` sorteia estado do jogo/RAM a cada frame — serve para *comparar versões*, não como
   verdade absoluta. Eu posso medir **de verdade**: (a) profiler nativo do MAME (`-prof_*`) e
   (b) **o sintoma real**, que é o frame-skip do próprio jogo (contador interno do SF2), medindo
   com MAME throttled `-(no)throttle` e comparando original × V35 × V35+otimização.
3. **Efeito colateral do patch B.** Invalidar o cache de paleta a cada 8 frames pode atrasar em até
   8 frames a troca de cor de uma barra/letra quando a paleta muda de banco/linha — na V30+ a cor
   das barras vem de **azulejo+linha de paleta**, e o jogo regrava as 32 linhas depois do nosso hook
   (achado da sonda 95). Tem que ser testado no pixel, não só na memória.
4. **Efeito colateral do patch A.** Marca d'água assume que o desenho do HUD sempre termina antes
   do fim da fila e que nada além de `a1` fica sujo; se alguma rotina (menu V34, barras V21,
   "GRAVANDO/TOCANDO" do ghost) escrever registros **fora** do padrão do laço antigo, sobra
   lixo na tela em vez de limpar ✓ teste: fotos com HUD ligado/desligado e menu aberto/fechado.

## Minha forma de medir (melhor que a dele) — plano
1. **Métrica primária = frame-skip do jogo**, não ciclos de um interpretador: achar na RAM a
   palavra que incrementa 1 por VBlank durante a luta e contar quantas vezes ela avança por frame
   real. Cenários scripted: (a) parado, (b) andando para frente/trás, (c) pulo + voadora/chute,
   (d) safe jump (pulo+chute → jab → upper), (e) super com scroll, (f) gravando/tocando ghost,
   (g) menu aberto.
2. **Isolar o custo nosso sem interpretador**: ligar/desligar cada recurso pelas flags do próprio
   menu (`0xFF7F06` HUD, `0xFF7F04` stun, `0xFF7F34` dir lock, ghost on/off) e medir o delta de
   skip/ciclos ⇒ sabermos **quanto** cada parte custa no chip real.
3. **Confirmar com o profiler do MAME** (ciclo real por rotina no 68000 do emulador) o ranking:
   overlay-clear vs. varredura de paleta vs. barras vs. ghost.
4. Só então implementar na V35 pelo **builder** (patch 35+), tamanho-neutro quando necessário,
   mantendo ROM3 `CBD630E9`/ROM4 `F7CD4133`, e revalidar: skip rate, soak `bad=0`, menu/HUD com
   MD5 de foto igual, `V8_RENDERED_PIXEL_PROOF_PASS`, determinismo.

## Veredito preliminar
A **tese está certa** (budget de 268k ciclos/frame; nosso gancho comendo 10-27% disso; limpar a
cauda do overlay todo frame e invalidar cache de paleta todo frame são os suspeitos naturais),
e a **ideia técnica é boa** (marca d'água + `movem` em bloco + cache com janela de 8 frames).
Mas **não dá para aplicar como está**: é V18i, os anchors precisam ser revalidados na V35, e a
medição dele é um interpretador próprio — eu quero medir o frame-skip real e o profiler do MAME
antes de entregar patch, porque na V35 o caminho do HUD é outro arquivo (`tools/v21_hud_stun.inc`).
