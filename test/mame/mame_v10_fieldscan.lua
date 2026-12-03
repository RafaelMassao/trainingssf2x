-- Varredura de calibracao: quais objetos passam pelo sitio 0x782A0 (ponteiro completo),
-- quais bytes do bloco do P2 mudam quando um golpe conecta e se o reversal dispara.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('FS_OUT') or (ROOT .. 'reversal_impl/probe/fieldscan/')
local CHIP = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10'

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function l(a) return p:read_u32(a) end

local D_HOOK, D_APPLY, D_FIRED, D_EXPIRE = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7af6
local D_EPIS, D_STATE, D_NATIVE = 0xff7960, 0xff7962, 0xff7964
local D_SKIP, D_PTR2, D_MATCH, D_P2OK = 0xff7af8, 0xff7968, 0xff796c, 0xff796e
local REV_MODE, REV_TRIGGER, REV_ARM, REV_WINDOW, REV_ID, REV_STR = 0xff7950, 0xff7951, 0xff7952, 0xff7955, 0xff7956, 0xff7957
local P2FALL = 0xff884e

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P1 Button 2']
local p1r, p1d = in0.fields['P1 Right'], in0.fields['P1 Down']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local bases, changes, prev, fight, mode_on = {}, {}, nil, 0, 0
local seen2 = 0
local ptr2_seen = 0
local hist = {}

local function report()
  local f = assert(io.open(OUT .. 'fieldscan.txt', 'w'))
  f:write(string.format('frames=%d fight=%d mode_on=%d\n', frame, fight, mode_on))
  f:write(string.format('D_HOOK=%d D_SKIP(baixa 884E)=%d D_EPIS(cmpa exato)=%d D_APPLY=%d D_FIRED=%d D_EXPIRE=%d\n',
    w(D_HOOK), w(D_SKIP), w(D_P2OK), w(D_APPLY), w(D_FIRED), w(D_EXPIRE)))
  f:write(string.format('D_NATIVE=%08X  D_PTR2=%08X  D_STATE=%02X\n', l(D_NATIVE), l(D_PTR2), b(D_STATE)))
  f:write(string.format('arm=%d window=%d mode=%d trigger=%d id=%d str=%d\n',
    b(REV_ARM), b(REV_WINDOW), b(REV_MODE), b(REV_TRIGGER), b(REV_ID), b(REV_STR)))
  f:write('histograma do byte +03 do P2 (valor: amostras):\n')
  local hs = {}
  for k, v in pairs(hist) do hs[#hs + 1] = { k, v } end
  table.sort(hs, function(x, y) return x[2] > y[2] end)
  for i = 1, #hs do f:write(string.format('  +%03X=%02X -> %d\n', 3, hs[i][1], hs[i][2])) end
  f:write(string.format('D_STATE(ultimo no sitio)=%02X  D_EPIS=%d D_APPLY=%d D_FIRED=%d\n', b(D_STATE), w(D_P2OK), w(D_APPLY), w(D_FIRED)))
  f:write('bases vistas (%a6 : frames amostrados):\n')
  local list = {}
  for k, v in pairs(bases) do list[#list + 1] = { k, v } end
  table.sort(list, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(#list, 16) do
    f:write(string.format('  %08X -> %d\n', list[i][1], list[i][2]))
  end
  local base = ptr2_seen ~= 0 and ptr2_seen or P2FALL
  f:write(string.format('bytes que mudaram no bloco %08X (off, mudancas, amostra):\n', base))
  local offs = {}
  for off in pairs(changes) do offs[#offs + 1] = off end
  table.sort(offs, function(x, y) return changes[x].n > changes[y].n end)
  for i = 1, math.min(#offs, 48) do
    local off = offs[i]
    f:write(string.format('  +%03X n=%d %s\n', off, changes[off].n, table.concat(changes[off].vals, ' ')))
  end
  f:close()
  local fh = assert(io.open(OUT .. 'fieldscan.txt'))
  for line in fh:lines() do print('FS| ' .. line) end
  fh:close()
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do
    if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end
  end

  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1300 then pulse(s2, 6) end
  if frame > 1420 and frame < 2600 and frame % 20 == 0 then pulse(d1, 3); pulse(d2, 3) end

  if w(0xff8008) == 0x0a and fight == 0 then
    fight = frame
    print(string.format('FS_FIGHT frame=%d char=%02X', frame, b(P2FALL + 0x391)))
  end

  if w(0xff8008) == 0x02 and seen2 == 0 then seen2 = frame end
  local ptr = l(D_PTR2)
  if ptr ~= 0 then bases[ptr] = (bases[ptr] or 0) + 1; ptr2_seen = ptr end

  if fight > 0 then
    if mode_on == 0 and frame > fight + 60 then
      p:write_u8(REV_MODE, 1); p:write_u8(REV_TRIGGER, 0); p:write_u8(REV_ID, 4); p:write_u8(REV_STR, 2)
      mode_on = frame
      print('FS_MODE ligado (FIXO) frame=' .. tostring(frame))
    end
    local base = (ptr2_seen ~= 0) and ptr2_seen or P2FALL
    local cur = {}
    for off = 0, 0x180, 1 do cur[off] = b(base + off) end
    if prev then
      for off = 0, 0x180 do
        if cur[off] ~= prev[off] then
          local h = changes[off]
          if not h then h = { n = 0, vals = {} }; changes[off] = h end
          h.n = h.n + 1
          if #h.vals < 12 then h.vals[#h.vals + 1] = string.format('%02X', cur[off]) end
        end
      end
    end
    prev = cur
    -- aproximar e bater
    local dx = math.abs(w(base + 0x06) - w(0xff8456))
    if dx > 40 then hold(p1r, true) else hold(p1r, false) end
    if frame % 14 == 0 then pulse(d1, 3) end
    if frame % 90 == 0 then pulse(d2, 3) end
    local st = b(base + 0x03)
    hist[st] = (hist[st] or 0) + 1
    if frame == 7000 then report() end
  end
  if frame == 2000 and seen2 == 0 then
    print('FS_BOOT_MORTO (nunca passou por 0x0002)')
  end
  if frame == 6000 and fight == 0 then
    print('FS_SEM_LUTA global=' .. string.format('%04X', w(0xff8008)))
    report()
  end
end)
