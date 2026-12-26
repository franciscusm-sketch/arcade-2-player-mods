#!/usr/bin/env python3
"""Añade a MAME el set 'pang3p' (Pang a 3 jugadores). No modifica los sets originales.

  python pang3p.py <carpeta SRC de MAME>

- capcom/mitchell.cpp: puerto nuevo $09 (mando, disparo, START3 y COIN3), máquina, ROM y juego.
- mame.lst: el nombre del set.
Se puede ejecutar las veces que haga falta: si ya está puesto, solo actualiza su bloque.
"""
import sys, os, re, shutil

FUENTES = ['src/mame/capcom/mitchell.cpp']          # drivers que necesita este hack
ROMS = [  # nombre, posición, tamaño, CRC, SHA1  (los pone publicar_crc.py al publicar una versión)
#ROMS-INICIO
    ('pw3p_06.11h', 0x00000, 0x08000, 'e30f7c88', 'efc5334f8f84263742c3410211dcb1c66c5c36e1'),
    ('pw3p_07.13h', 0x10000, 0x20000, '1a78bdb9', 'e004b8ab41a6f072eba719de76020f5dd4d7c359'),
#ROMS-FIN
]
INI, FIN = '// [hack pang3p]', '// [fin pang3p]'

def bloque(t):
    return INI + '\n' + t.strip('\n') + '\n' + FIN + '\n'

DECL = bloque('''
	void pang3p(machine_config &config);
''')
DECL2 = bloque('''
	void pang3p_io_map(address_map &map) ATTR_COLD;
''')

MAPA = '''
void mitchell_state::pang3p_io_map(address_map &map)
{
	mitchell_io_map(map);
	map(0x09, 0x09).portr("P3");
}

void mitchell_state::pang3p(machine_config &config)
{
	pang(config);
	m_maincpu->set_addrmap(AS_IO, &mitchell_state::pang3p_io_map);
}

static INPUT_PORTS_START( pang3p )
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

GAME = ('GAME( 2026, pang3p,      pang,     pang3p,     pang3p,     mitchell_state,   init_pang,      ROT0,   "hack",'
        '                      "Pang (World, 3 players hack)", MACHINE_SUPPORTS_SAVE )')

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
    s = insertar(s, '\tvoid init_pang();\n', DECL, antes=False)
    s = insertar(s, '\tvoid mitchell_io_map(address_map &map) ATTR_COLD;\n', DECL2, antes=False)
    m = re.search(r'ROM_START\( pang \)\n.*?ROM_END\n', s, re.S).group(0)
    prog = re.search(r'(?:\tROM_LOAD\( "pwe_0[67]\..*\n)+', m).group(0)
    assert prog.count('\n') == 2
    rom = m.replace('ROM_START( pang )', 'ROM_START( pang3p )').replace(prog, ''.join(
        '\tROM_LOAD( "%s", 0x%05x, 0x%05x, CRC(%s) SHA1(%s) )\n' % r for r in ROMS))
    s = insertar(s, 'ROM_START( pang )\n', bloque(MAPA + '\n' + rom))
    ancla = re.search(r'GAME\( 1989, bbros,.*\n', s).group(0)
    return insertar(s, ancla, bloque(GAME))

def lista(s):
    if re.search(r'^pang3p$', s, re.M):
        return s
    m = re.search(r'^@source:capcom/mitchell\.cpp\n(?:.+\n)*', s, re.M)
    assert m and '\npang\n' in m.group(0), 'no encuentro capcom/mitchell.cpp en mame.lst'
    return s[:m.start()] + m.group(0).replace('\npang\n', '\npang\npang3p\n') + s[m.end():]

if __name__ == '__main__':
    src = sys.argv[1]
    a = editar(os.path.join(src, 'src/mame/capcom/mitchell.cpp'), driver)
    b = editar(os.path.join(src, 'src/mame/mame.lst'), lista)
    print('pang3p:', 'driver actualizado' if a or b else 'ya estaba al dia')
