-- V18 (v4): ghost do dummy, sobre a sequencia COMPROVADA da bateria V12.
--  A) chega na luta 2P (moedas 1100/1120, s1 1160, s2 1240, confirmacao do P2 2900)
--     com o motor de reversal DESLIGADO e a trava de DIRECAO zerada;
--  B) dentro da luta, prensa de controles do P2 com DIFERENCA de 64 KB (seguro X
--     solto) para localizar os espelhos de input;
--  C) derivacao de a5 e leitura dos espelhos secundarios;
--  D) PROVA DE REPRODUCAO: anda/chuta/soca o dummy apenas escrevendo nos espelhos.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local BASE, END_ = 0xff0000, 0x1000000
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(CHIP, 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
io.write('V18X payload_carregado bytes=' .. tostring(#_raw) .. '\n')
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local REV_MODE, DIR_MODE, DIR_WORD = 0xff7950, 0xff7f34, 0xff7f36
local P2OBJ, P1OBJ = 0xff884e, 0xff844e

local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end
local P2FIELDS = { { in0, 'P2 Right' }, { in0, 'P2 Left' }, { in0, 'P2 Up' }, { in0, 'P2 Down' },
  { in0, 'P2 Button 1' }, { in0, 'P2 Button 2' }, { in0, 'P2 Button 3' },
  { in1, 'P2 Button 4' }, { in1, 'P2 Button 5' }, { in2, 'P2 Button 6' } }
local function release_p2()
  for _, e in ipairs(P2FIELDS) do hold(e[1].fields[e[2]], false) end
end

local snapA, snapB = {}, {}
local function snapshot(t)
  for i = 0, 32767 do t[i] = p:read_u16(BASE + i * 2) end
end
local function diff(v)
  local hits, ndiff = {}, 0
  for i = 0, 32767 do
    local ha, la = snapA[i] // 256, snapA[i] % 256
    local hb, lb = snapB[i] // 256, snapB[i] % 256
    if ha ~= hb or la ~= lb then ndiff = ndiff + 1 end
    if ha == v and hb == 0 then hits[#hits + 1] = BASE + i * 2 end
    if la == v and lb == 0 then hits[#hits + 1] = BASE + i * 2 + 1 end
  end
  return hits, ndiff * 2
end
local function hexlist(h, n)
  local o = {}
  for k = 1, math.min(n or 12, #h) do o[k] = string.format('%06X', h[k]) end
  return table.concat(o, ' ')
end
local function secs()
  local s = tostring(manager.machine.time)
  local ip, fp = s:match('^(%d+)%.([%d,]+)')
  if not ip then return nil end
  return tonumber(ip) + (tonumber((fp:gsub(',', ''))) or 0) / 1e9
end

local phase, pstart, t0, f0, x0, a5 = 'boot', 0, nil, 0, nil, nil
local tests = {
  { port = in0, n = 'P2 Button 1', v = 0x10, lab = 'P2_LP', off = 139 },
  { port = in0, n = 'P2 Button 3', v = 0x40, lab = 'P2_HP', off = 139 },
  { port = in0, n = 'P2 Right',    v = 0x01, lab = 'P2_DIR', off = 139 },
  { port = in1, n = 'P2 Button 4', v = 0x01, lab = 'P2_LK', off = 138 },
  { port = in2, n = 'P2 Button 6', v = 0x04, lab = 'P2_HK', off = 138 },
  { port = in0, n = 'P1 Button 1', v = 0x10, lab = 'P1_LP', off = 135 },
}
local ti, tst_at = 1, nil

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if frame % 300 == 0 and frame > 1200 and frame < 7000 then
      print(string.format('V18G boot f=%d global=%04X p1char=%02X p2char=%02X', frame, w(0xff8008),
        b(0xff87df), b(0xff8bdf)))
    end
    if w(0xff8008) == 0x0a and frame > 3200 then
      putb(REV_MODE, 0); putb(DIR_MODE, 0); putb(0xff7951, 0)
      print(string.format('V18G LUTA frame=%d p1char=%02X p2char=%02X p2state=%02X p2x=%d p1x=%d',
        frame, b(0xff87df), b(0xff8bdf), b(P2OBJ + 3), w(P2OBJ + 6), w(P1OBJ + 6)))
      t0, f0 = secs(), frame
      phase = 'press'; tst_at = frame
    end
    if frame > 12000 then print('V18G FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end

  if phase == 'press' then
    local rel = frame - tst_at
    local t = tests[ti]
    if t then
      local base = (ti - 1) * 40
      if rel == base then release_p2(); hold(t.port.fields[t.n], true) end
      if rel == base + 8 then snapshot(snapA) end
      if rel == base + 9 then hold(t.port.fields[t.n], false) end
      if rel == base + 16 then
        snapshot(snapB)
        local hits, nd = diff(t.v)
        print(string.format('V18G prensa %-7s esperado=%02X bytes_diff=%d candidatos=%d [%s]',
          t.lab, t.v, nd, #hits, hexlist(hits)))
        t.hits = hits
      end
      if rel == base + 20 then ti = ti + 1 end
      return
    end
    -- cruzamento por grupo de offset
    local function common(idxs)
      local set, out = {}, {}
      for _, i in ipairs(idxs) do
        for _, a in ipairs(tests[i].hits or {}) do set[a] = (set[a] or 0) + 1 end
      end
      for a, n in pairs(set) do if n == #idxs then out[#out + 1] = a end end
      table.sort(out)
      return out
    end
    local main = common({ 1, 2, 3 })
    local kick = common({ 4, 5 })
    print('V18G P2 main (seguro+socos): [' .. hexlist(main) .. ']')
    print('V18G P2 chutes: [' .. hexlist(kick) .. ']')
    print('V18G P1 main: [' .. hexlist(common({ 6 })) .. ']')
    if a5 == nil then a5 = 0xff8000 end   -- MEDIDO: prensas HP/DIR/LK/HK/P1 coincidem
    if #main > 0 then
      a5 = main[1] - 139
      print(string.format('V18G a5=%06X | chutes_p2=%s main_p2=%s prev_ch=%s prev_main=%s esp2_p2=%06X',
        a5, kick[1] and string.format('%06X', kick[1]) or '?', string.format('%06X', main[1]),
        a5 and string.format('%06X', a5 + 140) or '?', a5 and string.format('%06X', a5 + 141) or '?',
        a5 + 0xBE0))
    else
      print('V18G intersecao vazia; usando a5 medido 0xFF8000')
      a5 = 0xff8000
    end
    phase = 'proof'; pstart = frame
    return
  end

  if phase == 'proof' and a5 then
    local rel = frame - pstart
    if rel == 60 then
      x0 = w(P2OBJ + 6)
      print(string.format('V18G baseline f=%d x=%d main=%02X ch=%02X prev=%02X/%02X esp2=%02X/%02X',
        frame, x0, b(a5 + 139), b(a5 + 138), b(a5 + 141), b(a5 + 140), b(a5 + 0xBE1), b(a5 + 0xBE0)))
    end
    if rel >= 90 and rel < 150 then putb(a5 + 139, 0x01) end
    if rel == 152 then
      print(string.format('V18G ESCREVI_DIR_60f x=%d dx=%d (se dx!=0 a reproducao por escrita funciona)',
        w(P2OBJ + 6), w(P2OBJ + 6) - x0))
    end
    if rel >= 200 and rel < 212 then putb(a5 + 138, 0x01) end
    if rel >= 200 and rel < 250 and rel % 3 == 0 then
      print(string.format('V18G ESCREVI_LK rel=%d st=%02X sub=%02X ch=%02X prev=%02X',
        rel, b(P2OBJ + 3), b(P2OBJ + 4), b(a5 + 138), b(a5 + 140)))
    end
    if rel >= 300 and rel < 312 then putb(a5 + 139, 0x40) end
    if rel >= 300 and rel < 350 and rel % 3 == 0 then
      print(string.format('V18G ESCREVI_HP rel=%d st=%02X sub=%02X main=%02X prev=%02X',
        rel, b(P2OBJ + 3), b(P2OBJ + 4), b(a5 + 139), b(a5 + 141)))
    end
    if rel == 400 then
      local el, nf = secs() - t0, frame - f0
      if el and el > 0 then
        print(string.format('V18G FPS=%.4f Hz frame=%.3f ms em %d frames', nf / el, el / nf * 1000, nf))
      end
      print('V18G FIM'); manager.machine:exit()
    end
    return
  end

  if phase == 'proof' then
    if frame - pstart > 60 then print('V18G sem a5: terminando'); manager.machine:exit() end
  end
end)
