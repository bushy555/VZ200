;====================================================================================
; GHOST RUSH  -  VZ200 / VZ300  (Z80, MODE(1) 128x64, CSS0)
;
; Original 6809 game, idea and graphics : Paul Shoemaker for the TRS80 CoCo. 6809.
; MC-10 6803 port                       : Simon Jonassen (Invis) for the TRS80 MC10. 6803.
; VZ200 Z80 port                        : Dave (Bushy). Created from scratch in Z80. Has taken years.
;
; Intro screen's LYNDON91 music player by Lyndon Sharp, music tune example by Shiru.
; All graphics hand drawn, pixel by bloody pixel.
;
; Game Aim : Eat the pills, dodge the falling spikey thing, and later Pac-Man / Ms Pac-Man.
; Controls : SPACE or M to reverse the ghost's direction round the ring.
;
; Assemble : pasmo ghostrus.asm ghostrus.vz

;====================================================================================

origin		equ	$8000
SCR		equ	$7000			; video RAM
LATCH		equ	$6800
BGB		equ	$B000			; clean background copy (2048 bytes) used to un-draw sprites
SPIKE_DELAY	equ	75			; ticks (25/sec) before the first spike falls : 75 = 3 seconds
JOYSTICK	equ	0			; 1 = joystick fire 

VARS	equ	$B800
spike_wait	equ	VARS+0
gpos	equ	VARS+1
gdir	equ	VARS+2
btn	equ	VARS+3
gx	equ	VARS+4
gy	equ	VARS+5
spx	equ	VARS+6
spy	equ	VARS+7
pill_on	equ	VARS+8
pill_idx equ	VARS+9
px	equ	VARS+10
py	equ	VARS+11
pac_on	equ	VARS+12
pac_kind equ	VARS+13
both	equ	VARS+14
pax	equ	VARS+15
pay	equ	VARS+16
tick	equ	VARS+17
dead	equ	VARS+18
ev_collect equ	VARS+19
pcount	equ	VARS+20
ds_rows	equ	VARS+21
ds_wb	equ	VARS+22
g_x0	equ	VARS+23
g_x1	equ	VARS+24
g_y0	equ	VARS+25
g_y1	equ	VARS+26
ps_n1	equ	VARS+27
ps_n2	equ	VARS+28
score	equ	VARS+29
hiscore	equ	VARS+31
ps_ptr	equ	VARS+33
ps_end	equ	VARS+35
ps_s1	equ	VARS+37
ps_s2	equ	VARS+39


		org	origin-24
		defb	'VZF1'
		defb	"GHOSTRUSH",0,0,0,0,0,0,0,0
		defb	$f1
		defw	start
		org	origin


;------------------------------------------------------------------------------------
start:		di
		ld	sp,$FFE0
		ld	a,8			; MODE(1), CSS0
		ld	($6800),a
		xor	a
		ld	(hiscore),a
		ld	(hiscore+1),a
restart:	call	title
		call	new_game
;------------------------------------------------------------------------------------
; main loop : 
;------------------------------------------------------------------------------------
game_loop:	call	wait_frame
		call	wait_frame
		; ---------------- un-draw everything ----------------
		ld	ix,spr_ghostA
		ld	a,(gx)
		ld	b,a
		ld	a,(gy)
		ld	c,a
		call	erase_sprite
		ld	ix,spr_spike
		ld	a,(spx)
		ld	b,a
		ld	a,(spy)
		ld	c,a
		call	erase_sprite
		ld	a,(pill_on)
		or	a
		jr	z,gl_e1
		ld	ix,spr_pill
		ld	a,(px)
		ld	b,a
		ld	a,(py)
		ld	c,a
		call	erase_sprite
gl_e1:		ld	a,(pac_on)
		or	a
		jr	z,gl_e2
		call	pac_desc
		ld	a,(pax)
		ld	b,a
		ld	a,(pay)
		ld	c,a
		call	erase_sprite
gl_e2:
		
; ---------------- input : button toggles direction ----------------
		call	read_button
		ld	hl,btn
		ld	b,(hl)
		ld	(hl),a
		or	a
		jr	z,gl_nb
		ld	a,b
		or	a
		jr	nz,gl_nb
		ld	a,(gdir)
		xor	1
		ld	(gdir),a
gl_nb:
		
; ---------------- move ghost round the ring ----------------
		ld	a,(gdir)
		or	a
		ld	a,(gpos)
		jr	nz,gl_ccw
		inc	a
		jr	gl_gp
gl_ccw:		dec	a
gl_gp:		and	127
		ld	(gpos),a
		call	calc_ghost
		ld	hl,tick
		inc	(hl)
		
; ---------------- move spike ----------------
		ld	a,(spike_wait)
		or	a
		jr	z,gl_spn
		dec	a
		ld	(spike_wait),a
		jr	nz,gl_spd
		call	new_spike_x		; delay over : first spike drops from the top
		xor	a
		ld	(spy),a
		jr	gl_spd
gl_spn:		ld	a,(spy)
		inc	a
		cp	64
		jr	c,gl_sp
		call	new_spike_x
		xor	a
gl_sp:		ld	(spy),a
gl_spd:
		
; ---------------- move Pac-Man / Ms Pac-Man ----------------
		ld	a,(pac_on)
		or	a
		call	nz,move_pac
		
; ---------------- pill ----------------
		ld	a,(pill_on)
		or	a
		call	z,new_pill
		
; ---------------- collisions ----------------
		; pill
		ld	a,(px)
		ld	b,a
		add	a,4
		ld	c,a
		ld	a,(py)
		ld	d,a
		add	a,4
		ld	e,a
		call	hit_test
		jr	nc,gl_c1
		xor	a
		ld	(pill_on),a
		inc	a
		ld	(ev_collect),a
		ld	a,(score+1)
		add	a,$10
		daa
		ld	(score+1),a
		ld	a,(score)
		adc	a,0
		daa
		ld	(score),a
		ld	hl,pcount
		inc	(hl)
gl_c1:		; spike
		ld	a,(spx)
		add	a,2
		ld	b,a
		add	a,15
		ld	c,a
		ld	a,(spy)
		ld	d,a
		add	a,8
		ld	e,a
		call	hit_test
		jr	nc,gl_c2
		ld	a,1
		ld	(dead),a
gl_c2:		; pac
		ld	a,(pac_on)
		or	a
		jr	z,gl_c3
		ld	a,(pax)
		add	a,3
		ld	b,a
		add	a,9
		ld	c,a
		ld	a,(pay)
		add	a,3
		ld	d,a
		add	a,9
		ld	e,a
		call	hit_test
		jr	nc,gl_c3
		ld	a,1
		ld	(dead),a
gl_c3:
		
; ---------------- draw everything ----------------
		ld	a,(pill_on)
		or	a
		jr	z,gl_d1
		ld	ix,spr_pill
		ld	a,(px)
		ld	b,a
		ld	a,(py)
		ld	c,a
		call	draw_sprite
gl_d1:		ld	ix,spr_spike
		ld	a,(spx)
		ld	b,a
		ld	a,(spy)
		ld	c,a
		call	draw_sprite
		ld	a,(pac_on)
		or	a
		jr	z,gl_d2
		call	pac_desc
		ld	a,(pax)
		ld	b,a
		ld	a,(pay)
		ld	c,a
		call	draw_sprite
gl_d2:		ld	ix,spr_ghostA
		ld	a,(dead)
		or	a
		jr	nz,gl_d3
		ld	a,(gpos)
		and	1
		jr	z,gl_d3
		ld	ix,spr_ghostB
gl_d3:		ld	a,(dead)
		or	a
		jr	z,gl_d4
		ld	ix,spr_dead
gl_d4:		ld	a,(gx)
		ld	b,a
		ld	a,(gy)
		ld	c,a
		call	draw_sprite
		; ---------------- events ----------------
		ld	a,(dead)
		or	a
		jp	nz,die
		ld	a,(ev_collect)
		or	a
		jp	z,game_loop
		xor	a
		ld	(ev_collect),a
		call	show_player_score
		call	sfx_bloop
		call	check_fruit
		jp	game_loop

;------------------------------------------------------------------------------------
; player died
;------------------------------------------------------------------------------------
die:		ld	de,game_over_gfx
		ld	hl,SCR+28*32+2
		ld	a,9
		ld	(ds_rows),a
		ld	a,18
		ld	(ds_wb),a
		call	blit_core
		; new high score ?
		ld	a,(hiscore)
		ld	b,a
		ld	a,(score)
		cp	b
		jr	c,die_nh
		jr	nz,die_hi
		ld	a,(hiscore+1)
		ld	b,a
		ld	a,(score+1)
		cp	b
		jr	c,die_nh
		jr	z,die_nh
die_hi:		ld	hl,(score)
		ld	(hiscore),hl
		ld	hl,hiscore
		ld	de,BGB+8*32+24
		call	draw_score
die_nh:		ld	b,25
die_w0:		call	wait_frame
		djnz	die_w0
die_w1:		call	read_button		; wait for a press...
		or	a
		jr	z,die_w1
die_w2:		call	read_button		; ...and release
		or	a
		jr	nz,die_w2
		jp	restart

;------------------------------------------------------------------------------------
; title screen : intro picture + LYNDON91 tune + animated eyes / cherry / strawberry
; Runs until S (or SPACE) is pressed.
;------------------------------------------------------------------------------------
title:		ld	hl,intro_gfx
		ld	de,SCR
		ld	bc,2048
		ldir
		ld	hl,intro_music_data
		call	playlyndon91
		di
		ld	a,songmask		; speaker lines back to rest
		ld	(LATCH),a
		ret

;------------------------------------------------------------------------------------
; set up a new game
;------------------------------------------------------------------------------------
new_game:	ld	hl,game_bg
		ld	de,BGB
		ld	bc,2048
		ldir
		ld	hl,lbl_high
		ld	de,BGB+1*32+22
		call	draw_label
		ld	hl,lbl_player
		ld	de,BGB+20*32+22
		call	draw_label
		xor	a
		ld	(score),a
		ld	(score+1),a
		ld	(gpos),a
		ld	(gdir),a
		ld	(pill_on),a
		ld	(pac_on),a
		ld	(pac_kind),a
		ld	(both),a
		ld	(dead),a
		ld	(ev_collect),a
		ld	(pcount),a
		ld	(tick),a
		ld	hl,hiscore
		ld	de,BGB+8*32+24
		call	draw_score
		ld	hl,score
		ld	de,BGB+26*32+24
		call	draw_score
		; whole background to the screen
		ld	hl,BGB
		ld	de,SCR
		ld	bc,2048
		ldir
		call	calc_ghost
		ld	a,64			; spike parked off-screen...
		ld	(spy),a
		ld	a,SPIKE_DELAY		; ...until the delay has run out
		ld	(spike_wait),a
		call	pac_spawn
		; READY! + tune
		ld	de,ready_gfx
		ld	hl,SCR+29*32+5
		ld	a,7
		ld	(ds_rows),a
		ld	a,12
		ld	(ds_wb),a
		call	blit_core
		ld	hl,song1
		ld	de,song1_end
		call	play_song
		ld	hl,SCR+29*32+5
		ld	a,7
		ld	(ds_rows),a
		ld	a,12
		ld	(ds_wb),a
		call	copy_rect
		; don't let a still-held button flip the direction on tick 1
		call	read_button
		ld	(btn),a
		ret

;------------------------------------------------------------------------------------
; one frame sync (wait for end of vertical retrace)
;------------------------------------------------------------------------------------
wait_frame:	ld	a,($6800)
		bit	7,a
		jr	nz,wait_frame
wf2:		ld	a,($6800)
		bit	7,a
		jr	z,wf2
		ret

