; =====================================================================
;  1942  -  vertical scrolling air-combat shooter for the VZ200 / VZ300
;  MODE(1) 128x64, 4 colour (CSS0: green / yellow / blue / red)
;
;  Build : python3 build_1942.py   (generates this file, assembles it with
;          pasmo and wraps the result as 1942.VZ)
;  Load  : binary file, loads and runs at $8000 (needs RAM $8000-$CBFF,
;          i.e. a 32KB cartridge such as the Ben Venn SD Loader)
;
;  KEYS     Q up   A down   M left   , right   SPACE fire   N loop
;  JOYSTICK port $2E / $2B directions + button 1 = fire, button 2 ($2D/$27) = loop
;           (enable with J on the title screen - keyboard always works)
;
;  HOW THE SCREEN IS DRAWN (no snow)
;   The 6847 corrupts the picture ("snow") whenever the Z80 touches video RAM
;   while the VDG is fetching display data.  So video RAM is ONLY written
;   right after the field-sync (FS, bit 7 of $6800) falling edge, i.e. from the
;   end of the active display through the bottom border, retrace and top
;   border.  Everything else is done in RAM:
;     * the whole land/sea picture lives in a RAM map (96x(192+64) pixels)
;     * sprites are drawn INTO that map (saving what was under them), so the
;       map window for the current scroll position is the finished back buffer
;     * at the vsync edge the back buffer is copied to $7000 by an unrolled
;       POP/PUSH blitter (about 13.5 T-states per byte) whose source addresses
;       are patched each frame by PATCH_BLIT
;   The map is stored "word reversed" (see gendata.map_block) so that POP
;   (ascending) / PUSH (descending) walk the picture in the right order.
; =====================================================================

VRAM        equ 7000h
LATCH       equ 6800h
MAPH        equ 192              ; scrolling map height in rows
MAPROWS     equ MAPH+64
TOPEND      equ MAPDATA+MAPROWS*24-2 ; address of image word 0 (row 0, col 0)
WRAPW0      equ TOPEND-24*(MAPH-1)
; split edition: the logic runs at only ~17 ticks/s (instead of 50), so every per-tick speed
; and every timer is rescaled by ~3 here
SCROLL_DIV  equ 1                   ; UPD_SCROLL2 scrolls 1 or 2 rows per tick (1.5 average)
EXP_TICKS   equ 2
PL_DX       equ 3                   ; player pixels per tick, sideways
PL_DY       equ 2                   ; player rows per tick
PB_STEP     equ 5                   ; player bullet rows per tick
FIRE_CD     equ 3                   ; ticks between shots
LOOP_T      equ 48                  ; loop timer (index = loopt/8)
LOOP_DEC    equ 3                   ; ... counts down 3 per tick
INV_NEW     equ 33                  ; invulnerability after a new game / respawn
INV_RESP    equ 40
PL_EXPT     equ 20                  ; player explosion length
PL_EXP1     equ 13                  ; explosion frame thresholds
PL_EXP2     equ 7
GO_MIN      equ 40                  ; minimum GAME OVER time
SPAWN_INIT  equ 20
SPAWN_RETRY equ 7
SPAWN_BASE  equ 43
SPAWN_MASK  equ 0Fh
SPAWN_CAP   equ 17
ESHOOT_MASK equ 1Fh
ESHOOT_ADD  equ 24
TX_LOGO     equ 8                   ; title screen columns: everything must stay left of col 25
TX_PRESS    equ 2
TX_HINT     equ 3
TX_OPT      equ 2
BOSS_KILLS  equ 20                 ; enemy planes shot down before the boss arrives
TXTROW      equ 27                  ; GAME OVER text position inside the playfield
TXTCOL      equ 11
MAXE        equ 4
MAXPB       equ 3
MAXEB       equ 3
SLOT        equ 40                  ; bytes per sprite save slot
IDX_R       equ 28                  ; font index of the letter R

            org 32768

; ---------------------------------------------------------------------

; ===========================================================================
; CSS-split kernel (cycle exact).  CSS0 EQU $08, CSS1 EQU $18
; ===========================================================================
CSS0        equ 08h
CSS1        equ 18h
LINES_BAND  equ 192

START:      di
            ld (ORIGSP),sp              ; caller's stack, restored by EXIT (ENTER key returns to BASIC)
            ld sp,KSTACKTOP
            ld hl,VARS                  ; RAM is full of garbage at power-up: clear all variables
            ld de,VARS+1
            ld bc,VEND-VARS-1
            ld (hl),0
            ldir
            ld a,80h
            ld (SEARCH),a               ; frame-lock search active
            ld hl,LSTACKTOP-14          ; first RESUME "returns" into MAIN with all registers 0
            ld (LSP),hl
            ld hl,MAIN
            ld (LSTACKTOP-2),hl
            ld a,CSS0
            ld (LATCH),a
            ld hl,LATCH                 ; --- detect polarity of FS on bit 7 (display = longer state)
            ld bc,4096
            ld de,0
PD1:        ld a,(hl)
            rlca
            jr nc,PD2
            inc de
PD2:        dec bc
            ld a,b
            or c
            jr nz,PD1
            ld a,d
            cp 8
            ld e,00h
            jr nc,PD3
            ld e,80h
PD3:        ld a,e
            ld (POLV),a
SYNC1:      ld a,(hl)                   ; --- coarse sync: end of vertical retrace (FS rising)
            xor e
            jp m,SYNC1
SYNC2:      ld a,(hl)
            xor e
            jp p,SYNC2

; ===========================================================================
; FRAME (exactly 71136 T-states once locked; the SLOT instruction trims it)
; ===========================================================================
FRAME:      ld a,(hl)                   ; PROBE: sample FS here (HL = $6800)
            ld (PROBE),a
            ld a,(PROBE)
            ld e,a
            ld a,(POLV)
            xor e
            and 80h
            ld e,a
            ld a,(SEARCH)
            and e
            ld (SEARCH),a
            add a,a
            sbc a,a
            ld c,a                      ; C = FF while searching
            ld a,(68FBh)                ; row A2: Z = D4, X = D1
            and 12h
            add a,a
            ld e,a
            ld d,0
            ld hl,KEYTAB
            add hl,de
            ld e,(hl)
            inc hl
            ld d,(hl)
            inc hl
            ld a,(hl)
            ld b,a
            ld a,c
            cpl
            and b
            ld b,a
            ld a,(HTRIM)
            add a,b
            ld (HTRIM),a
            ld a,e
            xor 3Eh
            and c
            xor e
            ld e,a
            ld a,c
            cpl
            and d
            ld d,a
            ld (TRIMSLOT),de                ; patch the frame-length trim slot
            ld a,(68BFh)                ; ENTER = row A6, D2: leave to BASIC (30 T, taken from BUD_A)
            and 04h
            jp z,EXIT

; ---- WINDOW A: before the band (top blank / border).  P2 half of the screen copy lives here.
WINA:       ld a,(blitstage)
            or a
            jp nz,WA_P2
            exx
            ld hl,12886
            exx
            jp WA_GO
WA_P2:      call BLIT_P2
            xor a
            ld (blitstage),a
            ld (blitreq),a
            inc a
            ld (blitdone),a
            exx
            ld hl,2414
            exx
WA_GO:      call RESUME
            exx
            call DELAYR
            exx
            ld hl,LATCH
            ld a,0
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld bc,CSS0*256+CSS1
            ld d,LINES_BAND

; ===========================================================================
; THE 192-LINE SPLIT BAND - each pass exactly 228 T-states
;   CSS1 is switched on 164 T-states after CSS0 : split at pixel 100
; ===========================================================================
LINE:       ld (hl),b
            ld a,0
            ld a,0
            ld a,0
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld (hl),c
            ld a,0
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            dec d
            jp nz,LINE
            ld (hl),b

; ---- WINDOW B: after the band (bottom border / retrace).  P1 half of the screen copy lives here.
WINB:       ld a,(blitstage)
            or a
            jp nz,WB_NORM
            ld a,(blitreq)
            or a
            jp z,WB_NORM
            call BLIT_P1
            ld a,1
            ld (blitstage),a
            exx
            ld hl,1590
            exx
            jp WB_GO
WB_NORM:    exx
            ld hl,12045
            exx
            jp WB_GO
WB_GO:      call RESUME
            exx
            call DELAYR
            exx
            ld hl,LATCH
TRIMSLOT:   defb 0CBh,47h               ; patched every frame: 7 / 8 / 9 T-states
            jp FRAME

; ---------------------------------------------------------------------------
; coroutine switch
; ---------------------------------------------------------------------------
RESUME:     ld (KSP),sp
            ld sp,(LSP)
            pop iy
            pop ix
            pop hl
            pop de
            pop bc
            pop af
            ret

; YLD: called by an accounting stub whose budget ran out (registers are in the swapped banks)
YLD:        add hl,de                   ; give the unaffordable block's cost back
            exx
            ex af,af'
            push af
            push bc
            push de
            push hl
            push ix
            push iy
            ld ix,0
            add ix,sp
            ld l,(ix+12)
            ld h,(ix+13)
            ld de,-11                   ; return to the start of the block's accounting stub
            add hl,de
            ld (ix+12),l
            ld (ix+13),h
            ld (LSP),sp
            ld sp,(KSP)
            ret

; YIELD_NOW: logic asks to wait for the next window (padded to take as long as YLD)
YIELD_NOW:  push af
            push bc
            push de
            push hl
            push ix
            push iy
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld (LSP),sp
            ld sp,(KSP)
            ret

; DELAYR: HL = remaining budget R.  Takes exactly R + 152 T-states (including CALL and RET)
DELAYR:     ld de,31
DL1:        or a
            sbc hl,de
            jr nc,DL1
            add hl,de                   ; HL = R mod 31
            add hl,hl
            ld de,SLEDTAB
            add hl,de
            ld e,(hl)
            inc hl
            ld d,(hl)
            ex de,hl
            jp (hl)
SL0:
            nop
            ld a,0
            ld a,0
            ret
SL1:
            nop
            nop
            nop
            ld a,0
            ret
SL2:
            nop
            nop
            nop
            nop
            nop
            ret
SL3:
            ld a,0
            ld a,0
            ld a,0
            ret
SL4:
            nop
            nop
            ld a,0
            ld a,0
            ret
SL5:
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL6:
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL7:
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL8:
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL9:
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL10:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL11:
            nop
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL12:
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL13:
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL14:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL15:
            nop
            nop
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL16:
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL17:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL18:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL19:
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL20:
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL21:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL22:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL23:
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL24:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL25:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL26:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SL27:
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ld a,0
            ret
SL28:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ld a,0
            ret
SL29:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ld a,0
            ret
SL30:
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            nop
            ret
SLEDTAB:    defw SL0,SL1,SL2,SL3,SL4,SL5,SL6,SL7,SL8,SL9,SL10,SL11,SL12,SL13,SL14,SL15,SL16,SL17,SL18,SL19,SL20,SL21,SL22,SL23,SL24,SL25,SL26,SL27,SL28,SL29,SL30

; key state (keyboard row A2 AND $12, doubled) -> SLOT bytes, trim step
KEYTAB:     defb 0CBh,47h,00h,00h       ; both keys : BIT 0,A (8 T)
            defb 3Eh,00h,0FFh,00h       ; Z (left)  : LD A,0  (7 T) trim -1
            defs 24,0
            defb 0EDh,57h,01h,00h       ; X (right) : LD A,I  (9 T) trim +1
            defb 0CBh,47h,00h,00h       ; no key    : BIT 0,A (8 T)
ORIGSP:     defw 0
EXIT:       xor a
            ld (LATCH),a                ; back to MODE(0), CSS0
            ld sp,(ORIGSP)              ; a valid stack (the one we were started with)
            ei
            jp 1A19h                    ; BASIC (not RET: returning goes back into the SD loader / DOS)

; ---- game logic, instrumented by instr.py ----
MAIN:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call SHOW_TITLE
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call NEW_GAME
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call GAME_LOOP
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call GAME_OVER
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp MAIN
WAITVS:
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp YIELD_NOW
RND:
            ex af,af'
            exx
            ld de,125
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(rngseed)
            ld b,a
            rrca
            rrca
            rrca
            xor 1Fh
            add a,b
            sbc a,255
            ld (rngseed),a
            ret
BEEP:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,09h
            ld (LATCH),a
            ld d,c
bp2:
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec d
            jp nz,bp2
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,28h
            ld (LATCH),a
            ld d,c
bp3:
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec d
            jp nz,bp3
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec b
            jp nz,BEEP
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,08h
            ld (LATCH),a
            ret
SFX_FIRE:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,4
            ld c,5
            jp BEEP
SFX_EXPL:
            ex af,af'
            exx
            ld de,103
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,14
            ld a,(tick)
            and 7
            add a,3
            ld c,a
            jp BEEP
READ_INPUT:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld c,0
            ld a,(68FEh)
            and 10h
            jp nz,ri1
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 0,c
ri1:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(68FDh)
            and 10h
            jp nz,ri2
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 1,c
ri2:
            ex af,af'
            exx
            ld de,89
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(68EFh)
            ld b,a
            and 20h
            jp nz,ri3
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 2,c
ri3:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,b
            and 08h
            jp nz,ri4
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 3,c
ri4:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,b
            and 10h
            jp nz,ri5
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 4,c
ri5:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,b
            and 01h
            jp nz,ri6
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 5,c
ri6:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(joyon)
            or a
            jp z,ri9
            ex af,af'
            exx
            ld de,107
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            in a,(2Eh)
            ld b,a
            in a,(2Bh)
            and b
            ld b,a
            bit 0,b
            jp nz,rj1
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 0,c
rj1:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 1,b
            jp nz,rj2
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 1,c
rj2:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 2,b
            jp nz,rj3
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 2,c
rj3:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 3,b
            jp nz,rj4
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 3,c
rj4:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 4,b
            jp nz,rj5
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 4,c
rj5:
            ex af,af'
            exx
            ld de,103
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            in a,(2Dh)
            ld b,a
            in a,(27h)
            and b
            bit 4,a
            jp nz,ri9
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 5,c
ri9:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            ld (inkeys),a
            ret
PUT_RECT:
            ex af,af'
            exx
            ld de,89
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,b
            ld (pr_h),a
            ld a,c
            ld (pr_w),a
pr_row:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push de
            ld a,(pr_w)
            ld b,a
pr_byte:
            ex af,af'
            exx
            ld de,95
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            ld (de),a
            inc hl
            inc de
            dec b
            jp nz,pr_byte
            ex af,af'
            exx
            ld de,151
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop de
            push hl
            ld hl,32
            add hl,de
            ex de,hl
            pop hl
            ld a,(pr_h)
            dec a
            ld (pr_h),a
            jp nz,pr_row
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
PUTCHAR:
            ex af,af'
            exx
            ld de,142
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld l,a
            add a,a
            add a,a
            add a,l
            ld c,a
            ld b,0
            push ix
            pop hl
            add hl,bc
            ld b,5
            ld c,1
            jp PUT_RECT
PRINT_STR:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            cp 0FFh
            jp nz,_r1
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r1:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push hl
            push de
            call PUTCHAR
            ex af,af'
            exx
            ld de,97
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop de
            pop hl
            inc hl
            inc de
            jp PRINT_STR
