SILLY SEASON

AN AUSSIE CHRISTMAS DEMO FOR THE DICK SMITH VZ300 / VZ200 · V1.0 · VIBED BY BPM 2026
Christmas Day in the Australian sun, on a 1980s 8-bit computer with a 3.5 MHz Z80 and a Motorola 6847 video chip. Santa goes surfing, six white boomers pull the sleigh, there's a barbie, fireworks over Sydney Harbour, a laughing kookaburra in a Santa hat, and a VZ300 waiting under the tree. Running time about 2 minutes 15 seconds.
It comes in two halves. TINSEL is coded in real time, straight to the metal. The show is 102 seconds of picture and sound streamed off an SD card while you watch, at rates the VZ was never meant to manage.
Hardware: a VZ300 or VZ200 with BennVenn's SD + 128K expansion. Runs from VZ-DECK or VZDOS. Tested on a real VZ300.

TECH SPECS
TINSEL, the real-time part (31 s)
A cycle-exact raster engine: every instruction is timed to the T-state against the TV beam.
All 8 colours at once in the 128×64 graphics mode. The 6847 offers two colour sets of four. TINSEL switches between them in the middle of every scanline, and swings the split back and forth.
Real FLD (flexible line distance): a mode flick in the horizontal blanking makes the 6847 repeat a line, so the scroller bounces without a single byte of screen memory being moved.
Jingle Bells in three voices, mixed inside the same cycle-exact loop (one sample every two scanlines).
The show, streamed from SD (102 s, 8.5 MB)
One SD card read is opened and never closed. Every byte of the file is clocked in at a fixed T-state: pictures, sound, and two control bytes for every line of the TV picture, which go straight into the video latch (colour set, graphics mode and speaker level).
Sound at about 31,000 samples a second through the VZ's 3-level speaker latch. The soundtrack is a medley of public domain carols (Jingle Bells and Deck the Halls) played as reggae, surf, funk and acid, with sleigh bells, a didgeridoo, a kookaburra, fireworks, a sizzling barbie and voices.
Hi-res 128×64 at 25 frames a second, with both colour sets on screen at once (8 colours), chosen line by line.
Semigraphics 64×32 at 50 frames a second: the sunrise, surfing Santa and the kookaburra.
Two screen modes at once, both streamed: for the barbie, the top of the screen is MODE(0) text and semigraphics (a sign with chasing Christmas lights and big scrolling letters) and the bottom is MODE(1) hi-res pictures. The switch happens on line 108, at the T-state where a real VZ300 takes it cleanly.
ASCII vision: a 3D Christmas wreath, tumbling and then flown through, drawn entirely in the 6847's own text characters at 50 frames a second. Each 8×12 cell of the picture becomes the best match of the 128 normal and inverse characters, chosen by tone (with ordered dithering) and then by shape, while bands of green and orange roll down the screen.
Cinema-VZ-ope: letterboxed hi-res at 50 frames a second, with Sydney Harbour fireworks and captions in the black bars.
Colour-set sweeps and bars streamed per line, and glitches where bands of lines flip between text and graphics.
All screen writes happen in the blanking, so there's no "snow" on screen during the show.
Works on cards of any size. VZDOS 2.32 misloads any file stored more than 8 GB into a card. So SILLY.VZ is a single sector, which always loads correctly; it finds its data file and reads the rest itself, with full 32-bit sector numbers.
Everything is made from scratch: the pictures are rendered by a purpose-built encoder, and the music and sound effects are synthesised. The streaming engine is from BPM's VZANITY, and TINSEL's raster engine is from OCTOCHROME.
Warning: flashing colours in places.

https://youtu.be/ihJNTCrFFoU?si=9veCEnzUEgdEmXT5
