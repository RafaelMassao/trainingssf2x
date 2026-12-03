-- V21 PROBE 26 - teto real do contador de stun e o temporizador de "link".
--
-- Preciso saber, no jogo original (sem STUN NUNCA):
--   1) ate onde vai o contador de stun antes de o personagem estornar -- a
--      referencia do POF mostra 34 e e isso que decide a escala da barra;
--   2) se existe um campo nativo de contagem regressiva (a segunda barra, o
--      "link" entre golpes) -- se existir, a barra le o campo vivo e nao uma
--      sombra nossa, igual ao script.
-- Metodo: Boxer vs Boxer, stun normal, P1 anda para dentro e soca forte sem
-- parar; todo byte das janelas 0xFF88A0..0xFF88B8 e 0xFF8850..0xFF8870 (bloco
-- do P2) e registrado quando muda, junto com o estado do objeto 0xFF8851.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'sp26')
local LOG = io.open(OUT .. TAG .. '.log', 'w')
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

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1 = ports[':IN1'].fields
local RT = p1['P1 Right']
local B5 = p1['P1 Button 5']

local RANGES = { { 0xff88a0, 0xff88b8 }, { 0xff8850, 0xff8870 } }
local ultimo, maximo = {}, {}
local hits = 0
for r = 1, #RANGES do
  ultimo[r], maximo[r] = {}, {}
  for a = RANGES[r][1], RANGES[r][2] do ultimo[r][a] = -1; maximo[r][a] = 0 end
end

local frame, tfight = 0, nil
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
  if frame == 1250 then
    prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 0)        -- HUD desligado: quero o jogo puro
    prog:write_u8(0xff7f04, 0)        -- stun NORMAL (NUNCA desligado)
    say(string.format('SP LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t > 40 then if (t % 40) < 6 then RT:set_value(1) else RT:clear_value() end end
  if (t % 18) < 4 then B5:set_value(1) else B5:clear_value() end
  if (t % 18) == 4 then hits = hits + 1 end
  for r = 1, #RANGES do
    for a = RANGES[r][1], RANGES[r][2] do
      local v = prog:read_u8(a)
      if v > maximo[r][a] then maximo[r][a] = v end
      if v ~= ultimo[r][a] then
        ultimo[r][a] = v
        say(string.format('SP t=%d a=%06X v=%02X hits=%d st=%02X\n',
                          t, a, v, hits, prog:read_u8(0xff8851)))
      end
    end
  end
  if t == 2600 then
    for r = 1, 2 do
      local s = 'SP MAX r=' .. r .. ' '
      for a = RANGES[r][1], RANGES[r][2] do
        if maximo[r][a] > 0 then s = s .. string.format('%06X:%02X ', a, maximo[r][a]) end
      end
      say(s .. '\n')
    end
    say('SP FIM hits=' .. hits .. '\n')
    manager.machine:exit()
  end
  if frame > 9000 then say('SP TIMEOUT\n'); manager.machine:exit() end
end)
say('SP inicio\n')
