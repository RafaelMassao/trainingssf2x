#!/usr/bin/env python3
# Insere a versao V35 nos metadados do builder (version, novidades, readme, mapa de CRCs).
P = '/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py'
s = open(P).read()

# --- 1) version -------------------------------------------------------------
old = "    'version': 'V34_MENU_SEM_RODAPE_MOLDURA_1PX',"
assert s.count(old) == 1, 'ancora version'
s = s.replace(old, "    'version': 'V35_SEMPRE_SO_FORA_DA_REACAO_DE_GOLPE',")

# --- 2) novidade ------------------------------------------------------------
T = ("V35 (pedido 28/11: 'percebi um bug na opcao sempre, a ideia e stunar assim que tocar "
     "qualquer golpe, porem se estiver na janela de um combo o contador de stun nao contabiliza "
     "igual no normal, o problema que ele esta stunando tambem no meio de um combo ai ficou "
     "esquisito demais'; 'essa mudanca e exclusiva do Sempre, opcao Normal e Nunca estao perfeitos'; "
     "'seguir uma regra primeiro toque stun e depois seguir padrao normal, drop de combo stun').  "
     "CAUSA MEDIDA (sondas 105..109, reversal_impl/V35_PLANO.md): o corpo de .stun_always_hit "
     "forcecava move.b #1,$123(a6) em TODO golpe, inclusive quando a vitima ainda estava na reacao "
     "do golpe anterior; caindo em 0x007F076 com $123=1 o jogo segue pela cauda 'ja dizzy' "
     "(0x007F214: addq.b #1,$256; move.b #1,$123; clr.w $5e; clr.w $5c), que zera medidor e janela "
     "no meio da sequencia -- exatamente as duas queixas.  CORRECAO: o gate agora so forcece quando "
     "a vitima NAO esta apanhando (+0x03 != 0x0E e != 0x14, os dois unicos valores de 'apanhando' "
     "medidos em cinco sondas; 0 = em pe/andando, 2 = agachado, 0x0A = a propria vitima atacando); "
     "nos demais casos replica o caminho NORMAL (repete 0x007F06E/0x007F072 e salta para "
     "0x007F074 ou 0x007F076) sem escrever nada.  A alternativa 'adiar o dizzy para o fim da "
     "sequencia' foi medida e descartada: escrever +0x123=1 com o boneco em pe nao faz nada, a flag "
     "fica pendurada (P108 fase P2: st=0, s04 parado, diz=0) -- o flag so vale armado DURANTE a "
     "reacao, como o jogo faz.  Implementacao tamanho-neutra: corpo virou jmp gh_v35_always_v35:l + "
     "6 nop (18 = 18 bytes, nenhum endereco de hook se moveu) e a logica nova (52 B) e apendice puro "
     "no fim do payload (0x00384914).  Diff da ROM10 V34 -> V35: DUAS regioes "
     "(0x380BF2..0x380C03 e 0x384914..0x384947); HUD, barras, menu, ghost, reversoes, NORMAL e NUNCA "
     "seguem byte a byte iguais.  PROVA A/B (P109, roteiro identico nas duas ROMs): vitima em "
     "reacao -> V34 fazia f123=1 com diz 1->2 e met/win zerados a fase inteira; V35 da f123=0, diz "
     "parado e win=39/met=4 decaindo igual ao NORMAL.  Vitima em pe -> stun no toque nas duas "
     "(t=65 f123=1 diz=1 identico); boneco socando (st=0x0A) -> V35 continua stunando (t=437).  "
     "SEM REGRESSAO: soak p82 bad=0 (medidor ate 18, janela ate 103, os mesmos numeros da V34), "
     "fotos do menu TREINO/DUMMY/BOXER e do menu fechado com MD5 IDENTICO ao da V34, varredura da "
     "tabela de objetos byte a byte identica, V8_RENDERED_PIXEL_PROOF_PASS e build deterministico.  "
     "Payload 18760 B, hook 0x782A0 -> 0x382794 inalterado: ROM3 CONTINUA CBD630E9 e ROM4 CONTINUA "
     "F7CD4133 (original) -- na placa regrava-se SOMENTE a EPROM 10, CRC32 5AB5C503.")