PRINT_IDX:
            ex af,af'
            exx
            ld de,112
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            push bc
            push hl
            push de
            call PUTCHAR
            ex af,af'
            exx
            ld de,111
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop de
            pop hl
            pop bc
            inc hl
            inc de
            dec b
            jp nz,PRINT_IDX
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
PANEL_ROWS:
            ex af,af'
            exx
            ld de,264
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            ld bc,8
            ldir
            ld a,e
            add a,24
            ld e,a
            jp nc,pnr2
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc d
pnr2:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            dec b
            jp nz,PANEL_ROWS
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
PRINT_LINE:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push hl
            push de
            call WAITVS
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop de
            pop hl
            jp PRINT_STR
SHOW_TITLE:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,VRAM
            ld b,4
tt_fill:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            push hl
            call WAITVS
            ex af,af'
            exx
            ld de,10853
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop hl
            ld d,h
            ld e,l
            inc de
            ld (hl),0AAh
            ld bc,511
            ldir
            ex de,hl
            pop bc
            dec b
            jp nz,tt_fill
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call WAITVS
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,BIGDIGITS
            ld de,VRAM+6*32+TX_LOGO
            ld c,4
tt_logo:
            ex af,af'
            exx
            ld de,119
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            push hl
            push de
            ld b,10
            ld c,2
            call PUT_RECT
            ex af,af'
            exx
            ld de,132
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop de
            pop hl
            ld bc,20
            add hl,bc
            inc de
            inc de
            pop bc
            dec c
            jp nz,tt_logo
            ex af,af'
            exx
            ld de,106
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,FONT_Y
            ld hl,STR_PRESS
            ld de,VRAM+22*32+TX_PRESS
            call PRINT_LINE
            ex af,af'
            exx
            ld de,106
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,FONT_Y
            ld hl,STR_K1
            ld de,VRAM+46*32+TX_HINT
            call PRINT_LINE
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,STR_K2
            ld de,VRAM+52*32+TX_HINT
            call PRINT_LINE
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,STR_K3
            ld de,VRAM+58*32+TX_HINT
            call PRINT_LINE
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call DRAW_OPTS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (kheld),a
tl_loop:
            ex af,af'
            exx
            ld de,113
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,rngseed
            inc (hl)
            ld c,0
            ld a,(687Fh)
            and 20h
            jp nz,tl_a
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 0,c
tl_a:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(68EFh)
            and 10h
            jp nz,tl_c
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 2,c
tl_c:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(joyon)
            or a
            jp z,tl_d
            ex af,af'
            exx
            ld de,84
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            in a,(2Eh)
            bit 4,a
            jp nz,tl_d
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            set 2,c
tl_d:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            or a
            jp z,tl_rel
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(kheld)
            or a
            jp nz,tl_loop
            ex af,af'
            exx
            ld de,93
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (kheld),a
            bit 2,c
            jp z,_r2
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r2:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 0,c
            jp z,tl_loop
            ex af,af'
            exx
            ld de,105
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(joyon)
            xor 1
            ld (joyon),a
            call DRAW_OPTS
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp tl_loop
tl_rel:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (kheld),a
            jp tl_loop
DRAW_OPTS:
            ex af,af'
            exx
            ld de,106
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,FONT_Y
            ld hl,STR_JOY_OFF
            ld a,(joyon)
            or a
            jp z,do1
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,STR_JOY_ON
do1:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,VRAM+34*32+TX_OPT
            jp PRINT_LINE
NEW_GAME:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call TXT_RESTORE
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call RESTORE_SPRITES
            ex af,af'
            exx
            ld de,419
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (gocnt),a
            ld (plstate),a
            ld (gover),a
            ld (loopt),a
            ld (firecd),a
            ld (wavecnt),a
            ld (tick),a
            ld (srow),a
            ld a,3
            ld (lives),a
            ld (loops),a
            ld a,1
            ld (stage),a
            xor a
            ld (STAGEBUF),a
            inc a
            ld (STAGEBUF+1),a
            ld a,44
            ld (px),a
            ld a,50
            ld (py),a
            ld a,INV_NEW
            ld (invuln),a
            ld a,SPAWN_INIT
            ld (spawncd),a
            ld a,SCROLL_DIV
            ld (scrollc),a
            ld hl,TOPEND
            ld (W0),hl
            ld hl,SAVEBUF
            ld (savep),hl
            ld hl,SCORE
            ld b,6
ng1:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),0
            inc hl
            dec b
            jp nz,ng1
            ex af,af'
            exx
            ld de,1199
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,ENEMS
            ld de,ENEMS+1
            ld bc,32+9+12-1
            ld (hl),0
            ldir
            call WAITVS
            ex af,af'
            exx
            ld de,99
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,PANELIMG
            ld de,VRAM+24
            ld b,32
            call PANEL_ROWS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call WAITVS
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,32
            call PANEL_ROWS
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1Fh
            ld (dirty),a
            ret
GAME_LOOP:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call RESTORE_SPRITES
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call READ_INPUT
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPDATE_ALL
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call DRAW_ALL
            ex af,af'
            exx
            ld de,3574
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call PATCH_BLIT
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call WAITVS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call PRESENT
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(gover)
            or a
            jp z,GAME_LOOP
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
PRESENT:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (blitreq),a
prw:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call YIELD_NOW
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(blitdone)
            or a
            jp z,prw
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (blitdone),a
            jp PANEL_UPDATE
PANEL_UPDATE:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(dirty)
            or a
            jp nz,_r3
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r3:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,dirty
            bit 0,a
            jp z,pu1
            ex af,af'
            exx
            ld de,121
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            res 0,(hl)
            ld hl,SCORE
            ld b,6
            ld de,VRAM+7*32+25
            ld ix,FONT_Y
            jp PRINT_IDX
pu1:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 1,a
            jp z,pu2
            ex af,af'
            exx
            ld de,121
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            res 1,(hl)
            ld hl,HISCORE
            ld b,6
            ld de,VRAM+20*32+25
            ld ix,FONT_Y
            jp PRINT_IDX
pu2:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 2,a
            jp z,pu3
            ex af,af'
            exx
            ld de,121
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            res 2,(hl)
            ld hl,STAGEBUF
            ld b,2
            ld de,VRAM+33*32+25
            ld ix,FONT_Y
            jp PRINT_IDX
pu3:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 3,a
            jp z,pu4
            ex af,af'
            exx
            ld de,80
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            res 3,(hl)
            jp DRAW_LIVES
pu4:
            ex af,af'
            exx
            ld de,80
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            res 4,(hl)
            jp DRAW_LOOPS
DRAW_LIVES:
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld c,0
dlv1:
            ex af,af'
            exx
            ld de,96
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            ld hl,lives
            cp (hl)
            ld hl,ICON
            jp c,dlv2
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,ICONBLANK
dlv2:
            ex af,af'
            exx
            ld de,162
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push hl
            ld hl,VRAM+41*32+25
            ld a,c
            add a,a
            ld e,a
            ld d,0
            add hl,de
            ex de,hl
            pop hl
            push bc
            ld b,5
            ld c,2
            call PUT_RECT
            ex af,af'
            exx
            ld de,90
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            inc c
            ld a,c
            cp 3
            jp c,dlv1
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
DRAW_LOOPS:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,LOOPSTR
            ld c,0
dlp1:
            ex af,af'
            exx
            ld de,114
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            push hl
            ld hl,loops
            cp (hl)
            pop hl
            ld a,10
            jp nc,dlp2
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,IDX_R
dlp2:
            ex af,af'
            exx
            ld de,93
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),a
            inc hl
            inc c
            ld a,c
            cp 3
            jp c,dlp1
            ex af,af'
            exx
            ld de,106
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,LOOPSTR
            ld b,3
            ld de,VRAM+57*32+25
            ld ix,FONT_Y
            jp PRINT_IDX
GAME_OVER:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPDATE_HI
            ex af,af'
            exx
            ld de,118
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,2
            ld (dirty),a
            ld (plstate),a
            xor a
            ld (gocnt),a
            ld (kheld),a
go_frame:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call TXT_RESTORE
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call RESTORE_SPRITES
            ex af,af'
            exx
            ld de,93
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,tick
            inc (hl)
            call UPD_SCROLL2
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_ENEMIES
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_EBULLETS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call SPAWN_LOGIC
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call DRAW_ALL
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call DRAW_TXT
            ex af,af'
            exx
            ld de,3574
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call PATCH_BLIT
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call WAITVS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call PRESENT
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(gocnt)
            cp GO_MIN
            jp nc,go_chk
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc a
            ld (gocnt),a
            jp go_frame
go_chk:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(68EFh)
            and 10h
            jp z,go_pressed
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (kheld),a
            jp go_frame
go_pressed:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(kheld)
            or a
            jp z,go_frame
go4:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(68EFh)
            and 10h
            jp z,go4
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
TXT_RESTORE:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(txtn)
            or a
            jp nz,_r4
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r4:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,a
            ld hl,(txtp)
txr1:
            ex af,af'
            exx
            ld de,115
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec hl
            ld a,(hl)
            dec hl
            ld d,(hl)
            dec hl
            ld e,(hl)
            ld (de),a
            dec b
            jp nz,txr1
            ex af,af'
            exx
            ld de,108
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (txtn),a
            ld hl,TXTSAVE
            ld (txtp),hl
            ret
DRAW_TXT:
            ex af,af'
            exx
            ld de,135
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,TXTSAVE
            ld (txtp),hl
            xor a
            ld (txtn),a
            ld a,TXTROW
            ld (t1),a
            xor a
            ld (t2),a
dtx_row:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(t1)
            call MUL24
            ex af,af'
            exx
            ld de,149
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ex de,hl
            ld hl,(W0)
            or a
            sbc hl,de
            ld de,-9
            add hl,de
            ex de,hl
            ld a,1
            ld (t3),a
            ld hl,STR_GAMEOVER
dtx_ch:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            cp 0FFh
            jp z,dtx_next
            ex af,af'
            exx
            ld de,335
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push hl
            ld l,a
            add a,a
            add a,a
            add a,l
            ld hl,t2
            add a,(hl)
            ld l,a
            ld h,0
            push de
            ld de,FONT_Y
            add hl,de
            pop de
            ld a,(hl)
            and 55h
            ld b,a
            add a,a
            or b
            ld b,a
            ld hl,(txtp)
            ld a,(de)
            ld (hl),e
            inc hl
            ld (hl),d
            inc hl
            ld (hl),a
            inc hl
            ld (txtp),hl
            or b
            ld (de),a
            ld hl,txtn
            inc (hl)
            pop hl
            inc hl
            ld a,(t3)
            or a
            jp nz,dtx_odd
            ex af,af'
            exx
            ld de,91
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc de
            ld a,1
            ld (t3),a
            jp dtx_ch
dtx_odd:
            ex af,af'
            exx
            ld de,100
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec de
            dec de
            dec de
            xor a
            ld (t3),a
            jp dtx_ch
dtx_next:
            ex af,af'
            exx
            ld de,121
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,t1
            inc (hl)
            ld hl,t2
            inc (hl)
            ld a,(hl)
            cp 5
            jp c,dtx_row
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
UPDATE_HI:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SCORE
            ld de,HISCORE
            ld b,6
uh1:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(de)
            cp (hl)
            jp c,uh_new
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp nz,uh_done
            ex af,af'
            exx
            ld de,81
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc hl
            inc de
            dec b
            jp nz,uh1
uh_done:
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
uh_new:
            ex af,af'
            exx
            ld de,216
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SCORE
            ld de,HISCORE
            ld bc,6
            ldir
            ret
UPDATE_ALL:
            ex af,af'
            exx
            ld de,93
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,tick
            inc (hl)
            call UPD_SCROLL2
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_PLAYER
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_PBULLETS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_ENEMIES
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_EBULLETS
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call SPAWN_LOGIC
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp COLLISIONS
UPD_SCROLL2:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call UPD_SCROLL
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(tick)
            and 1
            jp nz,_r5
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r5:
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp UPD_SCROLL
UPD_SCROLL:
            ex af,af'
            exx
            ld de,86
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,scrollc
            dec (hl)
            jp z,_r6
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r6:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),SCROLL_DIV
            ld a,(srow)
            or a
            jp z,us_wrap
            ex af,af'
            exx
            ld de,135
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec a
            ld (srow),a
            ld hl,(W0)
            ld de,24
            add hl,de
            ld (W0),hl
            ret
us_wrap:
            ex af,af'
            exx
            ld de,111
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,MAPH-1
            ld (srow),a
            ld hl,WRAPW0
            ld (W0),hl
            ret
UPD_PLAYER:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(firecd)
            or a
            jp z,up0
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec a
            ld (firecd),a
up0:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(invuln)
            or a
            jp z,up1
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec a
            ld (invuln),a
up1:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(loopt)
            or a
            jp z,up2
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            sub LOOP_DEC
            jp nc,up1b
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
up1b:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (loopt),a
up2:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(plstate)
            or a
            jp z,up_alive
            ex af,af'
            exx
            ld de,86
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,plexp
            dec (hl)
            jp z,_r7
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r7:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(lives)
            or a
            jp nz,up_resp
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (gover),a
            ret
up_resp:
            ex af,af'
            exx
            ld de,142
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
            ld (plstate),a
            ld a,44
            ld (px),a
            ld a,50
            ld (py),a
            ld a,INV_RESP
            ld (invuln),a
            ret
up_alive:
            ex af,af'
            exx
            ld de,90
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(inkeys)
            ld b,a
            bit 2,b
            jp z,upr
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(px)
            sub PL_DX
            jp nc,pxl1
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
pxl1:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (px),a
upr:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 3,b
            jp z,upu
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(px)
            add a,PL_DX
            cp 88
            jp c,pxr1
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,87
pxr1:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (px),a
upu:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 0,b
            jp z,upd
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(py)
            sub PL_DY
            jp nc,pyu1
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
pyu1:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (py),a
upd:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 1,b
            jp z,upf
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(py)
            add a,PL_DY
            cp 57
            jp c,pyd1
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,56
pyd1:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (py),a
upf:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 4,b
            jp z,upl
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(firecd)
            or a
            jp nz,upl
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call FIRE_PB
upl:
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 5,b
            jp nz,_r8
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r8:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(loopt)
            or a
            jp z,_r9
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r9:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(loops)
            or a
            jp nz,_r10
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r10:
            ex af,af'
            exx
            ld de,127
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec a
            ld (loops),a
            ld a,LOOP_T
            ld (loopt),a
            ld hl,dirty
            set 4,(hl)
            ret
FIRE_PB:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            ld hl,PBULS
            ld b,MAXPB
fp1:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            or a
            jp z,fp2
            ex af,af'
            exx
            ld de,87
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc hl
            inc hl
            inc hl
            dec b
            jp nz,fp1
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            ret
fp2:
            ex af,af'
            exx
            ld de,161
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),1
            inc hl
            ld a,(px)
            ld (hl),a
            inc hl
            ld a,(py)
            sub 2
            ld (hl),a
            ld a,FIRE_CD
            ld (firecd),a
            call SFX_FIRE
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            ret
UPD_PBULLETS:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,PBULS
            ld b,MAXPB
upb:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,upbn
            ex af,af'
            exx
            ld de,118
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            sub PB_STEP
            ld (ix+2),a
            bit 7,a
            jp z,upbn
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 0FFh
            jp z,upbn
            ex af,af'
            exx
            ld de,74
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),0
upbn:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,3
            add ix,de
            dec b
            jp nz,upb
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
UPD_ENEMIES:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
ue_loop:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,ue_next
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 1
            jp z,ue_alive
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec (ix+4)
            jp nz,ue_next
            ex af,af'
            exx
            ld de,114
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc (ix+0)
            ld a,(ix+0)
            cp 5
            jp nc,ue_free
            ex af,af'
            exx
            ld de,84
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+4),EXP_TICKS
            jp ue_next
