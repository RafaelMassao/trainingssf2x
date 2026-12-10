-- V51: descobre o que a API Lua expoe das tilemaps (sem video).
local TAG = 'v51tm'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local m = manager.machine
local tms = m.tilemaps
say(TAG .. ' tilemaps ok=' .. tostring(tms ~= nil) .. '\n')
local NOMES = { 'tilemap0', 'tilemap1', 'tilemap2', ':tilemap0', ':tilemap1', ':tilemap2',
  'bg_tilemap0', 'bg_tilemap1', 'bg_tilemap2', '0', '1', '2' }
local tms_ok = {}
for _, n in ipairs(NOMES) do
  local ok, tm = pcall(function() return tms[n] end)
  if ok and tm then
    tms_ok[#tms_ok + 1] = { n = n, tm = tm }
    local s = ''
    for _, p in ipairs({ 'rows', 'cols', 'visible_rows', 'visible_cols', 'xscroll', 'yscroll', 'enable' }) do
      local o, v = pcall(function() return tm[p] end)
      s = s .. ' ' .. p .. '=' .. (o and tostring(v) or 'x')
    end
    say(string.format('%-14s%s\n', n, s))
  end
end
if #tms_ok == 0 then say('nenhuma tilemap acessivel por nome\n') end
-- tenta metodos
local function tenta(tm, n)
  local fns = {
    function() return tm:view() end,
    function() return tm:view(0, 0) end,
    function() return tm:view(0, 0, 8, 8) end,
    function() return tm:get_tile(0) end,
    function() return tm:pen_data() end,
  }
  for i, f in ipairs(fns) do
    local ok, r = pcall(f)
    say('  metodo#' .. i .. ' ok=' .. tostring(ok) .. ' -> ' .. (ok and tostring(r) or 'erro') .. '\n')
    if ok and r then
      local o2, w = pcall(function() return r.width end)
      local o3, h = pcall(function() return r.height end)
      say('   width=' .. tostring(o2 and w) .. ' height=' .. tostring(o3 and h) .. '\n')
      local o4, px = pcall(function() return r:pixels() end)
      say('   pixels() ok=' .. tostring(o4) .. ' -> ' .. (o4 and tostring(px) or 'x') .. '\n')
      if o4 and px then
        local o5, a = pcall(function() return px[0] end)
        say('   px[0]=' .. tostring(o5 and a) .. '\n')
      end
    end
  end
end
for _, e in ipairs(tms_ok) do say('--- tenta em ' .. e.n .. '\n'); tenta(e.tm) end
-- regioes de grafico
for _, rn in ipairs({ 'gfx1', 'gfx2', 'maincpu', ':gfx1' }) do
  local ok, rg = pcall(function() return m.memory.regions[rn] end)
  if ok and rg then
    local o2, sz = pcall(function() return rg.size end)
    say('region ' .. rn .. ' size=' .. tostring(o2 and sz) .. ' ' .. tostring(rg) .. '\n')
    local o3, b = pcall(function() return rg:read_u32(0) end)
    say('  read_u32(0)=' .. tostring(o3 and b) .. '\n')
    local o4, d = pcall(function() return rg:read(0, 4) end)
    say('  read(0,4)=' .. tostring(o4) .. ' -> ' .. (o4 and table.concat((function() local t = {} for i = 1, #d do t[i] = d[i] end return t end)(), ',') or 'x') .. '\n')
  end
end
local okp, pal = pcall(function() return m.paldevs[':palette'] end)
say('palette=' .. tostring(okp and pal) .. '\n')
local oks, snd = pcall(function() return m.screens[':screen'] end)
say('screen=' .. tostring(oks and snd) .. '\n')
if oks and snd then
  local ob, bp = pcall(function() return snd.bitmap end)
  say('  bitmap=' .. tostring(ob and bp) .. '\n')
  local ov, hh = pcall(function() return snd.height, snd.width end)
  say('  wh=' .. tostring(ov and snd.width) .. 'x' .. tostring(ov and snd.height) .. '\n')
end
say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
