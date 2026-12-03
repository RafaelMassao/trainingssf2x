-- V17: prova de menu dos itens 2, 3 e 4 do usuario.
--   item 2: o cursor nao da volta na ultima linha (V18: FIXO teto=6, ALEAT teto=7)
--   item 3: FRENTE avanca e TRAS volta para o MESMO valor (GOLPE e FORCA)
--   item 4 (V18g): no FIXO a linha FORCA lista exatamente as forcas permitidas pela
--   candidata. Golpe comum/especial = FRACO/MEDIO/FORTE (pedido explicito do usuario
--   no item 'alguns golpes so tem medio e fraco'); AGARRAO (tipo 1 no catalogo em
--   REV2_TBLBASE, 12 bytes/entrada, tipo em +11) = so MEDIO/FORTE. A mascara (+2) nao
--   limita essa linha: ela so existe porque golpes de forca unica, como o CRAZY KEN
--   do Ken, viram tres candidatas diferentes no catalogo.
-- Posicionar o cursor usa poke (bancada); os passos em si sao teclas reais.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V17M_OUT') or (ROOT .. 'reversal_impl/qa/v17/menu/')
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function d32(a) return p:read_u32(a) end
local function putb(a, v) p:write_u8(a, v) end

local MENU_OPEN, MENU_SEL, MENU_TAB = 0xff7f07, 0xff7f08, 0xff7f12
local REV_MODE = 0xff7950
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_STRNOW, R2_FMODE, R2_POOL, R2_TBLBASE =
  0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7acb, 0xff7acf, 0xff7ace, 0xff7ad0
local FRC = { [0] = 'FRACO', [2] = 'MEDIO', [4] = 'FORTE' }

-- Forcas permitidas por uma candidata, a partir da mascara do catalogo.
-- Bit v da mascara = forca v liberada (0=FRACO, 2=MEDIO, 4=FORTE).
local function allowed(mask)
  local t = {}
  for _, v in ipairs({ 0, 2, 4 }) do
    if math.floor(mask / 2 ^ v) % 2 == 1 then t[#t + 1] = v end
  end
  return t
end

-- Passo do ciclo de forcas: anda na direcao e enrola nas pontas.
local function fstep(list, cur, dir)
  local n, pos = #list, 0
  for k = 1, n do if list[k] == cur then pos = k end end
  if pos == 0 then
    if dir > 0 then
      for k = 1, n do if list[k] > cur then return list[k] end end
      return list[n]
    end
    for k = n, 1, -1 do if list[k] < cur then return list[k] end end
    return list[1]
  end
  return list[(pos - 1 + dir) % n + 1]
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local p1d, p1u, p1r, p1l = f1('P1 Down'), f1('P1 Up'), f1('P1 Right'), f1('P1 Left')
local b1, b3 = f1('P1 Button 1'), f1('P1 Button 3')
local start = in2.fields['1 Player Start']
local function fp(n) return in0.fields['P2 ' .. n] end
local p2d, p2r = fp('Down'), fp('Right')

local frame, releases, snaps = 0, {}, 0
local function pulse(k, n)
  if not k then return end
  k:set_value(1)
  releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function snap(t)
  snaps = snaps + 1
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. string.format('%02d', snaps) .. '-' .. t .. '.png') end)
end

