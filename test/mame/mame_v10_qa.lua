-- QA da V10: usa o romset já gravado (ROM3 com hook real + ROM10 V10).
-- Não escreve nada na ROM nem NOPa nada: só RAM de opções e inputs, como um humano.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('V10_OUT') or (ROOT .. 'reversal_impl/qa/v10/engine/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local CASE = os.getenv('V10_CASE') or 'engine'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end

-- O MAME não mapeia a EPROM 10 (não está na lista de ROMs do ssf2xjr1d),
-- então carregamos o chip da entrega no espaço do CPU. A ROM3 vem do romset,
-- com o hook real em 0x782A0: nada é NOPado aqui.
local CHIP = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_u16(0x380000) ~= 0, 'ROM10 não carregada')
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook (esperado jmp abs.long)')
p:write_u8(0xff7950, 0)
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function put(a, v) p:write_u8(a, v) end

local P2 = 0xff884e
local ST2, SPID2, CHAR2 = P2 + 0x03, P2 + 0x86, P2 + 0x391
local FLAG2, RID2, RSTR2 = P2 + 0x169, P2 + 0x16a, P2 + 0x16b
local X1, X2 = 0xff8454, 0xff8854
local REV_MODE, REV_TRIGGER, REV_ARM, REV_EPISODE, REV_ID, REV_STR = 0xff7950, 0xff7951, 0xff7952, 0xff7953, 0xff7956, 0xff7957
local D_HOOK, D_APPLY, D_FIRED, D_EXPIRE = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7af6
local D_EPIS, D_STATE, D_NATIVE = 0xff7960, 0xff7962, 0xff7964
local D_SKIP, D_PTR2, D_MATCH, D_P2OK = 0xff7af8, 0xff7968, 0xff796c, 0xff796e

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1 = in0.fields['P1 Button 1']
local p1r = in0.fields['P1 Right']
local p1d = in0.fields['P1 Down']
local p1b1, p1b2, p1b3 = in0.fields['P1 Button 1'], in0.fields['P1 Button 2'], in0.fields['P1 Button 3']
local start = in2.fields['1 Player Start']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function snap(t)
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. CASE .. '-' .. t .. '.png') end)
end
local function diag(tag)
  print(string.format('%s hook=%d apply=%d fired=%d expire=%d native=%d epis=%d skip=%d dstate=%02X | mode=%d trig=%d arm=%d epis=%d id=%d str=%d | p2st=%02X spid=%d flag=%d/%d/%d char=%02X',
    tag, w(D_HOOK), w(D_APPLY), w(D_FIRED), w(D_EXPIRE), w(D_NATIVE), w(D_EPIS), w(D_SKIP), b(D_STATE),
    b(REV_MODE), b(REV_TRIGGER), b(REV_ARM), b(REV_EPISODE), b(REV_ID), b(REV_STR),
    b(ST2), b(SPID2), b(FLAG2), b(RID2), b(RSTR2), b(CHAR2)))
end

local fight, phase, phase_end, hits, fired_now = nil, 'boot', nil, 0, false
local step = 0
local prev_freeze, prev_state, rows = 0, 0, {}

local function finish(why)
  local f = assert(io.open(OUT .. CASE .. '.csv', 'w'))
  f:write('frame,p2state,flag,rid,rstr,arm,episode,window,freeze\n')
  for _, r in ipairs(rows) do f:write(table.concat(r, ',') .. '\n') end
  f:close()
  print('V10_FINISH ' .. why)
  diag('V10_FINAL')
  manager.machine:exit()
end

