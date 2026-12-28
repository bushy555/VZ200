HALCYON: THE LONG EBB
A SEA TO SAIL AND AN EBB TO WALK, FOR THE DICK SMITH VZ300 AND VZ200
VIBED BY BPM 2026 · version 1.0
The moon is tied to the sea. Somebody is untying it.
Five knots, in five drowned places, hold the tides in order. Your grandad went to look why they are coming loose. His hat came back.
Now there is only you: Merrin, with a small red boat, a kingfisher called Tuppence and a conch that smells of Grandad and fish. Blow it and the sea goes out: reefs become roads, wrecks lie dry, caves stand open. Blow it again and it comes back, and floats you where you could not walk.
It's a big seafaring adventure on a 3.5 MHz computer with four colours. Sail to 25 places, whichever way the wind blows. Tie five knots under five islands. Then the sea goes out altogether, and you walk across the bottom of the world you have been sailing over.
THE SEA
Hold SPACE to haul in the sail. Curls in the wind are gusts: ride through one after another and you fly. Let go just as a swell lifts you, and you leap. A whale may come by. At night the music falls away, and once you have lit it, your own lighthouse flashes over the horizon: two flashes and a rest. That way is home.
FIVE DROWNED DUNGEONS
Below itWhat you findWhat it does
Tamber
The Drowned Stair
The hook
Pulls you across to a post
Whistle Rock
The Pipes
The sailcloth
Flies you, wherever the ground breathes
Gloam
The Lamp Works
The lantern
Burns brambles, and shows you the way
Perpetua, a stranded liner
The Hold
The anchor
Lets you walk on the sea bed
Cinder
The Kiln
The Halcyon song
Holds everything still
Each has a guardian who can't be hurt until you find out why. The game tells you when to strike, and if you lose, it tells you what you missed.
FEATURES
Two tides everywhere. Every island is painted for high and low water, by day and by night, and the dungeons have two faces of their own
The conch. Its songs turn the tide, change day and night, take you home, or hold the world still. The rings of the song spread out over the picture, and the new sea arrives inside them
A sea with weather: wind that shifts, gusts to chain, swells to leap, barrels to pick up, and curls that show you how to tack
Tuppence the kingfisher flies ahead to wherever you set your course
Grandad's map, which fills in with blue sea as you explore, and the whole world to look over from the lighthouse once its lamp is lit
Fishing from the shore or the boat, by day or night: seven things to catch and one Baron
People with something to say: a post office with a letter for you and no pen, two brothers and a pot of soup, seals who sing
Sword, shield and a charged blow all round, crabs to flip, gulls to dodge
Six guardians and two endings: what you do with the last ring is up to you
Nearly nine minutes of film with streamed music: an opening, a landing at every island by day and by night, the lighting of the lamp, and more
Saves by itself to the SD card
Joystick or keyboard, and sound from the speaker, the cassette socket or both
TECH SPECS
Machine
Dick Smith VZ300 or VZ200 (VTech Laser 310, 210), Z80A at about 3.55 MHz, PAL
Required
BennVenn SD loader with 128K SRAM. A joystick is optional
Display
Standard MC6847, 128 × 64 bitmap, 4 colours, both colour sets. No hardware mods
Speed
25 pictures a second
The sea
A world of 25 places. Each is drawn from 32 sides and at 32 distances, about 800 KB apiece, streamed as you sail round it. 25 MB in all
The land
49 areas, islands and rooms, scrolling in every direction. Each has two paintings, the islands four: high and low water, day and night
The conch
Its rings are drawn while it sounds, in the 25 thousandths of a second where the next note is plucked
Films
72 clips, 522 seconds, full screen, 25 pictures a second, straight off the card at about 90 KB a second
Film sound
Two bytes for the speaker in every TV line, 31,000 a second, played by the same loop that streams the picture. Two lead voices of pulses that add up exactly to the speaker's three levels, two quieter ones laid over them, and drums
Sound sockets
The films are on the card three times: for the speaker, for the cassette socket and for both
SD card
The game reads the card itself with multi-block reads, FAT16 or FAT32
Saving
Two copies, written in turn inside the game's own data file, so a power cut can't cost you both. The card's directory and FAT are never written
Code
100% Z80 assembly, about 13,000 lines, plus about 3,600 long lines of Python that paint, film and score the game
Files
HALCYON.VZ (501 bytes, the starter) and HALCYON.DAT (172 MB, everything else). The download is 21 MB
Testing
A program proves that every room can be done and left again. Another plays the whole game with keys alone, from a new game to both endings, with the power cut at every new island: about 47 minutes. It knows the way, you don't. Two clumsier players, slow and forgetful, have to finish it too
RAM USED
64 KB, including video RAM.
WhereWhatBytes
$4000–$5FFF
One of three programs that take turns: the sea, the land, or fishing and maps
8,192
$6000–$67FF
The picture being made
2,048
$7000–$77FF
Video RAM
2,048
$7800–$7FFF
The tune and its player, the state of the game, variables, the card reader's generated code and the stack
2,048
$8000–$B7FF
Generated drawing code, drawings and tables, and what only this place needs: its people, its guardian, its rules
14,336
$B800–$FFFF
On land: words, the solid ground and the painting. At sea: the sky, the nearest islands and where the file lies on the card
18,432
$B800–$FFFF, second bank
On land: Merrin and the painting again, two dots further along, for smooth scrolling. At sea: the water, 16 pictures of it
18,432
While a film runs, its player takes over most of this.
VZDOS isn't needed once the game has started.
PLAY IT
Unpack release/HALCYON-sd.zip, copy HALCYON.VZ and HALCYON.DAT into one folder on the SD card and run HALCYON.VZ. If it says COPY IT AGAIN, the card is too scattered: a freshly formatted one will do.
KeysJoystick 1
Walk, steer
Q A M ,
the stick
Talk, open, board, strike; at sea hold it to sail in
SPACE
fire
On land the conch, at sea the fishing line
RETURN
button 2
Map and book of fish
C
at sea, hold the stick back
Music on, off
T
The conch: RETURN, then up (the tide), down (home), left (day and night) or right (stillness). You learn the songs as you go. Begin by talking to Nan.
Updating? The saved game lives inside HALCYON.DAT, so a new copy starts afresh.
Real hardware: version 1.0 has been tested on a real VZ300. It runs as a VZ200 in the emulator too, but no real VZ200 has tried it yet.
Photosensitivity: the films have quick cuts between colour sets and some brief flashes, and the lighthouse flashes at night.
An original game, with its own sea, cast and story. The pictures were captured in the VZonPC emulator, the gameplay from a complete run by the test player with keys alone. The game drew everything you see.







