V-MAX - now updated!
25 fps hover racing for the Dick Smith VZ300
Vibed by BPM 2026 · version 1.1.5
3.5 MHz. Four colours. 540 km/h. Upside down.
Dive into a neon city, thread a canyon, race under the sea and swing around a burning sun. Fifteen circuits of loops, rolls and long, fast sweepers, with five rivals who remember who hit them. Chase the Bronze, Silver and Gold Cups, and keep one eye on the power gauge.
Every circuit is a film, streamed from the SD card at 25 pictures a second and leaned live as you steer. The Z80 does all the racing in the time that's left.
The attract sequence
Switch on and the show starts: 54 seconds of flying, music and speech, straight from the card. Leave the game alone and it carries on, with a race that drives itself, a lesson in how to race, the records and a word from each of the pilots.
Features
Three championships of five rounds: Bronze, Silver and Gold, with points, standings and a podium
Fifteen circuits:
Bronze: Sunset Coast, Neon City, Sky Ribbon, Moon Harbour, Orbit One
Silver: Red Canyon, Deep Blue, Polar Run, Glass Dunes, Data Core
Gold: Steel Works, Lost Temple, Solar Ring, Inferno, Nova Gate
Loops, rolls, tunnels, humps and banked bends, plus wide, smooth circuits that are all about boost pads and power bars
Six pilots, each with their own craft and strengths
Turbo, slipstreaming and a power gauge to manage, with a recharge lane on every lap
Rivalries: bump someone in a championship and they'll come looking for you
Three levels: Novice, Pro and Elite
Time trials against a ghost of your own best lap
Three streamed films with music, speech and effects: the opening, how to race, and the pilots
Saves to the SD card: records with initials, ghosts, your pilot, your level and the cups you've won
Music on the title and standings, and engine, passing and tunnel sounds in the race
Plays itself if you leave it alone, on every circuit in turn
Keyboard or joystick
Tech specs
Machine Dick Smith VZ300 (VTech Laser 310) or VZ200, Z80 at 3.55 MHz, PAL
Required BennVenn SD loader with the 128K RAM expansion
Display Standard MC6847, 128 × 64 pixels in 4 colours, in both colour sets. No hardware mods
Speed 25 pictures a second. About 93 to 99% of race pictures arrive on time
Streaming 2 KB a picture, about 50 KB a second in a race and 90 KB a second in the films, read from the card over SPI by the Z80
Circuits 42,200 pre-rendered pictures, from 1,400 to 4,000 a lap
On the card 101 MB: fifteen circuits, the pilots' pages and the films
Live lean The picture is stored as 16 upright strips, each copied to the screen from a different row, so any angle costs the same
Rivals Scaled sprites, placed from road data hidden in the last row of each picture. No extra reads
Craft Drawn in advance from small 3D models, with frames for banking, braking, turbo and hits
Sound in the films Music, speech and effects on the one-bit speaker, at about 31,000 samples a second alongside 25 pictures a second. Music and effects are two pulse voices, written for a speaker with only three positions
Sound in the game Two voices and drums at about 28,000 samples a second on the title. In a race, 52 T-state ticks inside the card-reading and copying code play it, at the same cost with sound on or off
Code 100% Z80 assembly: about 17 KB, plus 15 KB of generated, cycle-counted code for the films
Saving Writes only 512-byte sectors inside VMAXREC.DAT. Each is checked before and read back after, and the records are kept twice
Tools Circuits, craft, lettering, music and films are all made by Python programs in this folder
Testing Simulated drivers on every circuit and in every cup, random play and 17 save tests in VZonPC. Versions up to 0.7 are confirmed on a real VZ300, saving included
Play it
Unzip V-Max-1.1.5.zip, copy everything in it into one folder on the SD card and run VMAX.VZ. M and , steer, Q goes, W is turbo and A brakes, or use joystick 1. Any key skips the film. More in the README.
