#!/usr/bin/env python3
"""Añade a MAME el set 'spang3p' (Super Pang a 3 jugadores). No modifica los sets originales.

  python spang3p.py <carpeta SRC de MAME>

- capcom/mitchell.cpp: puerto nuevo $09 (mando, disparo, START3 y COIN3), máquina, ROM y juego.
- mame.lst: el nombre del set.
Se puede ejecutar las veces que haga falta: si ya está puesto, solo actualiza su bloque.
"""
import sys, os, re, shutil

FUENTES = ['src/mame/capcom/mitchell.cpp']          # drivers que necesita este hack
ROMS = [  # nombre, posición, tamaño, CRC, SHA1  (los pone publicar_crc.py al publicar una versión)
#ROMS-INICIO
    ('3p_06.11h', 0x00000, 0x08000, '422eb002', 'aab897b59dd86f7aced9d0818f7e12d8b8b2bb5d'),
    ('3p_07.13h', 0x10000, 0x20000, 'ab703d60', 'b998ae43d820d7c33d5267573384fcb1188b39ab'),
    ('3p_08.14h', 0x30000, 0x20000, 'b7ab9f0c', '2e5dc37aaf7899e2d2e1eabf45368c3d5f1bd983'),
#ROMS-FIN
]
INI, FIN = '// [hack spang3p]', '// [fin spang3p]'

def bloque(t):
    return INI + '\n' + t.strip('\n') + '\n' + FIN + '\n'

DECL = bloque('''
	void spang3p(machine_config &config);
''')
DECL2 = bloque('''
	void spang3p_io_map(address_map &map) ATTR_COLD;
''')

MAPA = '''
void mitchell_state::spang3p_io_map(address_map &map)
{
	mitchell_io_map(map);
	map(0x09, 0x09).portr("P3");
}

void mitchell_state::spang3p(machine_config &config)
{
	pangnv(config);
	m_maincpu->set_addrmap(AS_IO, &mitchell_state::spang3p_io_map);
}

static INPUT_PORTS_START( spang3p )
	PORT_INCLUDE( pang )

	// bit 1 siempre a 1: si el puerto no existe se lee 0 y la ROM sabe que no hay tercer mando
	PORT_START("P3")
	PORT_BIT( 0x01, IP_ACTIVE_LOW, IPT_COIN3 ) PORT_IMPULSE(4)
	PORT_BIT( 0x02, IP_ACTIVE_LOW, IPT_UNUSED )
	PORT_BIT( 0x04, IP_ACTIVE_LOW, IPT_START3 )
	PORT_BIT( 0x08, IP_ACTIVE_LOW, IPT_BUTTON1 ) PORT_PLAYER(3)
	PORT_BIT( 0x10, IP_ACTIVE_LOW, IPT_JOYSTICK_RIGHT ) PORT_4WAY PORT_PLAYER(3)
	PORT_BIT( 0x20, IP_ACTIVE_LOW, IPT_JOYSTICK_LEFT ) PORT_4WAY PORT_PLAYER(3)
	PORT_BIT( 0x40, IP_ACTIVE_LOW, IPT_JOYSTICK_DOWN ) PORT_4WAY PORT_PLAYER(3)
	PORT_BIT( 0x80, IP_ACTIVE_LOW, IPT_JOYSTICK_UP ) PORT_4WAY PORT_PLAYER(3)
INPUT_PORTS_END
'''

GAME = ('GAME( 2026, spang3p,     spang,    spang3p,    spang3p,    mitchell_state,   init_spang,      ROT0,   "hack",'
        '                      "Super Pang (World, 3 players hack)", MACHINE_SUPPORTS_SAVE )')

def quitar(s):
    return re.sub(re.escape(INI) + r'.*?' + re.escape(FIN) + r'\n', '', s, flags=re.S)

def insertar(s, ancla, texto, antes=True):
    if s.count(ancla) != 1:
        sys.exit('ERROR: no encuentro (una sola vez) en mitchell.cpp: ' + ancla)
    return s.replace(ancla, texto + ancla if antes else ancla + texto)

def editar(ruta, f):
    crudo = open(ruta, 'rb').read().decode('utf-8')
    crlf = '\r\n' in crudo
    viejo = crudo.replace('\r\n', '\n')
    nuevo = f(viejo)
    if nuevo == viejo:
        return False
    if not os.path.exists(ruta + '.orig'):
        shutil.copyfile(ruta, ruta + '.orig')
    if crlf:
        nuevo = nuevo.replace('\n', '\r\n')
    open(ruta, 'wb').write(nuevo.encode('utf-8'))
    return True

def driver(s):
    s = quitar(s)
    s = insertar(s, '\tvoid init_spang();\n', DECL, antes=False)
    s = insertar(s, '\tvoid mitchell_io_map(address_map &map) ATTR_COLD;\n', DECL2, antes=False)
    m = re.search(r'ROM_START\( spang \)\n.*?ROM_END\n', s, re.S).group(0)
    prog = re.search(r'(?:\tROM_LOAD\( "spe_0[678]\..*\n)+', m).group(0)
    assert prog.count('\n') == 3
    rom = m.replace('ROM_START( spang )', 'ROM_START( spang3p )').replace(prog, ''.join(
        '\tROM_LOAD( "%s", 0x%05x, 0x%05x, CRC(%s) SHA1(%s) )\n' % r for r in ROMS))
    s = insertar(s, 'ROM_START( spang )\n', bloque(MAPA + '\n' + rom))
    ancla = re.search(r'GAME\( 1990, sbbros,.*\n', s).group(0)
    return insertar(s, ancla, bloque(GAME))

def lista(s):
    if re.search(r'^spang3p$', s, re.M):
        return s
    m = re.search(r'^@source:capcom/mitchell\.cpp\n(?:.+\n)*', s, re.M)
    assert m and '\nspang\n' in m.group(0), 'no encuentro capcom/mitchell.cpp en mame.lst'
    return s[:m.start()] + m.group(0).replace('\nspang\n', '\nspang\nspang3p\n') + s[m.end():]

if __name__ == '__main__':
    src = sys.argv[1]
    a = editar(os.path.join(src, 'src/mame/capcom/mitchell.cpp'), driver)
    b = editar(os.path.join(src, 'src/mame/mame.lst'), lista)
    print('spang3p:', 'driver actualizado' if a or b else 'ya estaba al dia')
