# ARGOSY
### 3D space trading and combat for the Dick Smith VZ300
*VIBED BY BPM 2026 · version 0.9.1 (beta)*
**One small ship. 100 credits. 256 star systems.**
Launch through a spinning tunnel, line up a star, and jump. Haul grain to the factories and electronics to the farms. Fight off Darts, Mantises and Raptor warlords in real-time 3D, with **solid, shaded ships** on a machine most people remember for chunky green text. Buy a bigger hull. Skim a sun for free fuel. Then fly that last, nervous approach into a slowly turning docking slot.
There's work at every station: sealed packages, freight, and pirates with a price on their heads. Make Veteran with five contracts behind you, and somebody will ask you to go after **the Black Fleet**.
Argosy began on the Sharp MZ-700. The VZ300 version keeps its flight model, ships and galaxy, and gets a new display engine, new menus, contracts, an ending, and hyperspace as the demo scene would have done it. Leave the title screen alone and it plays the whole of Strauss's *Blue Danube* through the speaker.
## Features
- **Real-time 3D flight** with solid ships, lit from one side, plus planets, moons and suns with day and night sides
- **256 systems** with their own economy, government, tech level, world and star
- **Five views:** front, rear, left, right and a chase camera
- **A 3D scanner** with stalks showing height, and a station dial that shows when the docking slot is facing you
- **Four ships** to own and **eight pieces of equipment,** from seeker missiles to a docking computer
- **Trading** in ten goods, two of them banned, with customs and police who notice
- **Contracts:** courier, freight and bounty hunting, then a three-stage final mission with an ending
- **Seven ranks,** from Cadet to Legend
- **Full-screen hyperspace and docking tunnels** in all the VZ's block colours
- **Attract sequence:** title, a gallery of seven turning 3D models, a pilot's handbook and a demo flight
- **Music and sound:** 406 bars of the *Blue Danube*, plus effects with real white noise
- **Saves to the SD card,** contract and all
- **Keyboard or joystick,** and an illustrated five-page [Pilot's Guide](docs/ARGOSY-GUIDE.pdf)
## Tech specs
| | |
|---|---|
| Machine | Dick Smith VZ300 (PAL), Z80A at 3.55 MHz |
| Required | BennVenn SD loader with the 128K RAM expansion. VZDOS 2.32 for saving |
| RAM used | **About 57 KB,** plus the VZ's 2 KB of video RAM (breakdown below) |
| Display | Standard MC6847. Flight: 128 × 64 bitmap, 4 colours, with palette-switch flashes. Menus and tunnels: 32 × 16 text with 2 × 2 colour blocks. Charts: both at once, by switching the video mode partway down every field |
| 3D | Solid faces in four shades, hidden faces removed, clipped to the view, drawn farthest first. Vertices are projected to all 128 columns with multiplication and reciprocal tables instead of division |
| Speed | 16.7 frames a second in open space, about 10 close to the station, 7 to 8 in a three-pirate fight. Hyperspace runs at 25 |
| Video | Double-buffered. A field interrupt copies the finished view in the top border: no tearing, and no snow in the emulator's tests |
| Tunnels | Texture-mapped from distance and angle tables kept as one quarter and mirrored at load |
| Sound | One-voice software oscillator on the 1-bit speaker, locked to the PAL field clock so notes stay in tune while the 3D draws. A shift register makes the noise |
| Code | 100% Z80 assembly, about 15,900 lines, with Python tools for the models, tables, art and music |
| Files | ARGOSY.VZ (353 bytes, the launcher), ARGDATA.DAT (50 KB, loaded once), ARGPILOT.DAT (512 bytes, your save) |
| Controls | Keyboard, or joystick for flying and menus |
| Testing | Scripted tests in VZonPC, from a cold boot through VZDOS to a save and restore, plus hours of random play. **Not yet tested on a real VZ300** |
## RAM breakdown
| Where | What | Bytes |
|---|---|---|
| $4000–$67FF | Two frame buffers, cockpit buffer, menu screen, multiplication and projection tables, game variables (1.7 KB), interrupt table and stack | 10,240 |
| $7000–$77FF | Video RAM | 2,048 |
| $7B00–$7CFF | Launcher, then two 256-byte work tables | 512 |
| $7D00–$B7FF | Fixed RAM: timing, sound, 3D, flight, cockpit and combat code | 15,104 |
| $B800–$FEA5, bank 1 | Menus, trading, contracts and effects code, ship models, the galaxy | 18,086 |
| $B800–$EEFD, bank 0 | Title, tunnels, music, artwork, text and names | 14,078 |
| **Total** | | **60,068 (58.7 KB), including video RAM** |
The two upper banks share the same addresses, and the game swaps them as it needs them. The VZDOS workspace above $F000 in bank 0 is left alone, so the DOS still works when you save.
## Play it
Copy **ARGOSY.VZ**, **ARGDATA.DAT** and **ARGPILOT.DAT** from `release/` into one folder on the SD card and start ARGOSY.VZ. Press **SPACE** on the title, then **C** for your first contract. The [Pilot's Guide](docs/ARGOSY-GUIDE.pdf) takes you through the first trip.
**Photosensitivity:** hyperspace, the tunnels and some explosions use fast, flashing colour.
*The pictures were captured in VZonPC. For some flight scenes the ships were placed for the camera, and the game drew everything you see.*
