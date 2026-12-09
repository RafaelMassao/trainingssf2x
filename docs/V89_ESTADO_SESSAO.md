# ESTADO V89 (sessao 2026-12-09) — arquivo de trabalho, atualizar a cada passo

## Chips / CRCs medidos nesta sessao
- `bash tools/v88_build.sh gate  out` = **D5AF5DF5** (gate de integridade OK)
- `bash tools/v88_build.sh v86   out` = **255D11D3** (controle V86 reproduzido byte a byte OK;
  copia em `/tmp/v89/v89_ctl_v86.bin`)
- `bash tools/v88_build.sh combo out` (arvore antes do fix) = **ED093EC5** (repetivel 2x)
- V88 entregue `/home/ubuntu/work/ssf2x_analysis/delivery/v88_rom10_caixas_zero/ssf2xjdi_training.10`
  = **505B413A** — NAO reproduzivel pela arvore (causa abaixo) e **PAINEL QUEBRADO**.
- V87 `8F66E5ED` — mesmo painel quebrado.
- **Candidato V89 com o fix do painel: 64AFED9B** = `bash tools/v88_build.sh combo /tmp/v89/v89_c1.bin`
  (arquivo `/tmp/v89/v89_c1.bin`) — ainda NAO conferido no gate.

## TAREFA A (concluida como diagnostico)
- A arvore E deterministica (combo reproduz ED093EC5 duas vezes).
- 505B413A nao sai de nenhum knob atual porque `tools/v88_routine.py` (rodou 03:04)
  APAGO do fonte a rotina v1 (`.v88_ck` 0x3857B8, `.v88_fill` 0x3858C4, `.v88_bake` 0x3859E8,
  fim 0x385ACA) e o texto v1 nunca foi commitado (blobs 145073 B identicos em
  e793e20/c18a528/de2d915). Sem backup .orig em disco.
- Codigo de maquina da v1 RECUPERADO por desassemblagem do binario entregue:
  `docs/evidence/V89/chave_v1_desassemblada.txt` (= /tmp/v89/v1_ck_fill.txt, 212 linhas,
  com hex por instrucao). Mapeamento ROM10: offset_arquivo = endereco_CPU - 0x380000,
  PARES DE BYTES TROCADOS (word_swap do builder). `m68k-linux-gnu-objdump -D -b binary -m m68k
  --adjust-vma=0x384D00`.
- Convencao nova em `tools/v88_build.sh`: primeiro argumento sendo CAMINHO (tem '/' ou
  termina .bin) vira SAIDA e o modo passa a `v89` (default hoje = `v86_build.sh 1` = 255D11D3).

## BUG REAL DO PAINEL (ACHADO E CORRIGIDO)
- Causa: `tools/v87_hud_zero.inc` linha ~275 testava `btst #1,12(%a5)`. A flag "usa azulejos
  digrafos assados" esta na **word 6** da linha do Boxer em `gh_v87_off` (`dc.w 2`), que em
  big-endian mora no **byte 13**. Com 12 o teste sempre dava 0 => Boxer caia no caminho
  GENERICO de 1 glifo ASCII por caractere, cuja tabela `gh_v87_lut` do Boxer
  ("G.STRAIG G.UPPER HEADBUTTSTRAIGHTUPPER D SUPER") esta truncada/desalinhada (8 chars por
  rotulo nao comportam "G STRAIGHT"/"UPPER DASH") => painel entrelacado/truncado, "1i" no lugar
  da bolinha, lixo nos numeros.
- FIX aplicado: `btst #1,13(%a5)` (+ comentario). Build: **64AFED9B**.
- Prova estrutural (qdump da fila, banco 0x708000):
  - CORRETO (V86): rotulos = registros ASSADOS, ex. `637 e066 2040 c06b 0402`
    (y tem bit 0x2000), `621 e058 2058 c0b5 0a09`, `622 e108 2058 c094 0409`;
    numeros = `643..653` x=0xbe/0x124/0x14e..0x17e, code 0x80xx, attr 0x0002.
  - QUEBRADO (V88): 48 registros de letras `x=e066..e0fe y=0040/004c/0058 code=8047/802e/8053/...
    attr=0002`, e FALTAM os digrafos assados.
