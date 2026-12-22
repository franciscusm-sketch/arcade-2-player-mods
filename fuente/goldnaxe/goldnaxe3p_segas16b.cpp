// license:BSD-3-Clause
// copyright-holders:pakoman
/*****************************************************************************************

  Golden Axe (3 Players hack) - goldnaxe3p
  Additions for HBMAME's System 16B hack driver (segas16b.cpp).

  Based on goldnaxe1d (Golden Axe set 1, World, decrypted FD1094 317-0110 bootleg).
  Only the two 68000 program ROMs are changed; all other ROMs come from the parent (goldnaxe).

  Player 3 inputs follow the same wiring as 'bullet' (the 3-player System 16B game):
    - Player 3 controls on the otherwise unused input port at $C41005 ("UNUSED")
    - START3 = SERVICE bit 0x40, COIN3 = SERVICE bit 0x80
  (In the original game, SERVICE bit 0x80 jumped to the reset vector; the hack removes that.)

*****************************************************************************************/

static INPUT_PORTS_START( goldnaxe3p )
	PORT_INCLUDE( goldnaxe )

	PORT_MODIFY("SERVICE")
	PORT_BIT( 0x40, IP_ACTIVE_LOW, IPT_START3 )
	PORT_BIT( 0x80, IP_ACTIVE_LOW, IPT_COIN3 )

	PORT_MODIFY("UNUSED")
	PORT_BIT( 0x01, IP_ACTIVE_LOW, IPT_BUTTON3 ) PORT_PLAYER(3)
	PORT_BIT( 0x02, IP_ACTIVE_LOW, IPT_BUTTON1 ) PORT_PLAYER(3)
	PORT_BIT( 0x04, IP_ACTIVE_LOW, IPT_BUTTON2 ) PORT_PLAYER(3)
	PORT_BIT( 0x08, IP_ACTIVE_LOW, IPT_UNKNOWN )
	PORT_BIT( 0x10, IP_ACTIVE_LOW, IPT_JOYSTICK_DOWN ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x20, IP_ACTIVE_LOW, IPT_JOYSTICK_UP ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x40, IP_ACTIVE_LOW, IPT_JOYSTICK_RIGHT ) PORT_8WAY PORT_PLAYER(3)
	PORT_BIT( 0x80, IP_ACTIVE_LOW, IPT_JOYSTICK_LEFT ) PORT_8WAY PORT_PLAYER(3)
INPUT_PORTS_END


ROM_START( goldnaxe3p )
	ROM_REGION( 0x80000, "maincpu", 0 ) // 68000 code
	ROM_LOAD16_BYTE( "ga3p_12389.ic2", 0x00000, 0x40000, CRC(4cf0ea0e) SHA1(7f08304fb32d0239ee89613a3553283859f6bd86) )
	ROM_LOAD16_BYTE( "ga3p_12388.ic1", 0x00001, 0x40000, CRC(162b65e9) SHA1(a02cc9b8f5d8c5f4f6648f2bd20871a73ae7b34b) )

	ROM_REGION( 0x60000, "tiles", 0 )
	ROM_LOAD( "epr-12385.ic19", 0x00000, 0x20000, CRC(b8a4e7e0) SHA1(9b36f50209d45a835ded53eb045f63c649b02fc9) )
	ROM_LOAD( "epr-12386.ic20", 0x20000, 0x20000, CRC(25d7d779) SHA1(2de14a76a5176d5abc7e7f7f723146c620927610) )
	ROM_LOAD( "epr-12387.ic21", 0x40000, 0x20000, CRC(c7fcadf3) SHA1(5f0fd600a75a02749935af21e1e0d2c714c6417e) )

	ROM_REGION16_BE( 0x1c0000, "sprites", 0 )
	ROM_LOAD16_BYTE( "mpr-12378.ic9",  0x000001, 0x20000, CRC(119e5a82) SHA1(261ed2bc4ebac7142e2ecca9f03c91242e792a98) )
	ROM_CONTINUE(                      0x100001, 0x20000 )
	ROM_LOAD16_BYTE( "mpr-12379.ic12", 0x000000, 0x20000, CRC(1a0e8c57) SHA1(674f1ae7db632876fff346e76786801ae19d9799) )
	ROM_CONTINUE(                      0x100000, 0x20000 )
	ROM_LOAD16_BYTE( "mpr-12380.ic10", 0x040001, 0x20000, CRC(bb2c0853) SHA1(3f3b546d078f22d787c93ee74d9ad3a6e84383ac) )
	ROM_CONTINUE(                      0x140001, 0x20000 )
	ROM_LOAD16_BYTE( "mpr-12381.ic13", 0x040000, 0x20000, CRC(81ba6ecc) SHA1(7f59e4d86a192b97e92729371b78c3f1c784a0b5) )
	ROM_CONTINUE(                      0x140000, 0x20000 )
	ROM_LOAD16_BYTE( "mpr-12382.ic11", 0x080001, 0x20000, CRC(81601c6f) SHA1(604bc5613c6c734a06860303ba36d61bb54508a0) )
	ROM_CONTINUE(                      0x180001, 0x20000 )
	ROM_LOAD16_BYTE( "mpr-12383.ic14", 0x080000, 0x20000, CRC(5dbacf7a) SHA1(236866fb94672b13cbb2cb479324e61de87eeb34) )
	ROM_CONTINUE(                      0x180000, 0x20000 )

	ROM_REGION( 0x90000, "soundcpu", 0 )
	ROM_LOAD( "epr-12390.ic8", 0x00000, 0x08000, CRC(399fc5f5) SHA1(6f290b36dc71ff4759598e2a9c185a8945a3c9e7) )
	ROM_LOAD( "mpr-12384.ic6", 0x10000, 0x20000, CRC(6218d8e7) SHA1(5a745c750efb4a61716f99befb7ed14cc84e9973) )

	ROM_REGION( 0x0100, "plds", 0 )
	ROM_LOAD( "315-5298.b9",  0x0000, 0x00eb, CRC(39b47212) SHA1(432b47aee5ecbf08a8a6dc2f8379c816feb86328) ) // PLS153
ROM_END


// Same machine and init as goldnaxe1d
GAME( 2026, goldnaxe3p, goldnaxe, system16b_5797, goldnaxe3p, segas16b_state, init_generic_5797, ROT0, "hack (pakoman)", "Golden Axe (3 Players hack)", 0 )
