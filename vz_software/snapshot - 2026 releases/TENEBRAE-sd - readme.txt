TENEBRAE
A castle that turns over, for the Dick Smith VZ300
VIBED BY BPM 2026 · version 1.8
TENEBRAE showcase
Fifteen candles. Twelve guardians. One bell.
The lord of the castle would not die. He lit fifteen candles, and while one of them burns, his court lives. The last one he lit for Ilse Varr, who rang the bell. Nobody asked her. She died, as people do. Her candle did not.
A hundred years on, the bell has rung, and Ilse is awake. Run, climb and cut your way through ten wings, put the candles out, and when you can't go any further, ring the great bell: the whole castle turns over, and you land on what used to be the ceiling.
It's a big exploring game on a very small computer: about 650 screens each way up, scrolling in every direction, with no loading screens and guardians that fill the picture. Around it runs a film: the camera skims the sea to the castle, falls down the great stair, and stops at a coffin lid that has begun to move.
The Organist In the turned Clock Tower
The Gargoyle Ring the bell, and it turns over
The Last Waltz In front of the moon
New in 1.8: the films
The story and all three endings, and the opening around its guardians, have been drawn again from scratch, as solid, moonlit scenes with a camera that flies through them. They fill the screen above the caption line, at 25 pictures a second, with six-voice music.
A castle without a lord All the way down, it is heard
Ilse Varr has lain here long The lord and his fifteen candles
Put the last candle out, let it burn, or carry it away. Each choice has an ending of its own, about a minute long, with its own music and a last scene that keeps moving for as long as you care to look. There are no pictures of them here: they're worth playing for.
The ten wings
Who lives there Who keeps a candle there
The Keep skeletons, bats, guards with lances, choirboys The Organist, the Portrait and the Index
The Clock Tower cuckoos, falling weights, rolling wheels The Escapement
The Ballroom dancers who don't see you, footmen, mirrors that do The Last Waltz
The Theatre puppets, limelights, a tragedian The Prompter
The Glasshouse bees, creepers, mandrakes, toadstools The Gardener's Wife
The Catacombs skulls, spiders, sextons, hands The Ossuary
The Cistern crabs, divers, eels; under water one way up, dry the other The Drowned
The Kitchens rats, cleavers, scullions, pepper The Cook
The Outer Wall archers, ravens, cannonballs, the wind The Gargoyle
The Throne courtiers, crowns, jesters The Lord
Features
The castle turns over. Ring any of six bells and everything is upside down: other rooms are in reach and its creatures lie in wait in other places, in other colours, to another tune
Fifty kinds of creature, five to a wing, each with its own way of moving and its own weak moment
Twelve guardians as big as the screen, each with attacks you can learn, and every one of them can be dodged
Three weapons: a sabre, a pike and a censer heavy enough for cracked walls
Find your other shapes: a second jump, a moth that flies, smoke that goes through bars, and a hound that runs under the thorns
The Librarian, an owl who sells whetstones, a coat, a chart and gossip, and takes candle wax
Coffins heal you and save the game to the SD card. Beat the Organist, and you can fly from one you've used to any other
A map of every wing, and of the whole castle on one screen, both ways up: explore all 200%
Three endings, each a film of its own. One has to be earned
Over seven minutes of film, with music and effects from the VZ's own speaker
Attract sequence of four and a half minutes: the opening film, the story, the game played, the guardians, the shapes and a tour of the castle
Joystick or keyboard, and sound from the speaker, the cassette socket or both
Tech specs
Machine Dick Smith VZ300 (VTech Laser 310), Z80A at 3.55 MHz, PAL
Required BennVenn SD loader with 128K SRAM. A joystick is optional
Display Standard MC6847, 128 × 64 bitmap, 4 colours, both colour sets. No hardware mods
Speed 25 pictures a second. In rough random play in 48 places all over the castle, 92% of the pictures were on time
The castle Ten wings of 1024 × 384 dots, painted twice: once standing, once turned. 4096 × 1152 dots each way up
Scrolling All directions. The land comes off the SD card while you run, in the gaps between pictures. Walking from one wing into the next takes 0.06 seconds
Moving scenery Every wall is painted four times, each a little different. When the card has nothing more urgent to do, visible pieces are swapped: clouds, cogs, banners, eyes in portraits
Guardians 19 MB of film, streamed behind the live fight. She, her weapon and the attacks' reach are the Z80's business
Films About 10,600 pictures, over seven minutes, 55 of the 56 picture rows, 25 a second at about 50 KB a second, while the same loop plays the sound. The new scenes were modelled, lit and drawn in advance on a PC; the VZ streams them
Film sound The speaker is set about 19,000 times a second, to one of three levels. Six voices of narrow pulses, tuned and timed to miss each other. The cassette socket has a stream of its own
Music in the game A tune for every wing, and another when it's turned over
SD card The game reads the card itself with multi-block reads, FAT16 or FAT32, broken-up files too
Saving Two copies, written in turn inside the game's own data file, so a power cut can't cost you both. The card's directory and FAT are never written
Code 100% Z80 assembly, about 17,000 lines, plus about 6,800 lines of Python that paint, film and score the game
Files TENEBRAE.VZ (502 bytes, the starter) and TENEBRAE.DAT (54 MB, everything else). The download is 11 MB
Testing A program proves that the game can be finished, whatever order you find things in, and that nobody can be trapped. Another plays it from beginning to end with keys alone, not very well: about half an hour and a handful of deaths. It knows the way. You'll need longer
RAM used
62 KB, including video RAM.
Where What Bytes
$4000–$67FF, bank 1 The engine, how this wing's creatures think, and the picture being made 10,240
$7000–$77FF Video RAM 2,048
$7800–$7FFF Variables, the card reader's generated code and the stack 2,048
$8000–$B7FF Generated drawing code, and the game 14,336
$B800–$FFFF Drawings, the solid ground (or the fight, the map, the film player), creatures, her weapon, and where the file lies on the card 18,432
$C000–$FFFF, second bank The scrolling canvases 16,384
VZDOS isn't needed once the game has started.
Play it
Unpack release/TENEBRAE-sd.zip, copy TENEBRAE.VZ and TENEBRAE.DAT into one folder on the SD card and run TENEBRAE.VZ.
Keys Joystick 1
Run M , left, right
Jump SPACE button 2
Strike S fire
Climb, go in / duck Q / A up / down
Change weapon W up + fire
Map E, or Q at a coffin up at a coffin
A guard with a lance? Duck, and strike when the lance is on the floor. And if you fall into the Catacombs early: hold Q under the chain.
Updating? The saved game lives inside TENEBRAE.DAT, so a new copy starts afresh.
Real hardware: version 1.8 has been tested on a real VZ300.
Photosensitivity: the colours of the whole screen flip when you're hit and when the castle turns over, and the films have some flashes.
An original game, with its own castle, cast and story. The pictures were captured in VZonPC. Most of the gameplay comes from one complete run by the test player, with keys alone and no cheats; the map, coffin-to-coffin and hound pictures were set up for the camera. The game drew everything you see.
All the pictures
Attract sequence




