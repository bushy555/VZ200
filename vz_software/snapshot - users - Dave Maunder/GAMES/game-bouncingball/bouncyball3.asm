; = = = = = = = = = = = = = = = = = = = = = = = = = = = = 
;               
; B O U N C Y  B A L L #3
;
;   - Original concept flogged from Simon of the MC10 list. 
;   - Nov 2016 started in C with asm. Partial release in Jan 2017.
;   - Nov 2019 Full release --- 100% asm.
;   - Assemble with PASMO (pasmo.speccy.org)
;   - Works on VZEM emulator.
;   - As of yet untested on real hardware.
;   - 27k in size.
;
;
;   $7B00 + $6B58 = $E0B8.
;   31488 + 26040 = 57528.
;
; = = = = = = = = = = = = = = = = = = = = = = = = = = = = 
;
;
; CONTROLS
; --------
;    <space>  = reset
;    m        = left
;    ,        = right
;
;
;
; = = = = = = = = = = = = = = = = = = = = = = = = = = = 
;  TO DO:
;  x -gameover - scrolly sideways - XOR.  GAMEOVER on top; scrolly behind GAMEOVER.
;  x -winner gameover.
;  x -fix boxes.
;  x -intro music.
;  x -intro music to auto go from screen one to screen two.
;  x -fix scoring - actual getting/winning of 10x boxes.
;    -screen compression using ZX7.
;    -add <space> to GAMEOVER to restart game.
;    -fix boxes in background to restart game.
;    -add TRANTOR music in background of game play.
;    -change dumb scoring bars to digits.
;
; 0000 - 3FFF   ROM. Cool stuff in here.
; 6800 - 6FFF	Latch latch. Copy of $6800 at $783B.
; 7000 - 77FF	VIDEO.
; 7800 - B7FF	VZ300 16k RAM.
; 7800 - 7AFF   <space> and stuff.
; 7AE9 -        Start of BASIC.
; 7B00 - E0B8  	Bouncy.
; E800 - EFFF	2k Screen buffer.
;
;
;
;  -Create background: 1148x64. SAVE AS .RAW file in PSP.  
;  -USE STEPL to convert from .RAW to .INC file


OP_INCDE	equ $13		; music
OP_DECDE	equ $1b		; music
OP_DECHL	equ $2b		; music
OP_ANDH		equ $a4		; music
OP_XORH		equ $ac		; music
OP_ORH		equ $b4		; music
OP_NOP		EQU $00		; music
OP_SCF		EQU $37		; music
OP_ORC		EQU $b1		; music
buffer		EQU $E800	; SET SCREEN BUFFER  * * * 
clear_ball	EQU $00
numblueboxs	EQU 18

;  ================
;	VZ HEADER
;  ================
				 
 origin equ  $7B00		 
				

	org		origin - 24

	defb		'VZF1'					; file type ID
	defb		0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,   0	; zero padded file name
	defb		$f1					; Binary or BASIC?
	defw		START0					; start address
	org		origin
START0:



; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
Start:
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
intro:	ld	a, 0
	ld	(score), a
	ld	hl, 0
	ld	(screenx), hl
	ld	(bally), hl
	ld	(offsety), hl
	ld	(iscroll), hl
	ld 	a,8			; mode (1)
	ld 	($6800),a
	di
 
	

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;Intro Screen with cool slidey.  
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

slide_intro:	
	ld	hl, 255
	ld	de, buffer
	ld	bc, 2048
loop00:	ldi				; ~20% quicker than LDIR
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop00		
	ld	de, 0
	ld	b, 32			
si1:	inc	de
	ld	hl, intro_screen
	add	hl, de
	push	de
	push	bc
	ld	b, 0
	ld	de, buffer
	ld	a, (iscroll)
	inc	a
	ld	(iscroll), a
	ld	a,  64
si2: 	push	af
	ld	a, (iscroll)
	ld	c, a
	pop	af
	push	hl
	LD 	hl,$6800
sync2:	BIT 	7,(hl)			; fancy wait retrace.
	jr	NZ,sync2
	pop	hl
	ldir
	dec	a
	jr	nz, si2
	ld	hl, buffer
	ld	de, $7000
	ld	bc, 2048
loop01:	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop01
 	pop	bc
	pop	de
	djnz	si1	




; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   DO first screen MUSIC
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	call 	phaser_music


; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   DO "Display KEYS" screen.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	ld	hl, keys		; display "keys" screen
	ld	de, $7000
	ld	bc, 2048
	ldir

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   DO second screen MUSIC
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	call 	phaser_music


bouncy:

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   Start of main game loop. Good luck in reading this. It is mish-mashed to attempt to get some speed.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   Read keyboard
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

	call 	score_timer			; display score for first time, to set it up.


loop1:	di	
	ld	bc, 0
	ld	de, 0
	ld	hl, 0
	xor	a
	ld	hl, background
	ld	de, 0E800h
	call	display
keyscan:
;	ld 	a, ($68fb)			; <shift>
;	and	$04
;	jr 	z, intro
	ld 	a, ($68ef)			; M
	and	$020
	jr 	z, right
key0:	ld 	a, ($68ef)			; ,
	and	$008
	jr 	z, left
key1:	ld	de, background
	ld	hl, (screenx)
	add	hl, de
	call	display

	jp	keyscan



; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
; Scroll screen for LEFT KEY						  ; Lefticus.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 


left:	ld	hl,screenx
	inc	(hl)
	ld	hl, (offsety)
	inc	hl
	ld	a, (hl)
	or	a	; cp 0
	jr	z, l2	; Jump if no issue (no colours in destination)
	ld	bc, 32
	add	hl, bc
	ld	a, (hl)
	or	a	; cp 0 
	jr	z, l2	; Jump if no issue (no colours in destination)
	ld	bc, 32
	add	hl, bc
	ld	a, (hl)
	or	a	; cp 0
	jr	z, l2	; Jump if no issue (no colours in destination)

	ld	hl, screenx				
	dec	(hl)
l2:	ld	hl, background
	ld	de, (screenx)
	add	hl, de

	call	display
	jp	keyscan

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
; Scroll screen for RIGHT KEY						  ; Righticus.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

right:	ld	hl, screenx
	dec	(hl)
	ld	hl, (offsety)
	dec	hl
	ld	a, (hl)
	or	a	; cp 0
	jr	z, r2	; Jump if no issue (no colours in destination)
	ld	bc, 32
	add	hl, bc
	ld	a, (hl)
	or	a	; cp 0
	jr	z, r2	; Jump if no issue (no colours in destination)
	ld	bc, 32
	add	hl, bc
	ld	a, (hl)
	or	a	; cp 0
	jr	z, r2	; Jump if no issue (no colours in destination)

	ld	hl, screenx
	inc	(hl)

r2:	ld	hl, background
	ld	de, (screenx)
	add	hl, de

	call	display
	jp	keyscan



; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
; Display current screen in buffer
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

display:xor	b			;ld	b, 0
	ld	a,  32
	ld	de, buffer
disp2: 	ld	c, 32
loop03:	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop03
	ld	bc, 255
	add	hl, bc
	ld	bc, 32
loop04:	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop04
	ld	bc, 255
	add	hl, bc
	dec	a
	jr	nz, disp2


;	LD 	hl,$6800		; display sync. Rem out for time being.
;sync3:	BIT 	7,(hl)
;	jr	NZ,sync3
	


; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
; Display BALL in Centre at Y-position and check surroundings - hit blue ball or wall or change or direction.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

ball:	ld	a, (balld)		; ball direction. 1=down.
	or	a			; cp 0
	jr	nz, ball_dn		; jp if balld=1 (DOWN)


ball_up:ld 	hl, (bally)		; make ball go up two lines.
	ld	bc, -64
	add	hl, bc
	ld	(bally), hl
	ld	bc, buffer +  16	; Centre of screen for ball
	add	hl, bc			; HL = Offset
	ld	(offsety), hl
	ld	bc, -32			; compare/check if colour above for ball hit or turning point
	add	hl, bc
	ld	a, (hl)
	cp	170
	jp	z, ball_hit_up2	; display score
	or	a		; cp 0
	jr	z, disp_ball	; Jump if no issue (no colours in destination)
	ld	hl, balld	; change direction (UP)
	ld	(hl), 1
	jp	ball



ball_dn:ld	hl, (bally)		; make ball go down two lines.
	ld	bc, 64
	add	hl, bc
	ld	(bally), hl		; balld = 1 . DOWN
	ld	bc, buffer +  16	; Centre of screen for ball
	add	hl, bc			; HL & DE = Offset
	ld	(offsety), hl
	ld	bc, 32			; compare/check if colour below for ball hit or turning point
	add	hl, bc
	ld	a, (hl)
	cp	170
	jp	z, ball_hit_down2	; Display score
	or	a		; cp 0
	jr	z, disp_ball	; Jump if no issue (no colours in destination)
	ld	hl, balld	; change direction (UP)
	ld	(hl), 0
	jp	ball





; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;  Display the ball in current Y axis
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

disp_ball:ld	hl, (offsety)
	ld	(hl), $aa
	ld	bc, 32
	add	hl, bc
	ld	(hl), $28
	ld	bc, -64
	add	hl, bc
	ld	(hl), $28




; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;  Top line Score timer and display
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

score_timer:			; display top line score timer.
	ld	hl, timer2
	dec	(hl)
	dec	(hl)
;	dec	(hl)
;	dec	(hl)
	dec	(hl)
	jr	nz, disp_timer
	dec	(hl)
	ld	hl, timer
	dec	(hl)
	jr	nz, disp_timer2
	jp	game_over	
disp_timer2:
	
disp_timer:
	ld	a, (timer)	; for I=1 to (32-timer)
	ld	b, a
	ld	hl, buffer
dt:	ld	(hl), 85	; draw yellow timer line.
	inc	hl		; Next I
	djnz	dt

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;  Do dumb bar Score.
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	
	ld	a, (score)	; display score.
	cp	0
	jr	z, scoreE
	ld	b, a
	LD	HL, buffer+96	; HL=OFFSET TO PUT SCORE
scoreLP:LD	(hl), $Aa	; Blue to indicate number of boxes
	ld	de, 64
	add	hl, de
	DJNz	scoreLP	
scoreE:	
	
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   Do final Blit of screen buffer at $BUFFER to video ram at x7000
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	ld	hl, buffer
	ld	de, $7000
	ld	bc, 2048
loop05:	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop05
	ret

;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$


; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   Fancy scrolling "GAME OVER" man
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

game_over:
	ld	hl, background
	ld	de, 0E800h
	call	disp_gameover
	ld	de, 0
	ld	b, 255				; //lefticus
gol1:	inc	de
	ld	hl, background
	add	hl, de
	call	disp_gameover
	djnz	gol1	
	ld	b, 255				; //righticus
gol2:	dec	de
	ld	hl, background
	add	hl, de
	call	disp_gameover
	djnz	gol2
	jp	game_over
fin:	jp intro


disp_gameover:
	push	de
	push	bc
	ld	b, 0
	ld	a,  64
	ld	de, buffer
