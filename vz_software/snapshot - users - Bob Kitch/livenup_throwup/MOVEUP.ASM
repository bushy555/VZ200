; OPEN UP.  Fancy screen frames: 00, 01, 02, 03, 04, 05, 06, 07, 08
;
;
; SCREEN 0 - SPLAT
; SCREEN 1 - OPEN-UP
; SCREEN 2 - ROLL down
; SCREEN 3 - PUSH DOWN
; SCREEN 4 - ROLL UP
; SCREEN 5 - PUSH DOWN
; SCREEN 6 - 4 BAR Roll Down
; SCREEN 7 - L to R Sweep.
; SCREEN 8 - R to L Sweep.
;
;
;
; source : move
; origin : $bc00
; object : moveup
;
; screen replacement subs. By Bob Kitch. 25/April/1989.
;
vram	equ	$7000		; start of video
sscn	equ	$b200		; start of screen buffer
szsc	equ	$8000		; size of screen
hszx	equ	$400		; half size of screen
escn	equ	sscn + szsc	; end of screen buffer + 1
llen	equ	$20		; line length in bytes
nlin	equ	$40		; number of lines
big	equ	$ffff + 1	; equ to 65536.
zero	equ	$0		; zero for offsets
sbf1	equ	$c000		; start of picture buffers
sbf2	equ	sbf1 + szsc
sbf3	equ	sbf2 + szsc
sbf4	equ	sbf3 + szsc
sbf5	equ	sbf4 + szsc
sbf6	equ	sbf5 + szsc
sbf7	equ	sbf6 + szsc
sbf8	equ	sbf7 + szsc
dlay	equ	$4038		; delay rotuine in dos
durd	equ	$22		; delay duration in msec
turn	equ	$c9		; opcode for return
jmp	equ	$c3		; opcode for jump
ivec	equ	$787d		; 3 byte interrupt vector
;
strt	jp	sc0		; jump table for 9 pic moves.
	jp	sc1
	jp	sc2
	jp	sc3
	jp	sc4
	jp	sc5
	jp	sc6
	jp	sc7
	jp	sc8
	

; ============================================
; SCREEN 0 - SPLAT
; ============================================

sc0:	call	savr		; save registers.
	ld	hl, sbf1	; source - star of buffer.
	ld	de, sscn	; dest - start of screen.
	ld	bc, szsc	; size - screen full.
	ldir			; move it.
	call	dply		; display and pause.
	call	resr		; restore registers.
	ret			; finish.


; ============================================
; save registers and disable interrupts 
; for calculations and moves
; ============================================

savr:	di
	ex	(sp), hl	; put ret address into hl & 
	push	de		; save hl - doesnt change SP
	push	bc
	push	af
	push	hl		; put ret address on top.
				; reset HL to entry value
	ld	hl, 11		; 2 times no. of regs + 3.
	add	hl, sp		; point to h-value in stack
	push	af		; save AF reg
	ld	a, (hl)		; and put in A reg
	dec	hl		; now point to L-Value
	ld	l, (hl)		; and put in L reg
	ld	h, a		; move a-value
	pop	af		; restore AF reg
	ret

; ============================================
; restore registers and enable interrupts 
; for return to basic
; ============================================

resr:	pop	hl		; get ret address.
	pop	af
	pop	bc
	pop	de
	ex	(sp), hl	; restore HL & put ret address on stack.
	ei
	ret


; ============================================
; SCREEN 1 - OPEN-UP
; use stack to store upper half pointers. 
; use IX and IY regs to store lowere half pointers
; ============================================

sc1:	call	savr		; save registers
	push	ix
	push	iy
	ld	hl, sbf1 + hszx	; point to star of lowere half
	ld	de, sscn + hszx	; point to corresponding dest
	push	hl		; put source hl into ix
	pop	ix
	push	de
	pop	iy		; put desination de into iy
	dec	hl		; point to end of upper half
	dec	de		; point to corresponding dest.
	ld	b, $20		; half no. of screen lines.
nln1:	push	bc		; save line counter.
	ld	bc, llen	; size - 1 line
	lddr			; move it - upper half line
	push	hl		; save ptr on stack
	push	de		; save ptr on stack
	push	ix		; restore lower half soruce
	pop	hl
	push	iy		; restore lower half dest
	pop	de
	ld	bc, llen	; size - 1 line
	ldir			; move it - lower half line
	push	hl
	pop	ix		; put source hl into ix
	push	de
	pop	iy		; put dest. de into iy
	call	dply		; display and pause
	pop	de		; restore upper half ptrs
	pop	hl
	pop	bc		; restore line counter
	djnz	nln1		; whole screen moved?
	pop	iy
	pop	ix
	call	rest		; restore regs
	ret			; finish.





