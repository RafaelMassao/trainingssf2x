#!/usr/bin/env python3
# Rodada V18j - parte 2: version, novidade, numeros reais de aceite no readme e a
# secao nova explicando a cadencia (pedido verbatim do usuario).
# Sem backslash no arquivo inteiro: as quebras de linha vem de NL = chr(10).
NL = chr(10)
P = '/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py'
s = open(P, encoding='utf-8').read()


def J(*lines):
    return NL.join(lines)


NOVID = (
    "'V18j (cadencia da ficha - pedido do usuario): o anti-rebote estava INVERTIDO contra o "
    "habito de quem usa o modo treino do FightCade. Com GH_DBNC=12 frames (200 ms), o "
    "PLIM-PLIM rapido do dedo (6..11 frames entre as bordas, com a ficha solta uns 4 frames no "
    "meio) caia DENTRO da janela e a segunda borda era descartada - sobrava um toque simples, que "
    "TOCA em vez de gravar, e so um toque meio espacado de mais gravava. GH_DBNC agora e 3 frames "
    "(50 ms): so o trinico do mesmo clique e ignorado. Regra vigente: PLIM-PLIM = GRAVAR, toque "
    "espacado (ate ~1,25 s) = GRAVAR, 1 toque = TOCAR/PARAR, gravacao com menos de 45 frames + "
    "ficha = DESFAZ e toca a anterior. Rebuild: so a ROM10 muda de CRC (ROM3 e ROM4 seguem as "
    "mesmas de V18i). Aceitacao no MAME 0.264 (reversal_impl/qa/v18i/aceitacao_total.log, 7 "
    "cenarios curtos com NVRAM limpa + 2 sessoes longas sem reset): V18I ACEITACAO VEREDITO=true e "
    "V18J CADENCIA VEREDITO=true - no S5 a re-borda com 2 frames de ficha solta NAO abriu gravacao "
    "(abriu=0, tocou 1x), o par RAPIDO de 8 frames abriu (len=191, na outra metade do buffer) e o "
    "par ESPACADO de 45 frames abriu tambem (len=154); no S4 o abort de 37 frames desfez e tocou o "
    "record anterior (len=171, base=0); LOOP=NAO fez 8 gravacoes com 5 comprimentos distintos "
    "(191/211/171/37/154), 14 tocadas, 10 terminos sozinhos, 0 toques perdidos, err=0; LOOP=SIM fez "
    "2 gravacoes, 4 tocadas, 4 paradas por ficha e 6 wraps; S8 (uma execucao, 25 fichas) gravou 5 "
    "replays alternando as metades (221/231/181/201/221 com base 0/4664/0/4664/0) com 14 tocadas, "
    "12 terminos e 0 perdidos; S9 em loop gravou 4 (221/219/219/269, base 0/4664/0/4664), 4 "
    "tocadas, 7 voltas no buffer, 0 perdidos. Sem regressao no MESMO chip: ghost rec PASS fiel "
    "1,00/1,00 (idle_ruim=0, push_P1 rec=0), loop PASS 1,00/1,00, cross PASS 1,00/0,99, cycle2 21 "
    "checks / 0 falhas AGORA com pares de 8 frames (o roteiro humano de gravar/tocar/menu/regravar "
    "quatro vezes), menu 10/10, FORCA do AGARRAO so medio/forte, blk2 TOQUES=4 AGARRAES=2, def "
    "A/B/C/D sem_contato=0, kick len=200 dbnc=0, nobox PASS. Prova estatica no binario: o payload "
    "extraido do chip traz move.b #3,$FF7944 (13fc000300ff7944) em 0x383c6a e nao traz mais o #12. "
    "Kit Windows reempacotado com essa ROM10 e com a sonda de boot usando o par rapido de 8 frames.'"
)