dgo1: 	ld	c, 32
	push	hl
	LD 	hl,$6800
sync3:	BIT 	7,(hl)
	jr	NZ,sync3
	pop	hl
loop06:	ldi			
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop06
	ld	bc, 255		
	add	hl, bc
	dec	a
	jr	nz, dgo1

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   WINNER / GAMEOVER or just GAMEOVER?  
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
	ld	a, (win)
	cp 	0
	jr	z, dis_go1	


; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   DISPLAY OR'd "WINNER"
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 


	ld	bc, 670					; display  'WINNER'
go01:	ld	hl, buffer + 704-672+64+64
	add	hl, bc
	ld	a, (hl)
	ld	d, a	
	ld	hl, gameover1
	add	hl, bc
	ld	a, (hl)
	cp	0
	jr	nz, go02
	ld	hl, buffer + 704-672+64+64
	add	hl, bc
	xor	d				 
	ld	(hl), a
	jp	go03
go02:	ld	hl, buffer + 704-672+64+64
	add	hl, bc
	ld	(hl), a
go03:	dec	bc
	ld	a, b
	or	c
	jp	nz, go01

; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   DISPLAY OR'd "GAME OVER" 
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 

dis_go1:ld	bc, 670					; display 'GAMEOVER'
go11:	ld	hl, buffer + 704+128+128
	add	hl, bc
	ld	a, (hl)
	ld	d, a	
	ld	hl, gameover
	add	hl, bc
	ld	a, (hl)
	cp	0
	jr	nz, go12
	ld	hl, buffer + 704+128+128
	add	hl, bc
	xor	d				
	ld	(hl), a
	jp	go13
go12:	ld	hl, buffer + 704+128+128
	add	hl, bc
	ld	(hl), a
go13:	dec	bc
	ld	a, b
	or	c
	jp	nz, go11
goc:	ld	hl, buffer
	ld	de, $7000
	ld	bc, 2048-32
loop08:	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
	ldi
    	jp 	pe, loop08   
	pop	bc
	pop	de
	ret


; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;   Do BALL HIT
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
;	ball is sitting at : buffer + screenx + offsety 
;       In order to remove the blue balls, need to remove from original background in memory at "background:"
;       so: offsety = multiple of 32 within screen buffer $E800
;       1. Div offsetY by 32  =  raw Y value (do this by SHR 5)
;       2. background image offset = background_offset + (Multiply Raw Y by 287)
;	3. Add X-axis screen offset, plus 16 (middle).
; 	4. Then add another line (287) to get next row of ball to nip out.
; 	5. complicated: yes.
;       6. This entirely fails when want to start over again, coz the balls are now no longer there!
;       6a. Re-add the balls when wanting to start a new game. Doh.
;

ball_hit_down2:					; HL = offset on buffer
	ld	bc, -287			; BALL GOING DOWN. NEED TO KILL PREVIOUS HIGHER LIGHT OF BOX
	push	bc
	ld	bc, 287
	push	bc
	jp	ball_hit_cont
ball_hit_up2:
	ld	bc, 287				; BALL GOING UP. NEED TO KILL PREVIOUS LOWER LINE OF BOX
	push	bc
	ld	bc, -287
	push	bc

ball_hit_cont:
	ld	a, (score)			; WHILST IN THIS ROUTINE, ADD A POINT TO SCORE
	inc	a
	ld	(score), a


	cp	numblueboxs			; all blue_boxes gotten?
	jr	z, winner

	ld	hl, (bally)			; GET RAW y VALUE OF BALL BY DIV IT BY 5
	XOR 	A
	ADD 	HL, HL
	RLA
	ADD 	HL, HL
	RLA
	ADD 	HL, HL
	RLA
	ld	b, h				; RAW VALUE.
	ld	hl, background
bhu:	ld	de, 287				; ROUGH WAY TO MULTIPLE Y * 287 (BACKGROUND WIDTH)
	add	hl, de
	djnz	bhu
	ld	bc, (screenx)			; ADD BALL x VALUE TO GET BACKGROUND OFFSET OF BALL LOCATION
	add	hl, bc
	ld	bc, 16
	add	hl, bc
	pop	bc
	add	hl, bc
	ld	(hl), clear_ball		; CLEAR LINE 1 OR 3 OF BALL, DEPENDING ON UP OR DOWN
	pop	bc
	add	hl, bc
	ld	(hl), clear_ball		; CLEAR LINE 2 
	add	hl, bc
	ld	(hl), clear_ball		; CLEAR LINE 3 OR 1 OF BALL
	jp	ball


; - - - - - - - - - - - - - - - - - - - - - - - - -
; SET WINNER flag; go do WINNER / GAMEOVER SCROLLY
; - - - - - - - - - - - - - - - - - - - - - - - - -

winner:	ld	a, 1				
	ld	(win), a			; SET WIN flag = YES.
	jp	game_over			; Do FANCY GAME_OVER WITH "WINNER"







ball1: 		defb $AA;,$AA		; 4x3 pixels. middle.     Blue.  
ball2: 		defb $28;,$50		; 4x3 pixels. top&bottom. Blue.
bally:		defw 1
balld:		defb 1
ballu:		defb 0,0
screenx:	defw 0,0		; screen offset + 16 = X centre
offsety:	defw 0,0		; offset y = y centre
timer:		defb 32		;32
timer2:		defw 0
iscroll:	defb 0
ballhit:	defb 0
score:		defb 0
win:		defb 0




; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
;    DO PHASERX Music Engine with "PhaserX 1tracker Example" tune
; - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
;
phaser_music:
begin
	ld 	hl,musicData
play	di
	exx
	push hl
	push iy
	ld (oldSP),sp
	exx
	ld e,(hl)
	inc l
	ld d,(hl)
	inc l
	ld (pos1),de
	ld e,(hl)
	inc l
	ld d,(hl)
	ld (drumSettings1),de
	ld a,h
	ld (insList0),a
	ld (insList1),a

	ld hl,0
	ld (ch0cnt0a),hl
	ld ix,0						;ch0cnt1
	ld (ch1cnt0rr),hl
	ld iy,0						;ch1cnt1
	ld (ch0add0a),hl
	ld sp,hl					;ch0add1
	ld (ch1add0rr),hl
	ld (ch1add1rr),hl
	xor a
	ld (ch0intrr),a
	ld (ch1intrr),a
	ld (ch0detrr),a
	ld (ch1detrr),a
	ld a,64
	ld (ch0pharr),a
	ld (ch1pharr),a
	ld a,OP_XORH
	ld (op0b),a
	ld (op1b),a
	ld hl,1000
	ld (lena),hl
	exx
	ld hl,0						;ch1cnt0
	ld de,0						;ch1add1
	ld bc,0						;ch1add0
	exx


readPos
pos1 equ $+1
	ld hl,0
read1	ld e,(hl)
	inc l
	ld d,(hl)
	inc hl
	ld a,d
	cp 0
	jp z, stopPlayer		; <<===  QUIT music routine when plays full Loop.
	or e
	jr z,loop1b
	ld (pos1),hl
	ex de,hl
	ld e,(hl)
	inc l
	ld d,(hl)
	inc hl
	ld (lena),de
	jp read2
loop1b	ld e,(hl)
	inc l
	ld d,(hl)
	ex de,hl
	jp read1
readRow
pos2 equ $+1
	ld hl,0
read2	ld a,(hl)
	cp 246
	jp c,ch0
	cp 255
	jp z,readPos
	inc hl
	ld (pos2),hl
	sub 246
	jp drumSynth
ch0mute	ld sp,0
	ld ix,0
	ld (ch0cnt0a),sp
	ld (ch0add0a),sp
	jp ch1
ch1mute	exx
	ld hl,0
	ld d,h
	ld e,h
	ld b,h
	ld c,h
	exx
	jp ch1skip
ch0	inc hl
	add a,a
	jp z,ch1
	jp nc,note0	;bit 7 is not set, it is a note
	ex de,hl		;set instrument of channel 0
insList0 equ $+1
	ld h,0
	ld l,a
	ld a,(hl)
	inc l
	ld (ch0intrr),a
	ld a,(hl)
	inc l
	ld (ch0pharr),a
	ld a,(hl)
	ld (ch0detrr),a
	inc l
	ld a,(hl)
	ld (op0b),a
	ex de,hl
	ld a,(hl)
	inc hl
	add a,a
note0	cp 2
	jr z,ch0mute
	ex de,hl		;then read note and check for channel two data
	ld l,a
	add a,a
	jr nc,ch0pskip
	ld ix,(ch0cnt0a)
ch0pharr equ $+1
	ld a,0
	add a,ixh
	ld ixh,a
	res 7,l
ch0pskip
	ld h,noteTable/256
	ld c,(hl)
	inc l
	ld b,(hl)
	ld (ch0add0a),bc
ch0intrr equ $+1
	ld a,0
	add a,l
	ld l,a
	ld b,(hl)
	dec l
	ld c,(hl)
ch0detrr equ $+1
	ld hl,0
	add hl,bc
	ld sp,hl		;ch0add1
	ex de,hl
ch1	ld a,(hl)
	inc hl
	add a,a
	jp z,ch1skip
	jp nc,note1
	ex de,hl		;set instrument of channel 1
insList1 equ $+1
	ld h,0
	ld l,a
	ld a,(hl)
	inc l
	ld (ch1intrr),a
	ld a,(hl)
	inc l
	ld (ch1pharr),a
	ld a,(hl)
	ld (ch1detrr),a
	inc l
	ld a,(hl)
	ld (op1b),a
	ex de,hl
	ld a,(hl)
	inc hl
	add a,a
note1	cp 2
	jp z,ch1mute
	ex de,hl		;then read note and play a row
	ld l,a
	add a,a
	jr nc,ch1pskip
	ld iy,(ch1cnt0rr)
ch1pharr equ $+1
	ld a,0
	add a,iyh
	ld iyh,a
	res 7,l
ch1pskip
	ld h,noteTable/256
	ld c,(hl)
	inc l
	ld b,(hl)
	ld (ch1add0rr),bc
ch1intrr equ $+1
	ld a,0
	add a,l
	ld l,a
	ld b,(hl)
	dec l
	ld c,(hl)
ch1detrr equ $+1
	ld hl,0
	add hl,bc
	ld (ch1add1rr),hl
	ex de,hl
	exx
ch1cnt0rr equ $+1
	ld hl,0
ch1add1rr equ $+1
	ld de,0
ch1add0rr equ $+1
	ld bc,0
	exx
ch1skip	ld (pos2),hl

	ld 	a, ($68ef)	; press <space> to continue
	and	$10
	jr 	z, stopPlayer
	jp   	soundInit

stopPlayer
oldSP equ $+1
	ld sp,0
	pop hl
	exx
	pop iy
	ret
soundInit
skipa equ $+1
	ld hl,0
lena equ $+1
	ld de,10000
	ld a,h
	or l
	jp z,noSkip
	ld a,h
	cp d
	jr c,skipHL
	ld a,l
	cp e
	jr c,skipHL
	and a
	sbc hl,de
	ld (skipa),hl
	jp readRow
