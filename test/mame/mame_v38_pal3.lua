-- mame_v38_pal3.lua - quais das 128 linhas de paleta de OBJETO o jogo realmente
-- usa durante a luta (varrendo a fila de objetos do proprio jogo) e se essas
-- linhas mudam de quadro em quadro.
-- Objetivo da V38: escolher linhas LIVRES para pintar vermelho/verde/azul/
-- amarelo/branco/preto das caixas, sem alterar grafico nenhum do jogo.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38p6'
local C1 = tonumber(os.getenv('V38_C1')) or 10
local C2 = tonumber(os.getenv('V38_C2')) or 10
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
local function w(a) return prog:read_u16(a) end
say(string.format('%s chip %d B chars=%d/%d\n', TAG, #raw, C1, C2))

local OBJB = 0x700000            -- registro 0 do banco A (621 = 0x701368)
local used, usedall, mmin, mmax = {}, {}, 9999, -1
local function scan(tag)
  for _, bank in ipairs({OBJB, OBJB + 0x8000}) do
  for i = 0, 620 do
    local a = bank + i * 8
    local x, tile, attr = w(a), w(a + 4), w(a + 6)
    if tile ~= 0 and (x % 0x8000) ~= 0 then
      local L = attr % 128
      used[L] = (used[L] or 0) + 1
      if i < mmin then mmin = i end
      if i > mmax then mmax = i end
      usedall[#usedall + 1] = string.format('%d:%04X', L, attr)
    end
  end
  end
  local ks = {}
  for k in pairs(used) do ks[#ks + 1] = k end
  table.sort(ks)
  say(string.format('%s %s usadas=%d [%s] regs=%d..%d\n', TAG, tag, #ks, table.concat(ks, ','), mmin, mmax))
  mmin, mmax = 9999, -1
  return ks
end
local PAL = 0x900000
local snaps = {}
local function dumplines(nm)
  local t = {}
  for L = 0, 127 do
    local s = {}
    for i = 0, 15 do s[i + 1] = w(PAL + L * 32 + i * 2) end
    t[L + 1] = s
  end
  snaps[nm] = t
end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = in0.fields
local rt, b1, b3 = f['P1 Right'], f['P1 Button 1'], f['P1 Button 3']
local REL, frame, tfight, fase, f0 = {}, 0, nil, nil, 0
local function hold(k, n) k:set_value(1); REL[#REL + 1] = { k = k, at = frame + (n or 4) } end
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
  if frame == 1250 then prog:write_u8(0xff87df, C1); prog:write_u8(0xff8bdf, C2) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 0)
    fase, f0 = 'luta', frame
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then
    for _, bank in ipairs({OBJB, OBJB + 0x8000}) do
      local s = {}
      for i = 0, 620 do
        local a = bank + i * 8
        if w(a) ~= 0 or w(a + 4) ~= 0 then s[#s + 1] = string.format('r%d=%04X,%04X,%04X,%04X', i, w(a), w(a + 2), w(a + 4), w(a + 6)) end
      end
      say(string.format('%s banco %06X nao-zero=%d: %s\n', TAG, bank, #s, table.concat(s, ' | ')))
    end
    dumplines('a'); scan('t60')
  end
  if t == 61 then dumplines('b') end
  if t == 62 then dumplines('c') end
  if t == 70 then
    -- diferenca quadro a quadro
    local n = 0
    for L = 1, 128 do
      for i = 1, 16 do
        if snaps['a'][L][i] ~= snaps['b'][L][i] or snaps['b'][L][i] ~= snaps['c'][L][i] then
          n = n + 1
          if n <= 24 then
            say(string.format('%s anima L=%d pen=%d %04X/%04X/%04X\n', TAG, L - 1, i - 1,
                snaps['a'][L][i], snaps['b'][L][i], snaps['c'][L][i]))
          end
        end
      end
    end
    say(string.format('%s total entradas que animam = %d\n', TAG, n))
    hold(rt, 6); fase = 'andando'
  end
  if fase == 'andando' and t % 20 == 0 and t <= 200 then
    used = {}; scan('and' .. t)
  end
  if t == 210 then used = {}; fase = 'socos' end
  if fase == 'socos' and t % 6 == 0 and t <= 300 then
    hold(b1, 3); hold(b3, 3)
    used = {}; scan('soco' .. t)
  end
  if t == 310 then
    local fd = io.open(OUT .. TAG .. '_used.txt', 'w')
    fd:write(table.concat(usedall, ' ') .. '\n'); fd:close()
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
