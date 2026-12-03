-- Sonda 99 (V30) - "o nosso codigo esta rodando?"
-- Mede, a cada frame depois do estado de luta:
--   GH_SEQ 0xFF300C  = contador nosso, incrementado em VBlank -> prova que o hook roda
--   paleta linha 0x16 caneta 2 (deve ser 0x05F0 = verde) -> prova que gh_v30_pal rodou
--   hexdump de 0xFF8000..0xFF801F e dos ponteiros dos lutadores
--   sentinela: escreve 0xBEEF no codigo do registro #0 do bloco do painel e ve se
--     o nosso proprio codigo reescreve o valor no frame seguinte (hook ativo)
-- Fotos: quando o medidor for forcado em cada balde.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'p99'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']

local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do
  prog:write_direct_u16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
end
say('P99 chip recarregado\n')

local OV = 0x709368
local PAL16 = 0x900000 + 0x16 * 32 + 4
local PAL17 = 0x900000 + 0x17 * 32 + 4
local frame = 0
local tf = nil
local last_seq = -1
local seq_moves = 0

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin = in2.fields['Coin 1']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local METER = 0xFF88AD
local LINK = 0xFF88AB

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

  local st = prog:read_u16(0xff8008)
  local seq = prog:read_u16(0xff300c)
  if not tf then
    if st == 0x0a then
      tf = frame
      prog:write_u8(0xff7f04, 0)
      prog:write_u8(0xff7f06, 1)
      say(string.format('P99 LUTA %d seq=%04X st=%04X\n', tf, seq, st))
      for a = 0xff8000, 0xff801e, 2 do
        say(string.format('  %06X=%04X ', a, prog:read_u16(a)))
      end
      say('\n')
    end
    return
  end

  -- 1) o nosso codigo roda? GH_SEQ precisa mudar a cada frame
  if seq ~= last_seq then seq_moves = seq_moves + 1 end
  last_seq = seq

  -- 2) a rampa esta na paleta?
  local pal = prog:read_u16(PAL16)
  local pal2 = prog:read_u16(PAL17)

  -- 3) sentinela no registro do painel
  if frame == (tf + 40) then prog:write_u16(OV + 4, 0xbeef) end

  local t = frame - tf
  if t % 10 == 0 and t <= 120 then
    local rec0 = string.format('%04X/%04X/%04X',
      prog:read_u16(OV + 2), prog:read_u16(OV + 4), prog:read_u16(OV + 6))
    say(string.format(
      'P99 t=%-4d q=%d st=%04X seq=%04X moves=%d pal16=%04X pal17=%04X reg0=%s med=%d link=%d\n',
      t, frame, st, seq, seq_moves, pal, pal2, rec0,
      prog:read_u8(METER), prog:read_u16(LINK)))
  end

  -- 4) forcar o medidor em cada balde e fotografar
  local lim = 34
  local bucket = nil
  if t >= 130 then
    local idx = math.floor((t - 130) / 60)
    if idx <= 6 then
      local vals = {0, 3, 9, 14, 20, 26, 33}
      prog:write_u8(METER, vals[idx + 1])
      prog:write_u8(0xFF88AF, 120)
      bucket = vals[idx + 1]
    end
  end
  if bucket and (t - 130) % 60 == 55 then
    local f = string.format('%s-b%d-v%02d.png', TAG, bucket == 0 and 0 or
        math.min(5, math.floor(bucket * 6 / lim)), bucket)
    manager.machine.screens[':screen']:snapshot(OUT .. f)
    say(string.format('P99 FOTO %s t=%d seq=%04X pal16=%04X pal17=%04X\n', f, t, seq, pal, pal2))
  end

  -- 5) o que a placa mostra? uma foto so quando houver HUD no video
  if t == 200 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-t200.png') end
  if t == 600 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-t600.png') end

  if t > 700 then
    say(string.format('P99 FIM moves=%d (frames=%d)\n', seq_moves, t))
    LOG:close(); manager.machine:exit()
  end
  if frame > 40000 then say('P99 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P99 inicio\n')
