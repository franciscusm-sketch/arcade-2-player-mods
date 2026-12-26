# Shinobi (2 Players simultaneous hack) — `shinobi2p`

A hack of Sega's **Shinobi** (System 16A) that turns the alternating two-player mode into
**simultaneous co-op**. Joe Musashi now fights side by side with a second ninja in a red suit.

- **Set name:** `shinobi2p` (clone of `shinobi`)
- **Based on:** `shinobi`, Shinobi (set 6, System 16A) (unprotected)
- **Changed ROMs:** only the four 68000 program ROMs. All other ROMs come from the parent set.
- **Hack by:** pakoman, 2026

![Two players](screenshots/01_two_players.png) ![Gameplay](screenshots/02_gameplay.png) ![Bonus stage](screenshots/05_bonus_stage.png)

## Features

- **Player 2 on the standard Player 2 panel.** The original game reads the Player 2 port (`$C41007`) only for Player 2's turn in cocktail mode. The hack uses it as an ordinary second control panel, so no hardware changes are needed.
- **Starting and joining.**
  - START2 on the title screen starts a two-player game. Like the original, this costs 2 credits.
  - START2 during a one-player game lets Player 2 join at once, next to Player 1. This costs 1 credit, or nothing on free play.
  - After losing all lives, Player 2 can rejoin the same way. This works like a continue.
- **Player 2 is a full Joe Musashi.** It runs exactly the original player code. It can walk, crouch, jump between floors, throw shurikens, fight at close range, use ninja magic and pick up the power-up from hostages. Each player has their own lives, score, magic and weapon state.
- **Enemies treat both players equally.** Each enemy aims at the nearest player, preferring one on its own floor. Enemy attacks, bullets and kicks can hit either player.
- **Scoring.** Each player scores for the enemies they defeat, including those killed by their shurikens. Extra lives are given for each player's own score.
- **Hostages.** Either player can free a hostage, and the power-up or extra life goes to the player who freed it.
- **Stage exits.** Either player can open the exit door. Both players then play the exit animation, walking off to the right or into the background door, and the stage ends when both have finished.
- **Dying.** While the other player is still alive, a player who loses a life comes back next to their partner, in front of them when there is room. The stage does not restart. If both players are down, the stage restarts from the checkpoint as in the original.
- **Hand-over.** If Player 1 loses their last life while Player 2 is still in the game, Player 2 takes over the main slot and keeps playing. Player 1 can then rejoin with START1 and a credit.
- **Camera.** The camera follows the midpoint between the two players and never scrolls a player off screen. The player in front is stopped at the screen edge instead of pushing the other one.
- **HUD.** Player 1's score and lives are on the left, and Player 2's are on the right, using the score positions of the original alternating mode.
- **Player 2's colours.** Player 2 wears a red suit in every pose. Whatever palette Player 2's sprites use is recoloured at run time into sprite palette 61 or 62. Grey and blue become red, and skin and effects such as the yellow lightning are kept. To free those two palettes, the game's sprite palette cache uses 61 entries instead of 63.
- **Ninja magic.** Magic effects always follow the player who cast them, and enemies killed by magic score for that player.
- **Respawn.** A player who loses a life while the partner is still alive reappears next to the partner, on the same floor and standing on solid ground, with 3 seconds of invulnerability.
- **Close-range attacks.** Kick, punch and sword work for both players.
- **End of stage.** Both players get the time bonus and the no-magic and no-shuriken bonuses.
- **Weapons.** Each player has their own four shurikens in flight.
- **Camera.** It follows the midpoint of both players, horizontally and vertically, and never pushes anyone off screen. If the players are too far apart to fit, it stays still. If Player 1 is down, Player 2 still moves it.
- **Ninja magic.** It freezes the other player as well as the enemies. The copies it creates keep the caster's colours, and both players darken with the magic flash.
- **Between stages.** Either player's button skips the wait and the mission screen, including the first one after START2.
- **Music.** When one player dies while the other is still standing, the stage music keeps playing and the normal hit sound replaces the death tune. The music only stops, as in the original, when nobody is left standing.
- **Bonus stage for two.** In the shuriken bonus stage both players throw at once. Player 1's hands start on the left, and Player 2's hands, with a red sleeve, start on the right. Each player can have up to four shurikens in flight. Each player scores for their own hits, and a counter under each player's lives shows how many ninjas they have hit. If the stage is cleared, the extra life goes to the player who hit more ninjas, or to both on a tie. If they fail, nobody gets it.

With one player, the game behaves exactly like the original. This was checked with automated comparisons of the whole work RAM against the original program.

## Inputs (MAME/HBMAME)

| Bit | SERVICE (`$C41001`) | P1 (`$C41003`) | P2 (`$C41007`) |
|---|---|---|---|
| 0x01 | Coin 1 | Button 3 (magic) | Button 3 (magic) |
| 0x02 | Coin 2 | Button 1 (attack) | Button 1 (attack) |
| 0x04 | Service | Button 2 (jump) | Button 2 (jump) |
| 0x10 | Start 1 | Down | Down |
| 0x20 | Start 2 | Up | Up |
| 0x40 | – | Right | Right |
| 0x80 | – | Left | Left |

