-- Teste de canário: escreve 0xA5 nas janelas indicadas a cada 2 frames e verifica
-- se o jogo continua saudável (luta real, dano, hitstun, timer, menu da V9S).
-- CANARY_RANGES="ff7950-ff796f,ff7af0-ff7aff"
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local RANGES = {}
for lo, hi in (os.getenv('CANARY_RANGES') or ''):gmatch('(%x+)%-(%x+)') do
  RANGES[#RANGES + 1] = { tonumber(lo, 16), tonumber(hi, 16) }
end
local DESCR = table.concat((function() local t = {} for _, r in ipairs(RANGES) do t[#t + 1] = string.format('%06X', r[1]) end return t end)(), '+')

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local p1r = in0.fields['P1 Right']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local fight, hp0, timer0, hurt, menu = nil, nil, nil, false, nil
local states, opened = {}, false
local function finish(why)
  local st = {}
  for k in pairs(states) do st[#st + 1] = string.format('%02X', k) end
  table.sort(st)
  print(string.format('CANARY %s [%s] frames=%d fight=%s hpP2=%s->%s hurt=%s timerDelta=%s p2estados=%s sig=%s menuAberto=%s',
    DESCR, why, frame, tostring(fight), tostring(hp0), tostring(w(0xff8878)), tostring(hurt),
    timer0 and (timer0 - w(0xff8dce)) or 'n/a', table.concat(st, ' '),
    string.format('%04X', w(0xff7f0e)), tostring(opened)))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  for _, r in ipairs(RANGES) do
    for a = r[1], r[2] do p:write_u8(a, 0xa5) end
  end
  -- sequencia comprovada pelo probe de carga
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if not fight and frame >= 1420 and frame % 20 == 0 then pulse(d1, 4); pulse(d2, 4) end
  if not fight and w(0xff8008) == 0x0a and w(0xff8dce) > 0 and w(0xff8878) > 0 and w(0xff8478) > 0 then
    fight = frame; hp0 = w(0xff8878); timer0 = w(0xff8dce)
    print('CANARY_FIGHT frame=' .. frame .. ' hp=' .. hp0)
  end
    if not fight and frame == 5200 then
      print(string.format('CANARY_SEM_LUTA [%s] global=%04X p1char=%02X p2char=%02X',
        DESCR, w(0xff8008), b(0xff87df), b(0xff8bdf)))
      finish('nao entrou em luta')
    end
  if frame > 9000 then finish('limite de frames') end
  if fight then
    local rel = frame - fight
    local dx = math.abs(w(0xff8854) - w(0xff8454))
    if dx > 30 then hold(p1r, true) else hold(p1r, false); if frame % 14 == 0 then pulse(d1, 3) end end
    if frame % 45 == 0 then pulse(d2, 3) end
    states[b(0xff8851)] = true
    if b(0xff8851) == 0x0e then hurt = true end
    -- abrir o menu do treino com Start P1 (comportamento V9S)
    if rel == 1300 then pulse(s1, 24) end
    if rel > 1320 and rel < 1400 and b(0xff7f07) ~= 0 then opened = true end
    if rel == 1600 then
      print(string.format('CANARY_MENU [%s] menu_flag=%d aberto=%s hpP2=%d', DESCR, b(0xff7f07), tostring(opened), w(0xff8878)))
    end
    if rel > 1900 then finish('luta concluida') end
  end
end)