skipHL	ex de,hl
	sbc hl,de
	ex de,hl
	ld hl,0
	ld (skipa),hl
noSkip
ch0cnt0a equ $+1
	ld hl,0
ch0add0a equ $+1
	ld bc,200
soundLoop
	add hl,bc	;11
	ld a,h		;4
	add ix,sp	;15
op0b equ $+1
	xor ixh		;8
	rla			;4
	sbc a,a		;4
	and 32		;7
	or 8
	ld ($6800), a
	exx			;4
	add hl,bc	;11
	ld a,h		;4
	add iy,de	;15
op1b equ $+1
	xor iyh		;8
	rla			;4
	sbc a,a		;4
	and 32		;7
	or 8
	ld ($6800), a
	exx			;4
	dec de		;6
	ld a,d		;4
	or e		;4
	jp nz,soundLoop	;10 equ 160t
	ld (ch0cnt0a),hl
	jp readRow
drumSynth
	ld (prevIX),ix
	ld (prevIY),iy
	add a,a
	ld b,a
	add a,a
	add a,a
	add a,b
	ld b,0
	ld c,a
drumSettings1 equ $+1
	ld hl,0
	add hl,bc
	ld c,(hl)
	inc hl
	ld b,(hl)
	inc hl
	ld (skipa),bc
	ld c,(hl)
	inc hl
	ld b,(hl)
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld a,(hl)
	inc hl
	ld (toneSFreq),a
	ld a,(hl)
	inc hl
	ld (toneSlide),a
	ld a,(hl)
	inc hl
	ld (noiseFrq),a
	ld a,(hl)
	ld (noiseEnable),a
	ld hl,0
	ld ix,$0101
	ld iy,0
l0	add hl,de	;10
	ld a,(iy)	;19
	dec ixh		;8
	jp nz,l1	;10
noiseFrq equ $+2
	ld ixh,1	;11
	inc iy		;10
	jp l2b		;10
l1	ld a,(iy)	;19
	jr $+2		;12
l2b	and 32		;7
	or 8
noiseEnable equ $+2
	ld ($6800), a
	dec ixl		;8
	jp nz,l3	;10
toneSFreq equ $+2
	ld ixl,5	;11
toneSlide equ $
	dec hl		;6
	jp l4		;10
l3	jp $+3		;10
	jp $+3		;10
	ld a,0		;7
l4	ld a,h		;4
	rla			;4	
	sbc a,a		;4
	and 32		;7
	or 8
	ld ($6800), a
	dec bc		;6
	ld a,b		;4
	or c		;4
	jp nz,l0	;10 equ 195t
prevIX equ $+2
	ld ix,0
prevIY equ $+2
	ld iy,0
	jp readRow




; ------------------------------------------------------------------
;   LEVEL BACKGROUND. 1148x64. (287 bytes width by 64 pixels height)
; ------------------------------------------------------------------

