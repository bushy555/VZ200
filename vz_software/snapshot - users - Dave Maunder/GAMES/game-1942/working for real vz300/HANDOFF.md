# 1942 for the VZ200 / VZ300 — project state and hand-off

Saved at the end of a long working session so a new chat can resume. Upload this whole folder (or the
zip) to the new chat together with this file, and say "continue the 1942 project from HANDOFF.md".

## 0. Who / how
* Owner: Dave (Australia), VZ200/VZ300 retro-computing; has a real VZ300 for testing, no VZ200.
* **Always deliver the full, up-to-date `.asm` source with every `.VZ` build** (he lost source before;
  a new chat cannot see old chats).
* Tools used in the sandbox: `pasmo` (apt), Python 3 + `pip install z80` (kosarev Z80 emulator),
  `pillow`, `gcc` (to build the ZX0 compressor from `zx0/`).
* Rebuild everything:  `cd src && python3 build_1942.py <profile>`  (profiles below).

## 1. The game
Vertical scrolling air-combat shooter ("1942"), MODE(1) 128x64 4-colour (CSS0: green/yellow/blue/red),
VZ200/VZ300 Z80.  Playfield = 96 px wide (24 bytes); yellow divider byte at col 24; status panel cols 25-31
(SCORE, HI, STAGE, lives icons, LOOPS).  Original-look land/sea map, P-38 player, red enemy fighters.

**Controls:** Q up, A down, M left, `,` right, SPACE fire, N loop (dodge roll, 3 per life).
Joystick (enable with J on the title screen): port $2E and $2B = directions (b0 up, b1 down, b2 left,
b3 right) + fire (b4), active low; second button ports $2D / $27 (b4) = loop.
Wing banking sprites (left/right wing dropped when steering), formations (3-abreast, or a "file" of up to
4 bombers lined up on the player), boss after 20 kills (full/VZ200 builds only), live scrolling GAME OVER overlay.

## 2. Build profiles (`src/build_1942.py` → PROFILES)
| profile | output | org | limit | features |
|---|---|---|---|---|
| full | 1942.VZ | $8000 | $FFFF | music + boss, 1-px sprite precision, 192-row map (24.4 KB) |
| lite | 1942_16K.VZ | $8000 | $BFFF | no music/boss, 2-px sprite steps (player 3 frames 1-px), 112-row map |
| vz300 | 1942_VZ300.VZ | $7B00 | $BFFF | no music/boss, 128-row map, player 1-px |
| vz300music | 1942_VZ300_MUSIC.VZ | $7B00 | $BFFF | music, no boss, 96-row map, only PL0 1-px (800 B spare) |
| vz200 | 1942_VZ200_RAMPACK.VZ | $7B00 | $CFFF | music + boss, 160-row map (556 B spare) |
| split | 1942_SPLIT.VZ | $8000 | $FFFF | **CSS0/CSS1 split-screen edition (work in progress, section 6)** |

ZX0 self-extracting versions: `python3 pack_zx0.py <name> <ORGhex> <TOPhex>` (needs the `zx0` binary:
`gcc -O2 -o zx0 zx0/zx0.c zx0/optimize.c zx0/compress.c zx0/memory.c`; set env `ZX0=` and `DZX0=zx0/dzx0_standard.asm`).
Decompressor runs from $7C00 (org>=$8000) or video RAM $7000 (org $7B00), stack $7F00/$7700, blob ends at TOP.
Packed sizes: 16K 4.8K, VZ300 4.9K, VZ300_MUSIC 5.1K, VZ200 6.2K.  Verified byte-identical unpack in the emulator.

Files are `VZF0` header (24 bytes: magic, 17-byte name, type $F1, load/start address LE) + binary.
Assumed RAM maps (UNVERIFIED on hardware): VZ300 user RAM to $BFFF (if it really ends at $B7FF the VZ300
builds are ~600 B too big); VZ200+RAM pack to $CFFF; BASIC system vars $7800-$7AFF are never touched.

