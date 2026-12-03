#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera tools/build_training_avalaunch_v11_catalog.py a partir do builder V10.

Passo 1: renomeia v10 -> v11 (símbolos, pastas, arquivos).
Passo 2: trocas cirúrgicas do V11:
  * concatenar o catálogo gerado (tools/rev_catalog_v11.inc) depois do apêndice;
  * limite de navegação da aba DUMMY: 3 -> 5 (seis linhas, janela de 3);
  * despacho de botões: linhas REV/GOLPE/FORCA roteadas para os ciclos próprios;
  * manifesto/LEIA_ME descrevendo o catálogo por personagem.
"""
import pathlib

TOOLS = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools')
src = (TOOLS / 'build_training_avalaunch_v10_reversal.py').read_text()
t = src.replace('_v10', '_v11').replace('V10', 'V11')


def rep(old, new, tag):
    global t
    assert t.count(old) == 1, (tag, t.count(old))
    t = t.replace(old, new, 1)


rep('"""V11: motor de reversal nativo (piloto Ken) + hook de 6 bytes na ROM3.',
    '"""V11: reversal nativo com catálogo de especiais por personagem + hook na ROM3.',
    'docstring')

# catálogo concatenado
rep("INC = ROOT / 'tools/rev_engine_v11.inc'",
    "INC = ROOT / 'tools/rev_engine_v11.inc'\nCAT = ROOT / 'tools/rev_catalog_v11.inc'",
    'inc-cat')
rep("asm.write_text(s + '\\n' + INC.read_text())",
    "asm.write_text(s + '\\n' + INC.read_text() + '\\n' + CAT.read_text())",
    'concat')
rep("    zf.write(INC, 'fonte/rev_engine_v11.inc')",
    "    zf.write(INC, 'fonte/rev_engine_v11.inc')\n    zf.write(CAT, 'fonte/rev_catalog_v11.inc')\n"
    "    zf.write(ROOT / 'tools/gen_rev_catalog_v11.py', 'fonte/gen_rev_catalog_v11.py')",
    'zip-fontes')

# navegação: seis linhas na aba DUMMY
rep("'        moveq   #3,%d1\\n        cmpi.b  #1,MENU_TAB\\n', 'menu-limit')",
    "'        moveq   #5,%d1\\n        cmpi.b  #1,MENU_TAB\\n', 'menu-limit')",
    'nav-limit')

# despacho das três linhas novas
rep("""cycle_new = ('        cmpi.b  #1,MENU_TAB\\n'
             '        bne.w   cycle_selected_option_legacy_v8\\n'
             '        cmpi.b  #3,MENU_SEL\\n'
             '        beq.w   rev_cycle_option_v11\\n'
             '        cmpi.b  #2,MENU_SEL\\n'
             '        bne.w   cycle_selected_option_legacy_v8\\n')""",
    """cycle_new = ('        cmpi.b  #1,MENU_TAB\\n'
             '        bne.w   cycle_selected_option_legacy_v8\\n'
             '        cmpi.b  #3,MENU_SEL\\n'
             '        beq.w   rev_cycle_option_v11\\n'
             '        cmpi.b  #4,MENU_SEL\\n'
             '        beq.w   rev_cycle_golpe_v11\\n'
             '        cmpi.b  #5,MENU_SEL\\n'
             '        beq.w   rev_cycle_forca_v11\\n'
             '        cmpi.b  #2,MENU_SEL\\n'
             '        bne.w   cycle_selected_option_legacy_v8\\n')""",
    'cycle-dispatch')

rep("""for name in ('rev_object_hook_v11', 'rev_engine_v11', 'rev_menu_rows_v11', 'rev_map_row_v11',
             'rev_cycle_option_v11', 'rev_menu_label_v11', 'rev_menu_value_v11'):""",
    """for name in ('rev_object_hook_v11', 'rev_engine_v11', 'rev_menu_rows_v11', 'rev_map_row_v11',
             'rev_cycle_option_v11', 'rev_menu_label_v11', 'rev_menu_value_v11',
             'rev_cycle_golpe_v11', 'rev_cycle_forca_v11',
             'rev_pick_v11', 'rev_cat_pick_v11', 'rev_entry_v11'):""",
    'simbolos')

