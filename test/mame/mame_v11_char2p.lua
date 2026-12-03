-- QA V11 em modo 2 jogadores: o P2 (dummy, sem humano no manche) e escolhido por toques
-- no manche do P2 na tela de selecao (V11_ROW = toques para baixo, V11_COL = toques para a
-- direita).  Na luta, o P1 anda e bate; o modo FIXO deve reverter com o golpe do catalogo
-- daquele personagem.  O personagem efetivo sai de REV2_CHAR (lido do proprio objeto).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V11_OUT') or (ROOT .. 'reversal_impl/qa/v11/char2p/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local ROW = tonumber(os.getenv('V11_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V11_COL') or '0', 10) or 0
local TAG = 'r' .. ROW .. 'c' .. COL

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
local REV_MODE, REV_ID, REV_STR = 0xff7950, 0xff7956, 0xff7957
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_DEFPICK = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7ac9
local R2_IDNOW, R2_STRNOW, R2_CHAR = 0xff7aca, 0xff7acb, 0xff7acc
local R2_NAMEBUF = 0xff7ad4
local D_HOOK, D_APPLY, D_FIRED, D_EPIS, D_EXPIRE, D_P2OK = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6, 0xff796e
local P1, P2 = 0xff844e, 0xff884e
local ST2, CH2, HP1 = P2 + 3, P2 + 0x391, P1 + 0x2A
local function nm(a)
  local s = ''
  for i = 0, 7 do local c = b(a + i); if c == 0 then break end; s = s .. string.char(c) end
  return s
end
local function log(t)
  print(string.format('V11P %-8s %-12s f=%d g=%04X char=%02X ncand=%d defer=%d golpe=%d forca=%d idnow=%d strnow=%d nome=%s | hook=%d p2ok=%d apply=%d fired=%d epis=%d exp=%d st2=%02X sp86=%d sp88=%d hp1=%04X hp2=%04X',
    TAG, t, frame_now(), w(0xff8008), b(R2_CHAR), b(R2_NCAND), b(R2_DEFPICK), b(R2_GOLPE), b(R2_FORCA),
    b(R2_IDNOW), b(R2_STRNOW), nm(R2_NAMEBUF),
    w(D_HOOK), w(D_P2OK), w(D_APPLY), w(D_FIRED), w(D_EPIS), w(D_EXPIRE), b(ST2),
    b(P2 + 0x86), b(P2 + 0x88), w(HP1), w(P2 + 0x2A)))
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local right, punch = in0.fields['P1 Right'], in0.fields['P1 Button 1']
local p2r, p2d, p2b = in0.fields['P2 Right'], in0.fields['P2 Down'], in0.fields['P2 Button 1']
local frame, releases = 0, {}
function frame_now() return frame end
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end

-- plano de toques no manche do P2 (durante a selecao)
local plan = {}
for i = 1, ROW do plan[#plan + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end, tag = 'down' .. i } end
for i = 1, COL do plan[#plan + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end, tag = 'right' .. i } end
plan[#plan + 1] = { f = 2900, act = function() pulse(p2b, 4) end, tag = 'confirmar_p2' }
local pi, mode, t0, hp1_top = 1, 'boot', nil, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 then pulse(coin, 6) end
    if frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #plan and frame >= plan[pi].f do
      local st = plan[pi]; pi = pi + 1
      io.write(string.format('V11P %s toque=%s f=%d cursor_p2=%02X\n', TAG, st.tag, frame, b(CH2)))
      st.act()
    end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      io.write(string.format('V11P %s LUTA f=%d char_p2=%02X\n', TAG, frame, b(CH2)))
      putb(REV_MODE, 1)
      hp1_top = w(HP1)
    elseif frame > 9000 then print('V11P ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  elseif mode == 'fight' then
    if frame < t0 + 60 then return end
    local dx = math.abs(w(P2 + 6) - w(P1 + 6))
    hold(right, dx > 40)
    if frame % 14 == 0 then pulse(punch, 3) end
    local s2 = b(ST2)
    if w(D_EPIS) > 0 and (s2 == 0x0a or s2 == 0x0c or s2 == 0x14) then
      log(string.format('DUMMY_AGIU st2=%02X', s2))
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'acao-' .. TAG .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11P ' .. TAG .. ' OK'); manager.machine:exit()
    elseif w(HP1) < (hp1_top or 0x7fff) then
      log('DANO_P1')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'dano-' .. TAG .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11P ' .. TAG .. ' OK'); manager.machine:exit()
    elseif w(D_FIRED) > 0 and frame > t0 + 150 then
      log('FIRED')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'fire-' .. TAG .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11P ' .. TAG .. ' OK'); manager.machine:exit()
    elseif frame > t0 + 2400 then
      log('TIMEOUT')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'miss-' .. TAG .. '-' .. string.format('%02X', b(R2_CHAR)) .. '.png') end)
      print('V11P ' .. TAG .. ' NOFIRE'); manager.machine:exit()
    end
  end
end)
