# INTERNATIONAL FISTICUFFS!
### One-on-one fighting for the Dick Smith VZ300
*VIBED BY BPM 2026 · version 1.4*
![INTERNATIONAL FISTICUFFS! showcase](showcase/showcase.gif)
**Eight fighters. Eight countries. One crown.**
A gun shearer from the outback. A rodeo queen with a whip. A Greek who throws goats for practice. Pick one, board the plane, and fight your way round the world through seven rivals and their home crowds. Then the curtain opens on the big top, where a gentleman in a very tall hat has been waiting for you.
It's the arcade fighter the VZ300 never got in the early '90s: big outlined sprites, scrolling arenas, signature moves, throws, combos and finishers. There's an announcer who shouts your name, and an opening film with sound that streams off the SD card.
Lose, and you can try again as many times as you like. Got a friend and a second joystick? Settle it properly.
## The fighters
| | From | Signature moves | Finisher |
|---|---|---|---|
| **Flick** | Australia | Blade Run, Tin Roof | Outback Express |
| **Dusty** | USA | Whip Crack, Ankle Snare | Last Roundup |
| **Nikos** | Greece | Discus, Bull Rush | Olympic Throw |
| **Hana** | Japan | Crane Kick, Swallow Slide | Sakura Storm |
| **Amun** | Egypt | Sun Disc, Cobra Staff | Pharaoh's Curse |
| **Sigrun** | Iceland | Glacier Charge, Geyser | Ragnarok |
| **Lupe** | Mexico | Plancha, Tope Roll | Gran Final |
| **Ravi** | India | Chakram, Monsoon Rise | Monsoon's End |
| **Sable** | the Big Top | Top Hat, Cane Flash | Curtain Call |
## Features
- **Eight playable fighters and a boss,** each with their own look, two signature moves, a finisher, a big portrait (and a battered one), and something to say when they win
- **Nine arenas** that scroll and move, from the Never Never to the Nile by night
- **World tour** for one player: eight fights, an aeroplane between them, three levels, unlimited retries and an ending for every fighter
- **Two-player versus** with instant rematches
- **Real fighting-game rules:** high and low blocking, light and heavy attacks, jump attacks and sweeps, throws you can break, combos, counter hits, first-hit and perfect-round bonuses
- **Easy moves:** every signature move is two buttons together, with or without down
- **Opening film:** 21 seconds at 25 pictures a second, with sound
- **Announcer:** 25 spoken calls, from "Round one" to every fighter's name
- **A theme tune for each country**
- **Attract sequence:** film, title, controls, demonstration fight, and round again
- **Pause at any time** with RETURN
- **Joysticks or keyboard,** with a controls screen and a control test
## Tech specs
| | |
|---|---|
| Machine | Dick Smith VZ300 (PAL), Z80A at 3.55 MHz |
| Required | BennVenn SD loader with 128K SRAM. Two-button joysticks are optional |
| Display | Standard MC6847, 128 × 64 bitmap, 4 colours. Each arena uses one of the VZ's two palettes; the film uses both |
| Fight speed | The fight runs at 25 steps a second. In the emulator's busiest demonstration fight, about 95 in 100 are on time |
| Drawing | Each picture is built in a hidden screen and copied to video RAM at the top of the field, so it doesn't tear |
| Sprites | Outlined fighters drawn by an unrolled masking routine, flipped and recoloured by table. 10 KB of moves and poses for each fighter |
| Arenas | 192 pixels wide (one and a half screens), scrolling, with animated backgrounds |
| Film | 528 pictures of 128 × 56, 25 a second, streamed straight off the card at about 77 KB a second while the same loop plays the sound |
| Film sound | Three speaker levels at about 31 kHz |
| Speech and themes | 34 clips streamed off the card, 27 loudness levels at 22 kHz from a speaker with three positions, by switching it three times in every sample |
| SD card | VZDOS only finds the file. The game then reads the card itself, so large cards work past the 8 GB point where VZDOS goes wrong |
| Computer opponent | Sees you 10, 6 or 4 steps late depending on the level, hits softer on Easy and Normal, then follows habits of its own for each fighter |
| Code | 100% Z80 assembly, about 10,300 lines, plus about 6,300 lines of Python that make the art, film, voices and data |
| Files | FISTICUF.VZ (500 bytes, the starter) and FISTDATA.DAT (2.8 MB, everything else) |
| Testing | 57 automatic checks in VZonPC, including a whole world tour, real VZDOS, and slow, full and scattered SD cards |
## Memory
| Where | What | Bytes |
|---|---|---|
| $4000–$67FF, bank 1 | First fighter | 10,240 |
| $7000–$77FF | Video RAM | 2,048 |
| $7800–$B7FF | Always visible: card reading, interrupt, input, sound, drawing, variables, stack, hidden screen | 16,384 |
| $B800–$FFFF, bank 0 | Arena and its shifted copy, clean view, portraits, film and voice players | 18,432 |
| $B800–$FFFF, bank 1 | Second fighter, drawing tables, and one of two program sections: menus or fight | 18,432 |
| **Total set aside** | | **65,536 (64 KB), including video RAM** |
Fighters, arenas, menus and voices come off the card as they are needed. VZDOS's own bank at $4000 is left alone.
## Play it
Copy **FISTICUF.VZ** and **FISTDATA.DAT** from [release/FISTICUFFS-sd.zip](release/FISTICUFFS-sd.zip) into one folder on the SD card and start FISTICUF.VZ. Any fire button skips the film. **Punch** is FIRE or the F key, **kick** is ARM or the G key, **both together** is your signature move, and holding away blocks. Every move and finisher is in [MOVES.txt](release/MOVES.txt).
**Real hardware:** the game has been played on a real VZ300. Version 1.3 added the controls screen and clearer lettering. The latest changes (no snow on the still screens, the pause words in front, and a varied first demonstration fight) have only been tested in an emulator so far.
**Photosensitivity:** knock-outs flash the whole screen quickly between the two palettes, and the film has bright flashes. The knock-out flashing is left out of the GIF. 
