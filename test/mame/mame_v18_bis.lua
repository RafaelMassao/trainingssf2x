-- V18B: bissecao do congelamento relatado no modo ALEAT com pool = so AGARRAO e
-- FORCA-do-ALEAT = FRACO.  Env:
--   V18B_MODE = ok|ff|fa      (igual ao mame_v18_thrf.lua)
--   V18B_TAG  = nome da pasta de saida
--   V18B_OFFG = 1 -> devolve os 6 bytes originais em 0x0E9962 (gate IN2 da ROM4 OFF)
--   V18B_OFFT = 1 -> NOPa o jsr do tick do ghost no topo de rev_engine_v11 (tick OFF)
-- Detecta travamento por assinatura de objetos (240 frames identicos) e imprime o
-- PC duas vezes com 60 frames de distancia: se o PC ficar girando entre poucos
-- valores, e laco sem fim; se estiver em 0x38xxxx, e codigo nosso.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
if os.getenv('V18B_OFFG') == '1' then
  poke16(0x0e9962, 0x3639); poke16(0x0e9964, 0x0080); poke16(0x0e9966, 0x4020)
end
if os.getenv('V18B_OFFT') == '1' then
  -- rev_engine_v11 = 0x382a18, jsr do tick em +4 (6 bytes)
  poke16(0x382a1c, 0x4e71); poke16(0x382a1e, 0x4e71); poke16(0x382a20, 0x4e71)
end
io.write(string.format('V18B INIT offg=%s offt=%s in2=%04X eng=%04X\n',
  tostring(os.getenv('V18B_OFFG')), tostring(os.getenv('V18B_OFFT')), p:read_u16(0x0e9962), p:read_u16(0x382a1c)))

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1R, p1L = in0.fields['P1 Right'], in0.fields['P1 Left']
local p1HP, p1MP = in0.fields['P1 Button 3'], in0.fields['P1 Button 2']

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local MODE = os.getenv('V18B_MODE') or 'fa'
local TAG = os.getenv('V18B_TAG') or MODE
local OUT = ROOT .. 'reversal_impl/qa/v18/bis/' .. TAG .. '/'

local A = {
  RM = 0xff7950, TG = 0xff7951, RID = 0xff7956, RSTR = 0xff7957, WIN = 0xff7955,
  GOLPE = 0xff7ac6, FORCA = 0xff7ac7, NCAND = 0xff7ac8, IDNOW = 0xff7aca, STRNOW = 0xff7acb,
  POOL = 0xff7ace, FMODE = 0xff7acf, ARM = 0xff7952, EPIS = 0xff7953,
  ARMST = 0xff7963, INJW = 0xff7afa, KIND = 0xff7afd, INJCNT = 0xff7afc,
  APPLY = 0xff7af2, FIRED = 0xff7af4, EXPIRE = 0xff7af6,
  GH_STATE = 0xff3002, GH_LEN = 0xff3006, GH_POS = 0xff3008, GH_SEQ = 0xff300c,
}
local P2, P1 = 0xff884e, 0xff844e
local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end
local phase, t0, rel, prev_sig, frozen, frozen_sig, prev_line, dumped = 'boot', nil, 0, '', 0, '', '', 0
local agarroes = 0

