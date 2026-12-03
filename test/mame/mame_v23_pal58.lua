-- V23 PROBE 58 - DESPEJO COMPLETO DA PALETA CPS-B (512 linhas x 16 canetas).
-- Serve para escolher, sem chute, a linha em que a CANETA usada pelo azulejo
-- solido e branca (para o preenchimento) e a em que a mesma caneta e preta
-- (para a tarja do fundo, que hoje e listrada e deixa o cenario avermelhado do
-- palco aparecer atras do texto).
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local LOG = io.open(OUT .. 'p58.log', 'w')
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
local function shr(w, n) return math.floor(w / 2^n) % 65536 end
local function rgb(w) return (w % 16) * 17, (shr(w, 4) % 16) * 17, (shr(w, 8) % 16) * 17 end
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
  if prog:read_u16(0xff8008) == 0x0a and not tfight then tfight = frame end
  if not tfight then return end
  if frame - tfight == 110 and not done then
    done = true
    for row = 0, 511 do
      local t = {}
      for pen = 0, 15 do
        local w = prog:read_u16(0x900000 + (row * 16 + pen) * 2)
        local r, g, b = rgb(w)
        table.insert(t, string.format('%d,%d,%d', r, g, b))
      end
      say(string.format('ROW %03X %s\n', row, table.concat(t, ' ')))
    end
    say('P58 FIM\n')
    manager.machine:exit()
  end
end)
say('P58 inicio\n')
