-- Diagnóstico do boot da V10. Variáveis de ambiente:
--   DIAG_CHIP = v10 | v9s          (qual EPROM 10 injetar no espaço do CPU)
--   DIAG_NOP  = 0 | 1              (NOPar 0x782A0..0x782A5 antes de rodar)
--   DIAG_ROMSET = base | v10       (qual romset; v10 tem o hook real em 0x782A0)
-- O MAME não mapeia a EPROM 10, então ela é sempre injetada por poke.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIPS = {
  v10 = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10',
  v9s = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10',
}
local CHIP = CHIPS[os.getenv('DIAG_CHIP') or 'v10']
local NOP = (os.getenv('DIAG_NOP') or '0') == '1'
local ROMSET = os.getenv('DIAG_ROMSET') or 'base'
local TAG = (os.getenv('DIAG_TAG') or 'diag')

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end

local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
-- DIAG_PATCH="380f94:4e714e714e71;3827f4:4e714e71"  (patcha a imagem ja injetada)
for spec in (os.getenv('DIAG_PATCH') or ''):gmatch('[^;]+') do
  local a, h = spec:match('^(%x+):(%x+)$')
  if a and h then
    local base = tonumber(a, 16)
    for i = 1, #h, 4 do
      local word = h:sub(i, i + 3)
      if #word == 4 then
        poke16(base + (i - 1) // 2, tonumber(word, 16))
        print(string.format('DIAG[%s] patch %s -> %06X=%s', TAG, word, base + (i - 1) // 2,
          string.format('%04X', p:read_direct_u16(base + (i - 1) // 2))))
      end
    end
  end
end
print(string.format('DIAG[%s] chip=%s bytes=%d romset=%s nop=%d hookword=%04X',
  TAG, os.getenv('DIAG_CHIP') or 'v10', #raw, ROMSET, NOP and 1 or 0, p:read_direct_u16(0x782a0)))
if NOP then
  poke16(0x782a0, 0x4e71); poke16(0x782a2, 0x4e71); poke16(0x782a4, 0x4e71)
  print(string.format('DIAG NOPados 0x782A0..0x782A5, agora=%04X', p:read_direct_u16(0x782a0)))
end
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

local pcs, lastpc = {}, nil
local fight = nil
local function info()
  return string.format(
    'DIAG[%s] f=%d global=%04X pc=%s p1st=%02X p2st=%02X hpP2=%d timer=%d magic=%04X hook=%d apply=%d fired=%d',
    TAG, frame, w(0xff8008), lastpc and string.format('%06X', lastpc) or '?',
    b(0xff8451), b(0xff8851), w(0xff8878), w(0xff8dce), w(0xff7f8e), w(0xff7f90), w(0xff7f92), w(0xff7f94))
end

local function finish(why)
  print('DIAG_FIM ' .. why)
  print(info())
  local t = {}
  for k, v in pairs(pcs) do t[#t + 1] = { k, v } end
  table.sort(t, function(a, b) return a[2] > b[2] end)
  print(string.format('DIAG[%s] amostras_pc=%d distintos=%d', TAG, frame, #t))
  local top = {}
  for i = 1, math.min(#t, 15) do top[#top + 1] = string.format('%s:%d', t[i][1], t[i][2]) end
  print(string.format('DIAG[%s] pchistograma=%s', TAG, table.concat(top, ' ')))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if not fight and frame >= 1420 and frame % 20 == 0 then pulse(d1, 4); pulse(d2, 4) end
  pcall(function()
    local s = cpu.state['PC']
    if s then
      local v = tonumber(s.value) or tonumber(s)
      if v then lastpc = v; pcs[string.format('%06X', v)] = (pcs[string.format('%06X', v)] or 0) + 1 end
    end
  end)
  if not fight and w(0xff8008) == 0x0a and w(0xff8dce) > 0 and w(0xff8878) > 0 and w(0xff8478) > 0 then
    fight = frame
    print(string.format('DIAG[%s] LUTA real no frame %d', TAG, fight))
  end
  if fight then
    local rel = frame - fight
    local dx = math.abs(w(0xff8854) - w(0xff8454))
    if dx > 30 then hold(p1r, true) else hold(p1r, false); if frame % 14 == 0 then pulse(d1, 3) end end
    if frame % 45 == 0 then pulse(d2, 3) end
    if rel > 1900 then finish('luta concluida (boot ok)') end
  end
  if frame % 300 == 0 then print(info()) end
  if frame == 5200 and not fight then finish('nunca chegou em luta') end
end)