## 3. Hardware facts established (keep)
* Latch $6800 write: bit3 = graphics (MODE(1) idle value $08), bit4 = CSS (CSS1 = $18), **speaker = bit0 (+1)
  and bit5 (-1), differential: both set = silence** (use $09 / $28 / idle $08).  Earlier beeps used $29 and were silent (fixed).
* Read $6800: bit7 = FS (field sync).  Display = FS high (longer state); the reference kernel auto-detects polarity.
* Keyboard: rows at $68FE/FD/FB/F7/EF/DF/BF/7F, active low.  Q=$68FE &$10, A=$68FD &$10, S=$68FD &$02,
  Z=$68FB &$10, X=$68FB &$02, M=$68EF &$20, SPACE=$68EF &$10, `,`=$68EF &$08, N=$68EF &$01, J=$687F &$20.
* Snow: any CPU access to video RAM while the 6847 fetches (active display) corrupts the picture, so VRAM is
  only written in the blank period after the FS falling edge.  MAME VZ model: ~120 lines (~22k T) from FS fall to top of display.
* **Correction to earlier chat claims:** the full-screen POP/PUSH blit costs **20.8k T** (two halves of 10,418 T,
  incl. RET), not 16.4k as once reported.  It fits MAME's ~22k window with only ~1.3k T spare.
* VZ300 CPU 3.5469 MHz; line = 228 T, frame = 312 lines = 71136 T; 1 T = 1 pixel (128 px/line).

## 4. Engine design (all builds)
* **Map**: RAM bitmap 96 px wide x (H+64) rows, stored "word reversed" (words of the whole image in reverse
  order, bytes inside a word normal) so POP (ascending) / PUSH (descending) walk the screen in order.
  Address of image word (row k, col c) = TOPEND - 24k - 2c; sprite row = bytes A, A+1, A-2, A-1.
  Rows H..H+63 duplicate rows 0..63 for seamless wrap.  Window pointer W0 = TOPEND - 24*srow.
* **Sprites** are drawn INTO the map (mask/data, 4 bytes wide = 2 words, 8 pixel pre-shifts, or every 2nd shift in
  the small builds), what was underneath is saved and restored LIFO each frame.  GAME OVER text is OR'd into the map (red) with its own save list;
  undo order = text first, then sprites.
* **Blit**: unrolled POP/PUSH, 128 passes x 6 words; source SP immediates are patched every frame by PATCH_BLIT (3519 T incl. CALL).
  `BLIT_P1` = screen rows 63..32, `BLIT_P2` = rows 31..0 (10,418 T each).
* Variables are cleared at START (power-up RAM is garbage; unpack leaves blob bytes in the vars area).
* **Music** (title only, builds with MUSIC): 4 channels, phase accumulators, time-sliced into the speaker latch,
  ~12.9 kHz, one MUS_TICK ≈ 15.5 ms; original march-style tune in `music.py` (NOT the Capcom 1942 theme: that is
  copyrighted and was deliberately not transcribed; user may supply Follin/Shiru data or a note list to convert).
* **Boss**: 27x16 px bomber from six 9x8 tiles, HP 20+5n, three-way volleys, +5000, advances the stage; runs ~30 fps.
* Preprocessor in build_1942.py: `;#IF FLAG / ;#ELSE / ;#END` blocks (flags: MUSIC, BOSS, SPLIT).

## 5. Test harnesses (`tools/`, `tests/`)
`tools/sim.py` (frame-level, renders VRAM to PNG), `tools/fsim2.py` (**instruction-granular T-exact simulator with a
model of the FS bit**, class `K`), tests `t12/t13/t15/t16` (random-RAM + tripwire above the RAM limit + game-over/restart,
raw and packed), `w1..w5` (split-kernel timing).  Emulator quirks: `m.frame_tick` wraps at 100000; `ticks_to_stop=1`
stops after an instruction PREFIX (loop until PC changes); write callbacks are unreliable (poll memory instead).

