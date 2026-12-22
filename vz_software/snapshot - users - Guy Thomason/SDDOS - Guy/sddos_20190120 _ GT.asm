;*****************************************************************************
;
;                                 SD DOS rom cartridge 
;
; Add additional commands to the VZ basic interpreter to load/save files to  
; an SD card connected to a microcontroller
;
; Compile using the TASM cross assembler: 
; tasm -80 -b sddos.asm
;
; that will create sddos.obj which can be loaded into VZEM as a rom cartridge
;
; File -> Load cartridge
;
; Then save the config or reset the VZ 
;
; Or use the appropriate PC software to burn to an eprom 
;
;*****************************************************************************
;
; for each command in the "new commands" list, scan the input buffer for that
; command and if found, replace the string with its defined token

basic:				.equ 1A19h 
display_string:		.equ 28A7h


	.org	4000h						; start of cartridge memory 
    .db		0AAh, 55h, 0E7h, 18h		; byte sequence to identify cartridge  

	;
	; 	modify the "direct-command" callback to jump to a routine to rescan
	;	the input buffer for extended commands 
	;
	
	LD		A, 0C3h 					; JP instruction 
	LD		HL, tokenise_extended_commands
	LD		(79B2h), A 
	LD		(79B3h), HL   

	;
	; 	modify the "list" callback to jump to a routine to rescan
	;	additional tokens and replace with text. Need this so programs
	;   can be listed 
	;
	
	LD		A, 0C3h 					 
	LD		HL, list_extended_commands
	LD		(79DFh), A 
	LD		(79E0h), HL   
	
	;
	;		modify the unused token callbacks to point to new routines 
	;
	
	LD		(31097),A			; address for token 162
	LD 		HL,BLOAD_entry
	LD		(31098), HL 
	;
	LD		(31100),A			; address for token 163
	LD 		HL,BRUN_entry
	LD		(31101), HL 
	;
	LD		(31103),A			; address for token 164
	LD 		HL,BSAVE_entry
	LD		(31104), HL 
	;
	LD		(31106),A			; address for token 165
	LD 		HL,CHDIR_entry
	LD		(31107), HL 
	;
	LD		(31109),A			; address for token 166
	LD 		HL,COPY_entry
	LD		(31110), HL 
	;
	LD		(31112),A			; address for token 167
	LD 		HL,DIR_entry
	LD		(31113), HL 
	;
	LD		(31115),A			; address for token 168
	LD 		HL,LOAD_entry
	LD		(31116), HL 
	;
	LD		(31118),A			; address for token 169
	LD 		HL,MKDIR_entry
	LD		(31119), HL 
	;
	LD		(31121),A			; address for token 170
	LD 		HL,RMDIR_entry
	LD		(31122), HL 
	;
	LD		(31127),A			; address for token 171
	LD 		HL,SAVE_entry
	LD		(31128), HL 
	;
	LD		(31130),A			; address for token 172
	LD 		HL,SNAPL_entry
	LD		(31131), HL 
	;
	LD		(31136),A			; address for token 173
	LD 		HL,SNAPR_entry
	LD		(31137), HL 
	;
	LD		(31058),A			; address for token 230
	LD 		HL,SNAPS_entry
	LD		(31059), HL 
	;
	LD		(31064),A			; address for token 231
	LD 		HL,STATUS_entry
	LD		(31065), HL 
	;
	LD		(31091),A			; address for token 133
	LD 		HL,BEEP_entry
	LD		(31092), HL 
	;	
	
	LD		A, 27				; cursor up
	CALL	033Ah	
	CALL	033Ah
	LD 		HL, sddos_msg
	CALL	28A7h 
	
	JP		basic 				; done - jump to basic 
	;
