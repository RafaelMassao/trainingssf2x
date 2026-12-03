-- V23 PROBE 54 - LER A PALETA DIRETO DA CPS-B (0x900000).
-- As sondas de foto vinham chutando linha de paleta.  Aqui e leitura crua: cada
-- linha tem 16 canetas de 12 bits em BGR, e o atributo do objeto escolhe a
-- linha.  Para cada linha imprime a caneta mais branca e a mais escura; assim
-- da para escolher, sem emulator de iteraao, a linha que tem TINTA BRANCA com
-- CONTORNO PRETO (o do cronometro "99" e dos numeros de vida) e a linha amarela
-- solida da barra de vida.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local LOG = io.open(OUT .. 'p54.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local band = (bit and bit.band) or function(a,b) return a % (b*2) < b and (a - a%(b*2))//0 end
local function shr(w,n) return math.floor(w / 2^n) % 65536 end
local function and13(w,n) return w % (n+1) end
local function rgb(w)
  local b = shr(w, 8) % 16
  local g = shr(w, 4) % 16
  local r = w % 16
  return r * 17, g * 17, b * 17
end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, done = 0, nil, false
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then tfight = frame; say(string.format('P54 LUTA %d\n', tfight)) end
  if not tfight then return end
  local t = frame - tfight
  if t == 120 and not done then
    done = true
    for row = 0, 511 do
      local best_w, best_i, dark_w, dark_i, pure_w = -1, -1, 9999, -1, {}
      for pen = 0, 15 do
        local w = prog:read_u16(0x900000 + (row * 16 + pen) * 2)
        local r, g, b = rgb(w)
        local lum = r + g + b
        if lum > best_w then best_w = lum; best_i = pen end
        if lum < dark_w then dark_w = lum; dark_i = pen end
        if r >= 250 and g >= 250 and b >= 250 then table.insert(pure_w, pen) end
      end
      if #pure_w > 0 or (row < 0x20) or (row >= 0x100 and row <= 0x112) then
        local r, g, b = rgb(prog:read_u16(0x900000 + (row * 16 + best_i) * 2))
        local dr, dg, db = rgb(prog:read_u16(0x900000 + (row * 16 + dark_i) * 2))
        say(string.format('ROW %03X mais_clara=pen%d(%d,%d,%d) mais_escura=pen%d(%d,%d,%d) brancos=%s\n',
            row, best_i, r, g, b, dark_i, dr, dg, db, table.concat(pure_w, ',')))
      end
    end
    say('P54 FIM\n')
    manager.machine:exit()
  end
end)
say('P54 inicio\n')
