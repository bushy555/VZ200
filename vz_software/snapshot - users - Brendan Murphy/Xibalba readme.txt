# XIBALBA — Lost Gold of the Underworld
A jungle treasure hunt for the VTech/Dick Smith **VZ200 and VZ300** (with the BennVenn
128KB SD expansion). Vibed by BPM 2026.
Rio Kane has 25 minutes (20 in a hard game) to recover 32 treasures strewn along a jungle trail 256 screens long that
comes back round to where it starts. Crocodiles, cobras, rolling logs, fires, shifting tar and swamp, poison frogs and holes in the path stand in the way, with scorpions and bats in the tunnel below.
## Loading
The game is three files, and all go in the same folder on the SD card:
- `release/XIBALBA.VZ`: the program ($8000-$ECE7). Load it the usual way for a machine-code .VZ file.
- `release/XIBDATA.DAT`: the scenery, world map, title picture and ending scene (10 KB). The game reads it
  at start-up into the 128K's second bank of DOS RAM, and keeps that bank at $4000-$67FF while it runs.
- `release/XIBSCORE.DAT`: the high scores (512 bytes). **When you update the game, keep the copy already on
  your card**, or your scores go back to the ones the game comes with.
In VZonPC, open or drop `XIBALBA.VZ` with the two `.DAT` files beside it.
If there is no RAM at $F000-$FFFF the game says so and stops. If `XIBDATA.DAT` is missing, or comes
from a different build than the program, it says that instead. Always copy those two together. Without `XIBSCORE.DAT` the
game plays as usual, but scores last only until you switch off.
Loading and saving are tested in VZonPC (from a cold boot of the real VZDOS 2.32), and the saved scores have
survived a power-off on a real BennVenn card (12 December 2026).
## Controls
| Key | Joystick | Action |
| --- | --- | --- |
| O / Z | left | walk left |
| P / X | right | walk right |
| Q | up | climb up, grab a ladder |
| A | down | climb down |
| SPACE / M | fire | jump; release a vine |
| RETURN | | pause and show the map (RETURN or fire resumes, CTRL quits) |
| O / P (title screen) | left / right | easy or hard game |
| S (title screen) | | sound on/off |
Either joystick works.
## Play
- The trail runs both ways and joins up: go left or right from the start. The hazards get
  thicker towards the far side of the loop, and logs always roll to the left.
- Under the whole trail runs a tunnel. Walking across one tunnel screen moves you **three**
  screens along the trail, so tunnels save a lot of time. Brick walls block some of them. Treasure
  lies only up on the trail, so diving underground can take you straight past it.
- Treasures come in clusters, with emptier stretches between, and a clear tunnel runs under most
  of each empty stretch. The build's `build/preview_world.png` shows the whole trail: those through tunnels are
  underlined in pink (a spoiler). By the generator's estimate a clean lap takes about 15 minutes
  on the surface and about 10 with the best tunnels.
- The pause map shows the trail as eight strips of 32 screens, starting at the top left. Screens
  you've been to are green, red where you left a treasure behind. Marks under the yellow path show
  ladders (yellow) and tunnel walls (red) you've come across. The screen you're on blinks.
- Jump onto a swinging vine to cross water, tar and swamp; press fire to let go.
- Crocodile heads are safe to stand on while their jaws are shut.
- Holes in the path drop you into the tunnel. The fall is safe and there's always a ladder there.
- You have three hearts (one in a hard game), shown in red next to your score. Fires, cobras, scorpions and frogs cost a
  heart and knock you back; you flash, and can't be hurt again, for a moment. Lose the last heart
  and you lose a life. Water, tar, swamp and crocodile jaws
  cost a heart too, and throw you back to the last firm ground you stood on. Let go of left / right before you set
  off again: a key still held down is ignored, so you can't run straight back in.