SUBS = [
    ("'version': 'V18I_FICHA_ANTI_REBOTE_E_DESVIADA',",
     "'version': 'V18J_FICHA_PLIM_PLIM',"),
    ("    'novidades': ['V18i (ghost, fluxo de ficha):",
     "    'novidades': [" + NL + "        " + NOVID + "," + NL + "        'V18i (ghost, fluxo de ficha):"),
    # ---- readme: numeros reais do aceite (V18j)
    (J("    LOOP=NAO  gravacoes=6  lens_distintos=4 (169, 189, 169, 149, 39, 149)",
       "              tocadas=15   terminaram_sozinhas=13   toques_perdidos=0   err=0",
       "    REBOTE=True    flancos a 8 frames nao abriram gravacao e o ghost TOCOU 1x",
       "    DESFAZER=True  gravacao de 39 frames desfeita: len=150 base=0 do record",
       "                   anterior voltou e TOCOU"),
     J("    LOOP=NAO  gravacoes=8  lens_distintos=5 (191, 211, 191, 171, 37, 171, 191, 154)",
       "              tocadas=14   terminaram_sozinhas=10   toques_perdidos=0   err=0",
       "    REBOTE=True    trinico (2 frames de ficha SOLTA entre as bordas) nao abriu",
       "                   gravacao e o ghost tocou 1x",
       "    CADENCIA=True  par RAPIDO de 8 frames abriu gravacao (len=191, outra metade)",
       "                   e o par ESPACADO de 45 frames abriu tambem (len=154)",
       "    DESFAZER=True  gravacao de 37 frames desfeita: len=171 base=0 do record",
       "                   anterior voltou e TOCOU")),
    (J("    SESSAO LONGA SEM LOOP (S8, UMA execucao sem reset, 25 fichas): 5 gravacoes",
       "      diferentes alternando as metades - len=200 base=0, len=209 base=4664,",
       "      len=160 base=0, len=179 base=4664, len=200 base=0 - 15 tocadas, 15",
       "      terminos sozinhos, 0 toques perdidos, err=0."),
     J("    SESSAO LONGA SEM LOOP (S8, UMA execucao sem reset, 25 fichas): 5 gravacoes",
       "      diferentes alternando as metades - len=221 base=0, len=231 base=4664,",
       "      len=181 base=0, len=201 base=4664, len=221 base=0 - 14 tocadas, 12",
       "      terminos sozinhos, 0 toques perdidos, err=0.")),
    (J("    SESSAO LONGA EM LOOP (S9, UMA execucao sem reset, 16 fichas): 4 gravacoes",
       "      (len=200/219/220/269 com base 0/4664/0/4664), 4 tocadas, 7 voltas no",
       "      buffer, 4 paradas por ficha, 0 toques perdidos, err=0."),
     J("    SESSAO LONGA EM LOOP (S9, UMA execucao sem reset, 16 fichas): 4 gravacoes",
       "      (len=221/219/219/269 com base 0/4664/0/4664), 4 tocadas, 7 voltas no",
       "      buffer, 4 paradas por ficha, 0 toques perdidos, err=0.")),
    (J("    V18I ACEITACAO VEREDITO: true (somando os 7 cenarios curtos e as 2 sessoes",
       "      longas; o agregador exige as duas sessoes longas para dar true)"),
     J("    V18I ACEITACAO VEREDITO: true (somando os 7 cenarios curtos e as 2 sessoes",
       "      longas; o agregador exige as duas sessoes longas para dar true)",
       "    V18J CADENCIA VEREDITO: true (exige tudo junto: par RAPIDO grava, par",
       "      ESPACADO grava, trinico descartado e gravacao curta desfeita)")),
    ("  ghost cross PASS 1,00/0,99, cycle2 21 checks / 0 falhas, menu 10/10, FORCA do",
     J("  ghost cross PASS 1,00/0,99, cycle2 21 checks / 0 falhas com pares PLIM-PLIM de 8",
       "  frames (roteiro humano de gravar/tocar/menu/regravar quatro vezes), menu 10/10, FORCA do")),
    ("  contato, kick gravando len=200. Print: EVIDENCIA_GHOST_V18I_FICHA.png.",
     "  contato, kick gravando len=200 dbnc=0. Print: EVIDENCIA_GHOST_V18J_FICHA.png."),
]

