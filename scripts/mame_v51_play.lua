-- mame_v51_play.lua -- MODO DE RODAR O JOGO AQUI NO SANDBOX (inspirado no
-- v18i_loader.lua do kit do Massao, que so instala a ROM10 em 0x380000 e nao
-- aperta botao nenhum).  Este faz tres coisas:
--   1) instala o chip da ROM10 (mesmo truque do loader dele: poke em program
--      e no cache de opcodes, sem mexer em ROM3/ROM4);
--   2) leva o jogo ate a LUTA sozinho (fichas + start, igual a sonda), liga
--      HUD/HITBOX e reafirma as flags (o jogo limpa a RAM na abertura do round);
--   3) le um "controle remoto" de /tmp/ssf2x.key para que eu consiga apertar
--      botao durante a captura (um comando por linha; a cada quadro consumimos
--      a fila).  Isso permite validar cenario real: golpe saindo, hitbox
--      vermelha, knockdown, reversao, fim de round.
-- Env: V51_CHIP (chip a instalar), V51_HUD/V51_HIT (1/0), V51_AUTO (1 = boot
-- automatico ate a luta; 0 = deixa o usuario jogar), V51_CHAR (padrao 10).
local CHIP = os.getenv('V51_CHIP') or '/tmp/chip_v49a.bin'
local HUD  = tonumber(os.getenv('V51_HUD') or '1')
local HIT  = tonumber(os.getenv('V51_HIT') or '1')
local AUTO = tonumber(os.getenv('V51_AUTO') or '1')
local CH   = tonumber(os.getenv('V51_CHAR') or '10')
local KEY  = '/tmp/ssf2x.key'
local STAT = '/tmp/ssf2x.state'

local cpu = assert(manager.machine.devices[':maincpu'])
local prog, opcodes = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
assert(fh, 'sem chip: ' .. CHIP)
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V51_PLAY chip=' .. CHIP .. ' ' .. #raw .. 'B  hook782a0=' ..
      string.format('%04x', prog:read_direct_u16(0x782a0)))

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
-- nomes reais dos campos (mediidos em 05/12): IN0 = P1/P2 direcionais + Button
-- 1..3; IN1 = P1 Button 4..6 e P2 Button 4/5; IN2 = P2 Button 6, starts, fichas.
local F = {}
local function fld(port, nome)
  local f = port and port.fields[nome]
  if f then F[nome] = f end
  return f
end
for _, n in ipairs({ 'P1 Up','P1 Down','P1 Left','P1 Right','P1 Button 1',
                    'P1 Button 2','P1 Button 3' }) do fld(in0, n) end
for _, n in ipairs({ 'P1 Button 4','P1 Button 5','P1 Button 6' }) do fld(in1, n) end
for _, n in ipairs({ 'P2 Up','P2 Down','P2 Left','P2 Right','P2 Button 1',
                    'P2 Button 2','P2 Button 3' }) do fld(in0, n) end
for _, n in ipairs({ 'P2 Button 4','P2 Button 5' }) do fld(in1, n) end
for _, n in ipairs({ 'P2 Button 6','Coin 1','1 Player Start','2 Players Start',
                    'Service Mode' }) do fld(in2, n) end

-- apelidos de comando -> lista de campos
local MAP = {
  fraca = {'P1 Button 1'}, media = {'P1 Button 2'}, forte = {'P1 Button 3'},
  jk    = {'P1 Button 4'}, mk = {'P1 Button 5'}, hk = {'P1 Button 6'},
  cfraca = {'P1 Button 4'}, cmedia = {'P1 Button 5'}, cforte = {'P1 Button 6'},
  frente = {'P1 Right'}, tras = {'P1 Left'}, cima = {'P1 Up'}, baixo = {'P1 Down'},
  p2fraca = {'P2 Button 1'}, p2media = {'P2 Button 2'}, p2forte = {'P2 Button 3'},
  p2jk = {'P2 Button 4'}, p2mk = {'P2 Button 5'}, p2hk = {'P2 Button 6'},
  p2frente = {'P2 Left'}, p2tras = {'P2 Right'}, p2cima = {'P2 Up'}, p2baixo = {'P2 Down'},
  coin = {'Coin 1'}, start = {'1 Player Start'}, start2 = {'2 Players Start'},
}
local HELD = {}          -- campo -> quadros restantes pressionado
local function press(nome, q)
  local f = F[nome]
  if f then HELD[f] = q or 6 end
end

local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local frame, tfight = 0, nil
local function flag(p) local f = io.open(p, 'w'); if f then f:write('ok'); f:close() end end
local function write_state()
  local f = io.open(STAT, 'w'); if not f then return end
  f:write(string.format('frame=%d tfight=%s estado=%04x yP1=%d meter2=%d link2=%d hud=%d hit=%d\n',
    frame, tostring(tfight), prog:read_u16(0xff8008), prog:read_u16(0xff8458),
    prog:read_u8(0xff88ad), prog:read_u8(0xff88ab), HUD, HIT))
  f:close()
end

emu.register_frame_done(function()
  frame = frame + 1

  -- consome o controle remoto (um comando por linha; #n = ficar n quadros)
  if frame % 2 == 0 then
    local k = io.open(KEY, 'r')
    if k then
      local todo = k:read('*a'); k:close()
      os.remove(KEY)
      for linha in (todo or ''):gmatch('([^\n]+)') do
        local cmd, n = linha:match('^(%a+)%s*(%d*)$')
        if cmd and MAP[cmd] then
          for _, nome in ipairs(MAP[cmd]) do press(nome, tonumber(n) or 6) end
        elseif cmd == 'soltar' then
          for f0 in pairs(HELD) do f0:clear_value() end
          HELD = {}
        elseif cmd == 'hud' then HUD = tonumber(n) or 1
        elseif cmd == 'hit' then HIT = tonumber(n) or 1
        elseif cmd == 'print' then flag('/tmp/ssf2x.snap.flag')
        end
      end
    end
  end
  for f0, q in pairs(HELD) do
    if q <= 0 then f0:clear_value(); HELD[f0] = nil
    else f0:set_value(f0:value() == 0 and 1 or 1); HELD[f0] = q - 1 end
  end

  -- boot automatico ate a luta (meses timings da sonda validada)
  if AUTO == 1 then
    if frame == 1100 then press('Coin 1', 4) end
    if frame == 1120 then press('Coin 1', 4) end
    if frame == 1160 then press('1 Player Start', 8) end
    if frame == 1240 then press('2 Players Start', 8) end
    if frame == 1250 then
      prog:write_u8(0xff87df, CH); prog:write_u8(0xff8bdf, CH)
    end
  end

  if (not tfight) and prog:read_u16(0xff8008) == 0x0a then
    tfight = frame
    print('V51_PLAY LUTA ' .. tfight)
    flag('/tmp/ssf2x_fight.flag')
  end
  if tfight and (frame - tfight) % 15 == 0 then
    prog:write_u8(HUD_ON, HUD); prog:write_u8(HIT_ON, HIT)
  end
  if tfight and (frame - tfight) == 30 then flag('/tmp/ssf2x_ready.flag') end
  if frame % 30 == 0 then write_state() end
end)
