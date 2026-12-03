# BUILD — recompilar uma variante do modo de treino

## 0. Dependências

```bash
sudo apt install binutils-m68k-linux-gnu        # as/objdump -m68000
python3 -m pip install numpy pillow             # medidores de imagem
mame -version                                   # precisa ser 0.264 para os cintos
```

Mais **o seu próprio dump** do set `ssf2xjr1d` (não incluído aqui). O builder lê a imagem de CPU
da base e o romset, então sem o dump ele não roda — é intenção do projeto.

## 1. Fluxo

```
tools/build_training_avalaunch_v11_catalog.py     <- builder principal (2141 linhas)
   lê   prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/ssf2xjdi_training_cpu.bin
        protótipos .s encadeados (v9 -> v9_shadow -> v11)
   aplica os patches numerados (1..43) e injeta os módulos:
        tools/rev_engine_v11.inc, rev_catalog_v11.inc, ghost_v18.inc,
        tools/v21_hud_stun.inc, tools/v37_boxes.inc
   monta com m68k-linux-gnu-as -m68000
   escreve prototypes/.../ssf2x_training_avalaunch_v11_reversal.s, payload.{o,elf,bin}
   e o pacote delivery/avalaunch_v11_reversal_pilot/{ssf2xjdi_training.10, sfxjd.03c, sfxjd.04a}
```

## 2. Build de variante (o caminho usado nas entregas)

```bash
bash tools/v40_build.sh <MIR> <saida.bin> [BLK] [PG] [ODD] [LEAN]
# entrega V42:
bash tools/v40_build.sh 0 /tmp/chip_v42.bin 1 0 0 0
```

O script:

1. copia `tools/v37_boxes.inc` e `tools/v21_hud_stun.inc` para `/tmp/*.keep.inc`;
2. aplica os knobs por `sed -E` nos `.equ` e **aborta com código próprio (5..9)** se o `sed` não
   tiver achado a linha — o `sed` antigo matchava só o valor `2` e produzia chips idênticos sem
   avisar ninguém;
3. monta `/tmp/stub.txt + tools/v37_boxes.inc` **sozinhos** com `as` → por isso o módulo das
   caixas precisa montar isolado (daí os `.ifndef` de símbolos no topo do arquivo);
4. roda o builder completo;
5. copia a ROM10 gerada para o arquivo de saída e **restaura** o diretório de entrega e os dois
   fontes a partir do backup `/tmp/delivery_v39_backup`.

Knobs:

| Knob | Onde | Efeito | Status |
|---|---|---|---|
| `GH_V40_MIR` | v37 (caixas) | banco de espelho das caixas: 2 = dois bancos, 0 = só A, 1 = só B | 0 na entrega |
| `GH_V40_BLK` | v37 | usa sprite **blocado** (nx=2) nos traços | **1** na entrega |
| `GH_V40_PG` | v21 | carimbo/página do painel | 0 |
| `GH_V40_ODD` | v37 | desenhar só em quadro par | 0 — **rejeitado** (atraso de 2 quadros) |
| `GH_V40_LEAN` | v37 | caminho enxuto de limpeza | 0 |

No painel os `.if GH_V40_MIR` de `.gh_v21_solid` e `gh_v28_painel` foram **removidos de propósito**
(V42): o painel vai sempre aos dois bancos.

## 3. Asserções do builder (não contourne)

O build aborta se:

- qualquer uma das 6 âncoras fixas se mover (`training_wrapper 0x380000`,
  `training_stun_gate 0x380BB2`, `training_input_gate 0x380C04`,
  `training_aux_input_gate 0x380C1E`, `training_core_input_gate 0x380C38`,
  `training_core_aux_input_gate 0x380C56`);
- `hook_addr != 0x382794` (a V43 tentou com forro de nop errado em +4 bytes e foi pega aqui);
- as rotinas V20/V37 caírem abaixo de `0x382000`.

Motivo: **mudança no corpo precisa ser tamanho-exata**. O apêndice pode crescer à vontade.

## 4. Como medir tamanho de código 68k de verdade

`m68k-linux-gnu-objdump` só aceita ELF, então o truque é envolver em `.s` com `.incbin` +
`as -o` e `objdump -d --adjust-vma=ADDR`; o tamanho real sai de
`objdump -h x.o | awk '/\.text/{print $3}'`. Não confie em contagem mental: foi assim que se
descobriu que `lea rotulo,%a0` sai **PC-relativo curto (4 bytes)**.

## 5. Armadilhas documentadas (cada uma custou uma rodada)

- Se `as`/`ld` falharem, **o arquivo de saída continua sendo a cópia antiga** → confira md5
  sempre, e confira que o CRC mudou quando devia mudar.
- `$ffffffff` quebra o `ld`.
- Editar um `.ifndef` de knob **não** desliga o knob: é preciso trocar o `.equ`.
- O utilitário de patch com contexto (formato tipo v4a) **deslocou um label** para o fim de
  `v37_boxes.inc` e inseriu rascunho dentro do arquivo. Nesses `.inc` longos, edite com Python.
- `m68k-linux-gnu-as` não aceita label local `\f$` dentro de macro → use `wf\@`.
- `.if SOMBRA` dentro de macro definida antes de `SOMBRA` existir → "non-constant expression".
- Script Python de edição de fonte: **nunca** `t[:a] + novo + t[b:]` sem garantir `b > a`
  (a reversão da V43 duplicou ~580 linhas assim). Antes de experimento arriscado, copie os
  fontes com nome de versão (`/tmp/v21_hud_v42.inc`), porque o build sobrescreve
  `/tmp/v21_hud.keep.inc`.
- A folha de azulejos decodificada **não bate** com o que a placa mostra: `0xF273` aparece sólido
  no dump e é um traço de 1 px na tela. Decida azulejo por medição de caneta no emulador.

## 6. Reproduzindo uma reversão

```bash
bash tools/v40_build.sh 0 /tmp/chip_check.bin 1 0 0 0
python3 - <<'PY'
import zlib
a=open('/tmp/chip_check.bin','rb').read(); b=open('/tmp/chip_v42.bin','rb').read()
print(format(zlib.crc32(a)&0xffffffff,'08X'), sum(1 for x,y in zip(a,b) if x!=y))
PY
# esperado: 51D96FAA e 0
```

CRC igual + 0 bytes diferentes é a única prova de que o fonte voltou ao estado entregue.
