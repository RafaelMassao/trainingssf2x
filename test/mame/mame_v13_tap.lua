-- QA V13: sonda do agarrao por toque curto de botao com andada continua (engine parado).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V13_OUT') or (ROOT .. 'reversal_impl/qa/v13/')
local ROW = tonumber(os.getenv('V13_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V13_COL') or '0', 10) or 0
local BBTN = tonumber(os.getenv('V13_BTN') or '0x4000', 16) or 0x4000
local NEAR = tonumber(os.getenv('V13_NEAR') or '40', 10) or 40
local TAG = 'tap_r' .. ROW .. 'c' .. COL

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
local function putw(a, v) p:write_u16(a, v) end
local REV_MODE = 0xff7950
local I_INJW, I_INJCNT, I_INJB = 0xff7afa, 0xff7afc, 0xff7afe
local D_HOOK = 0xff7af0
local P1, P2 = 0xff844e, 0xff884e

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local p2r, p2d, p2b = f1('P2 Right'), f1('P2 Down'), f1('P2 Button 1')
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end

local plan = {}
for i = 1, ROW do plan[#plan + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end } end
for i = 1, COL do plan[#plan + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end } end
plan[#plan + 1] = { f = 2900, act = function() pulse(p2b, 4) end }

local mode, t0, pi = 'boot', nil, 1
local dano, hp_was_full, snap, dxmin, st1hist = 0, true, 0, 9999, {}
local function say(fmt, ...) io.write('V13T ' .. TAG .. ' ' .. string.format(fmt, ...) .. '\n'); io.flush() end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #plan and frame >= plan[pi].f do local st = plan[pi]; pi = pi + 1; st.act() end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame; putb(REV_MODE, 0)
      say('LUTA f=%d char_p2=%02X', frame, b(P2 + 0x391))
    elseif frame > 9000 then print('V13T ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    local rel = frame - t0
    if rel < 60 then return end
    local dx = w(P1 + 6) - w(P2 + 6)              -- positivo: P1 a direita do P2
    local adx = math.abs(dx)
    if adx < dxmin then dxmin = adx end
    local dir = (dx >= 0) and 0x0100 or 0x0200     -- frente do P2 em direcao ao P1
    -- andada continua; toque de 2 frames a cada 12 quando perto e com o P1 em pe
    local tap = (adx <= NEAR) and (b(P1 + 3) == 0) and (rel % 12 < 2)
    local m = dir
    if tap then m = m | BBTN end
    putw(I_INJW, 0xffff ~ m); putw(I_INJB, 0xffff); putb(I_INJCNT, 6)
    local hp = w(P1 + 0x2A)
    if hp < 0x7fff and hp_was_full then
      dano = dano + 1; hp_was_full = false
      snap = snap + 1
      if snap <= 10 then pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-d' .. snap .. '.png') end) end
      say('DANO f=%d hp=%04X dx=%d st1=%02X st2=%02X sub1=%02X sub2=%02X id2=%04X tap=%d',
        frame, hp, adx, b(P1 + 3), b(P2 + 3), b(P1 + 4), b(P2 + 4), w(P2 + 0x86), tap and 1 or 0)
    elseif hp >= 0x7fff then
      hp_was_full = true
    end
    if rel % 240 == 0 then
      local parts = {}
      for kk, vv in pairs(st1hist) do parts[#parts + 1] = string.format('%02X:%d', kk, vv) end
      say('MOST f=%d dxmin=%d dano=%d hook=%d st1[%s]', frame, dxmin, dano, w(D_HOOK), table.concat(parts, ' '))
    end
    st1hist[b(P1 + 3)] = (st1hist[b(P1 + 3)] or 0) + 1
    if rel > 2000 then
      say('FIM dano=%d dxmin=%d', dano, dxmin)
      print('V13T ' .. TAG .. ' ' .. (dano > 0 and 'OK' or 'NOFIRE'))
      manager.machine:exit()
    end
  end
end)