- Rolling logs and bats only cost 100 points.
- Mangoes, bananas and papayas each give one heart back, or 500 points if you have them all. Each
  can be eaten once. There are 36 in an easy game (22 of them in the tunnel) and 24 in a hard one.
- You start with 3 lives and get another every 20,000 points (up to 6). Lose one and you come
  back where you entered the screen, with all your hearts.
- A red arrow beside a ladder points the way its tunnel leads to another ladder. A ladder with no
  arrow leads nowhere.
- Easy: 3 hearts, 25 minutes, more fruit. Hard: 1 heart, 20 minutes. Each has its own table of
  five high scores. Make the table and you pick three initials (left / right changes the letter, fire takes it);
  then it's saved on the card.
- Treasures (gold, silver, rings, money bags, idols, masks, crowns, chalices, gems and jaguar
  figures) are worth 2,000-8,000 points. Every eighth one plays a little tune
  and gives all your hearts back.
- Find all 32 and Rio dances by the temple among the gold while your time bonus counts up.
- A warning plays when 3 minutes are left and again at 1.
- Leave the title screen alone and it goes round a demo, the instructions and the high scores.
  There are three demos in turn: the jungle and the tunnel, then the lake, ruins and sunset, then the night, volcano
  and highlands.
## Scenery
The trail has seven kinds of scenery, in stretches of 16 screens (`tools/scenes.py`): the jungle at the start,
then, going right, a lake, ruins and the sunset. Going left there are snowy highlands, a volcano and the night, which
meets the sunset on the far side. Hills, pyramids and clouds slide by at their own speeds. It's all behind the
action: nothing there can be touched.
## Saving
`XIBSCORE.DAT` is already on the card, and the game only writes over its one sector, after checking that it
starts with `XIBHIGH1` and that the DOS has VZDOS 2.32's sector writer at `$568C` (as Argosy does). It reads it
back to make sure. The card's directory and FAT are never written. The game's picture buffers cover the DOS's work
area, so `src/card.asm` keeps a copy of that in the other upper bank and runs the DOS there.
## Building
Run `py tools/build.py`. It generates the art, sound and world tables in `build/gen/` and
assembles `src/main.asm` into `build/XIBALBA.VZ` and `build/XIBDATA.DAT`. Code and sprites
stay in main memory; everything after `org BANK` in `main.asm` goes into the data file. A build
stamp at the start of the data file must match the program's. You need Python 3 with Pillow.
`tools/` contains the generators (art.py and gfx.py for sprites, bg.py for scenery, tables.py
for sound and vine tables, title.py, ending.py, world.py, and demo.py for the attract-mode
inputs), plus zasm and mkvz.
## Testing
Everything was tested with the shared emulator's headless runner, `..\VZonPC\vzemu.exe`: a visit to all 256
screens, a walk into every fixed pit from both sides, saving through the real VZDOS, and random-input runs of 30,000 frames
on both the VZ200 and VZ300, with no crashes and no screen snow at a steady 50 frames a second.
`py tools/showcase.py` remakes the pictures and GIF in `showcase/` (after a build). See less






