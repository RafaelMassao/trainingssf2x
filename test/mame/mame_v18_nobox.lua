-- V18f: prova do aviso do ghost SEM Boxer em campo (item 5 do usuario).
-- Nenhum poke de identificador: os personagens ficam os padrao do select (Ryu /
-- Ken), entao draw_boxer_hud_fast_v7 cai no caminho "sem Boxer".  Antes esse
-- caminho era um bra.w clear_training_overlay puro e o GRAVANDO/TOCANDO nunca
-- era desenhado.  O patch 16 do builder troca por bsr clear + bsr prepare_font +
-- lea %a3 + jsr banner + rts.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1MP = in0.fields['P1 Right'], in0.fields['P1 Button 2']
local P1HK = in1.fields['P1 Button 6']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local GH = { STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004, BANNER = 0xff3005,
             LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c }
local HP1, HP2 = 0xff8478, 0xff8878
local OUT = ROOT .. 'reversal_impl/qa/v18f/nobox/'
local frame, t0, rel, phase, banmax = 0, nil, 0, 'boot', 0
local releases = {}
local function pulse(k, n)
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 6) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end
local shot = {}
local function snap(d, name, tag, exp)
  shot[#shot + 1] = { d = d, name = name, tag = tag, exp = exp }
end
local done = 0
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    -- V18f: mesmo truque da sonda do ghost (poke de id durante o select), mas
    -- aqui forçando RYU (00) x CHUN-LI (04): nenhum Boxer em campo.
    if frame == 1240 then pulse(s2, 6); putb(0xff87df, 0x00); putb(0xff8bdf, 0x04) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      phase, t0 = 'fight', frame
      io.write(string.format('NOBOX LUTA f=%d id_p1=%02x id_p2=%02x (Boxer = 0a)\n',
        frame, bt(0xff87df), bt(0xff8bdf)))
      io.write(string.format('NOBOX HUD p1_hud=%d p2_hud=%d\n', bt(0xff8003), bt(0xff8007)))
      io.flush()
      snap(20, 'nobox_antes.png', 'ANTES', { state = 0 })
      snap(30, nil, nil, nil)
    end
    if frame > 15000 then io.write('NOBOX RESULTADO FAIL (sem luta)\n'); io.flush(); manager.machine:exit() end
    return
  end
  rel = frame - t0
  p:write_u16(HP1, 144); p:write_u16(HP2, 144)
  if rel == 20 or rel == 42 then pulse(coin, 6) end          -- GRAVANDO
  if rel == 130 then hold(P1R, true) end
  if rel == 150 then pulse(P1MP, 6) end
  if rel == 185 then hold(P1R, false) end
  if rel == 200 then pulse(P1HK, 7) end
  -- V18f: antes o print caia em rel 230, ainda dentro do cut-in do round
  -- (retratos e FIRST ATTACK na tela), entao o aviso saia embrulhado.
  if rel == 470 then
    io.write(string.format('NOBOX REC f=%d rel=%d state=%d len=%d banner=%d err=%d\n',
      frame, rel, bt(GH.STATE), wd(GH.LEN), bt(GH.BANNER), bt(GH.ERR)))
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'nobox_gravando.png') end)
    io.flush()
  end
  if rel == 520 then pulse(coin, 6) end                      -- TOCANDO
  if rel == 600 then
    io.write(string.format('NOBOX PLAY f=%d rel=%d state=%d len=%d pos=%d banner=%d err=%d\n',
      frame, rel, bt(GH.STATE), wd(GH.LEN), wd(GH.POS), bt(GH.BANNER), bt(GH.ERR)))
    pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'nobox_tocando.png') end)
    io.flush()
  end
  if bt(GH.BANNER) > banmax then banmax = bt(GH.BANNER) end
  if rel == 700 then
    local ids_boxer = bt(0xff87df) == 0x0a or bt(0xff8bdf) == 0x0a
    local ok = (not ids_boxer) and banmax >= 1 and bt(GH.ERR) == 0 and wd(GH.LEN) > 100
    io.write(string.format('NOBOX VEREDITO %s ids=%02x/%02x boxer_em_campo=%s banner=%d len=%d err=%d estado=%d\n',
      ok and 'PASS' or 'FAIL', bt(0xff87df), bt(0xff8bdf), tostring(ids_boxer), banmax,
      wd(GH.LEN), bt(GH.ERR), bt(GH.STATE)))
    io.flush()
    manager.machine:exit()
  end
end)