The ready-to-paste driver code is in `driver/shinobi2p_segas16a.cpp`. It contains `INPUT_PORTS_START( shinobi2p )`, `ROM_START( shinobi2p )` and the `GAME` line. It uses the same machine and init as `shinobi` (`system16a`, `init_generic`). The only input change is that the P2 port is declared as `PORT_PLAYER(2)` instead of `PORT_COCKTAIL`.

## Files

| Path | Contents |
|---|---|
| `roms/shinobi2p.zip` | The four patched program ROMs |
| `patches/*.ips` | IPS patches against `shinobi`'s `epr-12010.43`, `epr-12008.26`, `epr-12011.42` and `epr-12009.25` |
| `make_shinobi2p.py` | Builds `shinobi2p.zip` from a `shinobi` set and checks every CRC (Python 3, no dependencies) |
| `driver/shinobi2p_segas16a.cpp` | Input ports, ROM definition and GAME line for the HBMAME `segas16a` hack driver |
| `source/` | Full 68000 assembly source of the hack, plus the small assembler and patch script used to build it |
| `screenshots/` | Gameplay screenshots |

### ROM information

| File | Size | CRC32 | SHA1 |
|---|---|---|---|
| `sh2p_12010.43` | 0x10000 | `dc306b33` | `6674c9746993d094837a1c8c28ee3f157f07ee8c` |
| `sh2p_12008.26` | 0x10000 | `88931292` | `d74f5b114b38ab8f401be3af045c4678a4bca129` |
| `sh2p_12011.42` | 0x10000 | `16f44c9e` | `8a1f34a33a8ba20106f50812024d9acd417e4ecb` |
| `sh2p_12009.25` | 0x10000 | `70a83d2a` | `d8b7dca5560adb15c6fc97cda0dc9841e03a25d4` |

Building the ROMs yourself:

```
python make_shinobi2p.py shinobi.zip
```

## Rebuilding from source

The new code is in the free area of the program ROM, starting at `$39100`. The area from `$39098` to `$3FBFF` is unused in the original. The original code only gets short hooks, mostly `jsr`/`jmp`. `source/aplicar_parche.py` checks that the new code only lands on free (`$FF`) bytes, and it lists every hook into the original code.

```
python make_shinobi2p.py --program shinobi.zip                 (writes programa_68000.bin)
cd source
python asm68k.py hack2j.s hack2j.srec hack2j.lst              (or: vasmm68k_mot -Fsrec -s28 -no-opt -o hack2j.srec hack2j.s)
python aplicar_parche.py                                       (expects ../programa_68000.bin, writes ../programa_modificado.bin)
```

`asm68k.py` is a small 68000 assembler written for this hack. It uses Motorola syntax compatible with vasm. As a check, it re-assembles all 7,617 instructions found in the original program and matches the original bytes. `programa_modificado.bin` is the interleaved 256 KB program: `epr-12010.43` gets the even bytes of `$00000-$1FFFF`, `epr-12008.26` the odd bytes, and `epr-12011.42`/`epr-12009.25` the same for `$20000-$3FFFF`. The source comments and script messages are in Spanish.

## Technical notes

- **How Player 2 works.** Player 2 is a second copy of the player object (two object slots, `$C0` bytes) kept at `$FFE800`. Its per-player variables (score, lives, input, magic, weapon) are at `$FFE8C0`, in the same layout as the game's player block at `$FFD740`. Every frame, after the normal object pass, both are swapped into `$C000`/`$D740`, the original player routines run, and the swap is undone. The original player code uses absolute addresses and runs unchanged for Player 2.
- **Enemy targeting.** Hooks in the object loop and the attack-collision routine handle the enemies. While an enemy that aims at Player 2 runs, the ~20 player fields the rest of the game reads (position, floor, state, hit box) are swapped. Attack checks against the player always test both players.
- **Sprites.** Player 2 uses sprite indices 62 and 63, which the original never assigns, and sprite palettes 61 and 62.
- **Object owners.** Objects created by the player code (weapons, magic) are tagged with their owner, and always aim at that player.
- **RAM.** The hack uses `$FFE800-$FFEB9F`. The original never writes `$FFE504-$FFEC1F`, which was checked by playing every stage of all five missions. The game's screen-transition buffer ends at `$FFE503`.
- **CPU time.** In busy scenes with both players the main loop still has about 30% idle time.

## Known limitations

- **Hit pause.** When either player is hit, the original 16-frame hit pause freezes the whole screen, as it does for Player 1.
- **Testing.** The hack was checked with automated tests on a small System 16A emulator derived from MAME's source. These covered all stages for RAM safety, plus missions 1 and 2, the bonus stage, deaths, hand-over, joining, continues and both kinds of stage exit. Later missions and the bosses have had less play-testing.

## Credits

- Hack: **pakoman**
- Shinobi © 1987 Sega
- Thanks to the MAME team. The System 16A emulation in MAME was the reference for the test emulator.
