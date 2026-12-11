#!/bin/bash
# Monta a arvore publica do projeto (fontes 68k, builders, cintos MAME/Lua, docs e logs).
#
# Regra inegociavel: NENHUM dado de ROM da Capcom sai daqui. Nada de .10/.03c/.04a,
# .zip de romset, .bin de imagem de CPU, .npy de azulejos, video ou config de emulador.
# O que se publica e o codigo que nos escrevemos + os registros de medicao.
#
# Uso: bash tools/make_repo_snapshot.sh [DIR_SAIDA]
set -e
SRC=/home/ubuntu/work/ssf2x_analysis
DST=${1:-$SRC/repo_trainingssf2x}
cd "$SRC"

# A arvore e regenerada do zero, mas O .git precisa sobreviver (senão cada snapshot
# apaga a historia e vira um repositorio novo).  Guardamos fora e devolvemos no fim.
if [ -d "$DST/.git" ]; then
  rm -rf /tmp/repo_git_keep
  mv "$DST/.git" /tmp/repo_git_keep
  echo ".git preservado em /tmp/repo_git_keep"
fi
rm -rf "$DST"
mkdir -p "$DST"/{src/asm/modules,src/asm/lineage,src/asm/helpers,build,test/mame,test/measure,docs/qa,docs/evidence,data,scripts}

# ---- 1. modulos 68k que sao a fonte viva do modo de treino ------------------
cp tools/v21_hud_stun.inc tools/v37_boxes.inc tools/ghost_v18.inc \
   tools/rev_engine_v11.inc tools/rev_catalog_v11.inc "$DST/src/asm/modules/"
for f in tools/*.inc; do
  case "$f" in
    */v21_hud_stun.inc|*/v37_boxes.inc|*/ghost_v18.inc|*/rev_engine_v11.inc|*/rev_catalog_v11.inc) ;;
    *) cp "$f" "$DST/src/asm/modules/" ;;
  esac
done

# ---- 2. linhagem do .s do wrapper (v2 -> v11), sem duplicatas --------------
for f in $(find prototypes/ssf2xjr1 -name "*.s" | sort); do
  v=$(echo "$f" | grep -oE "v[0-9]+[a-z]*" | head -1)
  [ -z "$v" ] && v=orig
  name=$(basename "$f" .s)
  out="$DST/src/asm/lineage/${name}__${v}.s"
  if [ -f "$out" ]; then out="$DST/src/asm/lineage/$(echo "$f" | tr '/' '_;').s"; fi
  cp "$f" "$out"
done
cp tools/avalaunch_v5_verified_helpers.s tools/v7_palette_reuse_helpers.s \
   tools/v7_fast_hud_helpers.s tools/v41_trim.s "$DST/src/asm/helpers/" 2>/dev/null || true