ue_free:
            ex af,af'
            exx
            ld de,84
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),0
            jp ue_next
ue_alive:
            ex af,af'
            exx
            ld de,101
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc (ix+2)
            inc (ix+2)
ue_noy:
            ex af,af'
            exx
            ld de,107
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+6),0
            ld a,(ix+3)
            or a
            jp z,ue_xdone
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 1
            jp nz,ue_t2
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            bit 7,a
            jp nz,ue_xdone
            ex af,af'
            exx
            ld de,183
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+4)
            add a,3
            ld (ix+4),a
            rrca
            rrca
            and 0Fh
            ld e,a
            ld d,0
            ld hl,SWAYTAB
            add hl,de
            ld a,(hl)
            ld (ix+6),a
            jp ue_dx
ue_t2:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            bit 7,a
            jp nz,ue_xdone
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 8
            jp c,ue_xdone
            ex af,af'
            exx
            ld de,120
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc (ix+2)
            ld a,(px)
            cp (ix+1)
            jp z,ue_xdone
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            jp nc,ue_t2s
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,0FFh
ue_t2s:
            ex af,af'
            exx
            ld de,74
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+6),a
ue_dx:
            ex af,af'
            exx
            ld de,111
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+1)
            add a,(ix+6)
            bit 7,a
            jp z,ue_c1
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            xor a
ue_c1:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 88
            jp c,ue_c2
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,87
ue_c2:
            ex af,af'
            exx
            ld de,74
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+1),a
ue_xdone:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            bit 7,a
            jp nz,ue_shoot
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 64
            jp c,ue_shoot
            ex af,af'
            exx
            ld de,84
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),0
            jp ue_next
ue_shoot:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec (ix+5)
            jp nz,ue_next
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call ENEMY_FIRE
ue_next:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,ue_loop
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
ENEMY_FIRE:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            call RND
            ex af,af'
            exx
            ld de,125
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and ESHOOT_MASK
            add a,ESHOOT_ADD
            ld (ix+5),a
            ld a,(ix+2)
            bit 7,a
            jp nz,ef_ret
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 40
            jp nc,ef_ret
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,EBULS
            ld b,MAXEB
ef1:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            or a
            jp z,ef_found
            ex af,af'
            exx
            ld de,93
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc hl
            inc hl
            inc hl
            inc hl
            dec b
            jp nz,ef1
ef_ret:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            ret
ef_found:
            ex af,af'
            exx
            ld de,175
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),1
            inc hl
            ld a,(ix+1)
            ld (hl),a
            inc hl
            ld a,(ix+2)
            add a,6
            ld (hl),a
            inc hl
            ld a,(ix+3)
            or a
            jp z,ef_dx0
            ex af,af'
            exx
            ld de,97
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(px)
            cp (ix+1)
            jp z,ef_dx0
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            jp nc,ef_sdx
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,0FFh
ef_sdx:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),a
            jp ef_ret
ef_dx0:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),0
            jp ef_ret
UPD_EBULLETS:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,EBULS
            ld b,MAXEB
ueb:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,uebn
            ex af,af'
            exx
            ld de,101
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc (ix+2)
            inc (ix+2)
ueb_x:
            ex af,af'
            exx
            ld de,110
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+1)
            add a,(ix+3)
            cp 88
            jp nc,ueb_kill
            ex af,af'
            exx
            ld de,74
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+1),a
ueb_y:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            bit 7,a
            jp nz,uebn
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 64
            jp c,uebn
ueb_kill:
            ex af,af'
            exx
            ld de,74
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),0
uebn:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,4
            add ix,de
            dec b
            jp nz,ueb
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
SPAWN_LOGIC:
sl_norm:
            ex af,af'
            exx
            ld de,86
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,spawncd
            dec (hl)
            jp z,_r11
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r11:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
            ld c,0
sl1:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp nz,sl2
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc c
sl2:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,sl1
            ex af,af'
            exx
            ld de,73
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            or a
            jp nz,sl3
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,SPAWN_RETRY
            ld (spawncd),a
            ret
sl3:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (t5),a
            cp 3
            jp c,sl4
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,3
sl4:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (t1),a
            call RND
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and 3Fh
            cp 56
            jp c,sl5
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            sub 56
sl5:
            ex af,af'
            exx
            ld de,92
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            add a,8
            ld (t2),a
            call RND
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and 3
            cp 3
            jp nz,sl6
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
sl6:
            ex af,af'
            exx
            ld de,89
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld c,a
            ld a,(stage)
            cp 2
            jp nc,sl7
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            cp 2
            jp nz,sl7
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld c,1
sl7:
            ex af,af'
            exx
            ld de,106
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            ld (t3),a
            xor a
            ld (t4),a
            call RND
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and 3
            jp nz,sl_fill
            ex af,af'
            exx
            ld de,138
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (t4),a
            ld a,(px)
            ld (t2),a
            ld a,(stage)
            cp 2
            ld a,0
            jp c,sl_ft
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call RND
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and 2
sl_ft:
            ex af,af'
            exx
            ld de,98
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (t3),a
            ld a,(t5)
            cp 5
            jp c,sl_fn
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,4
sl_fn:
            ex af,af'
            exx
            ld de,68
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (t1),a
sl_fill:
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
            ld c,0
sl8:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp nz,sl9
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(t1)
            cp c
            jp z,sl_done
            ex af,af'
            exx
            ld de,101
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),1
            ld a,(t4)
            or a
            jp nz,sl_file
            ex af,af'
            exx
            ld de,148
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            add a,a
            add a,a
            ld e,a
            add a,a
            add a,e
            ld e,a
            ld a,(t2)
            add a,e
            ld (ix+1),a
            ld (ix+2),0F8h
            jp sl_com
sl_file:
            ex af,af'
            exx
            ld de,149
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(t2)
            ld (ix+1),a
            ld a,c
            add a,a
            ld e,a
            add a,a
            add a,a
            add a,a
            sub e
            ld e,a
            ld a,0F8h
            sub e
            ld (ix+2),a
sl_com:
            ex af,af'
            exx
            ld de,167
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(t3)
            ld (ix+3),a
            ld (ix+4),0
            ld a,c
            add a,a
            add a,c
            add a,20
            ld (ix+5),a
            ld (ix+6),0
            inc c
sl9:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,sl8
sl_done:
            ex af,af'
            exx
            ld de,100
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,wavecnt
            inc (hl)
            ld a,(hl)
            cp 10
            jp c,sl_wv
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),0
            call NEXT_STAGE
sl_wv:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call RND
            ex af,af'
            exx
            ld de,109
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            and SPAWN_MASK
            ld (t1),a
            ld a,(stage)
            add a,a
            cp SPAWN_CAP
            jp c,sl_c2
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,SPAWN_CAP
sl_c2:
            ex af,af'
            exx
            ld de,110
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,a
            ld a,SPAWN_BASE
            sub b
            ld hl,t1
            add a,(hl)
            ld (spawncd),a
            ret
NEXT_STAGE:
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(stage)
            cp 99
            jp z,ns1
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc a
            ld (stage),a
ns1:
            ex af,af'
            exx
            ld de,62
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,0
ns2:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            sub 10
            jp c,ns3
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc b
            jp ns2
ns3:
            ex af,af'
            exx
            ld de,130
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            add a,10
            ld c,a
            ld a,b
            ld (STAGEBUF),a
            ld a,c
            ld (STAGEBUF+1),a
            ld a,(loops)
            cp 3
            jp nc,ns4
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc a
            ld (loops),a
ns4:
            ex af,af'
            exx
            ld de,105
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,dirty
            set 2,(hl)
            set 4,(hl)
            ret
ADD_SCORE:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,4
            ld hl,SCORE+3
asc1:
            ex af,af'
            exx
            ld de,79
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            add a,(hl)
            cp 10
            jp c,asc2
            ex af,af'
            exx
            ld de,96
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            sub 10
            ld (hl),a
            ld a,1
            dec hl
            dec b
            jp nz,asc1
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
asc2:
            ex af,af'
            exx
            ld de,97
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (hl),a
            ld hl,dirty
            set 0,(hl)
            ret
COLLISIONS:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld iy,PBULS
            ld c,MAXPB
cb1:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(iy+0)
            or a
            jp z,cb_next
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
cb2:
            ex af,af'
            exx
            ld de,91
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            cp 1
            jp nz,cb2n
            ex af,af'
            exx
            ld de,103
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(iy+1)
            sub (ix+1)
            jp nc,cb3
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            neg
cb3:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 7
            jp nc,cb2n
            ex af,af'
            exx
            ld de,117
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(iy+2)
            sub (ix+2)
            add a,1
            cp 8
            jp nc,cb2n
            ex af,af'
            exx
            ld de,147
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (iy+0),0
            ld (ix+0),2
            ld (ix+4),EXP_TICKS
            push bc
            ld a,1
            call ADD_SCORE
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            call SFX_EXPL
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            jp cb_next
cb2n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,cb2
cb_next:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,3
            add iy,de
            dec c
            jp nz,cb1
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(plstate)
            or a
            jp z,_r12
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r12:
            ex af,af'
            exx
            ld de,99
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(invuln)
            ld b,a
            ld a,(loopt)
            or b
            jp z,_r13
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r13:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
cp1:
            ex af,af'
            exx
            ld de,91
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            cp 1
            jp nz,cp1n
            ex af,af'
            exx
            ld de,97
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(px)
            sub (ix+1)
            jp nc,cp2
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            neg
cp2:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 8
            jp nc,cp1n
            ex af,af'
            exx
            ld de,97
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(py)
            sub (ix+2)
            jp nc,cp3
            ex af,af'
            exx
            ld de,63
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            neg
cp3:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 7
            jp nc,cp1n
            ex af,af'
            exx
            ld de,103
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),2
            ld (ix+4),EXP_TICKS
            jp PLAYER_HIT
cp1n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,cp1
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,EBULS
            ld b,MAXEB
cq1:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,cq1n
            ex af,af'
            exx
            ld de,115
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+1)
            ld hl,px
            sub (hl)
            add a,3
            cp 7
            jp nc,cq1n
            ex af,af'
            exx
            ld de,115
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+2)
            ld hl,py
            sub (hl)
            add a,1
            cp 9
            jp nc,cq1n
            ex af,af'
            exx
            ld de,84
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld (ix+0),0
            jp PLAYER_HIT
cq1n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,4
            add ix,de
            dec b
            jp nz,cq1
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
PLAYER_HIT:
            ex af,af'
            exx
            ld de,151
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,1
            ld (plstate),a
            ld a,PL_EXPT
            ld (plexp),a
            ld hl,lives
            dec (hl)
            ld hl,dirty
            set 3,(hl)
            jp SFX_EXPL
DRAW_ALL:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,ENEMS
            ld b,MAXE
da1:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,da1n
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 1
            jp nz,da_exp
            ex af,af'
            exx
            ld de,98
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+6)
            or a
            ld hl,SPR_EN0
            jp z,da_dr
            ex af,af'
            exx
            ld de,83
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            bit 7,a
            ld hl,SPR_ENR
            jp z,da_dr
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SPR_ENL
            jp da_dr
da_exp:
            ex af,af'
            exx
            ld de,122
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            sub 2
            add a,a
            ld e,a
            ld d,0
            ld hl,EXPTAB
            add hl,de
            ld e,(hl)
            inc hl
            ld d,(hl)
            ex de,hl
da_dr:
            ex af,af'
            exx
            ld de,121
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            ld b,(ix+1)
            ld c,(ix+2)
            call DRAW_SPRITE
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
da1n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,8
            add ix,de
            dec b
            jp nz,da1
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,PBULS
            ld b,MAXPB
da2:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,da2n
            ex af,af'
            exx
            ld de,131
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            ld hl,SPR_PB
            ld b,(ix+1)
            ld c,(ix+2)
            call DRAW_SPRITE
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
da2n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,3
            add ix,de
            dec b
            jp nz,da2
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld ix,EBULS
            ld b,MAXEB
da3:
            ex af,af'
            exx
            ld de,88
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ix+0)
            or a
            jp z,da3n
            ex af,af'
            exx
            ld de,131
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push bc
            ld hl,SPR_EB
            ld b,(ix+1)
            ld c,(ix+2)
            call DRAW_SPRITE
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
da3n:
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,4
            add ix,de
            dec b
            jp nz,da3
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(plstate)
            cp 2
            jp nz,_r14
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r14:
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            or a
            jp nz,da_pexp
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(invuln)
            or a
            jp z,da_pshow
            ex af,af'
            exx
            ld de,85
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(tick)
            and 1
            jp nz,_r15
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r15:
da_pshow:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(loopt)
            or a
            jp nz,da_lp
            ex af,af'
            exx
            ld de,99
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(inkeys)
            and 0Ch
            ld e,0
            cp 04h
            jp nz,da_b2
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld e,3
            jp da_pf
da_b2:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            cp 08h
            jp nz,da_pf
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld e,4
            jp da_pf
da_lp:
            ex af,af'
            exx
            ld de,113
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            rrca
            rrca
            rrca
            and 1Fh
            ld e,a
            ld d,0
            ld hl,LOOPFR
            add hl,de
            ld e,(hl)
da_pf:
            ex af,af'
            exx
            ld de,119
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,e
            add a,a
            ld e,a
            ld d,0
            ld hl,PLTAB
            add hl,de
            ld e,(hl)
            inc hl
            ld d,(hl)
            ex de,hl
da_pdr:
            ex af,af'
            exx
            ld de,99
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(px)
            ld b,a
            ld a,(py)
            ld c,a
            jp DRAW_SPRITE
da_pexp:
            ex af,af'
            exx
            ld de,95
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(plexp)
            ld hl,SPR_EX0
            cp PL_EXP1
            jp nc,da_pdr
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SPR_EX1
            cp PL_EXP2
            jp nc,da_pdr
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SPR_EX2
            jp da_pdr
MUL24:
            ex af,af'
            exx
            ld de,139
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld l,a
            ld h,0
            add hl,hl
            add hl,hl
            add hl,hl
            ld d,h
            ld e,l
            add hl,hl
            add hl,de
            ret
DRAW_SPRITE:
            ex af,af'
            exx
            ld de,143
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,b
            ld (ds_x),a
            ld a,(hl)
            ld (ds_h),a
            inc hl
            ld (ds_tab),hl
            ld a,c
            ld d,0
            bit 7,a
            jp z,dsy1
            ex af,af'
            exx
            ld de,94
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            neg
            ld d,a
            ld a,(ds_h)
            sub d
            jp nz,_r16
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r16:
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            jp nc,_r17
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r17:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld e,a
            ld c,0
            jp dsy2
dsy1:
            ex af,af'
            exx
            ld de,72
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ds_h)
            ld e,a
dsy2:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,c
            cp 64
            jp c,_r18
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r18:
            ex af,af'
            exx
            ld de,76
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            add a,e
            cp 65
            jp c,dsy3
            ex af,af'
            exx
            ld de,70
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,64
            sub c
            ld e,a