rep("""    'menu': {'aba': 'DUMMY', 'linhas': 4, 'visiveis': 3, 'indice_global_rev': 8,
             'orcamento_objetos': 'inalterado: continuam 3 linhas desenhadas'},""",
    """    'menu': {'aba': 'DUMMY', 'linhas': 6, 'visiveis': 3, 'indice_global_rev': 8,
             'indice_global_golpe': 9, 'indice_global_forca': 10,
             'orcamento_objetos': 'inalterado: continuam 3 linhas desenhadas'},
    'catalogo': {'arquivo': 'tools/rev_catalog_v11.inc', 'personagens': 16,
                 'candidatas': 80, 'bytes': 960,
                 'fonte': 'reversal_base/CATALOGO_REVERSAL.json (catalogo de referencia)'},
    'qa_target_byte': {'endereco': '0xFF7AC0', '0': 'dummy = P2 (placa real)',
                       '1': 'dummy = P1 (somente banco de QA por personagem)'},
    'ram_bloco_novo': {'base': '0xFF7AC0', 'size': 32,
                       'evidencia': 'mame_zero_probe: 32 zeros/frame em 0xFF7AC0 nao impede a luta'},""",
    'manifest-menu')

rep("""    'pilot': {'personagem': 'Ken', 'tabela': '9 combinações id 0/2/4 x força 0/2/4',
              'canal': '0x169 + 0x16A + 0x16B escritos após a limpeza nativa'},""",
    """    'pilot': {'personagem': 'todos com catalogo', 'tabela': 'familias por personagem (id) x forca',
              'canal': '0x169 + 0x16A + 0x16B escritos apos a limpeza nativa'},""",
    'manifest-pilot')

# LEIA_ME novo
start = t.index('readme = """')
end = t.index('"""', t.index('Placa: ainda depende', start)) + 3
readme = '''readme = """V11 - reversal nativo com catalogo de especiais por personagem

Chips para regravar (os dois, como na V10):
  * ROM3  -> sfxjd.03c  (hook de 6 bytes em CPU 0x782A0 -> jmp do trampoline)
  * ROM10 -> ssf2xjdi_training.10  (payload V11)
ROM4 e as demais continuam as mesmas que voce ja gravou.

O que mudou sobre a V10
  * O reversal nao e mais so do Ken. O motor le o byte de personagem do dummy
    (+0x391) e usa a tabela de familias daquele personagem: 16 personagens,
    80 candidatas, 960 bytes de catalogo embutido na ROM10.
  * A aba DUMMY passou a ter 6 linhas (STUN, POS, DIR, REV, GOLPE, FORCA) com a
    mesma janela de 3 linhas: o cursor encosta na ultima linha e a janela desce.
  * REV continua DESLIGA / FIXO / ALEAT.
    GOLPE escolhe o especial da lista do adversario (nome de ate 8 caracteres).
    FORCA anda apenas pelas forcas que aquele golpe aceita (FRACO/MEDIO/FORTE).
  * FIXO = GOLPE + FORCA escolhidos. ALEAT sorteia candidata e forca dentro da
    mascara da candidata, com LFSR proprio (nao mexe no gerador do jogo).
  * Ao trocar de adversario o GOLPE/FORCA voltam ao padrao daquele personagem
    (prefere o ultimo golpe de 3 forcas que nao exija carga).

O que ainda nao esta pronto
  * Boxer: o canal de flag nativo nao respondeu a nenhum dos 16 ids testados
    (a flag +0x16D dele e limpa no cabecalho dos manipuladores). Para ele o
    caminho e um segundo trampoline ou injecao de input, na proxima etapa.
    Com Boxer no lugar do dummy, o menu funciona mas nenhum reversal sai.
  * Personagens de carga (Guile, Honda, Boxer, Dee Jay, Dictator, Blanka, Claw,
    Chun-Li): o portao nativo nao consulta contador de carga, entao a previsao
    e sair o golpe "sem carga" -- igual ao modo treino de referencia -- mas isso
    ainda sera medido personagem por personagem.
  * Golpes de super no catalogo (ex.: Shinku Hadouken) podem nao sair por falta
    de meter; nesse caso a janela de 50 frames expira sem efeitos colaterais.
  * Com STUN=SEMPRE o dummy fica stunado e a janela expira sem executar.

Como usar (placa real)
  1. Segure e solte START do P1 para abrir/fechar o menu.
  2. B3 troca de aba (TREINO / DUMMY / BOXER). Diga, Cima/Baixo navegam.
  3. Na aba DUMMY desca ate REV, escolha FIXO, e ajuste GOLPE e FORCA.
  4. Bata no dummy: na recuperacao do dano ele solta o especial escolhido.

Validado em MAME 0.264 com este proprio romset (hook real na ROM3).
Placa: depende da regravacao de ROM3 + ROM10.
"""'''
t = t[:start] + readme + t[end:]

(TOOLS / 'build_training_avalaunch_v11_catalog.py').write_text(t)
print('build_training_avalaunch_v11_catalog.py gerado:', t.count('\n'), 'linhas')
