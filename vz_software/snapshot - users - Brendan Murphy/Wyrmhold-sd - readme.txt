WYRMHOLD
An animated quick-time adventure for the Dick Smith VZ300 / VZ200 · tech demo v0.5 · Vibed by BPM 2026
The great wyrm has stolen the Sunstone, the light of the kingdom, and the princess who followed it into the mountains has not returned. One young hero with a red cape walks the moonlit road to its castle.
WYRMHOLD plays like the animated laserdisc adventures of the 1980s: you watch a hand-drawn cartoon, and at each moment of danger you have a second or two to make the right move. Every frame and every sound is streamed off an SD card while you play, on a 1980s 8-bit computer with a 3.5 MHz Z80 and a Motorola 6847 video chip. It is our own story, cast, art, lettering and score.
Wolves, a skeleton at the gate, a crushing hall, a haunted armoury, a goblin with a ruby, a treasure chest with teeth, a spectral knight, a poisoned fountain, a princess behind an enchanted barrier, a crumbling bridge over a glowing abyss, gargoyles, and the wyrm itself, asleep on its hoard. 14 scenes, five treasures that change what you can do, three lives, and about six minutes of film.
Hardware: a VZ300 or VZ200 with BennVenn's SD + 128K expansion. Runs from VZ-DECK or VZDOS, on any size of card. Keyboard, or a joystick if one is fitted.
Tech specs
Video
Full-screen hi-res 128×64 in 4 colours at 25 frames a second, every frame a fresh picture: 2 KB a frame, streamed.
The pictures were rendered by our own tools in Python, drawn for the 6847's own 128×64 grid and 4 colours rather than scaled down: a small 3D stage for cameras that crane, track and swing around the hero, painted sets, a posable cast, and dithered light.
Any camera angle: over the shoulder, from below a leap, straight down into the abyss, close-ups that lip-sync to the voice.
Stylised lettering throughout (chiselled gilt display capitals, a storybook face), drawn at the native resolution.
Sound
About 31,000 samples a second through the VZ's 3-level speaker latch, while the video plays: an original orchestral score, ambiences, effects and narrated and spoken lines. The sound is quantised by a search that knows when every speaker write happens and pushes the rounding noise away from where ears are keenest.
Streaming
One SD card read is opened per clip and never paused. A 15 KB cycle-exact kernel clocks in every byte of the file at a fixed T-state: picture data, sound, and two control bytes for every line of the TV picture that go straight to the video and speaker latch. 7 sectors (3.5 KB) every 1/25 second: about 90 KB a second off the card.
The kernel waits for field sync at every field, so it stays in step on real machines whose TV field is a few lines shorter than the book says. All screen writes happen in the blanking: no snow.
The card must deliver each sector within about 0.3 ms; the kernel polls for it and carries on if it is late.
The game
81 clips, 9,086 frames, 32.7 MB. A branching player cuts between clips the moment you move: it stops the card read, seeks to the next clip and is streaming again within a few TV fields.
Move signs: a badge appears where the move points, before the moment comes. When it throbs, act before its bar runs out. Each clip shows only the moves that count in it.
Treasures change the story: holding the sword, shield, ruby, key or the princess's blessing plays other clips.
An attract sequence: the tale, how to play, the treasures, the controls and extracts from the adventure.
The card
The player finds its file's pieces on the card itself, following the FAT32 (or FAT16) chain, up to 600 pieces.
Big cards: VZDOS keeps only 24 bits of a sector number, so files more than 8 GB into a card load wrong. WYRMHOLD.VZ is one 500-byte sector that the DOS always loads right; it finds the data file's full position on the card itself and loads the player out of it.
Controls
Keys Joystick
Up Q or . up
Down A down
Left M left
Right , right
Fire / start SPACE or RETURN fire
Running it
Copy the WYRMHOLD folder (WYRMHOLD.VZ and WYRMHLD1.DAT, both in the same folder) to the SD card and run WYRMHOLD.VZ from VZ-DECK or VZDOS. If the loading page shows a problem, its bottom line (FAT32  SPC 0040  PIECES 0001) says what the card is like.
Tested in the VZonPC emulator (every path through the story, every death, the attract loop, fragmented and big cards, the VZ200, TV fields from 70,500 to 71,364 T) and on a real VZ300 with a BennVenn SD card. 
