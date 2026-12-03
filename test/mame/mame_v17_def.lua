-- V17: cenario exato do item 1 do usuario.
--   dummy abaixado defendendo para um lado, P1 cola e bate.  O agarrão de
--   reversao NAO pode nascer antes do golpe encostar (na defesa nem fora dela);
--   so depois de haver contato real (congelamento de hit / dano / queda).
-- Fases: A guarda-direita motor LIGADO, B guarda-esquerda motor LIGADO,
--        C guarda-direita motor PARADO (controle), D pulo nas costas batendo.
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

local P1, P2 = 0xff844e, 0xff884e
local REV_MODE, REV_ARM, REV_WINDOW = 0xff7950, 0xff7952, 0xff7955
local D_APPLY, D_FIRED = 0xff7af2, 0xff7af4
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_ARMST, R2_KIND = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7963, 0xff7afd
local I_INJCNT, FZLIVE, R_PREV = 0xff7afc, 0xff7ac1, 0xff795d

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left, up1 = f1('P1 Right'), f1('P1 Left'), f1('P1 Up')
local MP, HP = f1('P1 Button 2'), f1('P1 Button 3')
local p2d, p2r, p2l = f1('P2 Down'), f1('P2 Right'), f1('P2 Left')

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

local PHASE = {
  { n = 'A_guarda_dir',  mode = 1, guard = 'r', jump = false },
  { n = 'B_guarda_esq',  mode = 1, guard = 'l', jump = false },
  { n = 'C_motor_parado', mode = 0, guard = 'r', jump = false },
  { n = 'D_pulo_costas', mode = 1, guard = 'r', jump = true },
}
local LEN = 340
local ph, rel, t0, acc, st1_prev, lasttouch, started = 1, 0, nil, nil, 0, -9999, false

local function newacc(name)
  return { name = name, f = 0, fz = 0, blk = 0, hurt = 0, kd = 0, throws = 0, prem = 0,
           minlag = 9999, lags = {}, apply0 = w(D_APPLY), fired0 = w(D_FIRED) }
end
local function rep(a)
  print(string.format('V17DEF %s frames=%d contato=%d bloqueio=%d dano=%d quedasP2=%d | AGARRAES=%d sem_contato=%d lag_min=%d lag[%s] apply+%d fired+%d',
    a.name, a.f, a.fz, a.blk, a.hurt, a.kd, a.throws, a.prem, a.minlag == 9999 and -1 or a.minlag,
    table.concat(a.lags, ','), w(D_APPLY) - a.apply0, w(D_FIRED) - a.fired0))
  io.flush()
end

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
      started = true; t0 = frame; rel = 0
      acc = newacc(PHASE[1].n)
      putb(REV_MODE, PHASE[1].mode)
      putb(R2_FORCA, 4)
      putb(R2_GOLPE, math.max(0, b(R2_NCAND) - 1))   -- candidata AGARRAO
      print('V17DEF LUTA f=' .. frame .. ' ncand=' .. b(R2_NCAND) .. ' golpe=' .. b(R2_GOLPE))
      io.flush()
    elseif frame > 9000 then print('V17DEF FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end

  rel = rel + 1
  local cfg = PHASE[ph]
  local dx = w(P2 + 6) - w(P1 + 6)
  local adx = math.abs(dx)
  -- dummy: abaixado defendendo para o lado pedido (como no menu DIR do usuario)
  hold(p2d, cfg.guard ~= nil)
  hold(p2r, cfg.guard == 'r'); hold(p2l, cfg.guard == 'l')
  -- P1 cola e bate; na fase D pula por cima batendo no ar
  if cfg.jump then
    if rel % 46 == 0 then pulse(up1, 10); pulse(HP, 4) end
    hold(right, dx > 6); hold(left, dx < -6)
  else
    -- anda ate perto e so ai aperta botao (igual ao gesto do usuario)
    hold(right, dx > 28); hold(left, dx < -28)
    if adx <= 28 then hold(right, false); hold(left, false) end
    if adx <= 56 then
      if rel % 26 == 0 then pulse(MP, 3) end
      if rel % 26 == 13 then pulse(HP, 3) end
    end
  end

  local st1, st2 = b(P1 + 3), b(P2 + 3)
  local fz2 = b(P2 + 0x47)
  local touch = (fz2 ~= 0) or (st2 == 0x0e) or (st2 == 0x14)
  if touch then lasttouch = frame end
  if acc then
    acc.f = acc.f + 1
    if fz2 ~= 0 then acc.fz = acc.fz + 1 end
    if st2 == 0x08 and fz2 ~= 0 then acc.blk = acc.blk + 1 end
    if st2 == 0x0e then acc.hurt = acc.hurt + 1 end
    if st2 == 0x14 then acc.kd = acc.kd + 1 end
    if st1 == 0x14 and st1_prev ~= 0x14 then           -- P1 foi ARREMESSADO
      acc.throws = acc.throws + 1
      local lag = frame - lasttouch
      acc.lags[#acc.lags + 1] = lag
      if lag < acc.minlag then acc.minlag = lag end
      if lag > 60 then
        acc.prem = acc.prem + 1                        -- sem contato recente = BUG
        print(string.format('V17DEF %s AGARRAO_SEM_CONTATO t=%d lag=%d dx=%d st2=%02X armst=%02X fzl=%d cnt=%d win=%d',
          acc.name, rel, lag, dx, st2, b(R2_ARMST), b(FZLIVE), b(I_INJCNT), b(REV_WINDOW)))
      end
      io.flush()
    end
    if rel % 40 == 0 then
      print(string.format('V17DEF %s t=%d dx=%d st1=%02X st2=%02X sub2=%02X fz2=%d arm=%d win=%d armst=%02X prev=%02X kind=%d cnt=%d fzl=%d apply=%d',
        acc.name, rel, dx, st1, st2, b(P2 + 4), fz2, b(REV_ARM), b(REV_WINDOW), b(R2_ARMST), b(R_PREV), b(R2_KIND), b(I_INJCNT), b(FZLIVE), w(D_APPLY)))
      io.flush()
    end
  end
  st1_prev = st1

  if rel >= LEN then
    rep(acc)
    ph = ph + 1
    if ph > #PHASE then
      putb(REV_MODE, 0)
      print('V17DEF FIM')
      io.flush()
      manager.machine:exit()
      return
    end
    cfg = PHASE[ph]
    acc = newacc(cfg.n); rel = 0
    putb(REV_MODE, cfg.mode)
    if cfg.mode == 1 then
      putb(R2_GOLPE, math.max(0, b(R2_NCAND) - 1))
      putb(R2_FORCA, 4)
    end
    print('V17DEF >> fase ' .. cfg.n .. ' mode=' .. cfg.mode .. ' f=' .. frame)
    io.flush()
  end
  if frame > 16000 then print('V17DEF TIMEOUT'); manager.machine:exit() end
end)
