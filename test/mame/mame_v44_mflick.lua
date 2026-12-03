-- V44: flicker do MENU DE TREINO (o do Start), no mesmo espirito do mame_v40_flick.lua.
--
-- Diferenca para o cinto do painel: aqui o menu e ABERTO DE VERDADE (segura Start 60
-- quadros e solta -- a regra do wrapper e ">30 ticks preso e solta = abre") e a rajada de
-- fotos sai com o menu fechando aberto.  Em cada foto registramos tambem o conteudo dos
-- DOIS bancos no endereco do overlay, para ver a alternancia que causa o flash.
--
-- Envs: V37_CHIP (obrigatorio), V38_TAG, V38_CAM, V38_HUD (1 = HUD do Boxer ligado, padrao 1),
--       V38_TAB (aba do menu: 0 treino, 1 dummy, 2 misc; padrao 0), V38_NSHOT (padrao 140).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'mf'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q2.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local HUDW = tonumber(os.getenv('V38_HUD') or '1')
local TABW = tonumber(os.getenv('V38_TAB') or '0')
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '140')
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' hud=' .. HUDW .. ' aba=' .. TABW .. '\n')

local ports = manager.machine.ioport.ports
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local STATE = 0xff8008
-- duas janelas do mesmo array fisico da CPS-2 (cps2.cpp: bank ^ Xor).  O menu e desenhado
-- no overlay comecando em OBJ_FIRST; lemos la, e no meio da caixa (record ~700).
local ENDER = {0x701368, 0x709368, 0x7015C8, 0x70B5C8}
local function hex(a) return string.format('%08x', prog:read_u32(a)) end

local frame, n, shot, aberto, tinit = 0, 0, 0, false, nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(HUD_ON, HUDW); prog:write_u8(HIT_ON, 0)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1

  -- abre o menu: presa Start 60 quadros e solta (abre no release)
  if n == 90 then F2['1 Player Start']:set_value(1); tinit = frame end
  if n == 150 then F2['1 Player Start']:clear_value() end
  if not aberto and prog:read_u8(MENU_OPEN) == 1 then
    aberto = true
    say(TAG .. ' MENU-ABRIU n=' .. n .. ' (presa foi em ' .. tostring(tinit) .. ')\n')
    -- vai para a aba pedida (seta direita troca de aba pelo barra de abas)
    for i = 1, TABW do end
  end
  if aberto and shot == 0 then
    say(TAG .. ' bancos ao abrir: A(621)=' .. hex(ENDER[1]) .. ' B(621)=' .. hex(ENDER[2]) ..
        ' A(700)=' .. hex(ENDER[3]) .. ' B(700)=' .. hex(ENDER[4]) .. '\n')
  end
  -- rajada de fotos com o menu aberto e estavel
  if aberto and n >= 190 and shot < NSHOT then
    scr:snapshot(string.format('%s/m%03d.png', CAM, shot))
    if shot % 20 == 0 then
      say(TAG .. ' m' .. string.format('%03d', shot) .. ' n=' .. n ..
          ' MENU=' .. prog:read_u8(MENU_OPEN) .. ' HUD=' .. prog:read_u8(HUD_ON) ..
          ' A621=' .. hex(ENDER[1]) .. ' B621=' .. hex(ENDER[2]) ..
          ' A700=' .. hex(ENDER[3]) .. ' B700=' .. hex(ENDER[4]) ..
          ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    end
    shot = shot + 1
  end
  if shot >= NSHOT then
    say(TAG .. ' FIM shots=' .. shot .. ' n=' .. n .. ' MENU=' .. prog:read_u8(MENU_OPEN) ..
        ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
