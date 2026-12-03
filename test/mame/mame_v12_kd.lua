-- QA V12/V13: queda (kd), fim de combo (combo), dano comum (leve),
-- agarrao/reversal throw (thr) e prova do canal B de injecao (inj).
-- P2 = dummy escolhido por toques no manche do P2; P1 bate na cadencia do modo.
-- Veredito: fired>0 (canal nativo), dano no P1 (agarrão) ou deslocamento do P2 (inj).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V12_OUT') or (ROOT .. 'reversal_impl/qa/v12/kd/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local ROW = tonumber(os.getenv('V12_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V12_COL') or '0', 10) or 0
local MODE = os.getenv('V12_MODE') or 'kd'
local FMODE_WANT = tonumber(os.getenv('V12_FMODE') or '3', 10) or 3  -- modo frc (V15)
local DIRWANT = os.getenv('V12_DIRW') or 'r'   -- modo pbtn: direcao segurada (r/l)
local TAG = MODE .. '_r' .. ROW .. 'c' .. COL
  .. (MODE == 'frc' and ('_f' .. FMODE_WANT) or (MODE == 'pbtn' and ('_d' .. DIRWANT) or ''))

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
local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951
local R2_POOL = 0xff7ace   -- REV2_POOL: bit i = candidata i na lista
local R2_FMODE = 0xff7acf  -- REV2_FMODE (V15): 0 sorteia forca, 1 FRACO, 2 MEDIO, 3 FORTE
local R2_GOLPE, R2_FORCA, R2_NCAND, R2_IDNOW = 0xff7ac6, 0xff7ac7, 0xff7ac8, 0xff7aca
local R2_CHAR = 0xff7acc
local REV_ARM = 0xff7952
local D_HOOK, D_APPLY, D_FIRED, D_EPIS, D_EXPIRE = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6
local I_INJW, I_INJCNT, I_KIND, I_CNT = 0xff7afa, 0xff7afc, 0xff7afd, 0xff7afe
local I_INJB = I_CNT                         -- 0xFF7AFE agora e a mascara do botao
local P1, P2 = 0xff844e, 0xff884e
local HP1 = P1 + 0x2A
local HP2 = P2 + 0x2A
local R_WIN, R_PREV, ARMST = 0xff7955, 0xff795d, 0xff7963  -- V16: ARMST = estado que armou

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left = f1('P1 Right'), f1('P1 Left')
local LP, MP, HP = f1('P1 Button 1'), f1('P1 Button 2'), f1('P1 Button 3')
local HK = f1('P1 Button 6')
local p2r, p2d, p2b = f1('P2 Right'), f1('P2 Down'), f1('P2 Button 1')
local p2l, p2u = f1('P2 Left'), f1('P2 Up')
local down1 = f1('P1 Down')
local up1 = f1('P1 Up')
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end

