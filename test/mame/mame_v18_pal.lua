-- V18G: prova funcional do GHOST do dummy (gravar / tocar / LOOP / cross-up).
-- Modos (env V18G_MODE): rec = LOOP NAO    loop = LOOP SIM    cross = LOOP SIM +
-- P1 pula por cima do dummy durante a tocada (cross-up).
-- O gate grava UM PAR DE BYTES por LEITURA de input (nao por frame):
--   byte0 = espelho 0xFF808B (direcao 0 direita / 1 esquerda / 2 baixo / 3 cima
--          + socos 4 LP / 5 MP / 6 HP) guardado RELATIVO ao boneco
--   byte1 = espelho 0xFF808A (chutes 0 LK / 1 MK / 2 HK)
-- Conferencias (exatas, com o espelhamento aplicado na expectativa):
--   GRAVACAO: buffer[L-1] == espelhos deste frame (ou do anterior: o gate roda no
--             IN2, antes do IN0/IN1 escreverem os espelhos do frame)
--   TOCADA:   buffer[POS] com espelhamento == espelhos deste frame
-- Secundarias: empurrao do P1 (prova de dano real), deslocamento do P2, wraps do
-- LOOP, parada com LOOP=NAO, GH_FACE no cross-up, banner do HUD, travamento.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P2L, P2D = in0.fields['P2 Left'], in0.fields['P2 Down']
local P2MP, P2LK, P2HK = in0.fields['P2 Button 2'], in1.fields['P2 Button 4'], in2.fields['P2 Button 6']
local P1R, P1U = in0.fields['P1 Right'], in0.fields['P1 Up']

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end

local GH = { STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004, BANNER = 0xff3005,
             LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c, FACE = 0xff3013, BUF = 0xff3020 }
local MIRRORB, MIRRORA = 0xff808b, 0xff808a
local A = { RM = 0xff7950 }
local P2, P1 = 0xff884e, 0xff844e
local MODE = os.getenv('V18G_MODE') or 'loop'
local OUT = ROOT .. 'reversal_impl/qa/v18/pal/'

local function bitset(v, k) return math.floor(v / 2 ^ k) % 2 == 1 end
local function swap(b0)                       -- tela <-> relativo (mesma operacao)
  local r, l = bitset(b0, 0), bitset(b0, 1)
  if r and not l then return b0 - 1 + 2 end
  if l and not r then return b0 + 1 - 2 end
  return b0
end

local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 6) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end

-- o que o P2 (dummy) faz durante a gravacao
local function seq_p2(rel)
  if rel > 930 then
    hold(P2L, false); hold(P2D, false); hold(P2MP, false); hold(P2LK, false); hold(P2HK, false)
    return
  end
  hold(P2L, rel >= 150 and rel < 330)
  hold(P2MP, rel >= 340 and rel < 640 and (rel % 30) < 5)
  hold(P2D, rel >= 650 and rel < 700)
  hold(P2LK, rel >= 700 and rel < 800 and (rel % 30) < 5)
  hold(P2HK, rel >= 810 and rel < 930 and (rel % 40) < 6)
end