XIBALBA
LOST GOLD OF THE UNDERWORLD, A JUNGLE TREASURE HUNT FOR THE DICK SMITH VZ300 AND VZ200
Vibed by BPM 2026
One explorer. 32 treasures. 256 screens of jungle that would rather he left.
Rio Kane has 25 minutes to strip a lost trail of its gold. Swing over the swamp. Hop across the crocodiles while their mouths are shut. Duck down a ladder and cut through the tunnel: each screen underground carries you three along the trail, unless there's a brick wall in the way.
The trail runs both ways and joins up at the far end. Go right for the lake, the ruins and the sunset. Go left for the snowy highlands and a smoking volcano. Either way you end up walking into the night.
It's a run-jump-and-swing game in the early-'80s console style, with one kindness: fall in the water and it costs you a heart, not your life. You come flying back out to dry land, a little wiser.
FEATURES
A 256-screen loop with a tunnel under all of it, and red signposts at the ladders that lead somewhere
Seven kinds of scenery: jungle, lake, ruins, sunset, night, volcano and highlands, with hills, pyramids and clouds that slide past at their own speeds
32 treasures to find, from money bags to jaguar idols, worth 2,000 to 8,000 points each
Vines, crocodiles, cobras, fires, rolling logs, poison frogs, scorpions, bats, and swamps that open and close
Three hearts, with mangoes, bananas and papayas to mend them
Pits throw you back to firm ground for the price of a heart. Keep holding the key and you still won't run straight back in
A lively hero: he teeters on edges, checks his watch, taps his foot, and hops when he finds gold
A pause map showing where you've been, the treasure you left behind, and the ladders and walls you've met
Easy and hard games, each with its own top five
High scores with initials, saved to the SD card
An ending at the temple, if you find the lot
Attract sequence: title, three different demos, instructions and the high scores
Keyboard or joystick
TECH SPECS
Machine
Dick Smith VZ300 (VTech Laser 310) or VZ200, Z80 at 3.55 / 3.58 MHz, PAL
Required
BennVenn SD loader with the 128K RAM expansion. VZDOS 2.32 to save scores
Display
Standard MC6847, 128 × 64 pixels in 4 colours. No hardware mods
Speed
50 frames a second, every field of the PAL picture. Over 99% of frames were on time in the tests. Changing screens takes 4 or 5
Drawing
Two pictures in RAM, the clean scene and the one with sprites. Only the parts that changed are copied to video RAM, between field sync and the top of the picture, so there's no tearing and no snow
Sprites
92 drawings, masked, each stored at four pixel positions so they move one pixel at a time
World
256 screens packed into 2.7 KB. The map was generated on a PC, which also checked that the ladders and tunnels lead where they should
Scenery
Each scene is a short drawing list. The far shapes are 1 bit a pixel, coloured and dithered as they're drawn, and shifted for each screen to make the parallax
Sound
One-bit speaker. Effects, noise and tunes play in the time spent waiting for the picture
Saving
Writes over one 512-byte sector of a file that's already on the card, after checking it's the right one, then reads it back. The card's directory and FAT are never written
Code
100% Z80 assembly, about 7,400 lines, with 3,200 lines of Python for the art, sound, world and build
Files
XIBALBA.VZ 27.2 KB, XIBDATA.DAT 10 KB, XIBSCORE.DAT 512 bytes
Controls
Keyboard, or either joystick
Testing
All 256 screens, all 75 fixed pits from both sides, and over an hour of random play on both machines in VZonPC. Score saving is confirmed on real hardware, through a power-off
RAM USED
About 50 KB in all, plus the VZ's 2 KB of video RAM.
WhereBytesWhat's there
$4000–$67FF, DOS RAM bank 1
10,213
Scenery art, the world map, title picture, ending and demos, loaded from XIBDATA.DAT
$7800–$7FFF
2,048
Variables, the current screen's layout and the stack
$8000–$ECE7
27,880
Code, sprites, sound and the high-score tables
$EE00–$EFFF
512
Tables that turn scenery bits into colour masks
$F000–$FFFF
4,096
The clean picture and the working picture
$E000–$E7FF and $F000–$FFFF, the other upper bank
6,144
A copy of the DOS's work area, so it can still run when you save, and room to swap the variables
PLAY IT
Copy XIBALBA.VZ, XIBDATA.DAT and XIBSCORE.DAT from release/ into one folder on the SD card and start XIBALBA.VZ. On the title screen, left or right picks easy or hard, and fire starts. O / P run, Q / A climb, SPACE jumps and lets go of a vine, RETURN shows the map. The README has the rest.
Updating? Keep the XIBSCORE.DAT already on your card: it holds your scores.
The pictures were captured from the running game in VZonPC. Scenes were set up by jumping to a screen, with the score and treasure count filled in to suit.