local plan = {}
for i = 1, ROW do plan[#plan + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end } end
for i = 1, COL do plan[#plan + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end } end
plan[#plan + 1] = { f = 2900, act = function() pulse(p2b, 4) end }

local function log(why, extra)
  io.write(string.format('V12K %s %-12s f=%d char=%02X ncand=%d golpe=%d forca=%d idnow=%d | hook=%d apply=%d fired=%d epis=%d exp=%d st2=%02X st1=%02X hp1=%04X | kind=%d inj=%04X cnt=%d injb=%04X dx=%d %s\n',
    TAG, why, frame, b(R2_CHAR), b(R2_NCAND), b(R2_GOLPE), b(R2_FORCA), b(R2_IDNOW),
    w(D_HOOK), w(D_APPLY), w(D_FIRED), w(D_EPIS), w(D_EXPIRE), b(P2 + 3), b(P1 + 3), w(HP1),
    b(I_KIND), w(I_INJW), b(I_INJCNT), w(I_INJB), w(P2 + 6) - w(P1 + 6), extra or ''))
  io.flush()
end

local mode, t0, pi, hp1_top, fired_top, dano_p1 = 'boot', nil, 1, nil, 0, 0
local xbase, xbest, xbest_f, atk = nil, 0, 0, 0
local t_free, was_full, lag_min = nil, true, 999

local was_free, t_free, st_prev = true, nil, 0
local atk_evt, thr_evt, lag_atk_min, id_atk = 0, 0, 999, -1
local x_wake, big_evt, xmove_big_max, desde_big_min = nil, 0, 0, 9999
local st1_prev, drop_evt, drop_near, drop_far = 0, 0, 0, 0
local cruz, dx_sgn, st1hist = 0, 0, {}
local draw_hist, arm_prev = {}, 0   -- arm_prev virou contador de episodios
local forca_hist, forca_fora = {}, 0
local armed_hist, armed_evt, hp2_top, hp2_evt = {}, 0, nil, 0
local apply_top = 0
local fz2nz, fz2max, fz1nz, st08nz = 0, 0, 0, 0   -- amostras de hit-freeze (+0x47)
local GUARDMODE = (MODE == 'pbtn' or MODE == 'pfar' or MODE == 'pnone' or MODE == 'pstand')
-- pstand = pfar sem a postura de guarda: se ai armarmos, o "08" de longe era CONTATO
-- real (o soco alcancar); se nao armarmos, o 08 vinha da POSTURA (bug 2).
-- pbtn: guarda baixa + P1 cola e aperta | pfar: mesma postura, P1 aperta mas fica
-- longe (teleporte) | pnone: mesma postura, P1 nao aperta nada.  Se pfar/pnone
-- armar, o estado 08 e a postura de guarda e nao um bloqueio -> gatilho sem contato.
local function thr_step()
  local st  = b(P2 + 3)
  local sub = b(P2 + 4)
  local free = (st == 0x00 or st == 0x02) and (sub ~= 0x06)
  if w(REV_ARM) > 0 then
    if free and not was_free then
      t_free = frame
      x_wake = w(P2 + 6)
      if st_prev == 0x14 or st_prev == 0x06 then                 -- acabou de levantar: cola o P1 na
        local nx = w(P2 + 6) - 36              -- caixa de agarrão (andaime de bancada)
        if nx > 0x40 then putw(P1 + 6, nx) end
      end
      log('WAKE', 'de=' .. string.format('%02X', st_prev)
        .. ' colado=' .. (st_prev == 0x14 and 1 or 0)
        .. ' dx=' .. (w(P2 + 6) - w(P1 + 6)))
    elseif (not free) and was_free then
      if st == 0x14 then
        log('GRABED', 'sub=' .. string.format('%02X', sub)
          .. ' tx2=' .. string.format('%04X', w(P2 + 0x64))
          .. ' tb1=' .. string.format('%04X', w(P1 + 0x6C)))
      else
        atk_evt = atk_evt + 1
        local lag = t_free and (frame - t_free) or -1
        if lag >= 0 and lag < lag_atk_min then
          lag_atk_min = lag; id_atk = w(P2 + 0x86)
        end
        log('ATAK', 'lag=' .. lag
          .. ' st2=' .. string.format('%02X', st) .. ' sub=' .. string.format('%02X', sub)
          .. ' id2=' .. string.format('%04X', w(P2 + 0x86))
          .. ' st1=' .. string.format('%02X', b(P1 + 3))
          .. ' d=' .. (0x7fff - w(HP1)))
      end
    end
  end
  local s1 = b(P1 + 3)
  if s1 == 0x14 and st1_prev ~= 0x14 and w(REV_ARM) > 0 then
    drop_evt = drop_evt + 1
    local dxa = math.abs(w(P2 + 6) - w(P1 + 6))
    local xm = x_wake and math.abs(w(P2 + 6) - x_wake) or -1
    local ds = t_free and (frame - t_free) or -1
    if dxa <= 60 and xm >= 0 and xm <= 6 then
      drop_near = drop_near + 1                  -- queda com P2 parado = agarrao
    else
      drop_far = drop_far + 1
    end
    log('PDROP', 'dx=' .. dxa .. ' xmove=' .. xm .. ' desde=' .. ds
      .. ' st2=' .. string.format('%02X', b(P2 + 3))
      .. ' sub2=' .. string.format('%02X', b(P2 + 4))
      .. ' id2=' .. string.format('%04X', w(P2 + 0x86))
      .. ' sub1=' .. string.format('%02X', b(P1 + 4)))
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-drop' .. drop_evt .. '.png') end)
  end
  st1_prev = s1
  was_free = free; st_prev = st
end


local hist, snaps = {}, 0
local function attack(rel)
  if MODE == 'kd' then                       -- um golpe forte por vez, com folga para a queda acabar
    if rel % 70 == 0 then pulse(HP, 4) end
  elseif MODE == 'thr' then                  -- queda + P1 colado, para o agarrão ter alcance na subida
    if rel % 100 == 0 then pulse(HP, 6) end
  elseif MODE == 'leve' then                 -- so dano comum (regressao da V11)
    if rel % 16 == 0 then pulse(LP, 3) end
  elseif MODE == 'cross' then                -- caso relatado: boneco agachado
    hold(p2r, true); hold(p2d, true)         -- defendendo, P1 a ~30 unidades
    if rel % 20 == 0 then pulse(LP, 3) end   -- apertando botao SEM acertar
  elseif MODE == 'guard' then                -- boneco passa o round inteiro em
    hold(p2d, true); hold(p2r, true)         -- guarda baixa (estado 06) e P1 so
    -- P1 nao aperta nada                      cola nele: nada pode sair
  elseif MODE == 'jump' then                 -- caso relatado: P1 SALTA POR CIMA
    if rel % 50 == 0 then pulse(up1, 10) end  -- sem apertar botao nenhum
  elseif MODE == 'xatk' then                 -- BUG 1: pula pras costas E bate no ar,
    if rel % 46 == 0 then pulse(up1, 10) end   -- sem nunca encostar no boneco
    if rel % 46 == 18 then pulse(HK, 4) end
    if rel % 46 == 24 then pulse(HP, 4) end
  elseif GUARDMODE then                      -- BUG 2: boneco agachado defendendo com
    hold(p2d, true)                           -- direcao segurada (r ou l) e P1 aperta
    hold(p2l, DIRWANT == 'l'); hold(p2r, DIRWANT == 'r')
    if MODE ~= 'pnone' and rel % 26 == 0 then pulse(LP, 3) end
    if MODE == 'pbtn' then                     -- soco agachado: empe na guarda baixa
      hold(down1, true)                          -- (em pe, o LP passa por cima do boneco
      if rel % 26 == 4 then pulse(MP, 3) end     --  agachado e nao bloqueia: fz=0)
    end
    if MODE == 'pstand' then                  -- pstand: solta a postura, so o P1 aperta
      hold(p2d, false); hold(p2l, false); hold(p2r, false)
    end
  elseif MODE == 'rnd' or MODE == 'pool' or MODE == 'frc' then -- REV=ALEAT: a CANDIDATA tem de variar
    if rel % 70 == 0 then pulse(HP, 4) end   -- (kd de bancada)
    if MODE == 'pool' then putb(R2_POOL, 0x14) end  -- so as candidatas 2 e 4
  elseif MODE == 'idle' then                 -- P1 cola no boneco sem apertar nada
    -- nada: sem botao, sem ataque
  elseif MODE == 'grab' then                 -- P1 agarra o dummy (borda frente+forte repetida)
    if rel % 40 == 0 then pulse(HP, 6) end
  else                                       -- combo: rajada curta de medio e fecho forte
    local k = rel % 200
    if k == 0 then pulse(LP, 3) elseif k == 14 then pulse(MP, 3) elseif k == 28 then pulse(HP, 4)
    elseif k == 60 then pulse(LP, 3) elseif k == 74 then pulse(MP, 3) elseif k == 88 then pulse(HK, 4) end
  end
end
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
    while pi <= #plan and frame >= plan[pi].f do local st = plan[pi]; pi = pi + 1; st.act() end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      putb(REV_MODE, (MODE == 'rnd' or MODE == 'pool' or MODE == 'frc') and 2 or 1)
      putb(REV_TRIGGER, 0)
      if MODE == 'frc' then putb(R2_FMODE, FMODE_WANT) end  -- V15: forca do sorteio
      if MODE == 'thr' or MODE == 'idle' or MODE == 'cross' or MODE == 'guard' or MODE == 'jump'
        or MODE == 'xatk' or GUARDMODE then
        putb(R2_GOLPE, math.max(0, b(R2_NCAND) - 1))   -- candidata AGARRAO (ultima da lista)
        putb(R2_FORCA, 4)                              -- FORTE
      elseif MODE == 'grab' then
        putb(R2_GOLPE, 2)                              -- especial normal: teste do armo sob agarrão
      elseif MODE == 'inj' or MODE == 'btn' then
      elseif MODE == 'cal' then
        putb(REV_MODE, 0)                              -- engine parado: dummy "humano" segura frente+forte
      elseif MODE == 'inj' or MODE == 'btn' then
        putb(REV_MODE, 0)                              -- engine parado: so o canal B em prova
        xbase = w(P2 + 6)
        io.write(string.format('V12K %s INJ_BASE x2=%d\n', TAG, xbase)); io.flush()
      end
      if GUARDMODE then
        putw(P1 + 6, 0x60)                     -- P1 comeca longe do boneco
      end
      hp1_top = w(HP1)                          -- LUTA
      io.write(string.format('V12K %s LUTA f=%d char_p2=%02X\n', TAG, frame, b(P2 + 0x391)))
    elseif frame > 9000 then print('V12K ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    local rel = frame - t0
    if rel < 50 then return end
    if MODE == 'cal' then
      -- mantem o P2 andando ate o P1 e apertando FORTE (pressao/folga pelo proprio canal)
      local dx = w(P1 + 6) - w(P2 + 6)
      local dir = (dx >= 0) and 0x0100 or 0x0200       -- P2 a esquerda: frente = direita
      if rel % 40 == 0 then                            -- duas fases ficam no proprio gate (INJ_BTN_AT)
        putw(I_INJW, 0xffff ~ dir); putw(I_INJB, 0xffff ~ 0x4000); putb(I_INJCNT, 24)
      end
      if w(HP1) < (hp1_top or 0x7fff) then
        dano_p1 = dano_p1 + 1
        log('DANO_P1', 'ndano=' .. dano_p1)
        pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dano.png') end)
        hp1_top = w(HP1)
      end
      local k2 = b(P2 + 3); hist[k2] = (hist[k2] or 0) + 1
      local k1 = b(P1 + 3); if k1 == 0x14 then kd1 = (kd1 or 0) + 1 end
      if rel % 200 == 100 then
        local parts = {}
        for kk, vv in pairs(hist) do parts[#parts + 1] = string.format('%02X:%d', kk, vv) end
        log('CAL', 'st2hist[' .. table.concat(parts, ' ') .. '] kd1=' .. (kd1 or 0))
        snaps = snaps + 1
        if snaps <= 8 then
          pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-s' .. snaps .. '.png') end)
        end
      end
      if rel > 1600 then
        print('V12K ' .. TAG .. ' ' .. (dano_p1 > 0 and 'OK' or 'NOFIRE'))
        manager.machine:exit()
      end
      return
    end
    if MODE == 'inj' or MODE == 'btn' then
      -- pede "para a direita" por 20 leituras a cada 60 frames; P1 nao faz nada
      local msk = (MODE == 'btn') and 0xBFFF or 0xFEFF   -- btn = direita + FORTE pressionados
      if rel % 60 == 0 then putw(I_INJW, msk); putb(I_INJCNT, 24); xbase = w(P2 + 6) end
      local d = w(P2 + 6) - xbase
      if d > xbest then xbest = d; xbest_f = frame end
      local st = b(P2 + 3)
      if st == 0x0a or st == 0x0c then atk = atk + 1 end
      if rel % 60 == 40 then
        io.write(string.format('V12K %s INJMOVE f=%d dxbest=%d@%d st2=%02X cnt=%d inj=%04X injb=%04X atk=%d\n',
          TAG, frame, xbest, xbest_f, st, b(I_INJCNT), w(I_INJW), w(I_INJB), atk)); io.flush()
      end
      if rel > 1200 then
        local good = (MODE == 'btn') and (atk > 0) or (xbest > 8)
        print('V12K ' .. TAG .. ' ' .. (good and 'OK' or 'NOFIRE'))
        manager.machine:exit()
      end
      return
    end
    local dx = w(P2 + 6) - w(P1 + 6)
    if MODE == 'cross' or MODE == 'pbtn' or MODE == 'pfar' or MODE == 'kd' or MODE == 'xatk' then
      local fz2 = b(P2 + 0x47); local fz1 = b(P1 + 0x47)   -- Sako: 0xFF8895 = hitfreeze P2
      if fz2 ~= 0 then fz2nz = fz2nz + 1; if fz2 > fz2max then fz2max = fz2 end end
      if fz1 ~= 0 then fz1nz = fz1nz + 1 end
      if b(P2 + 3) == 0x08 then st08nz = st08nz + 1 end
    end
    local near = (MODE == 'thr' or MODE == 'grab') and 12
      or ((MODE == 'jump' or MODE == 'xatk') and 0)   -- avanca: pula e CRUZA por cima
      or ((MODE == 'cross' or MODE == 'idle' or MODE == 'guard') and 30 or 26)
    if MODE == 'pfar' or MODE == 'pnone' or MODE == 'pstand' then
      near = 200
      if rel % 8 == 0 then putw(P1 + 6, math.max(0x50, w(P2 + 6) - 0x1c0)) end
      dx = w(P2 + 6) - w(P1 + 6)                -- reavalia depois do teleporte
    elseif MODE == 'pbtn' then
      near = 12                                  -- cola: o soco PRECISA ser bloqueado
    end
    hold(right, dx > near); hold(left, dx < -near)
    if math.abs(dx) <= near then hold(right, false); hold(left, false) end
    if MODE == 'jump' then                    -- amostra TODOS os frames: prova de que
      local sg = (dx > 8) and 1 or ((dx < -8) and -1 or 0)   -- P1 passou por CIMA
      if sg ~= 0 and dx_sgn ~= 0 and sg ~= dx_sgn then cruz = cruz + 1 end
      if sg ~= 0 then dx_sgn = sg end
      local s1 = b(P1 + 3); st1hist[s1] = (st1hist[s1] or 0) + 1
    end
    attack(rel)
    if MODE == 'pool' then putb(R2_POOL, 0x14) end   -- reafirma a lista todo frame
    if MODE == 'frc' then putb(R2_FMODE, FMODE_WANT) end  -- reafirma a forca
    if MODE == 'rnd' or MODE == 'pool' or MODE == 'frc' then  -- conta o SORTEIO
      local ep = w(D_EPIS)                           -- episodio (o agarrao sorteado
      if ep > arm_prev then                          -- nao aumenta D_FIRED)
        draw_hist[b(R2_GOLPE)] = (draw_hist[b(R2_GOLPE)] or 0) + 1
        forca_hist[b(R2_FORCA)] = (forca_hist[b(R2_FORCA)] or 0) + 1
        if MODE == 'frc' and FMODE_WANT > 0 and b(R2_FORCA) ~= 2 * (FMODE_WANT - 1) then
          forca_fora = forca_fora + 1
          print(string.format('V12K %s FRC_FORA f=%d golpe=%d forca=%d esperado=%d\n',
            TAG, frame, b(R2_GOLPE), b(R2_FORCA), 2 * (FMODE_WANT - 1))); io.flush()
        end
      end
      arm_prev = ep
    end
    if MODE == 'thr' or MODE == 'idle' or MODE == 'cross' or MODE == 'guard' or MODE == 'jump'
      or MODE == 'xatk' or MODE == 'pbtn' then
      thr_step()
      if w(HP1) >= 0x7fff then was_full = true end
    end
    if MODE == 'xatk' or GUARDMODE then         -- SONDA DE ARMO: todo armo de agarrão
      local ap = w(D_APPLY)                     -- anota o estado que o motor VIU no sitio
      if ap > apply_top then
        armed_evt = armed_evt + (ap - apply_top)
        local st = b(ARMST)                  -- so o objeto alvo escreve aqui
        local repeat_arm = (st == b(R_PREV)) -- mesmo estado do frame anterior = re-armo
        armed_hist[st] = (armed_hist[st] or 0) + (ap - apply_top)
        apply_top = ap
        log('ARMED', 'hist=' .. (function() local t = {}
          for k, v in pairs(armed_hist) do t[#t + 1] = string.format('%02X:%d', k, v) end
          table.sort(t); return table.concat(t, ' ') end)()
          .. ' win=' .. b(R_WIN) .. ' prev=' .. string.format('%02X', b(R_PREV))
          .. ' arm=' .. b(REV_ARM) .. ' kind=' .. b(I_KIND) .. ' cnt=' .. b(I_INJCNT)
          .. ' hp1d=' .. (0x7fff - w(HP1)) .. ' hp2d=' .. ((hp2_top or 0x7fff) - w(HP2))
          .. ' p2side=' .. (w(P2 + 6) >= w(P1 + 6) and 'R' or 'L')
          .. ' rearm=' .. (repeat_arm and 1 or 0))
        if armed_evt <= 10 then
          pcall(function() manager.machine.screens[':screen']:snapshot(
            OUT .. TAG .. '-armed' .. armed_evt .. '.png') end)
        end
      end
      if hp2_top and w(HP2) < hp2_top then hp2_evt = hp2_evt + 1 end
      hp2_top = w(HP2)
      if GUARDMODE then                          -- reafirma a direcao segurada
        if MODE ~= 'pstand' then
          hold(p2d, true); hold(p2l, DIRWANT == 'l'); hold(p2r, DIRWANT == 'r')
        end
      end
    end
    local fi = w(D_FIRED)
    if fi > fired_top then
      fired_top = fi
      log('FIRED')
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fire.png') end)
    elseif w(HP1) < (hp1_top or 0x7fff) or ((MODE == 'thr' or MODE == 'idle' or MODE == 'cross' or MODE == 'guard' or MODE == 'jump') and w(HP1) < 0x7fff and was_full) then
      if MODE == 'thr' or MODE == 'idle' or MODE == 'cross' or MODE == 'guard' or MODE == 'jump' then
        thr_evt = thr_evt + 1
        local dm = 0x7fff - w(HP1)
        if dm >= 24 and x_wake then
          big_evt = big_evt + 1
          local xm = math.abs(w(P2 + 6) - x_wake)
          if xm > xmove_big_max then xmove_big_max = xm end
          local ds = t_free and (frame - t_free) or 9999
          if ds < desde_big_min then desde_big_min = ds end
          log('THROW', 'd=' .. dm .. ' desde_acordar=' .. ds .. ' xmove=' .. xm)
        end
        log('DANO_P1', 'd=' .. dm .. ' st1=' .. string.format('%02X', b(P1 + 3))
          .. ' st2=' .. string.format('%02X', b(P2 + 3))
          .. ' id2=' .. string.format('%04X', w(P2 + 0x86)))
        pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-throw' .. (dano_p1 + 1) .. '.png') end)
        was_full = false; hp1_top = 0x7fff
      end
      dano_p1 = dano_p1 + 1
      log('DANO_P1', 'ndano=' .. dano_p1)
      pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dano.png') end)
      hp1_top = w(HP1)
    end
    if rel > 2600 then
      local ok
      if MODE == 'idle' or MODE == 'guard' or MODE == 'jump' then
        ok = (drop_near == 0 and thr_evt == 0)    -- sem contato: NADA pode sair
      elseif MODE == 'cross' then                 -- V16f: aqui o hit NA guarda e real,
        ok = (big_evt > 0 and fz2nz > 0)           -- entao o agarrao DEVE sair (24/26)
      elseif MODE == 'pbtn' then                  -- aqui o bloqueio e real: tem de armar
        ok = (thr_evt == 0 or armed_hist[0x08] ~= nil)
      elseif MODE == 'pfar' or MODE == 'pnone' or MODE == 'pstand' then
        ok = (armed_evt == 0 and thr_evt == 0)     -- SEM CONTATO: nada pode armar
      elseif MODE == 'xatk' then                  -- sem contato: o pedido nao pode nascer
        ok = (drop_near == 0 and thr_evt == 0 and armed_hist[0x0e] == nil and armed_hist[0x08] == nil)
      elseif MODE == 'frc' then
        ok = (forca_fora == 0 and w(D_EPIS) >= 3)  -- toda forca sorteada dentro do pedido
      elseif MODE == 'thr' then
        ok = (drop_near > 0 or big_evt > 0)        -- agarrao veio de uma queda colada
      else
        ok = (w(D_FIRED) > 0)                      -- canais de especial: fired
      end
      log(ok and 'FIM_OK' or 'NOFIRE', 'agarroes=' .. big_evt .. ' xmove_max=' .. xmove_big_max
        .. ' desde_acordar=' .. (desde_big_min == 9999 and 'na' or desde_big_min) .. ' dano_evt=' .. thr_evt .. ' acordadas=' .. atk_evt
        .. ' lag_atk=' .. (lag_atk_min == 999 and 'na' or lag_atk_min)
        .. ' id_atk=' .. string.format('%04X', id_atk < 0 and 0 or id_atk)
        .. ' sorteios[' .. (function() local t = {} for k, v in pairs(draw_hist) do t[#t + 1] = string.format('g%d:%d', k, v) end table.sort(t) return table.concat(t, ' ') end)()
        .. '] forcas[' .. (function() local t = {} for k, v in pairs(forca_hist) do t[#t + 1] = string.format('f%d:%d', k, v) end table.sort(t) return table.concat(t, ' ') end)() .. '] ffora=' .. forca_fora
        .. ' armed=' .. armed_evt .. ' armedhist[' .. (function() local t = {} for k, v in pairs(armed_hist) do t[#t + 1] = string.format('%02X:%d', k, v) end table.sort(t) return table.concat(t, ' ') end)()
        .. '] hp2dano=' .. hp2_evt
        .. ' fz2nz=' .. fz2nz .. ' fz2max=' .. fz2max .. ' fz1nz=' .. fz1nz .. ' st08=' .. st08nz
        .. ' cruz=' .. cruz .. ' p1st[' .. (function() local t = {} for k, v in pairs(st1hist) do t[#t + 1] = string.format('%02X:%d', k, v) end return table.concat(t, ' ') end)() .. ')')
      print('V12K ' .. TAG .. ' ' .. (ok and 'OK' or 'NOFIRE'))
      manager.machine:exit()
    end
  end
end)