;=============================================================================	
tokenise_extended_commands: 
	;
	; start of routine to scan for additional commands 
	; save all registers on entry. On exit, the C register 
	; needs to contain the new line length 
	;
	PUSH	AF
	PUSH	BC
	PUSH	DE
	PUSH	HL
	PUSH	IX
	
	LD		A, C
	LD		(7200h), A			; TODO - allocate some memory for this. Save original line length  
	XOR		A 
	LD		(7201h), A 			; assume token will not be found, set command length to zero 
	
	LD 		IX, commands_list 	; start of new commands list 
	LD		C, 00				; each command has a token offset 
	INC		HL
check: 
	LD		A, (IX+00)			; does character in buffer match the  
	CP		(HL) 				; start of a command 
	JR		NZ, no_match		; no, search for next command in list 
	LD		B,00 				; otherwise check all characters match 
	PUSH 	IX 
	PUSH 	HL 
	CALL	keep_matching
	LD		A,(IX+00)			; @ character in IX means command matched 
	POP		HL 
	POP		IX 	
	CP		40h					; @ ?
	JR		NZ, no_match 		; no match, so look for next command 
	;
	; full command found, length of command in register B. Get token offset  
	; and replace in buffer 
	;
	CALL	tokenise 
no_match:
	CALL 	next_command		; locate end of current command, then 
	INC		IX					; position to start of next command 
	LD		A,(IX+00)
	CP		0FFh				; is it terminating character/no more commands?
	JR		NZ, check			; no - keep looking for commands  
	LD		C, 00 				; otherwise reset token offset   
	LD		IX,commands_list	; and check for all commands again 
	INC		HL 					; from the next character in the buffer 
	LD		A,(HL) 
	OR		A 					; input buffer terminates zero bytes  
	JR		NZ,check  			; so if not zero, keep checking buffer 
	POP		IX
	POP		HL 
	POP		DE 
	
	LD		A, (7201h)			; get found command length (or zero if not found) 
	LD		B, A 
	LD		A, (7200h)			; get original line length 
	SUB 	B 
	
	POP		BC 					; restore original value 
	LD		C, A 				; adjust for new line length
	INC		C 					; for 1 byte token 
	POP		AF 

	RET 

;=============================================================================	
keep_matching:
	;
	;	compare the byte pointed to IX with HL. Exit when they no longer match 
	;	IX references the command list, HL references the input buffer 
	;	On exit, Reg B contains command length 
	;
	INC		HL 
	INC		IX 
	INC  	B 
	LD		A, (IX+00) 
	CP		(HL) 
	JR		Z, keep_matching 
	RET 
;=============================================================================		
next_command:
	;
	;	adjust IX to the start of the next command string 
	; 	each command is terminated by 40h, ie "@"
	; 	On exit C register contains the token offset 
	;
	INC		IX 
	LD		A,(IX+00)
	CP		40h 
	JR		NZ, next_command 
	INC		C					; token offset 
	RET 
;=============================================================================	
tokenise:
	; 
	; convert the command string in the buffer to its token. 
	; eg "BLOAD" will become 162. 
	; On entry HL points to first character of command in buffer
	; 	B contains command length 
	; 	C contains token offset  
	;
	; Need to preserve HL so calling routine can maintain position in 
	; input buffer 
	; 
	PUSH	HL 
	
	LD 		A, B 
	LD		(7201h), A 				; save command length 
	
	LD		DE, token_list			; point to list of tokens  
	LD		A, C 					; get token offset  
	ADD		A, E 					; Adjust DE to point to 
	LD		E,A 					; right token 
	LD		A,(DE) 					; get the token 
	LD		(HL), A					; and replace first character of command 

	PUSH	HL 
	POP		DE 				 
	INC		DE 				; DE = next byte after token

	LD		C, B 			; get length in low byte 
	LD		B, 00 			; clear high byte 
	ADD		HL, BC 			; HL now points to first byte after command string
							
	; C register contains command length.
	
	LD 		A, (7200h)		; get original line length 
	SUB 	C 		
	LD		C, A 
	LD		B, 0 
	LDIR 
	
	POP		HL 
	RET 
	
