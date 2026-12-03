-- V19 BISECT: qual trecho do ghost come ciclos do motor?
-- Em uma so rodagem: pulos de referencia (ghost parado), depois gravacao neutra,
-- depois tocada em loop (3 pulos) e entao applica o poke da variante e mede 4 pulos.
-- Variante vem de os.getenv('V19V') ou de qa/v19/variant.txt.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local VAR = os.getenv('V19V')
if not VAR then
  local f = io.open(ROOT .. 'reversal_impl/qa/v19/variant.txt', 'r')
  if f then VAR = f:read('*l'); f:close() end
end
VAR = VAR or '0'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1U = ports[':IN0'].fields['P1 Up']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end
local function nopw(a, words) for k = 0, words - 1 do poke16(a + k * 2, 0x4e71) end end

local SYM = {
  tick = 0x383b4c,          -- gh_v18_tick_v18
  step = 0x383e62,          -- gh_v18_gate_in2_step_v18
  banner = 0x384142,        -- gh_v18_banner_v18
  revclear = 0x383ba6,      -- 4x clr.b REV_* (24 bytes)
  coin = 0x383c3c,          -- gh_v18_coin_v18
}

local function apply()
  io.write('V19BIS variante=' .. VAR .. '\n'); io.flush()
  if VAR == '1' then poke16(SYM.tick, 0x4e75)                      -- tick inteiro morto
  elseif VAR == '2' then poke16(SYM.step, 0x4e75)                  -- step dos gates morto
  elseif VAR == '3' then poke16(SYM.banner, 0x4e75)                -- banner morto (labels voltam)
  elseif VAR == '4' then nopw(SYM.revclear, 12)                    -- para de limpar REV_*
  elseif VAR == '5' then nopw(SYM.revclear, 12); poke16(SYM.banner, 0x4e75)
  elseif VAR == '6' then poke16(SYM.tick, 0x4e75); poke16(SYM.step, 0x4e75); poke16(SYM.banner, 0x4e75)
  elseif VAR == '7' then poke16(SYM.coin, 0x4e75)                  -- so a maquina da ficha morta
  end
end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local frame, t0 = 0, nil
local airs, cur = {}, nil
local stamp = {}
local function mark(n) stamp[#stamp + 1] = n .. '#' .. tostring(#airs) end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then hold(s1, frame, true, 8) end
    if frame == 1240 then hold(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then t0 = frame; io.write('V19BIS LUTA ' .. frame .. '\n'); io.flush() end
    if frame > 60000 then manager.machine:exit() end
    return
  end

  local air = (wd(0xff8458) ~= 0x28)
  if air then cur = (cur or 0) + 1
  elseif cur then airs[#airs + 1] = cur; cur = nil end

  local rel = frame - t0
  if rel == 60 then mark('ref')
    hold(P1U, frame, true, 10); hold(P1U, frame + 150, true, 10)
  end
  if rel == 300 then pair(frame) end                         -- GRAVANDO neutro
  if rel == 620 then tap(frame) mark('tocada') end           -- TOCANDO em loop
  if rel == 700 then hold(P1U, frame, true, 10); hold(P1U, frame + 150, true, 10); hold(P1U, frame + 300, true, 10) end
  if rel == 1100 then apply(); mark('pos') end
  if rel == 1180 then hold(P1U, frame, true, 10); hold(P1U, frame + 150, true, 10); hold(P1U, frame + 300, true, 10); hold(P1U, frame + 450, true, 10) end
  if rel == 1750 then
    local s = {}
    for _, v in ipairs(airs) do s[#s + 1] = tostring(v) end
    local function upto(name, idx)
      local out = {}
      for k = idx + 1, #airs do out[#out + 1] = airs[k] end
      return table.concat(out, ',')
    end
    io.write(string.format('V19BIS VAR=%s airs=[%s]\n', VAR, table.concat(s, ',')))
    io.write('V19BIS FIM state=' .. bt(0xff3002) .. ' len=' .. wd(0xff3006) .. ' pos=' .. wd(0xff3008) .. '\n')
    io.flush()
    manager.machine:exit()
  end
end)
