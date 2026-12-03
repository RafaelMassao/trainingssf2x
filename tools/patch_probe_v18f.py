#!/usr/bin/env python3
# V18f: atualiza a sonda do ghost para a semantica nova (sem XOR 0x03) e passa a
# medir as duas coisas que o usuario cobrou: idle gravado = 0x00 (neutro) e o lado
# para onde o boneco anda quando o P1 segura DIREITA durante a gravacao.
import io, sys

def patch(path, pairs):
    s = io.open(path, encoding='utf-8').read()
    for old, new in pairs:
        if s.count(old) != 1:
            sys.exit("FALHOU (%dx) %s:\n%s" % (s.count(old), path, old[:120]))
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8').write(s)
    print("ok", path)

P = 'reversal_impl/mame_v18_ghost.lua'
patch(P, [
 ("local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end",
  "local H = {}\n"
  "local function hold(k, v) if k then H[k] = v and true or false\n"
  "  if v then k:set_value(1) else k:clear_value() end end end"),
 ("local last_pos, trans = -1, 0",
  "local n_idle, n_idle_bad, n_x2_right, n_x2_left, last_x2_r = 0, 0, 0, 0, -1\n"
  "local KEYS = {P1R, P1L, P1D, P1U, P1LP, P1MP, P1HP, P1LK, P1MK, P1HK}\n"
  "local function all_idle() for _, k in ipairs(KEYS) do if H[k] then return false end end return true end\n"
  "local last_pos, trans = -1, 0"),
 ("""      local s0 = face == 1 and swap(pv0) or pv0
      local e0 = xor3(s0)""",
  """      local s0 = face == 1 and swap(pv0) or pv0
      -- V18f: sem o eori.b #0x03 no gravador, a amostra e so o espelho.
      local e0 = s0
      -- idle do manche => byte gravado tem de ser 0x00 (senao o boneco anda sozinho)
      if all_idle() then
        n_idle = n_idle + 1
        if b0 ~= 0 or b1 ~= 0 then n_idle_bad = n_idle_bad + 1 end
      end
      -- direcao pedida no item 3: direita no meu manche => x2 cresce (para tras)
      local x2now = w(P2 + 6)
      if H[P1R] and last_x2_r >= 0 then
        local d2 = x2now - last_x2_r
        if d2 > 0 then n_x2_right = n_x2_right + 1 elseif d2 < 0 then n_x2_left = n_x2_left + 1 end
      end
      last_x2_r = x2now"""),
 ("    local ok = rec_seen and play_started and nrec > 120 and gp >= 0.9",
  "    local ok = n_idle >= 20 and n_idle_bad == 0 and n_x2_right >= 6 and n_x2_right > n_x2_left * 2\n"
  "      and rec_seen and play_started and nrec > 120 and gp >= 0.9"),
 ("""    io.write(string.format('V18G %s DETALHE amostras_tocadas=%d bruto=%.2f %s\\n', MODE, trans, rp, hkp))""",
  """    io.write(string.format('V18G %s DETALHE amostras_tocadas=%d bruto=%.2f %s\\n', MODE, trans, rp, hkp))
    io.write(string.format('V18G %s NEUTRO idle=%d idle_ruim=%d x2_direita=%d x2_esquerda=%d\\n',
      MODE, n_idle, n_idle_bad, n_x2_right, n_x2_left))"""),
])
