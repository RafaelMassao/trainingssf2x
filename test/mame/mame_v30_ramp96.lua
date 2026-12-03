-- Sonda 96 (V30) - rampa de cor das barras do boneco.
-- Fase 1: segura os campos vivos de stun do P2 (0xFF88AD medidor / 0xFF88AB
-- janela) em valores escolhidos, para fotografar a barra em TODOS os seis
-- baldes da rampa, inclusive no vermelho (28..34) e no zeramento.
-- Fase 2: jabs reais (anda e bate, igual ao soak 82) para provar que a rampa
-- segue o medidor do jogo sem nenhum truque.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'p96'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P96 chip recarregado (' .. #raw .. ' B)\n')
local frame, tfight = 0, nil
local shot, resets, prev_magic, lastb = 0, 0, 0, -1
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local right, jab, strong = in0.fields['P1 Right'], in0.fields['P1 Button 1'], in0.fields['P1 Button 3']
local function limite()
  local st = prog:read_u8(0xff8aff) % 32
  local v = prog:read_u16(0x7f1c6 + st)
  if v == 0 then v = 34 end
  return v
end
local function foto(m, lim)
  local b = lim > 0 and math.floor(m * 6 / lim) or 0
  if b > 5 then b = 5 end
  shot = shot + 1
  manager.machine.screens[':screen']:snapshot(
      string.format('%s%s-b%d-m%02d-l%d.png', OUT, TAG, b, m, lim))
  say(string.format('P96 FOTO balde=%d medidor=%d lim=%d\n', b, m, lim))
  return b
end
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
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    say(string.format('P96 LUTA %d limite=%d\n', tfight, limite()))
  end
  if not tfight then return end
  local mg = prog:read_u16(0xff3000)
  if mg == 0x4748 then prev_magic = 1 end
  if prev_magic == 1 and mg == 0 then
    resets = resets + 1; prev_magic = 0
    say('P96 RESET em t' .. (frame - tfight) .. '\n')
  end
  local t = frame - tfight
  local lim = limite()
  if t <= 30 then
    return
  elseif t <= 30 + 40 * 8 then
    -- FASE 1: medidor 0..39, oito quadros por valor; foto a cada troca de balde
    local m = math.floor((t - 31) / 8)
    prog:write_u8(0xff88ad, m)
    prog:write_u16(0xff88ab, 120)
    prog:write_u8(0xff88ae, 0)      -- nao deixa o dizzy de duracao entrar
    local b = lim > 0 and math.floor(m * 6 / lim) or 0
    if b > 5 then b = 5 end
    if b ~= lastb then lastb = b; if m > 0 then foto(m, lim) end end
    if (t - 31) % 40 == 0 then
      say(string.format('P96 t%d forcado=%d sombra=%d janela=%d lim=%d\n',
          t, m, prog:read_u8(0xff301c), prog:read_u8(0xff301d), lim))
    end
  elseif t == 360 then
    -- zeramento: solta o campo e deixa a janela expirar
    prog:write_u8(0xff88ad, 0); prog:write_u16(0xff88ab, 3)
    right:clear_value(); jab:clear_value(); strong:clear_value()
    say('P96 zera janela\n')
  elseif t >= 420 and t <= 440 then
    say(string.format('P96 apos zero: sombra=%d janela=%d\n',
        prog:read_u8(0xff301c), prog:read_u8(0xff301d)))
    if t == 425 then foto(0, lim) end
    lastb = -1
  elseif t > 460 and t <= 1500 then
    -- FASE 2: jabs reais
    if t < 520 then right:set_value(1) else right:clear_value() end
    local ph = (t - 520) % 24
    if ph >= 0 and ph < 3 then jab:set_value(1) elseif ph == 3 then jab:clear_value() end
    if ph == 12 and t >= 560 then strong:set_value(1) elseif ph == 15 then strong:clear_value() end
    local m, w = prog:read_u8(0xff88ad), prog:read_u8(0xff88ab)
    if m ~= 0 or w ~= 0 then
      local b = lim > 0 and math.floor(m * 6 / lim) or 0
      if b > 5 then b = 5 end
      if b ~= lastb and m > 0 and shot < 24 then lastb = b; foto(m, lim) end
    end
    if (t - 460) % 100 == 0 then
      say(string.format('P96 t%d REAL medidor=%d janela=%d sombra=%d hits=%d\n',
          t, m, w, prog:read_u8(0xff301c), prog:read_u8(0xff301f)))
    end
  else
    right:clear_value(); jab:clear_value(); strong:clear_value()
  end
  if t == 1520 then
    say(string.format('P96 FIM resets=%d fotos=%d\n', resets, shot))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('P96 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P96 inicio\n')
