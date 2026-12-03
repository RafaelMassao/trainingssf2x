-- V17d: o caso que o usuario relatou.
--   dummy com DIRECAO TRAVADA no menu em BAIXO DIREITA (guarda baixa perpetua),
--   P1 cola e da soco MEDIO sem segurar direcao junto (senao seria agarrão do
--   P1, nao soco) -> o golpe ENCARNA na defesa, e depois disso o agarrão de
--   reversao deve sair.  Grava todos os frames em volta de cada toque.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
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
local REV_MODE, REV_ARM, REV_WINDOW = 0xff7950, 0xff7952, 0xff7955
local D_APPLY, D_FIRED, D_EXPIRE = 0xff7af2, 0xff7af4, 0xff7af6
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_ARMST, R2_KIND = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7963, 0xff7afd
local I_INJCNT, I_INJW, FZLIVE = 0xff7afc, 0xff7afa, 0xff7ac1
local DIR_MODE, DIR_WORD = 0xff7f34, 0xff7f36

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left = f1('P1 Right'), f1('P1 Left')
local MP = f1('P1 Button 2')

local frame, releases, started, t0 = 0, {}, false, nil
local function pulse(k, n)
  if not k then return end
  k:set_value(1)
  releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v)
  if not k then return end
  if v then k:set_value(1) else k:clear_value() end
end

local CLAG = 0
local FZ, BLOCK, ST8, ST0E, ST14, THROWS, TOUCHF, LAGS = 0, 0, 0, 0, 0, 0, -9999, {}
local st1_prev, apply0, busy_until = 0, 0, -99
local CONTACTOS, fz_prev = 0, 0
local LEN = 460

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not started then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a and frame > 1500 then
      started = true; t0 = frame; apply0 = w(D_APPLY)
      putb(REV_MODE, 1)
      putb(R2_FORCA, 4)
      putb(R2_GOLPE, math.max(0, b(R2_NCAND) - 1))     -- candidata AGARRAO
      putb(DIR_MODE, 3); putw(DIR_WORD, 0xfaff)         -- BAIXO DIREITA (guarda baixa)
      print('V17B2 LUTA f=' .. frame .. ' ncand=' .. b(R2_NCAND) .. ' golpe=' .. b(R2_GOLPE)
        .. ' dir=' .. b(DIR_MODE) .. ' word=' .. string.format('%04X', w(DIR_WORD)))
      io.flush()
    elseif frame > 9000 then print('V17B2 FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end
  local rel = frame - t0
  local dx = w(P2 + 6) - w(P1 + 6)
  local adx = math.abs(dx)
  -- direcao segurada JUNTO com o botao vira agarrão do P1, nao soco: o ciclo
  -- solta a direcao antes de bater (ai o golpe encosta na guarda) e so anda
  -- fora da janela do golpe.
  if adx <= 46 and rel % 20 == 1 then pulse(MP, 4); busy_until = rel + 5 end
  local walking = rel > busy_until
  hold(right, walking and dx > 38)
  hold(left, walking and dx < -38)
  if adx <= 38 then hold(right, false); hold(left, false) end

  local st1, st2 = b(P1 + 3), b(P2 + 3)
  local fz2 = b(P2 + 0x47)
  if fz2 ~= 0 then FZ = FZ + 1; TOUCHF = frame; if fz_prev == 0 then CONTACTOS = CONTACTOS + 1; CLAG = 0 end end
  fz_prev = fz2
  if st2 == 0x08 then ST8 = ST8 + 1 end
  if st2 == 0x08 and fz2 ~= 0 then BLOCK = BLOCK + 1 end
  if st2 == 0x0e then ST0E = ST0E + 1 end
  if st2 == 0x14 then ST14 = ST14 + 1 end
  local thr = 0
  if st1 == 0x14 and st1_prev ~= 0x14 then
    thr = 1; THROWS = THROWS + 1
    LAGS[#LAGS + 1] = frame - TOUCHF
  end
  st1_prev = st1
  local near_touch = true
  if thr == 1 or near_touch or (rel <= 6) or (rel % 40 == 0) then
    print(string.format('V17B2 t=%d dx=%d st1=%02X st2=%02X sub2=%02X fz2=%d | arm=%d win=%d armst=%02X fzl=%d cnt=%d inj=%04X apply=%d fired=%d exp=%d%s',
      rel, dx, st1, st2, b(P2 + 4), fz2, b(REV_ARM), b(REV_WINDOW), b(R2_ARMST), b(FZLIVE), b(I_INJCNT), w(I_INJW),
      w(D_APPLY) - apply0, w(D_FIRED), w(D_EXPIRE), thr == 1 and '  <<< AGARRAO NO P1' or ''))
    io.flush()
  end
  if rel >= LEN then
    print(string.format('V17B2 RESUMO frames=%d freeze=%d TOQUES=%d BLOQUEIO=%d st08=%d st0E=%d st14=%d AGARRAES=%d lag[%s] apply=%d fired=%d',
      rel, FZ, CONTACTOS, BLOCK, ST8, ST0E, ST14, THROWS, table.concat(LAGS, ','), w(D_APPLY) - apply0, w(D_FIRED)))
    putb(REV_MODE, 0); putb(DIR_MODE, 0)
    io.flush(); manager.machine:exit()
  end
  if frame > 16000 then print('V17B2 TIMEOUT'); manager.machine:exit() end
end)
