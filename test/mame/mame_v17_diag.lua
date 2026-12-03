-- V17: por que a bateria parou de encostar?  Traceia a MESMA rotina de inputs
-- com o motor parado (fase A), ligado em FIXO com especial (fase B) e ligado em
-- FIXO com agarrao (fase C).  Se fz2 cair a zero na fase B, o payload esta
-- envenenando a luta (e nao "so" o armo).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V17D_OUT') or (ROOT .. 'reversal_impl/qa/v17/')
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

local P1, P2 = 0xff844e, 0xff884e
local REV_MODE, REV_ARM, REV_WINDOW, REV_TRIGGER = 0xff7950, 0xff7952, 0xff7955, 0xff7951
local D_APPLY, D_FIRED, D_EPIS, D_EXPIRE = 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_ARMST = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7963
local R2_KIND, I_INJCNT, FZLIVE = 0xff7afd, 0xff7afc, 0xff7ac1

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left = f1('P1 Right'), f1('P1 Left')
local MP, HP = f1('P1 Button 2'), f1('P1 Button 3')

local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1)
  releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v)
  if not k then return end
  if v then k:set_value(1) else k:clear_value() end
end

local PHASE = { { n = 'A_engine_off', mode = 0, gol = -1 },
                { n = 'B_fixo_esp',   mode = 1, gol = 2 },
                { n = 'C_fixo_agarr', mode = 1, gol = -2 },
                { n = 'D_engine_off', mode = 0, gol = -1 } }
local LEN = 320
local ph, rel, t0 = 1, 0, nil
local acc = nil

local function newacc()
  return { f = 0, fz2 = 0, fz1 = 0, st08 = 0, st0e = 0, st14 = 0, h169 = 0,
           apply0 = w(D_APPLY), fired0 = w(D_FIRED), p2kd = 0, p1kd = 0, dxmin = 9999, dxmax = -9999 }
end
local function rep(a)
  print(string.format('V17D %s frames=%d fz2=%d fz1=%d st08=%d st0E=%d st14=%d flag169=%d | apply+%d fired+%d P2queda=%d P1queda=%d dx[%d..%d]',
    a.name, a.f, a.fz2, a.fz1, a.st08, a.st0e, a.st14, a.h169,
    w(D_APPLY) - a.apply0, w(D_FIRED) - a.fired0, a.p2kd, a.p1kd, a.dxmin, a.dxmax))
  io.flush()
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not t0 then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a and frame > 1500 then
      t0 = frame
      putb(REV_TRIGGER, 0)
      putb(R2_FORCA, 2)
      print('V17D LUTA f=' .. frame .. ' char_p2=' .. string.format('%02X', b(P2 + 0x391))
        .. ' ncand=' .. b(R2_NCAND))
      io.flush()
      ph = 1; rel = 0; acc = newacc(); acc.name = PHASE[1].n
      putb(REV_MODE, PHASE[1].mode)
    elseif frame > 9000 then print('V17D FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end

  rel = rel + 1
  -- rotina identica em todas as fases: cola no boneco e bate medio
  local dx = w(P2 + 6) - w(P1 + 6)
  local adx = math.abs(dx)
  hold(right, dx > 14); hold(left, dx < -14)
  if adx <= 14 then hold(right, false); hold(left, false) end
  if rel % 24 == 0 then pulse(MP, 3) end
  if rel % 24 == 12 then pulse(HP, 3) end

  local st2 = b(P2 + 3); local st1 = b(P1 + 3)
  if acc then
    acc.f = acc.f + 1
    if b(P2 + 0x47) ~= 0 then acc.fz2 = acc.fz2 + 1 end
    if b(P1 + 0x47) ~= 0 then acc.fz1 = acc.fz1 + 1 end
    if st2 == 0x08 then acc.st08 = acc.st08 + 1 end
    if st2 == 0x0e then acc.st0e = acc.st0e + 1 end
    if st2 == 0x14 then acc.st14 = acc.st14 + 1 end
    if b(P2 + 0x169) ~= 0 then acc.h169 = acc.h169 + 1 end
    if st1 == 0x14 then acc.p1kd = acc.p1kd + 1 end
    if adx < acc.dxmin then acc.dxmin = adx end
    if adx > acc.dxmax then acc.dxmax = adx end
    if rel % 4 == 0 and rel <= 96 then
      print(string.format('V17D %s t=%d dx=%d st1=%02X st2=%02X fz2=%d f47_1=%d h169=%02X id=%02X str=%02X | arm=%d win=%d armst=%02X kind=%d cnt=%d fzl=%d apply=%d',
        acc.name, rel, dx, st1, st2, b(P2 + 0x47), b(P1 + 0x47), b(P2 + 0x169), b(P2 + 0x16a), b(P2 + 0x16b),
        b(REV_ARM), b(REV_WINDOW), b(R2_ARMST), b(R2_KIND), b(I_INJCNT), b(FZLIVE), w(D_APPLY)))
      io.flush()
    end
  end

  if rel >= LEN then
    rep(acc)
    ph = ph + 1
    if ph > #PHASE then
      print('V17D FIM putb(REV_MODE,0)')
      putb(REV_MODE, 0)
      manager.machine:exit()
      return
    end
    local cfg = PHASE[ph]
    acc = newacc(); acc.name = cfg.n
    rel = 0
    putb(REV_MODE, cfg.mode)
    if cfg.gol == -2 then putb(R2_GOLPE, math.max(0, b(R2_NCAND) - 1)); putb(R2_FORCA, 4)
      putb(REV_TRIGGER, 0) end
    if cfg.gol == 2 then putb(R2_GOLPE, 2); putb(R2_FORCA, 2) end
    print('V17D >> fase ' .. cfg.n .. ' mode=' .. cfg.mode .. ' golpe=' .. b(R2_GOLPE)
      .. ' forca=' .. b(R2_FORCA) .. ' f=' .. frame)
    io.flush()
  end
  if frame > 14000 then print('V17D TIMEOUT'); manager.machine:exit() end
end)
