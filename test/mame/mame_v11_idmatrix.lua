-- Matriz V11: para o personagem escolhido pelo cursor do P2, varre GOLPE (todas as
-- candidatas do catalogo) e registra, para cada id, se o reversal saiu de verdade.
-- Evidencia: em 2 jogadores o P2 nao tem humano, entao QUALQUER dano no P1 depois de o
-- dummy apanhar so pode vir do reversal.  Confirma tambem pelo spid (+0x86 / +0x88).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V11_OUT') or (ROOT .. 'reversal_impl/qa/v11/matrix/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local ROW = tonumber(os.getenv('V11_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V11_COL') or '0', 10) or 0
local TAG = 'r' .. ROW .. 'c' .. COL

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local function l32(a) return p:read_u32(a) % 0x1000000 end
local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_CHAR, R2_TBLBASE, R2_IDNOW = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7acc, 0xff7ad0, 0xff7aca
local D_APPLY, D_FIRED, D_EPIS = 0xff7af2, 0xff7af4, 0xff7960
local P1, P2 = 0xff844e, 0xff884e
local HP1, HP2, ST2 = P1 + 0x2A, P2 + 0x2A, P2 + 3
local WIN = 420   -- frames por candidata

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local right, punch = in0.fields['P1 Right'], in0.fields['P1 Button 1']
local p2r, p2d, p2b = in0.fields['P2 Right'], in0.fields['P2 Down'], in0.fields['P2 Button 1']
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end
local function nm(a)
  local s = ''
  for i = 0, 7 do local c = b(a + i); if c == 0 then break end; s = s .. string.char(c) end
  return s
end
local function entry(idx)
  local base = l32(R2_TBLBASE)
  if base == 0 then return nil end
  local off = base + 12 * idx
  return { id = b(off), str = b(off + 1), mask = b(off + 2), nome = nm(off + 3) }
end

local plan = {}
for i = 1, ROW do plan[#plan + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end, tag = 'down' .. i } end
for i = 1, COL do plan[#plan + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end, tag = 'right' .. i } end
plan[#plan + 1] = { f = 2900, act = function() pulse(p2b, 4) end, tag = 'confirmar_p2' }

local pi, mode, t0 = 1, 'boot', nil
local idx, wstart, hp1_ref, epis_ref, dmg, fired_ref, sp = 1, nil, nil, nil, false, nil, nil
local function begin_window(i)
  idx = i
  putb(R2_GOLPE, i - 1)
  local e = entry(i - 1)
  if e then
    local f = 2
    local function aceita(k) return math.floor(e.mask / 2 ^ k) % 2 == 1 end
    if e.mask ~= 0 then
      f = nil
      for _, k in ipairs({ 2, 0, 4 }) do
        if f == nil and aceita(k) then f = k end
      end
      if f == nil then f = e.str end
    end
    putb(R2_FORCA, f)
  end
  wstart = frame; hp1_ref = w(HP1); epis_ref = w(D_EPIS); fired_ref = w(D_FIRED); dmg = false; sp = nil
end
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 then pulse(coin, 6) end
    if frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #plan and frame >= plan[pi].f do
      local st = plan[pi]; pi = pi + 1; st.act()
    end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      putb(REV_TRIGGER, 0); putb(REV_MODE, 1)
      local nc = b(R2_NCAND)
      print(string.format('V11X %s LUTA f=%d char=%02X ncand=%d base=%06X', TAG, frame, b(R2_CHAR), nc, l32(R2_TBLBASE)))
      begin_window(1)
    elseif frame > 9000 then print('V11X ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  elseif mode == 'fight' then
    local dx = math.abs(w(P2 + 6) - w(P1 + 6))
    hold(right, dx > 40)
    if frame % 14 == 0 then pulse(punch, 3) end
    local e = entry(idx - 1)
    if e then
      if w(HP1) < hp1_ref then dmg = true end
      if b(P2 + 0x86) == e.id and b(ST2) == 0x0c then sp = '+0x86' end
      if b(P2 + 0x88) == e.id and b(ST2) == 0x0c and e.id ~= 0 then sp = sp or '+0x88' end
    end
    if frame >= wstart + WIN then
      local ncand = b(R2_NCAND)
      print(string.format('V11X %s golpe=%d/%d id=%s nome=%s forca=%d dano_p1=%s spid=%s apply=%d epis=%d fired=%d',
        TAG, idx - 1, ncand, e and tostring(e.id) or '-', e and e.nome or '-', b(R2_FORCA),
        tostring(dmg), tostring(sp), w(D_APPLY), w(D_EPIS), w(D_FIRED)))
      if idx >= ncand then
        mode = 'done'
        pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'fim-' .. TAG .. '.png') end)
        print('V11X ' .. TAG .. ' DONE'); manager.machine:exit()
      else
        begin_window(idx + 1)
      end
    end
  end
end)
