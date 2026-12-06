-- V51: levar o jogo ate a LUTA com video real (xvfb + -video soft) para que o
-- watcher (ffmpeg x11grab) tire prints de verdade.  Nao mede nada; so abre a
-- luta, liga HUD/HITBOX e fica uns segundos batendo.
-- Env: V51_HUD / V51_HIT (1/0), V51_BOX (1 = apertar botoes de vez em quando).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/v51shot.log'
local LOG = io.open(OUT, 'w')
local function say(s) LOG:write(s); LOG:flush() end
local HUD = tonumber(os.getenv('V51_HUD') or '1')
local HIT = tonumber(os.getenv('V51_HIT') or '1')
local ATK = tonumber(os.getenv('V51_BOX') or '1')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local UP, RT = in0.fields['P1 Up'], in0.fields['P1 Right']
local BOTAO = nil
-- nomes REAIS medidos no ioport (docs/VALIDACAO.md do repo): 'P1 Strong Punch'
-- NAO existe; soco forte = P1 Button 3, chute forte = P1 Button 6.
for _, nome in ipairs({ 'P1 Button 2', 'P1 Button 3', 'P1 Button 5',
                        'P1 Button 6' }) do
  local f = in0.fields[nome]
  if f then BOTAO = f; say('botao: ' .. nome .. '\n'); break end
end
local function w(a) return prog:read_u16(a) end
local frame, tfight, avisado = 0, nil, false
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37

local function flag(path)
  local f = io.open(path, 'w'); if f then f:write('ok'); f:close() end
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
  if frame == 1250 then
    prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10)
  end
  if (not tfight) and w(0xff8008) == 0x0a then
    tfight = frame
    say('LUTA ' .. tfight .. '\n')
    flag('/tmp/v51_fight.flag')
  end
  if tfight then
    local r = frame - tfight
    -- o jogo limpa a RAM na abertura do round: reafirmar as flags sempre
    prog:write_u8(HUD_ON, HUD); prog:write_u8(HIT_ON, HIT)
    if r == 40 then
      say('flags HUD=' .. HUD .. ' HIT=' .. HIT .. '\n')
      flag('/tmp/v51_ready.flag')
      avisado = true
    end
    if ATK == 1 and BOTAO and r > 40 then
      if (r % 70) < 6 then BOTAO:set_value(1) else BOTAO:clear_value() end
      if (r % 70) >= 20 and (r % 70) < 26 then RT:set_value(1) else RT:clear_value() end
    end
    if r == 240 then say('print pronto\n') end
    if r == 400 then LOG:close(); manager.machine:exit() end
  end
  if frame > 9000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