dsy3:
            ex af,af'
            exx
            ld de,110
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,d
            ld (ds_skip),a
            ld a,e
            ld (ds_rows),a
            ld a,c
            call MUL24
            ex af,af'
            exx
            ld de,285
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ex de,hl
            ld hl,(W0)
            or a
            sbc hl,de
            ld a,(ds_x)
            rrca
            rrca
            rrca
            and 1Fh
            add a,a
            ld e,a
            ld d,0
            or a
            sbc hl,de
            ex de,hl
            ld a,(ds_x)
            and 7
            add a,a
            ld l,a
            ld h,0
            ld bc,(ds_tab)
            add hl,bc
            ld c,(hl)
            inc hl
            ld b,(hl)
            ld h,b
            ld l,c
            ld a,(ds_skip)
            or a
            jp z,dsd1
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,a
dssk:
            ex af,af'
            exx
            ld de,80
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,l
            add a,8
            ld l,a
            jp nc,dssk2
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            inc h
dssk2:
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec b
            jp nz,dssk
dsd1:
            ex af,af'
            exx
            ld de,231
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            push hl
            ld hl,(savep)
            ld (hl),e
            inc hl
            ld (hl),d
            inc hl
            ld a,(ds_rows)
            ld (hl),a
            inc hl
            ld b,h
            ld c,l
            push bc
            ld bc,SLOT-3
            add hl,bc
            ld (savep),hl
            pop bc
            ld hl,nsaved
            inc (hl)
            pop hl
dsrow:
            ex af,af'
            exx
            ld de,322
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(de)
            ld (bc),a
            inc bc
            and (hl)
            inc hl
            or (hl)
            inc hl
            ld (de),a
            inc de
            ld a,(de)
            ld (bc),a
            inc bc
            and (hl)
            inc hl
            or (hl)
            inc hl
            ld (de),a
            dec de
            dec de
            dec de
            ld a,(de)
            ld (bc),a
            inc bc
            and (hl)
            inc hl
            or (hl)
            inc hl
            ld (de),a
            inc de
            ld a,(de)
            ld (bc),a
            inc bc
            and (hl)
            inc hl
            or (hl)
            inc hl
            ld (de),a
            ld a,e
            sub 23
            ld e,a
            jp nc,dsr2
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec d
dsr2:
            ex af,af'
            exx
            ld de,95
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(ds_rows)
            dec a
            ld (ds_rows),a
            jp nz,dsrow
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
RESTORE_SPRITES:
            ex af,af'
            exx
            ld de,82
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(nsaved)
            or a
            jp nz,_r19
            ex af,af'
            exx
            ld de,65
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ret
_r19:
            ex af,af'
            exx
            ld de,75
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld b,a
            ld hl,(savep)
rs_slot:
            ex af,af'
            exx
            ld de,137
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld de,-SLOT
            add hl,de
            push hl
            push bc
            ld e,(hl)
            inc hl
            ld d,(hl)
            inc hl
            ld b,(hl)
            inc hl
rs_row:
            ex af,af'
            exx
            ld de,190
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld a,(hl)
            inc hl
            ld (de),a
            inc de
            ld a,(hl)
            inc hl
            ld (de),a
            dec de
            dec de
            dec de
            ld a,(hl)
            inc hl
            ld (de),a
            inc de
            ld a,(hl)
            inc hl
            ld (de),a
            ld a,e
            sub 23
            ld e,a
            jp nc,rs_r2
            ex af,af'
            exx
            ld de,59
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec d
rs_r2:
            ex af,af'
            exx
            ld de,69
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            dec b
            jp nz,rs_row
            ex af,af'
            exx
            ld de,89
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            pop bc
            pop hl
            dec b
            jp nz,rs_slot
            ex af,af'
            exx
            ld de,108
            or a
            sbc hl,de
            call c,YLD
            exx
            ex af,af'
            ld hl,SAVEBUF
            ld (savep),hl
            xor a
            ld (nsaved),a
            ret

;#LOGIC_END
; ---------------------------------------------------------------------
; Unrolled blitter - generated by build_1942.py
; ---------------------------------------------------------------------
BLIT_P1:  ld (SAVESP),sp
BP0:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP1:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP2:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP3:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP4:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP5:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,077ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP6:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07798h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP7:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0778Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP8:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07778h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP9:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0776Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP10:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07758h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP11:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0774Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP12:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07738h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP13:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0772Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP14:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07718h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP15:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0770Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP16:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP17:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP18:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP19:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP20:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP21:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,076ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP22:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07698h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP23:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0768Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP24:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07678h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP25:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0766Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP26:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07658h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP27:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0764Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP28:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07638h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP29:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0762Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP30:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07618h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP31:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0760Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP32:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP33:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP34:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP35:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP36:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP37:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,075ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP38:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07598h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP39:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0758Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP40:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07578h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP41:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0756Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP42:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07558h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP43:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0754Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP44:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07538h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP45:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0752Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP46:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07518h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP47:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0750Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP48:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP49:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP50:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP51:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP52:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP53:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,074ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP54:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07498h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP55:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0748Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP56:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07478h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP57:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0746Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP58:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07458h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP59:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0744Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP60:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07438h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP61:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0742Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP62:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07418h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP63:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0740Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
        ld sp,(SAVESP)
        ret

BLIT_P2:  ld (SAVESP),sp
BP64:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP65:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP66:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP67:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP68:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP69:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,073ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP70:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07398h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP71:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0738Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP72:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07378h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP73:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0736Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP74:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07358h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP75:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0734Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP76:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07338h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP77:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0732Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP78:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07318h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP79:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0730Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP80:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP81:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP82:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP83:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP84:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP85:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,072ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP86:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07298h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP87:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0728Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP88:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07278h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP89:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0726Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP90:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07258h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP91:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0724Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP92:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07238h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP93:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0722Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP94:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07218h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP95:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0720Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP96:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP97:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP98:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP99:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP100:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP101:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,071ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP102:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07198h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP103:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0718Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP104:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07178h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP105:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0716Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP106:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07158h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP107:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0714Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP108:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07138h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP109:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0712Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP110:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07118h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP111:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0710Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP112:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070F8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP113:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070ECh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP114:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070D8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP115:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070CCh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP116:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070B8h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP117:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,070ACh
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP118:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07098h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP119:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0708Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP120:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07078h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP121:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0706Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP122:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07058h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP123:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0704Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP124:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07038h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP125:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0702Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP126:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,07018h
        push bc
        push de
        push hl
        push af
        push ix
        push iy
BP127:     ld sp,0            ; src patched each frame
        pop bc
        pop de
        pop hl
        pop af
        pop ix
        pop iy
        ld sp,0700Ch
        push bc
        push de
        push hl
        push af
        push ix
        push iy
        ld sp,(SAVESP)
        ret

PATCH_BLIT: ld hl,(W0)
        ld de,-1534
        add hl,de
        ld de,12
        ld (BP0+1),hl
        add hl,de
        ld (BP1+1),hl
        add hl,de
        ld (BP2+1),hl
        add hl,de
        ld (BP3+1),hl
        add hl,de
        ld (BP4+1),hl
        add hl,de
        ld (BP5+1),hl
        add hl,de
        ld (BP6+1),hl
        add hl,de
        ld (BP7+1),hl
        add hl,de
        ld (BP8+1),hl
        add hl,de
        ld (BP9+1),hl
        add hl,de
        ld (BP10+1),hl
        add hl,de
        ld (BP11+1),hl
        add hl,de
        ld (BP12+1),hl
        add hl,de
        ld (BP13+1),hl
        add hl,de
        ld (BP14+1),hl
        add hl,de
        ld (BP15+1),hl
        add hl,de
        ld (BP16+1),hl
        add hl,de
        ld (BP17+1),hl
        add hl,de
        ld (BP18+1),hl
        add hl,de
        ld (BP19+1),hl
        add hl,de
        ld (BP20+1),hl
        add hl,de
        ld (BP21+1),hl
        add hl,de
        ld (BP22+1),hl
        add hl,de
        ld (BP23+1),hl
        add hl,de
        ld (BP24+1),hl
        add hl,de
        ld (BP25+1),hl
        add hl,de
        ld (BP26+1),hl
        add hl,de
        ld (BP27+1),hl
        add hl,de
        ld (BP28+1),hl
        add hl,de
        ld (BP29+1),hl
        add hl,de
        ld (BP30+1),hl
        add hl,de
        ld (BP31+1),hl
        add hl,de
        ld (BP32+1),hl
        add hl,de
        ld (BP33+1),hl
        add hl,de
        ld (BP34+1),hl
        add hl,de
        ld (BP35+1),hl
        add hl,de
        ld (BP36+1),hl
        add hl,de
        ld (BP37+1),hl
        add hl,de
        ld (BP38+1),hl
        add hl,de
        ld (BP39+1),hl
        add hl,de
        ld (BP40+1),hl
        add hl,de
        ld (BP41+1),hl
        add hl,de
        ld (BP42+1),hl
        add hl,de
        ld (BP43+1),hl
        add hl,de
        ld (BP44+1),hl
        add hl,de
        ld (BP45+1),hl
        add hl,de
        ld (BP46+1),hl
        add hl,de
        ld (BP47+1),hl
        add hl,de
        ld (BP48+1),hl
        add hl,de
        ld (BP49+1),hl
        add hl,de
        ld (BP50+1),hl
        add hl,de
        ld (BP51+1),hl
        add hl,de
        ld (BP52+1),hl
        add hl,de
        ld (BP53+1),hl
        add hl,de
        ld (BP54+1),hl
        add hl,de
        ld (BP55+1),hl
        add hl,de
        ld (BP56+1),hl
        add hl,de
        ld (BP57+1),hl
        add hl,de
        ld (BP58+1),hl
        add hl,de
        ld (BP59+1),hl
        add hl,de
        ld (BP60+1),hl
        add hl,de
        ld (BP61+1),hl
        add hl,de
        ld (BP62+1),hl
        add hl,de
        ld (BP63+1),hl
        add hl,de
        ld (BP64+1),hl
        add hl,de
        ld (BP65+1),hl
        add hl,de
        ld (BP66+1),hl
        add hl,de
        ld (BP67+1),hl
        add hl,de
        ld (BP68+1),hl
        add hl,de
        ld (BP69+1),hl
        add hl,de
        ld (BP70+1),hl
        add hl,de
        ld (BP71+1),hl
        add hl,de
        ld (BP72+1),hl
        add hl,de
        ld (BP73+1),hl
        add hl,de
        ld (BP74+1),hl
        add hl,de
        ld (BP75+1),hl
        add hl,de
        ld (BP76+1),hl
        add hl,de
        ld (BP77+1),hl
        add hl,de
        ld (BP78+1),hl
        add hl,de
        ld (BP79+1),hl
        add hl,de
        ld (BP80+1),hl
        add hl,de
        ld (BP81+1),hl
        add hl,de
        ld (BP82+1),hl
        add hl,de
        ld (BP83+1),hl
        add hl,de
        ld (BP84+1),hl
        add hl,de
        ld (BP85+1),hl
        add hl,de
        ld (BP86+1),hl
        add hl,de
        ld (BP87+1),hl
        add hl,de
        ld (BP88+1),hl
        add hl,de
        ld (BP89+1),hl
        add hl,de
        ld (BP90+1),hl
        add hl,de
        ld (BP91+1),hl
        add hl,de
        ld (BP92+1),hl
        add hl,de
        ld (BP93+1),hl
        add hl,de
        ld (BP94+1),hl
        add hl,de
        ld (BP95+1),hl
        add hl,de
        ld (BP96+1),hl
        add hl,de
        ld (BP97+1),hl
        add hl,de
        ld (BP98+1),hl
        add hl,de
        ld (BP99+1),hl
        add hl,de
        ld (BP100+1),hl
        add hl,de
        ld (BP101+1),hl
        add hl,de
        ld (BP102+1),hl
        add hl,de
        ld (BP103+1),hl
        add hl,de
        ld (BP104+1),hl
        add hl,de
        ld (BP105+1),hl
        add hl,de
        ld (BP106+1),hl
        add hl,de
        ld (BP107+1),hl
        add hl,de
        ld (BP108+1),hl
        add hl,de
        ld (BP109+1),hl
        add hl,de
        ld (BP110+1),hl
        add hl,de
        ld (BP111+1),hl
        add hl,de
        ld (BP112+1),hl
        add hl,de
        ld (BP113+1),hl
        add hl,de
        ld (BP114+1),hl
        add hl,de
        ld (BP115+1),hl
        add hl,de
        ld (BP116+1),hl
        add hl,de
        ld (BP117+1),hl
        add hl,de
        ld (BP118+1),hl
        add hl,de
        ld (BP119+1),hl
        add hl,de
        ld (BP120+1),hl
        add hl,de
        ld (BP121+1),hl
        add hl,de
        ld (BP122+1),hl
        add hl,de
        ld (BP123+1),hl
        add hl,de
        ld (BP124+1),hl
        add hl,de
        ld (BP125+1),hl
        add hl,de
        ld (BP126+1),hl
        add hl,de
        ld (BP127+1),hl
        ret

; ---------------------------------------------------------------------
; Tables and data
; ---------------------------------------------------------------------
SWAYTAB:    defb 0,1,1,1,1,0,0,0,0,0FFh,0FFh,0FFh,0FFh,0,0,0
LOOPFR:     defb 0,1,2,2,1,0,0,0
PLTAB:      defw SPR_PL0,SPR_PL1,SPR_PL2,SPR_PLL,SPR_PLR
EXPTAB:     defw SPR_EX0,SPR_EX1,SPR_EX2
STR_PRESS:  defb 01Ah,01Ch,00Fh,01Dh,01Dh,00Ah,01Dh,01Ah,00Bh,00Dh,00Fh,00Ah,01Eh,019h,00Ah,01Dh,01Eh,00Bh,01Ch,01Eh,0FFh
STR_K1:     defb 01Bh,00Ah,01Fh,01Ah,00Ah,00Ah,00Ah,00Ah,00Ah,00Bh,00Ah,00Eh,019h,021h,018h,0FFh
STR_K2:     defb 017h,00Ah,016h,00Fh,010h,01Eh,00Ah,00Ah,02Ah,00Ah,01Ch,013h,011h,012h,01Eh,0FFh
STR_K3:     defb 01Dh,01Ah,00Bh,00Dh,00Fh,00Ah,010h,013h,01Ch,00Fh,00Ah,018h,00Ah,016h,019h,019h,01Ah,0FFh
STR_JOY_OFF: defb 014h,00Ah,00Ah,014h,019h,023h,01Dh,01Eh,013h,00Dh,015h,00Ah,019h,010h,010h,00Ah,00Ah,0FFh
STR_JOY_ON:  defb 014h,00Ah,00Ah,014h,019h,023h,01Dh,01Eh,013h,00Dh,015h,00Ah,019h,018h,00Ah,00Ah,00Ah,0FFh
STR_GAMEOVER: defb 011h,00Bh,017h,00Fh,00Ah,019h,020h,00Fh,01Ch,0FFh
ICON:
        defb 069h,069h,055h,055h,069h,069h,0A9h,06Ah,0A5h,05Ah
ICONBLANK:  defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
BIGDIGITS:
        defb 0A5h,0AAh,0A5h,0AAh,055h,0AAh,055h,0AAh,0A5h,0AAh,0A5h,0AAh,0A5h,0AAh,0A5h,0AAh
        defb 055h,05Ah,055h,05Ah,055h,05Ah,055h,05Ah,05Ah,05Ah,05Ah,05Ah,055h,05Ah,055h,05Ah
        defb 0AAh,05Ah,0AAh,05Ah,055h,05Ah,055h,05Ah,05Ah,05Ah,05Ah,05Ah,05Ah,05Ah,05Ah,05Ah
        defb 055h,05Ah,055h,05Ah,0AAh,05Ah,0AAh,05Ah,0AAh,05Ah,0AAh,05Ah,055h,05Ah,055h,05Ah
        defb 0AAh,05Ah,0AAh,05Ah,055h,05Ah,055h,05Ah,05Ah,0AAh,05Ah,0AAh,055h,05Ah,055h,05Ah