;------------------------------------------------------------------------------------
; read_button : A=1 if SPACE / M / comma (or joystick fire) pressed
;------------------------------------------------------------------------------------
read_button:	ld	a,($68EF)		; row A4 : M(d5) SPACE(d4) ,(d2)
		or	$CB
		inc	a
		jr	nz,rb_y
		if	JOYSTICK
		in	a,($2E)
		bit	4,a
		jr	z,rb_y
		endif
		xor	a
		ret
rb_y:		ld	a,1
		ret

;------------------------------------------------------------------------------------
; random number : RandLFSR (random3) -> A, also returned in H for the callers
;------------------------------------------------------------------------------------
rnd:		call	random3
		ld	h,a
		ret

;------------------------------------------------------------------------------------
; ghost position from the track table
;------------------------------------------------------------------------------------
calc_ghost:	ld	a,(gpos)
		ld	e,a
		ld	d,0
		ld	hl,track_x
		add	hl,de
		ld	a,(hl)
		ld	(gx),a
		add	a,2
		ld	(g_x0),a
		add	a,5
		ld	(g_x1),a
		ld	hl,track_y
		add	hl,de
		ld	a,(hl)
		ld	(gy),a
		add	a,2
		ld	(g_y0),a
		add	a,5
		ld	(g_y1),a
		ret

new_spike_x:	call	rnd
		ld	a,h
		and	63
		cp	62
		jr	nc,new_spike_x
		add	a,4
		ld	(spx),a
		ret

; new random pill somewhere on the ring, not right next to the ghost
new_pill:	call	rnd
		ld	a,h
		and	31
		add	a,a
		add	a,a
		add	a,2			; idx = 4*n+2
		ld	b,a
		ld	a,(gpos)
		ld	c,a
		ld	a,b
		sub	c
		and	127			; distance ahead of the ghost
		cp	14
		jr	c,new_pill
		cp	115
		jr	nc,new_pill
		ld	e,b
		ld	d,0
		ld	hl,track_x
		add	hl,de
		ld	a,(hl)
		add	a,2
		ld	(px),a
		ld	hl,track_y
		add	hl,de
		ld	a,(hl)
		add	a,2
		ld	(py),a
		ld	a,1
		ld	(pill_on),a
		ret

;------------------------------------------------------------------------------------
; Pac-Man (moves right, 1 pixel/tick) and Ms Pac-Man (moves left)
;------------------------------------------------------------------------------------
pac_spawn:	ld	a,(pac_kind)
		ld	c,0
		or	a
		jr	z,ps_x
		ld	c,108
ps_x:		ld	a,c
		ld	(pax),a
ps_y:		call	rnd
		ld	a,h
		and	63
		cp	43
		jr	nc,ps_y
		add	a,4
		ld	(pay),a
		ret

move_pac:	ld	a,(pac_kind)
		or	a
		jr	nz,mp_left
		ld	a,(pax)
		inc	a
		ld	(pax),a
		cp	109
		ret	c
		jr	mp_end
mp_left:	ld	a,(pax)
		or	a
		jr	z,mp_end
		dec	a
		ld	(pax),a
		ret
mp_end:		ld	a,(both)
		or	a
		jr	z,mp_sp
		ld	a,(pac_kind)
		xor	1
		ld	(pac_kind),a
mp_sp:		jp	pac_spawn

; IX = descriptor of the current Pac-Man frame
pac_desc:	ld	a,(tick)
		rrca
		rrca
		and	3
		ld	e,a
		ld	d,0
		ld	hl,pac_anim
		add	hl,de
		ld	a,(hl)			; 0,1,2,1
		add	a,a
		ld	e,a
		ld	a,(pac_kind)
		or	a
		ld	hl,pac_tbl
		jr	z,pd_1
		ld	hl,mpac_tbl
pd_1:		add	hl,de
		ld	e,(hl)
		inc	hl
		ld	d,(hl)
		push	de
		pop	ix
		ret

;------------------------------------------------------------------------------------
; hit_test : ghost box vs box B=x0,C=x1,D=y0,E=y1 (exclusive end) -> carry = overlap
;------------------------------------------------------------------------------------
hit_test:	ld	a,b
		ld	hl,g_x1
		cp	(hl)
		jr	nc,ht_no
		ld	a,(g_x0)
		cp	c
		jr	nc,ht_no
		ld	a,d
		ld	hl,g_y1
		cp	(hl)
		jr	nc,ht_no
		ld	a,(g_y0)
		cp	e
		jr	nc,ht_no
		scf
		ret
ht_no:		and	a
		ret

;------------------------------------------------------------------------------------
; xy2addr : B=x (0..127) C=y (0..63)  ->  HL = video address (B,C preserved)
;------------------------------------------------------------------------------------
xy2addr:	ld	l,c
		ld	h,0
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl
		ld	a,b
		rrca
		rrca
		and	$1F
		or	l
		ld	l,a
		ld	a,h
		or	$70
		ld	h,a
		ret

; clip : returns A = rows to touch (Z if none) , sets ds_rows / ds_wb from descriptor IX
clip_rows:	ld	a,64
		sub	c
		ret	z
		ret	c
		ld	d,a
		ld	a,(ix+1)
		cp	d
		jr	c,cr_1
		ld	a,d
cr_1:		ld	(ds_rows),a
		ld	a,(ix+0)
		ld	(ds_wb),a
		ld	a,1			; (NZ)
		or	a
		ret

; erase_sprite : IX=descriptor B=x C=y : put the background back
erase_sprite:	call	clip_rows
		ret	z
		ret	c
		call	xy2addr
		jp	copy_rect

; draw_sprite  : IX=descriptor B=x C=y : transparent colour 0
draw_sprite:	call	clip_rows
		ret	z
		ret	c
		ld	a,b
		and	3
		add	a,a
		ld	e,a
		ld	d,0
		push	ix
		pop	hl
		add	hl,de
		inc	hl
		inc	hl
		ld	e,(hl)
		inc	hl
		ld	d,(hl)			; DE = shifted bitmap
		call	xy2addr			; HL = screen (DE untouched)
		; fall into blit_core

; blit_core : HL=screen DE=source (ds_rows x ds_wb bytes) colour 0 transparent
blit_core:	push	hl
		ld	a,(ds_wb)
		ld	b,a
bc_byte:	ld	a,(de)
		or	a
		jr	z,bc_skip
		ld	c,a
		rrca
		or	c
		and	$55
		ld	c,a
		add	a,a
		or	c
		cpl
		and	(hl)
		ld	c,a
		ld	a,(de)
		or	c
		ld	(hl),a
bc_skip:	inc	de
		inc	hl
		djnz	bc_byte
		pop	hl
		ld	bc,32
		add	hl,bc
		ld	a,(ds_rows)
		dec	a
		ld	(ds_rows),a
		jr	nz,blit_core
		ret

; copy_rect : copy ds_rows x ds_wb bytes of background (BGB) onto the screen at HL
copy_rect:	push	hl
		ld	d,h
		ld	e,l
		ld	a,h
		add	a,$40
		ld	h,a
		ld	a,(ds_wb)
		ld	c,a
		ld	b,0
		ldir
		pop	hl
		ld	bc,32
		add	hl,bc
		ld	a,(ds_rows)
		dec	a
		ld	(ds_rows),a
		jr	nz,copy_rect
		ret

;------------------------------------------------------------------------------------
; HUD
;------------------------------------------------------------------------------------
show_player_score:
		ld	hl,score
		ld	de,BGB+26*32+24
		jp	draw_score

; draw_label : HL=source (5 rows x 10 bytes) DE=destination in BGB ; also pushed to screen
draw_label:	push	de
		ld	b,5
dl_r:		push	bc
		ld	bc,10
		ldir
		ex	de,hl
		ld	bc,22
		add	hl,bc
		ex	de,hl
		pop	bc
		djnz	dl_r
		pop	hl
		ld	a,h
		sub	$40
		ld	h,a
		ld	a,5
		ld	(ds_rows),a
		ld	a,10
		ld	(ds_wb),a
		jp	copy_rect

; draw_score : HL=2 byte BCD (high byte first) DE=destination in BGB (4 digits of 8x8)
draw_score:	push	de
		ld	b,2
dsc_b:		ld	a,(hl)
		inc	hl
		push	hl
		push	bc
		ld	c,a
		rrca
		rrca
		rrca
		rrca
		and	15
		push	bc
		call	dsc_digit
		pop	bc
		ld	a,c
		and	15
		call	dsc_digit
		pop	bc
		pop	hl
		djnz	dsc_b
		pop	hl
		ld	a,h
		sub	$40
		ld	h,a
		ld	a,8
		ld	(ds_rows),a
		ld	(ds_wb),a
		jp	copy_rect

dsc_digit:	ld	l,a
		ld	h,0
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl
		ld	bc,score_font
		add	hl,bc
		push	de
		ld	b,8
dd_r:		ld	a,(hl)
		ld	(de),a
		inc	hl
		inc	de
		ld	a,(hl)
		ld	(de),a
		inc	hl
		ld	a,e
		add	a,31
		ld	e,a
		jr	nc,dd_nc
		inc	d
dd_nc:		djnz	dd_r
		pop	de
		inc	de
		inc	de
		ret

;------------------------------------------------------------------------------------
; fruit in the middle of the ring when the pill count hits certain values
;------------------------------------------------------------------------------------
check_fruit:	ld	a,(pcount)
		ld	hl,fruit_tab
cf_l:		ld	b,(hl)
		inc	hl
		ld	c,(hl)
		inc	hl
		ld	d,a
		ld	a,b
		or	a
		ret	z
		cp	d
		ld	a,d
		jr	nz,cf_l
		; match : C = fruit number
		ld	a,c
		cp	1
		jr	nz,cf_n1
		ld	a,1
		ld	(pac_on),a
		ld	a,c
cf_n1:		cp	2
		jr	nz,cf_n2
		ld	a,1
		ld	(both),a
cf_n2:		; draw fruit C into BGB then to the screen
		ld	l,c
		ld	h,0
		ld	d,h
		ld	e,l
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl
		add	hl,hl			; *64
		ld	b,0
		ld	e,c
		ld	d,0
		add	hl,de
		add	hl,de
		add	hl,de
		add	hl,de			; *4 -> total *68
		ld	de,fruits_gfx
		add	hl,de
		ld	de,BGB+24*32+9
		ld	b,17
cf_r:		push	bc
		ld	bc,4
		ldir
		ex	de,hl
		ld	bc,28
		add	hl,bc
		ex	de,hl
		pop	bc
		djnz	cf_r
		ld	hl,SCR+24*32+9
		ld	a,17
		ld	(ds_rows),a
		ld	a,4
		ld	(ds_wb),a
		call	copy_rect
		ld	hl,song2
		ld	de,song2_end
		jp	play_song

fruit_tab:	defb	15,0,35,1,75,2,150,3,200,4,250,5,0,0

;------------------------------------------------------------------------------------
; sound
;------------------------------------------------------------------------------------
; pick-up "bloop" : rising chirp
sfx_bloop:	ld	c,15
sb_o:		ld	d,18
sb_g:		ld	b,c
		ld	e,$28			; bit5 high / bit0 low, toggles to $09 (antiphase)
sb_t:		ld	a,e
		xor	$21
		ld	e,a
		ld	($6800),a
		nop
		nop
		nop
		nop
		nop
		nop
		nop
		nop
		nop
		djnz	sb_t
		ds	15
		dec	d
		jr	nz,sb_g
		dec	c
		dec	c
		ld	a,c
		cp	3
		jr	nc,sb_o
		ld	a,8
		ld	($6800),a
		ret

; two voice pulse mixer, entries of 2 bytes (note,note) played for 780 samples each
; HL=song start DE=song end
play_song:	ld	(ps_ptr),hl
		ld	(ps_end),de
		ld	hl,0
		ld	(ps_s1),hl
		ld	(ps_s2),hl
