; Code for header to create a .vz file


	org $7b00 - 24

	defb 'VZF0'
	defb 'AGDGAME',0,0,0,0,0,0,0,0,0,0
	defb $f1
	defb $00	; lb $7b00
	defb $7b	; hb $7b00



start
	di		; Disable flashing cursor

; Enable German mod

	ld a,(30779)
	or 10		; Set bit1 + bit3!!!!!!
	ld (30779),a	; German mod

; Switch to VZ graphics mode

	ld a,($6800)
	or 8		; Hires graphics
	and $ef		; and $ef = Green, or $10 = white
	ld ($6800),a

; Select top screen

	ld a,0
	out (222),a
	ld a,$00
	call fillscreen

; Select middle screen

	ld a,1
	out (222),a
	ld a,$aa
	call fillscreen

; Select bottom screen

	ld a,2
	out (222),a
	ld a,$ff
	call fillscreen

loop
	jr loop







fillscreen
	ld hl,$7000	; Screen addres
	ld de,$7001
	ld bc,$07ff	; Size of video ram (2K)
	ld (hl),a	; Store A in first location
	ldir		; Fill all the screen with A
	ret