; ============================================
; SCREEN 2 - ROLL DOWN
; Note that screens 2 and 3 are interchanegs
; in display sequence.
; ============================================
sc2:	call	savr		; save regs
	ld	hl, sbf3	; source
	ld	de, sscn	; destination
	ld	b, nlin		; line counter
nln2	push	bc		; save line counter
	ld	bc, llen	; size - one full line
	ldir			; move it
	call	dply		; display and pause
	pop	bc		; restore line counter
	sjnz	nln2		; screen full?
	call	resr		; restore regs
	ret			; finish


; ============================================
; SCREEN 3 - PUSH DOWN
; ============================================
sc3:	call	savr		; save regs
	ld	hl, sbf4 - 1	; source - end of sbf3
	ld	b, nlin + 1	; line counter
nsn3	push	bc		; save line counter
	ld	de, escn - 1	; destination - end of screen
	ld	bc, szsc	; size - screen full
	lddr			; move it
	ld	bc, szsc - llen	; 1 screen full less 1 line
	add	hl, bc		; reset source one line on.
	call	dply		; display and pause.
	pop	bc		; restore line counter.
	djnz	nsn3		; whole screen moved?
	call	resr		; restore regs
	ret			; finish



; ============================================
; SCREEN 4 - ROLL UP
; ============================================
sc4:	call	savr		; save regs
	ld	hl, sbf5 - 1	; source - end of sbf4
	ld 	de, escn - 1	; destination - end of screen
	ld	b, nlin 	; line counter
nsn4:	push	bc		; save line counter
	ld	bc, llen	; size - 1 line
	lddr			; move it
	call	dply		; display and pause.
	pop	bc		; restore line counter.
	djnz	nsn4		; screen full?
	call	resr		; restore regs
	ret			; finish



; ============================================
; SCREEN 5 - PUSH DOWN
; ============================================
sc5:	call	savr		; save regs
	ld	hl, sbf5 - 1	; source - end of sbf4
	ld	b, nlin + 1	; line counter
nsn5:	push	bc		; save line counter
	ld	de, escn - 1	; destination - end of screen
	ld	bc, szsc	; size - screen full
	lddr			; move it
	ld	bc, szsc + llen	; 1 screen full plus 1 line
	add	hl, bc		; reset source one line back.
	call	dply		; display and pause.
	pop	bc		; restore line counter.
	djnz	nsn5		; whole screen moved?
	call	resr		; restore regs
	ret			; finish


; ============================================
; SCREEN 6 - 4 BAR Roll Down
; ============================================
sc6:	call	savr		; save regs.
	ld	hl, sbf6	; source - start of sbf6.
	ld	de, sscn	; destination - star of scrn.
	ld	b, $10		; no of lines/bar.
nbr6:	push	bc		; save line counter.
	ld	b, $4		; no of bars.
nln6:	push	bc		; save bar counter.
	ld	bc, llen	; size - 1 line.
	ldir			; move it.
	ld	bc, $200 - llen	; inc for star of next bar.
	add	hl, bc		; point to star of next bar.
	ex 	de, hl		; swap source and dest.
	add	hl, bc		; point to star of next bar.
	ex	de, hl		; swap source and dest.
	pop	bc		; restore bar counter.
	djnz	nln6		; 4 bars done?.
	ld	bc, szsc - llen	; dec for next line.
	or	a		; reset c-flag.
	sbc	hl, bc		; point to next source line.
	ex	de, hl		; swap source and dest.
	or	a		; reset c-flag.
	sbc	hl, bc		; point to dest.
	ex 	de, hl		; swap dest and source.
	call	dply		; display and pause.
	pop	bc		; restore line counter.
	djnz	nbr6		; screen finished?.
	call	resr		; restore regs.
	ret			; finish.



; ============================================
; SCREEN 7 - L TO R Sweep
; ============================================
sc7:	call	savr		; save regs
	push	ix
	push	iy
	ld	ix, sbf7	; point to incoming byte.
	ld	iy, sscn	; point to replaced byte.
	ld	b, llen		; set column counter.
ncl7:	push	bc		; save column counter.
	ld	h, $ff		; pixel mask template.
	ld	b, 4		; set pixel counter.
