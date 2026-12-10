-- V50: o que a Lua do MAME 0.264 expoe de regions e tilemaps (roda no quadro 400).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local LOG = io.open(OUT .. 'v50what.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local function dump(nome, obj)
  local ks = {}
  for k in pairs(obj) do ks[#ks + 1] = tostring(k) end
  table.sort(ks)
  say(nome .. ': ' .. table.concat(ks, ' ') .. '\n')
end
local cnt = 0
emu.register_frame_done(function()
  cnt = cnt + 1
  if cnt < 400 then return end
  local m = manager.machine
  dump('machine', m)
  dump('memory', m.memory)
  say('--- regions\n')
  for name, r in pairs(m.memory.regions) do
    local sz = select(2, pcall(function() return r.size end))
    say(string.format('  R %-22s size=%s\n', name, tostring(sz)))
  end
  say('--- tilemaps\n')
  for name, t in pairs(m.tilemaps) do
    say('  T ' .. name .. '\n')
    for k, v in pairs(t) do
      pcall(function() say('     ' .. k .. ' = ' .. tostring(v) .. '\n') end)
    end
  end
  local g = m.memory.regions['gfxram'] or m.memory.regions['m_gfxram']
  if g then
    say('gfxram primeiro bytes: ')
    local d = g.raw_data
    for i = 1, 32 do say(string.format('%02x', d:byte(i))) end
    say('\n')
  end
  say('FIM\n'); LOG:close(); manager.machine:exit()
end)
say('inicio\n')