background:			; Main level
file:
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$055,$055,$055,$055,$055,$055,$05F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $050,$002,$0A8,$000,$040,$010,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$055,$055
defb $055,$055,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050
defb $01A,$0AA,$040,$050,$010,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$002,$0A8
defb $000,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$058
defb $0A2,$050,$054,$014,$015,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$01A,$0AA,$040
defb $07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$05A,$0AA
defb $050,$054,$014,$010,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$055,$055,$055,$055
defb $07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$05A,$02A,$050
defb $054,$014,$010,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$002,$0A8,$000,$07F
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$018,$08A,$040,$050
defb $010,$010,$055,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$01A,$0AA,$040,$07F,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$00A,$0AA,$000,$040,$010
defb $010,$041,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$055,$055,$055,$055,$07F,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$006,$0A9,$000,$040,$010,$010
defb $041,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$050,$002,$0A8,$000,$07F,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$00F,$0FF,$0FF,$050,$0A9,$056,$0A0,$068,$018,$010,$041
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$050,$01A,$0AA,$040,$07F,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$00F,$0FF,$0FF,$052,$0AA,$0FA,$0A8,$06A,$01A,$010,$041,$057
defb $0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$050,$055,$055,$055,$055,$07F,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $001,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$00F,$0FF,$0FF,$05A,$08A,$0AA,$02A,$04A,$09A,$090,$041,$007,$0FF
defb $0FF,$0FF,$0FF,$0FF,$052,$050,$050,$050,$002,$0A8,$000,$07F,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005
defb $07C,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$00F,$0FF,$0FF,$05A,$00A,$0AA,$00A,$042,$092,$090,$041,$007,$0FF,$0FF
defb $0FF,$0FF,$0FF,$05A,$050,$050,$050,$01A,$0AA,$040,$07F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000
defb $055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$040,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$07F
defb $0F0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$00F,$0FF,$0FF,$05F,$00A,$0AA,$00F,$043,$0D3,$0D8,$041,$007,$0FF,$0FF,$0FF
defb $0FF,$0FF,$05A,$050,$050,$050,$055,$055,$055,$055,$07F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055
defb $055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$050,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$0FF,$0FF
defb $0F0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $00F,$0FF,$0FF,$050,$00A,$00A,$000,$040,$010,$01A,$041,$007,$0FF,$0FF,$0FF,$0FF
defb $0FF,$05F,$052,$050,$050,$050,$002,$0A8,$000,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055
defb $040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$005,$055,$055,$055,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$0FF,$0FF,$0FF
defb $0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F
defb $0FF,$0FF,$050,$00A,$00A,$000,$040,$010,$01A,$041,$007,$0FF,$0FF,$0FF,$0FF,$0FF
defb $050,$05A,$050,$050,$050,$01A,$0AA,$040,$07F,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055,$040
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$001,$055,$055,$055,$055,$055,$054,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$057,$0FF,$0FF,$0FF,$0FF
defb $0FF,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF
defb $0FF,$050,$00A,$00A,$000,$040,$010,$01F,$061,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$050
defb $05A,$050,$050,$050,$055,$055,$055,$055,$07F,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$015,$055,$055,$055,$041,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$005,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$057,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF
defb $050,$00F,$00F,$000,$040,$010,$010,$069,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$05F
defb $052,$050,$050,$050,$002,$0A8,$000,$07F,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001
defb $055,$055,$055,$054,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $005,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$001,$050,$03F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$055
defb $055,$055,$055,$055,$055,$050,$069,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$05A
defb $050,$050,$050,$01A,$0AA,$040,$07F,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $055,$055,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$005
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000
defb $000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$005,$050,$000,$03F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF
defb $0FF,$050,$00A,$00A,$000,$07D,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$055,$050,$05A,$050
defb $050,$050,$055,$055,$055,$055,$07F,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055
defb $050,$000,$000,$015,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$005,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000
defb $000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000
defb $000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$005,$040,$000,$000,$03F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $050,$00F,$00F,$000,$041,$087,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$05F,$052,$050
defb $050,$050,$002,$0A8,$000,$07F,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$000
defb $000,$000,$015,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$005,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000
defb $000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$015,$000,$000,$000,$000,$03F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$055
defb $055,$055,$055,$041,$0A7,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$05A,$050,$050
defb $050,$01A,$0AA,$040,$07F,$0FF,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$040,$000,$000
defb $000,$005,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$005,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000
defb $055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$015,$000,$000,$005,$040,$000,$03F,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0F0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040
defb $028,$028,$001,$0A7,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$055,$050,$05A,$050,$050,$050
defb $055,$055,$055,$055,$07F,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$001,$055,$055,$055,$054,$000,$000,$000,$000
defb $001,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055
defb $050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$054,$000,$000,$055,$040,$000,$000,$03F,$0FF,$0FF,$0FF,$0FF,$0F0
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040,$03C
defb $03C,$001,$0F7,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$05F,$052,$050,$050,$050
defb $002,$0A8,$000,$07F,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$040,$000,$000,$000,$000,$001
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$054,$000,$005,$055,$050,$000,$000,$000,$03F,$0FF,$0FF,$0FF,$0F0,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$055,$055,$055
defb $055,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$050,$050,$05A,$050,$050,$050,$01A
defb $0AA,$040,$07F,$0FF,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$005,$055,$055,$055,$050,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $001,$050,$000,$055,$055,$050,$000,$000,$000,$000,$03F,$0FF,$0FF,$0C0,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0D5,$000,$0A0,$0A0
defb $007,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$055,$055,$055,$055,$054,$050,$055,$055
defb $055,$055,$07F,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$055,$055,$000,$000,$000,$000,$000,$000,$000,$015,$055
defb $040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005
defb $050,$005,$055,$055,$054,$000,$000,$000,$000,$000,$03F,$0FF,$0C0,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0D5,$000,$0A0,$0A0,$007
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$02A,$080,$004,$050,$050,$002,$0A8
defb $000,$07F,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$005,$055,$055,$055,$050,$000,$000,$000,$000,$000,$000,$000,$015,$055,$050
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$005,$040
defb $055,$055,$055,$054,$000,$000,$000,$000,$000,$000,$03F,$0C0,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0D5,$055,$000,$0F0,$0F0,$007,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$001,$0AA,$0A4,$004,$050,$050,$01A,$0AA,$040
defb $07F,$0FF,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001
defb $055,$055,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$005,$045,$055
defb $055,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0D4,$015,$055,$055,$055,$057,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$005,$08A,$025,$004,$050,$050,$055,$055,$055,$055
defb $07F,$0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000
defb $055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$055
defb $055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$054,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$015,$055,$055,$055
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$040
defb $000,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0D4,$015,$000,$0A0,$0A0,$007,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0F5,$005,$0AA,$0A5,$006,$050,$050,$050,$002,$0A8,$000,$07F
defb $0F5,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055
defb $055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001,$055,$055,$055
defb $054,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$015,$055,$055,$055,$055
defb $050,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$054,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$040,$000
defb $00F,$0FF,$0FF,$0FF,$0FF,$0D5,$054,$015,$000,$0A0,$0A0,$007,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0F5,$005,$0A2,$0A5,$006,$050,$050,$050,$01A,$0AA,$040,$07F,$0F5
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055
defb $040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$05F
defb $0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$000
defb $000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$050,$000,$00F
defb $0FF,$0FF,$0FF,$0FF,$0D4,$014,$015,$000,$0F0,$0F0,$007,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0F5,$001,$088,$0A4,$006,$050,$050,$050,$055,$055,$055,$055,$075,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055,$040
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$05F,$0FF,$0FC
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$055,$050,$000,$000
defb $000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$050
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$001,$055,$055,$050,$000,$00F,$0FF
defb $0FF,$0FF,$0FF,$0D4,$014,$015,$055,$055,$055,$057,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0F5,$000,$0AA,$0A0,$007,$052,$050,$050,$050,$002,$0A8,$000,$075,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$003,$0FF,$0FC,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$040,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$07D,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$055,$054,$000,$00F,$0FF,$0FF
defb $0FF,$0FF,$0D4,$014,$015,$000,$0A0,$0A0,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0F5,$000,$06A,$090,$005,$056,$050,$050,$050,$01A,$0AA,$040,$075,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$040,$003,$0FF,$0FC,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$005,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$005,$055,$055,$055,$055,$0FF,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$050,$000,$000
defb $000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$054,$000,$00F,$0FF,$0FF,$0FF
defb $0D5,$054,$014,$015,$000,$0A0,$0A0,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5
defb $00A,$095,$06A,$004,$006,$050,$050,$055,$055,$055,$055,$075,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$001,$055,$055,$055,$054,$000,$003,$0FF,$0FC,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$005,$055,$054,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$0AA,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000
defb $000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$055,$055,$057,$0FF,$0C0,$000,$000,$000,$000,$000
defb $000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$050,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$000,$00F,$0FF,$0FF,$0FF,$0D4
defb $014,$014,$015,$000,$0F0,$0F0,$007,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$02A
defb $0AF,$0AA,$084,$007,$052,$050,$050,$002,$0A8,$000,$075,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$015,$055,$055,$055,$040,$000,$003,$0FF,$0FC,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$001,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$0AA,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000
defb $000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$005,$055,$055,$055,$055,$05F,$0FF,$0F0,$000,$000,$000,$000,$000,$000
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$050,$000,$000,$000,$000
defb $000,$000,$000,$005,$055,$055,$055,$055,$055,$000,$00F,$0FF,$0FF,$0FF,$0D4,$014
defb $014,$015,$055,$055,$055,$057,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$0A8,$0AA
defb $0A2,$0A5,$004,$05A,$050,$050,$01A,$0AA,$040,$075,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$005,$055,$055,$055,$050,$000,$000,$003,$0FF,$0FF,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$001,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0AA,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0AA,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0AA,$0FF,$0FF,$000,$000
defb $000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$055,$055,$055,$03F,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$05F,$0D5,$050,$000,$000,$000,$000,$0AA
defb $000,$001,$055,$055,$055,$055,$055,$050,$000,$00F,$0FF,$0FF,$0FF,$0D4,$014,$014
defb $094,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$0A0,$0AA,$0A0
defb $0A5,$005,$055,$050,$055,$055,$055,$055,$075,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$055,$055,$000,$000,$000,$003,$0FF,$0FF,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0AA,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0AA,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0AA,$0FF,$0FF,$000,$000,$000
defb $055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005
defb $055,$055,$055,$055,$050,$0FF,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$000,$000
defb $03C,$000,$000,$001,$055,$055,$055,$07F,$0FD,$050,$000,$000,$000,$000,$0AA,$000
defb $015,$055,$055,$055,$055,$057,$0FF,$0FF,$00F,$0FF,$0FF,$0D5,$054,$014,$016,$094
defb $002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$0F0,$0AA,$0A0,$0F5
defb $004,$001,$052,$050,$002,$0A8,$000,$075,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$005,$055
defb $055,$055,$050,$000,$000,$000,$000,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$015,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055
defb $050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $055,$055,$055,$000,$03F,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$0FF
defb $0C0,$000,$000,$000,$000,$000,$03F,$0FF,$0C0,$000,$000,$000,$000,$0AA,$001,$055
defb $055,$055,$055,$055,$043,$0FF,$0FF,$00F,$0FF,$0FF,$0D4,$014,$014,$016,$094,$002
defb $082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$0A0,$0A0,$004,$005
defb $001,$05A,$050,$01A,$0AA,$040,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$001,$055,$055,$055
defb $054,$000,$000,$000,$000,$000,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$015,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055
defb $055,$050,$000,$00F,$0FF,$0FF,$0F0,$000,$000,$000,$000,$000,$000,$000,$0FF,$0FC
defb $000,$000,$000,$000,$000,$0FF,$0FF,$0FC,$000,$000,$000,$000,$0AA,$055,$055,$055
defb $055,$055,$054,$00F,$0FF,$0FF,$00F,$0FF,$0FF,$0D4,$014,$014,$097,$0D4,$003,$0C3
defb $0C0,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$0A0,$0A0,$004,$005,$041
defb $055,$055,$055,$055,$050,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$040
defb $000,$000,$000,$000,$000,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$005,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $000,$000,$000,$000,$000,$055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055
defb $000,$000,$003,$0FF,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$003,$0FF,$0FF,$0C0
defb $000,$000,$000,$000,$0FF,$0FF,$0FF,$0F0,$000,$000,$000,$005,$055,$055,$055,$055
defb $055,$040,$00F,$0FF,$0FF,$00F,$0FF,$0FF,$0D4,$014,$016,$094,$015,$055,$055,$055
defb $05F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$0A0,$0A0,$004,$005,$041,$001
defb $000,$0AA,$000,$010,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$000,$000,$000,$001,$055,$055,$07D,$054,$000,$000
defb $000,$000,$000,$000,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $001,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$055,$050,$000
defb $000,$000,$0FF,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$003,$0FF,$0FF,$0C0,$000
defb $000,$000,$003,$0FF,$0FF,$0FF,$0FF,$000,$000,$001,$055,$055,$055,$055,$055,$050
defb $000,$00F,$0FF,$0FF,$00F,$0FF,$0D5,$054,$014,$016,$094,$002,$082,$080,$01F,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$0F0,$0F0,$006,$005,$041,$001,$055
defb $055,$054,$010,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$055,$055,$055,$07F,$0C0,$000,$000,$000
defb $000,$000,$000,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$001
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000
defb $000,$000,$000,$055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$050,$000,$000
defb $000,$03F,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$000,$000,$000
defb $000,$003,$0FF,$0FF,$0FF,$0FF,$0F0,$000,$000,$055,$055,$055,$055,$055,$000,$000
defb $00F,$0FF,$0FF,$00F,$0FF,$0D4,$014,$014,$017,$0D4,$002,$082,$080,$01F,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$055,$055,$055,$056,$085,$001,$041,$001,$054
defb $004,$010,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$00F,$000,$000,$000
defb $000,$000,$0F0,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$040,$000,$000,$003,$0C0,$000,$000,$000,$000,$03C,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$005,$055,$055,$055,$0FF,$0FC,$000,$000,$000,$000
defb $000,$000,$0FF,$0FF,$0C0,$000,$005,$040,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000
defb $000,$000,$055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$055,$051,$050,$000,$000,$000
defb $00F,$0FF,$0FF,$0F0,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$000,$000,$000,$000
defb $00F,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$055,$055,$055,$055,$050,$000,$000,$00F
defb $0FF,$0FF,$00F,$0FF,$0D4,$014,$014,$094,$014,$003,$0C3,$0C0,$01F,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$000,$0A0,$0A0,$006,$0A4,$001,$041,$001,$004,$004
defb $010,$075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$03F,$0C0,$000,$000,$000
defb $003,$0FC,$000,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000
defb $055,$055,$040,$000,$000,$00F,$0F0,$000,$000,$000,$000,$0FF,$000,$000,$000,$055
defb $055,$000,$000,$000,$001,$055,$055,$055,$055,$0FF,$0FF,$0C0,$000,$000,$000,$000
defb $000,$03F,$0FF,$0C0,$001,$055,$040,$000,$000,$000,$000,$000,$000,$000,$055,$055
defb $040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$000,$054,$000,$000,$000,$003
defb $0FF,$0FF,$0FC,$000,$000,$000,$000,$000,$03F,$0FF,$0FC,$000,$000,$000,$000,$001
defb $05F,$0FF,$0FF,$0FF,$0FF,$0F0,$000,$015,$055,$055,$054,$000,$000,$000,$00F,$0FF
defb $0FC,$00F,$0FF,$0D4,$014,$016,$094,$015,$055,$055,$055,$05F,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0F5,$000,$0A0,$0A0,$004,$0A4,$001,$041,$041,$005,$004,$010
defb $075,$000,$000,$000,$000,$055,$055,$000,$000,$000,$03C,$0C0,$0C0,$000,$000,$003
defb $0CC,$00C,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055
defb $055,$040,$000,$000,$00F,$030,$030,$000,$000,$000,$0F3,$003,$000,$000,$055,$055
defb $000,$000,$000,$000,$055,$055,$055,$043,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000
defb $03F,$0FF,$0C0,$015,$055,$040,$000,$000,$000,$000,$000,$000,$000,$015,$055,$050
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$005,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$000,$000,$000,$055,$055,$055,$055,$055,$055,$055,$055,$055
defb $055,$055,$055,$055,$055,$055,$055,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$005,$055,$055,$055,$055,$050,$000,$054,$000,$000,$000,$000,$0FF
defb $0FF,$0FF,$000,$000,$000,$000,$000,$03F,$0FF,$0FC,$000,$000,$000,$000,$005,$055
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0C0,$015,$055,$055,$040,$000,$000,$000,$00F,$0FF,$0FC
defb $00F,$0FF,$0D4,$014,$016,$094,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0F5,$000,$0F0,$0F0,$004,$0F6,$081,$001,$041,$005,$004,$010,$075
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$03F,$0C3,$0F0,$000,$000,$003,$0FC
defb $03F,$000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055
defb $040,$000,$000,$00F,$0F0,$0FC,$000,$000,$000,$0FF,$00F,$0C0,$000,$055,$055,$000
defb $000,$000,$000,$055,$055,$054,$003,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$03F
defb $0FF,$0C5,$055,$055,$050,$000,$000,$000,$000,$000,$000,$000,$005,$055,$050,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$055,$055
defb $000,$000,$0AA,$000,$000,$055,$055,$000,$0AA,$000,$000,$000,$000,$000,$000,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$055,$055,$055,$055,$055,$000,$000,$014,$000,$000,$000,$000,$03F,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$0FF,$0FF,$0F0,$000,$000,$000,$000,$005,$055,$05F
defb $0FF,$0FF,$0FF,$0FF,$0FC,$005,$055,$054,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F
defb $0FF,$0D4,$014,$017,$0D4,$003,$0C3,$0C0,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0F5,$055,$055,$055,$054,$006,$0A1,$001,$041,$005,$004,$018,$075,$000
defb $000,$000,$000,$055,$055,$000,$000,$000,$03F,$0C3,$0F0,$000,$000,$003,$0FC,$03F
defb $000,$000,$055,$055,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$055,$055,$040
defb $000,$000,$00F,$0F0,$0FC,$000,$000,$000,$0FF,$00F,$0C0,$000,$055,$055,$000,$000
defb $000,$000,$055,$055,$040,$00F,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$03F,$0FF
defb $0D5,$055,$055,$050,$000,$000,$000,$000,$000,$000,$000,$005,$055,$054,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$055,$055,$000
defb $000,$0AA,$000,$000,$055,$055,$000,$0AA,$000,$000,$000,$000,$000,$000,$055,$055
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000
defb $005,$055,$055,$055,$055,$050,$000,$000,$015,$000,$000,$000,$000,$00F,$0FF,$0FF
defb $0F0,$000,$000,$000,$003,$0FF,$0FF,$0F0,$000,$000,$000,$000,$015,$055,$055,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0C5,$055,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF
defb $0D4,$014,$094,$015,$055,$055,$055,$05F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0F5,$000,$0A0,$0A0,$004,$0A9,$001,$001,$004,$004,$01A,$075,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$03F,$0C3,$0F0,$000,$000,$003,$0FC,$03F,$000
defb $000,$055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000
defb $000,$00F,$0F0,$0FC,$000,$000,$000,$0FF,$00F,$0C0,$000,$000,$000,$000,$000,$000
defb $000,$015,$050,$000,$00F,$0FF,$0FF,$000,$000,$000,$000,$000,$000,$03F,$0D5,$055
defb $055,$055,$050,$000,$000,$000,$000,$000,$000,$000,$001,$055,$054,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$055,$055,$000,$000
defb $0AA,$000,$000,$055,$055,$000,$0AA,$000,$000,$000,$000,$000,$000,$055,$055,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$055
defb $055,$055,$055,$055,$000,$000,$000,$015,$000,$000,$000,$000,$003,$0FF,$0FF,$0FC
defb $000,$000,$000,$003,$0FF,$0FF,$0C0,$000,$000,$000,$000,$015,$055,$055,$057,$0FF
defb $0FF,$0FF,$0FF,$0FD,$050,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4
defb $016,$094,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0F5,$000,$0A0,$0A0,$004,$029,$081,$001,$004,$004,$01A,$075,$000,$000,$000
defb $000,$000,$000,$000,$000,$030,$033,$0C3,$0F0,$000,$003,$003,$03C,$03F,$000,$000
defb $055,$055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$00C
defb $00C,$0F0,$0FC,$000,$000,$0C0,$0CF,$00F,$0C0,$000,$000,$000,$000,$000,$000,$000
defb $015,$000,$000,$03F,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$001,$055,$055,$055
defb $055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$0AA,$000,$055,$055,$000,$000,$0AA
defb $000,$000,$055,$055,$000,$0AA,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055
defb $055,$055,$050,$000,$000,$000,$005,$000,$000,$000,$000,$000,$0FF,$0FF,$0FF,$000
defb $000,$000,$00F,$0FF,$0FF,$0C0,$000,$000,$000,$000,$055,$055,$055,$055,$07F,$0FF
defb $0FF,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$016
defb $094,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0F5,$000,$0F0,$0F0,$004,$03D,$0A1,$001,$004,$006,$01F,$075,$000,$000,$000,$000
defb $000,$000,$000,$000,$0FC,$03F,$0C3,$030,$000,$00F,$0C3,$0FC,$033,$000,$000,$055
defb $055,$000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$03F,$00F
defb $0F0,$0CC,$000,$003,$0F0,$0FF,$00C,$0C0,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$03F,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$040
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$040,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$055,$050,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055
defb $055,$000,$000,$000,$000,$005,$040,$000,$000,$000,$000,$03F,$0FF,$0FF,$0C0,$000
defb $000,$00F,$0FF,$0FF,$000,$000,$000,$000,$000,$055,$055,$055,$055,$057,$0FF,$0FF
defb $0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$017,$0D4
defb $003,$0C3,$0C0,$01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5
defb $055,$055,$055,$054,$001,$0A9,$081,$006,$006,$090,$075,$000,$000,$000,$000,$000
defb $000,$000,$000,$0FC,$03F,$0FF,$0F0,$000,$00F,$0C3,$0FF,$0FF,$000,$000,$055,$055
defb $000,$000,$015,$055,$055,$055,$055,$000,$000,$055,$055,$040,$000,$03F,$00F,$0FF
defb $0FC,$000,$003,$0F0,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$03F,$0FF,$0F0,$000,$000,$000,$000,$000,$005,$055,$055,$055,$054,$014,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$015,$055,$040,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000
defb $055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$005,$055,$055,$055,$055,$050
defb $000,$000,$000,$000,$005,$045,$040,$000,$000,$000,$00F,$0FF,$0FF,$0F0,$000,$000
defb $03F,$0FF,$0FC,$000,$000,$000,$000,$001,$055,$055,$055,$055,$055,$07F,$0FF,$0FF
defb $0FF,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$094,$015,$055
defb $055,$055,$05F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD
defb $040,$028,$028,$001,$029,$0A1,$006,$086,$090,$075,$000,$000,$000,$000,$000,$000
defb $000,$000,$0CC,$03F,$0FF,$0F0,$000,$00C,$0C3,$0FF,$0FF,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$033,$00F,$0FF,$0FC
defb $000,$003,$030,$0FF,$0FF,$0C0,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $0FF,$0FF,$0F0,$000,$000,$000,$000,$001,$055,$055,$055,$055,$000,$055,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$015,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$055,$055,$055,$055,$055,$000,$000
defb $000,$000,$000,$001,$055,$054,$000,$000,$000,$003,$0FF,$0FF,$0FC,$000,$000,$03F
defb $0FF,$0FC,$000,$000,$000,$000,$000,$0FD,$055,$055,$055,$055,$057,$0FF,$0FF,$0FF
defb $000,$000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D6,$094,$002,$082,$080
defb $01F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040
defb $028,$028,$001,$03D,$0A9,$086,$0A7,$0D0,$075,$000,$000,$000,$000,$000,$000,$000
defb $000,$0FC,$033,$0C0,$000,$000,$00F,$0C3,$03C,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$03F,$00C,$0F0,$000,$000
defb $003,$0F0,$0CF,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$0FF
defb $0FF,$0C0,$000,$000,$000,$000,$015,$055,$055,$055,$050,$001,$055,$040,$000,$000
defb $000,$000,$000,$000,$000,$000,$005,$055,$054,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$055,$050,$000,$000,$000
defb $000,$000,$001,$051,$055,$040,$000,$000,$000,$0FF,$0FF,$0FF,$000,$000,$0FF,$0FF
defb $0F0,$000,$000,$000,$000,$003,$0FF,$0D5,$055,$055,$055,$054,$03F,$0FF,$0FC,$000
defb $000,$000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D6,$094,$002,$082,$080,$01F
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040,$03C
defb $03C,$001,$001,$029,$0A4,$0A4,$010,$075,$000,$000,$000,$000,$000,$000,$000,$000
defb $0FC,$03F,$0C0,$000,$000,$00F,$0C3,$0FC,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$03F,$00F,$0F0,$000,$000,$003
defb $0F0,$0FF,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$003,$0FF,$0FF
defb $0C0,$000,$000,$000,$005,$055,$055,$055,$054,$000,$005,$055,$050,$000,$000,$000
defb $000,$000,$000,$000,$000,$001,$055,$054,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$015,$055,$055,$055,$055,$000,$000,$000,$000,$000
defb $000,$000,$050,$015,$054,$000,$000,$000,$03F,$0FF,$0FF,$0C0,$000,$0FF,$0FF,$0F0
defb $000,$000,$000,$000,$003,$0FF,$0FD,$055,$055,$055,$050,$003,$0FF,$0FC,$000,$000
defb $000,$000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D7,$0D4,$003,$0C3,$0C0,$01F,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$055,$055,$055
defb $055,$001,$03D,$0A4,$0F4,$015,$075,$000,$000,$000,$000,$000,$000,$000,$000,$0CF
defb $0FF,$0C0,$000,$000,$00C,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$033,$0FF,$0F0,$000,$000,$003,$03F
defb $0FF,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$003,$0FF,$0FF,$0C0
defb $000,$000,$000,$001,$055,$055,$055,$040,$000,$001,$055,$054,$000,$000,$000,$000
defb $000,$000,$000,$000,$001,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$015,$055,$055,$055,$050,$000,$000,$000,$000,$000,$000
defb $000,$054,$001,$055,$040,$000,$000,$00F,$0FF,$0FF,$0C0,$003,$0FF,$0FF,$0C0,$000
defb $000,$000,$000,$00F,$0FF,$0FC,$055,$055,$055,$050,$000,$03F,$0F0,$000,$000,$000
defb $000,$000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$015,$055,$055,$055,$05F,$0FF,$0FF
defb $0FF,$003,$0FC,$0F3,$0F3,$003,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040,$028,$028
defb $001,$001,$0F4,$004,$01F,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$0FF,$0FF
defb $0C0,$000,$0AA,$00F,$0FF,$0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$03F,$0FF,$0F0,$000,$000,$003,$0FF,$0FF
defb $000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$000,$000
defb $000,$000,$001,$055,$055,$050,$000,$000,$000,$055,$054,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$005,$055,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000
defb $054,$000,$015,$054,$000,$000,$003,$0FF,$0FF,$000,$00F,$0FF,$0FF,$0C0,$000,$000
defb $000,$000,$00F,$0FF,$0F0,$001,$055,$055,$040,$000,$003,$0F0,$000,$000,$000,$000
defb $000,$000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF
defb $03C,$0F3,$033,$0F3,$03F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040,$03C,$03C,$001
defb $001,$004,$004,$01F,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$03C,$0C0
defb $000,$0AA,$000,$003,$0CC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$00F,$030,$000,$000,$000,$000,$0F3,$000
defb $000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$00F,$0FF,$0FF,$000,$000,$000
defb $000,$001,$055,$055,$000,$000,$000,$000,$015,$050,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$015,$054,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$005,$055,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$014
defb $000,$001,$055,$040,$000,$000,$0FF,$0FC,$000,$000,$0FF,$0FF,$000,$000,$000,$000
defb $000,$03F,$0FF,$0F0,$000,$015,$055,$040,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$00F,$0FF,$0FC,$00F,$0FF,$0D4,$002,$082,$080,$01F,$0FF,$0FF,$0FF,$0FF,$03C
defb $0F3,$03C,$0CF,$00F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$055,$055,$055,$055,$001
defb $004,$005,$05F,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$03F,$0C0,$000
defb $0AA,$000,$003,$0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$00F,$0F0,$000,$000,$000,$000,$0FF,$000,$000
defb $0AA,$000,$000,$000,$000,$000,$000,$000,$000,$03F,$0FF,$0FC,$000,$000,$000,$000
defb $000,$055,$040,$000,$000,$000,$000,$005,$040,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$015,$040,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$001,$055,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$014,$000
defb $000,$015,$050,$000,$000,$03F,$0F0,$000,$000,$00F,$0FF,$000,$000,$000,$000,$000
defb $03F,$0FF,$0C0,$000,$001,$055,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $00F,$0FF,$0FC,$00F,$0FF,$0D4,$003,$0C3,$0C0,$01F,$0FF,$0FF,$0FF,$0FF,$03C,$0C0
defb $00C,$0CF,$03F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$040,$03C,$03C,$001,$004
defb $007,$0FF,$0F5,$000,$000,$000,$000,$000,$000,$000,$000,$000,$03F,$0C0,$000,$0AA
defb $000,$003,$0FC,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$00F,$0F0,$000,$000,$000,$000,$0FF,$000,$000,$0AA
defb $000,$000,$000,$000,$000,$000,$000,$000,$007,$0FF,$0FC,$000,$000,$000,$000,$000
defb $054,$000,$000,$000,$000,$000,$001,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$005,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$0AA,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$001,$055,$050,$000,$000,$000,$000,$000,$000,$000,$000,$000,$014,$000,$000
defb $001,$040,$000,$000,$00F,$0C0,$000,$000,$000,$0FC,$000,$000,$000,$000,$000,$0FF
defb $0FF,$0C0,$000,$000,$015,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$00F
defb $0FF,$0FC,$00F,$0FF,$0D5,$055,$055,$055,$05F,$0FF,$0FF,$0FF,$0FF,$003,$0CF,$0CF
defb $03F,$003,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FD,$055,$055,$055,$055,$005,$057
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$055,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0F5,$055,$055,$055,$057,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $05F,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
defb $0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF,$0FF
 ; ---------------------------------------------------------
 ; -=-=-=- END OF LEVEL BACKGROUND -=-=-=-=-=-=-