ps_next:	ld	hl,(ps_ptr)
		ld	de,(ps_end)
		ld	a,l
		xor	e
		ld	b,a
		ld	a,h
		xor	d
		or	b
		jr	nz,ps_go
		ld	a,8
		ld	($6800),a
		ret
ps_go:		ld	a,(hl)
		ld	(ps_n1),a
		inc	hl
		ld	a,(hl)
		ld	(ps_n2),a
		inc	hl
		ld	(ps_ptr),hl
		ld	a,(ps_n2)
		call	get_freq
		push	de			; f1
		ld	a,(ps_n1)
		call	get_freq		; DE = f2
		pop	bc			; BC = f1
		ld	hl,(ps_s1)
		ld	ix,(ps_s2)
		exx
		ld	bc,780
		exx
snd_samp:	add	hl,bc
		sbc	a,a
		add	ix,de
		jr	c,snd_on
		or	a
		jr	nz,snd_on
		ld	a,$28			; pulse low  : bit5 high
		jr	snd_out
snd_on:		ld	a,$09			; pulse high : bit0 high (antiphase)
snd_out:	ld	($6800),a
		exx
		dec	bc
		ld	a,b
		or	c
		exx
		ds	33
		jr	nz,snd_samp
		ld	(ps_s1),hl
		ld	(ps_s2),ix
		jr	ps_next

get_freq:	ld	l,a
		ld	h,0
		add	hl,hl
		ld	de,note_table
		add	hl,de
		ld	e,(hl)
		inc	hl
		ld	d,(hl)
		ret

;====================================================================================
; DATA
;====================================================================================
pac_anim:	defb	0,1,2,1
pac_tbl:	defw	spr_pac1,spr_pac2,spr_pac3
mpac_tbl:	defw	spr_mpac1,spr_mpac2,spr_mpac3

spr_ghostA:	defb	3,9
	defw	spr_ghostA_0,spr_ghostA_1,spr_ghostA_2,spr_ghostA_3
spr_ghostA_0:
	defb	$0A,$A8,$00
	defb	$2F,$FE,$00
	defb	$BF,$FF,$80
	defb	$B6,$DB,$80
	defb	$B5,$D7,$80
	defb	$BF,$FF,$80
	defb	$BF,$FF,$80
	defb	$BE,$FB,$80
	defb	$28,$A2,$00
spr_ghostA_1:
	defb	$02,$AA,$00
	defb	$0B,$FF,$80
	defb	$2F,$FF,$E0
	defb	$2D,$B6,$E0
	defb	$2D,$75,$E0
	defb	$2F,$FF,$E0
	defb	$2F,$FF,$E0
	defb	$2F,$BE,$E0
	defb	$0A,$28,$80
spr_ghostA_2:
	defb	$00,$AA,$80
	defb	$02,$FF,$E0
	defb	$0B,$FF,$F8
	defb	$0B,$6D,$B8
	defb	$0B,$5D,$78
	defb	$0B,$FF,$F8
	defb	$0B,$FF,$F8
	defb	$0B,$EF,$B8
	defb	$02,$8A,$20
spr_ghostA_3:
	defb	$00,$2A,$A0
	defb	$00,$BF,$F8
	defb	$02,$FF,$FE
	defb	$02,$DB,$6E
	defb	$02,$D7,$5E
	defb	$02,$FF,$FE
	defb	$02,$FF,$FE
	defb	$02,$FB,$EE
	defb	$00,$A2,$88
spr_ghostB:	defb	3,9
	defw	spr_ghostB_0,spr_ghostB_1,spr_ghostB_2,spr_ghostB_3
spr_ghostB_0:
	defb	$0A,$A8,$00
	defb	$2F,$FE,$00
	defb	$BF,$FF,$80
	defb	$B6,$DB,$80
	defb	$B5,$D7,$80
	defb	$BF,$FF,$80
	defb	$BF,$FF,$80
	defb	$BB,$EF,$80
	defb	$22,$8A,$00
spr_ghostB_1:
	defb	$02,$AA,$00
	defb	$0B,$FF,$80
	defb	$2F,$FF,$E0
	defb	$2D,$B6,$E0
	defb	$2D,$75,$E0
	defb	$2F,$FF,$E0
	defb	$2F,$FF,$E0
	defb	$2E,$FB,$E0
	defb	$08,$A2,$80
spr_ghostB_2:
	defb	$00,$AA,$80
	defb	$02,$FF,$E0
	defb	$0B,$FF,$F8
	defb	$0B,$6D,$B8
	defb	$0B,$5D,$78
	defb	$0B,$FF,$F8
	defb	$0B,$FF,$F8
	defb	$0B,$BE,$F8
	defb	$02,$28,$A0
spr_ghostB_3:
	defb	$00,$2A,$A0
	defb	$00,$BF,$F8
	defb	$02,$FF,$FE
	defb	$02,$DB,$6E
	defb	$02,$D7,$5E
	defb	$02,$FF,$FE
	defb	$02,$FF,$FE
	defb	$02,$EF,$BE
	defb	$00,$8A,$28
spr_dead:	defb	3,9
	defw	spr_dead_0,spr_dead_1,spr_dead_2,spr_dead_3
spr_dead_0:
	defb	$0A,$A8,$00
	defb	$2A,$AA,$00
	defb	$AA,$AA,$80
	defb	$A5,$96,$80
	defb	$AA,$AA,$80
	defb	$A6,$66,$80
	defb	$99,$99,$80
	defb	$AA,$AA,$80
	defb	$28,$A2,$00
spr_dead_1:
	defb	$02,$AA,$00
	defb	$0A,$AA,$80
	defb	$2A,$AA,$A0
	defb	$29,$65,$A0
	defb	$2A,$AA,$A0
	defb	$29,$99,$A0
	defb	$26,$66,$60
	defb	$2A,$AA,$A0
	defb	$0A,$28,$80
spr_dead_2:
	defb	$00,$AA,$80
	defb	$02,$AA,$A0
	defb	$0A,$AA,$A8
	defb	$0A,$59,$68
	defb	$0A,$AA,$A8
	defb	$0A,$66,$68
	defb	$09,$99,$98
	defb	$0A,$AA,$A8
	defb	$02,$8A,$20
spr_dead_3:
	defb	$00,$2A,$A0
	defb	$00,$AA,$A8
	defb	$02,$AA,$AA
	defb	$02,$96,$5A
	defb	$02,$AA,$AA
	defb	$02,$99,$9A
	defb	$02,$66,$66
	defb	$02,$AA,$AA
	defb	$00,$A2,$88
spr_pac1:	defb	5,15
	defw	spr_pac1_0,spr_pac1_1,spr_pac1_2,spr_pac1_3
spr_pac1_0:
	defb	$00,$2A,$A0,$00,$00
	defb	$02,$95,$5A,$00,$00
	defb	$09,$55,$55,$80,$00
	defb	$25,$55,$55,$60,$00
	defb	$25,$55,$55,$60,$00
	defb	$95,$55,$55,$58,$00
	defb	$95,$55,$55,$58,$00
	defb	$95,$5A,$AA,$A8,$00
	defb	$95,$55,$55,$58,$00
	defb	$95,$55,$55,$58,$00
	defb	$25,$55,$55,$60,$00
	defb	$25,$55,$55,$60,$00
	defb	$09,$55,$55,$80,$00
	defb	$02,$95,$5A,$00,$00
	defb	$00,$2A,$A0,$00,$00
spr_pac1_1:
	defb	$00,$0A,$A8,$00,$00
	defb	$00,$A5,$56,$80,$00
	defb	$02,$55,$55,$60,$00
	defb	$09,$55,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$25,$55,$55,$56,$00
	defb	$25,$55,$55,$56,$00
	defb	$25,$56,$AA,$AA,$00
	defb	$25,$55,$55,$56,$00
	defb	$25,$55,$55,$56,$00
	defb	$09,$55,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$02,$55,$55,$60,$00
	defb	$00,$A5,$56,$80,$00
	defb	$00,$0A,$A8,$00,$00
spr_pac1_2:
	defb	$00,$02,$AA,$00,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$95,$55,$58,$00
	defb	$02,$55,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$09,$55,$55,$55,$80
	defb	$09,$55,$55,$55,$80
	defb	$09,$55,$AA,$AA,$80
	defb	$09,$55,$55,$55,$80
	defb	$09,$55,$55,$55,$80
	defb	$02,$55,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$00,$95,$55,$58,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$02,$AA,$00,$00
spr_pac1_3:
	defb	$00,$00,$AA,$80,$00
	defb	$00,$0A,$55,$68,$00
	defb	$00,$25,$55,$56,$00
	defb	$00,$95,$55,$55,$80
	defb	$00,$95,$55,$55,$80
	defb	$02,$55,$55,$55,$60
	defb	$02,$55,$55,$55,$60
	defb	$02,$55,$6A,$AA,$A0
	defb	$02,$55,$55,$55,$60
	defb	$02,$55,$55,$55,$60
	defb	$00,$95,$55,$55,$80
	defb	$00,$95,$55,$55,$80
	defb	$00,$25,$55,$56,$00
	defb	$00,$0A,$55,$68,$00
	defb	$00,$00,$AA,$80,$00
spr_pac2:	defb	5,15
	defw	spr_pac2_0,spr_pac2_1,spr_pac2_2,spr_pac2_3
spr_pac2_0:
	defb	$00,$2A,$A0,$00,$00
	defb	$02,$95,$5A,$00,$00
	defb	$09,$55,$55,$80,$00
	defb	$25,$55,$55,$60,$00
	defb	$25,$55,$55,$60,$00
	defb	$95,$55,$56,$A0,$00
	defb	$95,$55,$A8,$00,$00
	defb	$95,$6A,$00,$00,$00
	defb	$95,$55,$A8,$00,$00
	defb	$95,$55,$56,$A0,$00
	defb	$25,$55,$55,$60,$00
	defb	$25,$55,$55,$60,$00
	defb	$09,$55,$55,$80,$00
	defb	$02,$95,$5A,$00,$00
	defb	$00,$2A,$A0,$00,$00
spr_pac2_1:
	defb	$00,$0A,$A8,$00,$00
	defb	$00,$A5,$56,$80,$00
	defb	$02,$55,$55,$60,$00
	defb	$09,$55,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$25,$55,$55,$A8,$00
	defb	$25,$55,$6A,$00,$00
	defb	$25,$5A,$80,$00,$00
	defb	$25,$55,$6A,$00,$00
	defb	$25,$55,$55,$A8,$00
	defb	$09,$55,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$02,$55,$55,$60,$00
	defb	$00,$A5,$56,$80,$00
	defb	$00,$0A,$A8,$00,$00
spr_pac2_2:
	defb	$00,$02,$AA,$00,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$95,$55,$58,$00
	defb	$02,$55,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$09,$55,$55,$6A,$00
	defb	$09,$55,$5A,$80,$00
	defb	$09,$56,$A0,$00,$00
	defb	$09,$55,$5A,$80,$00
	defb	$09,$55,$55,$6A,$00
	defb	$02,$55,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$00,$95,$55,$58,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$02,$AA,$00,$00
spr_pac2_3:
	defb	$00,$00,$AA,$80,$00
	defb	$00,$0A,$55,$68,$00
	defb	$00,$25,$55,$56,$00
	defb	$00,$95,$55,$55,$80
	defb	$00,$95,$55,$55,$80
	defb	$02,$55,$55,$5A,$80
	defb	$02,$55,$56,$A0,$00
	defb	$02,$55,$A8,$00,$00
	defb	$02,$55,$56,$A0,$00
	defb	$02,$55,$55,$5A,$80
	defb	$00,$95,$55,$55,$80
	defb	$00,$95,$55,$55,$80
	defb	$00,$25,$55,$56,$00
	defb	$00,$0A,$55,$68,$00
	defb	$00,$00,$AA,$80,$00
