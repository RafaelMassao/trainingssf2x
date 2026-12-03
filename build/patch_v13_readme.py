import pathlib

P = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()

start = s.index('readme = """')
end = s.index('"""', start + 12) + 3

new_readme = r'''readme = """V13 - reversal em queda, no fim de combo e linha AGARRAO

Chips para regravar (os dois, como na V10/V11):
  * ROM3  -> sfxjd.03c  (hook de 6 bytes em CPU 0x782A0 -> jmp do trampoline)
  * ROM10 -> ssf2xjdi_training.10  (payload V13)
ROM4 e as demais continuam as mesmas que voce ja gravou.  O ROM3 desta versao
mudou em relacao ao da V11 (o endereco do jmp acompanhou o payload), entao
regrave os DOIS chips.

O que mudou sobre a V11
  * Golpe que DERRUBA agora dispara reversal.  A medicao mostrou que a queda nao
    usa o estado de dano simples (0E): ela passa por 14/02 (no ar) -> 14/04
    (rolando) -> 14/06 (no chao) -> 06 (levantando).  O motor passou a tratar
    0E, 08, 14 e 06 como "contato" e arma em todos eles.
  * Queda branda e queda ardua (no Boxer: headbutt x straight forte) usam os
    mesmos estados; a diferenca e duracao/velocidade, entao uma unica regra
    cobre as duas.
  * Fim de combo nao perde mais a janela: enquanto o dummy continua apanhando a
    janela e renovada a cada frame (50 escritas).  Quando ele fica livre abre
    uma segunda graca de 40 escritas, exatamente o instante em que o jogo volta
    a aceitar comando - e ai que o reversal sai.
  * O catalogo ganhou uma candidata AGARRAO por personagem (96 candidatas,
    1152 bytes).  Para ela o motor nao usa o canal de especial: usa o caminho
    novo, o canal B.
  * Canal B (injecao de input do segundo manche): com GOLPE = AGARRAO o motor
    pede "andar ate o adversario" + "apertar o botao da forca escolhida" e o
    gate de leitura do manche entrega isso ao jogo como se fosse um humano.
    Bits do P2 na placa: direcao 0x0100/0x0200, LP 0x1000, MP 0x2000,
    HP 0x4000, tudo ativo-baixo.  A pressao e dividida em duas fases (andada
    primeiro, botao por ultimo) para o jogo ver o botao sendo apertado de novo.
    Medicao, com o engine parado e so o canal B ativo: o dummy andou 43 unidades
    de X e bateu (estado 0A; id 0x0500 no FORTE, 0x0300 no MEDIO).  Uma corrida
    de referencia com o P1 humano fazendo a mesma sequencia deu o mesmo resultado,
    o que confirma que a injecao equivale a um manche de verdade.
  * Especiais continuam na lista junto com os supers; FORCA so oferece as forcas
    que cada golpe aceita.

O que ainda nao esta fechado
  * AGARRAO: o input chega ao jogo, mas o agarrão depende do alcance no instante
    da subida.  Na bancada o P1 fica a ~26..32 unidades de X (limite do
    empurra-empurra) e o jogo devolve soco forte em vez de agarrão; um humano no
    P1 com a mesma sequencia faz exatamente a mesma coisa, ou seja, o canal esta
    correto e falta calibrar distancia/janela da tentativa.  A estrutura ja
    separa andada de botao justamente para isso.
  * Boxer pelo canal de flag continua sem disparo (16 ids testados).  O canal B
    e o caminho previsto para ele (especial de carga por input) na proxima etapa.
  * O canal de comando nativo so e consumido por objeto guiado por controle
    humano: use o dummy como P2 (2 jogadores, segundo manche ligado, ninguem
    apertando nada).  Contra a CPU do jogo o resto funciona, o reversal nao.
  * Supers sem meter e STUN=SEMPRE apenas fazem a janela expirar, sem efeito
    colateral.

Matriz medida nesta versao (MAME 0.264, partida de 2 jogadores, queda com FORTE)
  12 de 16 personagens revertem a queda; sem disparo: Blanka (alcance da
  bancada), Dhalsim (executa, mas o id do golpe nao casa no canal), Sagat e
  Boxer (limitacoes ja documentadas).  Regressoes: dano comum OK, fim de combo OK,
  menu de 6 linhas OK.

Como usar (placa real)
  1. Segure e solte START do P1 para abrir/fechar o menu.
  2. B3 troca de aba (TREINO / DUMMY / BOXER).  Cima/baixo trocam a linha,
     esquerda/direita mudam o valor da linha.
  3. Na aba DUMMY: REV = FIXO (ou ALEAT), GOLPE = especial da lista ou AGARRAO,
     FORCA = FRACO/MEDIO/FORTE.
  4. Bata no dummy - inclusive com golpe que derruba e no ultimo hit de um
     combo: na subida ele solta o golpe escolhido.

Validado em MAME 0.264 com este proprio romset (hook real na ROM3).
Placa: depende da regravacao de ROM3 + ROM10.
"""'''

s = s[:start] + new_readme + s[end:]

s = s.replace("'candidatas': 80, 'bytes': 960,",
              "'candidatas': 96, 'bytes': 1152,\n                 'extra_por_personagem': 'AGARRAO (backend = injecao de input do P2)',", 1)
s = s.replace("'version': 'V11_REVERSAL_PILOT',",
              "'version': 'V13_REVERSAL_KNOCKDOWN_COMBO_THROW',\n"
              "    'novidades': ['queda 14/02-14/04-14/06-06 arma e dispara',\n"
              "                  'fim de combo renova a janela e ganha 40 escritas na subida',\n"
              "                  'canal B de injecao de input do P2 (linha AGARRAO)',\n"
              "                  'gate de input do P2: 8o ponto de edicao'],\n"
              "    'quedas': {'estados_contato': ['0E', '08', '14', '06'],\n"
              "               'sequencia_medida': '14/02 -> 14/04 -> 14/06 -> 06/00 -> 00',\n"
              "               'branda_vs_ardua': 'mesmos estados; muda duracao/velocidade'},\n"
              "    'matriz_qa_v13': 'queda OK em 12 de 16 (sem disparo: Blanka, Dhalsim, Sagat, Boxer); dano comum, fim de combo e menu OK',", 1)
P.write_text(s)
print('builder atualizado')
