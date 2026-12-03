-- Verificacao do disparo: quando o P2 entra em 0C (especial) depois de levar dano (0E),
-- registra ID do especial, forca, HP do P1 (prova de que o golpe saiu e acertou) e captura.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('VF_OUT') or (ROOT .. 'reversal_impl/qa/v10/verify/')
local CHIP = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10'
local MODE = tonumber(os.getenv('VF_MODE') or '1')
local TRIG = tonumber(os.getenv('VF_TRIG') or '0')
local ID = tonumber(os.getenv('VF_ID') or '4')
local STR = tonumber(os.getenv('VF_STR') or '2')

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function l(a) return p:read_u32(a) end

local P1, P2 = 0xff844e, 0xff884e
local ST, HP, SPID86, SPID88, FLAG, RID, RSTR = 0x03, 0x2a, 0x86, 0x88, 0x169, 0x16a, 0x16b
local REV_MODE, REV_TRIGGER, REV_ID, REV_STR, REV_ARM = 0xff7950, 0xff7951, 0xff7956, 0xff7957, 0xff7952
local D_HOOK, D_APPLY, D_FIRED, D_EPIS = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960
local D_P2OK, D_MATCH = 0xff796e, 0xff796c

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P1 Button 2']
local p1r = in0.fields['P1 Right']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function snap(t)
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. t .. '.png') end)
end

local fight, mode_on = 0, 0
local ep_hurt, ep_snap, shots, hp_before = 0, 0, 0, 0
local events = {}
local prevst = 0
local hp1_min = 0x10000

local function log(fmt, ...)
  local s = string.format(fmt, ...)
  events[#events + 1] = s
  print('VF| ' .. s)
end

local function finish(why)
  local f = assert(io.open(OUT .. 'relatorio.txt', 'w'))
  f:write('caso mode=' .. MODE .. ' trig=' .. TRIG .. ' id=' .. ID .. ' str=' .. STR .. ' motivo=' .. why .. '\n')
  f:write(string.format('D_HOOK=%d D_EPIS=%d D_APPLY=%d D_FIRED=%d\n', w(D_HOOK), w(D_P2OK), w(D_APPLY), w(D_FIRED)))
  for _, s in ipairs(events) do f:write(s .. '\n') end
  f:close()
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
    log('luta no frame %d char_p2=%02X', frame, b(P2 + 0x391))
  end
  if fight > 0 and mode_on == 0 and frame > fight + 40 then
    p:write_u8(REV_MODE, MODE); p:write_u8(REV_TRIGGER, TRIG)
    p:write_u8(REV_ID, ID); p:write_u8(REV_STR, STR)
    mode_on = frame
    log('REV ligado mode=%d trig=%d id=%d str=%d', MODE, TRIG, ID, STR)
  end

  if mode_on > 0 then
    local st = b(P2 + ST)
    local hp1 = w(P1 + HP)
    if hp1 < hp1_min then hp1_min = hp1 end
    if st == 0x0e and prevst ~= 0x0e then
      ep_hurt = frame; ep_snap = 0; shots = 0
      hp_before = hp1
      log('f=%d P2 em 0E (dano), hp1=%04X', frame, hp1)
    end
    if ep_hurt > 0 and st == 0x0c and prevst ~= 0x0c then
      log('f=%d P2 em 0C (especial) %d frames apos o dano: spid86=%02X spid88=%02X flag=%d id=%d str=%d',
        frame, frame - ep_hurt, b(P2 + SPID86), b(P2 + SPID88), b(P2 + FLAG), b(P2 + RID), b(P2 + RSTR))
      snap('espec-' .. tostring(shots))
      shots = shots + 1
    end
    if ep_hurt > 0 and shots > 0 and shots < 6 and frame % 7 == 0 then
      snap('espec-' .. tostring(shots)); shots = shots + 1
    end
    if ep_hurt > 0 and st == 0x00 and prevst == 0x0c then
      log('f=%d recuperou (00); hp1 antes=%04X agora=%04X (queda=%d)', frame, hp_before, hp1, hp_before - hp1)
      ep_hurt = 0
    end
    if frame - mode_on == 200 then log('mid: st=%02X flag=%d id=%d str=%d arm=%d hp1=%04X hp2=%04X D_APPLY=%d',
      st, b(P2 + FLAG), b(P2 + RID), b(P2 + RSTR), b(REV_ARM), w(P1 + HP), w(P2 + HP), w(D_APPLY)) end
    prevst = st
    -- aproximar e bater
    local dx = math.abs(w(P2 + 0x06) - w(P1 + 0x06))
    if dx > 46 then hold(p1r, true) else hold(p1r, false) end
    if frame % 14 == 0 then pulse(d1, 3) end
    if frame % 97 == 0 then pulse(d2, 3) end
  end

  if frame % 500 == 0 then log('f=%d global=%04X fight=%d st=%02X D_HOOK=%d', frame, w(0xff8008), fight, b(P2 + ST), w(D_HOOK)) end
  if frame == 5200 and fight == 0 then finish('sem luta ate 5200 (global=' .. string.format('%04X', w(0xff8008)) .. ')') end
  if frame == 11000 then finish('fim da janela') end
end)
