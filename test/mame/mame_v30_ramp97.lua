-- Sonda 97 (V30) - rampa de cor das barras do boneco, SEM intro no caminho.
-- A sonda 96 fotografou durante a panoramica do round (sem lutador e sem HUD),
-- e escrevia a janela no byte errado (0xFF88AB e o byte BAIXO da word +0x5C,
-- em big-endian; write_u16 la poria o valor no byte ALTO).  Aqui: espera o HUD
-- aparecer de verdade (confere as 22 pastilhas do painel na RAM de objetos),
-- segura o medidor em 0..34 e fotografia a barra a cada troca de balde.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'p97'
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
say('P97 chip recarregado (' .. #raw .. ' B)\n')
local OV = 0x709368
local function is_checker(c)
  return (c >= 0xF270 and c <= 0xF271) or (c >= 0xF280 and c <= 0xF281)
end
local function painel_ok()
  local ok = 0
  for i = 0, 21 do
    if is_checker(prog:read_u16(OV + i * 8 + 4)) then ok = ok + 1 end
  end
  return ok
end
local frame, tfight, hud = 0, nil, 0
local shot, resets, prev_magic, lastb = 0, 0, 0, -1
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local jab = in0.fields['P1 Button 1']
local function limite()
  local st = prog:read_u8(0xff8aff) % 32
  local v = prog:read_u16(0x7f1c6 + st)
  if v == 0 then v = 34 end
  return v
end
local function foto(m, lim, rot)
  local b = lim > 0 and math.floor(m * 6 / lim) or 0
  if b > 5 then b = 5 end
  shot = shot + 1
  manager.machine.screens[':screen']:snapshot(
      string.format('%s%s-%s%d-m%02d-l%d.png', OUT, TAG, rot, b, m, lim))
  say(string.format('P97 FOTO %s balde=%d medidor=%d janela_sombra=%d lim=%d\n',
      rot, b, m, prog:read_u8(0xff301d), lim))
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
    say(string.format('P97 LUTA %d limite=%d\n', tfight, limite()))
  end
  if not tfight then return end
  local mg = prog:read_u16(0xff3000)
  if mg == 0x4748 then prev_magic = 1 end
  if prev_magic == 1 and mg == 0 then
    resets = resets + 1; prev_magic = 0
    say('P97 RESET em t' .. (frame - tfight) .. '\n')
  end
  local t = frame - tfight
  local lim = limite()
  if hud == 0 then
    local p = painel_ok()
    if p >= 22 then
      hud = t
      say(string.format('P97 HUD VIVO em t%d pastilhas=%d\n', t, p))
    elseif t > 900 then
      say(string.format('P97 SEM HUD ate t%d pastilhas=%d -- aborta\n', t, p))
      LOG:close(); manager.machine:exit()
    end
    return
  end
  local k = t - hud          -- 0 = primeiro quadro com HUD na RAM
  -- A panoramica de introducao do round dura ~6 s (medido na sonda 97: as fotos
  -- tiradas em k=21..371 nao tem lutador nem HUD no video, embora a RAM de
  -- objetos ja esteja escrita).  Entao espera k>=620 antes de varrer.
  if k < 620 then
    if k % 100 == 0 then
      say(string.format('P97 aguarda intro k%d p1x=%04X p2x=%04X painel=%d estado=%04X\n',
          k, prog:read_u16(0xff8454), prog:read_u16(0xff8854), painel_ok(),
          prog:read_u16(0xff8008)))
    end
    return
  elseif k < 620 + 35 * 10 then
    local m = math.floor((k - 620) / 10)
    prog:write_u8(0xff88ad, m)         -- byte BAIXO do medidor (+0x5E)
    prog:write_u8(0xff88ab, 100)       -- byte baixo da janela (+0x5C)
    local b = lim > 0 and math.floor(m * 6 / lim) or 0
    if b > 5 then b = 5 end
    if b ~= lastb then lastb = b; if m > 0 then foto(m, lim, 'v') end end
    if (k - 620) % 50 == 0 then
      say(string.format('P97 t%d k%d forcado=%d sombraM=%d sombraJ=%d painel=%d\n',
          t, k, m, prog:read_u8(0xff301c), prog:read_u8(0xff301d), painel_ok()))
    end
  elseif k == 1000 then
    prog:write_u8(0xff88ad, 0)
    prog:write_u8(0xff88ab, 2)         -- janela curta: medidor tem que zerar
    say('P97 solta medidor, janela=2\n')
  elseif k == 1060 then
    foto(prog:read_u8(0xff301c), lim, 'z')
    say(string.format('P97 apos expirar: sombraM=%d sombraJ=%d\n',
        prog:read_u8(0xff301c), prog:read_u8(0xff301d)))
  elseif k >= 1100 and k < 1400 then
    -- jabs reais, sem andar: mantem o medidor subindo devagar
    if (k - 1100) % 20 == 0 then jab:set_value(1) end
    if (k - 1100) % 20 == 4 then jab:clear_value() end
    local m = prog:read_u8(0xff88ad)
    local b = lim > 0 and math.floor(m * 6 / lim) or 0
    if b > 5 then b = 5 end
    if b ~= lastb and m > 0 and shot < 24 then lastb = b; foto(m, lim, 'r') end
  else
    jab:clear_value()
  end
  if k == 1440 then
    say(string.format('P97 FIM resets=%d fotos=%d\n', resets, shot))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('P97 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P97 inicio\n')