local function regs()
  local s = cpu.state
  return string.format('pc=%06X sr=%04X sp=%06X a5=%06X a0=%06X a1=%06X a2=%06X d0=%08X d1=%08X d2=%08X d3=%08X',
    s['CURPC'].value, s['SR'].value, s['SP'].value, s['A5'].value, s['A0'].value, s['A1'].value,
    s['A2'].value, s['D0'].value, s['D1'].value, s['D2'].value, s['D3'].value)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      local nc = b(A.NCAND); if nc == 0 or nc > 8 then nc = 6 end
      local thr = nc - 1
      putb(A.TG, 0); putb(A.FMODE, 0); putb(A.POOL, 0xff)
      if MODE == 'ff' then
        putb(A.RM, 1); putb(A.GOLPE, thr); putb(A.FORCA, 0)
      elseif MODE == 'fa' then
        putb(A.RM, 2); putb(A.POOL, 1 << thr); putb(A.FMODE, 1)
      else
        putb(A.RM, 1); putb(A.GOLPE, thr); putb(A.FORCA, 4)
      end
      io.write(string.format('V18B %s f=%d LUTA mode=%d ncand=%d thr=%d %s\n', TAG, frame, b(A.RM), nc, thr, regs()))
      io.flush()
      phase, t0 = 'fight', frame
    end
    if frame > 12000 then io.write('V18B FAIL_NOFIGHT ' .. TAG .. '\n'); io.flush(); manager.machine:exit() end
    return
  end
  rel = frame - t0
  local dx = w(P2 + 6) - w(P1 + 6)
  hold(p1R, dx > 12); hold(p1L, dx < -12)
  if math.abs(dx) <= 12 then hold(p1R, false); hold(p1L, false) end
  if rel % 70 == 0 then pulse(p1HP, 4) end

  local sig = table.concat({ b(P2 + 3), b(P2 + 4), w(P2 + 6), w(P2 + 8), b(P1 + 3), b(P1 + 4), w(P1 + 6), w(P1 + 8) }, ',')
  local line = string.format('%02X%d%04X%02X%02X', b(A.KIND), b(A.RSTR), w(A.INJW) * 65536 + w(A.INJW), b(A.INJCNT), b(A.WIN))
  if sig ~= prev_sig or line ~= prev_line then
    io.write(string.format('V18B %s f=%d rel=%d g=%04X st2=%02X/%02X x2=%d st1=%02X/%02X x1=%d | rm=%d gp=%d fc=%d fmode=%d id=%d str=%d kind=%d arm=%d win=%d cnt=%d injw=%04X apply=%d fired=%d gh=%d len=%d pos=%d seq=%d\n',
      TAG, frame, rel, w(0xff8008), b(P2 + 3), b(P2 + 4), w(P2 + 6), b(P1 + 3), b(P1 + 4), w(P1 + 6),
      b(A.RM), b(A.GOLPE), b(A.FORCA), b(A.FMODE), b(A.RID), b(A.RSTR), b(A.KIND), b(A.ARM), b(A.WIN),
      b(A.INJCNT), w(A.INJW), w(A.APPLY), w(A.FIRED), b(A.GH_STATE), w(A.GH_LEN), w(A.GH_POS), w(A.GH_SEQ)))
    io.flush(); prev_line = line
  end
  if b(A.INJCNT) == 8 and b(A.KIND) == 1 then agarroes = agarroes + 1 end
  prev_sig = sig

  if sig == frozen_sig then frozen = frozen + 1 else frozen = 0; frozen_sig = sig end
  if frozen == 240 and dumped == 0 then
    dumped = 1
    io.write(string.format('V18B %s TRAVADO1 f=%d rel=%d sig=%s %s\n', TAG, frame, rel, sig, regs()))
    io.flush()
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'travado.png') end)
  end
  if dumped == 1 and frozen >= 300 then
    dumped = 2
    io.write(string.format('V18B %s TRAVADO2 f=%d rel=%d %s\n', TAG, frame, rel, regs()))
    io.flush()
    io.write(string.format('V18B %s FIM %s frames=%d agarrao=%d\n', TAG, rel >= 1500 and 'LIMITE' or 'TRAVOU', rel, agarroes))
    io.flush()
    manager.machine:exit()
  end
  if rel > 1500 and dumped == 0 then
    io.write(string.format('V18B %s VIVO f=%d rel=%d agarrao=%d fired=%d apply=%d %s\n', TAG, frame, rel, agarroes, w(A.FIRED), w(A.APPLY), regs()))
    io.flush()
    manager.machine:exit()
  end
end)
