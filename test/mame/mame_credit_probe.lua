-- Diagnostico: os pulsos de ficha param de aparecer no registro 0x804020 depois
-- de N fichas.  Hipotese: coin lockout quando o credito bate no maximo do jogo.
-- Roda na TELA DE ATRACTO (sem luta, rapido) e aperta 16 fichas, uma por vez,
-- mostrando a cada passo: espelho 0x804020, valor vivo da porta IN2, e os bytes
-- de 0xFF8000..0xFF9FFF que mudaram desde o passo anterior (para achar o
-- contador de credito).  Se em algum passo a ficha deixa de aparecer no
-- espelho/porta, o lockout esta confirmado.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local function wd(a) return p:read_u16(a) end
local function b(a) return p:read_u8(a) end
local function log(fmt, ...) io.write('CR ' .. string.format(fmt, ...) .. '\n'); io.flush() end

local frame, n, prev = 0, 0, nil
local function snap()
  local t = {}
  for a = 0xff8000, 0xff9fff do t[a] = b(a) end
  return t
end
local function diffs(a, c)
  local out = {}
  for k, v in pairs(c) do if a[k] ~= v then out[#out + 1] = string.format('%05x:%02x>%02x', k, a[k], v) end end
  table.sort(out)
  return out
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 200 then prev = snap(); log('BASE ok quadros=%d', frame) end
  if frame >= 400 and frame < 400 + 16 * 150 then
    local k = math.floor((frame - 400) / 150)          -- 16 passos
    local ph = (frame - 400) % 150
    if ph == 20 then
      local cur = snap()
      local d = diffs(prev, cur)
      prev = cur
      log('PASSO %d espelho=%04x seq_ok', k, wd(0x804020))
      if #d > 0 and #d < 40 then log('   mudou(%d): %s', #d, table.concat(d, ' ')) end
    end
    if ph == 40 then coin:set_value(1) end
    if ph == 60 then
      log('   com ficha abaixada: espelho=%04x porta=%04x', wd(0x804020), in2:read())
    end
    if ph == 100 then coin:clear_value() end
  end
  if frame == 400 + 16 * 150 + 60 then
    pcall(function()
      log('DIPS:')
      for tag, dev in pairs(manager.machine.dips) do
        log('  dispositivo %s', tag)
        for i, f in ipairs(dev.fields) do
          log('    [%d] %s = %d', i, tostring(f.name), f.value)
        end
      end
    end)
    log('FIM fichas_apertadas=16')
    manager.machine:exit()
  end
end)
