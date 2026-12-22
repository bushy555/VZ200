; Originally supplied by James Diffendaffer.
; Lingered for ~16 years, during which I fiddled with it a few times. gave up mostly.
; Aug 26, working on a DAC (port 12) connected to the printer port.
;
;
;
;
;;*********************************************
;* WilliamTell.z80
;*********************************************
;* Description:
;*  Plays the William Tell Overture through a DAC
;*  attached to the Laser/VZ parallel port.
;*  A direct translation from the 6809 code to the Z80.
;*  Code order altered from 6809 version.
;*  Original code published in Color Computer News July 1982 Issue
;*
;* Author:  James Diffendaffer (z80 version)
;*
;* To Do:
;*  Adjust NOTE code for little endian?
;*  Check song data for other big to little endian issues
;*  This could probably use some optimization
;*  Test with real DAC hardware
;*  Adjust wave/note/song playback speed for VZ & Z80
;*
;* NOTES:
;*  Assembles with tasm3.1 assembler.  Build VZ file with following commands.
;*	tasm31 -80 -b WilliamTell.z80 WilliamTell.obj
;*  copy WilliamTell.obj will.obj
;*  rbinary will.obj will.vz
;*  
;* Version History:
;*  1.1 - 09/19/2010 Corrected assembler command line in header and changed play code
;*  1.0 - 08/17/2010 Cleaned up the code, order doesn't match 6809 code anymore, added macros and fixed errors in comments.
;*  0.9 - 08/17/2010 Revised code to automatically align wave table on 256 byte memory page.
;*  0.8 - 08/16/2010 Revised header and added unverified music data.
;*  0.7 - 08/16/2010 Saving the duration had been left out of READ and fixed first line of music data from dump listing,
;*                   added macro in NOTE 
;*  0.6	- 08/16/2010 Cleaned up header content, added comments
;*  0.5 - 08/16/2010 Aligned waveform table on 256 byte boundary. Made additional little endian fixes to note/wave play code
;*	0.4 - 08/03/2010 Altered voice pointer code for little endian in the note/wave play routine
;*  0.3 - 08/02/2010 Fixed tests for status bits not being set with instructions used, optimized some code
;*  0.2 - 08/02/2010 save registers on entry, restore on exit
;*  0.1 - 08/01/2010 Initial Build
;
;
;
;
;
; **************************************************************
; WILLIAM TELL OVERTURE - VZ200/VZ300 8-BIT DAC VERSION
; **************************************************************
; PASMO source
; Entry point: $8000
; Output: 8-bit DAC connected to printer port 12
; Four-voice wavetable synthesis
;
; Corrections made for the VZ200 conversion:
; - Removed all TASM #define directives.
; - Uses OUT (12),A directly.
; - Corrected the music-record parser.
; - Records are four note bytes followed by one duration byte.
; - Corrected register restoration.
; - Replaced the broken voice-byte summing with actual wavetable lookup.
; - Four 6-bit waveform values are summed to an 8-bit DAC value.
; - All variables and data are placed after executable code.
; - JP used instead of JR.
;

        ORG $8000
        JP MUSIC

; --------------------------------------------------------------
; INITIALISE PLAYER
; --------------------------------------------------------------

; --------------------------------------------------------------
; READ ONE MUSIC RECORD
; Actual data format is:
;   note 1, note 2, note 3, note 4, duration
; The previous version incorrectly treated the first byte as duration,
; which made the second record appear to be the end marker.
; Returns Z when duration is zero.
; --------------------------------------------------------------
READ_RECORD:
        LD IX,(MUWORK)
        LD B,0

        LD C,(IX)
        INC IX
        LD IY,TABL
        ADD IY,BC
        LD H,(IY)
        LD L,(IY+1)
        LD (INC1),HL

        LD C,(IX)
        INC IX
        LD IY,TABL
        ADD IY,BC
        LD H,(IY)
        LD L,(IY+1)
        LD (INC2),HL

        LD C,(IX)
        INC IX
        LD IY,TABL
        ADD IY,BC
        LD H,(IY)
        LD L,(IY+1)
        LD (INC3),HL

        LD C,(IX)
        INC IX
        LD IY,TABL
        ADD IY,BC
        LD H,(IY)
        LD L,(IY+1)
        LD (INC4),HL

        LD A,(IX)
        INC IX
        LD (DUR),A
        LD (MUWORK),IX
        OR A
        RET

