-- Matriz do canal nativo de reversal sobre a V9S (nada é gravado em disco).
-- Variáveis de ambiente:
--   REV_TARGET  id hex do personagem P2 (ex.: 04 ken, 03 guile, 0A boxer)
--   REV_MOVE    "id:forca" opcional; senão usa move_testaveis.lua
--   REV_CHANNEL 169 (default) ou 16d (canal Boxer)
--   REV_TRIGGER hit (default) ou neutral (sem levar golpe)
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local OUT = os.getenv('REV_OUT') or (ROOT .. 'reversal_impl/probe/matrix/')
local TARGET = tonumber(os.getenv('REV_TARGET') or '04', 16)
local CHANNEL = os.getenv('REV_CHANNEL') or '169'
local TRIGGER = os.getenv('REV_TRIGGER') or 'hit'
local CASE = (os.getenv('REV_CASE') or string.format('c%02X-%s-%s-%s', TARGET, CHANNEL, TRIGGER, (os.getenv('REV_MOVE') or 'tab'):gsub(':', '')))
local MOVES = dofile(ROOT .. 'reversal_impl/move_testaveis.lua')

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local raw = assert(io.open(CHIP, 'rb')):read('*a')
assert(#raw == 0x80000, 'ROM10 V9S size')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local CLEAR = 0x782a2
poke16(CLEAR, 0x4e71); poke16(CLEAR + 2, 0x4e71)
assert(p:read_direct_u16(CLEAR) == 0x4e71, 'ROM3 poke blocked')

local O2 = 0xff884e
local ST, FREEZE, HITSTUN = O2 + 0x03, O2 + 0x47, O2 + 0x11d
local FLAG, RID, RSTR, RBOX = O2 + 0x169, O2 + 0x16a, O2 + 0x16b, O2 + 0x16d
local CHAR, P1X, P2X, HP = O2 + 0x391, 0xff8454, O2 + 0x06, O2 + 0x2a
local WRITE_FLAG = CHANNEL == '16d' and RBOX or FLAG

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local c1, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local p1r, p1d = in0.fields['P1 Right'], in0.fields['P1 Down']
local p2r = in0.fields['P2 Right']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local fight, first_hit, finish, last_freeze, hits = nil, nil, nil, 0, 0
local p2locked, armed, fired, fire_frame, prev_state, requested = false, false, false, nil, 0, nil
local seen_char = -1
local rows, states, moves_used = {}, {}, {}
local scan_frame = 1400

local function snap(tag) pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. CASE .. '-' .. tag .. '.png') end) end

local function request()
  if not requested then return end
  p:write_u8(RID, requested.id); p:write_u8(RSTR, requested.strength); p:write_u8(WRITE_FLAG, 1)
  armed = true
  print(string.format('PROBE_REQUEST frame=%d trigger=%s channel=%s id=%d strength=%d', frame, TRIGGER, CHANNEL, requested.id, requested.strength))
end

local function finish_run()
  local f = assert(io.open(OUT .. CASE .. '.csv', 'w'))
  f:write('frame,phase,state,flag,id,strength,boxerflag,freeze,hitstun,x,hp\n')
  for _, r in ipairs(rows) do f:write(table.concat(r, ',') .. '\n') end
  f:close()
  local order = {}
  for _, s in ipairs(states) do if not order[s] then order[s] = true; table.insert(order, string.format('%02X', s)) end end
  print(string.format('MATRIX_RESULT case=%s target=%02X got=%02X move=%s:%d/%d channel=%s trigger=%s hits=%d fired=%s fire_rel=%s flag_field_final=%d estados=%s',
    CASE, TARGET, b(CHAR), moves_used.char or '?', requested and requested.id or -1, requested and requested.strength or -1,
    CHANNEL, TRIGGER, hits, tostring(fired), fire_frame and first_hit and (fire_frame - first_hit) or -1, b(WRITE_FLAG), table.concat(order, ' ')))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame == 1100 or frame == 1120 then pulse(c1, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end

  if not fight then
    if frame == 1420 then pulse(d1, 4) end -- P1 confirma Ryu
    if not p2locked and frame >= scan_frame and frame < 2900 then
      if b(CHAR) == TARGET then
        pulse(d2, 4); p2locked = true
        print('PROBE_P2_CONFIRM char=' .. string.format('%02X', TARGET) .. ' frame=' .. frame)
      else
        if frame % 12 == 0 then pulse(p2r, 4) end
        if b(CHAR) ~= seen_char then
          print('PROBE_CURSOR ' .. string.format('%02X -> %02X frame=%d', seen_char < 0 and 0 or seen_char, b(CHAR), frame))
          seen_char = b(CHAR)
        end
      end
    end
    if w(0xff8008) == 0x0a then
      fight = frame
      print(string.format('PROBE_FIGHT frame=%d p2char=%02X (alvo %02X)', frame, b(CHAR), TARGET))
      if b(CHAR) ~= TARGET then print('PROBE_TARGET_MISMATCH usando=' .. string.format('%02X', b(CHAR))) end
      local mv = MOVES[b(CHAR)]
      local over = os.getenv('REV_MOVE')
      if over and over ~= '' then
        requested = { id = tonumber(over:match('^(%d+):')), strength = tonumber(over:match(':(%d+)$')), char = 'override' }
      elseif mv then
        requested = { id = mv.id, strength = mv.strength, char = mv.char }
      end
      if requested then moves_used.char = requested.char end
      print('PROBE_REQUESTED ' .. (requested and string.format('%s id=%d str=%d', requested.char, requested.id, requested.strength) or 'nenhum'))
    end
  elseif requested then
    if TRIGGER == 'hit' then
      local rel, dx = frame - fight, math.abs(w(P2X) - w(P1X))
      if rel > 120 and rel < 520 then
        if dx > 40 then hold(p1r, true); hold(p1d, false)
        else hold(p1r, false); hold(p1d, true); if frame % 16 == 0 then pulse(d1, 3) end end
      elseif rel >= 520 and not first_hit then print('PROBE_NO_HIT'); finish_run() end
    elseif TRIGGER == 'neutral' and frame - fight == 90 then
      request(); finish = frame + 200
    end
  end

  local freeze = b(FREEZE)
  if freeze > 0 and last_freeze == 0 then
    hits = hits + 1
    if TRIGGER == 'hit' and not first_hit and requested then
      first_hit = frame; finish = frame + 200
      snap('hit'); request()
    end
  end
  last_freeze = freeze

  if requested and (frame > (fight or 0) + 60) then
    local st = b(ST)
    if st ~= prev_state then
      table.insert(states, st)
      if st == 0x0c then fired = true; fire_frame = frame; snap('fired') end
      prev_state = st
    end
    table.insert(rows, { frame, fired and 'rev' or 'watch', st, b(FLAG), b(RID), b(RSTR), b(RBOX), freeze, b(HITSTUN), w(P2X), w(HP) })
    if finish and frame == finish then snap('end'); finish_run() end
  end
  if frame > 6500 then print('PROBE_TIMEOUT'); finish_run() end
end)