spr_pac3:	defb	4,15
	defw	spr_pac3_0,spr_pac3_1,spr_pac3_2,spr_pac3_3
spr_pac3_0:
	defb	$00,$2A,$A0,$00
	defb	$02,$95,$58,$00
	defb	$09,$55,$58,$00
	defb	$25,$55,$60,$00
	defb	$25,$55,$80,$00
	defb	$95,$56,$00,$00
	defb	$95,$58,$00,$00
	defb	$95,$60,$00,$00
	defb	$95,$58,$00,$00
	defb	$95,$56,$00,$00
	defb	$25,$55,$80,$00
	defb	$25,$55,$60,$00
	defb	$09,$55,$58,$00
	defb	$02,$95,$58,$00
	defb	$00,$2A,$A0,$00
spr_pac3_1:
	defb	$00,$0A,$A8,$00
	defb	$00,$A5,$56,$00
	defb	$02,$55,$56,$00
	defb	$09,$55,$58,$00
	defb	$09,$55,$60,$00
	defb	$25,$55,$80,$00
	defb	$25,$56,$00,$00
	defb	$25,$58,$00,$00
	defb	$25,$56,$00,$00
	defb	$25,$55,$80,$00
	defb	$09,$55,$60,$00
	defb	$09,$55,$58,$00
	defb	$02,$55,$56,$00
	defb	$00,$A5,$56,$00
	defb	$00,$0A,$A8,$00
spr_pac3_2:
	defb	$00,$02,$AA,$00
	defb	$00,$29,$55,$80
	defb	$00,$95,$55,$80
	defb	$02,$55,$56,$00
	defb	$02,$55,$58,$00
	defb	$09,$55,$60,$00
	defb	$09,$55,$80,$00
	defb	$09,$56,$00,$00
	defb	$09,$55,$80,$00
	defb	$09,$55,$60,$00
	defb	$02,$55,$58,$00
	defb	$02,$55,$56,$00
	defb	$00,$95,$55,$80
	defb	$00,$29,$55,$80
	defb	$00,$02,$AA,$00
spr_pac3_3:
	defb	$00,$00,$AA,$80
	defb	$00,$0A,$55,$60
	defb	$00,$25,$55,$60
	defb	$00,$95,$55,$80
	defb	$00,$95,$56,$00
	defb	$02,$55,$58,$00
	defb	$02,$55,$60,$00
	defb	$02,$55,$80,$00
	defb	$02,$55,$60,$00
	defb	$02,$55,$58,$00
	defb	$00,$95,$56,$00
	defb	$00,$95,$55,$80
	defb	$00,$25,$55,$60
	defb	$00,$0A,$55,$60
	defb	$00,$00,$AA,$80
spr_mpac1:	defb	5,16
	defw	spr_mpac1_0,spr_mpac1_1,spr_mpac1_2,spr_mpac1_3
spr_mpac1_0:
	defb	$00,$00,$02,$80,$00
	defb	$00,$0A,$AB,$E0,$00
	defb	$00,$A5,$5F,$E0,$00
	defb	$02,$55,$5F,$BA,$00
	defb	$09,$55,$55,$EF,$80
	defb	$09,$55,$55,$7F,$80
	defb	$25,$55,$AA,$7E,$00
	defb	$B5,$55,$55,$56,$00
	defb	$BD,$55,$55,$56,$00
	defb	$B5,$55,$55,$56,$00
	defb	$25,$55,$56,$56,$00
	defb	$09,$55,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$02,$55,$55,$60,$00
	defb	$00,$A5,$56,$80,$00
	defb	$00,$0A,$A8,$00,$00
spr_mpac1_1:
	defb	$00,$00,$00,$A0,$00
	defb	$00,$02,$AA,$F8,$00
	defb	$00,$29,$57,$F8,$00
	defb	$00,$95,$57,$EE,$80
	defb	$02,$55,$55,$7B,$E0
	defb	$02,$55,$55,$5F,$E0
	defb	$09,$55,$6A,$9F,$80
	defb	$2D,$55,$55,$55,$80
	defb	$2F,$55,$55,$55,$80
	defb	$2D,$55,$55,$55,$80
	defb	$09,$55,$55,$95,$80
	defb	$02,$55,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$00,$95,$55,$58,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$02,$AA,$00,$00
spr_mpac1_2:
	defb	$00,$00,$00,$28,$00
	defb	$00,$00,$AA,$BE,$00
	defb	$00,$0A,$55,$FE,$00
	defb	$00,$25,$55,$FB,$A0
	defb	$00,$95,$55,$5E,$F8
	defb	$00,$95,$55,$57,$F8
	defb	$02,$55,$5A,$A7,$E0
	defb	$0B,$55,$55,$55,$60
	defb	$0B,$D5,$55,$55,$60
	defb	$0B,$55,$55,$55,$60
	defb	$02,$55,$55,$65,$60
	defb	$00,$95,$55,$55,$80
	defb	$00,$95,$55,$55,$80
	defb	$00,$25,$55,$56,$00
	defb	$00,$0A,$55,$68,$00
	defb	$00,$00,$AA,$80,$00
spr_mpac1_3:
	defb	$00,$00,$00,$0A,$00
	defb	$00,$00,$2A,$AF,$80
	defb	$00,$02,$95,$7F,$80
	defb	$00,$09,$55,$7E,$E8
	defb	$00,$25,$55,$57,$BE
	defb	$00,$25,$55,$55,$FE
	defb	$00,$95,$56,$A9,$F8
	defb	$02,$D5,$55,$55,$58
	defb	$02,$F5,$55,$55,$58
	defb	$02,$D5,$55,$55,$58
	defb	$00,$95,$55,$59,$58
	defb	$00,$25,$55,$55,$60
	defb	$00,$25,$55,$55,$60
	defb	$00,$09,$55,$55,$80
	defb	$00,$02,$95,$5A,$00
	defb	$00,$00,$2A,$A0,$00
spr_mpac2:	defb	5,16
	defw	spr_mpac2_0,spr_mpac2_1,spr_mpac2_2,spr_mpac2_3
spr_mpac2_0:
	defb	$00,$00,$28,$00,$00
	defb	$00,$AA,$BE,$00,$00
	defb	$0A,$55,$FE,$00,$00
	defb	$25,$55,$FB,$A0,$00
	defb	$95,$55,$5E,$F8,$00
	defb	$BD,$5A,$57,$F8,$00
	defb	$AA,$96,$97,$E0,$00
	defb	$00,$29,$55,$60,$00
	defb	$00,$02,$95,$60,$00
	defb	$00,$29,$55,$60,$00
	defb	$AA,$95,$65,$60,$00
	defb	$BD,$55,$55,$80,$00
	defb	$95,$55,$55,$80,$00
	defb	$25,$55,$56,$00,$00
	defb	$0A,$55,$68,$00,$00
	defb	$00,$AA,$80,$00,$00
spr_mpac2_1:
	defb	$00,$00,$0A,$00,$00
	defb	$00,$2A,$AF,$80,$00
	defb	$02,$95,$7F,$80,$00
	defb	$09,$55,$7E,$E8,$00
	defb	$25,$55,$57,$BE,$00
	defb	$2F,$56,$95,$FE,$00
	defb	$2A,$A5,$A5,$F8,$00
	defb	$00,$0A,$55,$58,$00
	defb	$00,$00,$A5,$58,$00
	defb	$00,$0A,$55,$58,$00
	defb	$2A,$A5,$59,$58,$00
	defb	$2F,$55,$55,$60,$00
	defb	$25,$55,$55,$60,$00
	defb	$09,$55,$55,$80,$00
	defb	$02,$95,$5A,$00,$00
	defb	$00,$2A,$A0,$00,$00
spr_mpac2_2:
	defb	$00,$00,$02,$80,$00
	defb	$00,$0A,$AB,$E0,$00
	defb	$00,$A5,$5F,$E0,$00
	defb	$02,$55,$5F,$BA,$00
	defb	$09,$55,$55,$EF,$80
	defb	$0B,$D5,$A5,$7F,$80
	defb	$0A,$A9,$69,$7E,$00
	defb	$00,$02,$95,$56,$00
	defb	$00,$00,$29,$56,$00
	defb	$00,$02,$95,$56,$00
	defb	$0A,$A9,$56,$56,$00
	defb	$0B,$D5,$55,$58,$00
	defb	$09,$55,$55,$58,$00
	defb	$02,$55,$55,$60,$00
	defb	$00,$A5,$56,$80,$00
	defb	$00,$0A,$A8,$00,$00
spr_mpac2_3:
	defb	$00,$00,$00,$A0,$00
	defb	$00,$02,$AA,$F8,$00
	defb	$00,$29,$57,$F8,$00
	defb	$00,$95,$57,$EE,$80
	defb	$02,$55,$55,$7B,$E0
	defb	$02,$F5,$69,$5F,$E0
	defb	$02,$AA,$5A,$5F,$80
	defb	$00,$00,$A5,$55,$80
	defb	$00,$00,$0A,$55,$80
	defb	$00,$00,$A5,$55,$80
	defb	$02,$AA,$55,$95,$80
	defb	$02,$F5,$55,$56,$00
	defb	$02,$55,$55,$56,$00
	defb	$00,$95,$55,$58,$00
	defb	$00,$29,$55,$A0,$00
	defb	$00,$02,$AA,$00,$00
spr_mpac3:	defb	4,16
	defw	spr_mpac3_0,spr_mpac3_1,spr_mpac3_2,spr_mpac3_3
spr_mpac3_0:
	defb	$00,$02,$80,$00
	defb	$2A,$AB,$E0,$00
	defb	$B5,$5F,$E0,$00
	defb	$2D,$5F,$BA,$00
	defb	$09,$65,$EF,$80
	defb	$02,$69,$7F,$80
	defb	$00,$9A,$7E,$00
	defb	$00,$25,$56,$00
	defb	$00,$09,$56,$00
	defb	$00,$25,$56,$00
	defb	$00,$96,$56,$00
	defb	$02,$55,$58,$00
	defb	$09,$55,$58,$00
	defb	$2D,$55,$60,$00
	defb	$B5,$56,$80,$00
	defb	$2A,$A8,$00,$00
spr_mpac3_1:
	defb	$00,$00,$A0,$00
	defb	$0A,$AA,$F8,$00
	defb	$2D,$57,$F8,$00
	defb	$0B,$57,$EE,$80
	defb	$02,$59,$7B,$E0
	defb	$00,$9A,$5F,$E0
	defb	$00,$26,$9F,$80
	defb	$00,$09,$55,$80
	defb	$00,$02,$55,$80
	defb	$00,$09,$55,$80
	defb	$00,$25,$95,$80
	defb	$00,$95,$56,$00
	defb	$02,$55,$56,$00
	defb	$0B,$55,$58,$00
	defb	$2D,$55,$A0,$00
	defb	$0A,$AA,$00,$00
spr_mpac3_2:
	defb	$00,$00,$28,$00
	defb	$02,$AA,$BE,$00
	defb	$0B,$55,$FE,$00
	defb	$02,$D5,$FB,$A0
	defb	$00,$96,$5E,$F8
	defb	$00,$26,$97,$F8
	defb	$00,$09,$A7,$E0
	defb	$00,$02,$55,$60
	defb	$00,$00,$95,$60
	defb	$00,$02,$55,$60
	defb	$00,$09,$65,$60
	defb	$00,$25,$55,$80
	defb	$00,$95,$55,$80
	defb	$02,$D5,$56,$00
	defb	$0B,$55,$68,$00
	defb	$02,$AA,$80,$00
