-- Sonda: descobrir o byte do cursor de seleção (P1 e P2) na tela de escolha.
-- Roda 1P+2P, aperta direções e lista os bytes que mudaram na janela 0xFF8400..0xFF8C00.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local LO, HI = 0xff8400, 0xff8c00
local snap = {}
local function take() for a = LO, HI do snap[a] = b(a) end end
local function diff(tag)
  local n = 0
  for a = LO, HI do
    local v = b(a)
    if v ~= snap[a] then
      io.write(string.format('SP %s %06X %02X->%02X\n', tag, a, snap[a], v)); n = n + 1; snap[a] = v
      if n > 40 then io.write('SP ... demais omitidos\n'); break end
    end
  end
end
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function field(port, name) local ok, f = pcall(function() return port.fields[name] end); return ok and f or nil end
local p1r, p1d = field(in0, 'P1 Right') or field(in0, 'Right'), field(in0, 'P1 Down') or field(in0, 'Down')
local p2r, p2d, p2u, p2l = field(in1, 'P2 Right') or field(in1, 'Right'), field(in1, 'P2 Down') or field(in1, 'Down'),
                           field(in1, 'P2 Up') or field(in1, 'Up'), field(in1, 'P2 Left') or field(in1, 'Left')
local frame, releases = 0, {}
local function pulse(k, n) if not k then return false end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) }; return true end

-- agenda: (frame, ação, rótulo)
local plan = {
  { 1100, function() pulse(coin, 6) end, 'coin' },
  { 1120, function() pulse(coin, 6) end, 'coin2' },
  { 1160, function() pulse(s1, 6) end, '1P' },
  { 1320, function() pulse(s2, 6) end, '2P' },
  { 2600, function() io.write(string.format('SP ANCORAS p1=%02X p2=%02X g=%04X\n', b(0xff87df), b(0xff8bdf), w(0xff8008))) end, 'anchor' },
  { 2700, function() io.write(string.format('SP p1r=%s p2r=%s p2d=%s\n', tostring(p1r ~= nil), tostring(p2r ~= nil), tostring(p2d ~= nil))) end, 'ports' },
}
for i = 1, 4 do
  plan[#plan + 1] = { 2800 + i * 40, function() pulse(p2r, 4) end, 'P2_RIGHT_' .. i }
  plan[#plan + 1] = { 2820 + i * 40, function() take() end, nil }
  plan[#plan + 1] = { 2860 + i * 40, function() diff('after_p2r' .. i) end, nil }
end
for i = 1, 3 do
  plan[#plan + 1] = { 3100 + i * 40, function() pulse(p2d, 4) end, nil }
  plan[#plan + 1] = { 3120 + i * 40, function() take() end, nil }
  plan[#plan + 1] = { 3160 + i * 40, function() diff('after_p2d' .. i) end, nil }
end
for i = 1, 3 do
  plan[#plan + 1] = { 3400 + i * 40, function() pulse(p1r, 4) end, nil }
  plan[#plan + 1] = { 3420 + i * 40, function() take() end, nil }
  plan[#plan + 1] = { 3460 + i * 40, function() diff('after_p1r' .. i) end, nil }
end
plan[#plan + 1] = { 4200, function() io.write(string.format('SP FIM g=%04X p1=%02X p2=%02X\n', w(0xff8008), b(0xff87df), b(0xff8bdf))) end, nil }
plan[#plan + 1] = { 4300, function() print('SP_DONE'); manager.machine:exit() end, nil }
local pi = 1
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if pi == 1 then take() end
  while pi <= #plan and frame >= plan[pi][1] do
    local st = plan[pi]
    pi = pi + 1
    if st[3] then io.write(string.format('SP_STEP %s f=%d g=%04X p1=%02X p2=%02X\n', st[3], frame, w(0xff8008), b(0xff87df), b(0xff8bdf))) end
    local ok, err = pcall(st[2])
    if not ok then io.write('SP ERR ' .. tostring(err) .. '\n') end
  end
end)