- Consequencia: todo ganho medido do V87/V88 (41/41/42/42) foi com painel errado.

## GATE tools/v89_hud_check.sh (em calibracao)
- `--cmp <candidato.txt> <golden.txt>` compara multiset de (x,y,code,attr) da faixa do painel.
- GOLDEN = dump do controle V86: `/tmp/qdump_qCTL.txt` (tambem copiado em
  `/tmp/v89/golden_ctl.txt`). Outro dump do mesmo chip 4 s depois: `/tmp/qdump_qCTL_b.txt`.
- Problema medido: filtro atual (code>=0x8000 e y em linhas do painel) deixa passar registros
  DO JOGO (barras de vida, ex. `e00f 0050 e8c8 001e`) => ruido interno CTL vs CTL_b deu
  "faltando 29, sobrando 4". CORRECAO EM ANDAMENTO: exigir tambem
  `(attr & 0xff) in {0x02, 0x09}` e usar `y & 0x0fff` (porque os rotulos assados tem y=0x2040).
- Captura de dump: escreve `qdump <tag>` em /tmp/ssf2x.key apos /tmp/ssf2x_fight.flag;
  gera /tmp/qdump_<tag>.txt com dois bancos (linhas `# banco 700000` / `# banco 708000`).
- O runner que faz o despejo e `reversal_impl/mame_v51_play.lua` funcao `qdump` (linhas ~597).

## Fotos de calibracao (mesmo roteiro, mesma sessao)
- `/tmp/v89s_CTL0.png` (V86, sem comando, painel OK), `/tmp/v89s_CTLC.png` (V86 com 'tras 240')
- `/tmp/v89s_V880.png`, `/tmp/v89s_V88C.png` (V88, painel quebrado)
- `/tmp/v83pg0.png` golden antigo (V83). Crops em `/tmp/v89/p150_*.png`.
- Comparacao por foto: bom vs quebrado = 9..16 celulas divergentes; sessoes diferentes = 22
  => foto NAO serve de oraculo, por isso o gate e estrutural.

## Proximos passos (ordem)
1. Terminar o filtro do gate; validar que golden vs golden_b = VEREDITO: OK e V88 = REPROVADO.
2. Gravar golden em `reversal_impl/qa/v89/painel_golden.txt` (com `--dump`).
3. Rodar `bash tools/v89_hud_check.sh /tmp/v89/v89_c1.bin c1` => tem de dar VEREDITO: OK
   (+ foto humana de conferencia).
4. MED emparelhado 2 rodadas: `tools/v88_paired.sh` adaptado (controle 255D11D3 vs 64AFED9B).
5. Gates: flick `tools/v83_flick_real.sh 64AFED9B` (exige VEREDITO: APROVADO), bateria
   `tools/qa_v47_battery.sh all 64AFED9B roms_v55gfx 89` (ASSINCRONO: esperar
   `pgrep -c -f 'mame ssf2xjr1d'`=0 e LER reversal_impl/qa/v37/{st,rp,gh,mf}89.log),
   foto real com P2 atacando `tools/v53_shot.sh` (NAO junto com a bateria).
6. Entrega `delivery/v89_rom10_caixas_zero/` (ROM10 + CHECKSUM_MD5.txt + LEIA-ME_V89.txt +
   fotos + gate) e `docs/V89_HUD_REGRESSAO.md` + `docs/V89_CAIXAS_ZERO.md`.
7. Commits frequentes em /home/ubuntu/trainingssf2x (cp dos arquivos do work tree).
8. Se sobrar turno: reconstituir a chave v1 no fonte (para 42/42) e rodar a prova
   multi-personagem (TAREFA C) com `tools/jogo.sh` (V51_CHAR na env do jogo.sh, ids:
   10=Boxer; Ryu/Ken/Guile etc. ids 0..9,11..16; trocar pelo menu e/ou V51_CHAR).

## Comandos uteis
- CRC: `python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" arq`
- `pkill -f "mame ssf2xjr1d"`; `bash tools/jogo.sh parar`
- Build ~60 s; foto ~2-4 min; NAO rodar foto junto com bateria.
