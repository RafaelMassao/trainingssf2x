-- Sonda de posse de RAM pelo padrao que mata o boot: escrever 32 zeros todo frame.
-- Injeta o chip V9S (comprovado: boota e luta) e, alem do que ele faz, zera a janela
-- candidata em todos os frames. Criterio de aprovacao: global 0xFF8008 passa por
-- 0x0002 (boot vivo), chega em 0x0A (luta real) e um golpe de P1 produz reacao do P2.
-- ZERO_WIN=none -> controle: nenhuma escrita extra.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local win_s = (os.getenv('ZERO_WIN') or 'none'):gsub('^0[xX]', '')
local WIN = nil
if win_s ~= 'none' then
  WIN = assert(tonumber(win_s, 16), 'ZERO_WIN invalido: ' .. win_s)
end
local SIZE = tonumber(os.getenv('ZERO_SIZE') or '32')
local CHIP = os.getenv('ZERO_CHIP') or 'v9s'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v)
  p:write_direct_u16(a, v)
  if o then o:write_direct_u16(a, v) end
end

if CHIP ~= 'none' then
  local path = ({
    v9s = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10',
    v10 = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10',
  })[CHIP]
  local raw = assert(io.open(path, 'rb'), 'chip ausente: ' .. path):read('*a')
  for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
end

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P1 Button 2']
local p1r = in0.fields['P1 Right']

local frame, releases = 0, {}
local function pulse(k, n)
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local P2 = 0xff884e
local hp2 = 0xff8856
local hit_seen, fight_frame, zeroed = 0, 0, 0
local seen2, prev_global = 0, nil

local function done(why)
  print(string.format('ZERO_PROBE win=%s chip=%s result=%s boot2=%d fight_frame=%d hit=%d hp2=%04X global=%04X zeros=%d',
    win_s, CHIP, why, seen2, fight_frame, hit_seen, w(hp2), w(0xff8008), zeroed))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do
    if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end
  end

  if WIN then
    for a = WIN, WIN + SIZE - 1 do p:write_u8(a, 0); zeroed = zeroed + 1 end
  end

  local g = w(0xff8008)
  if g ~= prev_global then
    if g == 0x02 and seen2 == 0 then seen2 = frame end
    if g == 0x0a and fight_frame == 0 then fight_frame = frame end
    prev_global = g
  end

  -- sequencia validada: fichas, starts e pulso para sair da tela de carga
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if frame > 1420 and frame < 1900 and frame % 20 == 0 then pulse(d1, 3); pulse(d2, 3) end

  if fight_frame > 0 and frame > fight_frame + 240 then
    local st = b(P2 + 0x03)
    if st == 0x0c or st == 0x0e or b(P2 + 0x169) ~= 0 then
      hit_seen = frame
      done('luta real + hit reagido (p2st=' .. string.format('%02X', st) .. ')')
    end
    if w(hp2) < 0x6800 then done('hp do p2 caiu (' .. string.format('%04X', w(hp2)) .. ')') end
    if frame % 16 < 8 then hold(p1r, true) else hold(p1r, false) end
    if frame % 24 == 0 then pulse(d1, 3) end
  end

  -- boot vivo = passou por 0x0002; o jogo volta a 0x0000 no attract, entao isso nao e morte.
  if frame == 1300 and seen2 == 0 then done('BOOT MORTO (nunca passou por 0x0002)') end
  if frame == 5200 then done((fight_frame > 0) and ('lutou mas sem reacao de hit (global=' .. string.format('%04X', g) .. ')') or ('sem luta ate 5200 (global=' .. string.format('%04X', g) .. ' boot2=' .. tostring(seen2) .. ')')) end
end)
