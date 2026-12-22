# Golden Axe (3 Players hack) — `goldnaxe3p`

A hack of Sega's **Golden Axe** (System 16B) that adds a **third simultaneous player**.
Ax Battler, Tyris Flare and Gilius Thunderhead can now all be on screen together.

- **Set name:** `goldnaxe3p` (clone of `goldnaxe`)
- **Based on:** `goldnaxe1d`, Golden Axe (set 1, World) (bootleg of the FD1094 317-0110 set)
- **Changed ROMs:** only the two 68000 program ROMs. All other ROMs come from the parent set.
- **Hack by:** pakoman, 2026

![Select player](screenshots/01_select_player.png) ![Gameplay](screenshots/03_gameplay.png)

## Features

- **Third player on the same board.** The Player 3 inputs use the same wiring as `bullet`, Sega's 3-player System 16B game, so no hardware changes are needed beyond a third control panel:
  - Player 3 joystick and buttons on the I/O port at `$C41005`, which the original game leaves unused.
  - START3 on SERVICE bit `0x40`.
  - COIN3 on SERVICE bit `0x80`. COIN3 counts as COIN1. In the original game this bit jumped to the reset vector; the hack removes that.
- **Starting a game.** START3 starts a game from the title screen, even with Player 3 alone. It takes 1 credit and honours the "Credits Needed" DIP switch.
- **Joining.** Player 3 can also join during SELECT PLAYER or at any time mid-game, and can continue like Players 1 and 2.
- **SELECT PLAYER for 3.** Player 1's carousel is on the left, Player 3's in the centre and Player 2's on the right. No two players can choose the same character. When the timer runs out, each player gets a different one. When a player joins mid-game and only one character is free, it is assigned directly.
- **Gameplay** works for all three players, as in the original:
  - attacks, throws and friendly fire between players;
  - dying, lives, continue and game over;
  - riding all mounts, including the fire breath and fireballs;
  - picking up magic pots and meat;
  - skipping the map screen;
  - energy carried over between stages.
- **Enemy AI** considers Player 3 everywhere the original considers Players 1 and 2:
  - choosing the nearest target and taking up attack positions around it;
  - attacking and grabbing;
  - mounting and dismounting;
  - the 38 per-enemy target selection routines are all patched.
- **Camera** follows the average position of all active players.
- **HUD.** The bottom of the screen is split into three 13-column zones (lives, portrait, health bar), one per player. Player 3 gets its own magic box at the top and its own portrait palette.
- **Intro.** In the opening scene with Alex, and the other scripted sequences, Player 3 runs in with the others.
- **End-of-game results screen.**
  - Enemies knocked down by Player 3 count for Player 3.
  - On the CLASS table, Player 3's character stands to the right of Player 2. Its sword marks Player 3's class row, and "3P" plus its strength is printed above it.
  - Player 3's games are added to the CLASS percentage statistics in battery-backed RAM.

With one or two players, the game behaves exactly like the original.

## Player 3 inputs (MAME/HBMAME)

| Bit | SERVICE (`$C41001`) | UNUSED (`$C41005`) = Player 3 |
|---|---|---|
| 0x01 | Coin 1 | Button 3 (magic) |
| 0x02 | Coin 2 | Button 1 (attack) |
| 0x04 | Service | Button 2 (jump) |
| 0x10 | Start 1 | Down |
| 0x20 | Start 2 | Up |
| 0x40 | **Start 3** | Right |
| 0x80 | **Coin 3** | Left |

The ready-to-paste driver code is in `driver/goldnaxe3p_segas16b.cpp`. It contains `INPUT_PORTS_START( goldnaxe3p )`, `ROM_START( goldnaxe3p )` and the `GAME` line. It uses the same machine and init as `goldnaxe1d` (`system16b_5797`, `init_generic_5797`). The `goldnaxe` input ports are left untouched.

## Files

| Path | Contents |
|---|---|
| `roms/goldnaxe3p.zip` | The two patched program ROMs (`ga3p_12389.ic2`, `ga3p_12388.ic1`) |
| `patches/*.ips` | IPS patches against `goldnaxe1d`'s `bootleg_epr-12389.ic2` / `bootleg_epr-12388.ic1` |
| `make_goldnaxe3p.py` | Builds `goldnaxe3p.zip` from a `goldnaxe1d` set and checks every CRC (Python 3, no dependencies) |
| `driver/goldnaxe3p_segas16b.cpp` | Input ports, ROM definition and GAME line for the HBMAME `segas16b` hack driver |
| `source/` | Full 68000 assembly source of the hack (vasm, Motorola syntax) and its build scripts |
| `screenshots/` | Select screen, intro, gameplay and results screen |

### ROM information

| File | Size | CRC32 | SHA1 |
|---|---|---|---|
| `ga3p_12389.ic2` | 0x40000 | `4cf0ea0e` | `7f08304fb32d0239ee89613a3553283859f6bd86` |
| `ga3p_12388.ic1` | 0x40000 | `162b65e9` | `a02cc9b8f5d8c5f4f6648f2bd20871a73ae7b34b` |

Building the ROMs yourself:

```
python make_goldnaxe3p.py goldnaxe1d.zip
```

## Rebuilding from source

The new code lives in the free area of the program ROM (`$3C000` onwards; `$399BC–$3FFFF` is unused in the original). The original code only gets short hooks, mostly `jsr`/`jmp`. `source/aplicar_parche.py` checks that every hook overwrites exactly the expected original bytes and that nothing else is touched.

```
python make_goldnaxe3p.py --program goldnaxe1d.zip            (writes programa_68000.bin)
cd source
python generar_enemigos.py                                      (regenerates hack3j_enemigos.s)
vasmm68k_mot -Fsrec -s28 -no-opt -o hack3j.srec hack3j.s
python aplicar_parche.py ../programa_68000.bin hack3j.srec ../programa_modificado.bin
```

`programa_modificado.bin` is the interleaved 512 KB program. Even bytes go to `ic2` and odd bytes to `ic1`. The source comments and script messages are in Spanish.

## Technical notes

- **RAM.** Player 3 has its own control block at `$FFF900`, laid out like the Player 1/2 blocks at `$FFE000`/`$FFE080`. Its state byte is at `$FFF980`.
- **Object slots.** Player 3 uses object slots 36–37 (`$FFD200`). Its mount fire and mid-game selection carousel use slots 38–39 (`$FFD300`). This mirrors Player 1 (slots 0–1 / 2–3) and Player 2 (slots 4–5 / 6–7).
- **Enemy capacity.** While Player 3 is in the game, the three enemy slot allocators (`@C2BE`, `@C348`, `@C3B0`) use 14 slot pairs instead of 16, so these slots never collide with enemies.

## Known limitations

- **Results screen.** The text columns at the top (STAGE / SCORE / DEATH, TOTAL SCORE, USED PLAYER) still show only Players 1 and 2; there is no room for a third column. Player 3's strength is shown next to its character instead.
- **High-score name entry.** Player 3 is not offered name entry on the high-score table after completing the game.
- **Enemy capacity.** With Player 3 in the game, at most 14 enemies/mounts can be on screen instead of 16. In normal play this has not been noticeable.
- **Testing.** The hack has been play-tested in MAME and checked with automated tests on a small System 16B emulator derived from MAME's source. Some situations have had less play-testing with 3 players: Player 3's magic, the magic-pot thieves, bosses and the ending.

## Credits

- Hack: **pakoman**
- Golden Axe © 1989 Sega
- Thanks to the MAME team. The emulation, and the `bullet` 3-player input layout, were the reference for the Player 3 wiring.
