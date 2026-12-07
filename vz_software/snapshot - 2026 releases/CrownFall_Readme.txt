 CROWNFALL
### v1.0 · animated battle chess · VIBED BY BPM 2026
Dick Smith VZ300 · BennVenn SD + 128K · Mode 1 (128×64, 4 colours) · all Z80
An original chess game where every capture is fought out. The **Gold Host** and the **Crimson Horde** meet on a field of sixty-four squares: when one piece takes another, the screen cuts to a castle courtyard or an open battlefield and the two fight it out. When a king is checkmated, the crown falls.
The game's name, armies, characters, art and music are all new. The idea it borrows from the genre is animated capture fights.
## Running it
Copy **both files** from `release/` to the SD card: `CROWN.VZ` and `CROWN.DAT`.
Load `CROWN.VZ` like any .VZ. At boot it loads `CROWN.DAT` (24K: the battle code,
fighter art, music, engine tables) into the 128K banks. This takes a few seconds
("MUSTERING THE ARMIES").
If the expansion is missing you get `NEEDS BENNVENN SD + 128K RAM`. If the .DAT file is
missing you get `CAN'T LOAD CROWN.DAT`. If it comes from a different build you get
`CROWN.DAT IS FROM ANOTHER BUILD`.
## Controls
| | Keyboard | Joystick (either) |
|---|---|---|
| Move the cursor | Q A O P (or Z X for left/right) | stick |
| Pick up a piece / put it down | SPACE or M | fire |
| Pause menu | RETURN | |
| Take back a move | U | |
| Hint | H | |
| Battles on / off | B | |
| Music on / off | N | |
Pick up one of your pieces: its legal squares show as dots, and captures show as
frames. Fire on a dotted square to move there. When a pawn is promoted you choose
queen, rook, bishop or knight in the panel.
The **pause menu** has RESUME, UNDO, HINT, SWAP (the computer takes over your army
and you take over its army), FIGHT (battles on/off), MUSIC and RESIGN.
## The menu
- **PLAYERS**: 1 against the computer, or 2 players on one keyboard.
- **YOUR ARMY**: Gold (moves first, board from Gold's side) or Crimson (the board turns round).
- **FOE**: the computer's strength:
  | Level | Name | Search |
  |---|---|---|
  | 1 | SQUIRE | 1 ply + captures, plenty of randomness |
  | 2 | KNIGHT | 2 plies, up to 10 s |
  | 3 | BARON | 3 plies, up to 20 s |
  | 4 | DUKE | 4 plies, up to 35 s |
  | 5 | MONARCH | up to 6 plies, up to 60 s |
  From level 2 up it plays from a 24-line opening book.
- **BATTLES**: the fight scenes on or off.
## The armies
| Piece | Fighter | How it fights |
|---|---|---|
| Pawn | SPEARMAN | marches up and thrusts its spear |
| Knight | KNIGHT | gallops in with a lance |
| Bishop | BISHOP | a mage-priest who hurls holy fire |
| Rook | TOWER | a siege tower on wheels that fires its cannon, and collapses into rubble when it falls |
| Queen | QUEEN | a sorceress who calls down lightning |
| King | KING | swings a greatsword. When he is mated, lightning strikes and his crown bounces away |
The victim flashes, reels back and falls. The fight happens on the castle courtyard for a
light square and on the open field for a dark one. Press fire to skip a fight.
## The board screen
- The board is 8×8 squares of 12×8 pixels. The panel on the right shows each army's name (an arrow marks the side to move), a chess clock for each side, captured pieces as small icons, the status (THINKING, CHECK!) and the last move in long notation (`NG1-F3`, `PE4XD5`, `O-O`, `PE7-E8Q`, `+` check, `#` mate).
- The last move's squares are framed in red. A king in check glows red.
- Pieces slide across the board, and knights hop.
- While the computer thinks, a bar turns by its name and a clock ticks. The music pauses during the search, because the CPU can't play it and think at once.
- The rules are all there: castling, en passant, promotion with a choice of piece, checkmate, stalemate, and draws by threefold repetition, the fifty-move rule or
  insufficient material.
## Attract sequence
1. **The intro**: the story is typed over the battlefield.
2. **The title**: the CROWNFALL logo and crown, the two armies, and the title march  ("Crownfall", D minor, three voices with snare and kick).
3. **The armies**: a page for each piece, with both fighters, the Gold one showing off its  attack, and how the piece moves.
4. **The Hall of Champions**.
5. **A demo game**: the computer plays itself at level 2, with battles, for up to 70  moves. Any key leaves it.
6. The Hall again, then back to the start. Fire on any page goes to the menu.
## The Hall of Champions
Beat the computer by checkmate and your win can enter the roll: harder levels rank first, then fewer moves. Enter three initials with up/down and fire. The roll lasts until the machine is switched off. Nothing is written to the card.
## Music
Nine original tunes for the three-voice pulse player (from Dracula's Castle II, as used in
Override):
| Tune | Where |
|---|---|
| Title march (D minor) | title, menu |
| A quiet lute (A minor) | while you play |
| A brisker march (G minor) | the demo |
| Drums of war | battles |
| Hall theme (F major) | intro, the armies, the Hall |
| Victory fanfare, defeat, draw | the end of a game |
| The crown falls (a slow toll) | checkmate |
There are about 20 sound effects. `screenshots/title_theme.wav` is a recording from the emulator.
## Engine
- **Chess**: 0x88 board, pseudo-legal generator, incremental material and piece-square score, legality tested only for moves that could expose the king (an alignment table), an unrolled attack test. Checked by perft against the standard positions, including Kiwipete to depth 3 (97,862): `py tools/test_perft.py`.
- **Search**: iterative-deepening negamax alpha-beta with quiescence, check extension,
  MVV/LVA and killer ordering, mate scoring, endgame king tables and a mop-up term for winning endgames. The field-sync interrupt (IM 2) counts the time and animates the thinking indicator. About 200 to 400 nodes a second. Tactics test: `py tools/test_search.py`.
- **Display**: everything draws into a 2K buffer in low bank 3. Only changed rows are copied to video RAM, at most 19 rows in each field-sync gap, so there is no snow (the emulator counts none after boot). The music plays in each field's idle time.
- **Sprites**: fighters are posed rigs drawn in Python (`tools/gfx.py`). On the VZ they are drawn at any pixel x, mirrored for the defender, colour-swapped for Crimson and flashed when hit, through 256-byte tables built at boot.
### Memory map (mapping 7 = low bank 3 + upper bank 1)
| Range | Contents |
|---|---|
| $4000-$47FF low 3 | screen buffer |
| $4800-$4FFF low 3 | arena copy |
| $5000-$59FF low 3 | blit tables (mask, reverse, swap, flash, shifts) |
| $5A00-$5CE8 low 3 | battle player |
| $7000-$77FF | video RAM |
| $7C00-$7D7F / $7D80-$7FFF | IM 2 table / stack |
| $8000-$AD99 | main code (CROWN.VZ) |
| $B500-$B5FF | row buffers; $B600-$B7FF SD bounce buffer, then the search's ply frames |
| upper 1 $B800-$BDFF | board, castling masks, piece-square tables, alignment table |
| upper 1 $BE00-$D6FF | move stack, undo stack, game moves, position hashes |
| upper 1 $D700-$D7FF | display board, legal-destination flags |
| upper 1 $D800-$F9xx | front end, songs, glyphs, font, battle timelines, opening book |
| upper 0 $B800-$EE0A | fighter frames (6 × 7), effects, two arenas, logo (mapping 3) |
| upper 0 $F000-$FFFF | DOS (never touched) |
## Verification
**Only run in the emulator so far, not yet on a real VZ300.** Tested with`emu/vzemu.exe` (the harness from Override, with BennVenn banking and DOS traps):
- perft and the tactics tests;
- every attacker's battle and the checkmate scene;
- the menu, a 1-player game, a 2-player Fool's Mate to the result banner, take-back, hint, the pause menu, the Hall of Champions entry;
- a 10-minute attract soak (several demo games with battles) and an 8-minute random-keys soak: no crash, the stack stays above $7FBE, no snow after boot.
**Please check on hardware**: SD loading of `CROWN.DAT`, the music and effects through
the speaker, the joystick, and snow on screen.
