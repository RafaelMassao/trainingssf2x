-- Diagnostico do coin lockout (sem luta, rapido).
-- Aperta ficha em passos de 120 frames e, a cada passo:
--   * diz se o bit da ficha apareceu na porta (lockout = nao aparece);
--   * procura em 0xFF8000..0xFF9FFF bytes que tenham virado igual ao numero de
--     fichas (candidatos a contador de credito);
--   * no fim, lista a API do campo (para ver se existe 'lock' e afins).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin = in2.fields['Coin 1']
local function b(a) return p:read_u8(a) end
local function log(fmt, ...) io.write('CR2 ' .. string.format(fmt, ...) .. '\n'); io.flush() end

local frame, step = 0, 0
local cand = {}
local N = 30
emu.register_frame_done(function()
  frame = frame + 1
  if frame < 300 then return end
  local t = frame - 300
  step = math.floor(t / 120)
  local ph = t % 120
  if step >= N then
    log('FIM passos=%d', N)
    log('candidatos a credito:')
    for a, v in pairs(cand) do log('   %05x visto=%d', a, v) end
    pcall(function()
      local mt = getmetatable(coin)
      local idx = mt and mt.__index
      local ks = {}
      if idx then for k, _ in pairs(idx) do ks[#ks + 1] = tostring(k) end end
      table.sort(ks)
      log('API ioport_field: %s', table.concat(ks, ' '))
    end)
    manager.machine:exit()
    return
  end
  if ph == 20 then coin:set_value(1) end
  if ph == 45 then
    local ok = (in2:read() % 0x2000) < 0x1000
    log('PASSO %02d f=%d ficha_na_porta=%s espelho=%04x', step, frame, ok and 'SIM' or 'NAO', in2:read())
    coin:clear_value()
  end
  if ph == 100 then
    for a = 0xff8000, 0xff9fff do
      if b(a) == step + 1 then cand[a] = (cand[a] or 0) + 1 end
    end
  end
end)