local function attack_and_watch(frames)
  -- Ryu anda até Ken e bate; registra o estado de P2 o tempo todo.
  local dx = math.abs(w(X2) - w(X1))
  if dx > 32 then hold(p1r, true); hold(p1d, false) else hold(p1r, false) end
  if frame % 16 == 0 then pulse(d1, 3) end
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1300 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a then
      fight = frame
      print(string.format('V10_FIGHT frame=%d p2char=%02X (esperado 04=Ken)', frame, b(CHAR2)))
      diag('V10_PRE')
      if b(CHAR2) ~= 0x04 then finish('p2 nao eh ken') end
      phase = 'off_test'
      phase_end = frame + 420
      snap('01-off')
    end
  elseif phase == 'off_test' then
    attack_and_watch()
    if frame >= phase_end then
      print('V10_OFF_PHASE fim (esperado: nenhum disparo, nenhum armo)')
      diag('V10_OFF')
      if w(D_HOOK) == 0 then finish('HOOK NÃO RODOU — ROM3 sem patch?') end
      if w(D_FIRED) > 0 then finish('falha: disparou com REV desligado') end
      phase = 'fixo_test'
      put(REV_MODE, 1)
      put(REV_ID, 4); put(REV_STR, 2)
      phase_end = frame + 420
      print(string.format('V10_FIXO ligado em frame=%d', frame))
    end
  elseif phase == 'fixo_test' then
    attack_and_watch()
    if w(D_FIRED) > 0 and not fired_now then
      fired_now = true
      snap('02-fixo'); diag('V10_FIXO_FIRED'); hold(p1r, false)
    end
    if frame % 4 == 0 then
      rows[#rows + 1] = { frame, b(ST2), b(FLAG2), b(RID2), b(RSTR2), b(REV_ARM), b(REV_EPISODE), b(0xff7955), b(P2 + 0x47) }
    end
    if fired_now and frame > phase_end - 260 then
      phase = 'one_test'
      put(REV_TRIGGER, 1)          -- UMA: uma oportunidade resolvida por rearmar
      put(REV_MODE, 1)
      phase_end = frame + 500
      print('V10_ONE fase: evento UMA, esperando dois contatos seguidos')
      diag('V10_ONE_START')
    elseif frame >= phase_end then
      diag('V10_FIXO_TIMEOUT')
      finish('fixo não disparou')
    end
  elseif phase == 'one_test' then
    attack_and_watch()
    if frame >= phase_end then
      diag('V10_ONE')
      local epis, fired = w(D_EPIS), w(D_FIRED)
      print(string.format('V10_ONE_RESULT epis=%d fired=%d (esperado: um só disparo a mais)', epis, fired))
      phase = 'aleat_test'
      put(REV_MODE, 2)             -- ALEAT
      put(REV_TRIGGER, 0)          -- SEMPRE
      put(REV_ONCE, 0)
      phase_end = frame + 520
      print('V10_ALEAT fase: sorteio')
    end
  elseif phase == 'aleat_test' then
    attack_and_watch()
    if frame >= phase_end then
      diag('V10_ALEAT')
      snap('03-aleat')
      phase = 'menu'
      put(REV_MODE, 0)
      hold(p1r, false)
      print('V10_MENU abrindo menu com Start P1')
      hold(start, true)
      phase_end = frame + 40
    end
  elseif phase == 'menu' then
    if frame == phase_end then
      hold(start, false)
      phase = 'menu_tab'
      phase_end = frame + 200
    end
  elseif phase == 'menu_tab' then
    if frame == phase_end then
      pulse(p1b3, 5)                -- avança aba -> DUMMY
      snap('04-menu-dummy')
      phase = 'menu_nav'
      step = 0
      phase_end = frame + 70
    end
  elseif phase == 'menu_nav' then
    if frame == phase_end then
      step = step + 1
      if step <= 4 then
        pulse(p1d, 5)
        snap('05-menu-down' .. step)
        phase_end = frame + 70
      elseif step == 5 then
        pulse(p1b1, 5)
        snap('06-menu-fixo')
        diag('V10_MENU_FIXO')
        phase_end = frame + 70
      elseif step == 6 then
        pulse(p1b1, 5)
        snap('07-menu-aleat')
        diag('V10_MENU_ALEAT')
        phase_end = frame + 70
      else
        pulse(p1b2, 12)
        print(string.format('V10_MENU_VALORES mode=%d trigger=%d id=%d str=%d',
          b(REV_MODE), b(REV_TRIGGER), b(REV_ID), b(REV_STR)))
        diag('V10_DEPOIS_MENU')
        phase = 'menu_close'
        phase_end = frame + 200
      end
    end
  elseif phase == 'menu_close' then
    if frame == phase_end then
      finish('menu ok')
    end
  elseif phase == 'unused_menu' then
    if frame == phase_end then
      pulse(p1b3, 5)
      snap('04-menu-dummy')
      phase = 'menu_rows'
      phase_end = frame + 120
    end
  elseif phase == 'menu_rows' then
    if frame == phase_end then
      pulse(p1d, 5); phase_end = frame + 60
      snap('05-menu-down1')
      if phase_end == frame + 60 and not _G.__v10down then _G.__v10down = 1 end
      if _G.__v10down >= 4 then
        snap('06-menu-rev')
        phase = 'menu_cycle'
        phase_end = frame + 80
      else
        _G.__v10down = (_G.__v10down or 1) + 1
      end
    end
  elseif phase == 'menu_cycle' then
    if frame == phase_end then
      pulse(p1b1, 5); snap('07-menu-fixo')
      phase = 'menu_cycle2'
      phase_end = frame + 80
    end
  elseif phase == 'menu_cycle2' then
    if frame == phase_end then
      pulse(p1b1, 5); snap('08-menu-aleat')
      phase = 'menu_close'
      phase_end = frame + 120
    end
  elseif phase == 'menu_close' then
    if frame == phase_end then
      hold(p1b2, true)
      releases[#releases + 1] = { k = p1b2, at = frame + 12 }
      diag('V10_DEPOIS_MENU')
      if b(REV_MODE) == 0 and b(REV_TRIGGER) == 0 then
        -- valores voltaram ao padrão depois de dois ciclos a partir de OFF? 0->1->2
      end
      print(string.format('V10_MENU_MODE=%d trigger=%d', b(REV_MODE), b(REV_TRIGGER)))
      finish('menu ok')
    end
  end

  if frame > 9000 then diag('V10_TIMEOUT'); finish('timeout') end
end)
