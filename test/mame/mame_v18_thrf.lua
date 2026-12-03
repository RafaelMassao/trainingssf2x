-- V18Y: reproduz o relato do usuario "no agarrao, forca FRACA trava o jogo", sobre os
-- chips V17d intactos. Modos (env V18Y_MODE):
--   ok  = FIXO, candidata AGARRAO, FORCA=FORTE  (controle, esperado disparar)
--   ff  = FIXO, candidata AGARRAO, FORCA=FRACO  (caso relatado)
--   fa  = ALEAT, pool = so AGARRAO, FORCA do sorteio = FRACO
-- Loga a palavra injetada (REV2_INJW), REV_STR/REV_ID/REV2_KIND e detecta travamento por
-- assinatura de estado/posicao dos dois objetos.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(CHIP, 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0 = ports[':IN0']
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1R, p1L = in0.fields['P1 Right'], in0.fields['P1 Left']
local p1HP, p1MP, p1LP = in0.fields['P1 Button 3'], in0.fields['P1 Button 2'], in0.fields['P1 Button 1']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local MODE = os.getenv('V18Y_MODE') or 'ff'
local A = {
  RM = 0xff7950, TG = 0xff7951, RID = 0xff7956, RSTR = 0xff7957, WIN = 0xff7955,
  GOLPE = 0xff7ac6, FORCA = 0xff7ac7, NCAND = 0xff7ac8, IDNOW = 0xff7aca, STRNOW = 0xff7acb,
  POOL = 0xff7ace, FMODE = 0xff7acf, ARM = 0xff7952, EPIS = 0xff7953,
  ARMST = 0xff7963, INJW = 0xff7afa, KIND = 0xff7afd, INJCNT = 0xff7afc,
  APPLY = 0xff7af2, FIRED = 0xff7af4, EXPIRE = 0xff7af6,
}
local P2, P1 = 0xff884e, 0xff844e
local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end

local phase, t0, rel, prev_sig, frozen, prev_line = 'boot', nil, 0, '', 0, ''
local agarroes, epis = 0, 0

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
      io.write(string.format('V18Y %s LUTA f=%d ncand=%d idx_agarrao=%d rm=%d golpe=%d forca=%d pool=%02X fmode=%d id=%d str=%d kind=%d\n',
        MODE, frame, nc, thr, b(A.RM), b(A.GOLPE), b(A.FORCA), b(A.POOL), b(A.FMODE), b(A.RID), b(A.RSTR), b(A.KIND)))
      io.flush()
      phase, t0 = 'fight', frame
    end
    if frame > 12000 then io.write('V18Y FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  rel = frame - t0
  local dx = w(P2 + 6) - w(P1 + 6)
  hold(p1R, dx > 12); hold(p1L, dx < -12)
  if math.abs(dx) <= 12 then hold(p1R, false); hold(p1L, false) end
  if rel % 70 == 0 then pulse(p1HP, 4) end

  local sig = table.concat({ b(P2 + 3), b(P2 + 4), w(P2 + 6), w(P2 + 8), b(P1 + 3), b(P1 + 4), w(P1 + 6), w(P1 + 8) }, ',')
  local line = string.format('%02X%d%04X%02X%02X', b(A.KIND), b(A.RSTR), b(A.INJW) * 65536 + w(A.INJW), b(A.INJCNT), b(A.WIN))
  if sig ~= prev_sig or line ~= prev_line then
    io.write(string.format('V18Y %s f=%d rel=%d g=%04X st2=%02X/%02X x2=%d st1=%02X/%02X x1=%d | rm=%d gp=%d fc=%d fmode=%d | id=%d str=%d kind=%d arm=%d epis=%d win=%d cnt=%d injw=%04X armst=%02X apply=%d fired=%d exp=%d\n',
      MODE, frame, rel, w(0xff8008), b(P2 + 3), b(P2 + 4), w(P2 + 6), b(P1 + 3), b(P1 + 4), w(P1 + 6),
      b(A.RM), b(A.GOLPE), b(A.FORCA), b(A.FMODE), b(A.RID), b(A.RSTR), b(A.KIND), b(A.ARM), b(A.EPIS), b(A.WIN),
      b(A.INJCNT), w(A.INJW), b(A.ARMST), w(A.APPLY), w(A.FIRED), w(A.EXPIRE)))
    io.flush()
    prev_line = line
  end
  if b(A.INJCNT) == 8 and b(A.KIND) == 1 then agarroes = agarroes + 1 end
  prev_sig = sig
  if sig == '' then prev_sig = sig end
  frozen = (sig == frozen_sig) and (frozen + 1) or 0
  if frozen == 0 then frozen_sig = sig end
  if frozen == 240 then
    io.write(string.format('V18Y TRAVADO f=%d rel=%d sig=%s kind=%d str=%d injw=%04X cnt=%d win=%d apply=%d fired=%d\n',
      frame, rel, sig, b(A.KIND), b(A.RSTR), w(A.INJW), b(A.INJCNT), b(A.WIN), w(A.APPLY), w(A.FIRED)))
    io.flush()
    pcall(function() manager.machine.screens[':screen']:snapshot(ROOT .. 'reversal_impl/qa/v18/thrf/' .. MODE .. '-travado.png') end)
    manager.machine:exit()
  end
  if rel > 1500 then
    io.write(string.format('V18Y FIM %s frames=%d agarrao_pressao=%d fired=%d apply=%d exp=%d trav=%d\n',
      MODE, rel, agarroes, w(A.FIRED), w(A.APPLY), w(A.EXPIRE), frozen))
    io.flush()
    manager.machine:exit()
  end
end)
