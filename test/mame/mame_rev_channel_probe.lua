-- Prova do canal nativo de reversal sobre a V9S confirmada em placa.
-- REV_CASE: nop-once | nop-every | nop-noflag | clear-every
--   nop-*   : NOPa a limpeza nativa de +0x169 (só na RAM do emulador, nada é gravado em disco)
--   clear-* : mantém a limpeza nativa e escreve a flag todo frame pelo Lua
--   once    : escreve flag/ID/força uma única vez no frame após o primeiro golpe
--   noflag  : controle, nenhum pedido é escrito
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local OUT = os.getenv('REV_OUT') or (ROOT .. 'reversal_impl/probe/')
local CASE = os.getenv('REV_CASE') or 'nop-once'
local MOVES = dofile(ROOT .. 'reversal_impl/move_testaveis.lua')

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local raw = assert(io.open(CHIP, 'rb')):read('*a')
assert(#raw == 0x80000, 'ROM10 V9S size')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x380000) == 0x4eb9, 'ROM10 payload não carregada')

local CLEAR = 0x782a2 -- moveb %d0,%fp@(361): limpeza nativa por frame
local orig = { p:read_direct_u16(CLEAR), p:read_direct_u16(CLEAR + 2) }
local NOP_CLEAR = CASE:match('^nop') ~= nil
if NOP_CLEAR then
  poke16(CLEAR, 0x4e71); poke16(CLEAR + 2, 0x4e71)
  assert(p:read_direct_u16(CLEAR) == 0x4e71, 'escrita em ROM3 bloqueada')
end
print(string.format('PROBE_SETUP case=%s rom3_clear_orig=%04X %04X nop_clear=%s rom10=V9S',
  CASE, orig[1], orig[2], tostring(NOP_CLEAR)))

local O2 = 0xff884e
local ST, SUB = O2 + 0x03, O2 + 0x04
local FREEZE, HITSTUN = O2 + 0x47, O2 + 0x11d
local FLAG, RID, RSTR, RBOX = O2 + 0x169, O2 + 0x16a, O2 + 0x16b, O2 + 0x16d
local CHAR, XPOS, HP = O2 + 0x391, O2 + 0x06, O2 + 0x2a
local WRITE_EVERY = CASE:match('every') ~= nil
local WRITE_FLAG = CASE:match('noflag') == nil

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local c1, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local right, down = in0.fields['P1 Right'], in0.fields['P1 Down']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local fight, first_hit, finish, last_freeze, hits = nil, nil, nil, 0, 0
local move, fired, fire_frame, prev_state = nil, false, nil, 0
local rows, states = {}, {}

local function snap(tag)
  local ok, err = pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. CASE .. '-' .. tag .. '.png') end)
  if not ok then print('SNAPSHOT_SKIPPED ' .. tostring(err)) end
end

local function finish_run()
  if NOP_CLEAR then poke16(CLEAR, orig[1]); poke16(CLEAR + 2, orig[2]) end
  local f = assert(io.open(OUT .. CASE .. '.csv', 'w'))
  f:write('frame,rel,phase,state,substate,flag,id,strength,boxerflag,freeze,hitstun,char,x,hp\n')
  for _, r in ipairs(rows) do f:write(table.concat(r, ',') .. '\n') end
  f:close()
  local order = {}
  for _, s in ipairs(states) do if not order[s] then order[s] = true; table.insert(order, string.format('%02X', s)) end end
  print(string.format('PROBE_RESULT case=%s hits=%d fired=%s fire_rel=%s p2char=%02X pedido=%s estados=%s flag_final=%d id_final=%d str_final=%d',
    CASE, hits, tostring(fired), fire_frame and (fire_frame - first_hit) or -1, b(CHAR),
    move and (move.char .. ':' .. move.name .. ' id' .. move.id .. ' s' .. move.strength) or 'sem_tabela',
    table.concat(order, ' '), b(FLAG), b(RID), b(RSTR)))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end

  if frame == 1100 or frame == 1120 then pulse(c1, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end

  if not fight then
    if frame == 1480 then pulse(d1, 4) end
    if frame == 1580 then pulse(d2, 4) end
    if w(0xff8008) == 0x0a then
      fight = frame
      print(string.format('PROBE_FIGHT frame=%d p1char=%02X p2char=%02X', frame, b(0xff87df), b(CHAR)))
    end
  elseif not first_hit then
    local rel, dx = frame - fight, math.abs(w(0xff8854) - w(0xff8454))
    if rel > 120 and rel < 460 then
      if dx > 40 then hold(right, true); hold(down, false)
      else hold(right, false); hold(down, true); if frame % 16 == 0 then pulse(d1, 3) end end
    elseif rel >= 460 then print('PROBE_NO_HIT case=' .. CASE); finish_run() end
  end

  local freeze = b(FREEZE)
  local new_hit = freeze > 0 and last_freeze == 0
  if new_hit then
    hits = hits + 1
    if not first_hit then
      first_hit = frame; finish = frame + 170
      move = MOVES[b(CHAR)]
      print(string.format('PROBE_FIRST_HIT frame=%d p2char=%02X move=%s', frame, b(CHAR), move and move.name or 'sem_tabela'))
      snap('hit')
      if move and WRITE_FLAG and not WRITE_EVERY then
        p:write_u8(RID, move.id); p:write_u8(RSTR, move.strength); p:write_u8(FLAG, 1)
      end
    end
  end
  if first_hit and move and WRITE_FLAG and WRITE_EVERY then
    p:write_u8(RID, move.id); p:write_u8(RSTR, move.strength); p:write_u8(FLAG, 1)
  end

  if first_hit then
    local st = b(ST)
    if st ~= prev_state then table.insert(states, st) end
    if st == 0x0c and not fired then fired = true; fire_frame = frame; snap('fired') end
    table.insert(rows, { frame, frame - first_hit, fired and 'rev' or 'watch', st, b(SUB), b(FLAG), b(RID), b(RSTR), b(RBOX), freeze, b(HITSTUN), b(CHAR), w(XPOS), w(HP) })
    prev_state = st
    if frame == finish then snap('end'); finish_run() end
  end
  last_freeze = freeze
  if frame > 6500 then print('PROBE_TIMEOUT case=' .. CASE); finish_run() end
end)