SEC = J(
    "V18j - A CADENCIA DA FICHA (seu pedido, verbatim)",
    '  "os tempos do coin estao confusos: se eu apertar rapido dois toque o lua script do',
    '   FightCade grava o ghost, se eu apertar lento ele so toca; o seu parece que esta ao',
    '   contrario, ele esta pedindo pra eu APERTAR LENTO (meio espacado demais). NAO E ASSIM,',
    '   SAO TOQUES RAPIDOS, TIPO (PLIM-PLIM)".',
    "  O QUE ESTAVA ERRADO: o anti-rebote de 12 frames (V18i) e MAIOR que o intervalo de um",
    "  duplo toque de verdade.  Medido na bancada: um PLIM-PLIM manda as duas bordas de descida",
    "  com 6..11 frames de distancia, deixando uns 4 frames de ficha solta no meio.  Com janela",
    "  de 12 frames a segunda borda era CONTADA COMO REBOTE do primeiro clique e jogada fora -",
    "  sobrava um toque simples, que em TOCANDO PARA e em PARADO TOCA.  Ou seja: o gesto rapido",
    "  so tocava, e gravar exigia um toque lento, meio espacado - o contrario do habito do modo",
    "  treino do FightCade.",
    "  CORRECAO (tools/ghost_v18.inc): GH_DBNC 12 -> 3 frames (~50 ms).  Fica assim:",
    "    * PLIM-PLIM (par de 8..11 frames) = GRAVA;",
    "    * par mais espacado, ate a janela de 75 frames (~1,25 s) = GRAVA tambem;",
    "    * 1 toque sozinho = TOCA (e PARA, se estiver tocando);",
    "    * trinico do MESMO clique (menos de 3 frames de ficha solta) = DESCARTADO;",
    "    * gravou menos de 45 frames (~0,75 s) e tocou ficha = DESFAZ e volta o record anterior.",
    "  O contador anda apenas com a ficha SOLTA, entao segurar a ficha nao acumula debounce: 3",
    "  cliques nervosos continuam sem virar 3 gravacoes.",
    "  PROVA (S5, uma execucao, NVRAM limpa, cada toque conferido na porta 0x804020): os tres",
    "  casos na mesma trilha - re-borda com 2 frames de ficha solta abriu 0 gravacoes e o replay",
    "  tocou 1x; par de 8 frames abriu gravacao de len=191 na outra metade; par de 45 frames",
    "  abriu gravacao de len=154.  S4 prova o desfazer na cadencia nova (movimento de B em +718,",
    "  abort em +745 = ~37 frames < 45 -> len=171/base=0 do record anterior voltou e tocou).  O",
    "  roteiro HUMANO (cycle2) faz os quatro ciclos de gravar/tocar/menu/regravar com par de 8",
    "  frames e fecha 21 checks / 0 falhas.",
    "  Binario: move.b #3,$FF7944 (13fc000300ff7944) em 0x383c6a; o padrao de #12 nao existe mais",
    "  no chip.  S6/S7/S8/S9, ghost rec/loop/cross, menu, forca, def, blk2, kick e nobox rodados",
    "  no mesmo chip sem regressao.",
    "",
)

anchor = "PORQUE A ROM4 ENTROU NO JOGO"
assert anchor in s, 'ancora da secao'
s = s.replace(anchor, SEC + anchor, 1)

for old, new in SUBS:
    assert old in s, old[:70]
    s = s.replace(old, new, 1)

open(P, 'w', encoding='utf-8').write(s)
compile(s, P, 'exec')
print('parte 2 do texto V18j aplicada e com sintaxe OK')