;=============================================================================	
list_extended_commands:	
;
; this routine is called each time a program line is about to be listed to the screen. 
; Copy the program line pointed to by HL to an external buffer. Search this buffer 
; for new tokens and expand as required. Need to use a buffer to decode line  as can't  
; directly manipulate basic program memory  
;
	PUSH	DE 
	LD		DE, 7200h		; steal some screen memory 
	LD		A,(HL)			; copy program line - first 2 bytes  
	LD 		(DE), A 		; any zero bytes after this will 
	INC		HL 				; be the end of line 
	INC 	DE 
	LD 		A, (HL) 
	LD		(DE),A 
	INC 	HL 
	INC 	DE 
copytobuffer: 
	LD		A, (HL) 
	CP		128				; is this an extended command (162 or higher)
	JR		C, copy			; no, just copy byte 
	CALL 	expand 			; otherwise expand string in 
	JR 		next_byte 
copy:	
	LD		(DE), A 
	OR		A				; was it terminating byte?
	JR		Z, list_extended_exit
next_byte: 
	INC		HL 
	INC		DE 
	JR		copytobuffer
list_extended_exit:	
	LD		HL, 7200h		; make HL point to new buffer 
	POP		DE 
	RET 
;
;=============================================================================	
expand:
;
; scan extended token list for current token. If found, replace the token 
; with its command string. If not found, copy existing token. The LIST routine
; will decode existing tokens 

; on entry A reg contains token
;
	PUSH	BC 
	PUSH	IX 
	LD		B, A 			; save token 
	LD		C, 00h			; will contain offset if found 
	LD		IX, token_list
expand_next: 
	LD		A, (IX+00)		; compare to list 
	CP		0FFh			; if not found, copy token as-is and exit  
	JR		NZ, check_token
	LD		A, B 
	LD 		(DE), A   
	JR		expand_exit 
check_token:
	CP		B 				; do we have a token match?
	JR		Z, expand_match	; token found, replace with command string
	INC		IX 				; otherwise check next token 
	INC		C 				; and increment token offset 
	JR		expand_next
expand_match: 					
	LD		IX, commands_list 	; point to command strings 
expand_next_token: 
	LD		A, C 				; offset in Reg C 
	OR		A					
	JR		Z, expand_replace 	; IX now pointing to start of command 
expand_next_char:	
	LD		A, (IX+00)
	CP		40h					; look for @
	INC		IX 
	JR		NZ, expand_next_char 
	DEC 	C 
	JR		expand_next_token 
expand_replace: 
	LD		A, (IX+00)
	LD		(DE), A 
	INC		DE 
	INC 	IX 
	LD 		A, (IX+00) 
	CP		40h 
	JR 		NZ, expand_replace 
	DEC		DE 		; finished, point back to last character 
expand_exit: 
	POP		IX 
	POP		BC 
	RET 

;
; Below sections will contain the implementation of the extended commands
; Just "return" for now 
;
BLOAD_entry:
	RET
BRUN_entry:
	RET
BSAVE_entry:
	RET
CHDIR_entry:
	RET
COPY_entry:
	RET
DIR_entry:
	RET
LOAD_entry:
	RET
MKDIR_entry:
	RET
RMDIR_entry:
	RET
SAVE_entry:
	RET
SNAPL_entry:
	RET
;-----------------------------------------------------------------------------
SNAPR_entry:
	;
	; load and run a .VZ snapshot from the microcontroller SD card 
	; 
	; Sequence:
	; 
	;    1.   Output byte B0 to port 10h (index of SNAPR command)
	;         to the micrcontroller
	;		
	;    2.   Output the string pointed by register HL, terminating with 00h,
	;         to port 10h
	;
	;    3.   poll port 10h for a response. 00h = success, FFh = not found
	;
	;	 4.   if error, print FILE NOT FOUND error. Otherwise read next 5 bytes
	;         2 byte start address 
	;         2 byte file length  
	;         1 byte filetype (eg F0, F1). This info is from the snapshot
	;
	;	 5.   read port 10h in a loop, loading each byte into memory from 
	;         the start address 
	;
	;    6.   If the filetype is F1, jump to the start address. If the 
	;         filetype is F0, set the basic pointers and call a basic 
	;		  run command. If anything else, just return to basic 
	;	
	PUSH	AF 
	PUSH	BC
	PUSH 	DE 
	PUSH 	HL 
	DI 
	; tell microcontroller this is the SNAPR command
	LD		A, 0B0h
	CALL	WriteByteToMicrocontroller		
