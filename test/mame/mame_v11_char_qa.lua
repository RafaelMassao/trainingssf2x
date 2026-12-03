-- QA de catálogo por personagem (V11), sem mexer na tela de seleção.
-- 1P: o P2 é a CPU com personagem sorteado pelo jogo. O motor observa o P2 (dummy,
-- REV2_TARGET=0), o script anda com o P1 e bate; quando o P2 apanha, o modo FIXO deve
-- disparar o especial que o catálogo indica para AQUELE personagem.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V11_OUT') or (ROOT .. 'reversal_impl/qa/v11/charqa/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local SEED = tonumber(os.getenv('V11_SEED') or '0', 10) or 0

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
local REV_MODE, REV_ID, REV_STR = 0xff7950, 0xff7956, 0xff7957
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_DEFPICK = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7ac9
local R2_IDNOW, R2_STRNOW, R2_CHAR, R2_LASTCHAR = 0xff7aca, 0xff7acb, 0xff7acc, 0xff7acd
local R2_NAMEBUF = 0xff7ad4
local D_HOOK, D_APPLY, D_FIRED, D_EPIS, D_EXPIRE = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6
local P1, P2 = 0xff844e, 0xff884e
local ST2, CH2, HP1, HP2 = P2 + 3, P2 + 0x391, P1 + 0x2A, P2 + 0x2A
local function nm(a)
  local s = ''
  for i = 0, 7 do local c = b(a + i); if c == 0 then break end; s = s .. string.char(c) end
  return s
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local right, punch = in0.fields['P1 Right'], in0.fields['P1 Button 1']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function log(t)
  print(string.format('V11Q s=%d %-10s f=%d g=%04X char=%02X last=%02X ncand=%d defer=%d golpe=%d forca=%d idnow=%d strnow=%d nome=%s | hook=%d apply=%d fired=%d epis=%d exp=%d st2=%02X sp86=%d sp88=%d hp1=%04X',
    SEED, t, frame, w(0xff8008), b(R2_CHAR), b(R2_LASTCHAR), b(R2_NCAND), b(R2_DEFPICK), b(R2_GOLPE), b(R2_FORCA),
    b(R2_IDNOW), b(R2_STRNOW), nm(R2_NAMEBUF),
    w(D_HOOK), w(D_APPLY), w(D_FIRED), w(D_EPIS), w(D_EXPIRE), b(ST2), b(P2 + 0x86), b(P2 + 0x88), w(HP1)))
end
local off = SEED * 37
local mode, t0, hp1_start = 'boot', nil, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 + off then pulse(coin, 6) end
    if frame == 1130 + off then pulse(coin, 6) end
    if frame == 1180 + off then pulse(s1, 6) end
    if w(0xff8008) == 0x0a and frame > 1400 + off then
      mode = 'fight'; t0 = frame
      print(string.format('V11Q s=%d LUTA f=%d char_p2=%02X', SEED, frame, b(CH2)))
      putb(REV_MODE, 1)
    elseif frame > 9000 then print('V11Q s=' .. SEED .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  elseif mode == 'fight' then
    if frame < t0 + 60 then return end
    local dx = math.abs(w(P2 + 6) - w(P1 + 6))
    hold(right, dx > 40)
    if frame % 14 == 0 then pulse(punch, 3) end
    if w(D_FIRED) > 0 and frame > t0 + 150 then
      log('FIRED'); mode = 'done'
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'fire-s' .. SEED .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11Q s=' .. SEED .. ' OK'); manager.machine:exit()
    elseif frame > t0 + 3000 then
      log('TIMEOUT'); mode = 'done'
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'miss-s' .. SEED .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11Q s=' .. SEED .. ' NOFIRE'); manager.machine:exit()
    elseif frame % 400 == 0 then log('TICK') end
  end
end)