; --------------------------------------------------------------
; PLAY CURRENT FOUR-VOICE NOTE
; WFT is page aligned. Each waveform value is 0..63, therefore the
; sum of four voices is 0..252 and cannot wrap the 8-bit accumulator.
; --------------------------------------------------------------
PLAY_NOTE:
        LD B,$68

PLAY_SAMPLE:
        LD HL,(PHASE1)
        LD DE,(INC1)
        ADD HL,DE
        LD (PHASE1),HL
        LD L,H
        LD H,WFT/256
        LD A,(HL)
        LD C,A

        LD HL,(PHASE2)
        LD DE,(INC2)
        ADD HL,DE
        LD (PHASE2),HL
        LD L,H
        LD H,WFT/256
        LD A,(HL)
        ADD A,C
        LD C,A

        LD HL,(PHASE3)
        LD DE,(INC3)
        ADD HL,DE
        LD (PHASE3),HL
        LD L,H
        LD H,WFT/256
        LD A,(HL)
        ADD A,C
        LD C,A

        LD HL,(PHASE4)
        LD DE,(INC4)
        ADD HL,DE
        LD (PHASE4),HL
        LD L,H
        LD H,WFT/256
        LD A,(HL)
        ADD A,C

        OUT (12),A

        DJNZ PLAY_PADDING

        LD B,$68
        LD A,(DUR)
        DEC A
        LD (DUR),A
        JP Z,NOTE_FINISHED
        JP PLAY_SAMPLE

PLAY_PADDING:
        NOP
        NOP
        NOP
        JP PLAY_SAMPLE

NOTE_FINISHED:
        RET

; --------------------------------------------------------------
; MAIN PROGRAM
; --------------------------------------------------------------
MUSIC:
        DI
        PUSH HL
        PUSH BC
        PUSH AF
        PUSH IX
        PUSH IY


        LD HL,0
        LD (PHASE1),HL
        LD (PHASE2),HL
        LD (PHASE3),HL
        LD (PHASE4),HL

        LD HL,MSTRT
        LD (MUWORK),HL

        LD A,$80
        OUT (12),A

MUSIC_LOOP:
        CALL READ_RECORD
        JP Z,MUSIC_FINISHED
        CALL PLAY_NOTE
        JP MUSIC_LOOP

MUSIC_FINISHED:
        LD A,$80
        OUT (12),A

        POP IY
        POP IX
        POP AF
        POP BC
        POP HL
        EI
        RET

; **************************************************************
; VARIABLES AND DATA
; All DB/DW data is after executable code.
; **************************************************************
MUWORK: DW 0
DUR:    DB 0
PHASE1: DW 0
PHASE2: DW 0
PHASE3: DW 0
PHASE4: DW 0
INC1:   DW 0
INC2:   DW 0
INC3:   DW 0
INC4:   DW 0

; WFT must start on a 256-byte boundary.
IF ($%256 != 0)
        ORG (($/256)*256)+256
ENDIF

WFT:
	DB	$0D,$0E,$0F,$11,$12,$14,$15,$16 
	DB	$18,$19,$1B,$1C,$1D,$1F,$20,$22 
	DB	$23,$26,$27,$29,$2A,$2B,$2D,$2E 
	DB	$30,$31,$32,$34,$35,$37,$38,$38 
	DB	$39,$3B,$3B,$3C,$3C,$3E,$3E,$3E 
	DB	$3F,$3F,$3F,$3F,$3F,$3F,$3F,$3E 
	DB	$3E,$3E,$3C,$3C,$3B,$3B,$39,$38 
	DB	$37,$37,$35,$34,$32,$31,$30,$2E 
	DB	$2E,$2D,$2B,$2A,$29,$27,$26,$24 
	DB	$23,$22,$20,$1F,$1F,$1D,$1C,$1B 
	DB	$1B,$19,$19,$18,$18,$16,$16,$15 
	DB	$15,$15,$15,$15,$15,$15,$15,$15 
	DB	$15,$15,$15,$15,$16,$16,$16,$18 
	DB	$18,$18,$19,$19,$1B,$1B,$1C,$1C 
	DB	$1C,$1D,$1D,$1F,$1F,$1F,$20,$20 
	DB	$22,$22,$22,$22,$22,$23,$23,$23 
	DB	$23,$23,$23,$23,$22,$22,$22,$22 
	DB	$20,$20,$20,$1F,$1F,$1D,$1D,$1C 
	DB	$1C,$1B,$19,$19,$18,$16,$15,$15
	DB	$14,$12,$12,$11,$0F,$0E,$0E,$0D 
	DB	$0B,$0B,$0A,$08,$08,$07,$07,$06 
	DB	$06,$04,$04,$03,$03,$03,$01,$01
	DB	$01,$01,$01,$01,$00,$00,$00,$00
	DB	$00,$01,$01,$01,$01,$01,$01,$01
	DB	$03,$03,$03,$03,$03,$04,$04,$04
	DB	$04,$04,$06,$06,$06,$06,$06,$06 
	DB	$06,$06,$07,$07,$07,$07,$07,$07 
	DB	$07,$06,$06,$06,$06,$06,$06,$06 
	DB	$06,$06,$04,$04,$04,$04,$04,$04 
	DB	$04,$04,$04,$04,$03,$03,$03,$04 
	DB	$04,$04,$04,$04,$04,$06,$06,$06 
	DB	$07,$07,$07,$08,$0A,$0A,$0B,$0D