SNAPR_sendFileName: 
	LD		A,(HL) 
	INC		HL 
	CALL	WriteByteToMicrocontroller 
	OR 		A 							; is this the terminating zero byte?
	JR		NZ, SNAPR_sendFileName		; no, send next character
	;
	; filename has been sent. Microcontroller is searching for the file
	; and will send a response. 
	; Keep polling until 00 or FF received
	;
SNAPR_poll: 
	CALL 	ReadByteFromMicrocontroller
	OR		A					; file found?
	JR		Z, SNAPR_loadFile	; yes, load it 
	CP 		0FFh 				; file not found 
	JR		NZ, SNAPR_poll		; loop until expected byte received
								; TODO - check keyboard for ctrl-break
	;
	; file not found - display error message and return to BASIC 
	;
	LD		HL, file_not_found_msg
	CALL	display_string 
	JR 		SNAPR_exit 
	;
SNAPR_loadFile: 
	;
	; The microcontroller has loaded the file and is sending bytes back 
	; to the VZ 
	;
	CALL 	ReadByteFromMicrocontroller		; get start address low byte
	LD		(7000h), A 
	LD 		L, A 
	CALL 	ReadByteFromMicrocontroller		; get start address high byte
	LD		(7001h), A 
	LD		H, A 							; HL = start address 
	PUSH	HL 								; save for JP later 
	CALL 	ReadByteFromMicrocontroller		; get file length low byte 
	LD 		(7002h), A 
	LD		C, A 
	CALL 	ReadByteFromMicrocontroller
	LD		(7003h), A 
	LD 		B, A 							; BC = file length 
	CALL	ReadByteFromMicrocontroller 
	LD		(7004h), A 
	LD		E, A 							; E = filetype 						
	;
SNAPR_loadByte:
	CALL ReadByteFromMicrocontroller
	LD 		(7010h), A 
	LD		(HL), A
	INC 	HL 
	DEC		BC
	LD		A, B 
	OR 		C 
	JR		NZ, SNAPR_loadByte
;
	LD		A, E 							; A = filetype 
	CP		0F1h							; is it a M/C program?
	JR		NZ, SNAPR_checkBASIC			; no, check for basic 
	POP		HL 								; restore start address 
	JP		(HL) 							; jump to address
SNAPR_checkBASIC:
	CP		0F0h							; is it a BASIC program?
	JR		NZ, SNAPR_exit 					; no, just exit routine 
	;
	; BASIC program - adjust system pointers and return 
	; 
	PUSH	HL 								; set DE to end address 	
	POP		DE 
	POP		HL 								; restore start address 
	LD		(78A4h), HL 					; start address 
	LD		(78F9h), DE 					; end address 
	; TODO - call BASIC run command 
;
SNAPR_exit: 
	POP		HL 
	POP		DE 
	POP		BC 
	POP		AF
	RET
SNAPS_entry:
	RET
STATUS_entry:
	RET
BEEP_entry:
	CALL 2B02h			; evaluate integer expression 
	PUSH DE				; save in DE 
	RST 08h				; get next argument 
	INC L				; evaluate 8 bit expression 
	CALL 2B1Ch			; result in A 
	POP DE				
	PUSH	BC 			; save basic pointers destroyed by sound driver 
	PUSH	DE 
	PUSH	HL 
	PUSH	DE 
	POP		HL 			; put the 16 bit integer into HL 
	LD		B, 0		; put the 8 bit expression into BC 
	LD		C, A 
	DI 
	CALL	345Ch		; call the sound driver 
	EI 
	POP		HL 			; restore registers and exit 
	POP		DE 
	POP		BC 
	RET
	