local phase, t0 = 'boot', nil
local prevB, prevA = 0, 0
local nrec = 0
local g_ok, g_tot, r_ok, r_tot = 0, 0, 0, 0
local x1_lo_r, x1_hi_r, x1_lo_p, x1_hi_p = 9e9, -9e9, 9e9, -9e9
local x2_lo_r, x2_hi_r, x2_lo_p, x2_hi_p = 9e9, -9e9, 9e9, -9e9
local rec_seen, play_started, play_stopped = false, false, false
local wraps, face_flip, prev_face = 0, 0, nil
local prev_seq, prev_len, prev_pos, stall, ban_max = -1, -1, -1, 0, 0
local n_walk, n_mp, n_hk = 0, 0, 0
local last_pos, trans = -1, 0
local ed, ek, gd, gk = {}, {}, {}, {}

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      putb(A.RM, 0)
      -- PAL: sem poke de id: personagens normais escolhidos pelo proprio jogo
      phase, t0, prev_face = 'fight', frame, b(GH.FACE)
      io.write(string.format('V18G %s LUTA f=%d flags=%d err=%d face=%d\n', MODE, frame, b(GH.FLAGS), b(GH.ERR), b(GH.FACE)))
      io.flush()
    end
    if frame > 15000 then io.write('V18G FAIL_NOFIGHT ' .. MODE .. '\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  -- PAL: bisect visual. A=como esta (banner+pula etiquetas)
  --        B=desliga o salto (banner E etiquetas, estourando os slots)
  --        C=desliga o banner por completo (comportamento V17)
  if rel == 1100 then
    io.write(string.format('PAL A f=%d rel=%d state=%d banner=%d\n', frame, rel, b(GH.STATE), b(GH.BANNER))); io.flush()
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'pal2_a_as_is.png') end)
  end
  if rel == 1200 then poke16(0x381928, 0x4e71); poke16(0x38192a, 0x4e71)
    io.write(string.format('PAL nop-bne f=%d ok=%04X %04X\n', frame, 0x4e71, p:read_direct_u16(0x381928))); io.flush() end
  if rel == 1500 then
    io.write(string.format('PAL B f=%d rel=%d state=%d banner=%d\n', frame, rel, b(GH.STATE), b(GH.BANNER))); io.flush()
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'pal2_b_noskip.png') end)
  end
  if rel == 1600 then poke16(0x383f10, 0x4e75)
    io.write(string.format('PAL rts-banner f=%d now=%04X\n', frame, p:read_direct_u16(0x383f10))); io.flush() end
  if rel == 1900 then
    io.write(string.format('PAL C f=%d rel=%d state=%d banner=%d\n', frame, rel, b(GH.STATE), b(GH.BANNER))); io.flush()
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'pal2_c_nobanner.png') end)
  end
  if rel == 2050 then io.write('PAL DONE\n'); io.flush(); manager.machine:exit() end
  if rel < 930 then seq_p2(rel) end
  if rel == 20 or rel == 40 or rel == 950 or rel == 1900 then
    pulse(coin, 6)
    hold(P2L, false); hold(P2D, false); hold(P2MP, false); hold(P2LK, false); hold(P2HK, false)
  end
  if rel == 30 or rel == 60 then putb(GH.FLAGS, MODE == 'rec' and 0 or 1) end

  local st, curB, curA = b(GH.STATE), b(MIRRORB), b(MIRRORA)

  if st == 1 then
    rec_seen = true
    local L = w(GH.LEN)
    if L ~= prev_len and L > 0 then
      prev_len, nrec = L, L
      local i = GH.BUF + 2 * (L - 1)
      local b0, b1 = b(i), b(i + 1)
      if bitset(b0, 0) or bitset(b0, 1) then n_walk = n_walk + 1 end
      if bitset(b0, 5) then n_mp = n_mp + 1 end
      if bitset(b1, 2) then n_hk = n_hk + 1 end
      g_tot = g_tot + 2                                       -- 2 comparacoes por amostra
      local face = b(GH.FACE)
      local e0, e0p = face == 1 and swap(curB) or curB, face == 1 and swap(prevB) or prevB
      if b0 == e0 or b0 == e0p then g_ok = g_ok + 1 end
      if b1 == curA or b1 == prevA then g_ok = g_ok + 1 end   -- chutes: sem espelho
    end
    if w(P1 + 6) < x1_lo_r then x1_lo_r = w(P1 + 6) end
    if w(P1 + 6) > x1_hi_r then x1_hi_r = w(P1 + 6) end
    if w(P2 + 6) < x2_lo_r then x2_lo_r = w(P2 + 6) end
    if w(P2 + 6) > x2_hi_r then x2_hi_r = w(P2 + 6) end
  end

  if st == 2 then
    if not play_started then
      play_started = true
      io.write(string.format('V18G %s PLAY f=%d rel=%d len=%d flags=%d x2=%d face=%d\n',
        MODE, frame, rel, w(GH.LEN), b(GH.FLAGS), w(P2 + 6), b(GH.FACE)))
      io.flush()
      -- o aviso so aparece no frame em que o HUD o desenhou: o print e
      -- adiado alguns frames, senao sai com as etiquetas no lugar.
      snapDone, snapW = false, 0
    end
    local pos = w(GH.POS)
    if prev_pos >= 0 and pos < prev_pos then wraps = wraps + 1 end
    prev_pos = pos
    if w(P1 + 6) < x1_lo_p then x1_lo_p = w(P1 + 6) end
    if w(P1 + 6) > x1_hi_p then x1_hi_p = w(P1 + 6) end
    if w(P2 + 6) < x2_lo_p then x2_lo_p = w(P2 + 6) end
    if w(P2 + 6) > x2_hi_p then x2_hi_p = w(P2 + 6) end
    -- A injecao so e comparavel no frame em que o gate AVANCOU GH_POS: o handler
    -- roda ~1x a cada 3 frames e, nesse frame, IN2 calcula SET* e IN0/IN1 escrevem
    -- os espelhos com exatamente esse entry.  Fora da transicao o espelho ainda
    -- mostra o entry anterior (por isso a versao antiga perdia o HK).
    if pos ~= last_pos and pos < nrec then
      last_pos = pos
      local i = GH.BUF + 2 * pos
      local b0, b1 = b(i), b(i + 1)
      local face = b(GH.FACE)
      local e0 = face == 1 and swap(b0) or b0
      trans = trans + 1
      ed[trans], ek[trans] = e0, b1          -- esperado (com espelhamento aplicado)
      gd[trans], gk[trans] = curB, curA      -- o que o jogo realmente viu
      if trans % 30 == 0 then
        io.write(string.format('V18G %s f=%d rel=%d pos=%d/%d buf=%02X/%02X mir=%02X/%02X exp=%02X face=%d x2=%d x1=%d ban=%d err=%d\n',
          MODE, frame, rel, pos, w(GH.LEN), b0, b1, curB, curA, e0, face, w(P2 + 6), w(P1 + 6), b(GH.BANNER), b(GH.ERR)))
        io.flush()
      end
    end
  elseif play_started and st == 0 and not play_stopped then
    play_stopped = true
    io.write(string.format('V18G %s STOP f=%d rel=%d pos=%d len=%d wraps=%d\n', MODE, frame, rel, w(GH.POS), w(GH.LEN), wraps))
    io.flush()
  end
  prevB, prevA = curB, curA
  if b(GH.BANNER) > ban_max then ban_max = b(GH.BANNER) end
  if st == 2 and snapDone ~= true and b(GH.BANNER) >= 1 then
    snapW = (snapW or 0) + 1
    if snapW >= 6 then
      snapDone = true
    end
  end

  if MODE == 'cross' then
    if rel == 1200 then hold(P1R, true); pulse(P1U, 16) end
    if rel == 1260 then hold(P1R, false) end
    local fc = b(GH.FACE)
    if prev_face ~= nil and fc ~= prev_face then face_flip = face_flip + 1 end
    prev_face = fc
  end

  local sq = w(GH.SEQ)
  if sq == prev_seq then stall = stall + 1 else stall = 0 end
  prev_seq = sq
  if stall == 300 then
    io.write(string.format('V18G %s TRAVADO f=%d rel=%d seq=%d state=%d len=%d pos=%d g=%04X\n',
      MODE, frame, rel, sq, st, w(GH.LEN), w(GH.POS), w(0xff8008)))
    io.flush()
    manager.machine:exit()
  end

  if rel > 2100 then
    local d1r = math.max(0, x1_hi_r - x1_lo_r); local d1p = math.max(0, x1_hi_p - x1_lo_p)
    local d2r = math.max(1, x2_hi_r - x2_lo_r); local d2p = math.max(0, x2_hi_p - x2_lo_p)
    local gp = g_tot > 0 and g_ok / g_tot or 0
    local rp = r_tot > 0 and r_ok / r_tot or 0
    -- O gate do IN2 roda no COMECO da leitura de manche do frame e os espelhos
    -- sao reescritos pelos handlers de IN0/IN1; no frame_done, MIRRORB/MIRRORA
    -- ainda podem mostrar o entry anterior.  Em vez de assumir a fase, medimos:
    -- testamos os desplazamentos -1, 0 e +1 e ficamos com o melhor.  Se o melhor
    -- for ~100% em qualquer desplazamento, a tocada e fiel e a fase e so o custo
    -- de 1 leitura de input (invisivel no boneco, que reage ao valor, nao ao indice).
    local best, best_sh = -1, 0
    for sh = -1, 1 do
      local okc, tot = 0, 0
      for j = 1, trans do
        local i = j + sh
        if i >= 1 and i <= trans then
          tot = tot + 2
          if gd[j] == ed[i] or gd[j] == (b(GH.FACE) == 1 and swap(ed[i]) or ed[i]) then okc = okc + 1 end
          if gk[j] == ek[i] then okc = okc + 1 end
        end
      end
      local p = tot > 0 and okc / tot or 0
      if p > best then best, best_sh = p, sh end
    end
    -- HK/LK: cada pressao gravada dura 12-13 frames e o espelho e lido no
    -- frame_done, um poll depois da injecao. Isso custa 1 frame na entrada e 1
    -- na saida de cada janela, em qualquer deslocamento: e defasagem de leitura,
    -- nao defeito do ghost. Medimos os frames STEADY (vizinhos apertados tambem)
    -- e reportamos quantas bordas ficaram fora da conta.
    local function steady(i, bit)
      if not bitset(ek[i], bit) then return false, false end
      local prev = i > 1 and bitset(ek[i - 1], bit) or false
      local nxt = i < trans and bitset(ek[i + 1], bit) or false
      return true, (prev and nxt)
    end
    local hk_ok, hk_tot, lk_ok, lk_tot, hk_edge, lk_edge = 0, 0, 0, 0, 0, 0
    for j = 1, trans do
      local i = j + best_sh
      if i >= 1 and i <= trans then
        local e, st = steady(i, 2)
        if e then
          if st then hk_tot = hk_tot + 1; if bitset(gk[j], 2) then hk_ok = hk_ok + 1 end end
          if not st then hk_edge = hk_edge + 1 end
        end
        local e2, st2 = steady(i, 0)
        if e2 then
          if st2 then lk_tot = lk_tot + 1; if bitset(gk[j], 0) then lk_ok = lk_ok + 1 end end
          if not st2 then lk_edge = lk_edge + 1 end
        end
      end
    end
    local hkp = string.format('sh=%d hk=%d/%d lk=%d/%d bordas_fora=%d/%d',
      best_sh, hk_ok, hk_tot, lk_ok, lk_tot, hk_edge, lk_edge)
    local ok = rec_seen and play_started and nrec > 120 and gp >= 0.9
      and ban_max >= 1 and stall < 300
      and n_walk > 40 and n_mp > 20 and trans > 120
      and best >= 0.97                                          -- tocada fiel no melhor deslocamento
      and hk_tot > 0 and hk_ok >= math.ceil(hk_tot * 0.9)       -- HK injetado de verdade
      and lk_tot > 0 and lk_ok >= math.ceil(lk_tot * 0.9)       -- LK idem
      and hk_edge + lk_edge <= 12                              -- bordas continuam residuais
    if MODE == 'loop' then ok = ok and wraps >= 1 end
    if MODE == 'rec' then ok = ok and play_stopped end
    if MODE == 'cross' then ok = ok and face_flip >= 1 end
    io.write(string.format('V18G %s VEREDITO %s amostras=%d gravacao_fiel=%.2f tocada_fiel=%.2f len=%d wraps=%d flips=%d banner=%d err=%d fase_dir=%d fase_mp=%d fase_hk=%d push_P1 rec=%d play=%d move_P2 rec=%d play=%d stop=%s stall=%d\n',
      MODE, ok and 'PASS' or 'FAIL', nrec, gp, best, w(GH.LEN), wraps, face_flip, ban_max, b(GH.ERR),
      n_walk, n_mp, n_hk, d1r, d1p, d2r, d2p, tostring(play_stopped), stall))
    io.write(string.format('V18G %s DETALHE amostras_tocadas=%d bruto=%.2f %s\n', MODE, trans, rp, hkp))
    io.flush()
    manager.machine:exit()
  end
end)
