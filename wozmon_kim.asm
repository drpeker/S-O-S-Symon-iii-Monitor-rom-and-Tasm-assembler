;		  
; EWoz Monitor KIM monitor version
; Hans Otten, 2024
;
; Modified to work on the KIM-1
;
; Idea and this version by Ronny Ribeiro, placed in the unused space in KIM tape ROM at $1AA0
; X command returns to KIM monitor
;
; Based upon a version by Jim McClanahan, W4JBM, April 2021
;
; Based on EWoz 1.0 by fsafstrom, March 2007. Relevant notes from original:
;
; The EWoz 1.0 is just the good old Woz mon with a few improvements and extensions so to say.
;
; It prints a small welcome message when started.
; All key strokes are converted to uppercase.
; The backspace works so the _ is no longer needed.
; When you run a program, it's called with an JSR so if the program ends
;   with an RTS, you will be taken back to the monitor.
;
; Also incorporated some changes from the Glitch Works and TangentDelta
; version created for the R65x1Q SBC.
;
; Notes for this version (1.0P as in 'PAL-1'):
;
; Currently designed to load into RAM.
; Makes use of I/O routines in the KIM-1's ROM.
; May clobber Page Zero locations used by other applications, so you should
;   probably cold start anything else like the original monitor.
; By default, the original KIM-1 echoes all input. This uses a hardware 'trick'
;   to add some flexibility, but it is still limited to 'blocking' input. In
;   other words, there is no way to check if a key has been pressed--instead you
;   go to read a key and wait until one is pressed before returning.
;		  
; KIM-1 monitor
;		  
KIMMON	= 	$1C4F  				; KIM ROM monitor start
OUTCH	=	$1EA0				; KIM output character 		  
GETCH	=	$1E5A				; KIM get character		
;
; KIM Hardware addresses used
;
SBD   	= 	$1742     			; KIM-1 RIOT B Data Register
; 
; Keys and Characters
;
BS		= 	$08					; Backspace
LF		= 	$0A					; Line Feed
CR		=	$0D					; Carriage Return
ESC		= 	$1B					; Escape
FF		= 	$0C					; Form feed 
SPC		= 	' '					; Space
DOT		= 	'.'					; Period
COLON	= 	':'					; Colon  
BACKSL	= 	$5C					; back slash 
 
; eWoz Page Zero Usage
; 
XAML	= 	$30				; start at free space in upper zero page
XAMH	= 	XAML + 1
STL		= 	XAMH + 1
STH		= 	STL + 1
L		= 	STH + 1
H		= 	L + 1
YSAV	= 	H + 1
MODE	= 	YSAV + 1
COUNTR	= 	MODE + 1
SADDR   = 	COUNTR+1  					  

;
; input buffer
;
IN		= 	$0300

		.ORG $1AA0

START 		CLD					; Clear decimal			
     		LDX 	#$FF		; Clear stack
     		TXS
SFTRST		LDA 	#ESC		; Load Escape key
NOTCR		CMP 	#BS			; was it backspace?
     		BEQ 	BCKSPC
     		CMP 	#ESC		; escape?
     		BEQ 	ESCAPE
     		INY					; increment buffer index
     		BPL 	NXTCHR		; buffer > 127?
ESCAPE		LDA 	#FF			; clear screen
     		JSR 	ECHO		
     		LDA 	#BACKSL		; show \
     		JSR 	ECHO
GETLIN		JSR 	OUTCRLF		; print CRLF
     		LDY 	#$01		; initialize buffer index
BCKSPC		DEY					; backspacing
     		BMI 	GETLIN		; too far start again
     		LDA 	#SPC		; overwrite 
     		JSR 	ECHO
     		LDA 	#BS			; and BS again
     		JSR 	ECHO
NXTCHR		JSR 	GETKEY		; get next char
     		CMP 	#$60
     		BMI 	CNVRT
     		AND 	#$5F		; convert to uppercase
CNVRT		STA 	IN,Y		; add to buffer
     		JSR 	ECHO		; and show on screen
     		CMP 	#CR			; CR?
     		BNE 	NOTCR
     		LDY 	#$FF		; reset text index
     		LDA 	#$00
     		TAX