assert '"' not in T, 'T nao pode ter aspas duplas'
anchor = "    'novidades': [\n"
assert s.count(anchor) == 1, 'ancora novidades'
s = s.replace(anchor, anchor + '      "' + T + '",\n', 1)

# --- 3) readme: topo -------------------------------------------------------
R = ('readme = """V35 - OPCAO "SEMPRE" DO STUN: primeiro toque stuna, mas durante a reacao de\n'
     '   golpe o jogo segue o padrao NORMAL (pedido 28/11; detalhes em reversal_impl/V35_NOTAS.md).\n'
     '   Causa medida com watchpoint e cinco sondas (reversal_impl/qa/v35/p105..p109): o ramo\n'
     '   DIZZY_MODE==2 escrevia +0x123=1 em TODO golpe, entao um golpe chegando enquanto o boneco\n'
     '   ainda apanhava caia na cauda "ja dizzy" do jogo (0x007F214), que faz clr.w $5e + clr.w $5c\n'
     '   -> medidor e janela zeravam no meio da sequencia e o dizzy repisava ("esquisito demais").\n'
     '   Agora o gate so forcece quando +0x03 da vitima NAO e 0x0E/0x14 (os dois unicos valores de\n'
     '   "apanhando" medidos; 0 = em pe/andando, 2 = agachado, 0x0A = vitima atacando); fora isso\n'
     '   ele replica o caminho NORMAL (0x007F06E/0x007F072 -> 0x007F074/0x007F076) sem escrever\n'
     '   nada.  Adiar o dizzy para o fim do combo foi medido e descartado: +0x123=1 escrito com o\n'
     '   boneco em pe fica pendurado sem efeito nenhum (P108 fase P2).  A/B da sonda 109 com as duas\n'
     '   ROMs e o mesmo roteiro: vitima em reacao -> V34 f123=1, diz 1->2, met/win 0 a fase inteira;\n'
     '   V35 f123=0, diz parado, win=39 met=4 decaindo igual ao NORMAL.  Vitima em pe -> stun no\n'
     '   toque nas duas (t=65 identico); boneco socando (st=0x0A) -> V35 stunou no toque (t=437).\n'
     '   Mudanca tamanho-neutra (jmp abs.l + 6 nop = 18 bytes) e logica nova de 52 B no fim do\n'
     '   apendice: o diff da ROM10 tem SO DUAS regioes, entao HUD, barras, menu, ghost, reversoes,\n'
     '   NORMAL e NUNCA continuam byte a byte como na V34 aprovada.  Validacao: soak p82 bad=0,\n'
     '   fotos do menu com MD5 identico ao da V34, varredura da tabela de objetos identica, prova\n'
     '   estatica V8_RENDERED_PIXEL_PROOF_PASS, build deterministico.  Payload 18760 B, hook\n'
     '   0x782A0 -> 0x382794 intacto: ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas.\n'
     '   Na placa regrava-se SOMENTE a EPROM 10 -- CRC32 desta versao: @CRC10@.\n'
     '\n'
     'V34 (historico) - MENU DO TREINO (START): sem rodape, fundo do tamanho da aba, texto\n')
old_head = 'readme = """V34 - MENU DO TREINO (START): sem rodape, fundo do tamanho da aba, texto\n'
assert s.count(old_head) == 1, 'ancora readme topo'
s = s.replace(old_head, R, 1)

# --- 4) mapa de CRCs -------------------------------------------------------
old_crc = "  Se der 84C95661 voce esta com a V34 (menu sem rodape + moldura de 1 px tile a\n"
assert s.count(old_crc) == 1, 'ancora mapa de crc'
s = s.replace(old_crc,
              "  Se der 5AB5C503 voce esta com a V35 (SEMPRE sem forcear dizzy na reacao de golpe);\n"
              "  84C95661 = V34 (menu sem rodape + moldura de 1 px tile a\n", 1)

open(P, 'w').write(s)
print('builder atualizado:', len(s.splitlines()), 'linhas')