npx7:	push	bc		; save pixel counter.
	srl	h		; shift mask for RH. pixel.
	srl	h		; preservation in h-reg.
	ld	a, h		; put mask into acc.
	cpl			; not mask in acc.
	ld	l, a		; not mask n l-reg for LH pixel preservation.
	ld	b, nlin		; set line counter.
nln7:	ld	a, (ix + zero)	; put incoming byte into acc.
	and 	l		; mask out RH. pixels.
	ld	d, a		; save LH. pxels.
	ld	a, (iy + zero)	; put replaced byte into acc.
	and	h		; mask out LH pixels.
	or	d		; logical add RH 7 LH pixels.
	ld	(iy + zero), a	; update screen.
	ld	 de, llen	; inc by 1 line.
	add	ix, de		; point to next line/incoming
	add	iy, de		; point to next line/replaced
	djnz	nln7		; see if lines fininshed?
	call	dply		; display and pause
	ld	de, big-szsc	; dec to return to top of current column.
	add	ix, de		; point to top of current col.
	add	iy, de		; point to top of current col.
	pop	bc		; restore pixel counter.
	djnz	npx7		; see if all pixels finished?
	inc	ix		; point to next column.
	inc	iy		; point to next column.
	pop	bc		; restore column counter.
	djnz	ncl7		; see if columns fininshed.
	pop	iy
	pop	ix	
	call	regs		; restore regs.
	ret			; finish



	
; ============================================
; SCREEN 8 - R to L Sweep.
; ============================================
sc8:	call	savr		; save regs
	push	ix
	push	iy
	ld	ix, sbf8 + $1f 	; top of R.H column.
	ld	iy, sscn + $1f	; top of R.H column on screen.
	ld	b, llen		; set column counter.
ncl8:	push	bc		; save column counter.
	ld	h, $ff		; pixel mask template.
	ld	b, 4		; set pixel counter.
npx8:	push	bc		; save pixel counter.
	sla	h		; shift mask for RH. pixel.
	sla	h		; preservation in h-reg.
	ld	a, h		; put mask into acc.
	cpl			; not mask in acc.
	ld	l, a		; not mask n l-reg for LH pixel preservation.
	ld	b, nlin		; set line counter.
nln8:	ld	a, (ix + zero)	; put incoming byte into acc.
	and 	l		; mask out RH. pixels.
	ld	d, a		; save LH. pxels.
	ld	a, (iy + zero)	; put replaced byte into acc.
	and	h		; mask out LH pixels.
	or	d		; logical add RH 7 LH pixels.
	ld	(iy + zero), a	; update screen.
	ld	 de, llen	; inc by 1 line.
	add	ix, de		; point to next line/incoming
	add	iy, de		; point to next line/replaced
	djnz	nln8		; see if lines fininshed?
	call	dply		; display and pause
	ld	de, big-szsc	; dec to return to top of current column.
	add	ix, de		; point to top of current col.
	add	iy, de		; point to top of current col.
	pop	bc		; restore pixel counter.
	djnz	npx8		; see if all pixels finished?
	dec	ix		; point to next column.
	dec	iy		; point to next column.
	pop	bc		; restore column counter.
	djnz	ncl8		; see if columns fininshed.
	pop	iy
	pop	ix	
	call	regs		; restore regs.
	ret			; finish



; ============================================
; Move screen buffer to VRAM
; Do it in two halves as the procedure is interrupt driven
; and must be accomplished in 4.49 msecs to avoid flicker
; 1k block move tajes 6.09 msec on 3.54mhz z80.
; Near enough.
; ============================================
mtop:	ld	hl, sscn
	ld	de, vram
	ld	bc, hszx
	ldir			; move top half screen buffer.
	di	
	ld	bc, mbot	; swap interrupt vector to other half.
	ld	(ivec+1), bc	
	ei
	ret

mbot:	ld	hl, sscn + hszx
	ld	de, vram + hszx
	ld	bc, hszc
	ldir			; move bottom half scren. buf.

	di
	ld	a, turn
	ld	(ivec), a	; set interrupt vector to ret as both
				; halves are moved.	
	ei
	ret




; ============================================
; PAUSE
; ============================================

; interrupt driven display routine. A pause is done so that the 
; top and bottom halves of the screen can be moved from the screen
; buffer to vram.
; nb: bc reg is changed by this subroutine.
;
;
dply:	ld	a, jmp
	ld	bc, mtop
	ld	(ivec+1), bc
	ld	(ivec), a	; set up interrupt vector
	ei
	ld	bc, durd	; delay msec
	call	dlay		; do a delay - during which time the vram is updated
	di
	ret			; return to move routines

end	equ $