;*

TABL:
	DB	$00,$00,$02,$6F,$02,$94,$02,$E8 
	DB	$02,$E4,$03,$10,$03,$3F,$03,$71
	DB	$03,$A5,$03,$DC,$04,$17,$04,$56 
	DB	$04,$98,$04,$0D,$05,$28,$05,$76 
	DB	$05,$C9,$06,$21,$06,$7F,$06,$E2 
	DB	$07,$4A,$07,$89,$08,$2F,$08,$AC 
	DB	$09,$30,$09,$BB,$0A,$50,$0A,$ED 
	DB	$0B,$93,$0C,$43,$0C,$FE,$00,$C4 
	DB	$0E,$95,$0F,$73				; A ABOVE MIDDLE C (440 HERTZ)?
	DB	$10,$5F,$11,$58,$12,$60,$13,$77
	DB	$14,$A0,$15,$DA,$17,$26,$18,$87
	DB	$19,$FC,$1B,$88,$1D,$2B,$1E,$E7
	DB	$20,$BE,$22,$B0,$24,$C0,$26,$EF
	DB	$29,$40,$2B,$B4,$2E,$4D,$31,$0E
	DB	$33,$F9,$37,$10,$3A,$57,$3D,$CF
	DB	$41,$7C,$45,$60,$49,$81,$4D,$DF
	DB	$52,$81,$57,$69,$5C,$9B,$62,$1D

;*

MSTRT:
	DB	24,0,0,0,10

	DB	00h, 00h, 00h, 0Ah, 06h, 00h, 00h, 00h, 08h, 06h, 00h, 00h
	DB	00h, 0Ah, 06h, 00h, 00h, 00h, 10h, 06h, 00h, 00h, 00h, 18h
	DB	06h, 00h, 00h, 00h, 22h, 06h, 00h, 00h, 00h, 28h, 06h, 00h
	DB	00h, 00h, 30h, 06h, 00h, 00h, 00h, 3Ah, 0Ch, 40h, 00h, 00h
	DB	00h, 09h, 00h, 00h, 00h, 00h, 03h, 40h, 00h, 00h, 00h, 30h
	DB	48h, 00h, 00h, 00h, 18h, 48h, 3Ah, 28h, 22h, 18h, 48h, 38h
	DB	2Ch, 26h, 18h, 48h, 3Ah, 28h, 22h, 12h, 48h, 40h, 38h, 18h
	DB	04h, 48h, 3Eh, 38h, 18h, 01h, 00h, 00h, 00h, 00h, 0Ch, 48h
	DB	3Eh, 38h, 18h, 0Ch, 48h, 00h, 00h, 00h, 12h, 4Ah, 00h, 00h
	DB	00h, 04h, 48h, 00h, 00h, 00h, 01h, 00h, 00h, 00h, 00h, 24h
	DB	48h, 00h, 00h, 00h, 24h, 00h, 00h, 00h, 00h, 1Bh, 0Eh, 00h
	DB	00h, 00h, 06h, 0Ch, 00h, 00h, 00h, 06h, 0Eh, 00h, 00h, 00h
	DB	06h, 14h, 00h, 00h, 00h, 06h, 18h, 00h, 00h, 00h, 06h, 20h
	DB	00h, 00h, 00h, 06h, 26h, 00h, 00h, 00h, 06h, 30h, 00h, 00h
	DB	00h, 06h, 38h, 00h, 00h, 00h, 0Ch, 3Eh, 00h, 00h, 00h, 09h
	DB	00h, 00h, 00h, 00h, 03h, 3Eh, 00h, 00h, 00h, 30h, 48h, 00h
	DB	00h, 00h, 18h, 48h, 3Eh, 30h, 2Ch, 18h, 48h, 3Ah, 30h, 28h
	DB	18h, 48h, 3Eh, 30h, 20h, 12h, 48h, 44h, 30h, 22h, 04h, 48h
	DB	40h, 30h, 22h, 01h, 00h, 00h, 00h, 00h, 0Ch, 48h, 40h, 30h
	DB	22h, 0Ch, 48h, 00h, 00h, 00h, 12h, 4Ah, 00h, 00h, 00h, 04h
	DB	48h, 00h, 00h, 00h, 01h, 00h, 00h, 00h, 00h, 24h, 48h, 00h
	DB	00h, 00h, 24h, 00h, 00h, 00h, 00h, 18h, 28h, 00h, 22h, 1Ah
	DB	0Ch, 00h, 28h, 1Eh, 18h, 06h, 00h, 2Ch, 1Eh, 18h, 06h, 00h
	DB	30h, 1Eh, 18h, 12h, 3Ah, 32h, 1Ah, 14h, 06h, 3Eh, 32h, 1Ah
	DB	14h, 18h, 40h, 32h, 1Eh, 10h, 0Ch, 40h, 30h, 1Eh, 10h, 0Ch
	DB	00h, 00h, 00h, 00h, 18h, 3Ch, 32h, 24h, 14h, 0Ch, 30h, 2Ch
	DB	20h, 18h, 0Ch, 00h, 00h, 00h, 00h, 18h, 3Ch, 00h, 00h, 00h
	DB	18h, 3Ch, 32h, 24h, 14h, 0Ch, 30h, 2Ch, 20h, 18h, 0Ch, 00h
	DB	00h, 00h, 00h, 18h, 3Eh, 00h, 00h, 00h, 18h, 3Eh, 32h, 24h
	DB	14h, 0Ch, 3Eh, 38h, 24h, 18h, 0Ch, 3Ch, 00h, 00h, 00h, 0Ch
	DB	3Eh, 00h, 00h, 00h, 0Ch, 3Ch, 00h, 00h, 00h, 0Ch, 3Eh, 00h
	DB	00h, 00h, 0Ch, 3Ch, 00h, 00h, 00h, 0Ch, 3Eh, 00h, 00h, 00h
	DB	0Ch, 32h, 00h, 00h, 00h, 0Ch, 34h, 00h, 00h, 00h, 0Ch, 32h
	DB	00h, 00h, 00h, 0Ch, 34h, 00h, 00h, 00h, 0Ch, 30h, 00h, 00h
	DB	00h, 0Ch, 42h, 30h, 3Ah, 0Ah, 0Ch, 42h, 30h, 3Ah, 22h, 0Ch
	DB	42h, 30h, 3Ah, 0Ah, 0Ch, 42h, 30h, 3Ah, 22h, 0Ch, 42h, 30h
	DB	3Ah, 0Ah, 0Ch, 42h, 30h, 3Ah, 22h, 0Ch, 44h, 3Ah, 04h, 00h
	DB	06h, 44h, 3Ah, 1Ch, 00h, 06h, 42h, 3Ah, 1Ch, 00h, 0Ch, 44h
	DB	3Ah, 04h, 00h, 06h, 44h, 3Ah, 1Ch, 00h, 06h, 48h, 3Ah, 1Ch
	DB	00h, 0Ch, 4Ch, 44h, 34h, 14h, 0Ch, 4Ch, 44h, 34h, 14h, 0Ch
	DB	48h, 3Eh, 38h, 18h, 0Ch, 48h, 3Eh, 38h, 18h, 08h, 48h, 3Eh
	DB	38h, 18h, 04h, 4Ch, 3Eh, 38h, 18h, 04h, 4Ch, 3Eh, 38h, 18h
	DB	08h, 48h, 3Eh, 38h, 18h, 08h, 44h, 36h, 30h, 18h, 08h, 42h
	DB	36h, 30h, 18h, 08h, 3Eh, 36h, 30h, 18h, 0Ch, 3Ah, 2Ah, 0Ah
	DB	00h, 0Ch, 3Ah, 2Ah, 22h, 00h, 0Ch, 3Ah, 30h, 12h, 00h, 06h
	DB	3Eh, 30h, 12h, 00h, 06h, 42h, 30h, 12h, 00h, 0Ch, 3Eh, 38h
	DB	30h, 18h, 0Ch, 3Eh, 38h, 30h, 18h, 0Ch, 42h, 36h, 0Ah, 00h
	DB	0Ch, 42h, 36h, 22h, 00h, 0Ch, 42h, 30h, 0Ah, 00h, 0Ch, 42h
	DB	30h, 22h, 00h, 0Ch, 42h, 3Ah, 0Ah, 00h, 0Ch, 42h, 3Ah, 22h
	DB	00h, 0Ch, 44h, 3Ah, 04h, 00h, 06h, 44h, 3Ah, 1Ch, 00h, 06h
	DB	48h, 3Ah, 1Ch, 00h, 0Ch, 4Ch, 3Ah, 14h, 00h, 0Ch, 4Ch, 3Ah
	DB	14h, 00h, 03h, 22h, 16h, 00h, 00h, 03h, 3Ah, 16h, 00h, 00h
	DB	03h, 22h, 16h, 00h, 00h, 03h, 3Ah, 16h, 00h, 00h, 03h, 22h
	DB	16h, 00h, 00h, 03h, 3Ah, 16h, 00h, 00h, 03h, 22h, 16h, 00h
	DB	00h, 03h, 3Ah, 16h, 00h, 00h, 24h, 22h, 00h, 00h, 00h, 24h
	DB	3Ah, 00h, 00h, 00h, 0Ch, 30h, 2Ah, 22h, 18h, 0Ch, 3Ah, 2Ah
	DB	22h, 18h, 0Ch, 38h, 2Ah, 22h, 18h, 0Ch, 3Ah, 2Ah, 22h, 18h
	DB	0Ch, 3Eh, 2Ah, 22h, 18h, 0Ch, 3Ah, 2Ah, 22h, 18h, 12h, 3Ah
	DB	2Ch, 26h, 18h, 06h, 38h, 2Ch, 26h, 18h, 0Ch, 3Eh, 2Ch, 26h
	DB	18h, 0Ch, 48h, 2Ch, 26h, 18h, 0Ch, 4Ah, 2Ch, 26h, 18h, 0Ch
	DB	48h, 2Ch, 26h, 18h, 0Ch, 48h, 30h, 2Ah, 18h, 0Ch, 48h, 3Ah
	DB	2Ah, 18h, 0Ch, 48h, 38h, 2Ah, 18h, 0Ch, 00h, 3Ah, 2Ah, 18h
	DB	0Ch, 00h, 3Eh, 2Ah, 18h, 0Ch, 00h, 3Ah, 2Ah, 18h, 0Ch, 48h
	DB	3Ah, 26h, 18h, 06h, 4Ah, 3Ah, 26h, 18h, 06h, 4Ah, 38h, 26h
	DB	18h, 0Ch, 4Ch, 38h, 26h, 18h, 0Ch, 48h, 38h, 26h, 18h, 0Ch
	DB	46h, 38h, 26h, 18h, 0Ch, 44h, 38h, 26h, 18h, 0Ch, 42h, 3Ch
	DB	34h, 04h, 0Ch, 42h, 3Ch, 34h, 1Ch, 0Ch, 42h, 3Ch, 34h, 04h
	DB	0Ch, 42h, 3Ch, 34h, 1Ch, 0Ch, 42h, 3Ch, 34h, 04h, 0Ch, 42h
	DB	3Ch, 34h, 1Ch, 0Ch, 44h, 3Eh, 34h, 0Eh, 06h, 44h, 3Eh, 34h
	DB	26h, 06h, 42h, 3Eh, 34h, 26h, 0Ch, 44h, 3Eh, 34h, 0Eh, 06h
	DB	44h, 3Eh, 34h, 0Eh, 06h, 48h, 3Eh, 34h, 0Eh, 0Ch, 4Ch, 44h
	DB	34h, 0Eh, 0Ch, 4Ch, 44h, 34h, 26h, 0Ch, 48h, 3Eh, 38h, 18h
	DB	0Ch, 48h, 3Eh, 38h, 18h, 08h, 48h, 3Eh, 38h, 18h, 08h, 4Ch
	DB	3Eh, 38h, 18h, 08h, 48h, 3Eh, 38h, 18h, 08h, 44h, 38h, 30h
	DB	18h, 08h, 42h, 38h, 30h, 18h, 08h, 3Eh, 38h, 30h, 18h, 0Ch
	DB	3Ah, 2Ah, 04h, 00h, 0Ch, 3Ah, 2Ah, 1Ch, 00h, 0Ch, 3Ah, 2Eh
	DB	0Eh, 00h, 06h, 3Eh, 2Eh, 0Eh, 00h, 06h, 42h, 2Eh, 0Eh, 00h
	DB	0Ch, 3Eh, 38h, 30h, 18h, 0Ch, 3Eh, 38h, 30h, 18h, 0Ch, 42h

;terminate the song	
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	DB	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

        END