local res, nok = {}, 0
local function check(name, ok, detail)
  res[#res + 1] = string.format('  %-26s %s  %s', name, ok and 'OK' or 'ERRO', detail or '')
  print('V17M CHECK ' .. name .. ' = ' .. (ok and 'OK' or 'ERRO') .. '  ' .. (detail or ''))
  if ok then nok = nok + 1 end
  io.flush()
end

local prog, pi, wait, started = {}, 1, 0, false
local function act(fn, wd) prog[#prog + 1] = { fn = fn, w = wd or 16 } end
local function key(k) act(function() pulse(k, 4) end) end
local function shot(t) act(function() snap(t) end, 8) end
local function setp(a, v) act(function() putb(a, v) end, 4) end
local function logline(t) act(function()
  print(string.format('V17M OBS %-22s open=%d tab=%d sel=%d mode=%d golpe=%d forca=%d strnow=%d fmode=%d pool=%02X ncand=%d',
    t, b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(REV_MODE), b(R2_GOLPE), b(R2_FORCA), b(R2_STRNOW), b(R2_FMODE), b(R2_POOL), b(R2_NCAND)))
  io.flush()
end, 4) end

local function build()
  -- abre o menu e vai na aba DUMMY
  act(function()
    local f = start
    f:set_value(1)
    releases[#releases + 1] = { k = f, at = frame + 40 }
  end, 60)
  key(b3)                                   -- aba DUMMY
  logline('aba_dummy')

  -- ===== ITEM 2 (FIXO): teto = linha 5 =====
  setp(REV_MODE, 1)
  setp(MENU_SEL, 0)
  for _ = 1, 9 do key(p1d) end
  shot('2-fixo-teto')
  logline('fixo_depois_9_downs')
  act(function()
    local s = b(MENU_SEL)
    check('item2_FIXO_sem_volta', s == 6, 'sel=' .. s .. ' esperado=6 (7 linhas, sem voltar ao 0)')
  end, 4)

  -- ===== ITEM 2 (ALEAT): teto = linha 6 =====
  setp(REV_MODE, 2)
  setp(MENU_SEL, 0)
  for _ = 1, 12 do key(p1d) end
  shot('3-aleat-teto')
  logline('aleat_depois_12_downs')
  act(function()
    local s = b(MENU_SEL)
    check('item2_ALEAT_sem_volta', s == 7, 'sel=' .. s .. ' esperado=7 (8 linhas, sem voltar ao 0)')
  end, 4)

  -- ===== ITEM 3 (GOLPE): frente avanca, tras volta no mesmo valor =====
  setp(REV_MODE, 2)
  setp(MENU_SEL, 4)
  logline('golpe_inicio')
  local g = {}
  act(function() g[0] = b(R2_GOLPE) end, 4)
  key(p1r); act(function() g[1] = b(R2_GOLPE) end, 4)
  key(p1r); act(function() g[2] = b(R2_GOLPE) end, 4)
  key(p1r); act(function() g[3] = b(R2_GOLPE) end, 4)
  key(p1l); act(function() g[4] = b(R2_GOLPE) end, 4)
  key(p1l); act(function() g[5] = b(R2_GOLPE) end, 4)
  key(p1l); act(function() g[6] = b(R2_GOLPE) end, 4)
  shot('4-golpe-frente-tras')
  act(function()
    local ok = (g[4] == g[2] and g[5] == g[1] and g[6] == g[0] and g[3] ~= g[1])
    check('item3_GOLPE_volta_iguais', ok,
      string.format('frente[%d,%d,%d,%d] tras[%d,%d,%d]', g[0], g[1], g[2], g[3], g[4], g[5], g[6]))
  end, 4)

  -- ===== ITEM 3/4 (FORCA no FIXO): ciclo = mascara da candidata, e tras volta igual =====
  setp(REV_MODE, 1)
  setp(MENU_SEL, 5)
  local nc = b(R2_NCAND)
  local bad3, bad4, seqs = 0, 0, {}
  for i = 0, nc - 1 do
    setp(R2_GOLPE, i)
    setp(R2_FORCA, 0)
    local e = { g = i }
    seqs[#seqs + 1] = e
    act(function()
      local a = d32(R2_TBLBASE) + i * 12
      e.mask = b(a + 2)
      e.tipo = b(a + 11)
      -- regra de menu (V17 + V18g): agarrao nao lista FRACO, o resto lista as tres
      e.vals = (e.tipo == 1) and { 2, 4 } or { 0, 2, 4 }
      e.name = (string.format('%c%c%c%c%c%c%c%c', b(a + 3), b(a + 4), b(a + 5), b(a + 6),
        b(a + 7), b(a + 8), b(a + 9), b(a + 10))):gsub('%z.*$', ''):gsub('%s+$', '')
    end, 4)
    key(p1r); act(function() e.a = b(R2_FORCA); e.sn = b(R2_STRNOW) end, 4)
    key(p1r); act(function() e.b = b(R2_FORCA) end, 4)
    key(p1r); act(function() e.c = b(R2_FORCA) end, 4)
    key(p1l); act(function()
      e.d = b(R2_FORCA)
      local v = e.vals
      if #v == 0 then
        bad4 = bad4 + 1
        print(string.format('V17M FORCA_FIXO golpe=%d mask=%02X SEM FORCA LIBERADA', e.g, e.mask))
        return
      end
      local x1 = fstep(v, 0, 1)
      local x2 = fstep(v, x1, 1)
      local x3 = fstep(v, x2, 1)
      local x4 = fstep(v, x3, -1)
      -- item 4: nada fora da mascara pode aparecer e o ciclo tem de cobrir todas as forcas
      local vistos, fora = {}, 0
      for _, x in ipairs({ x1, x2, x3 }) do vistos[x] = true end
      local cobrindo = 0
      for _, x in ipairs(v) do if vistos[x] then cobrindo = cobrindo + 1 end end
      for _, k in ipairs({ 'a', 'b', 'c', 'd' }) do
        local dentro = false
        for _, x in ipairs(v) do if x == e[k] then dentro = true end end
        if not dentro then fora = fora + 1 end
      end
      if fora > 0 or cobrindo ~= #v then bad4 = bad4 + 1 end
      -- item 3: o passo para tras devolve exatamente o valor anterior
      if e.d ~= e.b or e.d ~= x4 then bad3 = bad3 + 1 end
      print(string.format(
        'V17M FORCA_FIXO golpe=%d %-12s mask=%02X tipo=%d vals=%s: 0 ->%d ->%d ->%d (tras ->%d) esperado=%d,%d,%d depois %d | forca_efetiva=%d',
        e.g, e.name or '?', e.mask, e.tipo, table.concat(v, '+'), e.a, e.b, e.c, e.d, x1, x2, x3, x4, e.sn))
    end, 4)
    key(p1l); key(p1l)
  end
  shot('5-fixo-forca-forte')
  act(function()
    check('item4_FORCA_tres_opcoes', bad4 == 0,
      string.format('candidatas_fora_da_regra=%d de %d (comum=3 forcas, AGARRAO=2)', bad4, nc))
  end, 4)
  act(function()
    check('item3_FORCA_volta_iguais', bad3 == 0,
      string.format('tras_sem_devolver_o_mesmo=%d de %d', bad3, nc))
  end, 4)

  -- ===== ITEM 3 (FORCA do ALEAT, linha 7 em diante do V18): frente/tras =====
  setp(REV_MODE, 2)
  setp(MENU_SEL, 7)
  setp(R2_FMODE, 0)
  local m = {}
  key(p1r); act(function() m[1] = b(R2_FMODE) end, 4)
  key(p1r); act(function() m[2] = b(R2_FMODE) end, 4)
  key(p1l); act(function() m[3] = b(R2_FMODE) end, 4)
  key(p1l); act(function() m[4] = b(R2_FMODE) end, 4)
  shot('6-aleat-forca')
  act(function()
    -- V18f: com o candidato em agarrao a linha FORCA nao pode listar FRACO,
    -- entao o ciclo valido e ALEAT(0) -> MEDIO(2) -> FORTE(3) e a volta
    -- FORTE -> MEDIO -> ALEAT. Mesma simetrica de antes, sem o indice 1.
    local ok = (m[1] == 2 and m[2] == 3 and m[3] == 2 and m[4] == 0)
    check('item3_ALEAT_FORCA_volta', ok, 'aleat->' .. table.concat(m, ','))
  end, 4)

  -- ===== V18: linha LOOP (indice 6): SIM/NAO na frente/tras, sem dar volta =====
  local GH_FLAGS = 0xff3003
  for _, md in ipairs({ 1, 2 }) do
    setp(REV_MODE, md)
    setp(GH_FLAGS, 0)
    setp(MENU_SEL, 6)
    local lp = {}
    key(p1r); act(function() lp[1] = b(GH_FLAGS) % 2 end, 4)
    key(p1r); act(function() lp[2] = b(GH_FLAGS) % 2 end, 4)
    key(p1l); act(function() lp[3] = b(GH_FLAGS) % 2 end, 4)
    key(p1l); act(function() lp[4] = b(GH_FLAGS) % 2 end, 4)
    key(p1d)
    act(function()
      local ok = (lp[1] == 1 and lp[2] == 1 and lp[3] == 0 and lp[4] == 0
                  and b(MENU_SEL) == (md == 2 and 7 or 6))
      check('item5_LOOP_sim_nao_' .. (md == 1 and 'fixo' or 'aleat'), ok,
        'flags->' .. table.concat(lp, ',') .. ' sel_depois_down=' .. b(MENU_SEL))
    end, 4)
    setp(MENU_SEL, 6)
    key(p1r)
  end
  shot('6b-loop-sim-nao')

  -- ===== regressao: USAR (linha 5 do ALEAT) ainda liga/desliga a candidata =====
  setp(MENU_SEL, 5)
  local pool0 = b(R2_POOL)
  key(b1); act(function()
    local pool1 = b(R2_POOL)
    check('regressao_USAR_toggle', pool1 ~= pool0, string.format('pool %02X -> %02X', pool0, pool1))
  end, 4)
  key(b1)
  act(function()
    check('regressao_USAR_devolve', b(R2_POOL) == pool0, string.format('pool=%02X esperado=%02X', b(R2_POOL), pool0))
  end, 4)
  setp(REV_MODE, 0)
  shot('7-fim')

  act(function()
    print('V17M VEREDITO ' .. nok .. '/' .. #res .. ' checks OK')
    for _, l in ipairs(res) do print('V17M' .. l) end
    io.flush()
    manager.machine:exit()
  end, 4)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not started then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #prog and false do end
    if w(0xff8008) == 0x0a and frame > 1500 then
      started = true
      build()
      wait = frame + 10
      print('V17M LUTA f=' .. frame .. ' ncand=' .. b(R2_NCAND) .. ' steps=' .. #prog)
      io.flush()
    elseif frame > 9000 then print('V17M FAIL_NOFIGHT'); manager.machine:exit() end
  else
    if pi <= #prog then
      if frame >= wait then
        local st = prog[pi]; pi = pi + 1
        local ok, err = pcall(st.fn)
        if not ok then print('V17M PASSO_ERRO ' .. tostring(err)); io.flush() end
        wait = frame + st.w
      end
    else
      if frame > wait + 60 then print('V17M FIM_CEDO sel=' .. b(MENU_SEL)); manager.machine:exit() end
    end
  end
  if frame > 20000 then print('V17M TIMEOUT checks=' .. nok .. '/' .. #res); manager.machine:exit() end
end)