## 6. CSS0/CSS1 split edition — state, design, results
**Request:** left gameplay area CSS0, right info panel CSS1 (buff/cyan/magenta/orange), a clean vertical line around
x 90-110 (chosen: pixel 100 = start of panel byte col 25, so the yellow divider stays CSS0); speed may drop a lot.
Reference: `reference/css_split.asm` (his working cycle-exact kernel).  Measured on it in the T-exact simulator:
frame 71135/71136 T (±1 PLL dither), band 192 lines x 228 T, first CSS0 write at +14643 T after the FRAME probe,
CSS1 write 128 T after CSS0 (split ≈ x64).  **Moving the split to x=100 = CSS1 write at +164 T** (36 more NOPs, 36 fewer after).

**Core problem:** the 192 band lines need the CPU 100% and every frame must be exactly the same length, so game logic cannot take a
variable time.  **Solution implemented:** `kernel.py` (cycle-exact kernel = reference frame with its two wait loops
replaced by *windows* A (before band, 305..14.4k T) and B (after band)); the game logic runs as a **coroutine** (own stack,
RESUME/YLD/YIELD_NOW) that is automatically instrumented by `instr.py`: every basic block starts with a 55 T stub
(`ex af,af' / exx / ld de,COST / or a / sbc hl,de / call c,YLD / exx / ex af,af'`) that subtracts the block's exact cost from the
budget in HL'; if it cannot afford the block it yields and the kernel pads the window with `DELAYR` (exactly R + 152 T).
All conditional branches become `JP cc` (10 T either way); `DJNZ` -> `DEC B / JP NZ`; `RET cc` -> inverted JP over RET.
Instruction costs are measured on the emulator (`z80cost.py`).  Logic must not use EXX / AF'.  The blit halves are kernel
services: `PRESENT` sets `blitreq`, BLIT_P1 runs in window B, BLIT_P2 in the next window A (one contiguous blank period), then `blitdone`.
`WAITVS` became `jp YIELD_NOW`.  Kernel keeps the reference's FS lock/PLL and **Z/X trim keys** (HTRIM variable) — Q/A vertical trim removed (game keys).
Calibrated constants (`KERNEL_CONST` in build_1942.py): `SPLITX=100, BUD_A=13435, BUD_A2=2963, BUD_B=11982, BUD_B1=1527, YN_PAD=48, YN_LD=1`.

**Verified in the T-exact simulator (title -> play -> game over, 427 frames):** first band line always +14643 T, last +58191 T,
192 lines, CSS1 write always 164 T after CSS0, line 228 T, frame 71135/71136, **zero instructions of game/blit code executed outside a blank window**.
Rendered split (`tools/render_split.py`) matches his mock-up.  Binary 26 KB, needs the 32 KB (SD loader) RAM.
Measured speed ≈ 0.3 logic ticks per frame (~14 ticks/s).

