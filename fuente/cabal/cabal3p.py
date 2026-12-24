#!/usr/bin/env python3
"""Añade a MAME el set 'cabal3p' (Cabal a 3 jugadores). No modifica los sets originales.

  python cabal3p.py <carpeta SRC de MAME>

- seibu/cabal.cpp: puerto nuevo $A000C (mando, botones, START3 y COIN3), máquina, ROM y juego.
- mame.lst: el nombre del set.
Se puede ejecutar las veces que haga falta: si ya está puesto, solo actualiza su bloque.
"""
import sys, os, re, shutil

FUENTES = ['src/mame/seibu/cabal.cpp']          # drivers que necesita este hack
ROMS = [  # nombre, posición, CRC, SHA1  (los pone build.py al publicar una versión)
#ROMS-INICIO
    ('3p-13.7h', 0x00000, '6585fa31', '444f22d4c8d647909bc7e4403a2f0f47801c0e66'),
    ('3p-11.6h', 0x00001, '6f585d57', '70b810eabedafbb790ebd5395932752760d0b31f'),
    ('3p-12.7j', 0x20000, 'dd96c198', '803932c3656d2b4913a001086dd63abaeb9df973'),
    ('3p-10.6j', 0x20001, 'b1921ddc', 'dd07f1372bfdff06a40937ba7cf851834350e444'),
#ROMS-FIN
]
INI, FIN = '// [hack cabal3p]', '// [fin cabal3p]'

def bloque(t):
    return INI + '\n' + t.strip('\n') + '\n' + FIN + '\n'

DECL = bloque('''
public:
	void cabal3p(machine_config &config);
private:
	void cabal3p_map(address_map &map) ATTR_COLD;
public:
''')

MAPA = bloque('''
void cabal_state::cabal3p_map(address_map &map)
{
	main_map(map);
	map(0xa000c, 0xa000d).portr("P3");
}

void cabal_state::cabal3p(machine_config &config)
{
	cabal(config);
	m_maincpu->set_addrmap(AS_PROGRAM, &cabal_state::cabal3p_map);
}

static INPUT_PORTS_START( cabal3p )
	PORT_INCLUDE( cabalj )

	PORT_START("P3")
	PORT_BIT( 0x0001, IP_ACTIVE_LOW, IPT_JOYSTICK_UP ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x0002, IP_ACTIVE_LOW, IPT_JOYSTICK_DOWN ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x0004, IP_ACTIVE_LOW, IPT_JOYSTICK_LEFT ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x0008, IP_ACTIVE_LOW, IPT_JOYSTICK_RIGHT ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x0010, IP_ACTIVE_LOW, IPT_BUTTON1 ) PORT_PLAYER(3)
	PORT_BIT( 0x0020, IP_ACTIVE_LOW, IPT_BUTTON2 ) PORT_PLAYER(3)
	PORT_BIT( 0x0040, IP_ACTIVE_LOW, IPT_BUTTON3 ) PORT_PLAYER(3)
	PORT_BIT( 0x0080, IP_ACTIVE_LOW, IPT_START3 )
	PORT_BIT( 0x0100, IP_ACTIVE_LOW, IPT_COIN3 ) PORT_IMPULSE(4)
	PORT_BIT( 0xfe00, IP_ACTIVE_LOW, IPT_UNUSED )
INPUT_PORTS_END
''')

GAME = ('GAME( 2026, cabal3p,  cabal, cabal3p,  cabal3p, cabal_state,   init_cabal, ROT0, "hack",'
        '                                    "Cabal (World, Joystick, 3 players hack)", MACHINE_SUPPORTS_SAVE )')

def quitar(s):
    return re.sub(re.escape(INI) + r'.*?' + re.escape(FIN) + r'\n', '', s, flags=re.S)

def insertar(s, ancla, texto, antes=True):
    if s.count(ancla) != 1:
        sys.exit('ERROR: no encuentro (una sola vez) en cabal.cpp: ' + ancla)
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
    s = insertar(s, '\tvoid init_cabal();\n', DECL, antes=False)
    m = re.search(r'ROM_START\( cabal \)\n.*?ROM_END\n', s, re.S).group(0)
    region = re.search(r'\tROM_REGION\( 0x50000, "maincpu", 0 \)\n(?:\tROM_LOAD16_BYTE.*\n)+', m).group(0)
    prog = '\tROM_REGION( 0x50000, "maincpu", 0 )\n' + ''.join(
        '\tROM_LOAD16_BYTE( "%s", 0x%05x, 0x10000, CRC(%s) SHA1(%s) )\n' % r for r in ROMS)
    rom = m.replace('ROM_START( cabal )', 'ROM_START( cabal3p )').replace(region, prog)
    s = insertar(s, 'ROM_START( cabal )\n', bloque(MAPA_SIN + '\n' + rom))
    ancla = re.search(r'GAME\( 1989, cabala,.*\n', s).group(0)
    return insertar(s, ancla, bloque(GAME))

MAPA_SIN = MAPA[len(INI) + 1:-(len(FIN) + 1)]

def lista(s):
    if re.search(r'^cabal3p$', s, re.M):
        return s
    a = '@source:seibu/cabal.cpp\ncabal\n'
    assert s.count(a) == 1, 'no encuentro seibu/cabal.cpp en mame.lst'
    return s.replace(a, a + 'cabal3p\n')

if __name__ == '__main__':
    src = sys.argv[1]
    a = editar(os.path.join(src, 'src/mame/seibu/cabal.cpp'), driver)
    b = editar(os.path.join(src, 'src/mame/mame.lst'), lista)
    print('cabal3p:', 'driver actualizado' if a or b else 'ya estaba al dia')
