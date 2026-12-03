-- V21 PROBE 48 - ONDE O PROPRIO JOGO USA BRANCO, E ACHAR O IMEDIATO DO TILE.
-- Varre a lista de objetos NATIVA (0x700000..OBJ_FIRST) em LUTA, e para cada
-- registro mede o pixel MAIS BRILHOTE na posicao dele na tela.  Registros que
-- resolvem para (>=200,>=200,>=200) sao a fonte de "branco de verdade" do jogo;
-- o attr deles e o que o painel do hack tem de usar.  Também procura o
-- imediato do tile da barra numa janela larga.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p48')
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
-- onde esta o imediato do tile? janela larga
local hit = {}
for p = 0x384000, 0x386000, 2 do
  if prog:read_u16(p) == 0x327C and prog:read_u16(p + 2) == 0xF270 then
    table.insert(hit, p)
  end
end
say(string.format('P48 imediato 327C F270 em: %s\n',
    table.concat((function() local t = {}; for _, v in ipairs(hit) do
      table.insert(t, string.format('%06X', v)) end; return t end)(), ' ')))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, shot = 0, nil, false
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
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f04, 0)
    prog:write_u16(0xff88ac, 22)
    prog:write_u16(0xff88aa, 90)
    say(string.format('P48 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u16(0xff88ac, 22)
  prog:write_u16(0xff88aa, 90)
  if t == 90 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-luta.png')
    shot = true
    say('P48 snapshot tiro\n')
  end
  if t == 95 and shot then
    local scr = manager.machine.screens[':screen']
    local w, h = scr.width, scr.height
    local sx = w / 320.0
    local sy = h / 224.0
    local img = manager.machine.images or nil
    -- usar snapshot salva? mede pela tabela de paleta direto: attr -> cor
    -- aproximada via amostra da imagem salva (reler PNG aqui e caro), entao o
    -- lote imprime so a tabela de objetos e a analise de cor roda no PNG.
    local n = 0
    for a = 0x700000, 0x701360, 8 do
      local w0 = prog:read_u16(a)
      local w1 = prog:read_u16(a + 2)
      local w2 = prog:read_u16(a + 4)
      local w3 = prog:read_u16(a + 6)
      if w0 == 0xFFFF or (w0 == 0 and w1 == 0 and w2 == 0 and w3 == 0) then
        -- fim
      elseif w2 >= 0x8000 and w2 <= 0x8FFF and w0 >= 0xE000 and w0 <= 0xE1FF then
        local x = w0 - 0xE000
        local y = w1 % 512
        if y >= 0x00 and y <= 0x40 then
          n = n + 1
          if n <= 190 then
            say(string.format('OBJ %06X sx=%3d sy=%3d g=%04X at=%04X\n', a, x - 64, y - 16, w2, w3))
          end
        end
      end
    end
    say(string.format('P48 %d registros nativos de texto no topo\n', n))
    say('P48 FIM\n')
    manager.machine:exit()
  end
  if frame > 6000 then say('P48 TIMEOUT\n'); manager.machine:exit() end
end)
say('P48 inicio\n')