;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
intro_screen:							     ;        Bouncy Ball screen
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
defb $55,$57,$FF,$55,$57,$D5,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $55,$57,$FF,$55,$57,$D5,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $55,$57,$FF,$55,$57,$D5,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $55,$57,$FF,$6A,$A7,$55,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$AA,$BF,$FF,$FF,$FF,$EA,$FA,$BF
defb $55,$57,$FA,$AA,$AA,$55,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$EA,$AA,$AB,$FF,$FF,$FF,$EA,$FA,$BF
defb $55,$57,$FA,$95,$6A,$55,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $EA,$FF,$FF,$FF,$FF,$FF,$FF,$EA,$FF,$AB,$FF,$AA,$AB,$EB,$FA,$FF
defb $55,$57,$FA,$95,$5A,$FF,$AA,$A5,$7A,$FF,$FF,$FE,$BE,$AA,$BF,$FE
defb $AA,$AF,$FF,$FF,$AB,$FF,$FF,$EA,$FF,$EB,$FE,$AA,$AB,$EB,$FA,$FF
defb $55,$57,$FA,$95,$5A,$FE,$A5,$A9,$FA,$FF,$FA,$BE,$AA,$AA,$AF,$FA
defb $BF,$AF,$EA,$FF,$AB,$FF,$FF,$EA,$FF,$EB,$FA,$BF,$EB,$EB,$FA,$FF
defb $55,$57,$FA,$95,$5A,$FA,$95,$6A,$FA,$FF,$FA,$BE,$AB,$FF,$AB,$EA
defb $FF,$FF,$EA,$FF,$AB,$FF,$FF,$EA,$FF,$EB,$EA,$FF,$AB,$EB,$FA,$FF
defb $D5,$55,$FA,$95,$AA,$FA,$95,$5A,$FA,$FF,$FA,$BE,$AF,$FF,$EB,$EA
defb $FF,$FF,$EB,$FF,$AB,$FF,$FF,$EA,$FE,$AB,$EA,$FF,$AB,$EB,$FA,$FF
defb $D5,$55,$7A,$AA,$AB,$FA,$55,$5A,$FA,$FF,$FA,$BE,$AF,$FF,$EB,$EB
defb $FF,$FF,$EA,$FF,$AB,$FF,$FF,$EA,$AA,$AF,$EB,$FF,$AB,$EA,$FA,$BF
defb $F5,$55,$5A,$96,$AF,$FA,$55,$5A,$FA,$BF,$FA,$BE,$AF,$FF,$EB,$EB
defb $FF,$EB,$EA,$FF,$AB,$FF,$FF,$EA,$FA,$BF,$EB,$FF,$AB,$EA,$FA,$BF
defb $F5,$55,$5A,$95,$AB,$FA,$95,$6A,$FA,$BF,$FA,$BF,$AF,$FF,$EB,$EA
defb $FF,$AB,$EA,$FE,$AB,$FF,$FF,$EA,$FE,$AF,$EA,$FF,$AB,$EA,$FA,$BF
defb $FD,$55,$56,$95,$AB,$DA,$A5,$AB,$FA,$BF,$EA,$BF,$AF,$FF,$AB,$FA
defb $BE,$AB,$FA,$FA,$AB,$FF,$FF,$FA,$FE,$AF,$EA,$FF,$AB,$EA,$FA,$BF
defb $FD,$55,$56,$AA,$AF,$56,$AA,$A5,$5E,$AA,$AA,$BF,$AF,$FF,$AB,$FA
defb $AA,$AF,$EA,$AA,$AF,$FF,$FF,$FA,$AA,$BF,$FA,$AA,$AB,$EA,$FA,$BF
defb $FF,$55,$56,$AA,$FF,$55,$6A,$55,$5F,$AA,$BE,$BF,$AF,$FF,$AF,$FF
defb $AA,$FF,$EA,$AB,$AF,$FF,$FF,$FA,$AB,$FF,$FE,$AA,$AB,$EA,$FA,$BF
defb $FF,$55,$55,$57,$FF,$55,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$EA,$FF,$AF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$D5,$55,$5F,$FF,$D5,$55,$55,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$EA,$FE,$AF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$D5,$55,$5F,$FF,$D5,$55,$55,$5F,$FF,$FC,$0F,$FF,$FF,$FF,$FF
defb $FF,$FF,$FA,$AA,$BF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$F5,$55,$7F,$FF,$D5,$55,$55,$5F,$FF,$00,$00,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$AB,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$03,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$3F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$03,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$FF,$FF
defb $FF,$D5,$55,$57,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$3F,$FF
defb $F5,$7F,$FF,$FD,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$0F,$FF
defb $D7,$FF,$FF,$FF,$F5,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$03,$FF
defb $5F,$FF,$FF,$FF,$FF,$5F,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$FD
defb $7F,$FF,$FF,$FF,$FF,$F7,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$51,$40,$00,$00,$00,$00,$FD
defb $FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$51,$40,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FD,$7F,$FF,$FF,$F5,$55,$5F,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FF,$5F,$FF,$FF,$D7,$FF,$D5,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$51,$40,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FF,$D7,$FF,$FD,$7F,$FF,$FD,$7F,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$51,$40,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$F7,$FF,$F5,$FF,$FF,$FF,$5F,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$F5,$FF,$F7,$FF,$FF,$FF,$F7,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$D7,$FF,$FF,$FF,$F5,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$7F,$DF,$FF,$FF,$FF,$FD,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$7F,$5F,$FF,$FF,$FF,$FD,$7F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$DF,$7F,$FF,$FF,$FF,$FF,$7F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$DF,$7F,$FF,$FF,$FF,$FF,$7F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$D7,$FF,$FF,$FF,$FF,$FF,$5F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F5,$FF,$FF,$FF,$FF,$FF,$DF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F5,$FF,$FF,$FF,$FF,$FF,$DF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$00,$00,$03
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F7,$FF,$FF,$FF,$FF,$FF,$D7,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$F7,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$F5,$FF,$F7
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$DF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$0F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$7F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$7F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$7F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$00,$00,$3F
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FD,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$00,$00,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$7F,$7F,$DF,$FF,$FF,$FF,$FD,$F7,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$03,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$DF,$7F,$7F,$FF,$FF,$FF,$FD,$F7,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$00,$00,$00,$00,$0F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F7,$75,$FF,$FF,$FF,$FF,$FD,$5F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$00,$00,$00,$00,$00,$00,$3F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$F7,$FF,$FF,$FF,$FF,$FF,$FF,$7F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$00,$00,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$DF,$FF,$FF,$FF,$FF,$FD,$7F,$7F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$03,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$7F,$DF,$FF,$FF,$FF,$FF,$D7,$F5,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$00,$00,$3F,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$F7,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FC,$00,$00,$03,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FD,$FF,$FF,$FF,$FF,$FF,$7F,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$C0,$00,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF








;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
keys:  								      ;       KEYS/intro SCREEN
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$95,$55,$6A,$AA,$55,$AA,$96,$AA,$96,$96,$AA,$96,$AA,$55
defb $6A,$5A,$AA,$5A,$A9,$55,$56,$AA,$A5,$6A,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$95,$55,$5A,$A5,$55,$5A,$96,$AA,$96,$95,$AA,$96,$A5,$55
defb $5A,$56,$A9,$5A,$A9,$55,$55,$AA,$A5,$6A,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$5A,$A5,$AA,$5A,$96,$AA,$96,$95,$6A,$96,$A5,$AA
defb $56,$96,$A9,$6A,$A9,$6A,$A5,$AA,$96,$5A,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$5A,$96,$AA,$96,$96,$AA,$96,$95,$6A,$96,$96,$AA
defb $9A,$A5,$A5,$AA,$A9,$6A,$A5,$AA,$96,$5A,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$5A,$96,$AA,$96,$96,$AA,$96,$96,$5A,$96,$96,$AA
defb $AA,$A5,$A5,$AA,$A9,$6A,$A5,$AA,$96,$5A,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$95,$55,$6A,$96,$AA,$96,$96,$AA,$96,$96,$96,$96,$96,$AA
defb $AA,$A9,$56,$AA,$A9,$55,$56,$AA,$5A,$96,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$95,$55,$5A,$96,$AA,$96,$96,$AA,$96,$96,$96,$96,$96,$AA
defb $AA,$AA,$5A,$AA,$A9,$55,$55,$AA,$5A,$96,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$56,$96,$AA,$96,$96,$AA,$96,$96,$A5,$96,$96,$AA
defb $AA,$AA,$5A,$AA,$A9,$6A,$A5,$6A,$55,$56,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$96,$96,$AA,$96,$96,$AA,$96,$96,$A9,$56,$96,$AA
defb $9A,$AA,$5A,$AA,$A9,$6A,$A9,$69,$55,$55,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$96,$AA,$96,$A5,$AA,$5A,$95,$AA,$56,$96,$A9,$56,$A5,$AA
defb $56,$AA,$5A,$AA,$A9,$6A,$A9,$69,$6A,$A5,$A5,$AA,$AA,$5A,$AA,$AA
defb $AA,$AA,$95,$55,$5A,$A5,$55,$5A,$A5,$55,$5A,$96,$AA,$56,$A5,$55
defb $5A,$AA,$5A,$AA,$A9,$55,$55,$A9,$6A,$A5,$A5,$55,$5A,$55,$55,$AA
defb $AA,$AA,$95,$55,$6A,$AA,$55,$AA,$A9,$55,$6A,$96,$AA,$96,$AA,$55
defb $6A,$AA,$5A,$AA,$A9,$55,$56,$A5,$AA,$A9,$65,$55,$5A,$55,$55,$AA
defb $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$EA
defb $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$EA
defb $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$EA
defb $AA,$AA,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
defb $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$EA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$99,$AA,$AA,$A5,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$6A,$AA
defb $A9,$AA,$9A,$AA,$AA,$AA,$AA,$6A,$A9,$55,$69,$55,$95,$55,$AA,$AA
defb $AA,$69,$AA,$AA,$9A,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$9A,$AA
defb $A9,$6A,$5A,$AA,$AA,$AA,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $AA,$69,$A9,$5A,$55,$5A,$A9,$5A,$99,$99,$A5,$69,$A9,$A9,$9A,$AA
defb $A9,$6A,$5A,$AA,$AA,$AA,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $A9,$A9,$A6,$A6,$9A,$6A,$A6,$A6,$96,$96,$9A,$99,$A9,$A9,$A6,$AA
defb $A9,$99,$9A,$AA,$95,$56,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $A9,$A9,$A6,$A6,$9A,$6A,$AA,$A6,$9A,$9A,$9A,$9A,$66,$66,$A6,$AA
defb $A9,$99,$9A,$AA,$AA,$AA,$AA,$6A,$A9,$55,$69,$56,$AA,$6A,$AA,$AA
defb $A9,$A9,$A5,$56,$9A,$6A,$A9,$56,$9A,$9A,$9A,$9A,$66,$66,$A6,$AA
defb $A9,$99,$9A,$AA,$AA,$AA,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $A9,$A9,$A6,$AA,$9A,$6A,$A6,$A6,$9A,$9A,$9A,$9A,$66,$66,$A6,$AA
defb $A9,$99,$9A,$AA,$95,$56,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $A9,$A9,$A6,$A6,$9A,$6A,$A6,$96,$9A,$9A,$9A,$9A,$9A,$9A,$A6,$AA
defb $A9,$A6,$9A,$AA,$AA,$AA,$AA,$6A,$A9,$AA,$A9,$AA,$AA,$6A,$AA,$AA
defb $AA,$69,$A9,$5A,$9A,$5A,$A9,$66,$9A,$9A,$A5,$6A,$9A,$9A,$9A,$AA
defb $A9,$A6,$9A,$AA,$AA,$AA,$AA,$55,$59,$55,$69,$AA,$AA,$6A,$AA,$AA
defb $AA,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$9A,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$9A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$6A,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$9A,$A9,$AA,$AA,$9A,$AA,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $6A,$AA,$AA,$AA,$AA,$AA,$A9,$55,$6A,$6A,$95,$AA,$6A,$A6,$55,$56
defb $AA,$6A,$AA,$AA,$AA,$9A,$AA,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $9A,$AA,$AA,$AA,$AA,$AA,$A9,$AA,$9A,$6A,$6A,$6A,$6A,$A6,$A9,$AA
defb $AA,$69,$99,$A9,$66,$99,$69,$5A,$A9,$5A,$99,$99,$A5,$69,$A9,$A9
defb $9A,$AA,$AA,$AA,$AA,$AA,$A9,$AA,$9A,$69,$AA,$9A,$6A,$A6,$A9,$AA
defb $A9,$A9,$69,$A6,$96,$96,$9A,$6A,$A6,$A6,$96,$96,$9A,$99,$A9,$A9
defb $A6,$AA,$AA,$AA,$55,$5A,$A9,$AA,$9A,$69,$AA,$AA,$6A,$A6,$A9,$AA
defb $A9,$A9,$A9,$A6,$A6,$9A,$9A,$6A,$AA,$A6,$9A,$9A,$9A,$9A,$66,$66
defb $A6,$AA,$AA,$AA,$AA,$AA,$A9,$55,$6A,$69,$A9,$5A,$55,$56,$A9,$AA
defb $A9,$A9,$A9,$A6,$A6,$9A,$9A,$6A,$A9,$56,$9A,$9A,$9A,$9A,$66,$66
defb $A6,$AA,$AA,$AA,$AA,$AA,$A9,$A9,$AA,$69,$AA,$9A,$6A,$A6,$A9,$AA
defb $A9,$A9,$A9,$A6,$A6,$9A,$9A,$6A,$A6,$A6,$9A,$9A,$9A,$9A,$66,$66
defb $A6,$AA,$AA,$AA,$55,$5A,$A9,$AA,$6A,$69,$AA,$9A,$6A,$A6,$A9,$AA
defb $A9,$A9,$A9,$A6,$96,$9A,$9A,$6A,$A6,$96,$9A,$9A,$9A,$9A,$9A,$9A
defb $A6,$AA,$AA,$AA,$AA,$AA,$A9,$AA,$6A,$6A,$6A,$6A,$6A,$A6,$A9,$AA
defb $AA,$69,$A9,$A9,$66,$9A,$9A,$5A,$A9,$66,$9A,$9A,$A5,$6A,$9A,$9A
defb $9A,$AA,$6A,$AA,$AA,$AA,$A9,$AA,$9A,$6A,$95,$AA,$6A,$A6,$A9,$AA
defb $AA,$6A,$AA,$AA,$A6,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $9A,$AA,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$9A,$AA,$A5,$5A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $6A,$AA,$6A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$00,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$28,$AA,$AA,$AA,$AA,$AA,$AA,$8A
defb $AA,$AA,$AA,$AA,$AA,$AA,$8A,$AA,$2A,$AA,$AA,$AA,$2A,$AA,$A8,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$28,$80,$82,$A0,$28,$0A,$AA,$2A
defb $02,$02,$80,$28,$2A,$0A,$A2,$A8,$0A,$0A,$AA,$00,$08,$02,$00,$2A
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$00,$8A,$28,$8A,$A2,$AA,$A8,$A8
defb $AA,$28,$AA,$22,$88,$A2,$A8,$AA,$28,$A2,$A8,$AA,$2A,$A2,$28,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$2A,$8A,$00,$A0,$A8,$2A,$AA,$2A
defb $0A,$28,$A0,$22,$A8,$02,$A2,$AA,$28,$A2,$AA,$0A,$2A,$02,$28,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$2A,$8A,$2A,$AA,$2A,$8A,$AA,$8A
defb $A2,$28,$8A,$22,$88,$AA,$8A,$AA,$28,$A2,$AA,$A2,$28,$A2,$28,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$2A,$8A,$80,$80,$A0,$2A,$AA,$A8
defb $0A,$02,$80,$28,$2A,$02,$AA,$AA,$0A,$0A,$A8,$0A,$08,$02,$28,$2A
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$2A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA
defb $AA,$2A,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA






;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
gameover1:							      ;       
winner_grfx:							      ;       WINNER GRAPHIC WITHIN GAMEOVER
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$005,$055,$040,$015,$055,$000,$055,$050,$055,$050,$015,$050,$000,$015,$054
defb $001,$055,$000,$001,$055,$040,$015,$055,$055,$055,$050,$055,$055,$055,$050,$000
defb $000,$03F,$0FD,$043,$0FF,$0F5,$00F,$0FF,$05F,$0FF,$050,$0FF,$0D4,$000,$0FF,$0D4
defb $00F,$0FD,$040,$00F,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0FF,$0FF,$0D5,$000
defb $000,$03F,$0FD,$043,$0FF,$0F5,$00F,$0FF,$05F,$0FF,$050,$0FF,$0F5,$000,$0FF,$0D4
defb $00F,$0FF,$050,$00F,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0FF,$0FF,$0FD,$040
defb $000,$00F,$0FF,$053,$0FF,$0F5,$03F,$0FD,$05F,$0FF,$050,$0FF,$0FD,$040,$0FF,$0D4
defb $00F,$0FF,$0D4,$00F,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0FF,$0FF,$0FF,$050
defb $000,$00F,$0FF,$05F,$0FF,$0FD,$03F,$0FD,$05F,$0FF,$050,$0FF,$0FF,$050,$0FF,$0D4
defb $00F,$0FF,$0F5,$00F,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$003,$0FF,$0FF,$0FF,$0FF,$050
defb $000,$00F,$0FF,$05F,$0FF,$0FD,$07F,$0FD,$05F,$0FF,$050,$0FF,$0FF,$054,$0FF,$0D4
defb $00F,$0FF,$0F5,$04F,$0FD,$040,$0FF,$0F5,$000,$000,$003,$0FF,$0D4,$00F,$0FF,$050
defb $000,$00F,$0FF,$05F,$0FF,$0FD,$07F,$0FD,$05F,$0FF,$050,$0FF,$0FF,$0D5,$0FF,$0D4
defb $00F,$0FF,$0FD,$05F,$0FD,$040,$0FF,$0F5,$055,$055,$043,$0FF,$0D5,$05F,$0FF,$050
defb $000,$003,$0FF,$0FF,$0F7,$0FF,$0FF,$0F5,$04F,$0FF,$050,$0FF,$0FF,$0F5,$0FF,$0D4
defb $00F,$0FF,$0FF,$05F,$0FD,$040,$0FF,$0FF,$0FF,$0FD,$043,$0FF,$0FF,$0FF,$0FF,$000
defb $000,$003,$0FF,$0FF,$0F7,$0FF,$0FF,$0F5,$04F,$0FF,$050,$0FF,$0FF,$0FD,$0FF,$0D4
defb $00F,$0FF,$0FF,$0DF,$0FD,$040,$0FF,$0FF,$0FF,$0FD,$043,$0FF,$0FF,$0FF,$0FC,$000
defb $000,$003,$0FF,$0FF,$0F7,$0FF,$0FF,$0F5,$04F,$0FF,$050,$0FF,$0FF,$0FF,$0FF,$0D4
defb $00F,$0FF,$0FF,$0FF,$0FD,$040,$0FF,$0FF,$0FF,$0FD,$043,$0FF,$0FF,$0FF,$0F0,$000
defb $000,$003,$0FF,$0FF,$0D5,$0FF,$0FF,$0F5,$04F,$0FF,$050,$0FF,$0DF,$0FF,$0FF,$0D4
defb $00F,$0FD,$0FF,$0FF,$0FD,$040,$0FF,$0FF,$0FF,$0FC,$003,$0FF,$0FF,$0FF,$0D4,$000
defb $000,$000,$0FF,$0FF,$0D5,$0FF,$0FF,$0D5,$00F,$0FF,$050,$0FF,$0D7,$0FF,$0FF,$0D4
defb $00F,$0FD,$07F,$0FF,$0FD,$040,$0FF,$0F5,$000,$000,$003,$0FF,$0D7,$0FF,$0F5,$000
defb $000,$000,$0FF,$0FF,$0D5,$0FF,$0FF,$0D5,$00F,$0FF,$050,$0FF,$0D4,$0FF,$0FF,$0D4
defb $00F,$0FD,$04F,$0FF,$0FD,$040,$0FF,$0F5,$000,$000,$003,$0FF,$0D4,$0FF,$0FD,$040
defb $000,$000,$0FF,$0FF,$0D4,$0FF,$0FF,$0D5,$00F,$0FF,$050,$0FF,$0D4,$0FF,$0FF,$0D4
defb $00F,$0FD,$04F,$0FF,$0FD,$040,$0FF,$0F5,$055,$055,$053,$0FF,$0D4,$03F,$0FD,$040
defb $000,$000,$0FF,$0FF,$054,$03F,$0FF,$0D4,$00F,$0FF,$050,$0FF,$0D4,$03F,$0FF,$0D4
defb $00F,$0FD,$043,$0FF,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0D4,$03F,$0FF,$050
defb $000,$000,$03F,$0FF,$050,$03F,$0FF,$054,$00F,$0FF,$050,$0FF,$0D4,$00F,$0FF,$0D4
defb $00F,$0FD,$040,$0FF,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0D4,$00F,$0FF,$0D4
defb $000,$000,$03F,$0FF,$050,$03F,$0FF,$050,$00F,$0FF,$050,$0FF,$0D4,$003,$0FF,$0D4
defb $00F,$0FD,$040,$03F,$0FD,$040,$0FF,$0FF,$0FF,$0FF,$053,$0FF,$0D4,$003,$0FF,$0D4
defb $000,$000,$03F,$0FC,$000,$00F,$0FF,$000,$00F,$0FF,$000,$0FF,$0C0,$000,$0FF,$0C0
defb $00F,$0FC,$000,$00F,$0FC,$000,$0FF,$0FF,$0FF,$0FF,$003,$0FF,$0C0,$003,$0FF,$0F0
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000
defb $000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000,$000