spr_mpac3_3:
	defb	$00,$00,$0A,$00
	defb	$00,$AA,$AF,$80
	defb	$02,$D5,$7F,$80
	defb	$00,$B5,$7E,$E8
	defb	$00,$25,$97,$BE
	defb	$00,$09,$A5,$FE
	defb	$00,$02,$69,$F8
	defb	$00,$00,$95,$58
	defb	$00,$00,$25,$58
	defb	$00,$00,$95,$58
	defb	$00,$02,$59,$58
	defb	$00,$09,$55,$60
	defb	$00,$25,$55,$60
	defb	$00,$B5,$55,$80
	defb	$02,$D5,$5A,$00
	defb	$00,$AA,$A0,$00
spr_pill:	defb	2,4
	defw	spr_pill_0,spr_pill_1,spr_pill_2,spr_pill_3
spr_pill_0:
	defb	$28,$00
	defb	$BE,$00
	defb	$BE,$00
	defb	$28,$00
spr_pill_1:
	defb	$0A,$00
	defb	$2F,$80
	defb	$2F,$80
	defb	$0A,$00
spr_pill_2:
	defb	$02,$80
	defb	$0B,$E0
	defb	$0B,$E0
	defb	$02,$80
spr_pill_3:
	defb	$00,$A0
	defb	$02,$F8
	defb	$02,$F8
	defb	$00,$A0
spr_spike:	defb	6,8
	defw	spr_spike_0,spr_spike_1,spr_spike_2,spr_spike_3
spr_spike_0:
	defb	$2A,$AA,$AA,$AA,$A0,$00
	defb	$BF,$FF,$FF,$FF,$F8,$00
	defb	$BA,$EB,$AB,$AE,$B8,$00
	defb	$25,$96,$56,$59,$60,$00
	defb	$26,$96,$9A,$59,$60,$00
	defb	$08,$98,$22,$62,$60,$00
	defb	$00,$98,$00,$82,$60,$00
	defb	$00,$20,$00,$00,$80,$00
spr_spike_1:
	defb	$0A,$AA,$AA,$AA,$A8,$00
	defb	$2F,$FF,$FF,$FF,$FE,$00
	defb	$2E,$BA,$EA,$EB,$AE,$00
	defb	$09,$65,$95,$96,$58,$00
	defb	$09,$A5,$A6,$96,$58,$00
	defb	$02,$26,$08,$98,$98,$00
	defb	$00,$26,$00,$20,$98,$00
	defb	$00,$08,$00,$00,$20,$00
spr_spike_2:
	defb	$02,$AA,$AA,$AA,$AA,$00
	defb	$0B,$FF,$FF,$FF,$FF,$80
	defb	$0B,$AE,$BA,$BA,$EB,$80
	defb	$02,$59,$65,$65,$96,$00
	defb	$02,$69,$69,$A5,$96,$00
	defb	$00,$89,$82,$26,$26,$00
	defb	$00,$09,$80,$08,$26,$00
	defb	$00,$02,$00,$00,$08,$00
spr_spike_3:
	defb	$00,$AA,$AA,$AA,$AA,$80
	defb	$02,$FF,$FF,$FF,$FF,$E0
	defb	$02,$EB,$AE,$AE,$BA,$E0
	defb	$00,$96,$59,$59,$65,$80
	defb	$00,$9A,$5A,$69,$65,$80
	defb	$00,$22,$60,$89,$89,$80
	defb	$00,$02,$60,$02,$09,$80
	defb	$00,$00,$80,$00,$02,$00

track_x:
	defb	$27,$29,$2A,$2C,$2D,$2F,$30,$32,$33,$35,$36,$37,$39,$3A,$3C,$3D
	defb	$3E,$40,$41,$42,$43,$44,$45,$46,$47,$48,$49,$49,$4A,$4A,$4B,$4B
	defb	$4B,$4B,$4B,$4A,$4A,$49,$49,$48,$47,$46,$45,$44,$43,$42,$41,$40
	defb	$3E,$3D,$3C,$3A,$39,$37,$36,$34,$33,$32,$30,$2F,$2D,$2C,$2A,$29
	defb	$27,$25,$24,$22,$21,$1F,$1E,$1C,$1B,$19,$18,$17,$15,$14,$12,$11
	defb	$10,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$06,$05,$05,$04,$04,$03,$03
	defb	$03,$03,$03,$04,$04,$05,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E
	defb	$10,$11,$12,$14,$15,$17,$18,$1A,$1B,$1C,$1E,$1F,$21,$22,$24,$25
track_y:
	defb	$02,$03,$03,$03,$03,$03,$03,$04,$04,$04,$05,$05,$06,$06,$07,$08
	defb	$09,$09,$0A,$0B,$0C,$0D,$0E,$0F,$11,$12,$13,$15,$16,$17,$19,$1A
	defb	$1C,$1E,$1F,$21,$22,$23,$25,$26,$27,$29,$2A,$2B,$2C,$2D,$2E,$2F
	defb	$2F,$30,$31,$32,$32,$33,$33,$34,$34,$34,$35,$35,$35,$35,$35,$35
	defb	$35,$35,$35,$35,$35,$35,$35,$34,$34,$34,$33,$33,$32,$32,$31,$30
	defb	$2F,$2F,$2E,$2D,$2C,$2B,$2A,$29,$27,$26,$25,$23,$22,$21,$1F,$1E
	defb	$1C,$1A,$19,$17,$16,$15,$13,$12,$11,$0F,$0E,$0D,$0C,$0B,$0A,$09
	defb	$09,$08,$07,$06,$06,$05,$05,$04,$04,$04,$03,$03,$03,$03,$03,$03

score_font:
	defb	$2A,$A8,$A5,$5A,$96,$96,$96,$96,$96,$96,$96,$96,$A5,$5A,$2A,$A8
	defb	$0A,$A0,$29,$60,$25,$60,$29,$60,$09,$60,$A9,$6A,$95,$56,$AA,$AA
	defb	$2A,$A8,$A5,$5A,$96,$96,$AA,$96,$29,$5A,$A5,$AA,$95,$56,$AA,$AA
	defb	$2A,$A8,$A5,$5A,$9A,$96,$A9,$5A,$AA,$96,$96,$96,$A5,$5A,$2A,$A8
	defb	$AA,$AA,$96,$96,$96,$96,$96,$96,$A5,$56,$2A,$96,$00,$96,$00,$AA
	defb	$AA,$AA,$95,$56,$96,$AA,$95,$5A,$AA,$96,$96,$96,$A5,$5A,$2A,$A8
	defb	$2A,$A8,$A5,$58,$96,$A8,$95,$5A,$96,$96,$96,$96,$A5,$5A,$2A,$A8
	defb	$AA,$AA,$95,$56,$AA,$96,$0A,$5A,$09,$68,$09,$60,$09,$60,$0A,$A0
	defb	$2A,$A8,$A5,$5A,$96,$96,$A5,$5A,$96,$96,$96,$96,$A5,$5A,$2A,$A8
	defb	$2A,$A8,$A5,$5A,$96,$96,$96,$96,$A5,$56,$2A,$96,$25,$5A,$2A,$A8
fruits_gfx:
	defb	$00,$00,$00,$00,$00,$00,$00,$A0,$00,$00,$0A,$08,$00,$00,$A0,$08
	defb	$00,$02,$08,$A0,$02,$A8,$A8,$80,$0B,$F2,$A2,$00,$2F,$CF,$8A,$00
	defb	$2F,$FE,$CF,$80,$2D,$FB,$CF,$E0,$2F,$7B,$FF,$E0,$0B,$FB,$7F,$E0
	defb	$02,$AB,$DF,$E0,$00,$02,$FF,$80,$00,$00,$AA,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$00,$00,$00,$09,$80,$00
	defb	$00,$A9,$A8,$00,$02,$01,$02,$00,$0B,$C0,$0F,$80,$2F,$FC,$FD,$E0
	defb	$2F,$7F,$FF,$E0,$2F,$F7,$DF,$E0,$2F,$FF,$FF,$E0,$0B,$7D,$F7,$80
	defb	$0B,$FF,$FF,$80,$02,$DF,$7E,$00,$00,$BF,$F8,$00,$00,$2B,$A0,$00
	defb	$00,$02,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$20
	defb	$00,$02,$02,$88,$00,$0B,$88,$08,$00,$2B,$A8,$20,$00,$9F,$D5,$80
	defb	$02,$57,$55,$60,$09,$55,$55,$58,$09,$55,$55,$58,$09,$55,$55,$58
	defb	$09,$55,$55,$58,$02,$55,$55,$60,$02,$55,$55,$60,$00,$95,$56,$80
	defb	$00,$2A,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$80,$00,$02,$A2,$6A,$00,$0B,$F9,$BF,$80,$2F,$FD,$FF,$E0
	defb	$2F,$FF,$FF,$F8,$2F,$FF,$FF,$F8,$2F,$FF,$FF,$F8,$2F,$FF,$FD,$F8
	defb	$2F,$FF,$FD,$F8,$0B,$FF,$F7,$E0,$0B,$FF,$FF,$E0,$02,$FF,$FF,$80
	defb	$00,$BE,$FE,$00,$00,$28,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$0A,$A8,$00,$00,$2F,$FE,$00,$00,$BA,$E8,$00
	defb	$00,$28,$4A,$00,$00,$80,$80,$80,$02,$26,$02,$20,$02,$08,$18,$20
	defb	$08,$60,$22,$08,$08,$81,$81,$88,$08,$60,$20,$08,$02,$09,$98,$20
	defb	$02,$02,$02,$20,$00,$88,$08,$80,$00,$28,$2A,$00,$00,$02,$A0,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$80,$00,$00,$AF,$E8,$00
	defb	$02,$FA,$BE,$00,$02,$FF,$FE,$00,$02,$FF,$FE,$00,$02,$FF,$FE,$00
	defb	$00,$A6,$68,$00,$00,$26,$60,$00,$00,$26,$58,$00,$00,$26,$60,$00
	defb	$00,$26,$60,$00,$00,$26,$58,$00,$00,$26,$60,$00,$00,$09,$80,$00
	defb	$00,$02,$00,$00,$00,$00,$00,$00
game_over_gfx:
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$03,$FF,$03,$F0,$3C,$0F,$3F,$FC,$00,$00,$3F,$F0,$F0,$3C,$FF,$F3,$FF,$C0
	defb	$0F,$00,$0F,$3C,$3F,$3F,$3C,$00,$00,$00,$F0,$3C,$F0,$3C,$F0,$03,$C0,$F0
	defb	$3C,$00,$3C,$0F,$3F,$FF,$3C,$00,$00,$00,$F0,$3C,$F0,$3C,$F0,$03,$C0,$F0
	defb	$3C,$3F,$3C,$0F,$3F,$FF,$3F,$F0,$00,$00,$F0,$3C,$FC,$FC,$FF,$C3,$C3,$F0
	defb	$3C,$0F,$3F,$FF,$3C,$CF,$3C,$00,$00,$00,$F0,$3C,$3F,$F0,$F0,$03,$FF,$00
	defb	$0F,$0F,$3C,$0F,$3C,$0F,$3C,$00,$00,$00,$F0,$3C,$0F,$C0,$F0,$03,$CF,$C0
	defb	$03,$FF,$3C,$0F,$3C,$0F,$3F,$FC,$00,$00,$3F,$F0,$03,$00,$FF,$F3,$C3,$F0
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
ready_gfx:
	defb	$3F,$FC,$3F,$FC,$0F,$C0,$FF,$C0,$F0,$F0,$3F,$00
	defb	$3C,$0F,$3C,$00,$3C,$F0,$F0,$F0,$F0,$F0,$3F,$00
	defb	$3C,$0F,$3C,$00,$F0,$3C,$F0,$3C,$F0,$F0,$FC,$00
	defb	$3C,$3F,$3F,$F0,$F0,$3C,$F0,$3C,$3F,$C0,$F0,$00
	defb	$3F,$F0,$3C,$00,$FF,$FC,$F0,$3C,$0F,$00,$C0,$00
	defb	$3C,$FC,$3C,$00,$F0,$3C,$F0,$F0,$0F,$00,$00,$00
	defb	$3C,$3F,$3F,$FC,$F0,$3C,$FF,$C0,$0F,$03,$00,$00
