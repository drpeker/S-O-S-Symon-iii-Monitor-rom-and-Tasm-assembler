;
;***************************************************
;*   SysMon 5.0 r0(c)2013,2015 By Kevin E. Maier   *
;*    Extendable BIOS and Monitor for 65C02 CPU    *
;*     S/O/S Mini-Assembler with 65C02 support     *
;*                                                 *
;*        A 65C02-only program based on:           *
;* S/O/S SyMon III (c)1990,2007 By Brian M. Phelps *
;*                                                 *
;* Basic functions include:                        *
;*  - text edit, view, string search (text/byte)   *
;*  - CPU register display/modify                  *
;*  - memory fill, move, compare, examine/edit     *
;*  - Hexadecimal and Decimal 32-bit conversions   *
;*  - Data Upload and Download utilities           *
;*  - Input buffer Macro utility up to 127 bytes   *
;*                                                 *
;*                  01/02/15 KM                    *
;*   Uses <8KB EEPROM - JMP table page at $FF00    *
;*     Uses one page for I/O: default at $FE00     *
;*         Default assembly start at $E000:        *
;*                                                 *
;*  - BIOS in pages $FC, $FD, $FF                  *
;*  - Full duplex interrupt-driven/buffered I/O    *
;*  - extendable BIOS structure with soft vectors  *
;*  - soft config parameters for all I/O devices   *
;*  - monitor cold/warm start soft vectored        *
;*  - fully relocatable code (sans page $FF)       *
;*  - precision timer services 1ms accuracy        *
;*  - delays from 1ms to 49.71 days                *
;*  - basic port services for 6522 VIA             *
;*                                                 * 
;*   Note default HW system memory map as:         *
;*         RAM - $0000 - $7FFF                     *
;*         ROM - $8000 - $FDFF                     *
;*         I/O - $FE00 - $FEFF                     *
;*         ROM - $FF00 - $FFFF                     *
;*                                                 *
;***************************************************
;
	PL	66	;Page Length
	PW	132	;Page Width (# of char/line)
;
;******************************************************************************
;*************************
;* Page Zero definitions *
;*************************
;Reserved from $00 to $7F for user routines
;Note that locations $00 and $01 are used to zero RAM (calls CPU reset)
;
PGZERO8_ST	.EQU	$80	;8-bit start of Page Zero usage
PGZERO16_ST	.EQU	$0080	;16-bit start of Page Zero usage
;
;HPHANTOM MUST be located (in target memory) immediatly below the HEX0AND1 variable
HPHANTOM	.EQU PGZERO16_ST-1
HEX0AND1	.EQU PGZERO8_ST+0
HEX2AND3	.EQU PGZERO8_ST+1
HEX4AND5	.EQU PGZERO8_ST+2
HEX6AND7	.EQU PGZERO8_ST+3
;DPHANTOM MUST be located (in target memory) immediatly below the DEC0AND1 variable
DPHANTOM	.EQU PGZERO16_ST+3
DEC0AND1	.EQU PGZERO8_ST+4
DEC2AND3	.EQU PGZERO8_ST+5
DEC4AND5	.EQU PGZERO8_ST+6
DEC6AND7	.EQU PGZERO8_ST+7
DEC8AND9	.EQU PGZERO8_ST+8
;
;16-bit variables:
BUFADRL		.EQU	PGZERO8_ST+9	;Input address
BUFADRH		.EQU	PGZERO8_ST+10
COMLO			.EQU	PGZERO8_ST+11	;User command address
COMHI			.EQU	PGZERO8_ST+12
INDEXL		.EQU	PGZERO8_ST+13	;Index for address
INDEXH		.EQU	PGZERO8_ST+14
OPLO			.EQU	PGZERO8_ST+15	;Index for word value used by S/O/S
OPHI			.EQU	PGZERO8_ST+16
PROMPTL		.EQU	PGZERO8_ST+17	;Prompt string address
PROMPTH		.EQU	PGZERO8_ST+18
TEMP1L		.EQU	PGZERO8_ST+19	;TEMP1
TEMP1H		.EQU	PGZERO8_ST+20
TEMP2L		.EQU	PGZERO8_ST+21	;TEMP2
TEMP2H		.EQU	PGZERO8_ST+22
SRCL			.EQU	PGZERO8_ST+23	;Source address for memory operations
SRCH			.EQU	PGZERO8_ST+24
TGTL			.EQU	PGZERO8_ST+25	;Target address for memory operations
TGTH			.EQU	PGZERO8_ST+26
LENL			.EQU	PGZERO8_ST+27	;Length address for memory operations
LENH			.EQU	PGZERO8_ST+28
CMPL			.EQU	PGZERO8_ST+29	;Compare address for memory operations
CMPH			.EQU	PGZERO8_ST+30
;
;8-bit variables and constants:
BUFIDX		.EQU	PGZERO8_ST+31	;Buffer index
BUFLEN		.EQU	PGZERO8_ST+32	;Buffer length
SCNT			.EQU	PGZERO8_ST+33	;Input character count for HEXINPUT
STMP			.EQU	PGZERO8_ST+34	;Temp for HEXINPUT routine
IDX				.EQU	PGZERO8_ST+35	;Indexing for DUMP
IDY				.EQU	PGZERO8_ST+36	;Indexing for DUMP
LOKOUT		.EQU	PGZERO8_ST+37	;Lokout flag for RDLINE routine
POINTER		.EQU	PGZERO8_ST+38	;Pointer used for multiple routines
TEMP1			.EQU	PGZERO8_ST+39	;Temp value - math routines
TEMP2			.EQU	PGZERO8_ST+40	;Temp value - S/O/S
TEMP3			.EQU	PGZERO8_ST+41	;Temp value - Fill/Move/Compare/Program routines
TEMP4			.EQU	PGZERO8_ST+42	;Temp value - Program EEPROM routine
;
;	Buffers used by the default Monitor code
BUFF_PG0	.EQU	PGZERO8_ST+64	;Default Page zero location for Monitor buffers
;	- 14 byte input buffer
INBUFF		.EQU	BUFF_PG0+2	;14 bytes ($C2-$CF)
;
;	- 16 byte buffer (notice that this variable MUST be expressed as
;a 16 bit address even though it references a zero-page address)
SRCHBUFF	.EQU	BUFF_PG0+16	;16 bytes ($D0-$DF)
;
;	BIOS variables, pointers, flags located at top of Page Zero.
BIOS_PG0	.EQU	PGZERO8_ST+96	;Start of BIOS page zero use
;	- BRK handler routine
PCL				.EQU	BIOS_PG0+0	;Program Counter Low index
PCH				.EQU	BIOS_PG0+1	;Program Counter High index
ACCUM			.EQU	BIOS_PG0+2	;Temp A reg
XREG			.EQU	BIOS_PG0+3	;Temp X reg
YREG			.EQU	BIOS_PG0+4	;Temp Y reg
SREG			.EQU	BIOS_PG0+5	;Temp Stack pointer
PREG			.EQU	BIOS_PG0+6	;Temp Status reg
;
;	- 6551 IRQ handler pointers and status
ICNT			.EQU	BIOS_PG0+7	;Input buffer count
IHEAD			.EQU	BIOS_PG0+8	;Input buffer head pointer
ITAIL			.EQU	BIOS_PG0+9	;Input buffer tail pointer
OCNT			.EQU	BIOS_PG0+10	;Output buffer count
OHEAD			.EQU	BIOS_PG0+11	;Output buffer head pointer
OTAIL			.EQU	BIOS_PG0+12	;Output buffer tail pointer
STTVAL		.EQU	BIOS_PG0+13	;6551 BIOS status byte
;
;	- Real-Time Clock variables
TICKS			.EQU	BIOS_PG0+14	;# timer countdowns for 1 second (250)
SECS			.EQU	BIOS_PG0+15	;Seconds: 0-59
MINS			.EQU	BIOS_PG0+16	;Minutes: 0-59
HOURS			.EQU	BIOS_PG0+17	;Hours: 0-23
DAYSL			.EQU	BIOS_PG0+18	;Days: (2 bytes) 0-65535 >179 years
DAYSH			.EQU	BIOS_PG0+19	;High order byte
;
;	- Delay Timer variables
MSDELAY		.EQU	BIOS_PG0+20	;Timer delay countdown byte (255 > 0)
MATCH			.EQU	BIOS_PG0+21	;Delay Match flag, $FF is set, $00 is cleared
SETIM			.EQU	BIOS_PG0+22	;Set timeout for delay routines - BIOS use only
DELLO			.EQU	BIOS_PG0+23	;Delay value	BIOS use only
DELHI			.EQU	BIOS_PG0+24	;	BIOS use only
XDL				.EQU	BIOS_PG0+25	;XL Delay count
STVVAL		.EQU	BIOS_PG0+26	;Status for VIA IRQ flags
;
;	- I/O port variables
IO_DIR		.EQU	BIOS_PG0+27	;I/O port direction temp
IO_IN			.EQU	BIOS_PG0+28	;I/O port Input temp
IO_OUT		.EQU	BIOS_PG0+29	;I/O port Output temp
;
;******************************************************************************
;Character input buffer address: $0200-$027F - 128 bytes
;Character output buffer address: $0280-$02FF - 128 bytes
;Managed by full-duplex IRQ service routine.
;
IBUF			.EQU	$0200	;INPUT BUFFER  128 BYTES - BIOS use only
OBUF			.EQU	$0280	;OUTPUT BUFFER 128 BYTES - BIOS use only
;
;******************************************************************************
SOFTVEC		.EQU	$0300	;Start of soft vectors
;
;The Interrupt structure is vector based. During startup, Page $03 is loaded from ROM.
; The soft vectors are structured to allow inserting additional routines either before
; or after the core routines. This allows flexibility and changing of routine priority.
;
;The main set of vectors occupy the first 16 bytes of Page $03. The ROM handler for
; NMI, BRK and IRQ jump to the first 3 vectors. The following 3 vectors are loaded with
; returns to the ROM handler for each. The following 2 vectors are the cold and warm
; entry points for the Monitor. After the basic initialization, the monitor is entered.
;
;The following vector set allows inserts for any of the above vectors.
; there are a total of 8 Inserts which occupy 16 bytes.
; They can be used as required, note that the first is used for the 6522 timer routine
;
NMIVEC0		.EQU	SOFTVEC	;NMI Interrupt Vector 0
BRKVEC0		.EQU	SOFTVEC+2	;BRK Interrupt Vector 0
IRQVEC0		.EQU	SOFTVEC+4	;INTERRUPT VECTOR 0
;
NMIRTVEC0	.EQU	SOFTVEC+6	;NMI Return Handler 0
BRKRTVEC0	.EQU	SOFTVEC+8	;BRK Return Handler 0
IRQRTVEC0	.EQU	SOFTVEC+10	;IRQ Return Handler 0
;
CLDMNVEC0	.EQU	SOFTVEC+12	;Cold Monitor Entry Vector 0
WRMMNVEC0	.EQU	SOFTVEC+14	;Warm Monitor Entry Vector 0
;
VECINSRT0	.EQU	SOFTVEC+16	;1st Vector Insert
VECINSRT1	.EQU	SOFTVEC+18	;1st Vector Insert
VECINSRT2	.EQU	SOFTVEC+20	;1st Vector Insert
VECINSRT3	.EQU	SOFTVEC+22	;1st Vector Insert
VECINSRT4	.EQU	SOFTVEC+24	;1st Vector Insert
VECINSRT5	.EQU	SOFTVEC+26	;1st Vector Insert
VECINSRT6	.EQU	SOFTVEC+28	;1st Vector Insert
VECINSRT7	.EQU	SOFTVEC+30	;1st Vector Insert
;
;******************************************************************************
SOFTCFG		.EQU SOFTVEC+32	;Start of hardware config parameters
;
;Soft Config values below are loaded from ROM and are the default I/O setup
;configuration data that the INIT_65xx routines use. As a result, you can write a
;routine to change the I/O configuration data and use the standard ROM routine
;to initialize the I/O without restarting or changing ROM. A Reset (cold or coded)
;will reinitialize the I/O with the ROM default I/O configuration.
;
;There are a total of 32 Bytes configuration data reserved starting at $0320
;
LOAD_6551	.EQU	SOFTCFG	;6551 SOFT config data start
CMDVAL		.EQU	SOFTCFG	;6551 SOFT COMMAND VALUE
CTLVAL		.EQU	SOFTCFG+1	;6551 SOFT CONTROL VALUE
;
LOAD_6522	.EQU	SOFTCFG+2	;6522 SOFT config data start
;
;Defaults for RTC ticks - number of IRQs for 1 second
DF_TICKS	.EQU	#250	;clock timer set for 4 milliseconds, so 250 x 4ms = 1 second
;
;******************************************************************************
;
BURN_BYTE	.EQU	$0000	;Location in RAM for BYTE write routine
;
;******************************************************************************
;I/O Page Base Address
IOPAGE		.EQU	$FE00  
;
;ACIA device address:
SIOBase		.EQU	IOPAGE+$20	;6551 Base HW address
SIODAT		.EQU	SIOBase	;6551 ACIA base address here
SIOSTAT		.EQU	SIOBase+1	;ACIA status REGISTER
SIOCOM		.EQU	SIOBase+2 ;ACIA command REGISTER
SIOCON		.EQU	SIOBase+3 ;ACIA control REGISTER
;
;VIA device address:
Via1Base	.EQU	IOPAGE	;65C22 VIA base address here
Via1PRB		.EQU  Via1Base
Via1PRA		.EQU  Via1Base+1
Via1DDRB	.EQU  Via1Base+2
Via1DDRA  .EQU  Via1Base+3
Via1T1CL  .EQU  Via1Base+4
Via1T1CH  .EQU  Via1Base+5
Via1T1LL  .EQU  Via1Base+6
Via1TALH  .EQU  Via1Base+7
Via1T2CL  .EQU  Via1Base+8
Via1T2CH  .EQU  Via1Base+9
Via1SR    .EQU  Via1Base+10
Via1ACR   .EQU  Via1Base+11
Via1PCR   .EQU  Via1Base+12
Via1IFR   .EQU  Via1Base+13
Via1IER   .EQU  Via1Base+14
Via1PRA1  .EQU  Via1Base+15
;******************************************************************************
	.ORG $E000    ;Target address range $E000 through $FFFF will be used
;
;***********************
;* S/O/S Sub-Assembler *
;*       v3.6c         *
;* (c)1990 By B.Phelps *
;*                     *
;* 65C02-only version  *
;* (2014) By K. Maier  *
;***********************
;
;START OF ASSEMBLER CODE
;******************************************************************************
;Sub-assembler main loop
;
ASSEM    LDA  #$33	;Get intro message "S/O/S v3.6c"
         JSR  PROMPT	;Send to terminal
         JSR  REORIG	;Request origin address input from terminal (working address)
NEWLIN   JSR  CROUT	;Send CR,LF to terminal
NLIN     JSR  DOLLAR	;Send "$" to terminal
         JSR  PRINDX	;Display current working address
         LDA  #$2D	;Get "-" character
         JSR  CHOUT	;Send to terminal
         JSR  SPC2	;Send 2 [SPACE] to terminal
REENTR   LDX  #$03	;Initialize mnemonic keystroke counter
ENTER    JSR  RDCHAR	;Request a keystroke, convert lower-case Alpha. to upper-case
         CMP  #$1B	;Check for ESC (quit)
         BNE  ANOTESC	;Continue if no ESC
         JMP	(WRMMNVEC0)	;Done ASSEM, GOTO NMON: go back to monitor
ANOTESC  CMP  #$20     ;GOTO NOTSPC IF keytroke <> [SPACE]
         BNE  NOTSPC
         JSR  SAVLST   ;ELSE, save current working address
         LDA  #$0D     ;Send [RETURN] to terminal
         JSR  CHOUT
         JSR  DISLINE  ;Disassemble byte(s) found at working address, calculate next working address 
         BRA  NLIN     ;LOOP back to NLIN 
NOTSPC   CMP  #$2E     ;GOTO DIRECTV IF keystroke = "."
         BEQ  DIRECTV
NEM      CMP  #$5B     ;ELSE, GOTO TOOHI IF keystroke = OR > ("Z"+1)
         BCS  TOOHI
         CMP  #$41     ;ELSE, GOTO NOTLESS IF keystroke = OR > "A"
         BCS  NOTLESS
TOOHI    JSR  BEEP     ;ELSE, send [BELL] to terminal
         BRA  ENTER    ;LOOP back to ENTER
NOTLESS  STA  INBUFF-1,X ;Store keystroke in INBUFF indexed by mnemonic keystroke counter
         JSR  CHOUT     ;Send keystroke to terminal
         DEX           ;Decrement mnemonic keystroke counter
         BNE  ENTER    ;LOOP back to ENTER IF mnemonic keystroke counter <> 0
         LDY  #$01     ;ELSE, initialize mnemonic counter
RDLOOP2  LDA  MTAB,X   ;GOTO SKIP3 IF indexed character in MTAB <> keystroke in INBUFF+2
         CMP  INBUFF+2
         BNE  SKIP3
         INX           ;ELSE, increment mnemonic table index
         LDA  MTAB,X   ;GOTO SKIP2 IF indexed character in MTAB <> keystroke in INBUFF+1
         CMP  INBUFF+1
         BNE  SKIP2
         INX           ;ELSE, increment mnemonic table index
         LDA  MTAB,X   ;GOTO SKIP1 IF indexed character in MTAB <> keystroke in INBUFF
         CMP  INBUFF
         BNE  SKIP1
         TYA           ;ELSE, multiply mnemonic counter by 2: mnemonic handler jump table index
         CLC
         ASL  A
         TAX
         JSR  SAVLST   ;Save current working address
         JMP  (JTAB,X) ;GOTO mnemonic handler
;Abort compare against current indexed mnemonic, point to next mnemonic in mnemonic table 
SKIP3    INX           ;Increment mnemonic table index
SKIP2    INX           ;Increment mnemonic table index
SKIP1    INX           ;Increment mnemonic table index
         INY           ;Increment mnemonic counter
         CPY  #$46     ;LOOP back to RDLOOP2 IF mnemonic counter <> $46 (end of mnemonic table)
         BNE  RDLOOP2
         JSR  BEEP     ;ELSE, send [BELL] to terminal: user entered an invalid mnemonic
         JSR	BSOUT3T	;Send a Backspace 3 times
         BRA  REENTR   ;LOOP back to REENTER
;Process directives
DIRECTV  JSR  CHOUT     ;Send last keystroke (".") to terminal
         JSR  RDCHAR   ;Request a keystroke, convert lower-case Alpha. to upper-case
         LDX  #$00     ;Initialize directive table index
DIRTST   CMP  DIRTAB,X ;GOTO DIROK IF keystroke = indexed directive from DIRTAB
         BEQ  DIROK
         INX           ;ELSE, increment directive table index
         CPX  #$0F     ;LOOP back to DIRTST IF directive table index <> $0F (end of directive table) 
         BNE  DIRTST
         JSR  BEEP     ;ELSE, send [BELL] to terminal: user entered an invalid directive
BR_NWLIN JMP  NEWLIN   ;LOOP back to NEWLIN
DIROK    CLC           ;multiply directive table index by 2: directive handler jump table index
         TXA
         ASL  A
         TAX
         JSR  DODIR    ;Call directive handler as a subroutine
         BRA  BR_NWLIN ;LOOP back to NEWLIN
DODIR		 JMP	(DJTAB,X) ;GOTO directive handler        
;
;Assembler directive handlers:
;
;[.A] AARG (APROMPT) directive subroutine: directs to ARG command
;
;[.B] BYTE directive subroutine: Request HEX byte(s) input from terminal, store byte(s) in working memory.
;This loops until [RETURN] is struck when no HEX digits have been entered
ABYTE    JSR  SAVLST   ;Save current working address
         LDA  #$0E     ;Send "Byte:" to terminal
         JSR  PROMPT
BYLOOP   JSR  SPC     ;Send [SPACE] to terminal
         JSR  HEXIN2   ;Request 1 or 2 HEX digit (data byte) input from terminal
         LDX  SCNT     ;GOTO BYOK IF any digits were entered
         BNE  BYOK
         RTS           ;ELSE, done ABYTE directive, RETURN 
BYOK     STA  (INDEXL)	;Store byte at current working address
         JSR  INCNDX   ;Increment working address
         BRA  BYLOOP   ;LOOP back to BYLOOP
;
;[.G] AGO directive subroutine: execute program code beginning at last specified ORIGIN address
AGO      LDA  TEMP1L    ;Copy origin address to monitor command address pointer 
         LDY  TEMP1H
         JMP  CNTLUGO  ;GOTO CNTLUGO execute program code beginning at last specified ORIGIN address
;
;[.I] KEYCONV directive subroutine: display HEX equivalent of a keystroke to terminal 
KEYCONV  JSR  CHIN     ;Request a keystroke from terminal
         PHA           ;Save keystroke on STACK
         JSR  PRASC    ;Send keystroke to terminal IF printable ASCII, ELSE send "."
         LDA  #$3D     ;Send "=" to terminal
         JSR  CHOUT
         JSR  DOLLAR   ;Send "$" to terminal
         PLA           ;Restore keystroke value from STACK
         JMP  PRBYTE   ;Send ASCII HEX representation of keystroke to terminal then done, RETURN 
;
;[.L] LIST directive subroutine: list (disassemble) 21 instructions
LIST     LDA  #$35     ;Send "List: " to terminal
         JSR  PROMPT
         JSR  SAVLST   ;Save current working address
         JSR  HEXIN4   ;Request 1 to 4 HEX digit address input from terminal
         JSR  CROUT    ;Send CR,LF to terminal
LSTNEW   LDA  #$15	;Initialize instruction count: number of instructions to list = 21 ($15)
         STA  TEMP2
DISLOOP  JSR  DISLINE  ;List (disassemble) one instruction
         DEC  TEMP2     ;Decrement instruction count
         BNE  DISLOOP  ;LOOP back to DISLOOP IF instruction count <> 0
MORLOOP  JSR  CHIN     ;ELSE, request a keystroke from terminal
         CMP  #$0D     ;GOTO MORDIS IF keystroke <> [RETURN]
         BNE  MORDIS
RESLST	;Restore previous working address (inline subroutine used elsewhere)
         LDA  IDX      ;ELSE, make working address = saved working address:
         STA  INDEXL    ;restore working address to pre-LIST directive condition
         LDA  IDY
         STA  INDEXH
         RTS           ;Done LIST directive, RETURN
;
MORDIS   CMP  #$20     ;LOOP back to LSTNEW IF keystroke <> [SPACE]
         BNE  LSTNEW
         JSR  DISLINE  ;List (disassemble) one instruction
         BRA  MORLOOP  ;LOOP back to MORLOOP
;
;[.O] REORIGIN directive subroutine: Request new working address input from terminal
REORIG   LDA  #$32     ;Send "Origin: " to terminal 
         JSR  PROMPT
         JSR  HEXIN4   ;Request 1 to 4 HEX digit address input from terminal: enter new working address
         STA  TEMP1L	;Make origin address = new working address
         STY  TEMP1H
;SAVLST subroutine: save a copy of the current working address
SAVLST   LDA  INDEXL
         STA  IDX
         LDA  INDEXH
         STA  IDY
         RTS           ;Done SAVLST subroutine, RETURN
;
;[.P] APRG directive: Examine/change PROCESSOR STATUS preset/result - direct ro PRG
;
;[.Q] AQUERY directive subroutine: display the system subroutine list
AQUERY   LDA  #$51     ;Read "Q" (monitor command handler QUERY sends this to terminal)
         JSR  QUERY    ;Display the system subroutine list
         JMP  CROUT    ;Send CR/LF to terminal, return
;
;[.R] APRSTAT directive: Examine all presets/results - directs to PRSTAT
;
;[.S] ASRG directive: Examine/change STACK POINTER preset/result, directs to SRG
;
;[.T] TEXT directive subroutine: Request text input from terminal
TEXT     LDA  #$07     ;Send "TEXT: " to terminal
         JSR  PROMPT
         JMP  EDJMP1   ;GOTO EDJMP1: call text editor then done TEXT directive, RETURN
;
;[.U] RECODE directive subroutine: edit last entered or disassembled instruction
RECODE	 JSR	RESLST	;Restore working from previous
         LDA  #$34     ;Send "Recode" to terminal then RETURN: done RECODE directive
         JMP  PROMPT
;
;[.W] WORD directive subroutine: Request HEX word(s) input from terminal, store word(s) in working memory.
;This loops until [RETURN] is struck when no HEX digits have been entered. Words are stored low byte first
WORD     JSR  SAVLST   ;Save current working address
         LDA  #$0F     ;Send "Word:" to terminal
         JSR  PROMPT
WDLOOP   JSR  SPC     ;Send 2 [SPACE] to terminal
         LDA  INDEXL    ;Save current working address on STACK
         PHA
         LDA  INDEXH
         PHA
         JSR  HEXIN4   ;Request 1 to 4 HEX digit (data word) input from terminal 
         LDX  SCNT     ;GOTO WDOK IF any digits were entered
         BNE  WDOK
         PLA           ;ELSE, restore working address from STACK 
         STA  INDEXH
         PLA
         STA  INDEXL
         RTS           ;Done WORD directive, RETURN
WDOK     STA  OPLO	;Save entered data word in OPLO,OPHI
         STY  OPHI
         PLA           ;Restore working address from STACK 
         STA  INDEXH
         PLA
         STA  INDEXL
         LDA  OPLO     ;Get low byte of data word in working memory
         STA  (INDEXL)	;Store in current working memory location
         JSR  INCNDX   ;Increment working address pointer
         LDA  OPHI     ;Store high byte of data word in working memory
         STA  (INDEXL)
         JSR  INCNDX   ;Increment working address pointer
         BRA  WDLOOP   ;LOOP back to WDLOOP
;
;[.X] AXRG directive: Examine/change X-REGISTER preset/result, directs to XRG
;
;[.Y] AYRG directive: Examine/change Y-REGISTER preset/result, directs to YRG
;
DISLINE1	JSR	DECINDEX	;Decrement Index first - BRK routine calls here
;
;Assembler/disassembler subroutines:
;DISLINE subroutine: disassemble (list) 1 instruction from working address
DISLINE  JSR  DOLLAR   ;Send "$" to terminal
         JSR  PRINDX   ;Display working address
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         LDA  (INDEXL)	;Read opcode from working memory pointer
         STA  SCNT     ;Save opcode byte (some handler subroutines need the opcode byte)
         JSR  PRBYTE   ;display opcode byte
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         TAX           ;Use opcode byte to index handler pointer table  
         LDA  HPTAB,X  ;Read indexed handler pointer
         TAX           ;Use handler pointer to index handler table
         JSR  DODISL    ;Call disassembler handler 
         JSR  CROUT    ;Send CR,LF to terminal
         BRA  INCNDX   ;Increment working address pointer, return
DODISL   JMP	(HTAB,X)
;
;CHEXIN2,AHEXIN2 subroutines: request byte value input from terminal,
;returns with result in OPLO
CHEXIN2  JSR  CHOUT     ;Send character in ACCUMULATOR to terminal 
AHEXIN2  PHY           ;Save Y-REGISTER on STACK
H2LOOP   JSR  HEXIN2   ;Request 1 to 2 HEX digit input from terminal
         LDX  SCNT     ;GOTO H2OK IF any digits were entered
         BNE  H2OK
         JSR  ERRBS    ; ELSE, send [BELL],[BACKSPACE] to terminal
         BRA  H2LOOP   ;LOOP back to H2LOOP
H2OK     STA  OPLO     ;Store inputted byte in OPLO
         PLY           ;Restore Y-REGISTER from STACK
         RTS           ;Done CHEXIN2 or AHEXIN2 subroutine, RETURN
; 
;SHEXIN4,AHEXIN4 subroutines: request word value input from terminal,
;returns with result in OPLO,OPHI
SHEXIN4  JSR  SPC2     ;Send 2 [SPACE] to terminal
AHEXIN4  PHY           ;Save Y-REGISTER on STACK
         LDA  INDEXL    ;Save working address on STACK
         PHA
         LDA  INDEXH
         PHA
H4LOOP   JSR  HEXIN4   ;Request 1 to 4 HEX digit input from terminal
         LDX  SCNT     ;GOTO H4OK IF any digits were entered
         BNE  H4OK
         JSR  ERRBS    ;ELSE, send [BELL],[BACKSPACE] to terminal
         BRA  H4LOOP   ;LOOP back to H4LOOP
H4OK     CPX  #$03     ;Set CARRY IF > 2 digits were entered, ELSE, clear it
         STA  OPLO	;Store inputted word in OPLO,OPHI
         STY  OPHI
         PLA           ;Restore working address pointer from STACK
         STA  INDEXH
         PLA
         STA  INDEXL
         PLY           ;Restore Y-REGISTER from STACK
         RTS           ;Done SHEXIN4 or AHEXIN4 subroutine, RETURN
;
;BITSEL subroutine: request bit number (0 to 7) input from terminal,
;multiply bit number value by $10
BITSEL   JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$38     ;GOTO NOTZ2S IF keystroke = OR > "8"
         BCS  NOTZ2S
         CMP  #$30     ;ELSE, GOTO Z2SOK IF keystroke = OR > "0"
         BCS  Z2SOK    ;ELSE,
NOTZ2S   JSR  BEEP     ;send [BELL] to terminal
         BRA  BITSEL   ;LOOP back to BITSEL
Z2SOK    JSR  CHOUT     ;Send inputted digit ("0" to "7") to terminal
         ASL  A        ;Convert ASCII digit to HEX, multiply result times $10
         ASL  A
         ASL  A
         ASL  A
         RTS           ;Done BITSEL subroutine, RETURN
;
;ERRBS subroutine: send [BELL],[BACKSPACE] to terminal
ERRBS    JSR  BEEP     ;Send [BELL] to terminal
         JMP  BSOUT2   ;Send [BACKSPACE] to terminal then done ERRBS subroutine, RETURN
;
;INCNDX subroutine: increment working address pointer then read from working address
;RDNDX subroutine: read from working address
INCNDX   JSR  INCINDEX ;Increment working address pointer
RDNDX    LDA  (INDEXL)	;Read from working memory address
         RTS           ;Done INCNDX or RDNDX subroutine, RETURN
;
;SIN disassembler handler: single byte instructions: implied mode
;(note: ACCC handler calls this handler)   
SIN      LDX  #$0A     ;Send 10 [SPACE] to terminal
;
;MSPC subroutine: send [SPACE] to terminal (n) times where
;(n) = value in X Reg
MSPC     LDA  #$20     ;Read [SPACE]
SLOOP    JSR  CHOUT     ;Send it to terminal
         DEX           ;Decrement counter
         BNE  SLOOP    ;LOOP back to SLOOP IF counter <> 0
;
;PRMNEM subroutine: send 3 character mnemonic to terminal. Mnemonic string is
;indexed by opcode byte. Sends "***" if byte is not a valid opcode 
PRMNEM   LDX  SCNT     ;Retrieve opcode byte saved during DISLINE subroutine process
         LDA  MPTAB,X  ;Use opcode byte to index mnemonic pointer table
         TAX
         LDY  #$03     ;Initialize mnemonic character counter
PRML     LDA  DMTAB,X  ;Read indexed character from disassembler mnemonic table
         JSR  CHOUT     ;Send character to terminal
         INX           ;Increment mnemonic table index
         DEY           ;Decrement mnemonic character counter
         BNE  PRML     ;LOOP back to PRML IF counter <> 0
BR_SPC2  JMP  SPC2     ;ELSE, send 2 [SPACE] to terminal then done PRMNEM subroutine, RETURN
;
;GETNXT subroutine: increment working address pointer, read from working address,
;display byte, send 2 [SPACE] to terminal. This displays operand byte(s)
GETNXT   JSR  INCNDX   ;Increment working address pointer, read from working address
         JSR  PRBYTE   ;Display byte
         BRA  BR_SPC2  ;Send 2 [SPACE] to terminal then done GETNXT subroutine, RETURN
;
;TWOBYT subroutine: display operand byte then mnemonic of a two-byte instruction
TWOBYT   JSR  GETNXT   ;Read, display operand byte
         STA  OPLO     ;Save operand byte in OPLO
         LDX  #$06     ;Send 6 [SPACE] to terminal
         BRA  MSPC   ;Display mnemonic then done TWOBYT subroutine, RETURN
;
;TRIBYT subroutine: display operand bytes then mnemonic of a three-byte instruction
TRIBYT   JSR  GETNXT   ;Read, display operand low byte
         STA  OPLO     ;Save operand low byte in OPLO
         JSR  GETNXT   ;Read, display operand high byte
         STA  OPHI     ;Save operand high byte in OPLO
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         BRA  PRMNEM   ;Display mnemonic then done TRIBYT subroutine, RETURN
;
;PR1 subroutine: display operand byte of a two-byte instruction (this follows mnemonic) 
PR1      JSR  DOLLAR   ;Send "$" to terminal
         LDA  OPLO     ;Display operand byte
BR_PRBTE JMP  PRBYTE
;
;PR2 subroutine: display operand bytes of a three-byte instruction (this follows mnemonic)
PR2      JSR  DOLLAR   ;Send "$" to terminal
         LDA  OPHI     ;Display operand high byte
         JSR  PRBYTE
         LDA  OPLO     ;Display operand low byte
         BRA  BR_PRBTE ;then done PR2 subroutine, RETURN
;
;SRMB2 subroutine: display 2 operand bytes, mnemonic, isolate bit selector from opcode 
;SRMB subroutine: display 1 operand byte, mnemonic, isolate bit selector from opcode 
SRMB2    JSR  RDNDX    ;Read from working address
         PHA           ;Save byte on STACK
         JSR  TRIBYT   ;Display operand bytes and mnemonic 
         BRA  SRM      ;GOTO SRM
SRMB     JSR  RDNDX    ;Read from working address
         PHA           ;Save byte on STACK
         JSR  TWOBYT   ;Display operand byte and mnemonic 
SRM      JSR	BSOUT2T	;Send a Backspace 2 times
         PLA           ;Restore byte from STACK
         LSR  A        ;Move high nybble to low nybble position,
         LSR  A        ;zero high nybble (bit selector)
         LSR  A
         LSR  A
         RTS           ;Done SRMB2 or SRMB subroutine, RETURN
;
;LSPRD subroutine: read indexed byte from opcode pointer table, then,
;SPCRD subroutine: send 2 [SPACE] to terminal, then,
;CLKRD subroutine: send "?" to terminal, request keystroke, erase "?" from terminal after keystroke
;returns with converted keystroke in ACCUMULATOR (LSPRD returns also with Y-REGISTER = opcode pointer)
LSPRD    LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
         TAY           ;Transfer byte (opcode pointer) to Y-REGISTER
SPCRD    JSR  SPC2     ;Send 2 [SPACE] to terminal
CLKRD    LDA  #$3F     ;Send "?" to terminal
         JSR  CHOUT
         JSR  RDCHAR   ;Request keystroke from terminal, convert alpha. to upper-case
         PHA           ;Save keystroke on STACK
         JSR  BSOUT    ;Send [BACKSPACE] to terminal
         PLA           ;Restore keystroke from STACK
         RTS           ;Done LSPRD,SPCRD or CLKRD subroutine, RETURN
;
;COMX subroutine: send ",X" to terminal
COMX     LDA  #$2C     ;","
         JSR  CHOUT
         LDA  #$58     ;"X"
BR_COUT  JMP  CHOUT
;
;COMY subroutine: send ",Y" to terminal
COMY     LDA  #$2C     ;","
         JSR  CHOUT
         LDA  #$59     ;"Y"
         BRA  BR_COUT
;
;RBR subroutine: send ")" to terminal
RBR      LDA  #$29     ;")"
         BRA  BR_COUT
;
;LBR subroutine: send "(" to terminal
LBR      LDA  #$28     ;"("
         BRA  BR_COUT
;
;BROFFSET subroutine: calculate branch offset from base address to target address.
;Use low byte of target address (entered value) IF it is out of branch range:
;Subtract target address from base address, store 1's compliment of result, add 1 to stored result
BROFFSET SEC           ;Clear borrow flag
         LDA  COMLO    ;Read base address low byte
         SBC  OPLO     ;Subtract target address low byte
         EOR  #$FF     ;Store 1's complement of
         STA  TEMP2L    ; result low byte
         LDA  COMHI    ;Read base address high byte
         SBC  OPHI     ;Subtract target address high byte (with borrow)
         EOR  #$FF     ;Store 1's complement of
         STA  TEMP2H   ; result high byte
         INC  TEMP2L    ;Increment result low byte (MPU CARRY flag not affected here)
         BNE  WITCHWAY ;GOTO WITCHWAY IF result low byte <> 0: no carry produced    
         INC  TEMP2H   ; ELSE, increment result high byte: add carry to high byte
WITCHWAY BCC  BRFORWD  ;GOTO BRFORWD IF CARRY clear: base address < target address
                       ;ELSE, Determine if branch backward is within range:
;TRAP EXCEPTION 1: branch FFhh to 00hh OR base address = target address 
         LDA  TEMP2H   ;GOTO EXCEPTN1 IF offset high byte = $00 
         BEQ  EXCEPTN1
         CMP  #$FF     ;ELSE, GOTO TOOFAR IF offset high byte = $FF
         BNE  TOOFAR
EXCEPTN2 LDA  TEMP2L    ;ELSE, GOTO TOOFAR IF offset low byte < $80
         BPL  TOOFAR
BRANCHOK LDA  TEMP2L    ;This holds the valid branch offset value
         STA  OPLO
         RTS           ;Done BROFFSET subroutine, RETURN
;Determine if branch forward is within range:
;TRAP EXCEPTION 2: branch 00hh to FFhh
BRFORWD  LDA  OPHI     ;GOTO NORMLFWD IF target address high byte <> $FF
         CMP  #$FF
         BNE  NORMLFWD
         LDA  COMHI    ;ELSE, GOTO EXCEPTN2 IF base address high byte = $00
         BEQ  EXCEPTN2
NORMLFWD LDA  TEMP2H   ;ELSE, GOTO TOOFAR IF offset high byte <> $00
         BNE  TOOFAR
EXCEPTN1 LDA  TEMP2L    ;ELSE, GOTO BRANCHOK IF offset low byte < $80
         BPL  BRANCHOK
TOOFAR   LDA  #$35     ;ELSE, send "<-branch error" prompt to terminal,
         JMP  PROMPT   ;then done BROFFSET subroutine, RETURN
;
;Disassembler handlers:
;
;ACCC disassembler handler: single byte instructions that modify ACCUMULATOR: implied mode 
ACCC     JSR  SIN      ;Send 10 [SPACE] to terminal then display mnemonic
         LDA  #$41     ;Send "A" to terminal
         BRA  BR_COUT     ;then done ACCC handler, RETURN
;
;DABS disassembler handler: three byte instructions: absolute mode 
DABS     JSR  TRIBYT   ;Display operand bytes, then mnemonic
         JMP  PR2      ;Display operand bytes again then done DABS handler, RETURN
; 
;ZEROABS disassembler handler: two byte instructions: zero-page absolute
;(note: DZX,DZY handlers call this handler) 
ZEROABS  JSR  TWOBYT   ;Display operand byte, then mnemonic
BR_PR1   JMP  PR1      ;Display operand byte again then done ZEROABS handler, RETURN
;
;IME disassembler handler: two byte instructions: zero-page immediate mode
IME      JSR  TWOBYT   ;Display operand byte, then mnemonic
         LDA  #$23     ;Send "#" to terminal
         JSR  CHOUT
         BRA  BR_PR1   ;Display operand byte again then done IME handler, RETURN
;
;DIND disassembler handler: three byte instruction: JMP (INDIRECT) 16 bit indirect mode
DIND     JSR  TRIBYT   ;Display operand bytes, then mnemonic
         JSR  LBR      ;Send "(" to terminal
         JSR  PR2      ;Display operand bytes again
BR_RBR   BRA  RBR      ;Send ")" to terminal then done DIND handler, RETURN
;
;ZPDIND disassembler handler: two or three byte instructions: indirect modes
ZPDIND   LDA  SCNT     ;Read saved opcode byte
         CMP  #$6C     ;GOTO ZPIND IF opcode byte <> $6C JMP(INDIRECT)
         BNE  ZPIND
         BRA  DIND     ;ELSE, GOTO DIND
;new subroutine to save space via redudant code
;is used 3 times in the same order, so a savings of 9 bytes total
DSPLY3	 JSR  TWOBYT   ;Display operand byte, then mnemonic
         JSR  LBR      ;Send "(" to terminal
         JMP  PR1      ;Display operand byte again, return
;
;this is for a two byte instruction: zero page indirect mode 
ZPIND    JSR	DSPLY3	;Do the 3 routines
         BRA  BR_RBR   ;Send ")" to terminal then done ZPDIND handler, RETURN
;
;DZX disassembler handler: two byte instructions: zero-page absolute indexed by X mode  
DZX      JSR  ZEROABS  ;Display operand byte, then mnemonic, then operand byte again
BR_COMX  JMP  COMX     ;Send ",X" to terminal then done DZX handler, RETURN
;
;DZY disassembler handler: two byte instructions: zero-page absolute indexed by Y mode
DZY      JSR  ZEROABS  ;Display operand byte, then mnemonic, then operand byte again
BR_COMY  JMP  COMY     ;Send ",Y" to terminal then done DZY handler, RETURN
;
;DAX disassembler handler: three byte instructions: absolute indexed by X mode
DAX      JSR  TRIBYT   ;Display operand bytes, then mnemonic
         JSR  PR2      ;Display operand bytes again
         BRA  BR_COMX     ;Send ",X" to terminal then done DAX handler, RETURN
;
;DAY disassembler handler: three byte instructions: absolute indexed by Y mode
DAY      JSR  TRIBYT   ;Display operand bytes, then mnemonic
         JSR  PR2      ;Display operand bytes again
         BRA  BR_COMY     ;Send ",Y" to terminal then done DAY handler, RETURN
;
;THX disassembler handler: two byte instructions: zero-page indirect pre-indexed by X mode  
THX      JSR	DSPLY3	;Do the 3 routines
         JSR  COMX     ;Send ",X" to terminal
         BRA  BR_RBR      ;Send ")" to terminal then done THX handler, RETURN
;
;THY disassembler handler: two byte instructions: zero-page indirect post-indexed by Y mode 
THY      JSR	DSPLY3	;Do the 3 routines
         JSR  RBR      ;Send ")" to terminal
         BRA  BR_COMY  ;Send ",Y" to terminal then done THY handler, RETURN
;
;INDABSX disassembler handler: three byte instruction: JMP (INDIRECT,X) 16 bit indirect
;pre-indexed by X mode
INDABSX  JSR  TRIBYT   ;Display operand bytes, then mnemonic
         JSR  LBR      ;Send "(" to terminal
         JSR  PR2      ;Display operand bytes again
         JSR  COMX     ;Send ",X" to terminal
         BRA  BR_RBR   ;Send ")" to terminal then done INDABSX handler, RETURN
;
;DRMB disassembler handler: two byte instructions: zero page clear memory bits mode
;(note: DSMB,DBBR handlers call this handler at SRBIT) 
DRMB     JSR  SRMB     ;Display operand byte, mnemonic, isolate bit selector from opcode 
SRBIT    CLC           ;Convert bit selector value to an ASCII decimal digit
         ADC  #$30     ;(add "0" to bit selector value)
         JSR  CHOUT     ;Send digit to terminal
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         BRA  BR_PR1      ;Display operand byte again then done DRMB or SRBIT handler, RETURN
;
;DSMB disassembler handler: two byte instructions: zero page set memory bits mode 
DSMB     JSR  SRMB     ;Display operand byte, mnemonic, isolate bit selector from opcode 
         SEC           ;Clear M/S bit of selector low nybble: convert $08-$0F to $00-$07 
         SBC  #$08     ;(subtract 8 from bit selector value)
         BRA  SRBIT    ;GOTO SRBIT 
;
;DBBR disassembler handler: three byte instruction: branch on zero-page bit clear mode
DBBR     JSR  SRMB2    ;Display operand bytes, mnemonic, isolate bit selector from opcode 
SRBIT2   JSR  SRBIT    ;Convert and display bit selector digit, then display first operand byte again: ZP address
         LDA  OPHI     ;Move second operand to first operand position: 
         STA  OPLO     ;OPLO = branch offset
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         BRA  BBREL    ;Display branch target address then done DBBR or DBBS handler, RETURN
;  
;DBBS disassembler handler: three byte instruction: branch on zero page bit set mode
DBBS     JSR  SRMB2    ;Display operand bytes, mnemonic, isolate bit selector from opcode 
         SEC           ;Clear M/S bit of selector low nybble: convert $08-$0F to $00-$07 
         SBC  #$08     ;(subtract 8 from bit selector value)
         BRA  SRBIT2   ;GOTO SRBIT2
;
;RELATIVE disassembler handler: two byte relative branch mode
;BBREL disassembler handler: three byte relative branch mode (called by DBBR,DBBS handlers)
;both calculate then display relative branch target address 
RELATIVE JSR  TWOBYT   ;Display operand byte, then mnemonic
BBREL    JSR  DOLLAR   ;Send "$" to terminal
         JSR  INCINDEX ;Increment working address: point to base (branch offset = 0) address
         LDA  OPLO     ;GOTO SUBTRACT IF offset > $7F
         BMI  SUBTRACT
         CLC           ;ELSE, add offset to base address: target address
         ADC  INDEXL
         STA  COMLO
         LDA  INDEXH
         ADC  #$00
RELLOOP  JSR  PRBYTE   ;Send target address high byte to terminal
         LDA  COMLO    ;Send target address low byte to terminal
         JSR  PRBYTE
         JMP  DECINDEX ;Decrement (restore) working address then done RELATIVE handler, RETURN
SUBTRACT EOR  #$FF     ;Get 1's complement of offset
         STA  COMLO    ;Save result
         INC  COMLO    ;Increment result: value to subtract from base address
         SEC           ;Subtract adjusted offset from base address
         LDA  INDEXL
         SBC  COMLO
         STA  COMLO
         LDA  INDEXH
         SBC  #$00
         BRA  RELLOOP  ;LOOP back to RELLOOP
;
;Assembler handlers:
;
;STOR assembler handler: write single byte instructions to working memory
;STOR2,CSTOR2,LSTOR2 assembler handlers: write 2 byte instructions to working memory
;STOR3,CSTOR3,LSTOR3 assembler handlers: write 3 byte instructions to working memory
;all of these jump back to the main assembler loop when done
CSTOR2   JSR  CHOUT     ;Send character in ACCUMULATOR to terminal 
LSTOR2   LDA  OCTAB,Y  ;Read indexed opcode from opcode table
STOR2    STA  (INDEXL)	;Write opcode to working memory location
         JSR  INCNDX   ;Increment working address pointer
         LDA  OPLO     ;Read operand byte
         BRA  STOR     ;GOTO STOR (write operand byte to working memory)      
CSTOR3   JSR  CHOUT     ;Send character in ACCUMULATOR to terminal 
LSTOR3   LDA  OCTAB,Y  ;Read indexed opcode from opcode table
STOR3    STA  (INDEXL)	;Write opcode to working memory location
         JSR  INCNDX   ;Increment working address pointer
         LDA  OPLO     ;Read operand low byte
         STA  (INDEXL);Write operand low byte to working address
         JSR  INCNDX   ;Increment working address pointer
         LDA  OPHI     ;Read operand high byte
STOR     STA  (INDEXL)	;Write operand high byte to working address
         JSR  INCNDX   ;Increment working address pointer
         BRA  JP_NWLIN ;Done STOR assembler handler, GOTO NEWLIN
;
;LDACC assembler handler:
LDACC    JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         CMP  #$23     ;GOTO NOTIMED IF modifier <> "#"
         BNE  NOTIMED
         JSR  CHEXIN2  ;ELSE, send modifier to terminal, request operand byte input from terminal
         BRA  LSTOR2   ;Write 2 byte instruction to working memory then GOTO NEWLIN
NOTIMED  INY           ;Increment opcode table index
STAIN    CMP  #$28     ;GOTO NOTIND IF modifier <> "("
         BNE  NOTIND
         JSR  CHOUT     ;ELSE, send modifier to terminal
         JSR  AHEXIN4  ;Request operand word input from terminal
         BCC  NOIND    ;GOTO NOIND IF < 3 digits were entered
         LDA  #$29     ;ELSE, send ")" to terminal
         JSR  CHOUT
         LDA  OCTAB,Y  ;Read indexed opcode from opcode table
         AND  #$0F     ;GOTO BFIXBR1 IF low digit of opcode = 2: not JMP ($nnnn) instruction
         CMP  #$02     ;This allows MMM ($nnnx), encodes as: MMM ($nn) 
         BEQ  BFIXBR1  ;unless it is a JMP ($nnnx) instruction
JP_LSTR3 BRA  LSTOR3   ;ELSE, write 3 byte instruction to working memory then GOTO NEWLIN
;
BFIXBR1  LDA  OCTAB,Y  ;Read indexed opcode byte from opcode table
         STA  (INDEXL)	;Write opcode to working memory location
         JSR  INCNDX   ;Increment working address pointer
         LDA  OPLO     ;READ operand byte
         STA  (INDEXL);Write operand byte to working address
         JSR  INCNDX   ;Increment working address pointer
JP_NWLIN JMP  NEWLIN   ;Done LDACC handler, GOTO NEWLIN
;
NOIND    INY           ;Increment opcode table index
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$29     ;GOTO INDX IF keystroke <> ")"
         BNE  INDX
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         JSR  COMY     ;Send ",Y" to terminal
DB_LSTR2 BRA  LSTOR2   ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
INDX     INY           ;Increment opcode table index
         JSR  COMX     ;Send ",X" to terminal
         LDA  #$29     ;Read ")": this will be sent to terminal by CSTOR2
         BRA  CSTOR2   ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
NOTIND   INY           ;Add 3 to opcode table index
         INY
         INY
         JSR  AHEXIN4  ;Request operand word input from terminal
         BCS  LDAABS   ;GOTO LDAABS IF > 2 digits were entered
         BRA  LDAZX    ;ELSE, GOTO LDAZX
LDAABS   INY           ;Add 2 to opcode table index
         INY
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO NOTIXY IF keystroke <> ","
         BNE  NOTIXY
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$59     ;GOTO LDIX IF keystroke <> "Y"
         BNE  LDIX
JP_CSTR3 JMP  CSTOR3   ;ELSE, Write 3 byte instruction to working memory then GOTO NEWLIN 
;
LDIX     INY           ;Increment opcode table index
         LDA  #$58     ;Read "X": this will be sent to terminal by CSTOR3
         BRA  JP_CSTR3 ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
NOTIXY   INY           ;Add 2 to opcode table index
         INY
DJ_LSTR3 BRA  JP_LSTR3   ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
BITS     JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         CMP  #$23     ;GOTO NOTA IF keystroke <> "#"
         BNE  NOTA
         JSR  CHEXIN2  ;ELSE, send modifier to terminal, request operand byte input from terminal
         BRA  DB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
SHRO     JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         CMP  #$41     ;GOTO NOTA IF keystroke <> "A"
         BNE  NOTA
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         LDA  OCTAB,Y  ;Read indexed opcode from opcode table
         JMP  STOR     ;Write 1 byte instruction to working memory then GOTO NEWLIN
;
NOTA     INY           ;Increment opcode table index
NEVERA   JSR  AHEXIN4  ;Request operand word input from terminal
         BCS  SHROAB   ;GOTO SHROAB IF > 2 digits were entered
LDAZX    JSR  CLKRD    ;ELSE, send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO SHROZP IF keystroke <> ","
         BNE  SHROZP
         JSR  COMX     ;ELSE, send ",X" to terminal
         BRA  DB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN         
;
SHROZP   INY           ;Increment opcode table index
         BRA  DB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
SHROAB   INY           ;Add 2 to opcode table index
         INY
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO SRAB IF keystroke <> ","
         BNE  SRAB
         JSR  COMX     ;ELSE, send ",X" to terminal
         BRA  DJ_LSTR3 ;write 3 byte instruction to working memory then GOTO NEWLIN
;
SRAB     INY           ;Increment opcode table index
         BRA  DJ_LSTR3   ;write 3 byte instruction to working memory then GOTO NEWLIN
;
LDXY     JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         CMP  #$23     ;GOTO LDNIM IF keystroke <> "#"
         BNE  LDNIM
         JSR  CHEXIN2  ;ELSE, send modifier to terminal, request operand byte input from terminal
         BRA  TB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
LDNIM    INY           ;Increment opcode table index
         JSR  AHEXIN4  ;Request operand word input from terminal
         BCS  LDAB     ;GOTO LDAB IF > 2 digits were entered
         JSR  CLKRD    ;ELSE, send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO LDZP IF keystroke <> ","
         BNE  LDZP
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         LDA  OCTAB,Y  ;Read indexed opcode from opcode table
         INY           ;Increment opcode table index
         JMP  CSTOR2   ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
LDZP     INY           ;Add 2 to opcode table index
         INY
TB_LSTR2 JMP  LSTOR2   ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
LDAB     INY           ;Add 3 to opcode table index
         INY
         INY
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO LDABS IF keystroke <> ","
         BNE  LDABS
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         LDA  OCTAB,Y  ;Read indexed CHARACTER from opcode table: this is an ASCII "Y" 
         JSR  CHOUT     ;Send character to terminal
         INY           ;Increment opcode table index
DB_LSTR3 JMP  LSTOR3   ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
LDABS    INY           ;Add 2 to opcode table index
         INY
         BRA  DB_LSTR3   ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
STXY     LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
         TAY
         JSR  SHEXIN4  ;Request word value input from terminal, returns with result in OPLO,OPHI
         BCS  STAB     ;GOTO STAB IF > 2 digits were entered
         JSR  CLKRD    ;ELSE, send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO STZP IF keystroke <> ","
         BNE  STZP
         JSR  CHOUT     ;ELSE, send keystroke to terminal
         LDA  OCTAB,Y  ;Read indexed CHARACTER from opcode table: this is an ASCII "X"
         JSR  CHOUT     ;Send character to terminal
         INY           ;Increment opcode table index
         BRA  TB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
STZP     INY           ;Add 2 to opcode table index
         INY
         BRA  TB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
STAB     INY           ;Add 3 to opcode table index
         INY
         INY
         BRA  DB_LSTR3   ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
TSRB     LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
         TAY
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         BRA  TSRBIN   ;GOTO TSRBIN
;
CPXY     JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         CMP  #$23     ;GOTO XYNOIM IF keystroke <> "#"
         BNE  XYNOIM
         JSR  CHEXIN2  ;ELSE, send modifier to terminal, request operand byte input from terminal
         BRA  TB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
XYNOIM   INY           ;Increment opcode table index
TSRBIN   JSR  AHEXIN4  ;Request operand word input from terminal
         BCS  CPXYAB   ;GOTO CPXYAB IF > 2 digits were entered
         BRA  TB_LSTR2 ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
CPXYAB   INY           ;Increment opcode table index
         BRA  DB_LSTR3   ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
JUMPS    JSR  SPCRD    ;Send 2 [SPACE] then "?" to terminal, request keystroke from terminal
         CMP  #$28     ;GOTO INDJ IF keystroke = "("
         BEQ  INDJ
         JSR  AHEXIN4  ;ELSE, request operand word input from terminal
         LDA  #$4C     ;Read JMP $nnnn JMP ABSOLUTE opcode
				 BRA	JP_STOR3	;short branch replacing JMP
;
INDJ     JSR  CHOUT     ;Send keystroke to terminal
         JSR  AHEXIN4  ;Request operand word input from terminal
         JSR  CLKRD    ;Send "?" to terminal, request keystroke from terminal
         CMP  #$2C     ;GOTO NOABINX IF keystroke <> ","
         BNE  NOABINX
         JSR  COMX     ;Send ",X" to terminal
         JSR  RBR      ;Send ")" to terminal
         LDA  #$7C     ;Read JMP ($nnnn,X) JMP INDIRECT PRE-INDEXED BY X opcode
				 BRA	JP_STOR3	;short branch replacing JMP
;
NOABINX  JSR  RBR      ;send ")" to terminal
         LDA  #$6C     ;Read JMP ($nnnn) JMP INDIRECT opcode
JP_STOR3 JMP  STOR3 	 ;Write 3 byte instruction to working memory then GOTO NEWLIN
;
JSUB     JSR  SHEXIN4  ;Request word value input from terminal, returns with result in OPLO,OPHI
         LDA  #$20     ;Read JSR $nnnn JSR ABSOLUTE opcode
BR_STOR3 BRA	JP_STOR3 ;short branch replacing JMP
;
RMB      JSR  BITSEL   ;Request bit number (0 to 7) input from terminal
         BRA  BITPOST  ;GOTO BITPOST
SMB      JSR  BITSEL   ;Request bit number (0 to 7) input from terminal
         CLC           ;Add $80 to bit selector
         ADC  #$80
BITPOST  ORA  OPTAB,Y  ;Logical OR with the indexed opcode pointer table
         STA  OPHI     ;Save opcode table pointer
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         JSR  AHEXIN2  ;Request operand byte input from terminal
         LDA  OPHI     ;Restore opcode table pointer
				 BRA	JP_STOR2	;Save a byte
;
STZ      LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
         TAY           ;Make this the OCTAB index (opcode table index)
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         JMP  NEVERA   ;GOTO NEVERA
;
REL      JSR  SHEXIN4   ;Request word value input from terminal, returns with result in OPLO,OPHI: target address
         CLC            ;Calculate base address: base address = working address + 2, 
         LDA  INDEXL     ; store result in COMLO,COMHI
         ADC  #$02
         STA  COMLO
         LDA  INDEXH
         ADC  #$00
         STA  COMHI 
         JSR  BROFFSET ;Calculate branch offset from base address to target address
         LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
JP_STOR2 JMP  STOR2    ;Write 2 byte instruction to working memory then GOTO NEWLIN
;
IMP      LDA  OPTAB,Y  ;Read indexed byte from OPTAB (opcode pointer table)
         JMP  STOR     ;Write 1 byte instruction to working memory then GOTO NEWLIN
;
STACC    JSR  LSPRD    ;Read opcode pointer and request opcode modifier keystroke
         JMP  STAIN    ;GOTO STAIN
;
BBR      JSR  BITSEL   ;Request bit number (0 to 7) input from terminal
         BRA  BBRS     ;GOTO BBRS
BBS      JSR  BITSEL   ;Request bit number (0 to 7) input from terminal
         CLC           ;Add $80 to bit selector: convert 0-7 to 8-F
         ADC  #$80
BBRS     ORA  OPTAB,Y  ;Logical OR with the indexed opcode pointer table
         PHA           ;Save opcode table pointer on STACK
         JSR  SPC2     ;Send 2 [SPACE] to terminal
         JSR  AHEXIN2  ;Request operand byte input from terminal
         LDA  OPLO     ;Save operand low byte on STACK: zero-page address 
         PHA
         JSR  SHEXIN4  ;Request word value input from terminal, returns with result in OPLO,OPHI: target address
         CLC           ;Calculate base address: base address = working address + 3, 
         LDA  INDEXL    ;store result in COMLO,COMHI 	
         ADC  #$03
         STA  COMLO
         LDA  INDEXH
         ADC  #$00
         STA  COMHI
         JSR  BROFFSET ;Calculate branch offset from base address to target address
         LDA  OPLO     ;Move branch offset to operand high byte position: branch offset
         STA  OPHI
         PLA           ;Restore operand low byte from STACK: zero-page address 
         STA  OPLO
         PLA           ;Restore opcode table pointer from STACK
				 BRA	BR_STOR3 ;Write 3 byte instruction to memory then goto NEWLIN         
;
;END OF ASSEMBLER CODE
;******************************************************************************
;START OF ASSEMBLER DATA
;
;Assembler/disassembler tables:
;
;Disassembler mnemonic pointer table. This is indexed by the instruction OPCODE value.
;The byte elements in this table point to the proper MNEMONIC STRING for the OPCODE being disassembled: 
MPTAB    .DB $03,$A2,$00,$00,$C6,$A2,$6C,$B7,$24,$A2,$6C,$00,$C6,$A2,$6C,$BD
         .DB $5D,$A2,$A2,$00,$C3,$A2,$6C,$B7,$06,$A2,$84,$00,$C3,$A2,$6C,$BD
         .DB $69,$96,$00,$00,$78,$96,$72,$B7,$2A,$96,$72,$00,$78,$96,$72,$BD
         .DB $57,$96,$96,$00,$78,$96,$72,$B7,$33,$96,$81,$00,$78,$96,$72,$BD
         .DB $2D,$9C,$00,$00,$00,$9C,$6F,$B7,$21,$9C,$6F,$00,$66,$9C,$6F,$BD
         .DB $60,$9C,$9C,$00,$00,$9C,$6F,$B7,$0C,$9C,$AE,$00,$00,$9C,$6F,$BD
         .DB $30,$93,$00,$00,$C9,$93,$75,$B7,$27,$93,$75,$00,$66,$93,$75,$BD
         .DB $63,$93,$93,$00,$C9,$93,$75,$B7,$39,$93,$B4,$00,$66,$93,$75,$BD
         .DB $CC,$A8,$00,$00,$90,$A8,$8D,$BA,$15,$78,$45,$00,$90,$A8,$8D,$C0
         .DB $4E,$A8,$A8,$00,$90,$A8,$8D,$BA,$4B,$A8,$48,$00,$C9,$A8,$C9,$C0
         .DB $8A,$9F,$87,$00,$8A,$9F,$87,$BA,$3F,$9F,$3C,$00,$8A,$9F,$87,$C0
         .DB $51,$9F,$9F,$00,$8A,$9F,$87,$BA,$0F,$9F,$42,$00,$8A,$9F,$87,$C0
         .DB $7E,$99,$00,$00,$7E,$99,$81,$BA,$1B,$99,$12,$00,$7E,$99,$81,$C0
         .DB $5A,$99,$99,$00,$00,$99,$81,$BA,$09,$99,$AB,$00,$00,$99,$81,$C0
         .DB $7B,$A5,$00,$00,$7B,$A5,$84,$BA,$18,$A5,$1E,$00,$7B,$A5,$84,$C0
         .DB $54,$A5,$A5,$00,$00,$A5,$84,$BA,$36,$A5,$B1,$00,$00,$A5,$84,$C0
;
;Disassembler handler pointer table. This is indexed by the instruction OPCODE value.
;The byte elements in this table point to the proper HANDLER for the OPCODE being disassembled:
HPTAB    .DB $00,$0C,$00,$00,$06,$06,$06,$1C,$00,$04,$02,$00,$10,$10,$10,$20
         .DB $18,$0E,$16,$00,$06,$08,$08,$1C,$00,$14,$02,$00,$10,$12,$12,$20
         .DB $10,$0C,$00,$00,$06,$06,$06,$1C,$00,$04,$02,$00,$10,$10,$10,$20
         .DB $18,$0E,$16,$00,$08,$08,$08,$1C,$00,$14,$02,$00,$12,$12,$12,$20
         .DB $00,$0C,$00,$00,$00,$06,$06,$1C,$00,$04,$02,$00,$10,$10,$10,$20
         .DB $18,$0E,$16,$00,$00,$08,$08,$1C,$00,$14,$00,$00,$00,$12,$12,$20
         .DB $00,$0C,$00,$00,$06,$06,$06,$1C,$00,$04,$02,$00,$16,$10,$10,$20
         .DB $18,$0E,$16,$00,$08,$08,$08,$1C,$00,$14,$00,$00,$1A,$12,$12,$20
         .DB $18,$0C,$00,$00,$06,$06,$06,$1E,$00,$04,$00,$00,$10,$10,$10,$22
         .DB $18,$0E,$16,$00,$08,$08,$0A,$1E,$00,$14,$00,$00,$10,$12,$12,$22
         .DB $04,$0C,$04,$00,$06,$06,$06,$1E,$00,$04,$00,$00,$10,$10,$10,$22
         .DB $18,$0E,$16,$00,$08,$08,$0A,$1E,$00,$14,$00,$00,$12,$12,$14,$22
         .DB $04,$0C,$00,$00,$06,$06,$06,$1E,$00,$04,$00,$00,$10,$10,$10,$22
         .DB $18,$0E,$16,$00,$00,$08,$08,$1E,$00,$14,$00,$00,$00,$12,$12,$22
         .DB $04,$0C,$00,$00,$06,$06,$06,$1E,$00,$04,$00,$00,$10,$10,$10,$22
         .DB $18,$0E,$16,$00,$00,$08,$08,$1E,$00,$14,$00,$00,$00,$12,$12,$22
;
;Disassembler handler table:
;   Handler address:   Handler address index: (referenced in table HPTAB)
HTAB     .DW SIN           ;$00
         .DW ACCC          ;$02        
         .DW IME           ;$04
         .DW ZEROABS       ;$06
         .DW DZX           ;$08
         .DW DZY           ;$0A
         .DW THX           ;$0C
         .DW THY           ;$0E
         .DW DABS          ;$10
         .DW DAX           ;$12
         .DW DAY           ;$14
         .DW ZPDIND        ;$16
         .DW RELATIVE      ;$18
         .DW INDABSX       ;$1A
         .DW DRMB          ;$1C
         .DW DSMB          ;$1E
         .DW DBBR          ;$20
         .DW DBBS          ;$22
;
;DMTAB: disassembler mnemonic table,
;MTAB: assembler mnemonic table:
;     mnemonic string:
DMTAB    .DB "***"
MTAB     .DB "BRK"
         .DB "CLC"
         .DB "CLD"
         .DB "CLI"
         .DB "CLV"
         .DB "DEX"
         .DB "DEY"
         .DB "INX"
         .DB "INY"
         .DB "NOP"
         .DB "PHA"
         .DB "PHP"
         .DB "PLA"
         .DB "PLP"
         .DB "RTI"
         .DB "RTS"
         .DB "SEC"
         .DB "SED"
         .DB "SEI"
         .DB "TAX"
         .DB "TAY"
         .DB "TSX"
         .DB "TXA"
         .DB "TXS"
         .DB "TYA"
         .DB "BCC"
         .DB "BCS"
         .DB "BEQ"
         .DB "BMI"
         .DB "BNE"
         .DB "BPL"
         .DB "BVC"
         .DB "BVS"
         .DB "JMP"
         .DB "JSR"
         .DB "ASL"
         .DB "LSR"
         .DB "ROL"
         .DB "ROR"
         .DB "BIT"
         .DB "CPX"
         .DB "CPY"
         .DB "DEC"
         .DB "INC"
         .DB "LDX"
         .DB "LDY"
         .DB "STX"
         .DB "STY"
         .DB "ADC"
         .DB "AND"
         .DB "CMP"
         .DB "EOR"
         .DB "LDA"
         .DB "ORA"
         .DB "SBC"
         .DB "STA"
         .DB "PHX"
         .DB "PHY"
         .DB "PLX"
         .DB "PLY"
         .DB "RMB"
         .DB "SMB"
         .DB "BBR"
         .DB "BBS"
         .DB "TRB"
         .DB "TSB"
         .DB "STZ"
         .DB "BRA"
;
;Assembler handler jump table:
JTAB     .DW $FFFF
         .DW IMP,IMP,IMP,IMP,IMP,IMP,IMP,IMP
         .DW IMP,IMP,IMP,IMP,IMP,IMP,IMP,IMP
         .DW IMP,IMP,IMP,IMP,IMP,IMP,IMP,IMP
         .DW IMP,REL,REL,REL,REL,REL,REL,REL
         .DW REL,JUMPS,JSUB,SHRO,SHRO,SHRO,SHRO,BITS
         .DW CPXY,CPXY,SHRO,SHRO,LDXY,LDXY,STXY,STXY
         .DW LDACC,LDACC,LDACC,LDACC,LDACC,LDACC,LDACC,STACC
         .DW IMP,IMP,IMP,IMP,RMB,SMB,BBR,BBS
         .DW TSRB,TSRB,STZ,REL
;
;Assembler opcode pointer table:
OPTAB    .DB $FF,$00,$18,$D8,$58,$B8,$CA,$88,$E8,$C8,$EA,$48,$08,$68,$28,$40
         .DB $60,$38,$F8,$78,$AA,$A8,$BA,$8A,$9A,$98,$90,$B0,$F0,$30,$D0,$10
         .DB $50,$70,$FF,$FF,$10,$15,$1A,$1F,$81,$00,$03,$06,$0B,$24,$2B,$32
         .DB $36,$3A,$43,$4C,$55,$5E,$67,$70,$79,$DA,$5A,$FA,$7A,$07,$07,$0F
         .DB $0F,$8A,$8C,$86,$80
;
;Assembler opcode table:
OCTAB    .DB $E0,$E4,$EC,$C0,$C4,$CC,$3A,$D6,$C6,$DE,$CE,$1A,$F6,$E6,$FE,$EE
         .DB $0A,$16,$06,$1E,$0E,$4A,$56,$46,$5E,$4E,$2A,$36,$26,$3E,$2E,$6A
         .DB $76,$66,$7E,$6E,$A2,$59,$B6,$A6,$59,$BE,$AE,$A0,$58,$B4,$A4,$58
         .DB $BC,$AC,$59,$96,$86,$8E,$58,$94,$84,$8C,$69,$72,$71,$61,$75,$65
         .DB $79,$7D,$6D,$29,$32,$31,$21,$35,$25,$39,$3D,$2D,$C9,$D2,$D1,$C1
         .DB $D5,$C5,$D9,$DD,$CD,$49,$52,$51,$41,$55,$45,$59,$5D,$4D,$A9,$B2
         .DB $B1,$A1,$B5,$A5,$B9,$BD,$AD,$09,$12,$11,$01,$15,$05,$19,$1D,$0D
         .DB $E9,$F2,$F1,$E1,$F5,$E5,$F9,$FD,$ED,$92,$91,$81,$95,$85,$99,$9D
         .DB $8D,$89,$34,$24,$3C,$2C,$74,$64,$9E,$9C,$14,$1C,$04,$0C
;
;Directive table:
DIRTAB   .DB "ABGILOPQRSTUWXY"
;
;Directive jump table
DJTAB    .DW ARG
         .DW ABYTE
         .DW AGO
         .DW KEYCONV
         .DW LIST
         .DW REORIG
         .DW PRG
         .DW AQUERY
         .DW PRSTAT
         .DW SRG
         .DW TEXT
         .DW RECODE
         .DW WORD
         .DW XRG
         .DW YRG
;
;END OF ASSEMBLER DATA
;******************************************************************************
;START OF MONITOR CODE
;
;***************
;* Subroutines *
;***************
;
;ASC2BN subroutine: Convert 2 ASCII HEX digits to a binary (byte) value.
;Enter: ACCUMULATOR = high digit, Y-REGISTER = low digit
;Returns: ACCUMULATOR = binary value 
ASC2BN		JSR	BINARY	;Convert high digit to 4-bit nibble
					ASL	A	;Shift to high nibble
					ASL	A
					ASL	A
					ASL	A
					STA	TEMP1	;Store it in temp area
					TYA	;Get Low digit
					JSR	BINARY	;Convert low digit to 4-bit nibble
					ORA	TEMP1	;OR in the high nibble
					RTS	;Return to caller
;
BINARY		SEC	;Clear BORROW
					SBC	#$30	;Subtract $30 from ASCII HEX digit
					CMP	#$0A	;GOTO BNOK IF result < $0A     
					BCC	BNOK
					SBC	#$07	;ELSE, subtract $07 from result
BNOK			RTS	;Done BINARY subroutine, RETURN
;
;ASCTODEC subroutine: convert ASCII DECIMAL digits to BCD
ASCTODEC	LDX	#$05	;Index for length of 5
ASCTODLP	STZ	DEC0AND1-1,X	;Zero out last pointer
					DEX	;Decrement index
					BNE	ASCTODLP	;Loop back till done
					LDX	BUFIDX	;Read number of digits entered: ASCII digit buffer index
					BEQ	A2DDONE	;GOTO A2DDONE IF BUFIDX = 0: no digits were entered
					LDY	#$05	;ELSE, Init BCD input buffer index: process up to 5 BCD bytes (10 digits)
ATODLOOP	JSR	A2DSUB	;Read ASCII digit then convert to BCD 
					STA	DPHANTOM,Y ;Write BCD byte to indexed buffer location (index always > 0)
					JSR	A2DSUB	;Read ASCII digit then convert to BCD 
					ASL	A	;Make this BCD digit the more significant in the BCD byte 	
					ASL	A
					ASL	A
					ASL	A         
					ORA	DPHANTOM,Y	;OR with the less significant digit  
					STA	DPHANTOM,Y ;Write BCD byte to indexed buffer location (index always > 0)
					DEY	;Decrement BCD input buffer index 
					BNE	ATODLOOP ;GOTO ATODLOOP IF buffer index <> 0: there is room to process another digit
A2DDONE		RTS	;ELSE, done ASCTODEC, RETURN
;
;Read indexed ASCII DECIMAL digit from text buffer then convert digit to 4 bit BCD
A2DSUB		DEX	;Decrement ASCII digit buffer index, if goes negative, was zero coming in
					BPL	A2DCONV
					PLA	;ELSE, pull return address from STACK
					PLA
					RTS	;Done ASCTODEC, RETURN
A2DCONV		LDA	INBUFF,X	;Read indexed ASCII DECIMAL digit 
					SEC	;Subtract ASCII "0" from ASCII DECIMAL digit: convert digit to BCD
					SBC	#$30
					RTS	;A2DSUB done, RETURN
;
;BN2ASC subroutine: Convert byte in ACCUMULATOR to two ASCII HEX digits.
;Returns: ACCUMULATOR = high digit, Y-REGISTER = low digit
BN2ASC		PHA	;Save A Reg on stack
					AND	#$0F	;Mask off high nibble
					JSR	ASCII	;Convert nibble to ASCII HEX digit
					TAY	;Move to Y Reg
					PLA	;Get character back from stack
					LSR	A	;Shift high nibble to lower 4 bits
					LSR	A
					LSR	A
					LSR	A
;
ASCII			CMP	#$0A	;GOTO ASOK IF nybble < $A
					BCC	ASOK
					CLC	;ELSE, clear CARRY
					ADC	#$07	;ADD $07
ASOK			ADC	#$30	;ADD $30
					RTS	;Done BN2ASC or ASCII subroutine, RETURN
;
;BCDTOHEX subroutine: convert a 1-10 digit BCD value to a 1-8 digit HEX value.
;Call with 10 digit (5 byte) DECIMAL value in DEC0AND1(MSB) through DEC8AND9(LSB).
;Returns with 8 digit (4 byte) HEX result in HEX0AND1(MSB) through HEX6AND7(LSB)
;DPHANTOM is a 16 bit address used to reference an 8 bit zero-page address.
;(BCDTOHEX needs LDA $hh,Y (an invalid instruction) so we use LDA $00hh,Y instead)
;This address is not written-to nor read-from in the BCDTOHEX subroutine.
;The address is the zero-page memory location immediatly below the DEC0AND1 variable
;BCD value input buffer:
;DEC0AND1 ;Two most significant BCD digits
;DEC2AND3
;DEC4AND5
;DEC6AND7
;DEC8AND9 ;Two least significant BCD digits
;HEX value output buffer (HEX accumulator):
;HEX0AND1 Two most significant HEX digits
;HEX2AND3
;HEX4AND5
;HEX6AND7 Two least significant HEX digits
BCDTOHEX	LDX	#$04	;Index for length of 4
BCDTOHLP	STZ	HEX0AND1-1,X	;Zero out last pointer
					DEX	;Decrement index
					BNE	BCDTOHLP	;Loop back till done
					LDY	#$05	;Initialize DECIMAL input buffer byte index: point to (address - 1) of LSB
					LDX	#$03	;Initialize multiplicand table index: point to LSB of lowest multiplicand
BCDLOOP		LDA	DPHANTOM,Y	;Read indexed byte from input buffer: Y REGISTER index always > 0 here
					PHA	;Save value on stack
					AND	#$0F	;Zero the high digit
					JSR	MULTPLI	;Multiply low digit
					INX	;Add 4 to multiplicand table index: point to LSB of next higher multiplicand
					INX
					INX
					INX
					PLA	;Get saved value back
					LSR	A	;Shift high digit to low digit, zero high digit
					LSR	A
					LSR	A
					LSR	A
					JSR	MULTPLI	;Multiply digit
					INX	;Add 4 to multiplicand table index: point to LSB of next higher multiplicand
					INX
					INX
					INX
					DEY	;Decrement DECIMAL input buffer byte index
					BNE	BCDLOOP	;LOOP back to BCDLOOP IF byte index <> 0: there are more bytes to process
BTADONE		RTS	;ELSE, done BCDTOHEX subroutine, RETURN
;Multiply indexed multiplicand by digit in ACCUMULATOR
;
MULTPLI		PHA	;Save A Reg on Stack
					PHY	;Save Y reg on Stack
					TAY	;Copy digit to Y REGISTER: multiplier loop counter
DMLTLOOP	CPY	#$00
					BNE	DDOADD	;GOTO DDOADD IF multiplier loop counter <> 0 
					PLY	;Restore Y Reg from Stack
					PLA	;Restore A Reg from Stack
HTDDONE		RTS	;Done MULTIPLI subroutine, RETURN
;Add indexed multiplicand to HEX accumulator (output buffer)
DDOADD		CLC
					LDA	DMULTAB,X	;Least significant byte of indexed multiplicand
					ADC	HEX6AND7	;Least significant byte of HEX accumulator
					STA	HEX6AND7
					LDA	DMULTAB-1,X
					ADC	HEX4AND5
					STA	HEX4AND5
					LDA	DMULTAB-2,X
					ADC	HEX2AND3
					STA	HEX2AND3
					LDA	DMULTAB-3,X	;Most significant byte of indexed multiplicand
					ADC	HEX0AND1	;Most significant byte of HEX accumulator
					STA	HEX0AND1
					DEY	;Decrement multiplier loop counter
					BCC	DMLTLOOP	;Branch back if no carry set, else drop to overflow, else overflow
OVERFLOW	LDA	#$2A	;Send "*" to terminal: indicate that an overflow has occured
					JSR	CHOUT
					BRA	DMLTLOOP	;LOOP back to DMLTLOOP
;
;[H] HEXTODEC command: Convert an entered 1-to-8 digit HEX value to
;a 1-to-10 digit BCD value then display DECIMAL result
HEXTODEC	LDA	#$11	;Send "HEX:$" to terminal
					JSR	PROMPT
					JSR	HEXIN8	;Request 0 to 8 digit HEX value from terminal then convert ASCII HEX digits to HEX
					LDA	BUFIDX	;GOTO HTDDONE IF BUXIDX = 0: no digits were entered
D2HDONE		BEQ	HTDDONE
					LDA	#$12	;Send "DEC:" to terminal
					JSR	PROMPT
					JSR	HEXTOBCD	;Convert 8 digit HEX value to a 10 digit BCD value
;
;BCDOUT subroutine: convert 10 BCD digits to ASCII DECIMAL digits then send result to terminal.
;Leading zeros are supressed in the displayed result.
;Call with 10 digit (5 byte) BCD value contained in variables DEC0AND1 through DEC8AND9:
;DEC0AND1 ($E5) Two most significant BCD digits
;DEC2AND3 ($E6)
;DEC4AND5 ($E7)
;DEC6AND7 ($E8)
;DEC8AND9 ($E9) Two least significant BCD digits
BCDOUT		LDX	#$00	;Initialize BCD output buffer index: point to MSB
					LDY	#$00	;Initialize leading zero flag: no non-zero digits have been processed
BCDOUTL		LDA	DEC0AND1,X	;Read indexed byte from BCD output buffer
					LSR	A	;Shift high digit to low digit, zero high digit
					LSR	A
					LSR	A
					LSR	A
					JSR	BCDTOASC	;Convert BCD digit to ASCII DECIMAL digit, send digit to terminal
					LDA	DEC0AND1,X	;Read indexed byte from BCD output buffer
					AND	#$0F	;Zero the high digit
					JSR	BCDTOASC	;Convert BCD digit to ASCII DECIMAL digit, send digit to terminal
					INX	;Increment BCD output buffer index
					CPX	#$05
					BNE	BCDOUTL	;LOOP back to BCDOUTL IF output buffer index <> 5
					CPY	#$00
					BNE	BTADONE	;ELSE, GOTO BCDOUTDN IF any non-zero digits were processed
					LDA	#$30	;ELSE, send "0" to terminal
					BRA	BRCHOUT	;Send digit to terminal
;
;BCDTOASC subroutine: 
;convert BCD digit to ASCII DECIMAL digit, send digit to terminal IF it's not a leading zero
BCDTOASC	BNE	NONZERO	;GOTO NONZERO IF BCD digit <> 0
					CPY	#$00	;ELSE, GOTO BTADONE IF no non-zero digits have been processed
					BEQ	BTADONE	;(supress output of leading zeros)
NONZERO		INY	;ELSE, indicate that a non-zero digit has been processed (Y REGISTER <> 0)
					CLC	;Add ASCII "0" to digit: convert BCD digit to ASCII DECIMAL digit
					ADC	#$30
BCDDONE		BRA	BRCHOUT	;Send converted digit to terminal
;
;PRASC subroutine: Send byte in ACCUMULATOR to terminal IF it is a printable ASCII character,
;ELSE, send "." to terminal. Printable ASCII byte values = $20 through $7E
;PERIOD subroutine: Send "." to terminal
PRASC			CMP	#$7F
					BCS	PERIOD	;GOTO PERIOD IF byte = OR > $7F
					CMP	#$20
					BCS	ASCOUT	;ELSE, GOTO ASCOUT IF byte = OR > $20
PERIOD		LDA	#$2E	;ELSE, load ACCUMULATOR with "."
ASCOUT		BRA	BRCHOUT	;Send byte in ACCUMULATOR to terminal then done PRASC subroutine, RETURN
;
;[J] DECTOHEX command: Convert an entered 1-to-10 digit DECIMAL value to
;a 1-to-8 digit HEX value then display HEX result
DECTOHEX	LDA	#$12	;Send "DEC:" to terminal
					JSR	PROMPT
					JSR	DECINPUT	;Request 0 to 10 digit decimal numeral input from terminal
					LDA	BUFIDX	;GOTO DONEDEC IF BUFIDX = 0: no digits were entered
					BEQ	D2HDONE	;exit
					LDA	#$11	;ELSE, send "HEX:" to terminal
					JSR	PROMPT
					JSR	ASCTODEC	;Convert ASCII digits to BCD
					JSR	BCDTOHEX	;Convert BCD digits to HEX
;
;HEXOUT subroutine: convert 8 HEX digits to ASCII HEX digits then send result to terminal.
;Leading zeros are supressed in the displayed result.
;Call with 8 digit (4 byte) HEX value contained in variables HEX0AND1 through HEX6AND7:
;HEX0AND1 Two most significant HEX digits
;HEX2AND3
;HEX4AND5
;HEX6AND7 Two least significant HEX digits
HEXOUT		LDX	#$00	;Initialize HEX output buffer index: point to MSB
					LDY	#$00	;Initialize leading zero flag: no non-zero digits have been processed
HEXOUTL		LDA	HEX0AND1,X	;Read indexed byte from HEX output buffer
					LSR	A	;Shift high digit to low digit, zero high digit
					LSR	A
					LSR	A
					LSR	A
					JSR	HEXTOASC	;Convert HEX digit to ASCII HEX digit, send digit to terminal
					LDA	HEX0AND1,X	;Read indexed byte from HEX output buffer
					AND	#$0F	;Zero the high digit
					JSR	HEXTOASC	;Convert HEX digit to ASCII HEX digit, send digit to terminal
					INX	;Increment HEX output buffer index
					CPX	#$04
					BNE	HEXOUTL	;LOOP back to HEXOUTL IF output buffer index <> 4 
					CPY	#$00
					BNE	H2ADONE	;ELSE, GOTO HEXOUTDN IF any non-zero digits were processed
					LDA	#$30	;ELSE, send "0" to terminal
					BRA	BRCHOUT	;Send converted digit to terminal
;
;HEXTOASC subroutine: 
;convert HEX digit to ASCII HEX digit then send digit to terminal IF it's not a leading zero
HEXTOASC	BNE	HNONZERO	;GOTO HNONZERO IF HEX digit <> 0
					CPY	#$00	;ELSE, GOTO HTADONE IF no non-zero digits have been processed 
					BEQ	H2ADONE	;(supress output of leading zeros)
HNONZERO	INY	;ELSE, indicate that a non-zero digit has been processed (Y REGISTER <> 0)
					PHA	;Save HEX digit on STACK
					SEC
					SBC	#$0A
					BCS	HEXDIGIT	;GOTO HEXDIGIT IF digit > 9
					PLA	;ELSE, restore digit from STACK
					ADC	#$30	;Add ASCII "0" to digit: convert $00 through $09 to ASCII "0" through "9"
					BRA	BRCHOUT	;Send converted digit to terminal
HEXDIGIT	CLC
					PLA	;Restore digit from STACK
					ADC	#$37	;Add ASCII "7" to digit: convert $0A through $0F to ASCII "A" through "F"
					BRA	BRCHOUT	;Send converted digit to terminal
;
;BSOUT subroutine: send [BACKSPACE] to terminal
BSOUT			LDA	#$08	;Send [BACKSPACE] to terminal
					JSR	CHOUT	;Send to console
					JSR	SPC	;Send space to clear out character
BSOUT2		LDA	#$08	;Send another backspace to return
BRCHOUT		JMP	CHOUT	;then done BSOUT subroutine, RETURN
;
BSOUT3T		JSR	BSOUT2	;Send a Backspace 3 times
BSOUT2T		JSR	BSOUT2	;Send a Backspace 2 times
					BRA	BSOUT2	;Send a Backspace and return
;
;SPC subroutines: Send [SPACE] to terminal 1,2 or 4 times
SPC4			JSR	SPC2	;Send 4 [SPACE] to terminal
SPC2			JSR	SPC	;Send 2 [SPACE] to terminal
SPC				PHA	;Save ACCUMULATOR
					LDA	#$20	;Send [SPACE] to terminal
					BRA	SENDIT	;Sendit out, borrowed routine
;
;SETUP subroutine: Request HEX address input from terminal
SETUP			JSR	CHOUT	;Send command keystroke to terminal
					JSR	SPC	;Send [SPACE] to terminal
;Request a 0-4 digit HEX address input from terminal
					JMP	HEXIN4	;result in variable INDEXL,INDEXH
;
;DOLLAR subroutine: Send "$" to terminal
;CROUT subroutines: Send CR,LF to terminal (1 or 2 times)
DOLLAR		PHA	;Save ACCUMULATOR on STACK
					LDA	#$24	;Send "$" to terminal
					BRA	SENDIT	;GOTO SENDIT
;Send CR,LF to terminal 2 times
CR2				JSR	CROUT	;Send CR,LF to terminal
;Send CR,LF to terminal 1 time
CROUT			PHA	;Save ACCUMULATOR
					LDA	#$0D	;Send [RETURN] to terminal
					JSR	CHOUT
					LDA	#$0A	;Send [LINEFEED] to terminal
SENDIT		JSR	CHOUT
					PLA	;Restore ACCUMULATOR from STACK
H2ADONE		RTS	;Done CROUT or DOLLAR subroutine, RETURN
;
;GLINE subroutine: Send a horizontal line to terminal
GLINE			LDX	#$4F
					LDA	#$7E	;Send "~" to terminal 79 times
GLINEL		JSR	CHOUT	;(note: CHOUT routine must preserve A reg contents)
					DEX
					BNE	GLINEL
					RTS	;Done GLINE subroutine, RETURN
;
;CHREG subroutine: Display HEX byte value in ACCUMULATOR, request HEX byte input from terminal
CHREG			JSR	PRBYTE	;Display HEX value of ACCUMULATOR
					JSR	SPC	;Send [SPACE] to terminal
;
;HEXIN subroutines:
;Request 1 to 8 ASCII HEX digits input from terminal,
;then convert digits into a binary value
;HEXIN2 - returns value in A reg and Y reg only (Y reg always 00)
;HEXIN4 - returns values in A reg, Y reg and INDEXL/INDEXH
;HEXIN8 - returns values only in HEX0AND1-HEX6AND7
;For all (1 to 8) digits REQUESTED, HEX0AND1-HEX6AND7 contains the output
;Variable SCNT will contain the number of digits entered
;New Hex input routines
HEXIN2		LDX	#$02	;Set for number of characters allowed
HEX24			JSR	DOLLAR	;Send "$" to console
					JSR	HEXINPUT	;Get hex input
					LDY	HEX4AND5	;Get High Byte
					LDA	HEX6AND7	;Get Low Byte
					RTS	;Return to caller
;					
HEXIN4		LDX	#$04	;Set for number of characters allowed
					JSR	HEX24	;Get the hex input
					STY	INDEXH	;Store to INDEXH
					STA	INDEXL	;Store to INDEXL					
					RTS	;Return to caller
;					
HEXIN8		LDX	#$08	;Set for number of characters allowed				
;
;HEXINPUT subroutine: request 1 to 8 digit HEX values input from terminal,
;then convert ASCII HEX to HEX
;Setup RDLINE subroutine parameters:
HEXINPUT	LDA	#$80	;Allow only valid ASCII HEX digits to be entered:
					STA	LOKOUT	;variable LOKOUT <> 0
					ASL	A	;Zero A reg (LDA #$00)
					LDY	#INBUFF	;Y-REGISTER = buffer address low byte
					JSR	RDLINE	;Request ASCII HEX digit(s) input from terminal
					STX	SCNT	;Save character count
					CPX	#$00	;Check for no input
					BEQ	HINEXIT	;Exit if no input
;Convert ASCII HEX digits to HEX
ASCTOHEX	STZ	HEX0AND1	; Two most significant HEX digits
					STZ	HEX2AND3
					STZ	HEX4AND5
					STZ	HEX6AND7	; Two least significant HEX digits
					LDY	#$04	;Initialize HEX input buffer index: process 4 bytes
ASCLOOP		STY	STMP	;Save HEX input buffer index
					LDA	INBUFF-1,X	;Read indexed ASCII HEX digit from RDLINE buffer
					TAY	;Copy digit to Y REGISTER: least significant digit
					LDA	#$30	;Make ACCUMULATOR = ASCII "0": MS digit 
					JSR	ASC2BN	;Convert ASCII digits to binary value
					LDY	STMP	;Read saved HEX input buffer index
					STA	HPHANTOM,Y	;Write byte to indexed HEX input buffer location
					DEX	;Decrement ASCII digit count
					BEQ	HINDONE	;GOTO HINDONE IF no ASCII digits are left to process
					LDY	#$30	;ELSE, make Y REGISTER = ASCII "0": LS digit
					LDA	INBUFF-1,X	;Read indexed ASCII HEX digit from RDLINE buffer: MS digit
					JSR	ASC2BN	;Convert ASCII digits to binary value
					LDY	STMP	;Read saved HEX input buffer index
					ORA	HPHANTOM,Y	;OR high digit with low digit
					STA	HPHANTOM,Y	;Write byte to indexed HEX input buffer location
					DEX	;Decrement ASCII digit count
					BEQ	HINDONE	;GOTO HINDONE IF no ASCII digits left to process
					DEY	;ELSE, decrement HEX input buffer index
					BNE	ASCLOOP	;LOOP back to ASCLOOP IF HEX input buffer is full
HINDONE		LDX	SCNT	;Get entered count before exit
HINEXIT		RTS	;ELSE, Done HEXINPUT subroutine, RETURN
;
;HEXTOBCD subroutine: convert a 1-8 digit HEX value to a 1-10 digit BCD value.
;Call with 8 digit (4 byte) HEX value in HEX0AND1(MSB) through HEX6AND7(LSB).
;Returns with 10 digit (5 byte) BCD result in DEC0AND1(MSB) through DEC8AND9(LSB)
;HPHANTOM is a 16 bit address used to reference an 8 bit zero-page address.
;(HEXTOBCD needs LDA $hh,Y (an invalid instruction) so we use LDA $00hh,Y instead)
;This address is not written-to nor read-from in the HEXTOBCD subroutine.
;The address is the zero-page memory location immediatly below the HEX0AND1 variable
;HEX value input buffer:
;HEX0AND1 Two most significant HEX digits
;HEX2AND3
;HEX4AND5
;HEX6AND7 Two least significant HEX digits
;BCD value output buffer (BCD accumulator):
;DEC0AND1 ;Two most significant BCD digits
;DEC2AND3
;DEC4AND5
;DEC6AND7
;DEC8AND9 ;Two least significant BCD digits
HEXTOBCD	LDX	#$05	;Index for length of 5
HEXTOBLP	STZ	DEC0AND1-1,X	;Zero out last pointer
					DEX	;Decrement index
					BNE	HEXTOBLP	;Loop back till done
					LDY	#$04	;Initialize HEX input buffer byte index: point to address minus 1 of LSB
					LDX	#$04	;Initialize multiplicand table index: point to LSB of lowest multiplicand
DECLOOP		LDA	HPHANTOM,Y	;Read indexed byte from input buffer: Y REGISTER index always > 0 here
					PHA	;Save value to stack
					AND	#$0F	;Zero the high digit
					JSR	MULTIPLY	;Multiply low digit
					INX	;Add 5 to multiplicand table index: point to LSB of next higher multiplicand
					INX
					INX
					INX
					INX
					PLA	;Get saved value from stack
					LSR	A	;Shift high digit to low digit, zero high digit
					LSR	A
					LSR	A
					LSR	A
					JSR	MULTIPLY	;Multiply digit
					INX	;Add 5 to multiplicand table index: point to LSB of next higher multiplicand
					INX
					INX
					INX
					INX
					DEY	;Decrement HEX input buffer byte index
					BNE	DECLOOP	;LOOP back to DECLOOP IF byte index <> 0: there are more bytes to process
					RTS	; ELSE, done HEXTOBCD subroutine, RETURN
;Multiply indexed multiplicand by digit in ACCUMULATOR
MULTIPLY	PHA	;Save A Reg on Stack
					PHY	;Save Y reg on Stack
					SED	;Switch processor to BCD arithmatic mode
					TAY	;Copy digit to Y REGISTER: multiplier loop counter
HMLTLOOP	CPY	#$00
					BNE	HDOADD	;GOTO HDOADD IF multiplier loop counter <> 0
					CLD	;ELSE, switch processor to BINARY arithmatic mode
					PLY	;Restore Y Reg from Stack
					PLA	;Restore A Reg from Stack
					RTS	;Done MULTIPLY subroutine, RETURN
;Add indexed multiplicand to BCD accumulator (output buffer)
HDOADD		CLC
					LDA	HMULTAB,X	;Least significant byte of indexed multiplicand
					ADC	DEC8AND9	;Least significant byte of BCD accumulator
					STA	DEC8AND9
					LDA	HMULTAB-1,X
					ADC	DEC6AND7
					STA	DEC6AND7
					LDA	HMULTAB-2,X
					ADC	DEC4AND5
					STA	DEC4AND5
					LDA	HMULTAB-3,X
					ADC	DEC2AND3
					STA	DEC2AND3
					LDA	HMULTAB-4,X	;Most significant byte of indexed multiplicand
					ADC	DEC0AND1	;Most significant byte of BCD accumulator
					STA	DEC0AND1
					DEY	;Decrement multiplier loop counter
					BRA	HMLTLOOP	;LOOP back to HMLTLOOP
;
;[D] HEX DUMP command: Display in HEX the contents of 256 consecutive memory addresses
MDUMP			JSR	SETUP	;Request HEX address input from terminal
					LDA	#$00	;Select HEX dump mode
					BRA	MEMDMP	;Go perform memory dump then done MDUMP command, RETURN
;
;[T] TEXT DUMP command: Display in ASCII the contents of 256 consecutive memory addresses
ADUMP			JSR	SETUP	;Request HEX address input from terminal
					LDA	#$01	;Select ASCII dump mode
;
;MEMDMP subroutine: Send a formatted ASCII or HEX memory dump to terminal
MEMDMP		STA	TEMP3	;Store dump command type: 0 = HEX dump, non-0 = ASCII dump
					JSR	DMPGR	;Send address offsets to terminal 
					JSR	CROUT	;Send CR,LF to terminal
					JSR	GLINE	;Send horizontal line to terminal
					JSR	CROUT	;Send CR,LF to terminal
					LDA	SCNT	;GOTO NEWADR IF an address was entered: SCNT <> 0
					BNE	DLINE	;Branch if new address entered
					LDA	TEMP1L	;ELSE, point to next consecutive memory page
					STA	INDEXL	;address saved during last memory dump
					LDA	TEMP1H
					STA	INDEXH
DLINE			JSR	SPC4	;Send 4 [SPACE] to terminal
					JSR	DOLLAR	;Send "$" to terminal
					JSR	PRINDX	;Send line base address to terminal
					JSR	SPC4	;Send 4 [SPACE] to terminal
					LDY	#$00	;Initialize line byte counter
					STY	IDY
GETBYT		LDA	(INDEXL),Y	;Read indexed byte
					LDX	TEMP3	;GOTO DUMPH IF TEMP3 = 0: HEX value output was requested
					BEQ	DUMPH
					JSR	PRASC	;ELSE, Display byte as a printable ASCII character, send "." IF not printable
					JSR	SPC	;Send [SPACE] to terminal
					BRA	DUMPA	;GOTO DUMPA
DUMPH			JSR	PRBYTE	;Display byte as a HEX value
DUMPA			JSR	SPC2	;Send 2 [SPACE] to terminal
					INC	IDY	;Increment line byte counter
					LDY	IDY
					CPY	#$10
					BNE	GETBYT	;LOOP back to GETBYT IF < $10 bytes have been displayed
					JSR	CROUT	;ELSE, send CR,LF to terminal
					CLC	;Add $10 to line base address, save result in
					LDA	INDEXL	;INDEXL,INDEXH and TEMP1L,TEMP1H
					ADC	#$10
					STA	INDEXL
					STA	TEMP1L
					BCC	ENDUMP	;GOTO ENDUMP IF low byte ADD did not produce a CARRY
					INC	INDEXH	;ELSE, increment high byte
					LDA	INDEXH
					STA	TEMP1H
ENDUMP		INC	IDX	;Increment line counter
					LDX	IDX
					CPX	#$10	;LOOP back to DLINE IF < $10 lines have been displayed
					BNE	DLINE
XITDMP		JSR	GLINE	;ELSE, Send horizontal line to terminal
;DMPGR subroutine: Send address offsets to terminal
DMPGR			JSR	CROUT
					JSR	SPC2	;Send 2 [SPACE] to terminal
					JSR	SPC	;Send single space (total of 3)
					LDA	#$01	;Send "addr:" to terminal
					JSR	PROMPT
					JSR	SPC4	;Send 4 [SPACE] to terminal
					LDX	#$00	;Initialize line counter
					STX	IDX
MDLOOP		TXA	;Send "00" thru "0F", separated by 2 [SPACE], to terminal
					JSR	PRBYTE
					JSR	SPC2
					INX
					CPX	#$10
					BNE	MDLOOP
					RTS	;Done DMPGR or MEMDMP subroutine, RETURN
;
;PRBYTE subroutine: Send 2 ASCII HEX digits to terminal which represent value in ACCUMULATOR
PRBYTE		PHA	;Save A Reg on Stack
					PHY	;Save Y reg on Stack
					JSR	BN2ASC	;Convert byte in ACCUMULATOR to 2 ASCII HEX digits (Areg / Yreg)
					JSR	CHOUT	;Send most significant HEX digit to terminal
					TYA	;Xfer least significant byte to A reg
					JSR	CHOUT	;Send least significant HEX digit to terminal
					PLY	;Restore Y Reg from Stack
					PLA	;Restore A Reg from Stack
					RTS	;Done PRBYTE subroutine, RETURN
;
;PRINDX subroutine: Send 4 ASCII HEX digits to terminal which represent value in
;16 bit variable INDEXL,INDEXH
PRINDX		PHA	;Save ACCUMULATOR
					LDA	INDEXH	;Display INDEX high byte
					JSR	PRBYTE
					LDA	INDEXL	;Display INDEX low byte
					JSR	PRBYTE
					PLA	;Restore ACCUMULATOR
					RTS	;Done PRINDX subroutine, RETURN
;
;DECINDEX subroutine: decrement 16 bit system variable INDEXL,INDEXH
DECINDEX	SEC
					LDA	INDEXL
					SBC	#$01
					STA	INDEXL
					LDA	INDEXH
					SBC	#$00
					STA	INDEXH
					RTS	;Done DECINDEX subroutine, RETURN
;
;INCINDEX subroutine: increment 16 bit system variable INDEXL,INDEXH
INCINDEX	CLC
					LDA	INDEXL
					ADC	#$01
					STA	INDEXL
					LDA	INDEXH
					ADC	#$00
					STA	INDEXH
					RTS	;Done INCINDEX subroutine, RETURN
;
;RDCHAR subroutine: Wait for a keystroke then clear bit 7 of keystroke value.
;IF keystroke is a lower-case alphabetical, convert it to upper-case
RDCHAR		JSR	CHIN	;Request keystroke input from terminal
					AND	#$7F	;Clear bit 7 of keystroke value
					CMP	#$61
					BCC	AOK	;GOTO AOK IF keystroke value < $61: a control code, upper-case alpha or numeral
					SEC	;ELSE, subtract $20: convert to upper-case
					SBC	#$20
AOK				RTS	;Done RDCHAR subroutine, RETURN
;
;DECINPUT subroutine: request 1 to 10 DECIMAL digits from terminal. Result is
;stored in zero-page address INBUFF through (INBUFF + $0A)  
;Setup RDLINE subroutine parameters:
DECINPUT	LDA	#$FF	;Allow only valid ASCII DECIMAL digits to be entered:
					STA	LOKOUT	;variable LOKOUT = $FF
					LDY	#INBUFF	;Y-REGISTER = buffer address low byte
					INC	A	;LDA #$00 ;-) - saves a byte
					LDX	#$0A	;X-REGISTER = maximum number of digits allowed
;
;The following subroutine (RDLINE) is derivative of published material:
;(pp. 418-424)
;"6502 assembly language subroutines"
;By Lance A. Leventhal, Winthrope Saville
;copyright 1982 by McGraw-Hill
;ISBN: 0-931988-59-4
;RDLINE subroutine: Setup a keystroke input buffer then store keystrokes in buffer
;until [RETURN] key it struck. Lower-case alphabeticals are converted to upper-case.
;Call with:
;ACCUMULATOR = buffer address high byte
;Y REGISTER  = buffer address low byte
;X REGISTER  = buffer length
;IF variable LOKOUT = $00 then allow all keystrokes.
;IF variable LOKOUT = $FF then allow only ASCII DECIMAL numeral input: 0123456789
;IF variable LOKOUT = $01 through $FE then allow only valid ASCII HEX numeral input: (0-9,A-F)
;[BACKSPACE] key removes keystrokes from buffer.
;[ESCAPE] key aborts RDLINE then re-enters monitor. 
RDLINE		STA	BUFADRH	;Store buffer address high byte
					STY	BUFADRL	;Store buffer address low byte
					STX	BUFLEN	;Store buffer length   
					STZ	BUFIDX	;Zero buffer index
RDLOOP		JSR	RDCHAR	;Get keystroke input from terminal, convert lower-case to upper-case
					CMP	#$1B	;Check for ESC key
					BNE	NOTESC ;GOTO NOTESC IF keystroke <> [ESCAPE]
					JMP	(WRMMNVEC0)	;ELSE, abort RDLINE, GOTO NMON: re-enter monitor
NOTESC		CMP	#$0D	;GOTO EXITRD IF keystroke = [RETURN]
					BEQ	EXITRD
					CMP	#$08	;ELSE, GOTO BACK IF keystroke = [BACKSPACE]
					BEQ	BACK
					LDX	LOKOUT	;ELSE, GOTO FULTST IF variable LOKOUT = $00: keystroke filter is disabled 
					BEQ	FULTST
					CMP	#$30	;ELSE, filter enabled, GOTO INERR IF keystroke value < $30: value < ASCII "0"
					BCC	INERR
					CMP	#$47	;ELSE, GOTO INERR IF keystroke = OR > $47: value = OR > ASCII "G" ("F" + 1)
					BCS	INERR
					CMP	#$41	;ELSE, GOTO DECONLY IF keystroke = OR > $41: value = OR > ASCII "A"
					BCC	DECTEST	;ELSE, GOTO DECTEST: keystroke < $41: value < ASCII "A"
DECONLY		CPX	#$FF	;GOTO FULTST IF LOKOUT variable <> $FF: ASCII DECIMAL digit filter disabled
					BNE	FULTST
DECTEST		CMP	#$3A	;ELSE, DECIMAL filter enabled, GOTO INERR IF keystroke = OR > $3A:
					BCS	INERR	;value = OR > ASCII ":" ("9" + 1)
FULTST		LDY	BUFIDX	;ELSE, GOTO STRCH IF BUFIDX <> BUFLEN: buffer is not full
					CPY	BUFLEN
					BCC	STRCH
INERR			JSR	BEEP	;ELSE, Send [BELL] to terminal
					BRA	RDLOOP	;LOOP back to RDLOOP: always branch
STRCH			STA	(BUFADRL),Y	;Store keystroke in buffer
					JSR	CHOUT	;Send keystroke to terminal
					INC	BUFIDX	;Increment buffer index
					BRA	RDLOOP	;LOOP back to RDLOOP: always branch
EXITRD		LDX	BUFIDX	;Copy keystroke count to X-REGISTER
					RTS	;Done RDLINE subroutine, RETURN
;Perform a destructive [BACKSPACE]
BACK			LDA	BUFIDX	;GOTO BSERROR IF buffer is empty
					BEQ	INERR
					DEC	BUFIDX	;ELSE, decrement buffer index
					JSR	BSOUT	;Send [BACKSPACE] to terminal
					BRA	RDLOOP	;LOOP back to RDLOOP: always branch
;
CONTINUE	LDA	#$00	;Send CR,LF, cont? (Y/N) to terminal
					JSR	PROMPT
TRY_AGN		JSR	RDCHAR	;Get keystroke from terminal
					CMP	#$59	;Enter key?
					BEQ	DOCONT	;if yes, continue/exit
					CMP	#$4E	;if no, quit/exit
					BEQ	DONTCNT	;Return if not ESC
					JSR	BEEP	;Send BEEP to console
					BRA	TRY_AGN	;Loop back, try again
DONTCNT		PLA	;Else remove return address
					PLA	;and discard, then return
DOCONT		RTS	;Return
;					
;******************************
;* Monitor command processors *
;******************************
;
;[(] INIMACRO command: Initialize keystroke input buffer: Fill buffer with $00,
;initializes buffer head/tail pointers and resets buffer count to zero. This erases
;all previous monitor command keystrokes from the keystroke input buffer in
; preparation for entering a monitor command macro.
INIMACRO	LDA	#$02	;Make memory fill start address = $0200
					STA	TGTH	;Store High byte start pointer
					STZ	TGTL	;Zero Low byte start pointer
					STZ	LENH	;Zero high byte pointer
					LDA	#$80	;Set length = $0080
					STA	LENL	;Store in low byte pointer
;
					STZ	IHEAD	;Reset buffer head to zero
					STZ	ITAIL	;Reset buffer tail to zero
					STZ	ICNT	;Zero input count
					ASL	A	;Shift left (zeros A reg)
					BRA	USERFILL	;Perform buffer fill then done INIMACRO command, RETURN
;
;[)] RUNMACRO command: Run monitor command macro. This will indicate that there
;are 128 keystrokes in the keystroke input buffer. The monitor will process these
;as if they were received from the terminal (typed-in by the user). Because the
;last keystroke stored in the keystroke buffer was ")", this will loop continuously.
;Use [BREAK] to exit loop  
RUNMACRO	LDA	#$7F	;Set keystroke buffer tail pointer to $7F
					STA	ITAIL	;Push tail pointer to end
					INC	A	;Increment to $80 for buffer count (full)
					STA	ICNT	;Make count show as full
					STZ	IHEAD	;Reset buffer head to zero
RET				RTS	;Done RUNMACRO command, RETURN
;
;[E] Examine/Edit command: Display in HEX then change the contents of a specified memory address
CHANGE		JSR	SETUP	;Request HEX address input from terminal
					JSR	SPC2	;Send 2 spaces
CHANGEL		LDA	(INDEXL)	;Read specified address
					JSR	PRBYTE	;Display HEX value read
					JSR	BSOUT3T ;Send 3 Backspaces
;Request a HEX byte input from terminal
					JSR	HEXIN2	; result in ACCUMULATOR, X-reg and variable SCNT = # digits entered
					LDY	SCNT	;Exit CHANGE command IF no digits were entered
					BEQ	RET	;Exit to upper RTS
					STA	(INDEXL)	;Else, store entered value at current Index pointer
					CMP	(INDEXL)	;GOTO CHOK IF stored value matches ACCUMULATOR
					BEQ	CHOK
					LDA	#$3C	;ELSE, Send "<" to terminal
					JSR	CHOUT
					LDA	#$3F	;Send "?" to terminal
					JSR	CHOUT
CHOK			INC	INDEXL	;Increment INDEX address
					BNE	PRNXT
					INC	INDEXH
PRNXT			JSR	SPC2	;Send 2 [SPACE] to terminal
					BRA	CHANGEL	;LOOP back to CHANGEL: continue CHANGE command
;
;[F] MFILL command: Fill a specified memory range with a specified value
MFILL			JSR	CHOUT	;Print command character (F)
					LDA	#$01	;Send " addr: " to terminal
					JSR	PROMPT
					JSR	HEXIN4	;4 digit HEX input, result in variable Areg/INDEXL,Yreg/INDEXH
					LDX	SCNT	;GOTO DUNFILL IF no digits were entered
					BEQ	DONEFILL
					STA	TGTL	;A reg contains low address (INDEXL)
					STY	TGTH	;Y reg contains high address (INDEXH)
					LDA	#$02	;Send CR,LF, "length: " to terminal
					JSR	PROMPT
					JSR	HEXIN4	;4 digit HEX input, result in variable Areg/INDEXL,Yreg/INDEXH
					LDX	SCNT	;GOTO DUNFILL IF no digits were entered
					BEQ	DONEFILL
					STA	LENL	;Store Length, low byte
					STY	LENH	;High byte also
					LDA	#$03	;ELSE, send CR,LF, "value: " to terminal
					JSR	PROMPT
					JSR	HEXIN2	;2 digit HEX input, result in ACCUMULATOR
					LDX	SCNT	;GOTO DUNFILL IF no digits were entered
					BEQ	DONEFILL
					STA	TEMP3	;Save fill value
					JSR	CONTINUE	;Handle continue prompt
					LDA	TEMP3	;Get fill value back
USERFILL	LDX	LENH	;Copy INDEXH to X REGISTER: X = length parameter page counter
					BEQ	FILEFT	;GOTO FILEFT IF page counter = $00
					LDY	#$00	; ELSE, initialize page byte address index
PGFILL		STA	(TGTL),Y	;Store fill value at indexed current page address
					INY	;Increment page byte address index 
					BNE	PGFILL	;LOOP back to PGFILL IF page byte address index <> $00
					INC	TGTH	;ELSE, Increment page address high byte 
					DEX	;Decrement page counter
					BNE	PGFILL	;LOOP back to PGFILL IF page counter <> $00 
FILEFT		LDX	LENL	;ELSE, copy INDEXL to X REGISTER: X = length parameter byte counter
					BEQ	DONEFILL	;GOTO DONEFILL IF byte counter = $00
					LDY	#$00	;ELSE, initialize page byte address index
FILAST		STA	(TGTL),Y	;Store fill value at indexed current page address
					INY	;Increment page byte address index
					DEX	;Decrement byte counter
					BNE	FILAST	;LOOP back to FILAST IF byte counter <> $00
DONEFILL	RTS	;ELSE, done MFILL command, RETURN
;
;[G] GO command: Begin executing program code at a specified address
GO				JSR	SETUP	;Request HEX address input from terminal (Areg/Yreg contains 16-bit value)
CNTLUGO		STA	COMLO	;address pointer low byte
					STY	COMHI	;hi byte
					TSX	;Save the monitor's STACK POINTER in memory
					STX	POINTER
;Preload all 65C02 MPU registers from monitor's preset/result variables
					LDX	SREG	;Load STACK POINTER preset
					TXS
					LDA	PREG	;Load PROCESSOR STATUS REGISTER preset
					PHA
					LDA	ACCUM	;Load ACCUMULATOR preset
					LDX	XREG	;Load X-REGISTER preset
					LDY	YREG	;Load Y-REGISTER preset
					PLP
;Call user program code as a subroutine
					JSR	DOCOM
;Store all 65C02 MPU registers to monitor's preset/result variables: store results
					PHP
					STA	ACCUM	;Store ACCUMULATOR result
					STX	XREG	;Store X-REGISTER result
					STY	YREG	;Store Y-REGISTER result
					PLA
					STA	PREG	;Store PROCESSOR STATUS REGISTER result
					TSX
					STX	SREG	;Store STACK POINTER result
					LDX	POINTER	;Restore the monitor's STACK POINTER
					TXS
					CLD	;Clear BCD mode in case of sloppy user code ;-)
					RTS	;Done GO command, RETURN
DOCOM			JMP	(COMLO)	;Go process command then RETURN
;
;[L] LOCATE TEXT STRING command: search memory for an entered text string.
;Memory range scanned is $0800 through $FFFF (specified in SENGINE subroutine)
SRCHTXT		LDA	#$06	;Send " find " to terminal
					JSR	PROMPT
					LDA	#$07	;Send " text:" to terminal
					JSR	PROMPT
;STXTSTR subroutine: request 1 - 16 character text string from terminal, followed by [RETURN].
;[ESCAPE] aborts, [BACKSPACE] erases last keystroke. String will be stored in
;16 byte buffer beginning at address SRCHBUFF. Y REGISTER holds number of characters in buffer
;This is used by monitor text/byte string search commands 
STXTSTR		LDY	#$00	;Initialize index/byte counter
STLOOP		JSR	CHIN	;Request keystroke input from terminal
					CMP	#$0D	;GOTO STBR1 IF keystroke = [RETURN]
					BEQ	STBR1
					CMP	#$1B	;ELSE, GOTO STBR2 IF keystroke <> [ESCAPE]
					BNE	STBR2
					LDY	#$00	;ELSE, indicate that there are no keystrokes to process
STBR1			BRA	SRCHRDY	;RTS Done STXTSTR subroutine, RETURN
STBR2			CMP	#$08	;GOTO STBR3 IF keystroke <> [BACKSPACE]
					BNE	STBR3
					TYA	;ELSE, LOOP back to STLOOP IF buffer is empty
					BEQ	STLOOP
					JSR	BSOUT	;ELSE, send [BACKSPACE] to terminal
					DEY	;Decrement index/byte counter
					BRA	STLOOP	;LOOP back to STLOOP
STBR3			STA	SRCHBUFF,Y	;Store character in indexed buffer location
					JSR	CHOUT	;Send character to terminal
					INY	;Increment index/byte counter
					CPY	#$10	;LOOP back to STLOOP IF index/byte counter < $10
					BNE	STLOOP
					BRA	SRCHRDY	;GOTO SRCHRDY (part of SRCHBYT command)
;
;[K] LOCATE BYTE STRING command: search memory for an entered byte string.
;Memory range scanned is $0800 through $FFFF (specified in SENGINE subroutine)
;(SRCHTXT [L] command uses this, enters at SRCHRDY)
SRCHBYT		LDA	#$06	;Send "Find " to terminal
					JSR	PROMPT
					LDA	#$08	;Send "bin:" to terminal
					JSR	PROMPT
;SBYTSTR subroutine: request 0 - 16 byte string from terminal, each byte followed by [RETURN].
;[ESCAPE] aborts. String will be stored in 16 byte buffer beginning at address SRCHBUFF.
;Y REGISTER holds number of bytes in buffer. This is used by monitor text/byte string
;search commands
SBYTSTR		LDY	#$00	;Initialize index/byte counter
SBLOOP		STY	IDY	;Save index/byte counter 
					JSR	HEXIN2	;Request 2 HEX digit input from terminal (byte value)
					JSR	SPC	;Send 1 [SPACE] to terminal
					LDY	IDY	;Restore index/byte counter
					LDX	SCNT	;Get # of characters entered 
					BEQ	SRCHRDY ;Branch if no characters
					STA	SRCHBUFF,Y ;ELSE, Store byte in indexed buffer location
					INY	;Increment index/byte counter
					CPY	#$10	;LOOP back to SBLOOP IF index/byte counter < $10
					BNE	SBLOOP
;
SRCHRDY		STY	IDY	;Save input character count
					CPY	#$00	;Check buffer count
					BEQ	SINCEXT	;Exit if no bytes in buffer
					LDA	#$0C	;ELSE, send "Searching.." to terminal
					JSR	PROMPT	Send to console
;
;SENGINE subroutine: Scan memory range $0800 through $FFFF for exact match to string
;contained in buffer SRCHBUFF (1 to 16 bytes/characters). Display address of first
;byte/character of each match found until the end of memory is reached.
;This is used by monitor text/byte string search commands
;
SENGINE		LDA	#$08	;Initialize memory address pointer to $0800: skip over $0000 through $07FF
					STA	INDEXH	;Store high byte
					STZ	INDEXL ;Zero low byte
SENGBR2		LDX	#$00	;Initialize buffer index: point to first byte/character in buffer
SENGBR3		LDA	(INDEXL)	;Read current memory location
					CMP	SRCHBUFF,X	;GOTO SENGBR1 IF memory matches indexed byte/character in buffer
					BEQ	SENGBR1
					LDX	#$00	;ELSE, initialize buffer index: point to first byte/character in string
					LDA	(INDEXL)	;Read current memory location
					CMP	SRCHBUFF,X	;GOTO SENGBR2 IF memory matches indexed byte/character in buffer
					BEQ	SENGBR2
					JSR	SINCPTR	;ELSE, increment memory address pointer, test for end of memory
					BRA	SENGBR2	;LOOP back to SENGBR2
SENGBR1		JSR	SINCPTR	;Increment memory address pointer, test for end of memory
					INX	;Increment buffer index
					CPX	IDY	;LOOP back to SENGBR3 IF buffer index <> memory index
					BNE	SENGBR3
					SEC	;ELSE, subtract buffer index from memory address pointer:
					LDA	INDEXL	;(point to first byte of matching string found in memory)
					SBC	IDY
					STA	INDEXL
					LDA	INDEXH
					SBC	#$00
					STA	INDEXH
					LDA	#$09	;Send "found" to terminal
					JSR	PROMPT
					LDA	#$0B	;Send ":$" to terminal
					JSR	PROMPT
					LDA	INDEXH	;Display address of matching string
					JSR	PRBYTE
					LDA	INDEXL
					JSR	PRBYTE
					LDA	#$0D	;Send "(n)ext? " to terminal
					JSR	PROMPT
					JSR	CHIN	;Request a keystroke from terminal
					AND	#$DF	;Convert lower case Alpha. to upper case
					CMP	#$4E	;GOTO DUNSINC IF keystroke <> "N"
					BNE	SINCEXT
					JSR	SINCPTR	;ELSE, increment memory address pointer, test for end of memory
					BRA	SENGBR2	;LOOP back to SENGBR2
;
;Increment memory address pointer. If pointer high byte = 00 (end of searchable ROM memory),
;send "not found" to terminal then return to monitor 
SINCPTR		JSR	INCINDEX	;Increment memory address pointer  
					CMP	#$00	;GOTO DUNSINC IF memory address pointer high byte <> 00
					BNE	SINCEXT	;Else. exit
					LDA	#$0A	;ELSE, send "not " to terminal
					JSR	PROMPT
					LDA	#$09	;Send "found" to terminal
					JSR	PROMPT
					PLA	;Pull old return address from stack
					PLA
SINCEXT		RTS	;Exit
;
;[C] Compare one memory range to another and display any addresses which do not match
; Uses source, target and length input parameters. errors in compare are shown in target space
;[M] Move routine also starts here for parameter input, then branches to MOVER below
;[CTRL-P] Program EEPROM also uses a partial section of this routine to write the EEPROM
;	the input parameters are identical for all three commands.
;
COMPARE		STA	TEMP3	;Save command character
					JSR	CHOUT	;Print command character (C/M)
PRGE_E		LDA	#$04	;Send " src:" to terminal
					JSR	PROMPT
					JSR	HEXIN4	;4 digit HEX input, result in variable Areg/INDEXL,Yreg/INDEXH
					LDX	SCNT	;GOTO QUITCMP IF no digits were entered
					BEQ	QUITCMP
					STA	SRCL	;ELSE, store source address in variable SRCL,SRCH
					STY	SRCH	;Store high address
					LDA	#$05	;Send " tgt:" to terminal
					JSR	PROMPT
					JSR	HEXIN4	;4 digit HEX input, result in variable Areg/INDEXL,Yreg/INDEXH
					LDX	SCNT	;GOTO QUITCMP IF no digits were entered
					BEQ	QUITCMP
					STA	TGTL	;ELSE, store target address in variable TGTL,TGTH
					STY	TGTH
					LDA	#$02	;Send " len:" to terminal
					JSR	PROMPT
					JSR	HEXIN4	;4 digit HEX input, result in variable Areg/INDEXL,Yreg/INDEXH
					LDX	SCNT	;GOTO QUITCMP IF no digits were entered
					BEQ	QUITCMP
					STA	LENL	;ELSE, store length address in variable LENL,LENH
					STY	LENH
; All input parameters for Source, Target and Length entered
					LDA	TEMP3	;Get Command character
					CMP	#$43	;Test for Compare
					BEQ	COMPLP	;Branch if yes
					CMP	#$4D	;Check for Move
					BEQ	MOVER	;Branch if yes
					JMP	PROG_EE	;Jump to Program EEPROM routine
;
COMPLP		LDA	LENH	;Get high byte of length
					BEQ	BYTCMP	;less than a page to compare, handle and exit
					LDY	#$00	;Zero index
CMPPGLP		LDA	(SRCL),Y	;Get source data
					CMP	(TGTL),Y	;Compare to target data
					BNE	CMPERR	;Handle compare error and continue
CMPPGRT		INY	;Increment index for next data byte
					BNE	CMPPGLP	;Branch back until full page complete
					DEC	LENH	;Decrement page count length
					INC	SRCH	;Increment source page
					INC	TGTH	;Increment target page
					BRA	COMPLP	;Branch back for next page
BYTCMP		LDA	LENL	;get low byte index (last page, 1-256 bytes)
					BEQ	QUITCMP	;Exit if zero, finished
					LDY	#$00	;Zero index
BYTCMPC		LDA	(SRCL),Y	;Get source data
					CMP	(TGTL),y	;Compare against source
					BNE	CMPERR	;Handle compare error and continue
CMPBYTRT	INY	;Increment index to next source data
					DEC	LENL	;Decrement count remaining
					BNE	BYTCMPC	;Loop back until done
QUITCMP		RTS	;Finished, return
;
; Compare Error Handler
;
CMPERR		PHY	;Push index to stack
					LDA	TGTH	;Get Last address compared
					STA	CMPH	;Store at compare value
					LDA	TGTL	;Get low order byte
					STA	CMPL	;Store at compare value
					TYA	;Xfer index to A reg
					CLC	;Clear carry for add
					ADC	CMPL	;Add to address
					STA	CMPL	;Save it
					BCC	NOINCR	;Branch if no carry set
					INC	CMPH	;Otherwise increment high page by one
NOINCR		JSR	SPC2	;Send 2 spaces
					JSR	DOLLAR	;Print $ sign
					LDA	CMPH	;Get high byte of address
					JSR	PRBYTE	;Print it
					LDA	CMPL	;Get Low byte
					JSR	PRBYTE
					JSR	SPC	;Add a space for formatting
					PLY	;Restore Index to Y reg
					LDA	LENH	;Get high byte, check if in page routine or byte routine
					BEQ	CMPBYTRT	;Branch to byte compare, on last page
					BRA	CMPPGRT	;Else branch to Page compare and continue on
;
MOVER			JSR	CONTINUE	;Call continue routine (ESC exits, return continues)
					LDA	TGTL	;ELSE, GOTO RIGHT IF source memory area is above destination memory area
					SEC	;AND overlaps it (destination address - source address) < length of move
					SBC	SRCL
					TAX	;X REGISTER = destination address low byte - source address low byte
					LDA	TGTH
					SBC	SRCH
					TAY	;Y REGISTER = destination address high byte - (source address high byte + borrow)
					TXA
					CMP	LENL	;produce borrow IF (destination address low - source address low) < destination low
					TYA
					SBC	LENH	;produce borrow IF ((destination address high - source address high) + borrow) < dest. high
					BCC	RIGHT	;Branch if a borrow was produced (unmoved source memory overwrite condition detected)
;Move memory block first byte to last byte 
					LDY	#$00	; ELSE, initialize page byte index
					LDX	LENH	;Copy length high byte to X REGISTER: page counter
					BEQ	MVREST	;GOTO MVREST IF move length is < $100 bytes
MVPGE			LDA	(SRCL),Y	;ELSE, move (copy) byte from indexed source to indexed destination memory
					STA	(TGTL),Y
					INY	;Increment page byte index
					BNE	MVPGE	;LOOP back to MVPAGE IF page byte index <> 0: loop until entire page is moved
					INC	SRCH	;ELSE, increment source page address
					INC	TGTH	;Increment destination page address
					DEX	;Decrement page counter
					BNE	MVPGE	;LOOP back to MVPAGE IF page counter <> 0: there are more full pages to move
;ELSE,(page byte index (Y REGISTER) = 0 at this point)
MVREST		LDX	LENL	;Copy length parameter low byte to X REGISTER: byte counter
					BEQ	QUITMV	;GOTO QUITMV IF byte counter = 0: there are no bytes left to move
REST			LDA	(SRCL),Y	;ELSE, move (copy) byte from indexed source to indexed destination memory
					STA	(TGTL),Y
					INY	;Increment page byte index
					DEX	;Decrement byte counter
					BNE	REST	;LOOP back to REST IF byte counter <> 0: loop until all remaining bytes are moved
QUITMV		RTS	;ELSE, done MOVER command, RETURN
;Move memory block last byte to first byte (avoids unmoved source memory overwrite in certain source/dest. overlap)
RIGHT			LDX	LENH	;Point to highest address page in source memory block
					CLC	;source high byte = (source high byte + length high byte)
					TXA	;Xfer High page to A reg
					ADC	SRCH
					STA	SRCH
					CLC	;destination high byte = (destination high byte + length high byte
					TXA	;Xfer High page to A reg 
					ADC	TGTH
					STA	TGTH
					INX	;Increment high page value for use below in loop
					LDY	LENL	;Copy length low byte to Y REGISTER: page byte index
					BEQ	MVPG	;GOTO MVPAG IF page byte index = 0: no partial page to move
					DEY	;ELSE, decrement page byte index
					BEQ	MVPAG	;Else goto move pages
MVPRT			LDA	(SRCL),Y	;Move (copy) byte from indexed source to indexed destination memory
					STA	(TGTL),Y
					DEY	;Decrement index
					BNE  MVPRT
MVPAG			LDA	(SRCL),Y	;Move (copy) byte from indexed source to indexed destination memory
					STA	(TGTL),Y
MVPG			DEY	;Decrement page count
					DEC	SRCH	;ELSE, decrement source page address
					DEC	TGTH	;Decrement destination page address
					DEX	;Decrement page count remaining 
					BNE	MVPRT
					RTS	;Return
;
;[P] PROCESSOR STATUS command: Display then change PROCESSOR STATUS preset/result
PRG				LDA	#$1B	;Send "PR:$" to terminal
					JSR	PROMPT
					LDA	PREG	;Read PROCESSOR STATUS preset/result
					JSR	CHREG	;Display preset/result, request HEX byte input from terminal
					LDX	SCNT	;GOTO NCREG IF no digits were entered
					BEQ	NCPREG
					STA	PREG	;ELSE, write entered byte to PROCESSOR STATUS preset/result
NCPREG		RTS	;Done PRG command, RETURN
;
;[A] ACCUMULATOR command: Display in HEX then change ACCUMULATOR preset/result
ARG				LDA	#$10	;Send "AR:$" to terminal
					JSR	PROMPT
					LDA	ACCUM	;Read ACCUMULATOR preset/result
					JSR	CHREG	;Display preset/result, request HEX byte input from terminal
					LDX	SCNT	;GOTO NCAREG IF no digits were entered
					BEQ	NCAREG
					STA	ACCUM	;ELSE, Write to ACCUMULATOR preset/result
NCAREG		RTS	;Done ARG command, RETURN
;
;[X] X-REGISTER command: Display then change X-reg preset/result
XRG				LDA	#$14	;Send "XR:$" to terminal
					JSR	PROMPT
					LDA	XREG	;Read X-REGISTER preset/result
					JSR	CHREG	;Display preset/result, request HEX byte input from terminal
					LDX	SCNT	;GOTO NCXREG IF no digits were entered
					BEQ	NCXREG
					STA	XREG	;ELSE, write to X-REGISTER preset/result
NCXREG		RTS	;Done XRG command, RETURN
;
;[Y] Y-REGISTER command: Display then change Y-reg preset/result
YRG				LDA	#$15	;Send "YR:$" to terminal
					JSR	PROMPT
					LDA	YREG	;Read Y-REGISTER preset/result
					JSR	CHREG	;Display preset/result, request HEX byte input from terminal
					LDX	SCNT	;GOTO NCYREG IF no digits were entered
					BEQ	NCYREG
					STA	YREG	;ELSE, write to Y-REGISTER preset/result
NCYREG		RTS	;Done YRG command, RETURN
;
;[S] STACK POINTER command: Display then change STACK POINTER preset/result
SRG				LDA	#$17	;Send "SP:$" to terminal
					JSR	PROMPT
					LDA	SREG	;Read STACK POINTER preset/result
					JSR	CHREG	;Display preset/result, request HEX byte input from terminal
					LDX	SCNT	;GOTO NCSREG IF no digits were entered
					BEQ	NCSREG
					STA	SREG	;ELSE, write entered byte to STACK POINTER preset/result
NCSREG		RTS	;Done SRG command, RETURN
;
;[R] REGISTERS command: Display contents of all preset/result memory locations
PRSTAT		JSR	CHOUT	;Send "R" to terminal
PRSTAT1		JSR	CROUT	;Send CR,LF to terminal
					LDA	#$19	;Get Header msg
					JSR	PROMPT	;Send to terminal
					LDA	PCH	;Get PC high byte
					JSR	PRBYTE	;Send to terminal
					LDA	PCL	;Get PC low byte
					JSR	PRBYTE	;Send to terminal
					JSR	SPC2	;Add 2 spaces
					LDA	PREG	;Get Status pregister
					JSR	PRBYTE	;Send to terminal
					JSR	SPC2	;Add 2 spaces
					LDA	ACCUM	;Get Areg preset
					JSR	PRBYTE	;Convert and send to terminal
					JSR	SPC2	;Add 2 spaces
					LDA	XREG	;Get Xreg preset
					JSR	PRBYTE	;Send to terminal
					JSR	SPC2	;Add 2 spaces
					LDA	YREG	;Get Yreg preset
					JSR	PRBYTE	;Send to terminal
					JSR	SPC2	;Add 2 spaces
					LDA	SREG	;Get Stack pointer preset
					JSR	PRBYTE
					JMP	CROUT	;Send CR/LF and return
;
;[CNTRL-V] Version command:
VER				LDA	#$1E	;Get Intro message substring (version info)
					JSR	PROMPT	;Send to terminal
					LDA	#>BIOS_MSG	;Get high offset
					STA	PROMPTH	;Store it
					LDA	#<BIOS_MSG	;Get low offset
					STA	PROMPTL	;Store it
					BRA	PROMPT2	;Print and exit
;
;[CNTRL-Q] QUERY command:
QUERY			LDA	#$31	;Message $31 is query string
;
;PROMPT subroutine: Send indexed text string to terminal. Index is ACCUMULATOR,
;strings buffer address is stored in variable PROMPTL, PROMPTH
PROMPT		ASL	A	;Multiply by two for msg table index
					TAY	;Xfer to index
					LDA	MSG_TABLE,Y	;Get low byte address
					STA	PROMPTL	;Store in Buffer pointer
					LDA	MSG_TABLE+1,Y	;Get high byte address
					STA	PROMPTH	;Store in Buffer pointer
;					
PROMPT2		LDY	#$00	;Read from current view memory address
PROMPT2L	LDA	(PROMPTL),Y
					BEQ	NCSREG	;Exit (borrowed RTS) IF byte read = 0
					JSR	CHOUT	;ELSE, send character/byte read to terminal
					INY	;Increment pointer index
					BNE	PROMPT2L	;Loop back for next character
					INC	PROMPTH	;Increment high byte index
					BRA	PROMPT2	;Loop back and continue printing
;
;[CNTRL-P] Program EEPROM command
PROGEE		LDA	#$2A	;Get PRG_EE msg
					JSR	PROMPT	;send to terminal
					STZ	TEMP3	;Clear Temp3
					STZ	TEMP4	;Clear Temp4
					JMP	PRGE_E	;Get input parameters
;
PRG_ABRT	JSR	CHOUT	;send * to console
					LDA	#$25	;Get abort msg
					JMP	PROMPT	;Send to console and return
;
PROG_EE		LDA	#$2B	;Get first warning msg
					JSR	PROMPT	;Send to console
;					JSR	CONTINUE	;Prompt to continue
					JSR	CHIN	;Get character
					CMP	#$79	;Check for y
					BNE	PRG_ABRT	;If not, abort
					JSR	CHOUT	;Send y to console
;
					LDA	#$2C	;Get second warning msg
					JSR	PROMPT	;send to console
;					JSR CONTINUE	;Prompt to continue
					JSR	CHIN	;Get character
					CMP	#$79	;Check for y
					BNE	PRG_ABRT	;If not, abort
					JSR	CHOUT	;Send y to console
;
;Programming of the EEPROM is now confirmed by user
; This routine needs to copy the core move and test routine
; from ROM to RAM, then turn control over to it.
; as I/O can generate interrupts which point to ROM routines,
; all interrupts must be disabled during the sequence.
;
;Xfer byte write code to RAM for execution
					LDX	#BYTE_WRE-BYTE_WRS	;Get length of byte write code
					INX	;Increment index for zero
BYTE_XFER	LDA	BYTE_WRS-1,X	;Get code
					STA	BURN_BYTE-1,X	;Write code to RAM
					DEX	;Decrement index
					BNE	BYTE_XFER	;Loop back till done
;
;Send message to console for writing EEPROM
					LDA	#$2D	;Get write message
					JSR	PROMPT	;Send to console, then start writing EEPROM
;
PROG_LP		LDA	LENH	;Get high byte of length
					BEQ	PRGBYT	;less than a page to compare, handle and exit
					LDY	#$00	;Zero index
PRGPGLP		SEI	;Disable interrupts
					JSR	BURN_BYTE	;Write a byte to EEPROM
					CLI	;Enable interrupts
					LDA	(SRCL),Y	;Get source data
					CMP	(TGTL),Y	;Compare to target data
					BNE	PRGERR	;Handle compare error and continue
PRGPGRT		INY	;Increment index for next data byte
					BNE	PRGPGLP	;Branch back until full page complete
					DEC	LENH	;Decrement page count length
					INC	SRCH	;Increment source page
					INC	TGTH	;Increment target page
					BRA	PROG_LP	;Branch back for next page
;
PRGBYT		LDA	LENL	;get low byte index (last page, 1-256 bytes)
					BEQ	QUITPRG	;Exit if zero, finished
					LDY	#$00	;Zero index
BYTPRGC		SEI	;Disable interrupts
					JSR	BURN_BYTE	;Write a byte to EEPROM
					CLI	;Enable interrupts
					LDA	(SRCL),Y	;Get source data
					CMP	(TGTL),y	;Compare against source
					BNE	PRGERR	;Handle compare error and continue
PRGBYTRT	INY	;Increment index to next source data
					DEC	LENL	;Decrement count remaining
					BNE	BYTPRGC	;Loop back until done
					BRA	QUITPRG	;Finished, exit
;
; Program EEPROM compare Error Handler
;
PRGERR		LDA	#$FF	;Get flag set
					STA	TEMP4	;Set compare error flag
					PHY	;Push index to stack
					LDA	TGTH	;Get Last address compared
					STA	CMPH	;Store at compare value
					LDA	TGTL	;Get low order byte
					STA	CMPL	;Store at compare value
					TYA	;Xfer index to A reg
					CLC	;Clear carry for add
					ADC	CMPL	;Add to address
					STA	CMPL	;Save it
					BCC	NOPRGINCR	;Branch if no carry set
					INC	CMPH	;Otherwise increment high page by one
NOPRGINCR	JSR	SPC2	;Send 2 spaces
					JSR	DOLLAR	;Print $ sign
					LDA	CMPH	;Get high byte of address
					JSR	PRBYTE	;Print it
					LDA	CMPL	;Get Low byte
					JSR	PRBYTE
					JSR	SPC	;Add a space for formatting
					PLY	;Restore Index to Y reg
					LDA	LENH	;Get high byte, check if in page routine or byte routine
					BEQ	PRGBYTRT	;Branch to byte compare, on last page
					BRA	PRGPGRT	;Else branch to Page compare and continue on
;
QUITPRG		LDA	TEMP4	;Get Prog error flag
					BEQ	PRG_GOOD	;Branch to good program exit
					LDA	#$2F	;Get Prog failed message
					JMP	PROMPT	;Send to console and exit
;
PRG_GOOD	LDA	#$2E	;Get completed message
					JSR	PROMPT	;Send to console and exit
					LDA	#$30	;Get warning message for RTC and Reset
					JMP	PROMPT	;Send to console and exit
;
BYTE_WRS	LDA	(SRCL),Y	;Get source byte
					STA	(TGTL),Y	;Write to target byte
;
					LDA	(TGTL),Y	;Read target byte (EEPROM)
					AND	#%01000000	;Mask off bit 6 - toggle bit
BYTE_WLP	STA	TEMP3	;Store in Temp location
					LDA	(TGTL),Y	;Read target byte again (EEPROM)
					AND	#%01000000	;Mask off bit 6 - toggle bit
					CMP	TEMP3	;Compare to last read (toggles if still in write mode)
					BNE	BYTE_WLP	;Branch back if not done
BYTE_WRE	RTS	;Return to caller
;
;[Z] command: ZEDIT TEXT EDITOR enter/edit text beginning at a specified address
EDITOR		JSR	CHOUT	;Send "Z" (command keystroke) to terminal
					JSR	SPC	;Send [SPACE] to terminal
					JSR	HEXIN4	;Request start address for text entry to memory
					LDX	SCNT	;Get input character count
					BEQ	NOMULT	;Exit if none entered
					JSR	CROUT	;Send CR,LF to terminal
EDJMP1		STA	TEMP2L	;ELSE, save current edit line address (BACKSPACE process uses this address)
					STY	TEMP2H	;Save high byte
EDJMP2		JSR	CHIN	;Request a keystroke from terminal
					CMP	#$1B	;GOTO EDITDUN IF keystroke = [ESCAPE]
					BEQ	EDITDUN
					CMP	#$0D	;ELSE, GOTO ENOTRET IF keystroke <> [RETURN]
					BNE	ENOTRET
					STA	(INDEXL)	;Save to current Index pointer
					JSR	CHOUT	;Send [RETURN] to terminal 
					JSR	INCINDEX	;Increment edit memory address pointer
					LDA	#$0A
					STA	(INDEXL)	 ;Store [LINEFEED] in indexed edit memory
					JSR	CHOUT	;Send [LINEFEED] to terminal
					JSR	INCINDEX	;Increment edit memory address pointer
					BRA	EDJMP1	;LOOP back to EDJMP1 
ENOTRET		CMP	#$08	;GOTO EDBKSPC IF keystroke = [BACKSPACE]
					BEQ	EDBKSPC
					STA	(INDEXL)	;Save to current Index pointer
					JSR	CHOUT	;Send keystroke to terminal
					JSR	INCINDEX	;Increment edit memory address pointer
					BRA	EDJMP2	;LOOP back to EDJMP2
EDBKSPC		LDA	INDEXL	;GOTO EDDOBKS IF INDEXL,INDEXH > TEMP2L,TEMP2H:
					CMP	TEMP2L	;Do not allow BACKSPACE if already at the beginning
					BNE	EDDOBKS	;of the current edit line address
					LDA	INDEXH
					CMP	TEMP2H
					BNE	EDDOBKS
					JSR	BEEP	;ELSE, send [BELL] to terminal
					BRA	EDJMP2	;LOOP back to EDJMP2
EDDOBKS		JSR	BSOUT	;Send [BACKSPACE] to terminal
					JSR	DECINDEX	;Decrement edit memory address pointer
					BRA	EDJMP2	;LOOP back to EDJMP2
EDITDUN		JSR	CR2	;Send 2 CR,LF to terminal
					JSR	DOLLAR	;Send "$" to terminal
					JMP	PRINDX	;Display current edit memory address, return
;
;[,] Delay Setup Routine
;	This routine gets hex input via the console
;	- first is a hex byte ($00-$FF) for the millisecond count
;	- second is a hex word ($0000-$FFFF) for the delay multiplier
;		these are stored in variables SETIM, DELLO/DELHI
;
SET_DELAY	LDA	#$27	;Get millisecond delay message
					JSR	PROMPT	;Send to terminal
					JSR	HEXIN2	;Get two hex character input ($00-$FF)
					CPX	#$00	;Check for no entry
					BEQ	GETMULT	;If no entry, assume no change
					STA	SETIM	;Else store millisecond count in variable
GETMULT		LDA	#$28	;Get Multiplier message
					JSR	PROMPT	;Send to terminal
					JSR	HEXIN4	;Get word entry for multiplier
					CPX	#$00	;Check for no entry
					BEQ	NOMULT	;Branch if no entry
					STA	DELLO	;Store Low byte
					STY	DELHI	;Store High byte
NOMULT		RTS	;Return to caller
;
SET_XLDLY	LDA	#$29	;Get XL Loop message
					JSR	PROMPT	;Send to terminal
					JSR	HEXIN2	;Get two hex character input ($00-$FF)
					CPX	#$00	;Check for no entry
					BEQ	NOMULT	;If zero, no value, exit
					STA	XDL	;Save delay value
					LDA	#$0D	;Get a carriage return
					JSR	CHOUT	;Send to console (shows delay has been executed, no linefeed)
					JMP	EXE_XLDLY	;Execute Extra Long delay loop
;
;[CNTL-T] UPTIME command: Sends a string to the terminal showing the uptime
; of the system since the last system reset. This routine uses the RTC values
; for Days, Hours, Minutes and seconds. It converts each to BCD and outputs
; to the terminal with text fields. The routine does not calculate months/years.
;
UPTIME		LDA	#$20	;Get Uptime message
					JSR	PROMPT	;Send to terminal
;
					LDA	#$21	;Get Days message
					LDX	DAYSL	;Get Days low byte
					LDY	DAYSH	;Get Days high byte
					JSR	DOTIME	;Convert to BCD and send to terminal
;
					LDA	#$22	;Get Hours message
					LDX	HOURS	;Get Current Hours (low byte)
					LDY	#$00	;Zero high byte
					JSR	DOTIME	;Convert and send to terminal
;
					LDA	#$23	;Get Minutes message
					LDX	MINS	;Get Current Minutes (low byte)
					LDY	#$00	;Zero high byte
					JSR	DOTIME	;Convert and send to terminal
;
					LDA	#$24	;Get seconds message
					LDX	SECS	;Get Current Seconds (low byte)
					LDY	#$00	;Zero high byte
;
DOTIME		PHA	;Save message number
					STX	HEX6AND7	;Store in HEX temps
					STY	HEX4AND5	
					STZ	HEX2AND3	;Zero out the others
					STZ	HEX0AND1
					JSR	HEXTOBCD	;Convert to BCD
					JSR	BCDOUT	;Send Decimal string to terminal
					PLA	;Restore message number
					JMP	PROMPT	;Send message and return
;
;[CNTL-U] UPLOAD command: send a formatted ASCII HEX file to terminal.
; Convert file from binary to ASCII HEX, send ASCII HEX characters to terminal.
; The first character sent will be a dollar sign ($), followed by four
; ASCII HEX digits then a [SPACE]. These 4 digits represent the address from
; which it will begin reading/converinng/sending file data. What follows is the
; ASCII HEX representations of the binary file data, each byte being represented
; by TWO ASCII HEX digits, each byte being separated by a [SPACE].
; After 16 ASCII HEX BYTES have been sent, a new line will be started:
; a [RETURN], [LINEFEED] followed by the next address and file data.
; After the entire file has been uploaded, an asterisk (*) is sent to indicate
; the end of the file. This command is used in conjunction with the DOWNLOAD command.
UPLOAD		LDA	#$16	;Send CR,LF, "Upload" to terminal
					JSR	PROMPT	;Send msg
					LDA	#$01	;Send "addr:" to terminal
					JSR	PROMPT	;Send msg
					JSR	HEXIN4	;Request upload start address input from terminal
					LDX	SCNT	;Get # of digits entered
					BEQ	XITUPLD	;Exit if none, upload cancelled
					PHA	;Else, save address on stack, low byte first
					PHY	;High byte second on stack
					LDA	#$02	;Send "len:" to terminal
					JSR	PROMPT	;Send msg
					JSR	HEXIN4	;Request upload length input from terminal
					LDX	SCNT	;GOTO DOUPLD IF any digits were entered
					BNE	DOUPLD	;If length entered, continue
					PLY	;ELSE, pull start address from STACK, discard
					PLA	;pull low byte too
XITUPLD		RTS	;Done UPLOAD command, RETURN
DOUPLD		PLY	;Restore start address from STACK, High byte
					PLX	;And low byte
					TXA	;Xfer low byte to Areg
					CLC	;Clear carry for add
					ADC	INDEXL	;Add start address to length: find end address 
					STA	TEMP1L	;Store end address - low byte
					TYA	;Xfer high byte to Areg
					ADC	INDEXH	;Add high byte to length
					STA	TEMP1H	;Store end address - high byte
					STY	INDEXH	;Save start address low byte
					STX	INDEXL	;Save start address low byte
UREADY		LDA	#$1A	;Send CR,LF, "10 Sec" to terminal
					JSR	PROMPT	;Send msg
					LDA	#$FA	;Load milliseconds = 250 ms
					LDX	#$00	;Load High multipler to zero
					LDY	#$28	;Load Low multipler to 40 decimal
					JSR	SET_DLY	;Set Delay parameters
					JSR	EXE_LGDLY	;Call long delay for 10 seconds
UNXTLIN		JSR	CROUT	;Send CR,LF to terminal
					LDX	#$00	;Initialize line byte counter
					JSR	DOLLAR	;Send "$" to terminal
					JSR	PRINDX	;Display current address pointer
					JSR	SPC	;Send [SPACE] to terminal
UNXTBYT		LDA	(INDEXL)	;Get byte to be sent
					STX	IDX	;Save line byte counter
					JSR	BN2ASC	;Convert byte to 2 ASCII HEX digits
					JSR	CHOUT	;Send high nibble digit to terminal
					TYA	;Xfer low nibble to Areg
					JSR	CHOUT	;Send digit to terminal
					JSR	SPC	;Send [SPACE] to terminal
					LDX	IDX	;Restore line byte counter
					INX	;Increment line byte counter
					JSR	INCINDEX	;Increment address pointer
					LDA	INDEXH	;GOTO UCHEKEY IF INDEX <> TEMP2:
					CMP	TEMP1H	;(current address <> end address)
					BNE	UCHEKEY
					LDA	INDEXL
					CMP	TEMP1L
					BNE	UCHEKEY	;is zero, done - finish up and exit
DUNUPLD		LDA	#$2A	;ELSE, send "*" to terminal: indicate end of file
					JMP	CHOUT	;Done UPLOAD command, RETURN
UCHEKEY		LDA	ITAIL	;GOTO KEYHIT IF a key was struck
					CMP	IHEAD
					BNE	KEYHIT
					CPX	#$10	;ELSE,
					BNE	UNXTBYT	;LOOP back to UNXTBYT IF line byte counter <> $10: continue current line
					BRA	UNXTLIN	;ELSE, LOOP back to UNXTLIN: start a new line
KEYHIT		STA	IHEAD	;Remove keystroke from keystroke input buffer
					BRA	DUNUPLD	;GOTO DUNUPLD: abort UPLOAD command because a key was struck
;
;[CNTL-D] DOWNLOAD command: Receive a formatted ASCII HEX file from terminal,
;convert file from ASCII HEX to binary, store binary values in memory.
;The first character in the file MUST be a dollar sign ($), followed by FOUR
;ASCII HEX digits. These 4 digits represent the address at which to begin
;storing the downloaded/converted file data. What follows is the ASCII HEX
;representations of the binary file data, each byte being represented by TWO
;ASCII HEX digits (leading zeros MUST be included). IF a dollar sign ($) is
;again received, a new FOUR digit ASCII HEX address is expected, followed by
;more ASCII HEX file data.
;The last character in the file MUST be an asterisk (*). This indicates
;the end of the file and terminates the DOWNLOAD command.
;The ONLY printable ASCII characters allowed are: $*0123456789ABCDEF
;(note only upper-case ABCDEF)
;The ONLY ASCII control codes allowed are: [SPACE][RETURN][LINEFEED]
;All other ASCII input may cause errors. 
;The monitor [U] UPLOAD command produces formatted ASCII HEX file output to terminal
DOWNLOAD	LDA	#$13	;Send "Dnload:" to terminal   
					JSR	PROMPT
					LDA	#$80	;Point to $80xx (ROM area) in case of garbage input:
					STA	INDEXH	; write $80 to download destination address pointer high byte
DLOOP			JSR	CHIN	;Request a keystroke from terminal
					CMP	#$20	; LOOP back to DLOOP IF character = [SPACE]: ignore character
					BEQ	DLOOP
					CMP	#$0D	;ELSE, LOOP back to DLOOP IF character = [RETURN]: ignore character
					BEQ	DLOOP
					CMP	#$0A	;ELSE, LOOP back to DLOOP IF character = [LINEFEED]: ignore character
					BEQ	DLOOP
					CMP	#$2A	;ELSE, GOTO DBR1 IF chatacter <> "*": End Of File
					BNE	DBR1
					RTS	;Else, done - return
; 
DBR1			CMP	#$24	;GOTO DNEWADR IF character = "$"
					BEQ	DNEWADR
					JSR	DSUB1	;ELSE, this is a high digit, go get low digit then convert ASCII HEX digits to binary
					STA	(INDEXL)	;Store byte to current Index pointer
					JSR	INCINDEX	;Increment destination address pointer
					BRA	DLOOP	;LOOP back to DLOOP
;
DNEWADR		JSR	DSUB2	;Request 2 ASCII HEX digits from terminal then convert to binary
					STA	INDEXH	;Write value to destination address pointer high byte
					JSR	DSUB2	;Request 2 ASCII HEX digits from terminal then convert to binary
					STA	INDEXL	;Write value to destination address pointer low byte
					BRA	DLOOP	;LOOP back to DLOOP
;
DSUB2			JSR	CHIN	;Request a keystroke from terminal, result in ACCUMULATOR
DSUB1			PHA	;Save ACCUMULATOR on STACK: ASCII HEX high digit of a byte  
					JSR	CHIN;Request a keystroke from terminal: ASCII HEX low digit
					TAY	;Copy low digit to Y REGISTER
					PLA	;Pull ACCUMULATOR from STACK: high digit
					JMP	ASC2BN	;Convert high/low ASCII HEX digits to a binary value, result in ACCUMULATOR, return
;
;[CNTL-R]	Reset System command: Resets system by calling Coldstart routine
;	Page zero is cleared, vectors and config data re-initialized from ROM
;	All I/O devices reset from initial ROM parameters, Monitor cold start entered.
;
SYS_RST		LDA	#$26	;Send "Reset System?" to terminal
					JSR	PROMPT
					JSR	CONTINUE	;Prompt to continue or exit
					BRA	DO_COLD	;Branch to coldstart JMP below
;
;[CNTL-Z] Zero command: zero RAM memory from $0100 through $7FFF then coldstart SysMon
ZERO			LDA	#$1C	;Send "Zero RAM?" to terminal
					JSR	PROMPT
					JSR	CONTINUE	;Prompt for Continue
DOZERO		SEI	;Disable IRQs
					LDA	#$01	;Initialize temporary address pointer to $0100
					STA	$01
					DEC	A	;LDA #$00
					STA	$00
ZEROLOOP	STA	($00)	;Write $00 to current address
					INC	$00	;Increment address pointer
					BNE	ZEROLOOP
					INC	$01
					BPL	ZEROLOOP	;LOOP back IF address pointer < $8000
DO_COLD		JMP	COLDSTRT	;Jump to coldstart vector
;
;******************************************************************************
;
;*******************************************
;*              SyMon 5 monitor            *
;*******************************************
;*  This is the Monitor Cold start vector  *
;*******************************************
MONITOR		LDA	#$7F
					STA	SREG	; USER program/application STACK POINTER preset/result value
					STZ	LOKOUT	;Disable ASCII HEX/DEC filter (RDLINE subroutine uses this)
					LDA	#$1D	;Get intro msg
					JSR	PROMPT	;Send Intro message to terminal
					LDA	#$1F	;Send "monitor:" to terminal
					JSR	PROMPT
					JSR	BEEP	;Send ASCII [BELL] to terminal
;
;*******************************************
;*           Command input loop            *
;*******************************************
;*  This in the Monitor Warm start vector  *
;*******************************************
NMON			LDX	#$FF	;Initialize STACK POINTER
					TXS
					LDA	#$18	;Get prompt msg
					JSR	PROMPT	;Send to terminal
;
CMON			JSR	RDCHAR	;Wait for keystroke: RDCHAR converts lower-case Alpha. to upper-case
					LDX	#MONTAB-MONCMD-1	;Get command list count
CMD_LP		CMP	MONCMD,X	;Compare to command list
					BNE	CMD_DEC	;Check for next command and loop
					PHA	;Save keystroke to STACK
					TXA	;Xfer Command index to A reg
					ASL	A	;Multiply keystroke value by 2
					TAX	;Get monitor command processor address from table MONTAB
					PLA	;Restore keystroke from STACK: some command processors send keystroke to terminal
					JSR	DOCMD	;Call selected monitor command processor as a subroutine
					BRA	NMON	;LOOP back to NMON: command has been processed, go wait for next command
DOCMD			JMP	(MONTAB,X)	;Execute CMD from Table
;
CMD_DEC		DEX	;Decrement index count
					BPL	CMD_LP	;If more to check, loop back
					JSR	BEEP	;Beep for error,
					BRA	CMON	;re-enter monitor
;
;END OF MONITOR CODE
;******************************************************************************
;
;******************************************************************************
;START OF MONITOR DATA
;******************************************************************************
;
;* Monitor command & jump table *
;
;There are two parts to the monitor command and jump table;
; first is the list of commands, which are one byte each. Alpha command characters are upper case
; second is the 16-bit address table that correspond to the command routines for each command character
;
MONCMD		.DB	$01	;[CNTRL-A]	Start Assembler
					.DB	$04	;[CNTRL-D]	Download
					.DB	$0C	;[CNTRL-L]	Start Disassembler (List)
					.DB	$10	;[CNTRL-P]	Program EEPROM
					.DB	$11	;[CNTRL-Q]	List System Routines (JMP Table)
					.DB	$12	;[CNTRL-R]	Reset - same as power up
					.DB	$14	;[CNTRL-T]	Uptime display since reset
					.DB	$15	;[CNTRL-U]	Upload Data/Code
					.DB	$16	;[CNTRL-V]	Display SyMon Version
					.DB	$1A	;[CNTRL-Z]	Zero Memory - calls reset
					.DB	$28	;(	Init Macro
					.DB	$29	;)	Run Macro
					.DB	$2C	;,	Setup Delay parameters	
					.DB	$2E	;.	Execute Millisecond Delay
					.DB	$2F	;/	Execute Long Delay
					.DB	$5C	;\	Load and Go Extra Long Delay
					.DB	$41	;A	Display/Edit A register
					.DB	$43	;C	Compare memory block
					.DB	$44	;D	Display Memory contents in HEX
					.DB	$45	;E	Examine/Edit memory
					.DB	$46	;F	Fill memory block
					.DB	$47	;G	Go execute to <addr>
					.DB	$48	;H	Hex to Decimal conversion
					.DB	$4A	;J	Decimal to Hex conversion
					.DB	$4B	;K	Byte string search
					.DB	$4C	;L	Character string search
					.DB	$4D	;M	Move memory block
					.DB	$50	;P	Display/Edit CPU status reg
					.DB	$52	;R	Display Registers
					.DB	$53	;S	Display/Edit stack pointer
					.DB	$54	;T	Display Memory contents in ASCII
					.DB	$58	;X	Display/Edit X register
					.DB	$59	;Y	Display/Edit Y register
					.DB	$5A	;Z	Text Editor - enter ASCII text into memory
;
MONTAB		.DW	ASSEM	;[CNTL-A]	$01  Start Assembler
					.DW	DOWNLOAD	;[CNTL-D]	$04	Download data/program file
					.DW	LIST	;[CNTL-L]	$0C	Disassemble from specified address
					.DW	PROGEE ;[CNTL-P]	$10	Program the EEPROM - code to be added
					.DW	QUERY	; [CNTRL-Q)	$11	Display list of useful system subroutines
					.DW	SYS_RST	;[CNTL-R]	$12	Restart same as power-up or RESET
					.DW	UPTIME	;[CNTL-T]	$14	System uptime - based on timer seconds/days
					.DW	UPLOAD	;[CNTL-U]	$15	Upload data/program file
					.DW	VER	;[CNTL-V]	$16	Shows SysMon Version level
					.DW	ZERO	;[CNTL-Z]	$1A	Zero memory ($0100-$7FFF) then restart same as power-up or COLDSTRT
					.DW	INIMACRO	; (	$28	Clear keystroke input buffer, Init buffer pointer to $00 (start)
					.DW	RUNMACRO	; )	$29	Run keystroke macro from start of keystroke input buffer
					.DW	SET_DELAY	; .	$2C	Setup Delay Parameters
					.DW	EXE_MSDLY	; ,	$2E	Perform Millisecond Delay
					.DW	EXE_LGDLY	;	/	$2F Execute Long Delay
					.DW	SET_XLDLY	;	\	$5C Load and Go Extra Long Delay
					.DW	ARG	; A	$41	Examine/change ACCUMULATOR preset/result
					.DW	COMPARE	; C	$43	Compare command - new
					.DW	MDUMP	; D	$44	HEX dump from specified memory address
					.DW	CHANGE	; E	$45	Examine/change a memory location's contents
					.DW	MFILL	; F	$46	Fill a specified memory range with a specified value
					.DW	GO	; G	$47	Begin program code execution at a specified address
					.DW	HEXTODEC	; H	$48	Convert an entered HEX value to a BCD value, display result
					.DW	DECTOHEX	; J	$4A	Convert an entered decimal value to a HEX value, display result
					.DW	SRCHBYT	; K	$4B	Search memory for a specified byte string
					.DW	SRCHTXT	; L	$4C	Search memory for a specified text string
					.DW	COMPARE	; M	$4D	Copy a specified memory range to a specified target address
					.DW	PRG	; P	$50	Examine/change PROCESSOR STATUS REGISTER preset/result
					.DW	PRSTAT	; R	$52	Display all preset/result contents
					.DW	SRG	; S	$53	Examine/change STACK POINTER preset/result
					.DW	ADUMP	; T	$54	ASCII text dump from specified memory address
					.DW	XRG	; X	$58	Examine/change X-REGISTER preset/result
					.DW	YRG	; Y	$59	Examine/change Y-REGISTER preset/result
					.DW	EDITOR	; Z	$5A	Call text editor utility
;
;******************************************************************************
;MATH routine tables, used by multiplcation routines
;
;HEX multiplicand table:
DMULTAB		.DB  $00, $00, $00, $01	;HEX weight of least significant BCD digit
					.DB  $00, $00, $00, $0A
					.DB  $00, $00, $00, $64
					.DB  $00, $00, $03, $E8
					.DB  $00, $00, $27, $10
					.DB  $00, $01, $86, $A0
					.DB  $00, $0F, $42, $40
					.DB  $00, $98, $96, $80
					.DB  $05, $F5, $E1, $00
					.DB  $3B, $9A, $CA, $00	;HEX weight of most significant BCD digit
;
;BCD multiplicand table:
HMULTAB		.DB $00, $00, $00, $00, $01	;BCD weight of least significant HEX digit
					.DB $00, $00, $00, $00, $16
					.DB $00, $00, $00, $02, $56
					.DB $00, $00, $00, $40, $96
					.DB $00, $00, $06, $55, $36
					.DB $00, $01, $04, $85, $76
					.DB $00, $16, $77, $72, $16
					.DB $02, $68, $43, $54, $56	;BCD weight of most significant HEX digit
;
;******************************************************************************
;SyMon message strings used with PROMPT routine, terminated with $00
;
MSG_00		.DB " cont?(y/n)"
					.DB $00
MSG_01		.DB	" addr:"
					.DB $00
MSG_02		.DB " len:"
					.DB $00
MSG_03		.DB " val:"
					.DB $00
MSG_04		.DB " src:"
					.DB $00
MSG_05		.DB " tgt:"
					.DB $00
MSG_06		.DB " find "
					.DB $00
MSG_07		.DB "txt:"
					.DB $00
MSG_08		.DB "bin:"
					.DB $00
MSG_09		.DB "found"
					.DB $00
MSG_0A		.DB "not "
					.DB $00
MSG_0B		.DB ":$"
					.DB $00
MSG_0C		.DB $0D,$0A
					.DB "search- "
					.DB $00
MSG_0D		.DB $0D,$0A
					.DB "(n)ext? "
					.DB $00
MSG_0E		.DB "byte:"
					.DB $00
MSG_0F		.DB "word:"
					.DB $00
MSG_10		.DB "AC:$"
					.DB $00
MSG_11		.DB $0D,$0A
					.DB "hex:$"
					.DB $00
MSG_12		.DB $0D,$0A
					.DB "dec:"
					.DB $00
MSG_13		.DB $0D,$0A
					.DB "dnload:"
					.DB $00
MSG_14		.DB "XR:$"
					.DB $00
MSG_15		.DB "YR:$"
					.DB $00
MSG_16		.DB $0D,$0A
					.DB "upload"
					.DB $00
MSG_17		.DB "SP:$"
					.DB $00
MSG_18		.DB $0D,$0A
					.DB ";-"
					.DB $00
MSG_19		.DB "   PC   SR  AC  XR  YR  SP",$0D,$0A
					.DB "; "
					.DB $00
MSG_1A		.DB $0D,$0A
					.DB "Wait 10 Sec"
					.DB $00
MSG_1B		.DB "SR:$"
					.DB $00
MSG_1C		.DB "Zero RAM?"
					.DB $00
MSG_1D		.DB $0D,$0A,$0A
					.DB "SyMon 5.0 (c)2015 K.Maier"
					.DB $0D,$0A
					.DB "S/O/S 3.6c (c)1990 B.Phelps"
					.DB $0D,$0A,$0A			
MSG_1E		.DB "Ver 5.0 r0"
					.DB $00
MSG_1F		.DB $0D,$0A
					.DB "Monitor:"
					.DB $00
MSG_20		.DB	"Uptime: "
					.DB	$00
MSG_21		.DB	" Days, "
					.DB	$00
MSG_22		.DB	" Hours, "
					.DB	$00
MSG_23		.DB	" Minutes, "
					.DB	$00
MSG_24		.DB	" Seconds"
					.DB	$00
MSG_25		.DB	$0D,$0A
					.DB	"Program EEPROM aborted"
					.DB	$00
MSG_26		.DB	"Reset System?"
					.DB	$00
MSG_27		.DB	" delay ms:"
					.DB	$00
MSG_28		.DB	" mult:"
					.DB	$00
MSG_29		.DB	" delay xl:"
					.DB	$00
MSG_2A		.DB	"Program EEPROM",$0D,$0A
					.DB	$00
MSG_2B		.DB	$0D,$0A
					.DB	"Are you sure? (y/n) "
					.DB	$00
MSG_2C		.DB	$0D,$0A
					.DB	"Are you really sure? (y/n) "
					.DB	$00
MSG_2D		.DB	$0D,$0A
					.DB	"Writing EEPROM... wait"
					.DB	$00
MSG_2E		.DB	$0D,$0A
					.DB	"EEPROM write successful!"
					.DB	$00
MSG_2F		.DB	$0D,$0A
					.DB	"EEPROM write Failed!",$0D,$0A
					.DB	"Check R/W Jumper for correct position!",$0D,$0A
					.DB	"Could be hardware failure or possible bad EEPROM"
MSG_30		.DB	$0D,$0A
					.DB	"Realtime clock may have lost time!",$0D,$0A
					.DB	"Reset may be required!"
					.DB	$00
;
;Query command string
MSG_31		.DB "Monitor Calls:",$0D,$0A
					.DB "$FF00 RDLINE  "
					.DB "$FF03 HEXIN2  "
					.DB "$FF06 HEXIN4  "
					.DB "$FF09 HEXIN8",$0D,$0A
					.DB "$FF0C PRT$SGN "
					.DB "$FF0F PRTBYTE "
					.DB "$FF12 PRTASC  "
					.DB "$FF15 PROMPT",$0D,$0A
					.DB "$FF18 PROMPT2 "
					.DB "$FF1B BIN2ASC "
					.DB "$FF1E ASC2BIN",$0D,$0A,$0A
;					.DB "$FF21 Reserve",$0D,$0A
;					.DB "$FF24 Reserve "
;					.DB "$FF27 Reserve "
;					.DB "$FF2A Reserve "
;					.DB "$FF2D Reserve",$0D,$0A
;					.DB "$FF30 Reserve "
;					.DB "$FF33 Reserve "
;					.DB "$FF36 Reserve "
;					.DB "$FF39 Reserve",$0D,$0A
;					.DB "$FF3C Reserve "
;					.DB "$FF3F Reserve "
;					.DB "$FF42 Reserve "
;					.DB "$FF45 Reserve",$0D,$0A
					.DB	" BIOS Calls:",$0D,$0A
					.DB "$FF48 BEEP    "
					.DB "$FF4B CHRIN   "
					.DB "$FF4E CHROUT  "
					.DB "$FF51 SETDLY",$0D,$0A
					.DB "$FF54 MSDELAY "
					.DB "$FF57 LGDELAY "
					.DB "$FF5A XLDELAY "
					.DB "$FF5D SETPORT",$0D,$0A
					.DB "$FF60 RDPORT  "
					.DB "$FF63 WRPORT  "					
					.DB "$FF66 INITVEC "
					.DB "$FF69 INITCFG",$0D,$0A         
					.DB "$FF6C INITCON "
					.DB "$FF6F INITVIA "
					.DB "$FF72 MONWARM "
					.DB "$FF75 MONCOLD",$0D,$0A,$0A
					.DB "Base I/O:",$0D,$0A
					.DB "65C22:$FE00 "
					.DB "65C51:$FE20"
					.DB $00
;
;Assembler only messages here:
;
MSG_32		.DB "Start:"
					.DB $00
MSG_33		.DB "S/O/S v3.6c",$0D,$0A
					.DB $00
MSG_34		.DB "Recode"
					.DB $00
MSG_35		.DB "List:"
					.DB $00
MSG_36		.DB " <-branch error"
					.DB $00
;
MSG_TABLE	;Message table - contains addresses as words of each message sent via the PROMPT routine
					.DW MSG_00
					.DW	MSG_01
					.DW	MSG_02
					.DW	MSG_03
					.DW	MSG_04
					.DW	MSG_05
					.DW	MSG_06
					.DW	MSG_07
					.DW	MSG_08
					.DW	MSG_09
					.DW	MSG_0A
					.DW	MSG_0B
					.DW	MSG_0C
					.DW	MSG_0D
					.DW	MSG_0E
					.DW	MSG_0F
					.DW	MSG_10
					.DW	MSG_11
					.DW	MSG_12
					.DW	MSG_13
					.DW	MSG_14
					.DW	MSG_15
					.DW	MSG_16
					.DW	MSG_17
					.DW	MSG_18
					.DW	MSG_19
					.DW	MSG_1A
					.DW	MSG_1B
					.DW	MSG_1C
					.DW	MSG_1D
					.DW	MSG_1E
					.DW	MSG_1F
					.DW	MSG_20
					.DW	MSG_21
					.DW	MSG_22
					.DW	MSG_23
					.DW	MSG_24
					.DW	MSG_25
					.DW	MSG_26
					.DW	MSG_27
					.DW	MSG_28
					.DW	MSG_29					
					.DW	MSG_2A
					.DW	MSG_2B
					.DW	MSG_2C
					.DW	MSG_2D
					.DW	MSG_2E
					.DW	MSG_2F
					.DW	MSG_30
					.DW	MSG_31
;
					.DW	MSG_32
					.DW	MSG_33
					.DW	MSG_34
					.DW	MSG_35
					.DW	MSG_36

;******************************************************************************
;END OF MONITOR DATA
;******************************************************************************
;
;******************************************************************************
					.org	$FC00	;Last 1KB used for BIOS and I/O device selects
;******************************************************************************
;START OF BIOS CODE
;******************************************************************************
; Contains the base BIOS routines in top 1KB of EEPROM
; - Pages $FC/$FD 448 bytes for BIOS (6551/6522), NMI Panic routine
; - Page $FD (last 64 bytes) for vector/config data
; - Page $FE reserved for HW (8-I/O devices, 32 bytes wide)
; - Page ($FF) JMP table, CPU startup, copy Soft Vectors, and HW Config data
;		- do I/O init and handle BRK/IRQ pre-/post-processing routines.
;		- Port config routine for 6522 (both ports)
;		- Base input/output subroutines for monitor/application use
;******************************************************************************
;	The following 16 functions are provided by BIOS and available via the JMP
;	Table as the last 16 entries from $FF48 - $FF75 as:
;	$FF48 BEEP (send audible beep to console)
;	$FF4B CHRIN (character input from console)
;	$FF4E CHROUT (character output to console)
;	$FF51 SETDLY (set delay value for milliseconds and 16-bit counter)
;	$FF54 MSDELAY (execute millisecond delay 1-256 milliseconds)
;	$FF57 LGDELAY (execute long delay; millisecond delay * 16-bit count)
;	$FF5A XLDELAY (execute extra long delay; 8-bit count * long delay)
;	$FF5D SETPORT (set VIA port A or B for input or output)
;	$FF60 RDPORT (read from VIA port A or B)
;	$FF63 WRPORT (write to VIA port A or B)
;	$FF66 INITVEC (initialize soft vectors at $0300 from ROM $FDC0)
;	$FF69 INITCFG (initialize soft config values at $0320 from ROM $FDE0)
;	$FF6C INITCON (initialize 6551 console 19.2K, 8-N-1 RTS/CTS)
;	$FF6F INITVIA (initialize 6522 default port, timers and interrupts)
;	$FF72 MONWARM (warm start Monitor - jumps to page $03)
;	$FF75 MONCOLD (cold start Monitor - jumps to page $03)
;******************************************************************************
; Character In and Out routines for Console I/O buffer
;******************************************************************************
;
;CHOUT subroutine: takes the character in the ACCUMULATOR and places it in the xmit buffer
; and checks to see if XMIT interrupt is enabled (page $00 flag), if not it enables the chip
; and sets the flag to show it's on. The character sent in the A reg is preserved on exit
;	transmit is IRQ driven / buffered with a fixed size of 128 bytes
;	- BEEP is handled here for convienience.
;
;	- 8/10/2014 - modified this routine to always set the Xmit interrupt active with each
;	character placed into the output buffer. There appears to be a highly intermittant bug
;	in both the 6551 and 65C51 where the Xmit interrupt turns itself off, the code itself
;	is not doing it as the OIE flag was never reset and the two only happen in the IRQ routine.
;	The I/O and service routines now appear to work in a stable manner on all 6551 and 65C51.
;
;BEEP subroutine: Send ASCII [BELL] to terminal
BEEP			LDA	#$07	;Send ASCII [BELL] to terminal
;
CHOUT			PHY	;save Y reg	(3)
OUTCH			LDY	OCNT	;get character output count in buffer	(3)
					BMI	OUTCH	;check against limit, loop back if full	(2/3)
;
					PHP	;Save CPU state	(3)
					LDY	OTAIL	;Get index to next spot	(3)
					STA	OBUF,Y	;and place in buffer	(5)
					INY	;Increment index	(2)
					BPL	OUTC1	;Check for wrap-around ($80), branch if not	(2/3)
					LDY	#$00	;Yes, zero pointer	(2)
;
OUTC1			STY	OTAIL	;Update pointer	(3)
					INC	OCNT	;Increment character count	(5)
;
					LDY	#$05	;Get mask for xmit on	(2)
					STY	SIOCOM	;Turn on xmit irq	(4)
;
OUTC2			PLP	;Restore CPU state (4)
					PLY	;Restore Y reg	(4)
					RTS	;Return	(6)
;
;CHIN subroutine: Wait for a keystroke from input buffer, return with keystroke in A Reg
;	receive is IRQ driven and buffered with a fixed size of 128 bytes
;
CHIN			LDA	ICNT	;Get character count	(3)
					BEQ	CHIN	;If zero (no character, loop back)	(2/3)
;
					PHY	;Save Y reg	(3)
					PHP	;Save CPU state	(3)
					LDY	IHEAD	;Get the buffer head pointer	(3)
					LDA	IBUF,Y	;Get the character from the buffer	(4)
					INY	;Increment the buffer index	(2)
					BPL	CHIN1	;Check for wraparound ($80), branch if not	(2/3)
					LDY	#$00	;Reset the buffer pointer	(2)
CHIN1			STY	IHEAD	;Update buffer pointer	(3)
					DEC	ICNT	;Decrement the buffer count	(5)
					PLP	;Restore CPU state (4)
					PLY	;Restore Y Reg	(4)
					RTS	;Return to caller with character in A reg	(6)
;
;******************************************************************************
;SET DELAY routine
; This routine sets up the MSDELAY values and can also set the Long Delay variable.
; On entry, A reg = millisecond count, X reg = High multipler, Y reg = Low multipler
;	these values are used by the EXE_MSDLY and EXE_LGDLY routines
;	values for MSDELAY are $00-$FF ($00 = 256 times)
;	values for Long Delay are $0000-$FFFF (0-65535 times)
;	longest delay is 65,536*256*1ms = 16,777,216 * 0.01 = 167,772.16 seconds
;
SET_DLY		STA	SETIM	;Save millisecond count
					STY	DELLO	;Save Low multipler
					STX	DELHI	;Save High Multipler
					RTS	;Return to caller
;
;EXE MSDELAY routine
;	This routine is the core delay routine
;	It sets the count value from SETIM variable, enables the MATCH flag, then starts
;	Timer 2 and waits for the IRQ routine to decrement to zero and clear the MATCH flag
;	note: 3 clock cycles (JMP table) to get here on a standard call
;	- 14 clock cycles to start T2, 15 clock cycles to return after MATCH cleared
;	- starting T2 first to help normalize overall delay time
;	- total of 40 clock cycles overhead in this routine
;
EXE_MSDLY	PHA	;Save A Reg (3)
					LDA	LOAD_6522+$07	;Get T2H value (4)
					STA	Via1T2CH	;Reload T2 and enable interrupt (4)
					DEC	MATCH	;Set MATCH flag (5)
					LDA	SETIM	;Get delay seed value (3)
					STA	MSDELAY	;Set MS delay value (3)
;
MATCH_LP	LDA	MATCH	;Read MATCH flag (3)
					BNE	MATCH_LP	;If still set, loop back (2/3)
					PLA	;Restore A Reg (4)
					RTS	;Return to caller (6)
;
;EXE LONG Delay routine
;	This routine is the 16-bit multiplier for the MS DELAY routine
;	It loads the 16-bit count from DELLO/DELHI, then loops the MSDELAY
;	routine until the 16-bit count is decremented to zero
;
EXE_LGDLY	PHX	;Save X Reg
					PHY	;Save Y Reg
					LDX	DELHI	;Get high byte count
					INX	;Increment by one (checks for $00 vs $FF)
					LDY	DELLO	;Get low byte count
					BEQ	SKP_DLL	;If zero, skip to high count
DO_DLL		JSR	EXE_MSDLY	;Call millisecond delay
					DEY	;Decrement low count
					BNE	DO_DLL	;Branch back until done
;
SKP_DLL		DEX	;Decrement high byte index
					BNE	DO_DLL	;Loop back to DLL (will run 256 times)
					PLY	;Restore Y Reg
					PLX	;Restore X Reg
					RTS	;Return to caller
;
;EXE EXTRA LONG Delay routine
;	This routine uses XDL variable as an 8-bit count
;	and calls the EXE LONG Delay routine XDL times
;	- On entry, XDL contains the number of interations
EXE_XLDLY	JSR	EXE_LGDLY	;Call the Long Delay routine
					DEC	XDL	;Decrement count
					BNE	EXE_XLDLY	;Loop back until X reg times out
					RTS	;Done, return to caller
;	
;******************************************************************************
; I/O PORT routines for 6522
;	- Allows port A or B setup for input or output
;	- Allows data to be read from Port A or B
;	- Allows data to be written to Port A or B
;	- Routines are Non-buffered and no HW handshaking
;	- Page zero variables are used: IO_DIR, IO_IN, IO_OUT
;
;	6522 Port Config routine
;	- Allows Port A or B to be configured for input or output
;	- On entry, X reg contains port number (1=A, 0=B)
;	- A reg contains config mask; bit=0 for Input, bit=1 for Output
;	- on exit, A reg contain Port DDR value, X reg contains port #
;	- Carry set if error, cleared if OK
;
SET_PORT	STA	Via1DDRB,X	;Store config Mask to the correct port
					STA	IO_DIR	;Save Mask for compare
					LDA	Via1DDRB,X	;Load config Mask back from port
					CMP	IO_DIR	;Compare to config MASK
					BCS	PORT_OK	;Branch if same
					SEC	;Set Carry for bad compare
					RTS	;Return to caller
PORT_OK		CLC	;Clear Carry flag for no error
					RTS	;Return to caller
;
;	Port Input routine
;	- On entry, X reg contains port number (1=A, 0=B)
;	- On exit, A reg contains read data, X reg contains port #
;	- Carry set if error on read, cleared if OK
;	- Requested Port is read twice and compared for error,
;	- this implies port data input does not change too quickly
;
IN_PORT		LDA	Via1PRB,X	;Read Port data
					STA	IO_IN	;Save Read data
					LDA	Via1PRB,X	;Read Port a second time
					CMP	IO_IN	;Compare against previous read
					BCS	PORT_OK	;Branch if same
					SEC	;Set Carry for bad compare
					RTS	;Return to caller
;
;	Port Output routine
;	- On entry, X reg contains port number (1=A, 0=B)
;	- A reg contain data to write to port
;	- On exit, A reg contains Port data, X reg contains port #
;	- Carry set if error on write, cleared if OK
;
OUT_PORT	STA	Via1PRB,X	;Write Port data
					STA	IO_OUT	;Save data to output to port
					LDA	Via1PRB,X	;Read Port data back
					CMP	IO_OUT	;Compare against previous read
					BCS	PORT_OK	;Branch if same
					SEC	;Set Carry for bad compare
					RTS	;Return to caller
;
;******************************************************************************
;
;*************************************
;* BRK/IRQ Interrupt service routine *
;*************************************
;
;The pre-process routines located in page $FF soft-vector to here:
;	The following routines handle BRK, IRQ and NMI.
;	The BRK handler save CPU details for register display
;	- also provides a disassembly of the last executed instruction
;	- An ASCII null character ($00) is also handled here.
;
;6551 handler
;	The 6551 IRQ routine handles both transmit and receive via IRQ
;	- each has it's own 128 circular buffer
;	- Xmit IRQ is controlled by the handler and the CHROUT routine
;
;6522 handler
; The 6522 IRQ routine handles Timer1 interrupts used for a RTC.
;	- resolution is set for 4ms (250 interrupts per second)
;	- recommended CPU clock rate is 2MHz minimum
;	- timer service and match routine also inserted into the RTC routine
;
BREAKEY		CLI	;Enable IRQ (2)
;
BRKINSTR0	PLY	;Restore Y reg
					PLX	;Restore X Reg
					PLA	;Restore A Reg
					STA	ACCUM	;Save A Reg
					STX	XREG	;Save X Reg
					STY	YREG	;Save Y Reg
					PLA	;Get Processor Status 	        
					STA	PREG	;Save in PROCESSOR STATUS preset/result
					TSX	;Xfrer STACK pointer to X reg
					STX	SREG	;Save STACK pointer
;
					PLX	;Pull Low RETURN address from STACK then save it
					STX	PCL	;Store program counter Low byte
					STX	INDEXL	;Seed for DISLINE
					PLY	;Pull High RETURN address from STACK then save it
					STY	PCH	;Store program counter High byte
					STY	INDEXH	;Seed for DISLINE
					AND	#$10	;Mask for BRK bit set (vs null character)
					BEQ	DO_NULL	;Bypass some stuff for null character
;
; The following 2 subroutines are contained in the base Monitor and S/O/S code
;	- if replaced with new code, either replace or remove these routines
;
					JSR	PRSTAT1	;Display contents of all preset/result memory locations
					JSR	DISLINE1	;Decrement Index, then Disassemble last executed instruction
;
DO_NULL		LDA	#$00	;Clear all PROCESSOR STATUS REGISTER bits
					PHA
					PLP
BREAKEY2	STZ	ITAIL	;Zero out input buffer / reset pointers
					STZ	IHEAD
					STZ	ICNT
					JMP	(WRMMNVEC0)	;Done BRK service process, re-enter monitor
;
;new full duplex IRQ handler (54 clock cycles overhead to this point - includes return)
;
INTERUPT0	LDA	SIOSTAT	;Get status register, xfer irq bit to n flag (4)
					BPL	REGEXT	;if clear no 6551 irq, exit, else (2/3) (7 clock cycles to exit - take branch)
;
ASYNC			BIT #%00001000	;check receive bit (2)
					BNE RCVCHR	;get received character (2/3) (11 clock cycles to jump to RCV)
					BIT #%00010000	;check xmit bit (2)
					BNE XMTCHR	;send xmit character (2/3) (15 clock cycles to jump to XMIT)
;no bits on means CTS went high
					ORA #%00010000 ;add CTS high mask to current status (2)
IRQEXT		STA STTVAL ;update status value (3) (19 clock cycles to here for CTS fallout)
;
REGEXT		JMP	(IRQRTVEC0) ;handle next irq (5)
;
BUFFUL		LDA #%00001100 ;buffer overflow flag (2)
					BRA IRQEXT ;branch to exit (3)
;
RCVCHR		LDA SIODAT	;get character from 6551 (4)
					BEQ	BREAKEY	;If Break character, branch to Break Key process	 (2/3)
;
RCV0			LDY ICNT	;get buffer counter (3)
					BMI	BUFFUL	;check against limit, branch if full (2/3)
;
					LDY ITAIL ;room in buffer (3)
					STA IBUF,Y ;store into buffer (5)
					INY ;increment tail pointer (2)
					BPL	RCV1	;check for wraparound ($80), branch if not (2/3)
					LDY #$00 ;else, reset pointer (2)
RCV1			STY ITAIL ;update buffer tail pointer (3)
					INC ICNT ;increment character count (5)
;	
					LDA SIOSTAT ;get 6551 status reg (4)
					AND #%00010000 ;check for xmit (2)
					BEQ REGEXT	;exit (2/3) (40 if exit, else 39 and drop to XMT)
;
XMTCHR		LDA OCNT ;any characters to xmit? (3)
					BEQ NODATA ;no, turn off xmit (2/3)
;
OUTDAT		LDY OHEAD ;get pointer to buffer (3)
					LDA OBUF,Y ;get the next character (4)
					STA SIODAT ;send the data (4)
					INY ;increment index (2)
					BPL	OUTD1	;check for wraparound ($80), branch if not (2/3)
					LDY #$00 ;else, reset pointer (2)
;
OUTD1			STY OHEAD ;save new head index (3)
					DEC OCNT ;decrement counter (5)
					BNE	REGEXT	;If not zero, exit and continue normal stuff (2/3) (31 if branch, 30 if continue)
;
NODATA		LDY	#$09	;get mask for xmit off / rcv on (2)
					STY SIOCOM ;turn off xmit irq bits (5)
					BRA REGEXT ;exit (3) (13 clock cycles added for turning off xmt)
;
;******************************************************************************
;
;Start of the 6522 BIOS code. Supports basic timer function.
; A time of day clock is implemented with a resolution of 4ms
; Timer ticks is set at 250 ticks per second. Page zero holds
; all variables for ticks, seconds, minutes, hours, days.
; To keep things simple, days is two bytes so can handle 0-65535 days,
; which is about 179 years. Additional calculations can be made if
; required for a particular application.
;
;	Timer Delay Match routine:
;	This provides an accurate and consistent time delay
; using Timer 2 of the 6522. It is configured as a one-shot timer
;	set for 1 millisecond based on clock rate (see config table).
;	It uses an 8-bit value for countdown to reset a MATCH flag on timeout.
;	Value can be 1-256 milliseconds ($00 = 256).
;	This routine must also reset the counter if MSDELAY has not decremented
;	to zero, which completes the timer delay.
; The delay routine sets the MSDELAY value and MATCH flag to $FF,
; then monitors the MATCH flag which is cleared after the delay.
;
;	Note that each Timer has it's own exit vector. By default they point to the
;	following IRQ vector (6551 service routine). This allows either timer to be
;	used as a refresh routine by inserting addition code in either loop. The RTC
;	should not be changed, but Timer2 can be provided the user track it's use versus
;	the standard delay routines which also use Timer2.
;	NOTE: 24 clock cycles via IRQ vector to get here.
;
;Basic use of timer services includes:
;		RTC - time (relative timestamp)
;		Internal delay and timing routines
;		Background refresh tasks
;
INTERUPT1	LDA	Via1IFR	;Get IRQ flag register, xfer irq bit to n flag (4)
					BPL	REGEXT1	;if set, 6522 caused irq,(do not branch) (2/3) (7 clock cycles to exit - take branch)
;
					BIT	#%00100000	;check T2 interrupt bit (2)
					BNE	DECMSD	;If active, handle T2 timer (MS delay) (2/3)
;
					BIT #%01000000	;check T1 interrupt bit (2)
					BNE	INCRTC	;If active, handle T1 timer (RTC) (2/3)
;
					STA	STVVAL	;Save in status before exit (3)
					BRA REGEXT1	;branch to next IRQ source, exit (3)
;
DECMSD		BIT	Via1T2CL	;Clear interrupt for T2 (4)
					DEC	MSDELAY	;Decrement 1ms millisecond delay count (5)
					BNE	RESET_T2	;If not zero, re-enable T2 and exit (2/3)
					STZ	MATCH	;Else, clear match flag (3) (25 clock cycles to clear MATCH)
					BRA	REGEXT2	;Done with timer handler, exit (3)
;
RESET_T2	LDA	LOAD_6522+$07	;Get T2H value (4)
					STA	Via1T2CH	;Reload T2 and re-enable interrupt (4) (31 clock cycles to restart T2)
REGEXT2		JMP	(VECINSRT1)	;Done with timer handler, exit (5)
;
INCRTC		BIT	Via1T1CL	;Clear interrupt for T1 (4)
					DEC	TICKS	;Decrement RTC tick count (5)
					BNE	REGEXT1	;Exit if not zero (2/3)
					LDA	#DF_TICKS ;Get default tick count (2)
					STA	TICKS	;Reset Tick count (3)
;
					INC	SECS	;Increment seconds (5)
					LDA	SECS	;Load it to Areg (3)
					CMP	#60	;Check for 60 seconds (2)
					BCC	REGEXT1	;If not, exit (2/3)
					STZ	SECS	;Else, reset seconds, inc Minutes (3)
;
					INC	MINS	;Increment Minutes (5)
					LDA	MINS	;Load it to Areg (3)
					CMP	#60	;Check for 60 minutes (2)
					BCC	REGEXT1	;If not, exit (2/3)
					STZ	MINS	;Else, reset Minutes, inc Hours (3)
;
					INC	HOURS	;Increment Hours (5)
					LDA	HOURS	;Get it to Areg (3)
					CMP	#24	;Check for 24 hours (2)
					BCC	REGEXT1	;If not, exit (2/3)
					STZ	HOURS	;Else, reset hours, inc Days (3)
;
					INC	DAYSL	;Increment low-order Days (5)
					BNE	REGEXT1	;If not zero, exit (2/3)
					INC	DAYSH	;Else increment high-order Days (5)
;
REGEXT1		JMP	(VECINSRT0) ;handle next irq (5)
;
;START OF PANIC ROUTINE
; The Panic routine is for debug of system problems, i.e., a crash
; The basic idea is to have an NMI trigger button which is manually operated
; when the system crashes or malfunctions, press the NMI (panic) button
; The NMI vectored routine will perform the following tasks:
; 1- Save registers in page $00
; 2- Save pages $00, $01, $02 and $03 at location $0400-$07FF
; 3- Overlay the I/O page ($FE) at location $0780
; 4- Zero I/O buffer pointers
; Call the ROM routines to init the vectors and config data (page $03)
; Call ROM routines to init the 6551 and 6522 devices
; Restart the Monitor via cold start vector
; No memory is cleared except the required pointers to restore the system
;	- suggest invoking the Register command afterwards to get the details saved.
;
NMI_VECTOR	;This is the ROM start for NMI Panic handler
					SEI	;Disable interrupts
					STA	ACCUM	;Save A Reg
					STX	XREG	;Save X Reg
					STY	YREG	;Save Y Reg
					PLA	;Get Processor Status 	        
					STA	PREG	;Save in PROCESSOR STATUS preset/result
					TSX	;Get Stack pointer
					STX	SREG	;Save STACK POINTER
					PLA	;Pull RETURN address from STACK
					STA	PCL	;Store Low byte
					PLA	;Pull high byte
					STA	PCH	;Store High byte
;
					LDY	#$00	;Zero Y reg
					LDX	#$04	;Set index to 4 pages
					STX	$03	;Set to high order
					STZ	$02	;Zero remaining pointers
					STZ	$01
					STZ	$00

PLP0			LDA	($00),Y	;get byte
					STA	($02),Y	;store byte
					DEY	;Decrement index
					BNE	PLP0	;Loop back till done
;
					INC	$03	;Increment page address
					INC	$01	;Increment page address
					DEX	;Decrement page index
					BNE	PLP0	;Branch back and do next page
;					
IO_LOOP		LDA	$FE00,X	;Get I/O Page (X reg already at #$00)
					STA	$0780,X	;Overlay I/O page to Vector Save
					INX	;Increment index
					BPL	IO_LOOP	;Loop back until done (128 bytes)
;
					LDX	#$06	;Get count of 6
PAN_LP1		STZ	ICNT-1,X	;Zero out console I/O pointers
					DEX	;Decrement index
					BNE	PAN_LP1	;Branch back till done
;
					JSR	INIT_VEC	;Xfer default Vectors to $0300
					JSR	INIT_CFG	;Xfer default HW config data to $0320
					JSR	INIT_6551	;Init the default console
					JSR	INIT_6522	;Init timer and port control
;
					JMP	(WRMMNVEC0)	;Jump to monitor warm start
;
;END OF BIOS CODE
;******************************************************************************
;START OF BIOS DEFAULT VECTOR DATA AND HARDWARE CONFIGURATION DATA
;
;The default location for the NMI/BRK/IRQ Vector data is at location $0300
; details of the layout are listed at the top of the source file
;	there are 8 main vectors and 8 vector inserts, one is used for the 6522
;
;The default location for the hardware configuration data is at location $0320
; it is mostly a freeform table which gets copied from ROM to page $03
; the default size for the config table is 32 bytes, 17 bytes are free
;
;There are two routines in page $FF, one to move vectors and one to move parameters
; the start of this data is located in upper ROM just below the I/O page of $FE00
; the start address is $FDC0 and ends at FDFF
;
					.ORG	$FDC0	;Vector and HW Config data tables
;
VEC_TABLE	;Vector table data for default ROM handlers
;Vector set 0
					.DW	NMI_VECTOR	;NMI Location in ROM
					.DW	BRKINSTR0	;BRK Location in ROM
					.DW	INTERUPT1	;IRQ Location in ROM
;
					.DW	NMIHNDLR0	;NMI return handler in ROM
					.DW	IRQ_EXIT0	;BRK return handler in ROM
					.DW	IRQ_EXIT0	;IRQ return handler in ROM
;
					.DW	MONITOR	;Monitor Cold start
					.DW	NMON	;Monitor Warm start
;
;Vector Inserts (total of 8)
; these can be used as required, one is used by default for the 6522
; as NMI/BRK/IRQ and the Monitor are vectored, all can be extended
; by using these reserved vectors. 
					.DW	INTERUPT0	;Insert 0 Location - for 6522 timer1
					.DW	INTERUPT0	;Insert 1 Location - for 6522 timer2
					.DW	$FFFF	;Insert 2 Location
					.DW	$FFFF	;Insert 3 Location
					.DW	$FFFF	;Insert 4 Location
					.DW	$FFFF	;Insert 5 Location
					.DW	$FFFF	;Insert 6 Location
					.DW	$FFFF	;Insert 7 Location
;
CFG_TABLE	;Configuration table for hardware devices
;
CFG_6551	;2 bytes required for 6551
					.DB	#$09	;Default 65C51 Command register, transmit/receiver IRQ output enabled)
					.DB	#$1F	;Default 65C51 Control register, (19.2K,no parity,8 data bits,1 stop bit)
;
CFG_6522	;13 bytes required for 6522
;Timer 1 load value is based on CPU clock frequency for 4 milliseconds - RTC use
; 16MHz = 64000, 10MHz = 40000, 8MHz, count = 32000, 6MHz = 24000, 5MHz = 20000, 4MHz = 16000, 2MHz = 8000
; 16MHz = $FA00, 10MHz = $9C40,8MHz, count = $7D00, 6MHz = $5DC0, 5MHz = $4E20, 4MHz = $3E80, 2MHz = $1F40
;
;Timer 2 load value is based on CPU clock frequency for 1 millisecond - delay use
;	- Timer 2 value needs to be adjusted to compensate for the time to respond to the interrupt
;	- and reset the timer for another 1ms countdown, which is approximately 55 clock cycles.
;	- As Timer 2 counts clock cycles, each of the values should be adjusted by subtracting 60.
;	16MHz = 15940, 10MHz = 9940, 8MHz, count = 7940, 6MHz = 5940, 5MHz = 4940, 4MHz = 3940, 2MHz = 1940
; 16MHz = $3E44, 10MHz = $26D4, 8MHz, count = $1F04, 6MHz = $1734, 5MHz = $134C, 4MHz = $0F64, 2MHz = $0794
;
; only the ports that are needed for config are shown below:
;
					.DB	#$00	;Data Direction register Port B
					.DB	#$00	;Data Direction register Port A
					.DB	#$80	;T1CL - set for CPU clock as above - $04
					.DB	#$3E	;T1CH - to 4ms (250 interupts per second) - $05
					.DB	#$00	;T1LL - T1 counter latch low
					.DB	#$00	;T1LH - T1 counter latch high
					.DB	#$64	;T2CL - T2 counter low count - set for 1ms (adjusted)
					.DB	#$0F	;T2CH - T2 counter high count - used for delay timer
					.DB	#$00	;SR - Shift register
					.DB	#$40	;ACR - Aux control register
					.DB	#$00	;PCR - Peripheral control register
					.DB	#$7F	;IFR - Interrupt flag register (clear all)
					.DB	#$E0	;IER - Interrupt enable register (enable T1/T2)
;
					.DB	#$00	;filler byte (16 bytes total)
;
;Reserved for additional I/O devices (16 bytes total)
					.DB	#$FF,#$FF,#$FF,#$FF,#$FF,#$FF,#$FF,#$FF
					.DB	#$FF,#$FF,#$FF,#$FF,#$FF,#$FF,#$FF,#$FF
;
;END OF BIOS VECTOR DATA AND HARDWARE DEFAULT CONFIGURATION DATA
;******************************************************************************
;
;******************************************************************************
					.ORG	$FE00	;Reserved for I/O page - do NOT put code here
;******************************************************************************
;
;START OF TOP PAGE - DO NOT MOVE FROM THIS ADDRESS!!
; 
					.ORG	$FF00	;Reserved: JMP Table, HW Vectors, Early Init and vector handlers
;
;JUMP Table starts here:
;	- BIOS calls are from the top down - total of 16
;	- Monitor calls are from the bottom up
;	- Reserved calls are in the shrinking middle
;
					JMP	RDLINE
					JMP	HEXIN2
					JMP	HEXIN4
					JMP	HEXIN8
					JMP	DOLLAR
					JMP	PRBYTE
					JMP	PRASC
					JMP	PROMPT
					JMP	PROMPT2
					JMP	BN2ASC
					JMP	ASC2BN
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	RET
					JMP	BEEP
					JMP	CHIN
					JMP	CHOUT
					JMP	SET_DLY
					JMP	EXE_MSDLY
					JMP	EXE_LGDLY
					JMP	EXE_XLDLY
					JMP	SET_PORT
					JMP	IN_PORT
					JMP	OUT_PORT
					JMP	INIT_VEC
					JMP	INIT_CFG
					JMP	INIT_6551
					JMP	INIT_6522
					JMP	(WRMMNVEC0)
CMBV			JMP	(CLDMNVEC0)
;
COLDSTRT	CLD	;Clear decimal mode in case of software call (Zero Ram calls this)
					SEI	;Disable Interrupt for same reason as above
;
					LDX	#$00	;Index for length of page
PAGE0_LP	STZ	$00,X	;Zero out Page Zero
					DEX	;Decrement index
					BNE	PAGE0_LP	;Loop back till done
;
					DEX	;LDX #$FF ;-)
					TXS	;Set Stack Pointer
;
					JSR	INIT_VEC	;Xfer default Vectors to $0300
					JSR	INIT_CFG	;Xfer default HW config data to $0320
					JSR	INIT_6551	;Init the default console
					JSR	INIT_6522	;Init timer and port control
;
; Send BIOS init msg to console
;	- note: X reg is zero on return from INIT_6522
BMSG_LP		LDA	BIOS_MSG,X	;Get BIOS init msg
					BEQ	CMBV	;If zero, msg, done, goto cold start monitor
					JSR	CHOUT	;Send to console
					INX	;Increment Index
					BRA	BMSG_LP	;Loop back until done
;
INIT_VEC	;Xfer the full vector table from ROM to $0300
					SEI	;Disable Interrupts, can be called via JMP table
					LDX	#$20	;Set for 32 bytes
INITVEC_LP
					LDA	VEC_TABLE-1,X	;Get Vector table data
					STA	SOFTVEC-1,X	;Store in Soft Vector JMP location
					DEX	;Decrement index
					BNE	INITVEC_LP	;Loop back till done
					CLI	;re-enable interupts
					RTS	;Return to caller
;
INIT_CFG	;Xfer the full HW config table data to $0320
					LDX	#$20	;Set for 32 bytes
INITCFG_LP
					LDA	CFG_TABLE-1,X	;Get Config Data
					STA	SOFTCFG-1,X	;Store in Soft Parm table
					DEX	;Decrement index
					BNE	INITCFG_LP	;Loop back till done
					RTS	;Return to caller
;
INIT_6551
;Init the 65C51
					SEI	;Disable Interrupts
					STZ	SIOSTAT	;write to status reg, reset 6551
					STZ	STTVAL	;zero status pointer
					LDX	#$02	;Get count of 2
INIT_6551L
					LDA	LOAD_6551-1,X	 ;Get Current config parameters for 6551
					STA	SIOBase+1,X	;Write to the 6551
					DEX	;Decrement count
					BNE	INIT_6551L	;Loop back until done
					CLI	;Re-enable Interrupts
					RTS	;Return to caller
;
INIT_6522
;Init the 65C22
					SEI	;Disable Interrupts
					LDX  #$0D	;Get Count of 13
INIT_6522L
					LDA	LOAD_6522-1,X	;Get soft parameters
					STA	Via1Base+1,X	;Load into 6522 chip
					DEX	;Decrement to next parameter
					BNE	INIT_6522L	;Branch back till all are loaded
					CLI	;Re-enable IRQ
					RTS	;Return to caller
;
IRQ_VECTOR	;This is the ROM start for the BRK/IRQ handler
					PHA	;Save A Reg (3)
					PHX	;Save X Reg (3)
					PHY	;Save Y Reg (3)
					TSX	;Get Stack pointer (2)
					LDA	$0100+4,X	;Get Status Register (4)
					AND	#$10	;Mask for BRK bit set (2)
					BNE	DO_BRK	;If set, handle BRK (2/3)
					JMP	(IRQVEC0)	;Jump to Soft vectored IRQ Handler (5) (24 clock cycles to vector routine)
DO_BRK		JMP	(BRKVEC0)	;Jump to Soft vectored BRK Handler (5) (25 clock cycles to vector routine)
;
IRQ_EXIT0	;This is the standard return for the IRQ/BRK handler routines
					PLY	;Restore Y Reg (4)
					PLX	;Restore X Reg (4)
					PLA	;Restore A Reg (4)
NMIHNDLR0	RTI	;Return from IRQ/BRK routine (6) (18 clock cycles from vector jump to IRQ end)
;
;BIOS init message - sent before jumping to the monitor coldstart vector
BIOS_MSG	.DB	$0D,$0A
					.DB	" 4MHz BIOS 1.0"
; note: BIOS text string needs to be terminated by a $00!
; this is accomplished as a cheat with the NMI Vector at $0300
;
;65C02 Vectors:
					.ORG	$FFFA
					.DW	NMIVEC0	;NMI
					.DW	COLDSTRT	;RESET
					.DW	IRQ_VECTOR	;IRQ
					.END