;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
gameover:							      ;       Game over graphic wording
gameover2:
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
defb $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
defb $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
defb $00,$00,$2A,$A8,$00,$02,$AA,$A0,$02,$AA,$00,$2A,$A2,$AA,$AA,$A0
defb $00,$00,$AA,$80,$0A,$A0,$00,$2A,$8A,$AA,$AA,$8A,$AA,$AA,$00,$00
defb $00,$00,$AA,$AA,$00,$02,$AA,$A0,$02,$AA,$00,$2A,$A2,$AA,$AA,$A0
defb $00,$02,$AA,$A0,$0A,$A8,$00,$AA,$8A,$AA,$AA,$8A,$AA,$AA,$80,$00
defb $00,$02,$AA,$AA,$80,$02,$AA,$A0,$02,$AA,$00,$2A,$A2,$AA,$AA,$A0
defb $00,$0A,$AA,$A8,$02,$A8,$00,$AA,$0A,$AA,$AA,$8A,$AA,$AA,$A0,$00
defb $00,$0A,$AA,$AA,$A0,$0A,$AA,$A8,$02,$AA,$00,$2A,$A2,$AA,$AA,$A0
defb $00,$2A,$AA,$AA,$02,$A8,$00,$AA,$0A,$AA,$AA,$8A,$AA,$AA,$A0,$00
defb $00,$0A,$A0,$2A,$A0,$0A,$AA,$A8,$02,$AA,$80,$AA,$A2,$A8,$00,$00
defb $00,$2A,$80,$AA,$02,$A8,$00,$AA,$0A,$A0,$00,$0A,$A0,$0A,$A0,$00
defb $00,$2A,$A0,$0A,$00,$0A,$A2,$A8,$02,$AA,$80,$AA,$A2,$A8,$00,$00
defb $00,$AA,$80,$AA,$82,$AA,$02,$A8,$0A,$A0,$00,$0A,$A0,$0A,$A0,$00
defb $00,$2A,$80,$00,$00,$0A,$A2,$A8,$02,$AA,$80,$AA,$A2,$A8,$00,$00
defb $00,$AA,$00,$2A,$80,$AA,$02,$A8,$0A,$A0,$00,$0A,$A0,$0A,$A0,$00
defb $00,$2A,$80,$00,$00,$0A,$A2,$A8,$02,$A2,$80,$A2,$A2,$AA,$AA,$80
defb $00,$AA,$00,$2A,$80,$AA,$02,$A8,$0A,$AA,$AA,$0A,$AA,$AA,$A0,$00
defb $00,$2A,$80,$AA,$A0,$2A,$A2,$AA,$02,$A2,$A2,$A2,$A2,$AA,$AA,$80
defb $00,$AA,$00,$2A,$80,$AA,$02,$A8,$0A,$AA,$AA,$0A,$AA,$AA,$80,$00
defb $00,$2A,$80,$AA,$A0,$2A,$80,$AA,$02,$A2,$A2,$A2,$A2,$AA,$AA,$80
defb $00,$AA,$00,$2A,$80,$2A,$8A,$A0,$0A,$AA,$AA,$0A,$AA,$AA,$00,$00
defb $00,$2A,$80,$AA,$A0,$2A,$80,$AA,$02,$A2,$A2,$A2,$A2,$AA,$AA,$80
defb $00,$AA,$00,$2A,$80,$2A,$8A,$A0,$0A,$AA,$AA,$0A,$AA,$A8,$00,$00
defb $00,$2A,$80,$AA,$A0,$2A,$AA,$AA,$02,$A0,$A2,$82,$A2,$A8,$00,$00
defb $00,$AA,$00,$2A,$80,$2A,$8A,$A0,$0A,$A0,$00,$0A,$A0,$AA,$00,$00
defb $00,$2A,$80,$0A,$A0,$AA,$AA,$AA,$82,$A0,$A2,$82,$A2,$A8,$00,$00
defb $00,$AA,$00,$2A,$80,$2A,$8A,$A0,$0A,$A0,$00,$0A,$A0,$AA,$80,$00
defb $00,$2A,$A0,$0A,$A0,$AA,$AA,$AA,$82,$A0,$AA,$82,$A2,$A8,$00,$00
defb $00,$AA,$80,$AA,$80,$0A,$8A,$80,$0A,$A0,$00,$0A,$A0,$2A,$80,$00
defb $00,$0A,$A0,$2A,$A0,$AA,$AA,$AA,$82,$A0,$AA,$82,$A2,$A8,$00,$00
defb $00,$2A,$80,$AA,$00,$0A,$AA,$80,$0A,$A0,$00,$0A,$A0,$2A,$80,$00
defb $00,$0A,$AA,$AA,$A0,$AA,$AA,$AA,$82,$A0,$2A,$82,$A2,$AA,$AA,$A0
defb $00,$2A,$AA,$AA,$00,$0A,$AA,$80,$0A,$AA,$AA,$8A,$A0,$2A,$A0,$00
defb $00,$02,$AA,$AA,$A0,$AA,$00,$2A,$82,$A0,$2A,$02,$A2,$AA,$AA,$A0
defb $00,$0A,$AA,$A8,$00,$0A,$AA,$00,$0A,$AA,$AA,$8A,$A0,$0A,$A0,$00
defb $00,$00,$AA,$AA,$02,$AA,$00,$2A,$A2,$A0,$2A,$02,$A2,$AA,$AA,$A0
defb $00,$02,$AA,$A8,$00,$02,$AA,$00,$0A,$AA,$AA,$8A,$A0,$0A,$A0,$00
defb $00,$00,$2A,$A8,$02,$A8,$00,$0A,$A2,$A0,$2A,$02,$A2,$AA,$AA,$A0
defb $00,$00,$AA,$80,$00,$02,$AA,$00,$0A,$AA,$AA,$8A,$A0,$0A,$A8,$00
defb $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
defb $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00



;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
;PhaserX Demo song music data
;- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -


if ($%256 != 0)
	org (($/256)*256)+256				; Align to a 256 byte page boundary
endif


noteTable
	dw $0000,$0000
	dw $00c3,$00cf,$00db,$00e9,$00f6,$0105,$0115,$0125,$0137,$0149,$015d,$0171
	dw $0187,$019f,$01b7,$01d2,$01ed,$020b,$022a,$024b,$026e,$0293,$02ba,$02e3
	dw $030f,$033e,$036f,$03a4,$03db,$0416,$0454,$0496,$04dc,$0526,$0574,$05c7
	dw $061f,$067c,$06df,$0748,$07b7,$082c,$08a8,$092c,$09b8,$0a4c,$0ae9,$0b8f
	dw $0c3f,$0cf9,$0dbf,$0e90,$0f6e,$1059,$1151,$1259,$1370,$1498,$15d2,$171e
	dw $187e,$19f3,$1b7e,$1d20,$1edc,$20b2,$22a3,$24b3,$26e1,$2931,$2ba4,$2e3c
	dw $30fc,$33e6,$36fc,$3a41,$3db8,$4164,$4547,$4966,$4dc3,$5263,$5748,$5c79
	dw $61f9,$67cc,$6df8,$7483,$7b71,$82c8,$8a8f,$92cc,$9b86,$a4c6,$ae91,$b8f3
	dw $0030,$0033,$0036,$003a,$003d,$0041,$0045,$0049,$004d,$0052,$0057,$005c ;lowest octaves
	dw $0061,$0067,$006d,$0074,$007b,$0082,$008a,$0092,$009b,$00a4,$00ae,$00b8





if ($%256 != 0)
	org (($/256)*256)+256				; Align to a 256 byte page boundary
endif

musicData
	dw startp
	dw drums
insList
	db 0	;interval (offset from the base in semitones*2)
	db 64	;phase
	db 4	;detune (offset from the base in counter units)
	db OP_ORH
	db 0
	db 0
	db 8
	db OP_XORH
drums
;tom
	dw 1000*195/160	;length in tone samples
	dw 1000	;length in drum samples
	dw 1800	;tone div
	db 1	;slide div
	db OP_DECDE	;slide direction, dec de,inc de,dec hl
	db 0	;noise div
	db 0	;noise enable
;snare
	dw 1500*195/160	;length in tone samples
	dw 1500	;length in drum samples
	dw 1500	;tone div
	db 1	;slide div
	db OP_DECDE	;slide direction, dec de,inc de,dec hl
	db 2	;noise div
	db 16	;noise enable
;kick
	dw 600*195/160	;length in tone samples
	dw 600	;length in drum samples
	dw 800	;tone div
	db 1	;slide div
	db OP_DECDE	;slide direction, dec de,inc de,dec hl
	db 0	;noise div
	db 0	;noise enable
;open hat
	dw 400*195/160	;length in tone samples
	dw 400	;length in drum samples
	dw 0	;tone div
	db 0	;slide div
	db OP_DECHL	;slide direction, dec de,inc de,dec hl
	db 1	;noise div
	db 16	;noise enable
;closed hat
	dw 100*195/160	;length in tone samples
	dw 100	;length in drum samples
	dw 0	;tone div
	db 0	;slide div
	db OP_DECHL	;slide direction, dec de,inc de,dec hl
	db 1	;noise div
	db 16	;noise enable
startp
loop
	dw pattern0
	dw pattern0
	dw pattern0
	dw pattern0
	dw pattern1
	dw pattern1
	dw pattern2
;	dw pattern2
;	dw pattern1
;	dw pattern1
	dw pattern3
	dw 0
	dw loop
pattern0
	dw 5000
	db 248,128+4,64+26,128+2,64+2
	db 249,28,64+14
	db 247,30,64+2
	db 249,31,64+14
	db 255
pattern1
	dw 5000
	db 248,128+4,64+26,128+2,64+7
	db 249,28,64+19
	db 247,30,64+7
	db 249,31,64+19
	db 255
pattern2
	dw 5000
	db 248,128+4,64+26,128+2,64+9
	db 249,28,64+21
	db 247,30,64+9
	db 249,31,64+21
	db 255
pattern3
	dw 5000/2
	db 246,128+4,64+26,128+2,64+9
	db 0,0
	db 246,28,64+21
	db 0,0
	db 247,30,64+9
	db 246,0,0
	db 246,31,64+21
	db 246,0,0
	db 255







