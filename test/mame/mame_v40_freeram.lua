-- V40: procura bloco de RAM que o JOGO nao toca (para a sombra do carimbo).
-- Roda com a ROM10 entregue (V39) e com as flags de HUD/HITBOX desligadas,
-- entao o unico escrita nossa e o proprio bloco de flags em 0xff7f00..0xff7fd0.
-- Reporta runs intactos de >=96 bytes na janela 0xff7fd0..0xff9000.
local TAG = os.getenv('V38_TAG') or 'freetest'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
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
if fh then
  local raw = fh:read('*a'); fh:close()
  for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
  say(TAG .. ' chip ' .. CHIP .. '\n')
end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local P = in0.fields
local BTN = { 'P1 Weak Punch', 'P1 Medium Kick', 'P1 Strong Punch' }
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37

local BASE, WORDS = 0xff7fd0, (0xff9000 - 0xff7fd0) / 2
local orig, touched = {}, {}
local frame, tfight, phase = 0, nil, 'boot'   -- boot -> snap -> lived -> test -> report
local SNAP_AT, LIVE = 60, 1500
local runs = {}

local function collect()
  local i = 0
  while i < WORDS do
    if touched[i] == 0 then
      local j = i
      while j < WORDS and touched[j] == 0 do j = j + 1 end
      if (j - i) * 2 >= 96 then
        runs[#runs + 1] = { a = i, b = j }
      end
      i = j
    else
      i = i + 1
    end
  end
end

local function verify()
  -- escreve marcador e confere: bloco que nao grava nao e RAM de verdade
  for _, r in ipairs(runs) do
    local a = BASE + r.a * 2
    local ok = true
    for k = r.a, r.b - 1 do prog:write_direct_u16(BASE + k * 2, 0x5AA5) end
    for k = r.a, r.b - 1 do
      if w(BASE + k * 2) ~= 0x5AA5 then ok = false; break end
    end
    for k = r.a, r.b - 1 do prog:write_direct_u16(BASE + k * 2, orig[k]) end
    if ok then
      say(string.format('%s RAM %08X..%08X (%d bytes) ESCREVIVEIS\n', TAG, a,
          BASE + r.b * 2 - 1, (r.b - r.a) * 2))
    else
      say(string.format('%s bloco %08X (%d B) NAO grava\n', TAG, a, (r.b - r.a) * 2))
    end
  end
  say(string.format('%s fim: %d blocos (janela %dB, %d quadros, luta=%d)\n',
      TAG, #runs, WORDS * 2, LIVE, w(0xff8008)))
  LOG:close(); manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    say(TAG .. ' LUTA ' .. tfight .. '\n')
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
  end
  if not tfight then return end
  local t = frame - tfight
  if phase == 'boot' and t >= SNAP_AT then
    for i = 0, WORDS - 1 do orig[i] = w(BASE + i * 2); touched[i] = 0 end
    phase = 'lived'
    say(TAG .. ' snapshot ok\n')
  elseif phase == 'lived' then
    for i = 0, WORDS - 1 do
      if touched[i] == 0 and w(BASE + i * 2) ~= orig[i] then touched[i] = 1 end
    end
    -- mantem o jogo trabalhando: socos e pulos intercalados
    if frame % 40 == 0 then
      local b = P[BTN[(math.floor(frame / 40) % 3) + 1]]
      b:set_value(1)
    end
    if frame % 44 == 0 then P[BTN[(math.floor(frame / 40) % 3) + 1]]:clear_value() end
    if frame % 90 == 0 then P['P1 Up']:set_value(1) end
    if frame % 95 == 0 then P['P1 Up']:clear_value() end
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
    if frame % 50 == 0 then prog:write_u16(0xff8fe3, 99) end   -- nao deixa acabar o round
    if t >= SNAP_AT + LIVE then phase = 'test'; collect(); verify() end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
