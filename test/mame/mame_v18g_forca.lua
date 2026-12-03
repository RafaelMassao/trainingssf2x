-- V18g: reproduz o relato do usuario no MODO FIXO: com GOLPE = AGARRAO, a linha
-- FORCA ainda lista FRACO. A sonda le o catalogo na RAM do payload
-- (REV2_TBLBASE = 0xFF7AD0, 12 bytes por candidata, tipo em +11, mascara em +2)
-- para descobrir qual indice e o agarrao, entao funciona com qualquer P2.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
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
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_TBLBASE = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7ad0
local FRC = { [0] = 'FRACO', [2] = 'MEDIO', [4] = 'FORTE' }

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1r, p1l = in0.fields['P1 Right'], in0.fields['P1 Left']
local b3 = in0.fields['P1 Button 3']

local frame, releases, prog, started = 0, {}, {}, false
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function act(fn, wd) prog[#prog + 1] = { fn = fn, w = wd or 16 } end
local function key(k) act(function() pulse(k, 4) end) end
local function setp(a, v) act(function() putb(a, v) end, 4) end
local function die(msg)
  act(function() print('V18G ' .. msg); io.flush(); manager.machine:exit() end, 2)
end

local OUT = os.getenv('V18G_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v18g/'
local seen, shotn = {}, 0
local function shot(t)
  shotn = shotn + 1
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. string.format('%02d', shotn) .. '-' .. t .. '.png') end)
end
local function cycle(k, n, tag)
  for _ = 1, n do
    key(k)
    act(function()
      local v = b(R2_FORCA)
      seen[tag] = seen[tag] or {}
      table.insert(seen[tag], v)
      print(string.format('V18G %-12s passo %d -> forca=%d(%s)', tag, #seen[tag], v, FRC[v] or '?'))
      io.flush()
      if tag == 'AGARRAO_dir' and #seen[tag] <= 2 then shot('fixo-agarrao-' .. FRC[v]:lower()) end
      if tag == 'COMUM_dir' and v == 0 and #seen[tag] < 4 then shot('fixo-comum-fraco') end
    end)
  end
end

local idx_throw, idx_normal, name_throw
local function scan()
  local nc = b(R2_NCAND)
  print(string.format('V18G SCAN ncand=%d base=%06x', nc, d32(R2_TBLBASE)))
  for i = 0, nc - 1 do
    local a = d32(R2_TBLBASE) + i * 12
    local nm = {}
    for j = 0, 7 do local c = b(a + 3 + j); if c > 32 and c < 127 then nm[#nm + 1] = string.char(c) end end
    local tipo, mask = b(a + 11), b(a + 2)
    print(string.format('V18G   [%d] id=%d mask=%02x tipo=%d %s', i, b(a), mask, tipo, table.concat(nm)))
    if tipo == 1 and not idx_throw then idx_throw, name_throw = i, table.concat(nm) end
    if tipo == 0 and (mask % 2) == 1 and not idx_normal then idx_normal = i end
  end
  io.flush()
end

local function contin()
  if not idx_throw then die('VEREDITO FAIL sem agarrao na lista do P2') return end
  setp(REV_MODE, 1)                       -- FIXO
  setp(R2_GOLPE, idx_throw)
  setp(R2_FORCA, 0)                       -- comeca em FRACO: pior caso do usuario
  setp(MENU_SEL, 5)                       -- linha FORCA
  act(function()
    print(string.format('V18G SETUP tab=%d sel=%d mode=%d golpe=%d(%s) forca=%d',
      b(MENU_TAB), b(MENU_SEL), b(REV_MODE), b(R2_GOLPE), name_throw, b(R2_FORCA)))
    io.flush()
  end, 8)
  cycle(p1r, 6, 'AGARRAO_dir')
  cycle(p1l, 4, 'AGARRAO_esq')
  if idx_normal then
    setp(R2_GOLPE, idx_normal)
    setp(R2_FORCA, 0)
    cycle(p1r, 4, 'COMUM_dir')
  end
  act(function()
    local function only24(t)
      local s = seen[t] or {}
      if #s == 0 then return false end
      for _, v in ipairs(s) do if v == 0 then return false end end
      return true
    end
    local function hasall(t)
      local s = {}
      for _, v in ipairs(seen[t] or {}) do s[v] = 1 end
      return s[0] and s[2] and s[4]
    end
    local a = only24('AGARRAO_dir') and only24('AGARRAO_esq')
    local n = idx_normal and hasall('COMUM_dir') or true
    print(string.format('V18G VEREDITO %s agarrao_sem_fraco=%s comum_com_3=%s agarrao[%s] comum[%s]',
      (a and n) and 'PASS' or 'FAIL', tostring(a), tostring(n),
      table.concat(seen['AGARRAO_dir'] or {}, ','), table.concat(seen['COMUM_dir'] or {}, ',')))
    io.flush()
    manager.machine:exit()
  end, 8)
end

local function tabloop(left)
  if left <= 0 then die('VEREDITO FAIL nao achei a aba DUMMY') return end
  key(b3)
  act(function()
    print(string.format('V18G TAB open=%d tab=%d', b(MENU_OPEN), b(MENU_TAB)))
    io.flush()
    if b(MENU_TAB) == 1 then scan(); contin() else tabloop(left - 1) end
  end, 24)
end

local function build()
  act(function() s1:set_value(1); releases[#releases + 1] = { k = s1, at = frame + 45 } end, 70)
  tabloop(4)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not started then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6); putb(0xff87df, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      started = true
      print(string.format('V18G LUTA f=%d id_p1=%02x id_p2=%02x', frame, b(0xff87df), b(0xff8bdf)))
      io.flush()
      build()
    end
    if frame > 15000 then die('RESULTADO FAIL (sem luta)') end
    return
  end
  local n = prog[1]
  if n then
    n.w = n.w - 1
    if n.w <= 0 then table.remove(prog, 1); n.fn() end
  end
end)
