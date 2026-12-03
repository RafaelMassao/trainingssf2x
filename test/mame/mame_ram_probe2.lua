-- Sonda de janelas de RAM. Duas funções independentes, por variavel de ambiente:
--   RAM_DUMP="ff7f80-ff7f9f,ff7e80-ff7eff"   imprime o conteudo em frames-chave
--   RAM_FORCE="ff7f80-ff7f9f:00"             força o valor em todo frame
-- O chip V9S é sempre injetado (payload conhecido-bom na placa).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local DUMPS = {}
for lo, hi in (os.getenv('RAM_DUMP') or ''):gmatch('(%x+)%-(%x+)') do
  DUMPS[#DUMPS + 1] = { tonumber(lo, 16), tonumber(hi, 16) }
end
local FORCES = {}
for lo, hi, v in (os.getenv('RAM_FORCE') or ''):gmatch('(%x+)%-(%x+):(%x+)') do
  FORCES[#FORCES + 1] = { tonumber(lo, 16), tonumber(hi, 16), tonumber(v, 16) }
end
print(string.format('SONDA dumps=%d forcas=%d', #DUMPS, #FORCES))

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local p1r = in0.fields['P1 Right']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local function dump(at)
  for _, r in ipairs(DUMPS) do
    local t = {}
    for a = r[1], r[2] do t[#t + 1] = string.format('%02X', b(a)) end
    print(string.format('DUMP f=%d %06X..%06X %s', at, r[1], r[2], table.concat(t, ' ')))
  end
end

local fight, hurt, hp0 = nil, false, nil
local function finish(why)
  print(string.format('SONDA_FIM %s frames=%d fight=%s hpP2=%s->%s hurt=%s',
    why, frame, tostring(fight), tostring(hp0), tostring(w(0xff8878)), tostring(hurt)))
  dump(frame)
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  for _, r in ipairs(FORCES) do
    for a = r[1], r[2] do p:write_u8(a, r[3]) end
  end
  if frame == 40 or frame == 200 or frame == 1000 or frame == 2600 then dump(frame) end
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if not fight and frame >= 1420 and frame % 20 == 0 then pulse(d1, 4); pulse(d2, 4) end
  if not fight and w(0xff8008) == 0x0a and w(0xff8dce) > 0 and w(0xff8878) > 0 and w(0xff8478) > 0 then
    fight = frame; hp0 = w(0xff8878)
    print('SONDA_LUTA frame=' .. frame .. ' hp=' .. hp0)
  end
  if not fight and frame == 5200 then finish('nao entrou em luta') end
  if fight then
    local rel = frame - fight
    local dx = math.abs(w(0xff8854) - w(0xff8454))
    if dx > 30 then hold(p1r, true) else hold(p1r, false); if frame % 14 == 0 then pulse(d1, 3) end end
    if frame % 45 == 0 then pulse(d2, 3) end
    if b(0xff8851) == 0x0e then hurt = true end
    if rel > 1900 then finish('luta concluida') end
  end
end)