SETSTR		ASL 	A
SETMOD		STA 	MODE
BLSKIP		INY
NXTITM		LDA 	IN,Y
     		CMP 	#CR			; CR?
     		BEQ GETLIN
     		CMP 	#DOT		; . ?
     		BCC 	BLSKIP
     		BEQ 	SETMOD
     		CMP 	#COLON		; : ?
     		BEQ 	SETSTR		; store mode
     		CMP 	#'R'		; R?
     		BEQ 	RUN			; run user program
     		CMP 	#'X'		; X? 
     		BEQ 	XKIM		; back to KIM monitor
     		STX 	L			; clear L H
     		STX 	H
     		STY 	YSAV
NXTHEX		LDA 	IN,Y
     		EOR 	#$30		; map digits 0-9
     		CMP 	#$0A		; digit?
     		BCC 	DIG
     		ADC 	#$88		; map letter A_F to FA - FF
     		CMP 	#$FA		; hex character?
     		BCC 	NOTHEX		; not hex
DIG			ASL 	A
     		ASL 	A			; hex digit to MSD of A
     		ASL 	A
     		ASL 	A
     		LDX 	#$04		; shift count
HEXSFT		ASL 	A			; hex digit left MSB to carry
     		ROL 	L
     		ROL 	H			; rotate in LSD MSD
     		DEX
     		BNE 	HEXSFT
     		INY
     		BNE 	NXTHEX		; loop 4
NOTHEX		CPY 	YSAV
     		BNE 	NOESC
     		JMP 	SFTRST		; reset EWOZ
XKIM		JMP 	KIMMON		; Start KIM monitor
RUN			JSR 	RUNU	
     		JMP 	SFTRST
RUNU		JMP 	(XAML)
;
NOESC		BIT 	MODE		; test MODE
     		BVC 	NOTSTR		; bit 6 = 0 for stoe, 1 for XAM and block XAM
     		LDA 	L
     		STA 	(STL,X)		; current store address
     		INC 	STL	
     		BNE 	NXTITM		; next item
     		INC 	STH
TONXIT		JMP 	NXTITM
;
NOTSTR		LDA 	MODE
     		CMP 	#DOT
     		BEQ 	XAMNXT
     		LDX 	#$02
SETADR		LDA 	L-1,X		; copy hex data store index
     		STA 	STL-1,X
     		STA 	XAML-1,X
     		DEX					; next 2 bytes
     		BNE 	SETADR
NXTPRN		BNE 	PRDATA
     		JSR 	OUTCRLF
     		LDA 	XAMH		; output in hex data
     		JSR 	PRBYTE
     		LDA 	XAML
     		JSR 	PRBYTE
     		LDA 	#COLON
     		JSR 	ECHO
PRDATA		LDA 	#SPC
     		JSR 	ECHO
     		LDA 	(XAML,X)	; output hex
     		JSR 	PRBYTE
XAMNXT		STX 	MODE
     		LDA 	XAML		; compare index
     		CMP L
     		LDA XAMH
     		SBC H
     		BCS TONXIT
     		INC XAML
     		BNE MD8CHK			; increment examine index
     		INC $31
MD8CHK		LDA $30
     		AND #$0F
     		BPL NXTPRN
PRBYTE		PHA					; save A for LSD
     		LSR A
     		LSR A
     		LSR A
     		LSR A
     		JSR PRHEX			; ouput hex digit			
     		PLA
PRHEX		AND #$0F
     		ORA #'0'
     		CMP #$3A			; digit?
     		BCC ECHO
     		ADC #$06			; offset for hex char
ECHO		STA SADDR
     		TYA
     		STA SADDR+1
     		LDA SADDR
     		AND #$7F
     		JSR OUTCH			; strip upper bit
     		LDA SADDR+1
     		TAY
     		LDA SADDR
     		RTS
;
;	KIM-1 GETCH routine with echo suppression
;			
			
GETKEY		TYA
     		STA SADDR+1			; save Y
     		LDA SBD				; mask lowbit
     		AND #$FE			
     		STA SBD			 	; set echo port to block
     		JSR GETCH			; KIM GETCH in A, Y changed
     		STA SADDR
     		LDA SBD				; clear echo port
     		ORA #$01
     		STA SBD
     		LDA SADDR+1			; restore Y
     		TAY
     		LDA SADDR			; restore read character
     		RTS
;
; Print CR and LF 
;
OUTCRLF		TYA					; print CRLF. saves Y
     		STA SADDR+1			; save Y
     		LDA #CR
     		JSR OUTCH
     		LDA #LF
     		JSR OUTCH
     		LDA SADDR+1			; restore Y
     		TAY
     		RTS
			
			.END