FONT_Y:
        defb 056h,066h,066h,066h,056h
        defb 09Ah,05Ah,09Ah,09Ah,056h
        defb 056h,0A6h,056h,06Ah,056h
        defb 056h,0A6h,056h,0A6h,056h
        defb 066h,066h,056h,0A6h,0A6h
        defb 056h,06Ah,056h,0A6h,056h
        defb 056h,06Ah,056h,066h,056h
        defb 056h,0A6h,0A6h,09Ah,09Ah
        defb 056h,066h,056h,066h,056h
        defb 056h,066h,056h,0A6h,056h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh
        defb 09Ah,066h,056h,066h,066h
        defb 05Ah,066h,05Ah,066h,05Ah
        defb 096h,06Ah,06Ah,06Ah,096h
        defb 05Ah,066h,066h,066h,05Ah
        defb 056h,06Ah,05Ah,06Ah,056h
        defb 056h,06Ah,05Ah,06Ah,06Ah
        defb 096h,06Ah,066h,066h,096h
        defb 066h,066h,056h,066h,066h
        defb 056h,09Ah,09Ah,09Ah,056h
        defb 0A6h,0A6h,0A6h,066h,09Ah
        defb 066h,066h,05Ah,066h,066h
        defb 06Ah,06Ah,06Ah,06Ah,056h
        defb 066h,056h,056h,066h,066h
        defb 056h,066h,066h,066h,066h
        defb 09Ah,066h,066h,066h,09Ah
        defb 05Ah,066h,05Ah,06Ah,06Ah
        defb 09Ah,066h,066h,056h,096h
        defb 05Ah,066h,05Ah,066h,066h
        defb 096h,06Ah,09Ah,0A6h,05Ah
        defb 056h,09Ah,09Ah,09Ah,09Ah
        defb 066h,066h,066h,066h,056h
        defb 066h,066h,066h,066h,09Ah
        defb 066h,066h,056h,056h,066h
        defb 066h,066h,09Ah,066h,066h
        defb 066h,066h,09Ah,09Ah,09Ah
        defb 056h,0A6h,09Ah,06Ah,056h
        defb 0AAh,0AAh,056h,0AAh,0AAh
        defb 09Ah,09Ah,09Ah,0AAh,09Ah
        defb 0AAh,09Ah,0AAh,09Ah,0AAh
        defb 0AAh,056h,0AAh,056h,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,09Ah
        defb 0AAh,0AAh,0AAh,09Ah,06Ah
PANELIMG:
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,082h,082h,08Ah,00Ah,002h,0AAh,0AAh
        defb 05Ah,02Ah,02Ah,022h,022h,02Ah,0AAh,0AAh
        defb 05Ah,08Ah,02Ah,022h,00Ah,00Ah,0AAh,0AAh
        defb 05Ah,0A2h,02Ah,022h,022h,02Ah,0AAh,0AAh
        defb 05Ah,00Ah,082h,08Ah,022h,002h,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,022h,002h,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,022h,08Ah,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,002h,08Ah,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,022h,08Ah,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,022h,002h,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,082h,002h,08Ah,082h,002h,0AAh,0AAh
        defb 05Ah,02Ah,08Ah,022h,02Ah,02Ah,0AAh,0AAh
        defb 05Ah,08Ah,08Ah,002h,022h,00Ah,0AAh,0AAh
        defb 05Ah,0A2h,08Ah,022h,022h,02Ah,0AAh,0AAh
        defb 05Ah,00Ah,08Ah,022h,082h,002h,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,02Ah,08Ah,08Ah,00Ah,082h,0AAh,0AAh
        defb 05Ah,02Ah,022h,022h,022h,02Ah,0AAh,0AAh
        defb 05Ah,02Ah,022h,022h,00Ah,08Ah,0AAh,0AAh
        defb 05Ah,02Ah,022h,022h,02Ah,0A2h,0AAh,0AAh
        defb 05Ah,002h,08Ah,08Ah,02Ah,00Ah,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
; ---- sprite descriptors: height, then 8 pointers (one per pixel shift 0-7).
;      data per row = 4 bytes of (mask,data) pairs, in image-byte order.
SPR_PL0:  defb 8
        defw SPD_PL0_0,SPD_PL0_1,SPD_PL0_2,SPD_PL0_3,SPD_PL0_4,SPD_PL0_5,SPD_PL0_6,SPD_PL0_7
SPR_PL1:  defb 8
        defw SPD_PL1_0,SPD_PL1_1,SPD_PL1_2,SPD_PL1_3,SPD_PL1_4,SPD_PL1_5,SPD_PL1_6,SPD_PL1_7
SPR_PL2:  defb 8
        defw SPD_PL2_0,SPD_PL2_1,SPD_PL2_2,SPD_PL2_3,SPD_PL2_4,SPD_PL2_5,SPD_PL2_6,SPD_PL2_7
SPR_PLL:  defb 8
        defw SPD_PLL_0,SPD_PLL_1,SPD_PLL_2,SPD_PLL_3,SPD_PLL_4,SPD_PLL_5,SPD_PLL_6,SPD_PLL_7
SPR_PLR:  defb 8
        defw SPD_PLR_0,SPD_PLR_1,SPD_PLR_2,SPD_PLR_3,SPD_PLR_4,SPD_PLR_5,SPD_PLR_6,SPD_PLR_7
SPR_EN0:  defb 7
        defw SPD_EN0_0,SPD_EN0_1,SPD_EN0_2,SPD_EN0_3,SPD_EN0_4,SPD_EN0_5,SPD_EN0_6,SPD_EN0_7
SPR_ENL:  defb 7
        defw SPD_ENL_0,SPD_ENL_1,SPD_ENL_2,SPD_ENL_3,SPD_ENL_4,SPD_ENL_5,SPD_ENL_6,SPD_ENL_7
SPR_ENR:  defb 7
        defw SPD_ENR_0,SPD_ENR_1,SPD_ENR_2,SPD_ENR_3,SPD_ENR_4,SPD_ENR_5,SPD_ENR_6,SPD_ENR_7
SPR_EX0:  defb 6
        defw SPD_EX0_0,SPD_EX0_1,SPD_EX0_2,SPD_EX0_3,SPD_EX0_4,SPD_EX0_5,SPD_EX0_6,SPD_EX0_7
SPR_EX1:  defb 6
        defw SPD_EX1_0,SPD_EX1_1,SPD_EX1_2,SPD_EX1_3,SPD_EX1_4,SPD_EX1_5,SPD_EX1_6,SPD_EX1_7
SPR_EX2:  defb 6
        defw SPD_EX2_0,SPD_EX2_1,SPD_EX2_2,SPD_EX2_3,SPD_EX2_4,SPD_EX2_5,SPD_EX2_6,SPD_EX2_7
SPR_PB:  defb 2
        defw SPD_PB_0,SPD_PB_1,SPD_PB_2,SPD_PB_3,SPD_PB_4,SPD_PB_5,SPD_PB_6,SPD_PB_7
SPR_EB:  defb 2
        defw SPD_EB_0,SPD_EB_1,SPD_EB_2,SPD_EB_3,SPD_EB_4,SPD_EB_5,SPD_EB_6,SPD_EB_7
SPD_PL0_0:
        defb 000h,09Ah,000h,069h,03Fh,080h,0FFh,000h
        defb 000h,099h,000h,059h,03Fh,080h,0FFh,000h
        defb 000h,0D5h,000h,0D5h,03Fh,0C0h,0FFh,000h
        defb 000h,055h,000h,055h,03Fh,040h,0FFh,000h
        defb 000h,099h,000h,0D9h,03Fh,080h,0FFh,000h
        defb 000h,09Ah,000h,069h,03Fh,080h,0FFh,000h
        defb 000h,095h,000h,055h,03Fh,080h,0FFh,000h
        defb 000h,05Ah,000h,0A9h,03Fh,040h,0FFh,000h
SPD_PL0_1:
        defb 0C0h,026h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0C0h,026h,000h,056h,00Fh,060h,0FFh,000h
        defb 0C0h,035h,000h,075h,00Fh,070h,0FFh,000h
        defb 0C0h,015h,000h,055h,00Fh,050h,0FFh,000h
        defb 0C0h,026h,000h,076h,00Fh,060h,0FFh,000h
        defb 0C0h,026h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0C0h,025h,000h,055h,00Fh,060h,0FFh,000h
        defb 0C0h,016h,000h,0AAh,00Fh,050h,0FFh,000h
SPD_PL0_2:
        defb 0F0h,009h,000h,0A6h,003h,098h,0FFh,000h
        defb 0F0h,009h,000h,095h,003h,098h,0FFh,000h
        defb 0F0h,00Dh,000h,05Dh,003h,05Ch,0FFh,000h
        defb 0F0h,005h,000h,055h,003h,054h,0FFh,000h
        defb 0F0h,009h,000h,09Dh,003h,098h,0FFh,000h
        defb 0F0h,009h,000h,0A6h,003h,098h,0FFh,000h
        defb 0F0h,009h,000h,055h,003h,058h,0FFh,000h
        defb 0F0h,005h,000h,0AAh,003h,094h,0FFh,000h
SPD_PL0_3:
        defb 0FCh,002h,000h,069h,000h,0A6h,0FFh,000h
        defb 0FCh,002h,000h,065h,000h,066h,0FFh,000h
        defb 0FCh,003h,000h,057h,000h,057h,0FFh,000h
        defb 0FCh,001h,000h,055h,000h,055h,0FFh,000h
        defb 0FCh,002h,000h,067h,000h,066h,0FFh,000h
        defb 0FCh,002h,000h,069h,000h,0A6h,0FFh,000h
        defb 0FCh,002h,000h,055h,000h,056h,0FFh,000h
        defb 0FCh,001h,000h,06Ah,000h,0A5h,0FFh,000h
SPD_PL0_4:
        defb 0FFh,000h,000h,09Ah,000h,069h,03Fh,080h
        defb 0FFh,000h,000h,099h,000h,059h,03Fh,080h
        defb 0FFh,000h,000h,0D5h,000h,0D5h,03Fh,0C0h
        defb 0FFh,000h,000h,055h,000h,055h,03Fh,040h
        defb 0FFh,000h,000h,099h,000h,0D9h,03Fh,080h
        defb 0FFh,000h,000h,09Ah,000h,069h,03Fh,080h
        defb 0FFh,000h,000h,095h,000h,055h,03Fh,080h
        defb 0FFh,000h,000h,05Ah,000h,0A9h,03Fh,040h
SPD_PL0_5:
        defb 0FFh,000h,0C0h,026h,000h,09Ah,00Fh,060h
        defb 0FFh,000h,0C0h,026h,000h,056h,00Fh,060h
        defb 0FFh,000h,0C0h,035h,000h,075h,00Fh,070h
        defb 0FFh,000h,0C0h,015h,000h,055h,00Fh,050h
        defb 0FFh,000h,0C0h,026h,000h,076h,00Fh,060h
        defb 0FFh,000h,0C0h,026h,000h,09Ah,00Fh,060h
        defb 0FFh,000h,0C0h,025h,000h,055h,00Fh,060h
        defb 0FFh,000h,0C0h,016h,000h,0AAh,00Fh,050h
SPD_PL0_6:
        defb 0FFh,000h,0F0h,009h,000h,0A6h,003h,098h
        defb 0FFh,000h,0F0h,009h,000h,095h,003h,098h
        defb 0FFh,000h,0F0h,00Dh,000h,05Dh,003h,05Ch
        defb 0FFh,000h,0F0h,005h,000h,055h,003h,054h
        defb 0FFh,000h,0F0h,009h,000h,09Dh,003h,098h
        defb 0FFh,000h,0F0h,009h,000h,0A6h,003h,098h
        defb 0FFh,000h,0F0h,009h,000h,055h,003h,058h
        defb 0FFh,000h,0F0h,005h,000h,0AAh,003h,094h
SPD_PL0_7:
        defb 0FFh,000h,0FCh,002h,000h,069h,000h,0A6h
        defb 0FFh,000h,0FCh,002h,000h,065h,000h,066h
        defb 0FFh,000h,0FCh,003h,000h,057h,000h,057h
        defb 0FFh,000h,0FCh,001h,000h,055h,000h,055h
        defb 0FFh,000h,0FCh,002h,000h,067h,000h,066h
        defb 0FFh,000h,0FCh,002h,000h,069h,000h,0A6h
        defb 0FFh,000h,0FCh,002h,000h,055h,000h,056h
        defb 0FFh,000h,0FCh,001h,000h,06Ah,000h,0A5h
SPD_PL1_0:
        defb 0F0h,009h,003h,058h,0FFh,000h,0FFh,000h
        defb 0C0h,025h,000h,056h,0FFh,000h,0FFh,000h
        defb 0C0h,02Dh,000h,0DEh,0FFh,000h,0FFh,000h
        defb 0C0h,025h,000h,056h,0FFh,000h,0FFh,000h
        defb 0C0h,025h,000h,0D6h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,098h,0FFh,000h,0FFh,000h
        defb 0C0h,025h,000h,056h,0FFh,000h,0FFh,000h
        defb 0C0h,026h,000h,0A6h,0FFh,000h,0FFh,000h
SPD_PL1_1:
        defb 0FCh,002h,000h,056h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,000h,055h,03Fh,080h,0FFh,000h
        defb 0F0h,00Bh,000h,077h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,055h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,075h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,066h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,000h,055h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,0A9h,03Fh,080h,0FFh,000h
SPD_PL1_2:
        defb 0FFh,000h,000h,095h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,055h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,0DDh,00Fh,0E0h,0FFh,000h
        defb 0FCh,002h,000h,055h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,05Dh,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,099h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,055h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,06Ah,00Fh,060h,0FFh,000h
SPD_PL1_3:
        defb 0FFh,000h,0C0h,025h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,095h,003h,058h,0FFh,000h
        defb 0FFh,000h,000h,0B7h,003h,078h,0FFh,000h
        defb 0FFh,000h,000h,095h,003h,058h,0FFh,000h
        defb 0FFh,000h,000h,097h,003h,058h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,095h,003h,058h,0FFh,000h
        defb 0FFh,000h,000h,09Ah,003h,098h,0FFh,000h
SPD_PL1_4:
        defb 0FFh,000h,0F0h,009h,003h,058h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,056h,0FFh,000h
        defb 0FFh,000h,0C0h,02Dh,000h,0DEh,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,056h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,0D6h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,098h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,056h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,000h,0A6h,0FFh,000h
SPD_PL1_5:
        defb 0FFh,000h,0FCh,002h,000h,056h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,055h,03Fh,080h
        defb 0FFh,000h,0F0h,00Bh,000h,077h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,055h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,075h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,066h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,055h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,0A9h,03Fh,080h
SPD_PL1_6:
        defb 0FFh,000h,0FFh,000h,000h,095h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,055h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,0DDh,00Fh,0E0h
        defb 0FFh,000h,0FCh,002h,000h,055h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,05Dh,00Fh,060h
        defb 0FFh,000h,0FFh,000h,000h,099h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,055h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,06Ah,00Fh,060h
