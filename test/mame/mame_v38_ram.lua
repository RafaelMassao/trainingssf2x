-- mame_v38_ram.lua - confirma na RAM viva os campos que o viewer do FightCade
-- (Sako.lua) usa para as caixas AMARELA (alcance do agrarrdo, base+0x64) e
-- BRANCA/PRETA (throwable, base+0x6C, cor trocada quando base+0x181 > 0).
-- Imprime, por situacao, os 4 words + flag + posicao dos dois lutadores, e a
-- caixa ja convertida para pixel de tela (mesma convengao da ROM).
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38ram'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function sw(a) local v = w(a); return v < 0x8000 and v or v - 0x10000 end
local function s8(v) return v < 128 and v or v - 256 end
say(string.format('%s chip %d B hook=%04X\n', TAG, #raw, w(0x382794)))

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = in0.fields
local up, dn, lf, rt = f['P1 Up'], f['P1 Down'], f['P1 Left'], f['P1 Right']
local b1, b3, b6 = f['P1 Button 1'], f['P1 Button 3'], f['P1 Button 6']
local REL, frame, tfight = {}, 0, nil
local function hold(k, n) k:set_value(1); REL[#REL + 1] = { k = k, at = frame + (n or 4) } end
local function pulse(k, n) hold(k, n or 4) end

local function relatorio(nm)
  local sl, st = sw(0xff8ed4), sw(0xff8ed6)
  for _, base in ipairs({0xff844e, 0xff884e}) do
    local pl = (base == 0xff844e) and 'P1' or 'P2'
    local px, py = sw(base + 0x06), sw(base + 0x0a)
    local sxx, syy = px - sl, 239 - py + st
    local hx, hy, hrx, hry = sw(base + 0x64), sw(base + 0x66), w(base + 0x68), w(base + 0x6a)
    local tx, ty = sw(base + 0x6c), sw(base + 0x6e)
    local flip = b(base + 0x12)
    say(string.format(
      '%s %s st=%04X anim=%06X flip=%d pos=(%d,%d)->(%d,%d) ' ..
      'THROW[64..6A]=(%d,%d,%d,%d) -> L=%d R=%d T=%d B=%d | ' ..
      'ABL[6C..6E]=(%d,%d) -> L=%d R=%d T=%d B=%d | 181=%d 143=%d 1A1=%d 1BF=%d id=%02X/%02X/%02X',
      nm, pl, w(base + 0x02), prog:read_u32(base + 0x1a), flip, px, py, sxx, syy,
      hx, hy, hrx, hry,
      sxx + (flip == 1 and -hx or hx) - hrx, sxx + (flip == 1 and -hx or hx) + hrx,
      syy - hy - hry, syy - hy + hry,
      tx, ty, sxx - tx, sxx + tx, syy - ty, syy,
      b(base + 0x181), b(base + 0x143), b(base + 0x1a1), b(base + 0x1bf),
      b(prog:read_u32(base + 0x1a) + 0x08), b(prog:read_u32(base + 0x1a) + 0x09),
      b(prog:read_u32(base + 0x1a) + 0x0a)))
  end
end

local fase, f0 = nil, 0
local function vai(nm) fase, f0 = nm, frame; say('## FASE ' .. nm .. '\n') end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #REL, 1, -1 do if frame >= REL[i].at then REL[i].k:clear_value(); table.remove(REL, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 0)
    prog:write_u8(0xff801c, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight)); vai('pe')
  end
  if not tfight then return end
  local t = frame - tfight
  if t < 40 then return end
  if fase == 'pe' then
    if t % 10 == 0 then relatorio('pe') end
    if frame - f0 > 60 then hold(dn, 40); vai('agacha') end
  elseif fase == 'agacha' then
    hold(dn, 10); if (frame - f0) % 8 == 0 then relatorio('agachado') end
    if frame - f0 > 60 then vai('aproxima')
    elseif frame - f0 > 40 then hold(dn, 10) end
  elseif fase == 'aproxima' then
    local d = sw(0xff8854) - sw(0xff8454)
    if math.abs(d) > 26 then hold(rt, 6) else relatorio('colado', true); vai('agarra') end
    if frame - f0 > 260 then relatorio('colado-2'); vai('agarra') end
  elseif fase == 'agarra' then
    hold(rt, 12); hold(b3, 5)
    if (frame - f0) % 3 == 0 then relatorio('agarra-t') end
    if frame - f0 > 66 then vai('ar') end
  elseif fase == 'ar' then
    if frame - f0 == 2 then hold(up, 10) end
    if (frame - f0) % 4 == 0 then relatorio('no-ar') end
    if frame - f0 > 60 then vai('soco') end
  elseif fase == 'soco' then
    pulse(b1, 4); if (frame - f0) % 4 == 0 then relatorio('soco') end
    if frame - f0 > 40 then
      relatorio('final'); say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio')