lbl_player:
	defb	$28,$00,$00,$00,$00,$00,$00,$0A,$00,$00
	defb	$22,$20,$2A,$22,$2A,$28,$00,$22,$0A,$2A
	defb	$28,$20,$22,$2A,$28,$22,$00,$22,$22,$28
	defb	$20,$20,$2A,$02,$20,$28,$00,$22,$22,$20
	defb	$20,$2A,$22,$2A,$2A,$22,$00,$28,$22,$2A
lbl_high:
	defb	$88,$00,$00,$00,$00,$28,$00,$00,$00,$00
	defb	$88,$A8,$A8,$88,$00,$80,$A8,$28,$A0,$A8
	defb	$A8,$20,$80,$88,$00,$A8,$80,$88,$88,$A0
	defb	$88,$20,$88,$A8,$00,$08,$80,$88,$A0,$80
	defb	$88,$A8,$A8,$88,$00,$A0,$A8,$A0,$88,$A8
note_table:
	defb	$00,$00,$4F,$00,$54,$00,$59,$00,$5E,$00,$64,$00,$69,$00,$70,$00
	defb	$76,$00,$7D,$00,$85,$00,$8D,$00,$95,$00,$9E,$00,$A8,$00,$B2,$00
	defb	$BC,$00,$C8,$00,$D3,$00,$E0,$00,$ED,$00,$FB,$00,$0A,$01,$1A,$01
	defb	$2B,$01,$3D,$01,$50,$01,$64,$01,$79,$01,$8F,$01,$A7,$01,$C0,$01
	defb	$DB,$01,$F7,$01,$15,$02,$34,$02,$56,$02,$7A,$02,$9F,$02,$C7,$02
	defb	$F1,$02,$1E,$03,$4E,$03,$80,$03,$B5,$03,$EE,$03,$2A,$04,$69,$04
	defb	$AC,$04,$F3,$04,$3E,$05,$8E,$05,$E3,$05,$3C,$06,$9B,$06,$00,$07
	defb	$6B,$07,$DB,$07,$53,$08,$D2,$08,$58,$09,$E6,$09,$7D,$0A,$1D,$0B
	defb	$C6,$0B,$79,$0C,$37,$0D,$00,$0E,$D5,$0E,$B7,$0F,$A6,$10,$A4,$11
	defb	$B0,$12,$CC,$13,$FA,$14,$39,$16,$8B,$17,$F2,$18,$6E,$1A,$00,$1C
	defb	$AA,$1D,$6E,$1F,$4C,$21,$47,$23,$60,$25,$99,$27,$F4,$29,$72,$2C
	defb	$17,$2F,$E4,$31,$DB,$34,$00,$38,$54,$3B,$DB,$3E,$98,$42,$8E,$46
	defb	$C0,$4A,$32,$4F,$E7,$53,$E5,$58,$2E,$5E,$C8,$63,$B6,$69,$00,$70
	defb	$A9,$76,$B7,$7D,$31,$85,$1C,$8D
song1:
	defb	$40,$00,$40,$00,$40,$00,$40,$00,$40,$00,$40,$00,$40,$00,$40,$00
	defb	$40,$00,$40,$00,$40,$00,$40,$00,$40,$00,$40,$00,$3E,$00,$3E,$00
	defb	$3E,$00,$3E,$00,$3E,$00,$3E,$00,$3E,$00,$3E,$00,$3E,$00,$3E,$00
	defb	$3E,$00,$3E,$00,$3E,$00,$00,$00,$3D,$2D,$3D,$2D,$3D,$2D,$3D,$2D
	defb	$40,$2D,$40,$00,$40,$00,$00,$00,$3E,$28,$3E,$28,$3E,$28,$3E,$28
	defb	$3D,$28,$3D,$00,$3B,$00,$00,$00,$39,$2D,$39,$2D,$39,$2D,$39,$2D
	defb	$39,$2D,$39,$00,$39,$00,$00,$00,$34,$2D,$34,$2D,$34,$2D,$34,$2D
	defb	$34,$2D,$34,$00,$34,$00,$00,$00
song1_end:
song2:
	defb	$36,$26,$36,$26,$36,$26,$36,$26,$36,$26,$36,$00,$36,$00,$00,$00
	defb	$36,$26,$36,$26,$36,$26,$00,$26,$38,$26,$38,$00,$38,$00,$00,$00
	defb	$3B,$23,$3B,$23,$3B,$23,$3B,$23,$39,$23,$39,$00,$39,$00,$00,$00
	defb	$38,$23,$38,$23,$38,$23,$38,$23,$36,$23,$36,$00,$36,$00,$00,$00
	defb	$34,$28,$34,$28,$34,$28,$34,$28,$34,$28,$34,$00,$34,$00,$00,$00
song2_end:
; ---- fruit wobble ----
display_cherry:
	ld	de, cherry
;	ld	hl, $7100+39*32+2
;	ld	hl, $7100+30*32+2
	call	display_spr_4x16
	ret

; --------------------------------------------------
; 4x16 pixels. Displays STRAWBERRY correctly.
; IN: HL=destination
; --------------------------------------------------
display_strawberry:
	ld	de, strawberry
;	ld	hl, $7100+39*32+2	; correct location
	call	display_spr_4x16
	ret

; --------------------------------------------------
; 4x16 pixels. Displays GHOST1 correctly.
; IN: HL=destination
; --------------------------------------------------

; ---- intro ghost eyes
display_intro_ghost_eyes:
	push	af
	ld	b, 3
ds163c:	ld	a, (de)
	ld	(hl), a
	inc	de
	inc	hl
	ld	a, (de)		; pixel lot 2
	ld	(hl), a
	inc	de
	inc	hl
	ld	a, (de)
	ld	(hl), a
	inc	de
	push	de		
	ld	de, 30		; djm
	add	hl, de
	pop	de
	djnz	ds163c
	pop	af
	ret



;--------------------------------------------------------------------------------------------------
; INTRO - Displays intro GHOST eyes sprite.  16x3 sprite.
; de = source
; hl = destination

; ---- 4x16 sprite copy 
display_spr_4x16:
	push	bc
	push	af
	ld	b, 17
ds416:	ld	a, (de)		; pixel lot 1
	ld	(hl), a
	inc	de
	inc	hl
	ld	a, (de)
	ld	(hl), a
	inc	de
	inc	hl
	ld	a, (de)		; pixel lot 2
	ld	(hl), a
	inc	de
	inc	hl
	ld	a, (de)
	ld	(hl), a
	inc	de
	push	de		; issue here.
	ld	de, 29
	add	hl, de
	pop	de
	djnz	ds416
	pop	af
	pop	bc
	ret





; ---- retrace wait 
sync1:
;--------------------------------------------------------------------------------------------------
	push	hl
	LD 	hl, 0x6800
sync1l1:BIT 	7, (hl)			; fancy wait retrace.
	jr	NZ, sync1l1
	pop	hl
	ret

;--------------------------------------------------------------------------------------------------

; ---- random routine
random3
; --------------------------------------------------------------------------------------------------
;out:	a = 8 bit random number
RandLFSR:
	push	hl
	push	de
	push	bc
        ld hl,LFSRSeed+4
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld a,(hl)
        ld b,a
        rl e 
	rl d
        rl c 
	rla
        rl e 
	rl d
        rl c
	rla
        rl e
	rl d
        rl c 
	rla
        ld h,a
        rl e 
	rl d
        rl c 
	rla
        xor b
        rl e 
	rl d
        xor h
        xor c
        xor d
        ld hl,LFSRSeed+6
        ld de,LFSRSeed+7
        ld bc,7
        lddr
        ld (de),a
	pop	bc
	pop	de
	pop	hl
        ret

LFSRSeed DB $11,$22,$33,$44,$55,$66,$77,$88,$99,$00

; ---- intro data 
ghost_intro_eyes2right   ;16x3			;Colour per pixel
left3	db %11010111, %11110101, %11100000 	;0233 3113 3311 3200
	db %01011010, %11010110, %10100000 	;0233 1122 3112 2200
	db %01011010, %11010110, %10100000 	;0233 1122 3112 2200

ghost_intro_eyes2front
 	db %11010111, %11110101, %11100000;	0233311333221200
 	db %01101001, %11011010, %01100000;	0233122131221200
 	db %01101001, %11011010, %01100000;	0233122131221200

ghost_intro_eyes2left  
	db  %11010111, %11110101, %11100000	;0233311333221200
	db  %10100101, %11101001, %01100000	;0233122131221200
	db  %10100101, %11101001, %01100000	;0233122131221200

ghost_intro_eyes2upright
	db %11011011, %11110110, %11100000	;0233312333123200
	db %01011010, %11010110, %10100000	;0233112231122200
	db %01010101, %11010101, %01100000	;0233111131111200

ghost_intro_eyes2upfront
	db %11101011, %11111010, %11100000	;0233322333223200
	db %01101001, %11011010, %01100000	;0233122131221200
	db %01010101, %11010101, %01100000	;0233111131111200

ghost_intro_eyes2upleft
	db %11100111, %11111001, %11100000	;0233321333213200
	db %10100101, %11101001, %01100000	;0233221132211200
	db %01010101, %11010101, %01100000	;0233111131111200






cherry          db      $00,$00,$00,$00
                db      $00,$00,$00,$A0
                db      $00,$00,$0A,$08
                db      $00,$00,$A0,$08
                db      $00,$02,$08,$A0
                db      $02,$A8,$A8,$80
                db      $0B,$F2,$A2,$00
                db      $2F,$CF,$8A,$00
                db      $2F,$FE,$CF,$80
                db      $2D,$FB,$CF,$E0
                db      $2F,$7B,$FF,$E0
                db      $0B,$FB,$7F,$E0
                db      $02,$AB,$DF,$E0
                db      $00,$02,$FF,$80
                db      $00,$00,$AA,$00
                db      $00,$00,$00,$00
                db      $00,$00,$00,$00


strawberry
		db      $00,$00,$00,$00
                db      $00,$02,$00,$00
                db      $00,$09,$80,$00
                db      $00,$A9,$A8,$00
                db      $02,$01,$02,$00
                db      $0B,$C0,$0F,$80
                db      $2F,$FC,$FD,$E0
                db      $2F,$7F,$FF,$E0
                db      $2F,$F7,$DF,$E0
                db      $2F,$FF,$FF,$E0
                db      $0B,$7D,$F7,$80
                db      $0B,$FF,$FF,$80
                db      $02,$DF,$7E,$00
                db      $00,$BF,$F8,$00
                db      $00,$2B,$A0,$00
                db      $00,$02,$00,$00
                db      $00,$00,$00,$00


;Beeper music engine  ---  LYNDON91 engine, by Lyndon Sharp.
;
;	
;Two channels of tone, no volume or timbre control, non-interrupting sampled drums
;Originally written by Lyndon Sharp circa 1991
;Reverse engineered from Bubble Dizzy game and modified by Shiru, 06'2017
; ===========================================

songmask	equ	8
; VZ200 internal speaker is driven differentially by latch bit 0 and bit 5, so a tone must
; swing the two bits in ANTIPHASE (bit0=1,bit5=0  <->  bit0=0,bit5=1).  
; The channel states now toggle $28 <-> $09 (the same xor $21, plus MODE(1) bit 3).
CH_LOW		equ	$28
CH_HIGH		equ	$09

playlyndon91:



play
	di
	ld 	c, (hl)			;read first channel pointer
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	(ch1_ptr), bc
	ld 	c, (hl)			;read first channel loop pointer
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	(ch1_loop), bc
	ld 	c, (hl)			;read second channel pointer
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	(ch2_ptr), bc
	ld 	c, (hl)			;read second channel loop pointer
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	(ch2_loop), bc
	ld 	c, (hl)			;read loop portion length
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	(loop_len), bc
	ld 	c, (hl)			;read song length
	inc 	hl
	ld 	b, (hl)
	inc 	hl
	ld 	a, (hl)			;read song speed
	inc 	hl
	ld 	(song_speed), a

play_loop

	call play_row

; $$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$



	push	af
	push	bc
	push	de
	push	hl
	call	random3			


herea:	

	cp	30
	jp	pe, display_introghosteyesleft
	cp	40
	jp	pe, display_introghosteyesfront
	cp	50
	jp	pe, display_introghosteyesright
	cp	60
	jp	pe, display_introghosteyesupleft
	cp	70
	jp	pe, display_introghosteyesupfront
	cp	80
	jp	pe, display_introghosteyesupright

	cp	90
	jp	pe, toggle_display_introcherryup2
	cp	100
	jp	pe, toggle_display_introstrawberryup2

	jp	contlabel1


; ---------------------------------------------------------------------
; Wiggles intro cherry up and down. 
; called from inside Lyndon music player.
; Routine coz couldnt make it fit inside intro music player nicely.
; ---------------------------------------------------------------------
toggle_display_introcherryup2:
	ld	b, 1
icl1b:	push	bc
	ld	hl, $7000+46*32+4	; up one
	call	display_cherry			
	call	sync1
	ld	hl, $7000+49*32+4	; down two
	call	display_cherry			
	call	sync1
	ld	hl, $7000+47*32+4	; default
	call	display_cherry			
	pop	bc
	djnz	icl1b
	jr	contlabel1

; ---------------------------------------------------------------------
; Wiggles intro strawberry up and down. 
; called from inside Lyndon music player.
; Routine coz couldnt make it fit inside intro music player nicely.
; ---------------------------------------------------------------------
toggle_display_introstrawberryup2:
	ld	b,1
isl1c:	push	bc
	ld	hl, $7000+46*32+23
	call	display_strawberry		
	call	sync1
	ld	hl, $7000+49*32+23
	call	display_strawberry		
	call	sync1
	ld	hl, $7000+47*32+23
	call	display_strawberry		
	pop	bc
	djnz	isl1c
	jr	contlabel1

display_introghosteyesleft
	ld	hl, $7000+51*32+15		 
	ld	de, ghost_intro_eyes2left	 
	call	display_intro_ghost_eyes	 
	jr	contlabel1
display_introghosteyesfront
	ld	hl, $7000+51*32+15		 
	ld	de, ghost_intro_eyes2front	 
	call	display_intro_ghost_eyes	
	jr	contlabel1
display_introghosteyesright
	ld	hl, $7000+51*32+15
	ld	de, ghost_intro_eyes2right	
	call	display_intro_ghost_eyes
	jr	contlabel1
display_introghosteyesupleft
	ld	hl, $7000+51*32+15		 
	ld	de, ghost_intro_eyes2upleft	 
	call	display_intro_ghost_eyes	
	jr	contlabel1
display_introghosteyesupfront
	ld	hl, $7000+51*32+15		 
	ld	de, ghost_intro_eyes2upfront	
	call	display_intro_ghost_eyes	
	jr	contlabel1
display_introghosteyesupright
	ld	hl, $7000+51*32+15
	ld	de, ghost_intro_eyes2upright	
	call	display_intro_ghost_eyes
	
contlabel1:

; --------------------------------------------------------------------------------------------------
;   Press <S> to Start				
; --------------------------------------------------------------------------------------------------
;	ei

s_key3:	ld 	a, (0x68fd)	
	and	0x02
	jr	z, you_pressed_s3
	ld	a, (0x68ef)		; SPACE also starts the game
	and	$10
	jr	z, you_pressed_s3
	jr	you_didnt_press_S
you_pressed_s3:

	pop	hl
	pop	de
	pop	bc
	pop	af
	ret			; continue on with game!
	
you_didnt_press_S:		; Keep playing the tunes!
	pop	hl
	pop	de
	pop	bc
	pop	af

play_not_done
	dec  	bc
	ld   	a, b
	or   	c
	jp   	nz, play_loop
ch1_loop 	equ $+1
	ld   	hl, 0
	ld   	(ch1_ptr), hl
ch2_loop 	equ $+1
	ld   	hl, 0
	ld   	(ch2_ptr), hl
loop_len 	equ $+1
	ld   	bc,0
	jp   	play_loop
play_row
	push 	bc
	ld   	ix, $2121	;1010			;tone channels beeper port mask
	ld   	d, 0
ch1_ptr 	equ $+1
	ld   	hl, 0				;read first channel pointer
	ld   	c, (hl)				;read note byte
	ld   	a, c
	and  	$3F				;note is in 6 lower bits
	jr   	nz, $+5				;if it is non-zero, it is note number
	ld   	ixl, 0				;otherwise mute channel by clearing the mask
	inc  	hl					;advance channel pointer
	ld   	(ch1_ptr), hl		;store channel pointer
	ld   	e, a				;calculate offset in the note table
	ld   	hl, ly_notes
	add  	hl, de
	ld   	a, (hl)				;load divider
	ld   	(ch1_div), a		;store it to the sound loop code
ch2_ptr 	equ $+1
	ld   	hl, 0				;the same for second channel
	ld   	b, (hl)
	ld   	a, b
	and  	$3F
	jr   	nz, $+5
	ld   	ixh, 0
	inc  	hl
	ld   	(ch2_ptr), hl
	ld   	e, a
	ld   	hl, ly_notes
	add  	hl, de
	ld   	a, (hl)
	ld   	(ch2_div), a
	
	ld   	a, b				;get drum number from the top 2 bits of both channels
	rlca					;channel 2 has bits 3 and 2, channel 2 has bits 1 and 0
	rlca
	rl   	c
	rla
	rl   	c
	rla
	and  	$0F				;drum numbers pre-shifted by 1, so there is just 8 drums possible
	ld   	c, a				;calculate offset in the sample list
	ld   	b, 0
	jr 	z, empty_sample		;new code to cut samples once they done playing, 6*32*8 equ 1536 bits per sample
	ld 	a, 5
	ld 	(sample_len), a
empty_sample
	ld   	hl, sample_pointers
	add  	hl, bc
	ld   	a, (hl)				;load pointer from the sample list
	inc  	hl
	ld   	h, (hl)
	ld   	l, a
	ld   	(sample_ptr), hl	;store it to the sound loop code
;	ld   	a, $12				;setup channels state
	ld   	a, $21				;setup channels state
	ld   	(ch1_decay), a
	ld   	a,$1A
	ld   	(ch2_decay), a
	ld   	l, a
	ld   	a, CH_LOW		;channel 1 state : speaker 'low' (bit5)
	ex	af, af'
	ld   	a, CH_LOW		;channel 2 state
	ld   	h, $21
	ld   	de, $0101
	exx
	ld  	bc, $0808
sample_ptr 	equ $+1
	ld   	hl, sample_0
		
;	ld   	d, $21					;sample output bit mask
	ld   	d, $29	; music mask with mode(1)	;sample output bit mask
	exx
	
song_speed 	equ $+1
	ld   	c, 0				;duration of the outer loop
	
sound_loop_1
	ld   	b, 0				;duration of the inner loop

sound_loop_2
	ex	af, af'
	dec  	l
	jr   	nz, $+4
	ld   	a, CH_LOW		;decay : back to the low level

	or	songmask			; keep mode(1)

	ld	(LATCH), a			;channel 1
	dec  	d
	jr   	nz, delay_3
	
ch1_div 	equ $+1
	ld   	d, 0
	xor  	ixl
ch1_decay equ $+1
	ld   	l, 0
delay_3_ret
	exx
	ld   	e, a
	ld   	a, (hl)
	and  	d


	or	songmask			; keep mode(1)


	ld	(LATCH), a		
	add  	iy, iy			;timing, IY does not do anything
	add  	iy, iy
	rlc  	(hl)			;shift sample bits in place
	dec  	b
	jp   	nz, delay_1
	inc  	hl
	ld   	b, c
delay_1_ret
	ld  	a, e
	exx
	ex	af, af'
	dec  	h
	jr   	nz, $+4
	ld   	a, CH_LOW		;decay : back to the low level

	or	songmask			; keep mode(1)

	ld	(LATCH), a		;channel 2
	add  	iy,iy
	dec  	e
	jr   	nz,delay_2
ch2_div 	equ $+1
	ld   	e,0
	xor  	ixh
ch2_decay 	equ $+1
	ld   	h,0
delay_2_ret
	djnz 	sound_loop_2
	push 	af					;old part of this code has been optimized a bit, sample cutting is added
	push 	hl
sample_len 	equ $+1
	ld 	a,0
	or 	a
	jr 	nz,sample_count
	exx
	ld 	d,a
	exx
	jr 	no_sample_cut
sample_count
	dec 	a
	ld 	(sample_len),a
no_sample_cut
	ld 	hl,	ch1_decay
	inc 	(hl)
	ld 	hl,ch2_decay
	ld 	a,(hl)
	sub 	4
	ld 	(hl),a
	pop 	hl
	pop 	af
	dec  	c
	jp   	nz,sound_loop_1
	pop  	bc
	ret
	
delay_1	jp   	delay_1_ret
delay_2	xor  	$00
	jp   	delay_2_ret
delay_3	xor  	$00
	jp   	delay_3_ret
ly_notes
	db $00,$FA,$EB,$DE,$D2,$C6,$BB,$B0,$A6,$9D,$94,$8C,$84,$7C,$75,$6F
	db $69,$63,$5D,$58,$53,$4E,$4A,$46,$42,$3E,$3B,$37,$34,$31,$2E,$2C
	db $29,$27,$25,$23,$21,$1F,$1D,$1C,$1A,$19,$17,$16,$15,$14,$12,$00

	
sample_pointers
	dw sample_0
	dw sample_4
	dw sample_3
	dw sample_2
	dw sample_1
	dw sample_0
	dw sample_0
	dw sample_0
	
	;original samples, each is $c0 long, padded with zeroes, one sample is empty
	
sample_0
	ds $c0,0
	
sample_1
	db $8F,$02,$07,$E7,$DF,$10,$00,$FF,$FF,$0C,$00,$E7,$FF,$9F,$00,$00
	db $FF,$FF,$10,$00,$FF,$FF,$1F,$00,$20,$FF,$DF,$10,$60,$FF,$FF,$5F
	db $00,$41,$FF,$FF,$18,$00,$EF,$FF,$97,$00,$00,$FB,$FF,$1E,$00,$E3
	db $FF,$5D,$00,$00,$FF,$FF,$9F,$00,$60,$FF,$9F,$00,$00,$E7,$36,$B7
	db $00,$00,$6B,$AF     
	ds $c0-$44,0

sample_2
	db $DD,$04,$E0,$FF,$FF,$12,$00,$00,$00,$A0,$F7,$FF,$FF,$FF,$FF,$9E
	db $00,$00,$00,$00,$00,$03,$FF,$FF,$FF,$FF,$DF,$00,$00,$00,$00,$E0
	db $DF,$7F,$04,$00,$40,$80,$E2,$EF,$FF,$FF,$FB,$FE,$10,$06,$10,$38
	db $01,$84,$83,$0E,$52,$69,$29,$85,$83,$3E,$6C,$FC,$24,$D2,$03,$1C
	db $2E,$F4,$F0,$51,$A9,$84,$52,$1C,$D0,$73,$A9,$07,$5A,$59,$E8,$03
	db $E0,$87,$38,$3D,$F0,$04,$D6,$83,$2D,$AE,$D4,$F9,$90,$03,$89,$24
	db $78,$F8,$50,$E0,$9F,$76,$51,$8D,$D2,$73,$1E,$10,$07,$E1,$E7,$60
	db $61,$91,$2F,$98,$0D,$48,$06,$04,$24,$D2,$53,$89
	ds $c0-$7c,0
	