# ---- 3. builders e scripts de bancada -------------------------------------
cp tools/*.py "$DST/build/"
cp tools/*.sh "$DST/build/"
rm -rf "$DST/build/__pycache__"

# ---- 4. cintos de teste (Lua + medidores) ---------------------------------
cp reversal_impl/*.lua "$DST/test/mame/"
cp tools/*.lua "$DST/test/mame/" 2>/dev/null || true
cp tools/v43_flick.py reversal_impl/qa/v37/pens_v40.py "$DST/test/measure/" 2>/dev/null || true
find reversal_impl/qa -maxdepth 2 -name "*.py" -exec cp {} "$DST/test/measure/" \; 2>/dev/null || true

# ---- 5. documentacao -------------------------------------------------------
cp *.md "$DST/docs/"
cp reversal_impl/*.md "$DST/docs/"
cp reversal_base/*.md "$DST/docs/" 2>/dev/null || true
# CATALOGO_REVERSAL.json fica FORA: e derivado do script de treino de terceiro (POF).
for j in BASE_PLACA_CONFIRMADA.json CONTRATO_CONFIGURACAO.json LAYOUT_MENU_PROPOSTO.json; do
  cp "reversal_base/$j" "$DST/docs/" 2>/dev/null || true
done
cp reversal_feasibility/*.md "$DST/docs/" 2>/dev/null || true
cp user_training_reference/SSF2X_HEALTH_DIZZY_REVIEW.md "$DST/docs/" 2>/dev/null || true
cp hit_reaction_analysis/*.md "$DST/docs/" 2>/dev/null || true
cp hit_reaction_analysis/*.csv hit_reaction_analysis/*.json "$DST/data/" 2>/dev/null || true
cp prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked/PATCH_MANIFEST_V9.json "$DST/data/" 2>/dev/null || true
cp v6_gfx_analysis/one_pen_patterns.json "$DST/data/" 2>/dev/null || true
cp tools/*.md "$DST/docs/" 2>/dev/null || true

# logs de medicao (o caderno cita estes arquivos; sem eles a prova nao existe)
find reversal_impl/qa -name "*.log" -print0 2>/dev/null | while IFS= read -r -d '' f; do
  tag=$(echo "${f#reversal_impl/qa/}" | tr '/' '_' | sed 's/\.log$//;s/\.LOG$/.log/')
  cp "$f" "$DST/docs/qa/${tag}.log" 2>/dev/null || true
done

# ---- 6. evidencia visual (so as imagens que sustentam decisao) -------------
for f in vid/v43_painel_p01_v42topo.png vid/v43_painel_p06_v42topo.png \
         reversal_impl/qa/v37/fk_v43/s001.png reversal_impl/qa/v37/pb_v42/p02.png \
         reversal_impl/qa/v37/pb_v43/p02.png reversal_impl/qa/v37/dk_v43/*.png; do
  [ -f "$f" ] && cp "$f" "$DST/docs/evidence/$(echo "$f" | tr '/' '_')" 2>/dev/null || true
done
# evidencia do flicker do menu (mesmo indice de quadro, antes e depois do espelho)
for f in reversal_impl/qa/v37/mf_v42_quadros_ruins.png \
         reversal_impl/qa/v37/mf_v42/m001.png reversal_impl/qa/v37/mf2_v44fix/m001.png \
         reversal_impl/qa/v37/mf2_v44fix_montagem.png reversal_impl/qa/v37/mc2_v44fix_montagem.png \
         reversal_impl/qa/v37/ms_R1_91.png reversal_impl/qa/v37/ms_R1_80.png; do
  [ -f "$f" ] && cp "$f" "$DST/docs/evidence/$(basename "$f")" 2>/dev/null || true
done

# ---- 7. manifest de checksums (substitui enviar a ROM) --------------------
python3 - "$DST" <<'PY'
import zlib, hashlib, pathlib, sys, json
dst = pathlib.Path(sys.argv[1])
root = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
roms = ['delivery/v44_rom10_menu_espelhado/ssf2xjdi_training.10',
        'delivery/v42_rom10_painel_espelhado/ssf2xjdi_training.10',
        'delivery/v42_rom10_painel_espelhado/sfxjd.03c',
        'delivery/v42_rom10_painel_espelhado/sfxjd.04a',
        'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10',
        'delivery/avalaunch_v11_reversal_pilot/sfxjd.03c',
        'delivery/avalaunch_v11_reversal_pilot/sfxjd.04a']
out = []
for r in roms:
    p = root / r
    if not p.exists():
        continue
    d = p.read_bytes()
    out.append(dict(arquivo=p.name, local=str(r), bytes=len(d),
                    crc32=format(zlib.crc32(d) & 0xffffffff, '08X'),
                    md5=hashlib.md5(d).hexdigest()))
(dst / 'data' / 'rom_checksums.json').write_text(json.dumps(out, indent=2, ensure_ascii=False))
linhas = ['# Checksums das ROMs da entrega (os binarios NAO vao para o repositorio)']
for o in out:
    linhas.append(f"{o['crc32']}  md5={o['md5']}  {o['bytes']:>7}  {o['local']}")
(dst / 'data' / 'CRC32.txt').write_text('\n'.join(linhas) + '\n')
print('roms catalogadas:', len(out))
PY

cp tools/make_repo_snapshot.sh "$DST/scripts/" 2>/dev/null || true
# README/CHANGELOG vivem na raiz do laboratorio (a arvore e regenerada do zero a cada
# snapshot; sem esta copia eles seriam destruidos junto).
cp "$SRC/README.md" "$SRC/CHANGELOG.md" "$DST/" 2>/dev/null || true
rm -f "$DST/docs/CHANGELOG.md"   # docs/README.md e o INDICE, vem de docs_publicas
# manuais que moram SO no repositorio (ARQUITETURA/INSTALACAO/VALIDACAO/BUILD/ROADMAP...)
for f in docs_publicas/*.md; do
  [ -f "$f" ] && cp "$f" "$DST/docs/$(basename "$f")"
done
[ -f /tmp/repo_git_keep ] || [ -d /tmp/repo_git_keep ] && mv /tmp/repo_git_keep "$DST/.git"
# instrucao de instalacao de cada entrega (sem binario de ROM)
# instrucao de instalacao de cada entrega (sem binario de ROM)
mkdir -p "$DST/docs/delivery"
for d in delivery/*/; do
  [ -f "$d/README.md" ] && cp "$d/README.md" "$DST/docs/delivery/$(basename "$d").md"
done
# 2026-12-11: a arvore e regenerada do zero, entao o que so existe no repositorio
# morre no snapshot seguinte.  O snapshot anterior apagou docs/V91_CAIXAS_ZERO.md,
# docs/delivery/v91/* e as fotos da rodada real.  Cinto: caderno do workdir, texto
# e imagem de cada entrega (os BINARIOS de ROM continuam fora, por definicao).
cp docs/*.md "$DST/docs/" 2>/dev/null || true
for d in delivery/*/; do
  n=$(basename "$d")
  for f in "$d"*.txt "$d"*.md "$d"*.png "$d"*.json; do
    [ -f "$f" ] && cp "$f" "$DST/docs/delivery/${n}__$(basename "$f")" 2>/dev/null || true
  done
  for f in "$d"evidence/*; do
    [ -f "$f" ] && cp "$f" "$DST/docs/delivery/${n}_evid_$(basename "$f")" 2>/dev/null || true
  done
done
for f in docs/evidence/*; do
  [ -f "$f" ] && cp "$f" "$DST/docs/evidence/$(basename "$f")" 2>/dev/null || true
done

echo "=== arvore montada ==="
du -sh "$DST"
find "$DST" -type f | wc -l
for d in src/asm/modules src/asm/lineage src/asm/helpers build test/mame test/measure docs docs/qa docs/evidence data scripts; do
  printf "%-18s %5s arquivos  %6s\n" "$d" "$(find "$DST/$d" -type f | wc -l)" "$(du -sh "$DST/$d" 2>/dev/null | cut -f1)"
done
