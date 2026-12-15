SKINK and the Sun Mosaic
*An underground exploration and puzzle adventure for the Dick Smith VZ200 and VZ300.*
ViBED by BPM. A conversion of my MZ-700 game of the same name.
Long ago the Sun Mosaic lit the caverns beneath the Sunlit Hollow. Then it shattered into twenty-four pieces and the Gloom crept in: eggs of hungry beasts, restless spirits and creeping mould. Guide Skink the lizard through fourteen linked caverns. Dig through earth, bring rocks crashing down on gloom beasts, lure spirits into their cages, unlock safes, and throw switches that open gates in far-off caverns. Gather every gem and every mosaic piece, and crush every beast, hatched or not. Then the Sun Gatewill open.
The caverns remember everything. A rock you drop stays dropped, a tunnel you dig stays dug, and a gate you open stays open. The rocks follow exact rules, so every puzzle can be thought through. A death puts back only the cavern you are in, and R does the same when you get stuck.
Know the deep by heart? Press **T** on the title for the **time trials**: any of the fourteen caverns on its own, against the clock and a par time.
## Features
- 14 linked caverns, each 30 x 22 tiles, with their own colours. Between them they hold 280 gems, 24 mosaic pieces, 13 eggs and beasts, 3 hidden crowns, 34 transporter ends and 12 switches.
- Scrolling a single pixel at a time, both ways, on a machine that packs four pixels into every byte and has no scrolling hardware.
- Skink, rocks, eggs, beasts and spirits all glide from tile to tile.
- Earth that crumbles as Skink digs, and a thud and a jolt of the screen when a rock lands from a height or crushes a beast.
- Rocks and eggs that fall and roll; eggs that hatch into beasts that
  hunt you; spirits that hug the left-hand wall and turn cages into gems; creeping mould; skulls; keys and safes; secret walls; switches and gates.
- Time trials for all 14 caverns, with par and best times.
- A status screen with a hint for each cavern, a records table with name entry, and an ending.
- An attract mode: title music, a logo that is Skink himself, a scroller,
  the story, a guide to everything in the deep, the records, and a demo.
- Proven completable: a recorded solution plays the whole game to the ending on the real program, and others clear each time trial on its own.
## Technical specifications
| Machine | Dick Smith VZ200 or VZ300 (PAL) with the BennVenn 128K SD expansion |
| Processor | Z80A at 3.5 MHz |
| Display | MC6847, 128 x 64 pixels in 4 colours; 8 x 5 pixel tiles in a 16 x 11 tile view. The cavern and time trial tables use the 32 x 16 text screen |
| Speed | 25 frames and 8.3 game ticks a second; 99.1% of demo frames on time |
| Scrolling | Four copies of the cavern in RAM, each drawn 0-3 pixels along. A scroll step only changes where the copy to the screen reads from |
| Screen updates | Drawn in expansion RAM and copied to video RAM by an unrolled stack blit inside each vertical blank, so there is no snow |
| Graphics | 98 tile looks, pre-shifted 1, 2 and 3 pixels |
| Sound | The 1-bit speaker, from a 16-bit software oscillator: four tunes, and effects |
| Controls | Q / A / O / P, the cursor keys, or either joystick |
| Media | `SKINK.VZ` on the BennVenn's SD card |
| File | 27,110 bytes, loads at $7B00 and starts by itself; nothing more is loaded |
| World data | 14 caverns packed into 3,393 bytes, unpacked into RAM at the start |
| Language | Z80 assembly (sjasmplus); build tools and solver in Python |
### RAM used
The game uses both banks of the BennVenn's DOS RAM and both banks of its
upper RAM.
| Area | Address | Bytes |
|---|---|---|
| Screen buffer; in play the status bar and the canvases' tile records | $4000-$47FF | 2,048 |
| Title scroller strip | $4800-$49FF | 512 |
| Screen copy routine, generated at the start | $4A00-$5710 | 3,345 |
| Snapshot of the current cavern on entry (and a scroller strip) | $5C00-$5EFF | 768 |
| This tick's moves | $5F00-$5FBF | 192 |
| Game state, tile and cavern tables | $6080-$61BF | 320 |
| Stack (reserved) | $61C0-$67FF | 1,600 |
| Variables, records and best times | $7800-$7979 | 378 |
| Program, graphics, music and text | $7B00-$D5C1 | 23,234 |
| The whole world, unpacked (14 x 768) | $D600-$FFFF | 10,752 |
| DOS RAM, 2nd bank: the packed world and the scroll text | $4000-$4F0B | 3,852 |
| DOS RAM, 2nd bank: the shifted tiles | $5000-$6139 | 4,410 |
| Upper RAM, 2nd bank: the four scrolling canvases | $B800-$F4EF | 15,600 |
| Upper RAM, 2nd bank: shift tables | $F500-$FAFF | 1,536 |
| **Total** | | **68,547 (66.9 KB)** |
Video RAM ($7000-$77FF) is not counted. A VZ200 also keeps a second copy of the last 256 bytes of the tile table at $9000, where its upper banks begin.
Played on a real VZ300, and tested in the VZonPC emulator as a VZ200 andas a VZ300. It has not been run on a real VZ200 yet.