HALCYON: THE LONG EBB ??
A sea to sail and an ebb to walk, for the Dick Smith VZ300 and VZ200
VIBED BY BPM 2026
The moon is tied to the sea. Somebody is untying it.
Your grandad went to look. His hat came back. Now there is only you: Merrin, with a small red boat, a kingfisher called Tuppence and a conch that smells of Grandad and fish. Blow it and the sea goes out: reefs become roads, wrecks lie dry, caves stand open. Blow it again and it comes back.
Sail to 25 places. Tie five knots under five islands. Then the sea goes out altogether, and you walk.
? FEATURES
? Sail with the wind: chain the gusts, leap off the swells
? Every island painted for high and low water, by day and by night
? Conch songs that turn the tide, bring the night or take you home, with rings spreading over the picture
? Five drowned dungeons: hook, sailcloth, lantern, anchor and one more song
? Six guardians, and two endings
? A lighthouse that flashes over the horizon once you've lit it
? Fishing, a paper map that fills in with sea, seals who sing
? Nearly nine minutes of film with streamed music
? Saves by itself. Joystick or keyboard
?? TECH SPECS
? Dick Smith VZ300 or VZ200, Z80A at about 3.55 MHz, with a BennVenn SD loader and 128K SRAM
? Standard MC6847 display: 128 × 64, 4 colours, no hardware mods
? 25 pictures a second, sea and land streamed off the SD card as you go
? 25 MB of islands seen from the sea: 32 sides, 32 distances
? Film sound: two bytes for the speaker in every TV line, 31,000 a second
? 64 KB of RAM, including video RAM
? 100% Z80 assembly, about 13,000 lines
? Two files, 172 MB (a 21 MB download)
Version 1.0 has been tested on a real VZ300.
?? The films have quick changes of colour and some brief flashes.





How it works
The game never fits in memory, and never tries to. The Z80 code comes off the card too, a piece at a time as it is needed. It isn't streamed continuously, as the pictures and sound of the films are: a piece is read into RAM, then runs from there.
The code comes in three layers:
Three main programs of up to 8 KB take turns at $4000: the sea, the land, and fishing with the maps. To change over, a 468-byte loader goes into the picture buffer at $6000, reads the next program over the old one and jumps to it. The state of the game waits at $7A00 meanwhile
A pack for each of the 49 areas, up to 4 KB at $A800: its people, its creatures, its guardian and its rules. The Bailiff's code is in memory only while you are in his room. The title menu is a pack as well
The film player, 17 KB of code, which loads over the game's drawings and code from $8000 up. The program at $4000 stays, and fetches the rest again when the film ends
Bank switching is a separate thing. The SD loader's RAM has two banks that share the addresses from $B800 up (from $9000 on a VZ200), and port $37 chooses between them. The game keeps only pictures in the second bank, never code. Whatever is in either bank came off the card first.
What the little starter does
HALCYON.VZ is 501 bytes, so that it fits in one 512-byte sector of the card.
VZDOS loads it at $7B00. It asks VZDOS to find HALCYON.DAT
VZDOS keeps only the low 24 bits of the sector number, which reaches 8 GB into a card. The starter works out the missing top byte by reading sectors until one matches
It reads the start-up program (1,705 bytes) from the front of HALCYON.DAT to $8000, by itself, checks its sum and runs it
The start-up program shows LOADING, takes over the memory VZDOS was using, and follows the card's FAT once to list where every piece of the file lies (up to 341 pieces)
It loads the first main program at $4000, checks that it belongs to the same version, and starts it
From then on the game turns a place in the file straight into a sector on the card. It never looks up a file name or the FAT again.
What is in HALCYON.DAT
One file of 167,648 KB, with everything at a fixed place in it. There are no files inside, only sector numbers that the build gave to the code.
What KB
Marker and start-up program 4
The sea program, the loader that swaps programs, and a pattern to find the fastest reliable way to read the card 12
The land program, its drawings, and Merrin 20
Everything anybody says 64
The sea's drawings, sky and water, by day and by night 72
Tunes and their player 16
The 49 area packs 196
Title menu, title picture, saving code and the saved game 10
Fishing and the maps: program, drawings and pictures 72
The film player 20
The view of the world from the lighthouse 200
148 paintings of the land, 32 KB each 4,736
25 places seen from the sea, 992 KB each 24,800
The films, with three soundtracks 137,426
So films are 82% of the file, and all the code together is well under 1%

https://youtu.be/hTfB_3gp130