TENEBRAE ???
A castle that turns over, for the Dick Smith VZ300
VIBED BY BPM 2026
Fifteen candles. Twelve guardians. One bell.
The lord of the castle would not die. He lit fifteen candles, and while one of them burns, his court lives. The last one he lit for Ilse Varr, who rang the bell. Nobody asked her.
Now she's awake. Run, climb and cut your way through ten wings, put the candles out, and when you can't go any further, ring the great bell: the whole castle turns over, and you land on what used to be the ceiling.
?? FEATURES
? About 650 screens each way up, scrolling in every direction, no loading screens
? Fifty kinds of creature, and twelve guardians as big as the screen
? Sabre, pike and censer
? Become a moth, smoke or a hound
? An owl who sells whetstones and gossip
? Coffins that save your game, and fly you to each other
? Three endings, one of which has to be earned
? Over seven minutes of film, with six-voice music from the VZ's own speaker
? Joystick or keyboard
?? TECH SPECS
? Dick Smith VZ300, Z80A at 3.55 MHz, with a BennVenn SD loader and 128K SRAM
? Standard MC6847 display: 128 × 64, 4 colours, no hardware mods
? 25 pictures a second, the castle streamed off the SD card as you run
? 19 MB of guardians, streamed behind the live fights
? Film sound: three speaker levels, set about 19,000 times a second
? 62 KB of RAM, including video RAM
? 100% Z80 assembly, about 17,000 lines
? Two files, 54 MB (an 11 MB download)
Version 1.8 has been tested on a real VZ300.
?? The whole screen changes colour when you're hit and when the castle turns, and the films have some flashes.



https://github.com/imbrendenmurphy-dev/VZ300-and-MIcrobee-games/tree/main/Tenebrae