ReadByteFromMicrocontroller:
;
; The microcontroller has 4 I/O pins wired to the the Z80's 4 most significant
; data pins D7-D4. The microcontroller will send a byte using two 4 bit outs. 
; This method will reconstruct the two nibbles into register A
; Uses register C as temporary storage, so save prior to call if needed 
;
	PUSH	BC
	IN		A, (10h)	; get 4 low bits in D7-D4
	AND		11110000b	; mask unwanted bits 
	RRCA				; convert to low nibble 
	RRCA
	RRCA
	RRCA 
	LD		C, A 		; save in Reg C 
	IN 		A, (10h)	; get 4 high bits in D7-D4 
	AND 	11110000b	; mask unwanted bits 
	OR 		C 			; reconstruct byte 
	POP		BC 
	RET					; Reg A contains byte 

WriteByteToMicrocontroller:
;
; Write the contents of Register A to the microcontroller in two passes
; using D7-D4
;
	PUSH	BC 
	LD		C, A 		; save contents of Reg A 
	AND 	00001111b	; get low 4 bits 
	RLCA				; move to D7-D4 
	RLCA 
	RLCA 
	RLCA 
	OUT 	(10h), A 	; send low 4 bits to controller  
	LD		A, C 		; restore original contents 
	OUT 	(10h), A 	; send high 4 bits to controller 
	POP		BC 
	RET 


	.org 4400h			; needs to be on boundary 
commands_list:	
	.text "BLOAD@BRUN@BSAVE@CHDIR@COPY@DIR@LOAD@MKDIR@RMDIR@SAVE@SNAPL@SNAPR@"
	.text "SNAPS@STATUS@BEEP@"
	; existing disabled commands 
	.text "AU"
	.db 189		; token for "TO" to complete "AUTO" 
	.text "@" 
	.text "R"
	.db 210		; token for "AND" to continue "RANDOM"
	.text "OM@"
	.text "DE"
	.db 140		; token for "LET" to continue "DELETE"
	.text "E@"
	.text "VARPTR@MEM@DEF"
	.db 216		; token for "INT" to complete "DEFINT" 
	.text "@DEFSNG@DEFDBL@ON@RESUME@SYSTEM@"
	.text "ERL@ERR@STRING$@INSTR@MKI$@MKS$@MKD$@CINT@CSNG@CDBL@FIX@"
	.db 0FFh	; terminating character 
token_list:
	; new sd disk commands 

	.db 162		; BLOAD 
	.db 163		; BRUN 
	.db 164		; BSAVE 
	.db 165		; CHDIR
	.db 166		; COPY
	.db 167		; DIR
	.db 168		; LOAD 
	.db 169		; MKDIR	
	.db 170		; RMDIR
	.db 171		; SAVE
	.db 172		; SNAPL
	.db 173		; SNAPR
	.db 230		; SNAPS	
	.db 231		; STATUS 
	
	.db 133 	; BEEP

	; existing disabled commands 
	
	.db 183		; AUTO
	.db 134		; RANDOM
	.db 182		; DELETE 
	.db 192		; VARPTR 
	.db 200		; MEM
	.db 153		; DEFINT 
	.db 154		; DEFSNG 
	.db 155		; DEFDBL
	.db 161		; ON 
	.db 159		; RESUME
	.db 174		; SYSTEM
	.db 194		; ERL 
	.db 195		; ERR
	.db 196		; STRING$
	.db 197		; INSTR
	.db 236		; MKI$
	.db 237		; MKS$
	.db 238		; MKD$
	.db 239		; CINT
	.db 240		; CSNG
	.db 241		; CDBL
	.db 242		; FIX

	.db 0FFh	; terminating character 
file_not_found_msg:
	.text "?FILE NOT FOUND ERROR"
	.db 00 
sddos_msg:
	.text "EXTENDED BASIC V2.1" 
	.db 0Dh
	.db 0Dh 
	.db 00 
	
	
	.end 