SPD_PL1_7:
        defb 0FFh,000h,0FFh,000h,0C0h,025h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,000h,095h,003h,058h
        defb 0FFh,000h,0FFh,000h,000h,0B7h,003h,078h
        defb 0FFh,000h,0FFh,000h,000h,095h,003h,058h
        defb 0FFh,000h,0FFh,000h,000h,097h,003h,058h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,000h,095h,003h,058h
        defb 0FFh,000h,0FFh,000h,000h,09Ah,003h,098h
SPD_PL2_0:
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,0D8h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,058h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,0D8h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,058h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,098h,0FFh,000h,0FFh,000h
SPD_PL2_1:
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,000h,076h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,000h,056h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,000h,076h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,000h,056h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,000h,066h,0FFh,000h,0FFh,000h
SPD_PL2_2:
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,000h,09Dh,03Fh,080h,0FFh,000h
        defb 0FFh,000h,000h,095h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,000h,09Dh,03Fh,080h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,000h,095h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,000h,099h,03Fh,080h,0FFh,000h
SPD_PL2_3:
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,0C0h,027h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0C0h,027h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,00Fh,060h,0FFh,000h
SPD_PL2_4:
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,0D8h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,058h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,0D8h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,058h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,098h,0FFh,000h
SPD_PL2_5:
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,076h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,056h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,076h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,056h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,066h,0FFh,000h
SPD_PL2_6:
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,000h,09Dh,03Fh,080h
        defb 0FFh,000h,0FFh,000h,000h,095h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,000h,09Dh,03Fh,080h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,000h,095h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,000h,099h,03Fh,080h
SPD_PL2_7:
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,0C0h,027h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,0C0h,025h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,0C0h,027h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,0C0h,025h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,00Fh,060h
SPD_PLL_0:
        defb 0FCh,002h,000h,069h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,059h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,0D5h,03Fh,0C0h,0FFh,000h
        defb 0F0h,009h,000h,055h,03Fh,040h,0FFh,000h
        defb 0F0h,009h,000h,0D9h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,069h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,055h,03Fh,080h,0FFh,000h
        defb 0FFh,000h,000h,0A5h,03Fh,080h,0FFh,000h
SPD_PLL_1:
        defb 0FFh,000h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,056h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,075h,00Fh,070h,0FFh,000h
        defb 0FCh,002h,000h,055h,00Fh,050h,0FFh,000h
        defb 0FCh,002h,000h,076h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,095h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,0C0h,029h,00Fh,060h,0FFh,000h
SPD_PLL_2:
        defb 0FFh,000h,0C0h,026h,003h,098h,0FFh,000h
        defb 0FFh,000h,000h,095h,003h,098h,0FFh,000h
        defb 0FFh,000h,000h,09Dh,003h,05Ch,0FFh,000h
        defb 0FFh,000h,000h,095h,003h,054h,0FFh,000h
        defb 0FFh,000h,000h,09Dh,003h,098h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,003h,098h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,003h,058h,0FFh,000h
        defb 0FFh,000h,0F0h,00Ah,003h,058h,0FFh,000h
SPD_PLL_3:
        defb 0FFh,000h,0F0h,009h,000h,0A6h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,066h,0FFh,000h
        defb 0FFh,000h,0C0h,027h,000h,057h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,000h,055h,0FFh,000h
        defb 0FFh,000h,0C0h,027h,000h,066h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,0A6h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,056h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,000h,096h,0FFh,000h
SPD_PLL_4:
        defb 0FFh,000h,0FCh,002h,000h,069h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,059h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,0D5h,03Fh,0C0h
        defb 0FFh,000h,0F0h,009h,000h,055h,03Fh,040h
        defb 0FFh,000h,0F0h,009h,000h,0D9h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,069h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,055h,03Fh,080h
        defb 0FFh,000h,0FFh,000h,000h,0A5h,03Fh,080h
SPD_PLL_5:
        defb 0FFh,000h,0FFh,000h,000h,09Ah,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,056h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,075h,00Fh,070h
        defb 0FFh,000h,0FCh,002h,000h,055h,00Fh,050h
        defb 0FFh,000h,0FCh,002h,000h,076h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,000h,09Ah,00Fh,060h
        defb 0FFh,000h,0FFh,000h,000h,095h,00Fh,060h
        defb 0FFh,000h,0FFh,000h,0C0h,029h,00Fh,060h
SPD_PLL_6:
        defb 0FFh,000h,0FFh,000h,0C0h,026h,003h,098h
        defb 0FFh,000h,0FFh,000h,000h,095h,003h,098h
        defb 0FFh,000h,0FFh,000h,000h,09Dh,003h,05Ch
        defb 0FFh,000h,0FFh,000h,000h,095h,003h,054h
        defb 0FFh,000h,0FFh,000h,000h,09Dh,003h,098h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,003h,098h
        defb 0FFh,000h,0FFh,000h,0C0h,025h,003h,058h
        defb 0FFh,000h,0FFh,000h,0F0h,00Ah,003h,058h
SPD_PLL_7:
        defb 0FFh,000h,0FFh,000h,0F0h,009h,000h,0A6h
        defb 0FFh,000h,0FFh,000h,0C0h,025h,000h,066h
        defb 0FFh,000h,0FFh,000h,0C0h,027h,000h,057h
        defb 0FFh,000h,0FFh,000h,0C0h,025h,000h,055h
        defb 0FFh,000h,0FFh,000h,0C0h,027h,000h,066h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,000h,0A6h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,000h,056h
        defb 0FFh,000h,0FFh,000h,0FCh,002h,000h,096h
SPD_PLR_0:
        defb 000h,09Ah,00Fh,060h,0FFh,000h,0FFh,000h
        defb 000h,099h,003h,058h,0FFh,000h,0FFh,000h
        defb 000h,0D5h,003h,0D8h,0FFh,000h,0FFh,000h
        defb 000h,055h,003h,058h,0FFh,000h,0FFh,000h
        defb 000h,099h,003h,0D8h,0FFh,000h,0FFh,000h
        defb 000h,09Ah,00Fh,060h,0FFh,000h,0FFh,000h
        defb 000h,095h,00Fh,060h,0FFh,000h,0FFh,000h
        defb 000h,096h,03Fh,080h,0FFh,000h,0FFh,000h
SPD_PLR_1:
        defb 0C0h,026h,003h,098h,0FFh,000h,0FFh,000h
        defb 0C0h,026h,000h,056h,0FFh,000h,0FFh,000h
        defb 0C0h,035h,000h,076h,0FFh,000h,0FFh,000h
        defb 0C0h,015h,000h,056h,0FFh,000h,0FFh,000h
        defb 0C0h,026h,000h,076h,0FFh,000h,0FFh,000h
        defb 0C0h,026h,003h,098h,0FFh,000h,0FFh,000h
        defb 0C0h,025h,003h,058h,0FFh,000h,0FFh,000h
        defb 0C0h,025h,00Fh,0A0h,0FFh,000h,0FFh,000h
SPD_PLR_2:
        defb 0F0h,009h,000h,0A6h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,000h,095h,03Fh,080h,0FFh,000h
        defb 0F0h,00Dh,000h,05Dh,03Fh,080h,0FFh,000h
        defb 0F0h,005h,000h,055h,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,09Dh,03Fh,080h,0FFh,000h
        defb 0F0h,009h,000h,0A6h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,000h,056h,0FFh,000h,0FFh,000h
        defb 0F0h,009h,003h,068h,0FFh,000h,0FFh,000h
SPD_PLR_3:
        defb 0FCh,002h,000h,069h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,065h,00Fh,060h,0FFh,000h
        defb 0FCh,003h,000h,057h,00Fh,060h,0FFh,000h
        defb 0FCh,001h,000h,055h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,067h,00Fh,060h,0FFh,000h
        defb 0FCh,002h,000h,069h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,055h,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,05Ah,0FFh,000h,0FFh,000h
SPD_PLR_4:
        defb 0FFh,000h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,099h,003h,058h,0FFh,000h
        defb 0FFh,000h,000h,0D5h,003h,0D8h,0FFh,000h
        defb 0FFh,000h,000h,055h,003h,058h,0FFh,000h
        defb 0FFh,000h,000h,099h,003h,0D8h,0FFh,000h
        defb 0FFh,000h,000h,09Ah,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,095h,00Fh,060h,0FFh,000h
        defb 0FFh,000h,000h,096h,03Fh,080h,0FFh,000h
SPD_PLR_5:
        defb 0FFh,000h,0C0h,026h,003h,098h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,000h,056h,0FFh,000h
        defb 0FFh,000h,0C0h,035h,000h,076h,0FFh,000h
        defb 0FFh,000h,0C0h,015h,000h,056h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,000h,076h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,003h,098h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,003h,058h,0FFh,000h
        defb 0FFh,000h,0C0h,025h,00Fh,0A0h,0FFh,000h
SPD_PLR_6:
        defb 0FFh,000h,0F0h,009h,000h,0A6h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,095h,03Fh,080h
        defb 0FFh,000h,0F0h,00Dh,000h,05Dh,03Fh,080h
        defb 0FFh,000h,0F0h,005h,000h,055h,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,09Dh,03Fh,080h
        defb 0FFh,000h,0F0h,009h,000h,0A6h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,000h,056h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,003h,068h,0FFh,000h
SPD_PLR_7:
        defb 0FFh,000h,0FCh,002h,000h,069h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,065h,00Fh,060h
        defb 0FFh,000h,0FCh,003h,000h,057h,00Fh,060h
        defb 0FFh,000h,0FCh,001h,000h,055h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,067h,00Fh,060h
        defb 0FFh,000h,0FCh,002h,000h,069h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,055h,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,05Ah,0FFh,000h
SPD_EN0_0:
        defb 0F0h,00Ah,003h,0E8h,0FFh,000h,0FFh,000h
        defb 0C0h,02Fh,000h,0FEh,0FFh,000h,0FFh,000h
        defb 000h,0AAh,000h,0EAh,03Fh,080h,0FFh,000h
        defb 000h,0FFh,000h,07Fh,03Fh,0C0h,0FFh,000h
        defb 000h,0BFh,000h,0FFh,03Fh,080h,0FFh,000h
        defb 0C0h,02Ah,000h,0EAh,0FFh,000h,0FFh,000h
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
SPD_EN0_1:
        defb 0FCh,002h,000h,0BAh,0FFh,000h,0FFh,000h
        defb 0F0h,00Bh,000h,0FFh,03Fh,080h,0FFh,000h
        defb 0C0h,02Ah,000h,0BAh,00Fh,0A0h,0FFh,000h
        defb 0C0h,03Fh,000h,0DFh,00Fh,0F0h,0FFh,000h
        defb 0C0h,02Fh,000h,0FFh,00Fh,0E0h,0FFh,000h
        defb 0F0h,00Ah,000h,0BAh,03Fh,080h,0FFh,000h
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
SPD_EN0_2:
        defb 0FFh,000h,000h,0AEh,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,0FFh,00Fh,0E0h,0FFh,000h
        defb 0F0h,00Ah,000h,0AEh,003h,0A8h,0FFh,000h
        defb 0F0h,00Fh,000h,0F7h,003h,0FCh,0FFh,000h
        defb 0F0h,00Bh,000h,0FFh,003h,0F8h,0FFh,000h
        defb 0FCh,002h,000h,0AEh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
SPD_EN0_3:
        defb 0FFh,000h,0C0h,02Bh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,000h,0BFh,003h,0F8h,0FFh,000h
        defb 0FCh,002h,000h,0ABh,000h,0AAh,0FFh,000h
        defb 0FCh,003h,000h,0FDh,000h,0FFh,0FFh,000h
        defb 0FCh,002h,000h,0FFh,000h,0FEh,0FFh,000h
        defb 0FFh,000h,000h,0ABh,003h,0A8h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
SPD_EN0_4:
        defb 0FFh,000h,0F0h,00Ah,003h,0E8h,0FFh,000h
        defb 0FFh,000h,0C0h,02Fh,000h,0FEh,0FFh,000h
        defb 0FFh,000h,000h,0AAh,000h,0EAh,03Fh,080h
        defb 0FFh,000h,000h,0FFh,000h,07Fh,03Fh,0C0h
        defb 0FFh,000h,000h,0BFh,000h,0FFh,03Fh,080h
        defb 0FFh,000h,0C0h,02Ah,000h,0EAh,0FFh,000h
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
SPD_EN0_5:
        defb 0FFh,000h,0FCh,002h,000h,0BAh,0FFh,000h
        defb 0FFh,000h,0F0h,00Bh,000h,0FFh,03Fh,080h
        defb 0FFh,000h,0C0h,02Ah,000h,0BAh,00Fh,0A0h
        defb 0FFh,000h,0C0h,03Fh,000h,0DFh,00Fh,0F0h
        defb 0FFh,000h,0C0h,02Fh,000h,0FFh,00Fh,0E0h
        defb 0FFh,000h,0F0h,00Ah,000h,0BAh,03Fh,080h
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
SPD_EN0_6:
        defb 0FFh,000h,0FFh,000h,000h,0AEh,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,0FFh,00Fh,0E0h
        defb 0FFh,000h,0F0h,00Ah,000h,0AEh,003h,0A8h
        defb 0FFh,000h,0F0h,00Fh,000h,0F7h,003h,0FCh
        defb 0FFh,000h,0F0h,00Bh,000h,0FFh,003h,0F8h
        defb 0FFh,000h,0FCh,002h,000h,0AEh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
SPD_EN0_7:
        defb 0FFh,000h,0FFh,000h,0C0h,02Bh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,000h,0BFh,003h,0F8h
        defb 0FFh,000h,0FCh,002h,000h,0ABh,000h,0AAh
        defb 0FFh,000h,0FCh,003h,000h,0FDh,000h,0FFh
        defb 0FFh,000h,0FCh,002h,000h,0FFh,000h,0FEh
        defb 0FFh,000h,0FFh,000h,000h,0ABh,003h,0A8h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
SPD_ENL_0:
        defb 0F0h,00Ah,003h,0E8h,0FFh,000h,0FFh,000h
        defb 0C0h,02Fh,000h,0FEh,0FFh,000h,0FFh,000h
        defb 000h,0AAh,000h,0EAh,0FFh,000h,0FFh,000h
        defb 000h,0FFh,000h,07Fh,03Fh,080h,0FFh,000h
        defb 000h,0AFh,000h,0FFh,03Fh,080h,0FFh,000h
        defb 0F0h,00Ah,000h,0EAh,0FFh,000h,0FFh,000h
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
SPD_ENL_1:
        defb 0FCh,002h,000h,0BAh,0FFh,000h,0FFh,000h
        defb 0F0h,00Bh,000h,0FFh,03Fh,080h,0FFh,000h
        defb 0C0h,02Ah,000h,0BAh,03Fh,080h,0FFh,000h
        defb 0C0h,03Fh,000h,0DFh,00Fh,0E0h,0FFh,000h
        defb 0C0h,02Bh,000h,0FFh,00Fh,0E0h,0FFh,000h
        defb 0FCh,002h,000h,0BAh,03Fh,080h,0FFh,000h
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
SPD_ENL_2:
        defb 0FFh,000h,000h,0AEh,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,0FFh,00Fh,0E0h,0FFh,000h
        defb 0F0h,00Ah,000h,0AEh,00Fh,0A0h,0FFh,000h
        defb 0F0h,00Fh,000h,0F7h,003h,0F8h,0FFh,000h
        defb 0F0h,00Ah,000h,0FFh,003h,0F8h,0FFh,000h
        defb 0FFh,000h,000h,0AEh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