sample_3
	db $88,$0B,$A3,$21,$F2,$E0,$38,$7E,$19,$04,$F9,$8F,$76,$A3,$EC,$90
	db $44,$D2,$6F,$D1,$27,$5D,$00,$36,$52,$4A,$21,$84
	ds $c0-$1c,0
	
sample_4
	db $FD,$02,$62,$FF,$FF,$DF,$00,$00,$00,$00,$E1,$FF,$FF,$FF,$FF,$FF
	db $18,$00,$00,$00,$00,$00,$E6,$FF,$FF,$FF,$FF,$1C,$00,$00,$00,$00
	db $E3,$FF,$1E,$00,$00,$00,$00,$E7,$FF,$FF,$FF,$FF
	ds $c0-$2c,0




;-------------------------------------------------------------------------
intro_music_data:
;-------------------------------------------------------------------------
	dw songptr1, songloop1
	dw songptr2, songloop2
	dw $0040
	dw $0040
	db $05
;	db song_speed

songptr1
songloop1
	db $8d,$0d,$19,$19,$8d,$0d,$19,$19,$0d,$0d,$99,$19,$8d,$0d,$19
	db $19,$89,$09,$95,$15,$89,$09,$15,$15,$09,$09,$95,$15,$89,$09
	db $15,$15,$86,$06,$12,$12,$86,$06,$12,$12,$06,$06,$92,$12,$86
	db $06,$92,$12,$88,$08,$14,$14,$88,$08,$14,$14,$88,$88,$94,$14
	db $88,$88,$14,$14

songptr2
songloop2
	db $1c,$1c,$5c,$1c,$5b,$1b,$5c,$1c,$5c,$1c,$00,$00,$40,$00,$40
	db $00,$1c,$1c,$1c,$1c,$5b,$1b,$5c,$1c,$5c,$1c,$00,$00,$40,$00
	db $80,$80,$17,$17,$57,$17,$55,$15,$57,$17,$57,$17,$00,$00,$40
	db $00,$00,$00,$19,$19,$59,$19,$59,$19,$59,$19,$1b,$5b,$1b,$1b
	db $5b,$5b,$9b,$9b




game_bg:
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$02,$AA,$AA,$AA,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$0A,$A9,$55,$55,$55,$56,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$0A,$A5,$55,$55,$55,$55,$55,$55,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$02,$A5,$55,$55,$55,$55,$55,$55,$55,$55,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$02,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$02,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$02,$55,$55,$55,$55,$55,$55,$6A,$AA,$AA,$95,$55,$55,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$09,$55,$55,$55,$55,$55,$AA,$80,$00,$00,$2A,$A5,$55,$55,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$A5,$55,$55,$55,$55,$6A,$00,$00,$00,$00,$00,$0A,$95,$55,$55,$55,$55,$A0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$95,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$29,$55,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$02,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$02,$95,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$09,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$29,$55,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$25,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$95,$55,$55,$55,$A0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$A5,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$95,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$02,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$02,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$95,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$09,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$25,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$02,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$95,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$02,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$95,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$09,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$95,$55,$55,$55,$A0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$A5,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$25,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$55,$55,$55,$55,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$09,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$29,$55,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$02,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$02,$95,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$95,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$29,$55,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$A5,$55,$55,$55,$55,$6A,$00,$00,$00,$00,$00,$0A,$95,$55,$55,$55,$55,$A0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$09,$55,$55,$55,$55,$55,$AA,$80,$00,$00,$2A,$A5,$55,$55,$55,$55,$56,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$02,$55,$55,$55,$55,$55,$55,$6A,$AA,$AA,$95,$55,$55,$55,$55,$55,$58,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$02,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$02,$95,$55,$55,$55,$55,$55,$55,$55,$55,$55,$55,$68,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$29,$55,$55,$55,$55,$55,$55,$55,$55,$55,$56,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$02,$A5,$55,$55,$55,$55,$55,$55,$55,$55,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$0A,$A5,$55,$55,$55,$55,$55,$55,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$0A,$A9,$55,$55,$55,$56,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$02,$AA,$AA,$AA,$A8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
intro_gfx:
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$0A,$AA,$AA,$02,$A8,$0A,$A0,$0A,$AA,$A8,$00,$AA,$AA,$A0,$2A,$AA,$A8,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$2F,$FF,$FD,$8B,$F6,$2F,$D8,$2F,$FF,$F6,$02,$FF,$FF,$D8,$BF,$FF,$F6,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$FF,$FD,$8B,$F6,$2F,$D8,$BF,$FF,$FD,$8B,$FF,$FF,$D8,$BF,$FF,$F6,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6A,$AA,$0B,$F6,$2F,$D8,$BF,$6A,$FD,$8B,$F6,$AA,$A8,$AA,$FD,$AA,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6A,$A8,$0B,$F6,$AF,$D8,$BF,$6A,$FD,$8B,$F6,$AA,$A8,$2A,$FD,$A8,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6F,$F6,$0B,$FF,$FF,$D8,$BF,$62,$FD,$8B,$FF,$FF,$60,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6F,$FD,$8B,$FF,$FF,$D8,$BF,$62,$FD,$8A,$FF,$FF,$D8,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6A,$FD,$8B,$F6,$AF,$D8,$BF,$62,$FD,$82,$AA,$AF,$D8,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$6A,$FD,$8B,$F6,$2F,$D8,$BF,$6A,$FD,$82,$AA,$AF,$D8,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$BF,$FF,$FD,$8B,$F6,$2F,$D8,$BF,$FF,$FD,$8B,$FF,$FF,$D8,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$AF,$FF,$F6,$8B,$F6,$2F,$D8,$AF,$FF,$F6,$0B,$FF,$FF,$68,$02,$FD,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$2A,$AA,$AA,$0A,$AA,$2A,$A8,$2A,$AA,$A8,$0A,$AA,$AA,$A0,$02,$AA,$80,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$0A,$AA,$A8,$02,$A8,$0A,$A0,$0A,$AA,$A0,$02,$AA,$AA,$80,$00,$AA,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$AA,$AA,$80,$2A,$80,$AA,$00,$AA,$AA,$A0,$2A,$80,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$FF,$FF,$60,$BF,$62,$FD,$82,$FF,$FF,$D8,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$FF,$FF,$D8,$BF,$62,$FD,$8B,$FF,$FF,$D8,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$AF,$D8,$BF,$62,$FD,$8B,$F6,$AA,$A8,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$AF,$D8,$BF,$62,$FD,$8B,$F6,$AA,$A8,$BF,$6A,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$FF,$FF,$68,$BF,$62,$FD,$8B,$FF,$FF,$60,$BF,$FF,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$FF,$FF,$60,$BF,$62,$FD,$8A,$FF,$FF,$D8,$BF,$FF,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$AF,$D8,$BF,$62,$FD,$82,$AA,$AF,$D8,$BF,$6A,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$AF,$D8,$BF,$6A,$FD,$82,$AA,$AF,$D8,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$2F,$D8,$BF,$FF,$FD,$8B,$FF,$FF,$D8,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0B,$F6,$2F,$D8,$AF,$FF,$F6,$8B,$FF,$FF,$68,$BF,$62,$FD,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$AA,$2A,$A8,$2A,$AA,$AA,$0A,$AA,$AA,$A0,$AA,$A2,$AA,$80,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$A8,$0A,$A0,$0A,$AA,$A8,$02,$AA,$AA,$80,$2A,$80,$AA,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$88,$00,$00,$00,$00,$00,$00,$00,$00,$00,$08,$80,$00,$00,$00,$0A,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$88,$A0,$A8,$A8,$A8,$A8,$A0,$02,$82,$20,$0A,$0A,$88,$88,$00,$20,$22,$0A,$2A,$2A,$2A,$22,$2A,$28,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$A8,$88,$20,$20,$20,$A0,$88,$02,$A2,$A0,$08,$08,$88,$88,$00,$2A,$2A,$22,$28,$2A,$22,$28,$28,$22,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$A8,$A0,$20,$20,$20,$80,$88,$02,$20,$20,$08,$0A,$88,$88,$00,$02,$22,$22,$20,$22,$2A,$22,$20,$28,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$88,$88,$A8,$20,$20,$A8,$88,$02,$A2,$A0,$08,$08,$8A,$8A,$80,$28,$22,$28,$2A,$22,$22,$22,$2A,$22,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$22,$2A,$2A,$2A,$2A,$00,$00,$00,$00,$00,$00,$00,$00,$0A,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$22,$02,$02,$22,$22,$00,$A0,$28,$A0,$A8,$02,$82,$20,$08,$88,$8A,$22,$22,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$22,$08,$28,$22,$22,$00,$88,$88,$88,$20,$02,$A2,$A0,$0A,$08,$88,$2A,$2A,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$22,$20,$20,$22,$22,$00,$A0,$88,$A0,$20,$02,$20,$20,$08,$88,$82,$22,$02,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$08,$2A,$2A,$2A,$2A,$00,$80,$A0,$88,$20,$02,$A2,$A0,$0A,$0A,$0A,$22,$28,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$28,$00,$00,$00,$00,$00,$00,$00,$0A,$80,$00,$00,$00,$00,$00,$00,$00,$00,$20,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$02,$82,$00,$00,$00,$00,$00,$00,$00,$AF,$E8,$00,$00,$00,$00,$00,$00,$00,$00,$98,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$28,$02,$00,$00,$00,$00,$00,$00,$02,$FF,$FE,$00,$00,$00,$00,$00,$00,$00,$0A,$9A,$80,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$82,$28,$00,$00,$00,$00,$00,$00,$0B,$FF,$FF,$80,$00,$00,$00,$00,$00,$00,$20,$10,$20,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$AA,$2A,$20,$00,$00,$00,$00,$00,$00,$2F,$D7,$F5,$E0,$00,$00,$00,$00,$00,$00,$BC,$00,$F8,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$02,$FC,$A8,$80,$00,$00,$00,$00,$00,$00,$2F,$5A,$D6,$A0,$00,$00,$00,$00,$00,$02,$FF,$CF,$DE,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$0B,$F3,$E2,$80,$00,$00,$00,$00,$00,$00,$2F,$5A,$D6,$A0,$00,$00,$00,$00,$00,$02,$F7,$FF,$FE,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$0B,$FF,$B3,$E0,$00,$00,$00,$00,$00,$00,$BF,$55,$D5,$78,$00,$00,$00,$00,$00,$02,$FF,$7D,$FE,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$0B,$7E,$F3,$F8,$00,$00,$00,$00,$00,$00,$BF,$D7,$F5,$F8,$00,$00,$00,$00,$00,$02,$FF,$FF,$FE,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$0B,$DE,$FF,$F8,$00,$00,$00,$00,$00,$00,$BF,$FF,$FF,$F8,$00,$00,$00,$00,$00,$00,$B7,$DF,$78,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$02,$FE,$DF,$F8,$00,$00,$00,$00,$00,$00,$BF,$FF,$FF,$F8,$00,$00,$00,$00,$00,$00,$BF,$FF,$E0,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$AA,$F7,$F8,$00,$00,$00,$00,$00,$00,$BF,$FF,$FF,$F8,$00,$00,$00,$00,$00,$00,$2D,$F7,$E0,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$BF,$E0,$00,$00,$00,$00,$00,$00,$BF,$FF,$FF,$F8,$00,$00,$00,$00,$00,$00,$0B,$FF,$80,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$2A,$80,$00,$00,$00,$00,$00,$00,$BE,$FA,$FE,$F8,$00,$00,$00,$00,$00,$00,$02,$BA,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$B8,$BA,$F8,$B8,$00,$00,$00,$00,$00,$00,$00,$20,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$20,$20,$A0,$20,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	defb	$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
code_end:
