# ganchos: put(direccion, bytes originales, bytes nuevos)
TR=0xa0                                   # trampolines en el hueco $9c-$3ff (jsr abs.w no llega mas lejos)
def tramp(s):
    global TR
    assert orig[TR:TR+6]==b'\xff'*6
    p[TR:TR+6]=jmp(s); a=TR; TR+=6; return struct.pack('>H',a)
put(0xb3ac,'4eb8396a',b'\x4e\xb8'+tramp('FRAME'))
put(0xb33e,'4eb82a78',b'\x4e\xb8'+tramp('START'))
put(0x38ba,'1b7c0001500b',jsr('JOINALL'))
for a,s,b in [(0xd9d6,'F_ENA','6734'),(0xda2c,'F_ENB','671c'),(0xda62,'F_ENC','671c'),(0xda98,'F_END','671e'),
              (0xd988,'F_ENE','6734'),(0xdf1e,'F_SHO','6606'),(0xe148,'F_MAG','6606'),(0xde58,'F_EFF','6606')]:
    put(a,'4a290008'+b,jmp(s))
for i,s in enumerate(['A_E1','A_E2','A_E3','A_E4','A_E5']):
    put(0x1f54+0x20*i,'532d23%02x70014e75'%(0xae+i),jmp(s))
put(0x2170,'116d896a002770014e75',jmp('A_SHO'))
put(0x21c8,'522d89a870014e75',jmp('A_EFF'))
put(0x21d0,'70004e75',b'\x4e\xf8'+tramp('A_EFF0'))
put(0x2236,'522d468170014e75',jmp('A_MAG'))
put(0x4ef2,'002900100013',jsr('HITA'))
put(0x502e,'002900100013',jsr('HITA'))
put(0x5e08,'122d86ce670000e8',jmp('SCORE'))
put(0x509c,'4a2900256b00000a',jmp('TOUCH'))
put(0xec7e,'4a2d896366f8',jmp('DRAWP'))
put(0xe690,'082800030008',jsr('DEADHUD'))
put(0x671c,'e30841fa0080',jmp('H671C'))
put(0x5728,'e308654441fa0084',jmp('H5728'))
put(0x63aa,'207c0090036c',jsr('HBAR'))
put(0x64ba,'e308654441fa0092',jmp('H64BA'))
put(0x60e2,'343c000770007200',jmp('H60E2'))
put(0x636a,'7000102d4057d000',jmp('H636A'))
put(0x74e8,'287c00ff079a',jmp('H74E8'))
put(0x42a8,'3b7c000b363c4a2d86d067063b7c000c363c',jsr('READYT'))
put(0x79c8,'0839',b'\x60\x1e')            # jugador 2 = mando 2, sea cual sea el DIP
for a in (0x555d6,0x55622,0x556ea,0x58cde): put(a,'0c2d000086d0',b'\xb0\x00')   # fondos animados: una sola copia
put(0x5a74,'102c01504c415945522054574f2052454144592000ff',b'\x16\x2c\x01READY\0'+b'\0'*13)

# plataformas, muros y corrientes para los dos
for a,s in ((0x27a00,'H_B1'),(0x281f0,'H_B2'),(0x289e0,'H_B3'),(0x2936a,'H_B4'),(0x3c0ba,'H_H')): put(a,'246d88687000',jmp(s))
put(0x2d7fe,'246d88684a290042',jmp('H_C')); put(0x36660,'246d88684a290042',jmp('H_D'))
put(0x2ede6,'246d886810290041323b00c44ebb10c0',jsr('H_E'))
put(0x3b6ea,'70001029000b',jmp('H_F'))
put(0x43486,'246d8868700010290041323b00144ebb1010',jsr('H_G'))
put(0x34ea4,'246d8868336900500044',jmp('H_I1')); put(0x35460,'246d8868337c00100050',jmp('H_I2')); put(0x35caa,'246d8868336900500044',jmp('H_I3'))
put(0x3ac62,'6100031e136d89390048',jsr('H_J'))
put(0x2713c,'610000da',b'\x4e\xb8'+tramp('H_A')); put(0x271f6,'61000020',b'\x4e\xb8'+tramp('H_A'))
put(0x41582,'206d886830280000082900070009660c90690000651291680000600c9069000064064440d16800004e75',jmp('H_K1'))
put(0x415fc,'206d886830280000082900070009660c90690000651291680000600c9069000064064440d1680000',jsr('H_K1'))
put(0x21fd2,'206d886830280000906900006504916800007000'[:36],jsr('H_K2'))
put(0x4544,'303c0008',b'\x4e\xf8'+tramp('H_DIE'))
put(0x9c66,'4eb80830',b'\x4e\xb8'+tramp('H_ENDS'))
put(0x9ec8,'1b7c000186ce',jsr('H_ENDE'))
put(0xb496,'1b7c0000500c',jsr('H_END'))
put(0x493d4,'4a2d56eb660e',jmp('H_K'))     # lenguas de la fase 4
put(0xed0c,'30290000906d3fda',jmp('H_OBJ'))    # color de los trozos de armadura
put(0x68252,'226e00123019',jmp('H_ENT'))    # P2 en escenas y mapa
put(0x8760,'102d887602000030',jsr('SKIP1')); put(0x4326,'102d88774600c02d8876',jsr('SKIP2'))   # P2 salta escenas