SPD_ENL_3:
        defb 0FFh,000h,0C0h,02Bh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,000h,0BFh,003h,0F8h,0FFh,000h
        defb 0FCh,002h,000h,0ABh,003h,0A8h,0FFh,000h
        defb 0FCh,003h,000h,0FDh,000h,0FEh,0FFh,000h
        defb 0FCh,002h,000h,0BFh,000h,0FEh,0FFh,000h
        defb 0FFh,000h,0C0h,02Bh,003h,0A8h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
SPD_ENL_4:
        defb 0FFh,000h,0F0h,00Ah,003h,0E8h,0FFh,000h
        defb 0FFh,000h,0C0h,02Fh,000h,0FEh,0FFh,000h
        defb 0FFh,000h,000h,0AAh,000h,0EAh,0FFh,000h
        defb 0FFh,000h,000h,0FFh,000h,07Fh,03Fh,080h
        defb 0FFh,000h,000h,0AFh,000h,0FFh,03Fh,080h
        defb 0FFh,000h,0F0h,00Ah,000h,0EAh,0FFh,000h
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
SPD_ENL_5:
        defb 0FFh,000h,0FCh,002h,000h,0BAh,0FFh,000h
        defb 0FFh,000h,0F0h,00Bh,000h,0FFh,03Fh,080h
        defb 0FFh,000h,0C0h,02Ah,000h,0BAh,03Fh,080h
        defb 0FFh,000h,0C0h,03Fh,000h,0DFh,00Fh,0E0h
        defb 0FFh,000h,0C0h,02Bh,000h,0FFh,00Fh,0E0h
        defb 0FFh,000h,0FCh,002h,000h,0BAh,03Fh,080h
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
SPD_ENL_6:
        defb 0FFh,000h,0FFh,000h,000h,0AEh,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,0FFh,00Fh,0E0h
        defb 0FFh,000h,0F0h,00Ah,000h,0AEh,00Fh,0A0h
        defb 0FFh,000h,0F0h,00Fh,000h,0F7h,003h,0F8h
        defb 0FFh,000h,0F0h,00Ah,000h,0FFh,003h,0F8h
        defb 0FFh,000h,0FFh,000h,000h,0AEh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
SPD_ENL_7:
        defb 0FFh,000h,0FFh,000h,0C0h,02Bh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,000h,0BFh,003h,0F8h
        defb 0FFh,000h,0FCh,002h,000h,0ABh,003h,0A8h
        defb 0FFh,000h,0FCh,003h,000h,0FDh,000h,0FEh
        defb 0FFh,000h,0FCh,002h,000h,0BFh,000h,0FEh
        defb 0FFh,000h,0FFh,000h,0C0h,02Bh,003h,0A8h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
SPD_ENR_0:
        defb 0F0h,00Ah,003h,0E8h,0FFh,000h,0FFh,000h
        defb 0C0h,02Fh,000h,0FEh,0FFh,000h,0FFh,000h
        defb 0C0h,02Ah,000h,0EAh,03Fh,080h,0FFh,000h
        defb 000h,0BFh,000h,07Fh,03Fh,0C0h,0FFh,000h
        defb 000h,0BFh,000h,0FEh,03Fh,080h,0FFh,000h
        defb 0C0h,02Ah,003h,0E8h,0FFh,000h,0FFh,000h
        defb 0FCh,002h,00Fh,060h,0FFh,000h,0FFh,000h
SPD_ENR_1:
        defb 0FCh,002h,000h,0BAh,0FFh,000h,0FFh,000h
        defb 0F0h,00Bh,000h,0FFh,03Fh,080h,0FFh,000h
        defb 0F0h,00Ah,000h,0BAh,00Fh,0A0h,0FFh,000h
        defb 0C0h,02Fh,000h,0DFh,00Fh,0F0h,0FFh,000h
        defb 0C0h,02Fh,000h,0FFh,00Fh,0A0h,0FFh,000h
        defb 0F0h,00Ah,000h,0BAh,0FFh,000h,0FFh,000h
        defb 0FFh,000h,003h,098h,0FFh,000h,0FFh,000h
SPD_ENR_2:
        defb 0FFh,000h,000h,0AEh,03Fh,080h,0FFh,000h
        defb 0FCh,002h,000h,0FFh,00Fh,0E0h,0FFh,000h
        defb 0FCh,002h,000h,0AEh,003h,0A8h,0FFh,000h
        defb 0F0h,00Bh,000h,0F7h,003h,0FCh,0FFh,000h
        defb 0F0h,00Bh,000h,0FFh,003h,0E8h,0FFh,000h
        defb 0FCh,002h,000h,0AEh,03Fh,080h,0FFh,000h
        defb 0FFh,000h,0C0h,026h,0FFh,000h,0FFh,000h
SPD_ENR_3:
        defb 0FFh,000h,0C0h,02Bh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,000h,0BFh,003h,0F8h,0FFh,000h
        defb 0FFh,000h,000h,0ABh,000h,0AAh,0FFh,000h
        defb 0FCh,002h,000h,0FDh,000h,0FFh,0FFh,000h
        defb 0FCh,002h,000h,0FFh,000h,0FAh,0FFh,000h
        defb 0FFh,000h,000h,0ABh,00Fh,0A0h,0FFh,000h
        defb 0FFh,000h,0F0h,009h,03Fh,080h,0FFh,000h
SPD_ENR_4:
        defb 0FFh,000h,0F0h,00Ah,003h,0E8h,0FFh,000h
        defb 0FFh,000h,0C0h,02Fh,000h,0FEh,0FFh,000h
        defb 0FFh,000h,0C0h,02Ah,000h,0EAh,03Fh,080h
        defb 0FFh,000h,000h,0BFh,000h,07Fh,03Fh,0C0h
        defb 0FFh,000h,000h,0BFh,000h,0FEh,03Fh,080h
        defb 0FFh,000h,0C0h,02Ah,003h,0E8h,0FFh,000h
        defb 0FFh,000h,0FCh,002h,00Fh,060h,0FFh,000h
SPD_ENR_5:
        defb 0FFh,000h,0FCh,002h,000h,0BAh,0FFh,000h
        defb 0FFh,000h,0F0h,00Bh,000h,0FFh,03Fh,080h
        defb 0FFh,000h,0F0h,00Ah,000h,0BAh,00Fh,0A0h
        defb 0FFh,000h,0C0h,02Fh,000h,0DFh,00Fh,0F0h
        defb 0FFh,000h,0C0h,02Fh,000h,0FFh,00Fh,0A0h
        defb 0FFh,000h,0F0h,00Ah,000h,0BAh,0FFh,000h
        defb 0FFh,000h,0FFh,000h,003h,098h,0FFh,000h
SPD_ENR_6:
        defb 0FFh,000h,0FFh,000h,000h,0AEh,03Fh,080h
        defb 0FFh,000h,0FCh,002h,000h,0FFh,00Fh,0E0h
        defb 0FFh,000h,0FCh,002h,000h,0AEh,003h,0A8h
        defb 0FFh,000h,0F0h,00Bh,000h,0F7h,003h,0FCh
        defb 0FFh,000h,0F0h,00Bh,000h,0FFh,003h,0E8h
        defb 0FFh,000h,0FCh,002h,000h,0AEh,03Fh,080h
        defb 0FFh,000h,0FFh,000h,0C0h,026h,0FFh,000h
SPD_ENR_7:
        defb 0FFh,000h,0FFh,000h,0C0h,02Bh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,000h,0BFh,003h,0F8h
        defb 0FFh,000h,0FFh,000h,000h,0ABh,000h,0AAh
        defb 0FFh,000h,0FCh,002h,000h,0FDh,000h,0FFh
        defb 0FFh,000h,0FCh,002h,000h,0FFh,000h,0FAh
        defb 0FFh,000h,0FFh,000h,000h,0ABh,00Fh,0A0h
        defb 0FFh,000h,0FFh,000h,0F0h,009h,03Fh,080h
SPD_EX0_0:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FCh,001h,0CFh,030h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,03Fh,040h,0FFh,000h,0FFh,000h
        defb 0FCh,003h,0CFh,010h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_1:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,033h,04Ch,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0CFh,010h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,033h,0C4h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_2:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0CCh,013h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0F3h,004h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0CCh,031h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_3:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0F3h,004h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,0FCh,001h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0F3h,00Ch,03Fh,040h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_4:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FCh,001h,0CFh,030h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,0FCh,003h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_5:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,033h,04Ch,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,033h,0C4h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_6:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0CCh,013h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0F3h,004h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0CCh,031h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX0_7:
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0F3h,004h,03Fh,0C0h
        defb 0FFh,000h,0FFh,000h,0FCh,001h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0F3h,00Ch,03Fh,040h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0FFh,000h,0FFh,000h
SPD_EX1_0:
        defb 0F3h,00Ch,0F3h,004h,0FFh,000h,0FFh,000h
        defb 0FCh,001h,00Fh,0D0h,0FFh,000h,0FFh,000h
        defb 0C0h,01Dh,003h,05Ch,0FFh,000h,0FFh,000h
        defb 0F0h,00Dh,00Fh,0D0h,0FFh,000h,0FFh,000h
        defb 0FCh,001h,0CFh,030h,0FFh,000h,0FFh,000h
        defb 0F3h,00Ch,0F3h,004h,0FFh,000h,0FFh,000h
SPD_EX1_1:
        defb 0FCh,003h,0FCh,001h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,003h,074h,0FFh,000h,0FFh,000h
        defb 0F0h,007h,000h,057h,0FFh,000h,0FFh,000h
        defb 0FCh,003h,003h,074h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,033h,04Ch,0FFh,000h,0FFh,000h
        defb 0FCh,003h,0FCh,001h,0FFh,000h,0FFh,000h
SPD_EX1_2:
        defb 0FFh,000h,03Fh,0C0h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,0C0h,01Dh,0FFh,000h,0FFh,000h
        defb 0FCh,001h,000h,0D5h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,000h,0DDh,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0CCh,013h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,03Fh,0C0h,03Fh,040h,0FFh,000h
SPD_EX1_3:
        defb 0FFh,000h,0CFh,030h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,0F0h,007h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,000h,075h,00Fh,070h,0FFh,000h
        defb 0FFh,000h,0C0h,037h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,0F3h,004h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,0CFh,030h,0CFh,010h,0FFh,000h
SPD_EX1_4:
        defb 0FFh,000h,0F3h,00Ch,0F3h,004h,0FFh,000h
        defb 0FFh,000h,0FCh,001h,00Fh,0D0h,0FFh,000h
        defb 0FFh,000h,0C0h,01Dh,003h,05Ch,0FFh,000h
        defb 0FFh,000h,0F0h,00Dh,00Fh,0D0h,0FFh,000h
        defb 0FFh,000h,0FCh,001h,0CFh,030h,0FFh,000h
        defb 0FFh,000h,0F3h,00Ch,0F3h,004h,0FFh,000h
SPD_EX1_5:
        defb 0FFh,000h,0FCh,003h,0FCh,001h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,003h,074h,0FFh,000h
        defb 0FFh,000h,0F0h,007h,000h,057h,0FFh,000h
        defb 0FFh,000h,0FCh,003h,003h,074h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,033h,04Ch,0FFh,000h
        defb 0FFh,000h,0FCh,003h,0FCh,001h,0FFh,000h
SPD_EX1_6:
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,03Fh,040h
        defb 0FFh,000h,0FFh,000h,0C0h,01Dh,0FFh,000h
        defb 0FFh,000h,0FCh,001h,000h,0D5h,03Fh,0C0h
        defb 0FFh,000h,0FFh,000h,000h,0DDh,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0CCh,013h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,03Fh,040h
SPD_EX1_7:
        defb 0FFh,000h,0FFh,000h,0CFh,030h,0CFh,010h
        defb 0FFh,000h,0FFh,000h,0F0h,007h,03Fh,040h
        defb 0FFh,000h,0FFh,000h,000h,075h,00Fh,070h
        defb 0FFh,000h,0FFh,000h,0C0h,037h,03Fh,040h
        defb 0FFh,000h,0FFh,000h,0F3h,004h,03Fh,0C0h
        defb 0FFh,000h,0FFh,000h,0CFh,030h,0CFh,010h
SPD_EX2_0:
        defb 0CFh,010h,0FCh,003h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,03Fh,040h,0FFh,000h,0FFh,000h
        defb 03Fh,0C0h,0FFh,000h,03Fh,040h,0FFh,000h
        defb 0FCh,003h,0FFh,000h,0FFh,000h,0FFh,000h
        defb 0CFh,010h,0FCh,001h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,03Fh,0C0h,0FFh,000h,0FFh,000h
SPD_EX2_1:
        defb 0F3h,004h,0FFh,000h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,0CFh,010h,0FFh,000h,0FFh,000h
        defb 0CFh,030h,0FFh,000h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,03Fh,0C0h,0FFh,000h,0FFh,000h
        defb 0F3h,004h,0FFh,000h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,0CFh,030h,0FFh,000h,0FFh,000h
SPD_EX2_2:
        defb 0FCh,001h,0FFh,000h,0CFh,030h,0FFh,000h
        defb 0FFh,000h,0F3h,004h,0FFh,000h,0FFh,000h
        defb 0F3h,00Ch,0FFh,000h,0F3h,004h,0FFh,000h
        defb 0FFh,000h,0CFh,030h,0FFh,000h,0FFh,000h
        defb 0FCh,001h,0FFh,000h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,0F3h,00Ch,0FFh,000h,0FFh,000h
SPD_EX2_3:
        defb 0FFh,000h,03Fh,040h,0F3h,00Ch,0FFh,000h
        defb 0FFh,000h,0FCh,001h,0FFh,000h,0FFh,000h
        defb 0FCh,003h,0FFh,000h,0FCh,001h,0FFh,000h
        defb 0FFh,000h,0F3h,00Ch,0FFh,000h,0FFh,000h
        defb 0FFh,000h,03Fh,040h,0F3h,004h,0FFh,000h
        defb 0FFh,000h,0FCh,003h,0FFh,000h,0FFh,000h
SPD_EX2_4:
        defb 0FFh,000h,0CFh,010h,0FCh,003h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,03Fh,040h,0FFh,000h
        defb 0FFh,000h,03Fh,0C0h,0FFh,000h,03Fh,040h
        defb 0FFh,000h,0FCh,003h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0CFh,010h,0FCh,001h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,0FFh,000h
SPD_EX2_5:
        defb 0FFh,000h,0F3h,004h,0FFh,000h,03Fh,0C0h
        defb 0FFh,000h,0FFh,000h,0CFh,010h,0FFh,000h
        defb 0FFh,000h,0CFh,030h,0FFh,000h,0CFh,010h
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,0F3h,004h,0FFh,000h,03Fh,040h
        defb 0FFh,000h,0FFh,000h,0CFh,030h,0FFh,000h
SPD_EX2_6:
        defb 0FFh,000h,0FCh,001h,0FFh,000h,0CFh,030h
        defb 0FFh,000h,0FFh,000h,0F3h,004h,0FFh,000h
        defb 0FFh,000h,0F3h,00Ch,0FFh,000h,0F3h,004h
        defb 0FFh,000h,0FFh,000h,0CFh,030h,0FFh,000h
        defb 0FFh,000h,0FCh,001h,0FFh,000h,0CFh,010h
        defb 0FFh,000h,0FFh,000h,0F3h,00Ch,0FFh,000h
SPD_EX2_7:
        defb 0FFh,000h,0FFh,000h,03Fh,040h,0F3h,00Ch
        defb 0FFh,000h,0FFh,000h,0FCh,001h,0FFh,000h
        defb 0FFh,000h,0FCh,003h,0FFh,000h,0FCh,001h
        defb 0FFh,000h,0FFh,000h,0F3h,00Ch,0FFh,000h
        defb 0FFh,000h,0FFh,000h,03Fh,040h,0F3h,004h
        defb 0FFh,000h,0FFh,000h,0FCh,003h,0FFh,000h
SPD_PB_0:
        defb 0CFh,030h,0FCh,003h,0FFh,000h,0FFh,000h
        defb 0CFh,030h,0FCh,003h,0FFh,000h,0FFh,000h
SPD_PB_1:
        defb 0F3h,00Ch,0FFh,000h,03Fh,0C0h,0FFh,000h
        defb 0F3h,00Ch,0FFh,000h,03Fh,0C0h,0FFh,000h
SPD_PB_2:
        defb 0FCh,003h,0FFh,000h,0CFh,030h,0FFh,000h
        defb 0FCh,003h,0FFh,000h,0CFh,030h,0FFh,000h
SPD_PB_3:
        defb 0FFh,000h,03Fh,0C0h,0F3h,00Ch,0FFh,000h
        defb 0FFh,000h,03Fh,0C0h,0F3h,00Ch,0FFh,000h
SPD_PB_4:
        defb 0FFh,000h,0CFh,030h,0FCh,003h,0FFh,000h
        defb 0FFh,000h,0CFh,030h,0FCh,003h,0FFh,000h
SPD_PB_5:
        defb 0FFh,000h,0F3h,00Ch,0FFh,000h,03Fh,0C0h
        defb 0FFh,000h,0F3h,00Ch,0FFh,000h,03Fh,0C0h
SPD_PB_6:
        defb 0FFh,000h,0FCh,003h,0FFh,000h,0CFh,030h
        defb 0FFh,000h,0FCh,003h,0FFh,000h,0CFh,030h
SPD_PB_7:
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,0F3h,00Ch
        defb 0FFh,000h,0FFh,000h,03Fh,0C0h,0F3h,00Ch
SPD_EB_0:
        defb 0FFh,000h,00Fh,070h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,00Fh,0D0h,0FFh,000h,0FFh,000h
SPD_EB_1:
        defb 0FFh,000h,0C3h,01Ch,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0C3h,034h,0FFh,000h,0FFh,000h
SPD_EB_2:
        defb 0FFh,000h,0F0h,007h,0FFh,000h,0FFh,000h
        defb 0FFh,000h,0F0h,00Dh,0FFh,000h,0FFh,000h
SPD_EB_3:
        defb 0FFh,000h,0FCh,001h,03Fh,0C0h,0FFh,000h
        defb 0FFh,000h,0FCh,003h,03Fh,040h,0FFh,000h
SPD_EB_4:
        defb 0FFh,000h,0FFh,000h,00Fh,070h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,00Fh,0D0h,0FFh,000h
SPD_EB_5:
        defb 0FFh,000h,0FFh,000h,0C3h,01Ch,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0C3h,034h,0FFh,000h
SPD_EB_6:
        defb 0FFh,000h,0FFh,000h,0F0h,007h,0FFh,000h
        defb 0FFh,000h,0FFh,000h,0F0h,00Dh,0FFh,000h
SPD_EB_7:
        defb 0FFh,000h,0FFh,000h,0FCh,001h,03Fh,0C0h
        defb 0FFh,000h,0FFh,000h,0FCh,003h,03Fh,040h
MAPDATA:
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0A9h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,0A9h,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h,004h,004h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,095h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,046h,0AAh,040h,040h,040h,040h,040h,040h,0A9h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,006h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,044h,040h,040h,040h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,015h,000h,000h,050h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,005h,06Ah,004h,004h,044h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,095h,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,05Ah,0AAh,0AAh
        defb 095h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,0AAh,0A9h
        defb 044h,06Ah,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,004h,05Ah,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,005h,0AAh,0A9h
        defb 000h,01Ah,0AAh,051h,0AAh,0AAh,0AAh,0AAh,015h,0AAh,051h,011h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,055h,06Ah,000h,001h,0AAh,0A9h
        defb 040h,045h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,095h,055h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,056h,040h,040h,0AAh,0A9h
        defb 000h,001h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,011h,000h,000h,0AAh,0A9h
        defb 004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,044h,004h,0AAh,0A9h
        defb 000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,0AAh,0A5h
        defb 040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,055h,064h
        defb 000h,001h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,011h,010h
        defb 004h,006h,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h
        defb 000h,016h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 040h,046h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h
        defb 000h,01Ah,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 004h,05Ah,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h
        defb 011h,01Ah,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 055h,06Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,01Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,06Ah,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,05Ah,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,094h,045h,0AAh,0AAh,004h,06Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,050h,001h,0AAh,0A9h,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,0AAh,0A9h,040h,06Ah,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,0AAh,0A9h,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,044h,004h,0AAh,0A9h,004h,06Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,050h,001h,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,094h,045h,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,090h,001h,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,0AAh,094h,005h,0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,016h,0AAh,0AAh,091h,015h,0AAh,0AAh,06Ah,0AAh,011h,011h,011h,011h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,054h,045h,0AAh,095h,0A5h,05Ah,0AAh,0AAh,0AAh,0AAh,055h,055h,055h,055h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,010h,016h,0AAh,091h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,010h,001h,0AAh,091h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,054h,045h,0AAh,095h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,016h,0AAh,0AAh,0AAh,0AAh,055h,0AAh,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,0AAh,0AAh,0AAh,044h,05Ah,0AAh,054h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,095h,010h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,044h,040h,0AAh,0A9h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,0AAh,0A5h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,004h,004h,004h,004h,0AAh,0A4h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,056h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,011h,05Ah,000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,094h,045h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,040h,040h,0AAh,0A4h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,090h,001h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,006h,0AAh,094h,004h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h,0AAh,0A4h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,090h,000h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,045h,0AAh,094h,040h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,040h,040h,0AAh,0A9h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,090h,000h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,050h,000h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,06Ah,094h,004h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,094h,004h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,01Ah,090h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,05Ah,040h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,016h,050h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,05Ah,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,006h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,094h,004h,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,050h,000h,055h,055h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,044h,05Ah,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,046h,0AAh,040h,040h,040h,040h,044h,044h,0AAh,0A9h
        defb 0AAh,0AAh,0AAh,0AAh,015h,0AAh,050h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,0AAh,0A5h
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,044h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h,004h,004h,0AAh,0A4h
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,095h,001h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,090h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A9h,045h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,094h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h,000h,000h,0AAh,090h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h,004h,004h,0AAh,0A4h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,000h,000h,0AAh,0A5h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,040h,040h,040h,040h,0AAh,0A4h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,0A9h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h,044h,004h,0AAh,0A9h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,050h,000h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,090h,000h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h,094h,004h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,040h,040h,0A4h,040h,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh
        defb 055h,06Ah,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h,094h,004h,0AAh,0AAh
        defb 011h,016h,0AAh,095h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,011h,06Ah,000h,000h,000h,000h,090h,000h,0AAh,0AAh
        defb 040h,046h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,0AAh
        defb 000h,001h,0A9h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,0AAh,0A9h
        defb 004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,004h,004h,004h,004h,0AAh,0A4h
        defb 000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h,0AAh,0A5h
        defb 040h,040h,040h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,040h,040h,0AAh,0A4h
        defb 000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,0AAh,0A5h
        defb 004h,004h,004h,004h,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,006h,004h,004h,004h,004h,0AAh,0A4h
        defb 000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,0AAh,0A5h
        defb 040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,040h,040h,0AAh,0A9h
        defb 000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,0AAh,0A9h
        defb 004h,004h,004h,004h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,044h,004h,0AAh,0A9h
        defb 000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,01Ah,000h,000h,000h,000h,0AAh,0A5h
        defb 040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,06Ah,040h,040h,040h,040h,0AAh,0A4h
        defb 000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,011h,0AAh,000h,001h,000h,000h,0AAh,090h
        defb 004h,004h,004h,004h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,004h,045h,004h,004h,0AAh,094h
        defb 000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,056h,000h,000h,0AAh,090h
        defb 040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,0AAh,094h
        defb 000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,0AAh,091h
        defb 004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,044h,004h,0AAh,0A5h
        defb 000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,055h,011h,0AAh,0AAh
        defb 040h,040h,040h,040h,0A9h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,0AAh
        defb 000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,004h,004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,000h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 040h,040h,040h,040h,094h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,000h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,004h,004h,004h,094h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A9h,056h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,000h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,0A5h,011h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 040h,040h,040h,040h,094h,040h,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,094h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,000h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,050h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,004h,004h,004h,0A4h,044h,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,000h,000h,000h,0A9h,050h,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 040h,044h,040h,040h,0AAh,094h,0AAh,0AAh,055h,06Ah,06Ah,0A9h,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,015h,000h,000h,0AAh,050h,0AAh,0AAh,011h,016h,0AAh,0A5h,050h,001h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,05Ah,004h,004h,0A5h,044h,0AAh,0AAh,004h,005h,0AAh,094h,094h,005h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 001h,0AAh,000h,000h,091h,000h,06Ah,0AAh,000h,001h,06Ah,050h,090h,001h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 040h,06Ah,040h,040h,094h,040h,05Ah,0AAh,040h,040h,06Ah,040h,094h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 001h,06Ah,000h,000h,050h,000h,016h,0AAh,000h,000h,069h,000h,090h,001h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,05Ah,004h,004h,044h,004h,005h,0AAh,004h,004h,0A9h,044h,0A4h,045h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,016h,000h,000h,050h,000h,001h,06Ah,000h,000h,0A9h,000h,0A9h,056h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 040h,046h,040h,040h,094h,040h,040h,06Ah,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 000h,016h,000h,000h,0A5h,051h,000h,01Ah,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 004h,006h,044h,004h,0AAh,095h,004h,006h,004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 001h,01Ah,050h,000h,0AAh,0AAh,000h,001h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 045h,06Ah,094h,044h,06Ah,0AAh,040h,040h,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 05Ah,0AAh,0A5h,055h,01Ah,0AAh,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,06Ah,040h,040h,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,01Ah,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,090h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,040h,040h,094h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,050h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,006h,004h,004h,004h,004h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,005h,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,006h,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,054h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,010h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,054h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h,000h,000h,000h,000h,0A9h,010h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h,004h,004h,004h,004h,0A9h,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,040h,06Ah,040h,040h,040h,040h,040h,040h,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,006h,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,0A4h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0A5h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0A4h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0A9h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h,004h,004h,0A9h,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,000h,000h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h,004h,004h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,095h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,046h,0AAh,040h,040h,040h,040h,040h,040h,0A9h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,005h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h,040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h,000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,006h,0AAh,004h,004h,004h,004h,004h,004h,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,044h,040h,040h,040h,040h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,015h,000h,000h,050h,000h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,005h,06Ah,004h,004h,044h,004h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,095h,0AAh,0AAh,0AAh
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,045h,040h,040h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,05Ah,0AAh,0AAh
        defb 095h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,0AAh,0A9h
        defb 044h,06Ah,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,004h,05Ah,044h,004h,0AAh,0A9h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,005h,0AAh,0A9h
        defb 000h,01Ah,0AAh,051h,0AAh,0AAh,0AAh,0AAh,015h,0AAh,051h,011h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,055h,06Ah,000h,001h,0AAh,0A9h
        defb 040h,045h,0AAh,040h,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,095h,055h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,044h,056h,040h,040h,0AAh,0A9h
        defb 000h,001h,0AAh,050h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,011h,000h,000h,0AAh,0A9h
        defb 004h,004h,0AAh,044h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,044h,004h,0AAh,0A9h
        defb 000h,000h,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,0AAh,0A5h
        defb 040h,040h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,055h,064h
        defb 000h,001h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,011h,010h
        defb 004h,006h,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h
        defb 000h,016h,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 040h,046h,0AAh,094h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,040h,040h,040h,040h
        defb 000h,01Ah,0AAh,090h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 004h,05Ah,0AAh,0A4h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,004h,004h,004h,004h,004h,004h
        defb 011h,01Ah,0AAh,0A5h,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,000h,001h,000h,000h,000h,000h
        defb 055h,06Ah,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,040h,040h,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,001h,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,005h,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,016h,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,046h,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,000h,01Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,004h,05Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,040h,06Ah,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,05Ah,0AAh,0AAh,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,094h,045h,0AAh,0AAh,004h,06Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,050h,001h,0AAh,0A9h,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,05Ah,0AAh,040h,040h,0AAh,0A9h,040h,06Ah,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,01Ah,0AAh,000h,000h,0AAh,0A9h,001h,06Ah,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,06Ah,0AAh,044h,004h,0AAh,0A9h,004h,06Ah,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,050h,001h,0AAh,0AAh,001h,0AAh,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,094h,045h,0AAh,0AAh,045h,0AAh,040h,040h,040h,040h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,090h,001h,0AAh,0AAh,016h,0AAh,000h,000h,000h,000h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,056h,0AAh,0AAh,094h,005h,0AAh,0AAh,05Ah,0AAh,004h,004h,004h,004h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0A5h,016h,0AAh,0AAh,091h,015h,0AAh,0AAh,06Ah,0AAh,011h,011h,011h,011h
        defb 0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,0AAh,054h,045h,0AAh,095h,0A5h,05Ah,0AAh,0AAh,0AAh,0AAh,055h,055h,055h,055h
; ---------------------------------------------------------------------
; RAM variables (not part of the file)
; ---------------------------------------------------------------------
VARS        equ $
rngseed   equ VARS+0
tick      equ VARS+1
kheld     equ VARS+2
joyon     equ VARS+3
srow      equ VARS+4
W0        equ VARS+5
scrollc   equ VARS+7
px        equ VARS+8
py        equ VARS+9
plstate   equ VARS+10
plexp     equ VARS+11
invuln    equ VARS+12
loopt     equ VARS+13
loops     equ VARS+14
lives     equ VARS+15
firecd    equ VARS+16
inkeys    equ VARS+17
stage     equ VARS+18
wavecnt   equ VARS+19
spawncd   equ VARS+20
dirty     equ VARS+21
gover     equ VARS+22
nsaved    equ VARS+23
savep     equ VARS+24
ds_x      equ VARS+26
ds_h      equ VARS+27
ds_skip   equ VARS+28
ds_rows   equ VARS+29
ds_tab    equ VARS+30
pr_w      equ VARS+32
pr_h      equ VARS+33
t1        equ VARS+34
t2        equ VARS+35
t3        equ VARS+36
SAVESP    equ VARS+37
SCORE     equ VARS+39
HISCORE   equ VARS+45
STAGEBUF  equ VARS+51
LOOPSTR   equ VARS+53
t4        equ VARS+56
t5        equ VARS+57
txtn      equ VARS+58
txtp      equ VARS+59
gocnt     equ VARS+61
TXTSAVE   equ VARS+62
POLV      equ VARS+212
SEARCH    equ VARS+213
PROBE     equ VARS+214
HTRIM     equ VARS+215
KSP       equ VARS+216
LSP       equ VARS+218
blitreq   equ VARS+220
blitstage equ VARS+221
blitdone  equ VARS+222
LSTACK    equ VARS+223
KSTACK    equ VARS+479
ENEMS     equ VARS+543
PBULS     equ VARS+575
EBULS     equ VARS+584
SAVEBUF   equ VARS+596
VEND      equ VARS+1076
LSTACKTOP equ LSTACK+256
KSTACKTOP equ KSTACK+64
STACKTOP    equ VEND+160
