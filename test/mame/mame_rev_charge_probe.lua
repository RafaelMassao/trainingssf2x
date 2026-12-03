-- Sonda de carga / canal do Boxer. P1 é o dummy (cursor navegável), P2 Ken ataca.
-- O canal de reversal é por objeto, portanto medir em P1 vale para o P2 real.
-- REV_TARGET hex do P1, REV_MOVE "id:forca", REV_CHANNEL 169|16d
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local OUT = os.getenv('REV_OUT') or (ROOT .. 'reversal_impl/probe/charge/')
local TARGET = tonumber(os.getenv('REV_TARGET') or '00', 16)
local CHANNEL = os.getenv('REV_CHANNEL') or '169'
local MOVESTR = os.getenv('REV_MOVE') or '0:0'
local CASE = os.getenv('REV_CASE') or string.format('c%02X-%s-%s', TARGET, CHANNEL, MOVESTR:gsub(':', '_'))

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
poke16(0x782a2, 0x4e71); poke16(0x782a4, 0x4e71) -- NOPa a limpeza nativa de +0x169
assert(p:read_direct_u16(0x782a2) == 0x4e71, 'poke rom3 falhou')

local O1 = 0xff844e
local ST1, FREEZE1 = O1 + 0x03, O1 + 0x47
local FLAG, RID, RSTR, RBOX = O1 + 0x169, O1 + 0x16a, O1 + 0x16b, O1 + 0x16d
local WRITE_FLAG = (CHANNEL == '16d' or CHANNEL == 'both') and RBOX or FLAG
local WRITE_ALSO = CHANNEL == 'both' and FLAG or nil
local CHAR1, X1, X2 = O1 + 0x391, 0xff8454, 0xff8854
local want_id, want_str = MOVESTR:match('^(%d+):(%d+)$')
want_id, want_str = tonumber(want_id), tonumber(want_str)

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local c1, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local p1r = in0.fields['P1 Right']
local p2l, p2d = in0.fields['P2 Left'], in0.fields['P2 Down']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local fight, first_hit, finish, last_freeze, hits = nil, nil, nil, 0, 0
local locked, fired, prev_state, fire_frame = false, false, 0, nil
local last_char, pressed, last_press = -1, 0, 0
local shot_after = {}
local rows, states = {}, {}
local function snap(t) pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. CASE .. '-' .. t .. '.png') end) end

local function finish_run()
  local f = assert(io.open(OUT .. CASE .. '.csv', 'w'))
  f:write('frame,rel,state,flag,id,strength,boxer,freeze,hitstun,x1,x2\n')
  for _, r in ipairs(rows) do f:write(table.concat(r, ',') .. '\n') end
  f:close()
  local order = {}
  local seen = {}
  for _, s in ipairs(states) do
    if not seen[s] then seen[s] = true; order[#order + 1] = string.format('%02X', s) end
  end
  print(string.format('CHARGE_RESULT case=%s target=%02X got=%02X move=%d/%d channel=%s hits=%d fired=%s fire_rel=%s estados=%s hp=%04X',
    CASE, TARGET, b(CHAR1), want_id, want_str, CHANNEL, hits, tostring(fired),
    fire_frame and (fire_frame - first_hit) or -1, table.concat(order, ' '), w(O1 + 0x2a)))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame == 1100 or frame == 1120 then pulse(c1, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if not fight then
    if not locked and frame >= 1400 and frame < 2600 then
      local got = b(CHAR1)
      if got == TARGET then pulse(d1, 4); pulse(d2, 4); locked = true
        print(string.format('SELECTED target=%02X frame=%d presses=%d', TARGET, frame, pressed))
      elseif pressed >= 24 then
        print(string.format('SELECT_STUCK target=%02X got=%02X', TARGET, got)); finish_run()
      elseif frame - last_press >= 14 then
        -- espera o cursor assentar antes do próximo toque
        if got ~= last_char or frame - last_press >= 24 then
          last_char = got; last_press = frame; pressed = pressed + 1; pulse(p1r, 6)
        end
      end
    end
    if not locked and frame >= 2600 then
      print(string.format('SELECT_STUCK target=%02X got=%02X', TARGET, b(CHAR1))); finish_run()
    end
    if w(0xff8008) == 0x0a then
      fight = frame
      print(string.format('CHARGE_FIGHT frame=%d p1char=%02X esperado=%02X', frame, b(CHAR1), TARGET))
      if b(CHAR1) ~= TARGET then print('CHARGE_TARGET_MISMATCH'); finish_run() end
    end
  else
    local rel, dx = frame - fight, math.abs(w(X2) - w(X1))
    if rel > 100 and rel < 900 then
      if dx > 34 then hold(p2l, true); hold(p2d, false)
      else hold(p2l, false); hold(p2d, true) end
      if frame % 14 == 0 then pulse(d2, 3) end
    elseif rel >= 900 and not first_hit then
      print(string.format('CHARGE_NO_HIT dx=%d p2st=%02X p1st=%02X', dx, w(0xff8854), b(ST1))); finish_run()
    end
  end

  local freeze = b(FREEZE1)
  if freeze > 0 and last_freeze == 0 then
    hits = hits + 1
    if not first_hit then
      first_hit = frame; finish = frame + 230; snap('hit')
      p:write_u8(RID, want_id); p:write_u8(RSTR, want_str); p:write_u8(WRITE_FLAG, 1)
      if WRITE_ALSO then p:write_u8(WRITE_ALSO, 1) end
      print(string.format('CHARGE_REQUEST frame=%d id=%d str=%d channel=%s', frame, want_id, want_str, CHANNEL))
    end
  end
  last_freeze = freeze

  if first_hit then
    local st = b(ST1)
    if st ~= prev_state then
      table.insert(states, st); prev_state = st
      if st == 0x0c and not fired then
        fired = true; fire_frame = frame; snap('fired')
        print(string.format('CHARGE_FIRED frame=%d rel=%d executou_id=%d executou_forca=%d flag169=%d flag16d=%d pedido=%d/%d',
          frame, frame - first_hit, b(O1 + 0x86), b(O1 + 0x88), b(FLAG), b(RBOX), want_id, want_str))
        for _, d in ipairs({6, 12, 20, 30}) do shot_after[frame + d] = d end
      end
    end
    if shot_after[frame] then
      snap('fired' .. shot_after[frame]); shot_after[frame] = nil
    end
    table.insert(rows, { frame, frame - first_hit, st, b(FLAG), b(RID), b(RSTR), b(RBOX), freeze, b(O1 + 0x11d), w(X1), w(X2) })
    if frame == finish then snap('end'); finish_run() end
  end
  if frame > 7000 then print('CHARGE_TIMEOUT'); finish_run() end
end)
