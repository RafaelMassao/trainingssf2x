-- QA multi-personagem da V11.
-- Entra em 1P, navega o cursor de selecao ate o personagem pedido (V11_CHAR) e, ja na luta,
-- liga o motor com REV2_TARGET=1 (o dummy passa a ser o P1) em modo FIXO.
-- Criterio: o P1, ao apanhar da CPU, executa o especial do catalogo (estado 0C + spid igual).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V11_OUT') or (ROOT .. 'reversal_impl/qa/v11/char/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local TARGET = tonumber(os.getenv('V11_CHAR') or '4', 16) or 4
local TRIG   = tonumber(os.getenv('V11_TRIG') or '0', 10) or 0

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local function l32(a) return p:read_u32(a) % 0x1000000 end

local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951
local R2_TARGET, R2_GOLPE, R2_FORCA, R2_NCAND, R2_DEFPICK = 0xff7ac0, 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7ac9
local R2_IDNOW, R2_STRNOW, R2_CHAR, R2_TBLBASE = 0xff7aca, 0xff7acb, 0xff7acc, 0xff7ad0
local D_HOOK, D_APPLY, D_FIRED, D_EPIS = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960
local P1, P2 = 0xff844e, 0xff884e
local ST1, CH1, SP86, SP88, HP2 = P1 + 3, P1 + 0x391, P1 + 0x86, P1 + 0x88, P2 + 0x2A
local NAME1 = P1 + 0x3a0
local function nm(a)
  local s = ''
  for i = 0, 7 do local c = b(a + i); if c == 0 then break end; s = s .. string.char(c) end
  return s
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local right, left, down, up = in0.fields['P1 Right'], in0.fields['P1 Left'],
                              in0.fields['P1 Down'], in0.fields['P1 Up']
local b1 = in0.fields['P1 Button 1']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function report(t, extra)
  print(string.format('V11C %s c=%02X f=%d g=%04X st1=%02X golpe=%d forca=%d ncand=%d defer=%d idnow=%d strnow=%d base=%06X exp=%d sp86=%d sp88=%d hook=%d apply=%d fired=%d epis=%d hp2=%04X %s',
    t, TARGET, frame, w(0xff8008), b(ST1), b(R2_GOLPE), b(R2_FORCA), b(R2_NCAND), b(R2_DEFPICK),
    b(R2_IDNOW), b(R2_STRNOW), l32(R2_TBLBASE),
    (function() local base = l32(R2_TBLBASE); if base == 0 then return -1 end
      return b(base + 12 * b(R2_DEFPICK)) end)(),
    b(SP86), b(SP88), w(D_HOOK), w(D_APPLY), w(D_FIRED), w(D_EPIS), b(HP2) * 256 + b(HP2 + 1), extra or ''))
end

local DIRS = { { k = right, n = 'R' }, { k = down, n = 'D' }, { k = left, n = 'L' }, { k = up, n = 'U' } }
local phase, didx, stuck, presses, last_char, next_press, confirmed, hp_before = 'boot', 1, 0, 0, nil, 0, false, nil
local fight_at, engine_at = nil, nil
local function setup() engine_at = frame end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1400 then phase = 'nav'; last_char = b(CH1) end
  elseif phase == 'nav' then
    if w(0xff8008) == 0x0a then
      phase = 'fight'; setup()
      print(string.format('V11C LUTA SEM CONFIRMAR c=%02X f=%d', b(CH1), frame))
      return
    end
    local cur = b(CH1)
    if cur > 0x0f then return end
    if cur == TARGET then
      if not confirmed then
        confirmed = true; pulse(b1, 4)
        print(string.format('V11C NAV_OK c=%02X f=%d presses=%d', cur, frame, presses))
        phase = 'waitfight'; fight_at = frame
      end
    elseif frame >= next_press then
      if cur ~= last_char then stuck = 0 else stuck = stuck + 1 end
      last_char = cur
      if stuck >= 6 then stuck = 0; didx = (didx % 4) + 1 end
      local d = DIRS[didx]
      pulse(d.k, 2)
      presses = presses + 1
      next_press = frame + 8
      if presses % 16 == 0 then report('NAV', 'cur=' .. string.format('%02X', cur) .. ' dir=' .. d.n) end
      if presses > 240 then phase = 'fail'; print('V11C FAIL_NAV') end
    end
  elseif phase == 'waitfight' then
    if w(0xff8008) == 0x0a then
      phase = 'fight'; setup()
      print(string.format('V11C LUTA c=%02X f=%d', b(CH1), frame))
      report('LUTA')
    elseif frame > fight_at + 1200 then phase = 'fail'; print('V11C FAIL_SELECT_TIMEOUT') end
  elseif phase == 'fight' then
    if engine_at and frame == engine_at + 30 then
      hp_before = b(HP2) * 256 + b(HP2 + 1)
      putb(R2_TARGET, 1); putb(REV_TRIGGER, TRIG); putb(REV_MODE, 1)
      report('ENGINE_ON')
    end
    if w(D_FIRED) > 0 then
      report('FIRED')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'fire-' .. string.format('%02X', TARGET) .. '.png') end)
      if frame > engine_at + 120 then phase = 'done'; report('RESULT'); print('V11C OK'); manager.machine:exit() end
    elseif frame > engine_at + 2600 then
      report('RESULT')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'miss-' .. string.format('%02X', TARGET) .. '.png') end)
      phase = 'done'; print('V11C NOFIRE'); manager.machine:exit()
    elseif frame % 300 == 0 then
      report('TICK')
    end
  end
end)
