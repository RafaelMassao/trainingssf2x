-- QA V13: referencia humana - o P1 (humano de verdade, via campos MAME) tenta agarrar o P2 parado.
-- Se o agarrao sair com o P1, e o mesmo padrao injetado no P2 que falha, o problema e o canal.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V13_OUT') or (ROOT .. 'reversal_impl/qa/v13/')
local NEAR = tonumber(os.getenv('V13_NEAR') or '30', 10) or 30
local TAG  = 'ref'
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
local P1, P2 = 0xff844e, 0xff884e
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left, HP = f1('P1 Right'), f1('P1 Left'), f1('P1 Button 3')
local p2b = f1('P2 Button 1')
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end
local mode, t0 = 'boot', nil
local dano, was_full, snap, dxmin = 0, true, 0, 9999
local function say(fmt, ...) io.write('V13R ' .. string.format(fmt, ...) .. '\n'); io.flush() end
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if frame == 2900 then pulse(p2b, 4) end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame; putb(0xff7950, 0)
      say('LUTA f=%d char_p2=%02X', frame, b(P2 + 0x391))
    elseif frame > 9000 then print('V13R FAIL_NOFIGHT'); manager.machine:exit() end
  else
    local rel = frame - t0
    if rel < 60 then return end
    local dx = w(P2 + 6) - w(P1 + 6)                -- P2 a direita?
    local adx = math.abs(dx)
    if adx < dxmin then dxmin = adx end
    hold(right, dx > NEAR); hold(left, dx < -NEAR)
    if adx <= NEAR then hold(right, false); hold(left, false) end
    local tap = (adx <= NEAR + 12) and (rel % 20 < 3)
    hold(HP, tap)
    local hp = w(P2 + 0x2A)
    if hp < 0x7fff and was_full then
      dano = dano + 1; was_full = false; snap = snap + 1
      if snap <= 8 then pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'ref-d' .. snap .. '.png') end) end
      say('DANO_P2 f=%d hp=%04X dx=%d st1=%02X st2=%02X sub2=%02X id2=%04X tap=%d',
        frame, hp, adx, b(P1 + 3), b(P2 + 3), b(P2 + 4), w(P2 + 0x86), tap and 1 or 0)
    elseif hp >= 0x7fff then was_full = true end
    if rel > 2000 then
      say('FIM dano=%d dxmin=%d', dano, dxmin)
      print('V13R ' .. (dano > 0 and 'OK' or 'NOFIRE')); manager.machine:exit()
    end
  end
end)