**DONE in session 2 (speed retune + title):** all per-tick speeds/timers are now `equ` constants (`PL_DX` 3, `PL_DY` 2, `PB_STEP` 5, `FIRE_CD` 3,
`LOOP_DEC` 3, `INV_NEW/INV_RESP` 33/40, `PL_EXPT` 20 with thresholds 13/7, `EXP_TICKS` 2, `GO_MIN` 40, spawn/shoot timers /3, `TX_*` title columns);
the non-SPLIT values are the old ones, and all 5 other profiles still rebuild byte-identical to `builds/`.  Split-only code: enemies descend 2 rows/tick
(dive +1, dx 1/tick, sway phase +3/tick), enemy bullets 2 rows/tick, `UPD_SCROLL2` (1.5 rows/tick, SCROLL_DIV 1), blink every tick.
Title text now sits left of col 25.  Measured logic rate with no input: ~14.3 ticks/s (0.286/frame) -- tuned for ~15-17, so slightly slow when busy.
Re-verified with `tests/w5.py` and the new random-input `tests/stress.py 3000` (stage 2 reached): first band line +14643 T, last +58191 T, 192 lines,
frame 71135/71136, zero logic/blit instructions outside blank windows.  `tests/measure.py` = ticks/frame, `tests/shots.py` = PNG screenshots
(copy tools/*.py and tests/w5|measure|stress|shots.py into src/ to run them; `pip install z80`, `apt install pasmo`).

**REAL HARDWARE REPORT (session 2, after the retune):** on Dave's real VZ300 the split position can be moved with Z/X, but the CSS1 region
**scrolls down continuously** (a little faster than the game landscape scroll, so very roughly 1+ line per frame); on the emulator it is perfect.
Kernel changes vs reference: Q/A vertical trim removed, the two wait loops replaced by padded coroutine windows.  In the T-exact simulator the frame is
71135 T for the first 25 search frames, then constant 71136.  Hypotheses: (H1) CPU accesses to VRAM cost extra T on real hardware (blit = 2x768+ byte
writes per tick), (H2) memory-mapped I/O reads / `in a,(n)` cost extra T, (H3) the emulator mis-times some instruction used by the instrumented logic or blit,
(H4) the FS lock does not hold on the real machine.  Diagnostics in `diag/` (see its README): D_A kernel only, D_B cpu loop, D_C io reads, D_E vram writes,
D_D game without blit; built with `STUBLOGIC=diag/X.txt DIAGNAME=D_X python3 build_1942.py split` and `NOBLIT=1 DIAGNAME=... python3 build_1942.py split`.
Waiting for Dave's STABLE/SCROLLING report for each.

**Round-1 diagnostics result (Dave, real VZ300):** ALL five D_* builds scroll, including D_A (kernel only, empty logic).  After a lock-on phase
(diagonal slide to the left for > a screen width) the horizontal position freezes and the CSS1 block scrolls down for good.  Video analysis
(out_2026-11-28 MP4, magenta mask): x stable, edge speed ~4 lines per 24 fps video frame = ~2 lines (~456 T) per 50 Hz frame, direction = band
moves DOWN, i.e. the kernel frame is ~2 lines LONGER than the real field.  Since the horizontal phase is frozen the error is a whole number of lines.
His original reference (css_split.asm) was centred stably before (VOFF 33, HTRIM 43), so something in kernel A differs on hardware.
Round 2 (`diag2/`): R2_L_minus2/-1/+1/+2 (frame +-1/2 lines via `KADJ="BUD_B:-456"` etc. with `PREFILL:1`), R2_N_nopwin (windows padded with NOPs, `NOPWIN:1`).
Build hooks: env `KADJ="KEY:delta,..."` (NOPWIN / PREFILL flags), `STUBLOGIC=`, `DIAGNAME=`, `NOBLIT=1`; `tests/hist.py` = opcode histogram per frame.
Idea if the frame length cannot be explained: close the loop -- end each frame with a poll of FS (bit 7 of $6800, 21 T loop) so the frame always restarts on the
real field edge (kills vertical drift whatever the cause), with Z/X trimming the residual horizontal phase.

**HARDWARE CALIBRATION FOUND (round 2):** `R2_L_minus2` (frame 70680 T = 2 lines shorter than the model) is rock solid vertically on Dave's VZ300.  So the real
field is 70680 T in this kernel's timing (cause not proven: either the VZ300 field/clock ratio differs from the 312x228 model, or the real CPU runs the frame 456 T slower;
the original css_split.asm result on the real machine was not reported).  Also the band sat ~2.25-2.5 lines (~540 T) too low after locking; he fixed it with Z (held for
that many frames).  Now baked in `build_1942.py`: `FIELD_CUT=456`, `POS_SHIFT=540` (BUD_A/BUD_A2 -540, BUD_B/BUD_B1 +540-456).  Sim: set `FSIM_FRAME=70680 FIRSTBAND=14103`
for w5/stress (first band line +14103, last +57651, frame 70680, 0 logic outside blank windows).  The sim's FS model still has a 51-line low phase; the lock
works in it.  Final fine trim is by Z/X; HTRIM (net trim byte) is at $E6BA = PEEK(-6470) in the split build (after the ENTER-exit was added; check `1942_SPLIT.sym` if the code changes) -> report it to refine POS_SHIFT.
Round-1/2 diag builds are in diag/ and diag2/.

**ENTER exits to BASIC** (row A6 D2 = $68BF bit 2, as in the reference): the kernel saves the caller's SP at START (`ORIGSP`), EXIT sets latch 0, restores SP, EI, RET. Costs 30 T in the housekeeping, taken out of BUD_A/BUD_A2 (`ENTER_COST`) so timing is unchanged (first band +14103, frame 70680, verified).  Then `CLS:PRINT PEEK(59064)`.

**Calibration refined (Dave, real VZ300):** after centring on the POS_SHIFT=540 build, HTRIM = 85 (he reads it with BASIC `PRINT PEEK(-6472)`; BASIC PEEK wants addr-65536).
=> POS_SHIFT = 540-85 = **455** (~2 whole lines = 456 T, so the real picture is simply 2 lines earlier than the model; horizontal phase = the model's).  Built in.
EXIT now ends with `ei / jp $1A19` (BASIC) because a RET goes back into his SD loader/DOS (which may overwrite RAM).  HTRIM is now at $E6BA = PEEK(-6470).
Sim values for this build: FSIM_FRAME=70680 FIRSTBAND=14188 (first band +14188, last +57736, 0 logic outside blank windows).
Next: Dave tries it; any remaining offset shows in HTRIM (PEEK(-6470) after ENTER) -> adjust POS_SHIFT by that many T (positive = band should start later = lower POS_SHIFT).

**Calibration v3 (real VZ300, JP $1A19 exit works):** on the POS_SHIFT=455 build Dave needed Z every run (CSS1 off screen at start) and read HTRIM = 191, 192, 193, 192
(a 5th run, 4 px further right: 197).  192 as a byte = -64 (Z pressed) => POS_SHIFT = 455+64 = **519** (2.28 lines; matches his R2 estimate of 2.25-2.5 lines).  The earlier
'85' reading was invalid (taken after a RET exit through the SD loader/DOS; my "2 lines = 456" reasoning was a coincidence).  Lock repeatability on hardware: +-1 T.
Vertical: rock solid in all runs.  Sim values: FSIM_FRAME=70680 FIRSTBAND=14124.  HTRIM at $E6BA = PEEK(-6470); expect ~0 (+-1) now.
Next: Dave plays it -> tune feel (the equ block at the top of template.asm), boss, title panel colour.

**NOT yet done (next steps, in order):**
1. Hardware check by Dave (VZ300): split position (reference puts it at x64 at +128 T; use Z/X to trim, read HTRIM), FS polarity, VZ300 vs VZ200 timing.
   Then fine-tune speeds by feel (change the `equ`s in the `;#IF SPLIT` block at the top of template.asm).
2. Sound in split build: SFX BEEP loops are instrumented and get chopped by the band (low/noisy blips) -- acceptable, or drop SFX.
3. Optional: boss in the split build (5.4 KB spare), calmer title panel colour (right panel fills magenta in CSS1), smaller split build for 16K is NOT possible.

## 7. Open/other notes
* User memory file `/areas/1942.md` holds his stated requirements (incl. the CSS split request).
* Possible user follow-ups: real 1942 theme as 1-bit music (needs data he supplies), boss tuning (20 kills, HP), bigger map for the small builds.
