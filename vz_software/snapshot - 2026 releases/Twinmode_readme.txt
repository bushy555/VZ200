Twinmode demo, plus a revised snow-free Octochrome with bouncy text, and two other demos I accidentally created, Modemix and Chunky.


TWINMODE
V0.1 · A MODE(1) PICTURE AND MODE(0) LETTERING ON THE SAME SCANLINES · VIBED BY BPM 2026
Left window: a 64×26 picture in MODE(1), using both colour sets. Right window: lettering in MODE(0), in 8 colours on black, scrolling up. Hold SPACE to swap the modes: the same bytes are then read the wrong way on each side. Keys , and . set the fine phase (see octo/README.md; no number is shown). Standard VZ300, no expansion. out/TWINMODE.VZ, 8.2K, runs at $8000. Engine and tune are OCTOCHROME's.
HOW IT WORKS
Changing the mode during a line makes the 6847 show the same video RAM row on the next line, at line 0 of its character. So both windows are one 32-byte row, rewritten by the CPU as the beam goes down.
w_band (made by build.py, 912 T = 4 scanlines) writes 8 bytes in each gap between scanlines, so all 32 change every 4 lines. SP runs through the picture data. In each line it also writes the latch twice: graphics at the left edge, text at the middle.
The built-in letters can't be used in the window: their shapes are on lines 3-9 of a character and only line 0 ever shows. The lettering is semigraphics, 4 dots x 4 lines a block.
The switch has 1 T of jitter. The 4 dots right of the join are bytes that look the same in both modes ($F8 orange over the sky, $A8 blue over the sea), so it can't be seen.
LIMITS
The quarters of the row change one scanline after each other, so level edges step down by 1 line at each quarter of the screen.
In the windows the music makes one sample every 912 T instead of 456, and the drums use a rough tone instead of noise.
CHECKED (VZEMU / VZONPC ONLY)
6,300 fields: none out of place, the switch always at T 122 or 123, no video RAM access during the picture. 1,047 fields with SPACE tapped throughout: none out of place. Not yet tried on a real VZ300; the row-repeat rule is how VZonPC models it, and this demo depends on it completely.

