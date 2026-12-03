# V45 — Notas de arquitetura de vídeo (CPS-2) para o caminho "tiles assados na ROM grafica"

Fontes consultadas nesta sessao (03/12, 12h20-12h35 local), com URLs:

1. MAME 0.264, `src/mame/capcom/cps2.cpp`
   (https://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps2.cpp)
   - linha 782-798 `cps2_state::unshuffle(uint64_t *buf, int len)`: permutacao RECURSIVA,
     sem chave. `if (len==2) return; len/=2; unshuffle(buf,len); unshuffle(buf+len,len);`
     depois troca os dois quartos do meio (`buf[len/2+i] <-> buf[len+i]`, i < len/2).
   - linha 803-810 `cps2_state::cps2_gfx_decode()`: aplica `unshuffle` em CADA banco de
     2 MB da regiao "gfx" (`banksize = 0x200000`, vetor de uint64). -> as EPROMs de grafico
     estao embaralhadas por endereco, MAS a transformacao e fixa e invertivel.
   - linha 909+ `cps2_state::cps2_render_sprites(...)`: formato do registro de objeto CPS-2:
         x      = base[i+0]            prioridade = (x >> 13) & 7
         y      = base[i+1]            bits 13-14 de y extendem o codigo do tile
         code   = base[i+2] + ((y & 0x6000) << 3)     <-- ate 18 bits, SEM mapper
         colour = base[i+3]           nx = (colour>>8)&0xF (+1), ny = (colour>>12)&0xF (+1)
                                      flipY = bit6, flipX = bit5, paleta = colour & 0x1F
                                      bit7 (0x80) = aplica offsets de tela do chip
     dentro de um bloco nx*ny os tiles sao `code + nxs + 0x10*nys` (coluna = +1, linha = +16).
   - linha 2788+ `cps1_render_sprites` (CPS-1) passa por `gfxrom_bank_mapper(GFXTYPE_SPRITES,
     code)`; na CPS-2 NAO ha mapper de sprites (`mapper_cps2` so tem entrada para scrolls)
     -> **offset do tile na regiao = code * 128**, puro.
   - linha 1417 e 1456: `map(0x8040e0, 0x8040e1).w(FUNC(cps2_state::cps2_objram_bank_w))`
     comentario: **"bit 0 = Object ram bank swap"**.
   - linha 831-877: `cps2_objram_bank_w` guarda o bit; as janelas de CPU sao mapeadas por
     `cps2_objram1_r/w` (0x700000) e `cps2_objram2_r/w` (0x708000), que se alternam entre
     `m_objram1` e `m_objram2` conforme o bit; `cps2_objbase()` (linha ~866) usa
     `baseptr = 0x7000; if (bank) baseptr ^= 0x0080;` para escolher o banco EXIBIDO.
     -> os dois bancos fisicos ficam sempre acessiveis pela CPU (uma janela cada); o bit
        so decide qual deles o video varre. Nosso `WREC2M` (+0x8000) escreve no outro banco
        exatamente por isso.
   - `video_start` CPS-2: `m_cps2_obj_size = 0x2000` (8 KB por banco = 1024 registros de 8 B),
     `m_objram1`/`m_objram2` = dois bancos fisicos de 8 KB.
   - ROM_START( ssf2xjr1d ) (linha 11978): programa em 7 chips de 512 KB
     (`sfxjd.03c` 0x000000 ... `sfxd.09` 0x300000) => **espace livre a partir de 0x380000,
     que e onde a nossa ROM10 mora**; regiao "gfx" = 16 MB com
         0x000000 sfx.13m, 0x000002 sfx.15m, 0x000004 sfx.17m, 0x000006 sfx.19m (2 MB cada)
         0x800000 sfx.14m, 0x800002 sfx.16m, 0x800004 sfx.18m, 0x800006 sfx.20m (1 MB cada)
         0xC00000 sfx.21m, 0xC00002 sfx.23m, 0xC00004 sfx.25m, 0xC00006 sfx.27m (1 MB cada)
     todos `ROM_LOAD64_WORD` (interleave de 16 bits, lane = (offset/2) % 4, palavra = /4).
     GAME(1994, ssf2xjr1d, ssf2t, dead_cps2, ...) -- "Phoenix Edition" (bootleg), sem cifra
     de programa; `phoenix.key` existe no set mas o nome da maquina e `dead_cps2`.

2. MAME 0.264, `src/mame/capcom/cps1.cpp` (linha 3815-3864):
   `cps1_layout16x16 = {16,16,RGN_FRAC(1,1),4, {24,16,8,0}, {STEP8(0,1),STEP8(32,1)},
   {STEP16(0,4*16)}, 4*16*16}` e `GFXDECODE_START(gfx_cps1)` com gfx(2) = esse layout,
   regiao "gfx" offset 0 -> **elemento N = byte N*128**.

3. MAME 0.264, `src/mame/capcom/cps1_v.cpp`:
   - linha 240-260 (docs dos registradores CPS-A): `0x00-0x01 OBJ RAM base (/256)`;
     a paleta fica em RAM dedicada copiada por DMA 1x por frame (mudanca de paleta nao
     aparece no meio do frame); linhas 313-316: mascaras de prioridade por layer.
   - linha 418-421: "Its unknown what CPS2_OBJ_BASE register (0x400000) does but it is not a
     object base register. The base is 0x7000 for all games even if 0x7080 is written to this
     register (checked on real HW). Maybe it sets the object bank used when cps2_objram_bank
     is set."
   - linha 1591-1597: `mapper_cps2 = { 0x20000, 0x20000, 0, 0 }` com UMA entrada,
     `{ SCROLL1|SCROLL2|SCROLL3, 0x00000, 0x1ffff, 1 }` -> scrolls usam a metade alta da
     regiao; sprites usam o indice direto.
   - linha 2010: `{"cps2", CPS_B_21_DEF, mapper_cps2 }` (fallback para todo jogo CPS-2).

4. SpritesMind, forum "CPS-2 system specs?" (http://gendev.spritesmind.net/forum/viewtopic.php?t=1359)
   - "the background chip reads enough data for a row of tiles at once and caches it... When
     the video chips access video RAM they have to halt the 68000 as they share a common bus.
     This slows down the effective CPU speed from 16 MHz down to something like 11 or 12 MHz"
     -> **cada objeto/tile extra que criamos custa ciclos de 68000 por espera de barramento**.
   - "Sprites are rendered to a frame-buffer... upper limit is 1024 sprites, ~900 accurate.
     It's double buffered." / "CPS-2 is identical to CPS-1, except that accessing the sprite
     RAM now goes to real dedicated sprite RAM" / starfields existem na CPS-2 mas sem ROM.
   - NAO ha campo de zoom/magnificacao no formato de objeto (conferido por grep no driver:
     zero ocorrencias de zoom/magnif). Escala de sprite so existe na CPS-3.

5. https://fabiensanglard.net/cps1_gfx/index.html — camadas SCROLL1 8x8 / SCROLL2 16x16 /
   SCROLL3 32x32 + OBJ + 2 starfields; GUI quase sempre em SCROLL (mais barato que OBJ);
   SF2 usa rowscroll no SCROLL2; mascaras de prioridade fazem cores do fundo aparecerem na
   frente dos objetos; "256 tiles on its OBJ layer" (limite de tiles, nao de objetos).

## O que isso destrava (medido hoje)

- `tools/gfx_cps2.py` + `tools/gfx_bake.py` leem e escrevem tiles das EPROMs graficas.
  Validacao: round-trip **byte-idente em 3007 tiles**; `0xF270`/`0xF271` decodificam como o
  xadrez 1-px que ja aparece no HUD (prova de que o mapeamento esta certo); `0xF1E0` sai como
  a divisoria com dither que o Massao escolheu.
- Censo de espaco livre (regiao decodificada, 131072 tiles): **249 tiles 100% vazios**,
  por grupo de EPROM: A(13m/15m/17m/19m)=21, B(14m/16m/18m/20m)=70, **C(21m/23m/25m/27m)=158**.
  Maiores runs em 0x1C05C..0x1C175; **84 blocos 2x2 livres** (para objetos 32x32).
  Convengao adotada: manter toda arte assada no pocket do grupo C => **so 4 EPROMs de 1 MB
  (21m/23m/25m/27m) mudam** na placa; grupo A/B fica com o set original.
- Registrador `0x8040E0` bit 0 = troca de banco de objetos: existe caminho de hardware para
  a ideia "escrever 1x so" (ver PLANO_V45_REESCRITA.md item A).

## Correcao medida em bancada de emulacao (03/12, 13h08) -- ORDEM DOS BITS

O round-trip `decode/encode` lossless **NAO prova a ordem dos bits**: se decode e encode
sao inversos um do outro, o erro aparece so quando algo e PINTADO. Medido pintando uma
linha no tile e olhando a tela:

* linha pintada em `x=0` apareceu em `x=55` (=48+7) e em `x=15` apareceu em `x=328` (=320+8);
* dentro de cada grupo de 8 colunas a imagem sai **invertida**: a coluna `c` do array cai em
  `7-c` (e `c+8` em `15-c`).

Conclusao: o MAME le o byte com **bit 7 = x=0** (MSB primeiro), conforme
`cps1_layout16x16 = {16,16,4,{24,16,8,0},{STEP8(0,1),STEP8(32,1)},{STEP16(0,4*16)},4*16*16}`
em `src/mame/capcom/cps1.cpp` + `readbit` MSB-first em `src/lib/formats/gfxdecode.cpp`.
As linhas sao diretas (8 bytes por linha, planos nos bytes 3,2,1,0; meio baixo = colunas 0-7,
meio alto = colunas 8-15).

Fix: decode `>> (7 - np.arange(8))`, encode `col << (7 - x)`, e o novo
`python3 tools/gfx_bake.py selftest` (101 codigos) que agora verifica **as duas coisas**:
round-trip byte a byte **e** "pixel pintado em x=k volta em x=k". Rodar o selftest antes de
confiar em qualquer tile assado.
