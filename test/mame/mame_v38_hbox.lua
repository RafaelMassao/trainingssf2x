-- mame_v38_hbox.lua - mapa COMPLETO das tabelas de caixa do personagem.
-- Objetivo: achar, sem chutar, as tabelas de
--   atingivel (vuln 1/2/3)        -> AZUL
--   colide (empurrao)             -> VERDE
--   golpe (attack)                -> VERMELHO (ja feito)
--   agarravel no chao             -> BRANCO
--   agarravel no ar               -> PRETO  (conferir se e outra tabela/variante)
--   alcance do agarrao (grab)     -> AMARELO
-- Para cada situacao (pe, agachado, no ar, soco, tentativa de agarrão) o script
-- imprime: ponteiro do frame de animacao, ponteiro hbox, os bytes de id do
-- frame (+0x06..+0x15) e, para cada word hbox+0x00..+0x1E que pareca desloc de
-- tabela, a assinatura rx,ry dos ids 1..12.  Assim a tabela e identificada pelo
-- CONTEUDO, nao por suposicao.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38map'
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
say(string.format('%s chip %d B hook=%04X chars=%d/%d\n', TAG, #raw, prog:read_u16(0x382794), C1, C2))
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
local function s8(v) return v < 128 and v or v - 256 end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = in0.fields
local up, dn, lf, rt = f['P1 Up'], f['P1 Down'], f['P1 Left'], f['P1 Right']
local bt1, bt3, bt4, bt6 = f['P1 Button 1'], f['P1 Button 3'], f['P1 Button 4'], f['P1 Button 6']
local REL, frame, tfight = {}, 0, nil
local function hold(k, n) k:set_value(1); REL[#REL + 1] = { k = k, at = frame + (n or 4) } end
local function pulse(k, n) hold(k, n or 4) end

local ids_antes = {}
local function dump(nome, forcar)
  for _, base in ipairs({0xff844e, 0xff884e}) do
    local pl = (base == 0xff844e) and 'P1' or 'P2'
    local anim, hbox = q(base + 0x1a), q(base + 0x34)
    if anim >= 0x100000 and anim < 0x400000 and hbox >= 0x100000 and hbox < 0x400000 then
      local ids = {}
      for o = 0x06, 0x15 do ids[#ids + 1] = string.format('%02X', b(anim + o)) end
      local chave = pl .. table.concat(ids, '')
      local novo = forcar or (ids_antes[chave] == nil)
      if novo then
        ids_antes[chave] = true
        say(string.format('%s %s anim=%06X hbox=%06X pos=(%d,%d) flip=%d st=%02X ids[06..15]=%s',
            nome, pl, anim, hbox, w(base + 0x06), w(base + 0x0a), b(base + 0x12),
            w(base + 0x02), table.concat(ids, ' ')))
        for off = 0x00, 0x1e, 2 do
          local d = w(hbox + off)
          if d ~= 0 and d < 0x8000 then
            local t = hbox + d
            if t >= 0x100000 and t < 0x400000 then
              local sig, valida = {}, 0
              for id = 1, 12 do
                local r = t + (id - 1) * 4
                local rx, ry = b(r + 2), b(r + 3)
                if rx > 0 and rx < 0x80 and ry > 0 and ry < 0x80 then
                  valida = valida + 1
                  sig[#sig + 1] = string.format('%d:(%d,%d,%d,%d)', id, s8(b(r)), s8(b(r + 1)), rx, ry)
                end
              end
              if valida >= 2 then
                say(string.format('     hbox+%02X -> %06X  %s', off, t, table.concat(sig, ' ')))
              end
            end
          end
        end
        -- id em uso em cada tabela: byte do frame (anim+0x08..) x shift
        for off = 0x00, 0x1e, 2 do
          local d = w(hbox + off)
          if d ~= 0 and d < 0x8000 then
            local t = hbox + d
            for ib = 0x08, 0x15 do
              local id = b(anim + ib)
              if id >= 1 and id <= 12 then
                local r = t + (id - 1) * 4
                local rx, ry = b(r + 2), b(r + 3)
                if rx > 0 and rx < 0x80 and ry > 0 and ry < 0x80 then
                  -- nada: a assinatura acima ja mostra o conteudo
                end
              end
            end
          end
        end
      end
    end
  end
end

local fase, f0, colado = nil, 0, false
local function vai(nm, dur) fase, f0 = nm, frame; say('## FASE ' .. nm .. ' (dur ' .. (dur or 60) .. ')\n') end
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
  if frame == 1250 then
    prog:write_u8(0xff87df, C1); prog:write_u8(0xff8bdf, C2)
    say(string.format('%s chars %d/%d\n', TAG, C1, C2))
  end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 0)
    prog:write_u8(0xff801c, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t < 40 then return end
  if not fase then
    dump('pe'); vai('agacha')
    hold(dn, 30); return
  end
  if fase == 'agacha' then
    hold(dn, 20); dump('agachado', t % 6 == 0)
    if frame - f0 > 30 then vai('ar'); hold(up, 10); return end
  end
  if fase == 'ar' then
    if frame - f0 == 12 then dump('no-ar-12', true) end
    if frame - f0 == 20 then dump('no-ar-20', true) end
    if frame - f0 == 28 then dump('no-ar-28', true) end
    if frame - f0 == 44 then vai('colado'); return end
  end
  if fase == 'colado' then
    local d = w(0xff8854) - w(0xff8454)
    if math.abs(d) > 34 then hold(rt, 6) else colado = true; vai('soco') end
    if frame - f0 > 200 then vai('soco') end
    return
  end
  if fase == 'soco' then
    pulse(bt1, 4); dump('soco', true); vai('agarra_puxado'); return
  end
  if fase == 'agarra_puxado' then
    -- Boxer: segurar para tras + soco forte (tentativa de agarrão)
    hold(lf, 30); hold(bt3, 6); dump('agarra-puxado', true)
    if frame - f0 > 70 then vai('agarra_frente'); return end
  end
  if fase == 'agarra_frente' then
    hold(rt, 30); hold(bt3, 6); dump('agarra-frente', true)
    if frame - f0 > 70 then vai('agarra_frente6'); return end
  end
  if fase == 'agarra_frente6' then
    hold(rt, 30); hold(bt6, 6); dump('agarra-frente-B6', true)
    if frame - f0 > 70 then vai('agarra_puxoB6'); return end
  end
  if fase == 'agarra_puxoB6' then
    hold(lf, 30); hold(bt6, 6); dump('agarra-puxado-B6', true)
    if frame - f0 > 70 then
      for k = 1, 40 do
        dump('varredura-livre', false)
      end
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio')
