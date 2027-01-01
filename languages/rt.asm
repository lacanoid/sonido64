; ===================================================================
; RUN64 FORTRAN and RUN64 COBOL runtime library, shared by the editor/compiler and by
; every compiled program (it is saved with programs made by MAKE).
; Calling convention: 16-bit value in A (low) / X (high); 2nd operand in ARG.
; System names as in run64's common/sys.inc; built with C128 (the C128
; mode's build: .ifdef C128), the names c128/sys.inc has take its values
; (asm6502's names), and MMU_CR, SETBNK, MODE80 come from there.
; ===================================================================
CHROUT = $FFD2
CHRIN  = $FFCF
GETIN  = $FFE4
STOP   = $FFE1
PLOT   = $FFF0
SETLFS = $FFBA
SETNAM = $FFBD
LOAD   = $FFD5
SAVE   = $FFD8
OPEN   = $FFC0
CLOSE  = $FFC3
CHKIN  = $FFC6
CHKOUT = $FFC9
CLRCHN = $FFCC
CLALL  = $FFE7
READST = $FFB7
SECOND = $FF93
UNLSN  = $FFAE
LISTEN = $FFB1
CLSR   = $E544
R6510  = $01
COUNT  = $0B
FA     = $BA
STATUS = $90          ; ST
DFLTN  = $99          ; the input device (0 the keyboard)
NDX    = $C6
KEYD   = $0277
RVS    = $C7
BLNSW  = $CC
QTSW   = $D4
INSRT  = $D8
LXSP   = $C9          ; the row the KERNAL's input began on: down by 1 at a scroll
TIME   = $A0
BUF    = $0200
CINV   = $0314
IBSOUT = $0326        ; CHROUT's vector (rt_fout's collector)
COLOR  = $0286
MODE   = $0291
KEEP_MARK = $0137
KEEP_COLS = $013C
; the shells' KEEP and launcher (docs/SHELL.md, common/launcher.inc,
; LAUNCH_VERSION 5): the languages are shells (0.14)
KEEP   = $0110        ; (C128 mode: $0BC8, c128/sys.inc)
K_SIG  = KEEP         ; "SH"
K_OLD  = KEEP+2       ; READY's vector before the hook
K_DEV  = KEEP+4       ; the program's drive
K_LEN  = KEEP+5       ; its name's length (at BUF)
K_ERR  = KEEP+6       ; how it ended ($FF: nothing)
K_ID   = KEEP+7       ; the shell that ran it
K_STATE = KEEP+8      ; that shell's own (2 bytes)
K_SHDEV = KEEP+10     ; the shell to return to: drive, length, name
K_SHLEN = KEEP+11
K_SHNAME = KEEP+12
K_UPDEV = KEEP+24     ; the shell that started this one (0 length: none)
K_UPLEN = KEEP+25
K_NAME = 12
NMINV  = $0318        ; the NMI's vector (RESTORE; the 128's too)
IERROR = $0300        ; BASIC's READY (the launcher's hook)
.ifdef C128
L_RUN  = $0B00        ; (ours) the launcher's l_run and l_hook in the tape
L_HOOK = $0B18        ;  buffer (asserted in common/launcher.inc)
.else
L_RUN  = $0334
L_HOOK = $034C
MEM_NUCLEUS = $CF00   ; xdos64's nucleus: "XD", its LAUNCH_VERSION, JMP l_run, JMP l_hook
.endif
LAUNCH_V = 5
.ifdef C128
BLNON  = $0A26        ; (128) the 40 columns' cursor: shown (bit 7), the
GDBLN  = $0A29        ;  character and colour under it (the editor's)
GDCOL  = $0A2A
USER   = $E2          ; (128) the cursor's line's colours
BITABL = $035E        ; (128) the rows that go on from the row above (a bit each)
SHFLAG = $D3          ; (128) SHIFT (1), C= (2), CTRL (4) held
KEYLOG = $033A        ; (128) KEYVEC: the key decoding's vector (A = SFDX)
SFDX   = $D4          ; (128) the key the scan found
NOKEY  = $58          ; (128) none
.else
BLNON  = $CF          ; the blinking cursor shown now when not 0
GDBLN  = $CE          ; the character under it
GDCOL  = $0287        ; its colour
USER   = $F3          ; the cursor's line's colours (2 bytes)
LDTB1  = $D9          ; the rows' line links: bit 7, a line starts there
SHFLAG = $028D        ; SHIFT (1), C= (2), CTRL (4) held
KEYLOG = $028F        ; the key decoding's vector (after the scan)
SFDX   = $CB          ; the key the scan found
NOKEY  = $40          ; none
AUTODN = $0292        ; not 0: a line grown to a second row pushes the rows below down
PNT    = $D1          ; the cursor's (logical) line on the screen
PNTR   = $D3          ; the cursor's column in it
.endif
.ifdef C128
KYNDX  = $D1          ; (128) a function key's text: its bytes left
KEYIDX = $D2          ; (128) and where it is in PKYBUF
PKYBUF = $1000        ; (128) the function keys' lengths, then their texts
.endif
SHKEEP = $C000-16        ; (ours) 16 bytes the languages leave alone: a running
                      ;  program's sum and the shell above's state (editor.asm)
BB_P   = 'P'
; hardware registers
VIC    = $D000
VIC_IRR = $D019
VIC_IMR = $D01A
PF_BORDER = $D020
PF_BG  = $D021
SID    = $D400
CIA1_PRA = $DC00
CIA1_PRB = $DC01
CIA1_ICR = $DC0D
SCREEN = $0400
COLRAM = $D800
COLOFF = COLRAM-SCREEN
.ifdef C128
VDC_A  = VIC+$600     ; (128) the VDC, $D600: its register (write), status
VDC_D  = VDC_A+1      ;  (read), and the register's value (written so for
                      ;  abuild.py's name scan, which would take D600 for one)
.endif

T      = $22          ; scratch (used by generated condition tests)
IA     = $22          ; intrinsic subroutine arguments IA..IA+7
ARG    = $FB          ; FREKZP
PTR    = $FD
QUIT_ZP_AT = $02      ; zero page kept and given back: $02-$2A
QUIT_ZP_N  = 41
IBUF   = BUF
DATATOP = $5000       ; compiled programs' code and data end here
CR_RAM0 = $0E         ; (C128) MMU: RAM 0 up to $BFFF, the I/O, the KERNAL's ROMs

; ---------------- arithmetic ----------------
rt_add: CLC
        ADC ARG
        PHA
        TXA
        ADC ARG+1
        TAX
        PLA
        RTS
rt_sub: SEC
        SBC ARG
        PHA
        TXA
        SBC ARG+1
        TAX
        PLA
        RTS
rt_neg: EOR #$FF
        CLC
        ADC #1
        PHA
        TXA
        EOR #$FF
        ADC #0
        TAX
        PLA
        RTS
rt_mul: STA M0
        STX M1
        LDA #0
        STA M2
        STA M3
        LDY #16
mul1:   LSR ARG+1
        ROR ARG
        BCC mul2
        CLC
        LDA M2
        ADC M0
        STA M2
        LDA M3
        ADC M1
        STA M3
mul2:   ASL M0
        ROL M1
        DEY
        BNE mul1
        LDA M2
        LDX M3
        RTS
sdprep: STA M0
        STX M1
        LDA ARG
        ORA ARG+1
        BNE sd1
        JSR rt_prs
        .byte 13,"?DIVISION BY ZERO",13,0
        JMP rt_stop
sd1:    TXA
        STA M6
        EOR ARG+1
        STA M5
        LDA M1
        BPL sd2
        LDA M0
        LDX M1
        JSR rt_neg
        STA M0
        STX M1
sd2:    LDA ARG+1
        BPL sd3
        LDA ARG
        LDX ARG+1
        JSR rt_neg
        STA ARG
        STX ARG+1
sd3:    LDA #0
        STA M2
        STA M3
        LDY #16
sd4:    ASL M0
        ROL M1
        ROL M2
        ROL M3
        SEC
        LDA M2
        SBC ARG
        TAX
        LDA M3
        SBC ARG+1
        BCC sd5
        STA M3
        STX M2
        INC M0
sd5:    DEY
        BNE sd4
        RTS
rt_div: JSR sdprep
        LDA M0
        LDX M1
        BIT M5
        BPL dv1
        JMP rt_neg
dv1:    RTS
rt_mod: JSR sdprep
        LDA M2
        LDX M3
        BIT M6
        BPL dv1
        JMP rt_neg
rt_pow: STA PWB
        STX PWB+1
        LDA ARG
        STA PWC
        LDA ARG+1
        STA PWC+1
        LDA #1
        STA PWR
        LDA #0
        STA PWR+1
        LDA PWC+1
        BMI pwz
pw1:    LDA PWC
        ORA PWC+1
        BEQ pwd
        LDA PWB
        STA ARG
        LDA PWB+1
        STA ARG+1
        LDA PWR
        LDX PWR+1
        JSR rt_mul
        STA PWR
        STX PWR+1
        LDA PWC
        BNE pw2
        DEC PWC+1
pw2:    DEC PWC
        JMP pw1
pwd:    LDA PWR
        LDX PWR+1
        RTS
pwz:    LDA #0
        TAX
        RTS

; ---------------- comparisons and logic (result 0/1) ----------------
rt_eq:  CMP ARG
        BNE rfalse
        CPX ARG+1
        BNE rfalse
rtrue:  LDA #1
        LDX #0
        RTS
rfalse: LDA #0
        TAX
        RTS
rt_ne:  JSR rt_eq
        EOR #1
        RTS
rt_lt:  CMP ARG
        TXA
        SBC ARG+1
        BVC lt1
        EOR #$80
lt1:    BMI rtrue
        BPL rfalse
rt_ge:  JSR rt_lt
        EOR #1
        RTS
rt_gt:  STA M0
        STX M1
        LDA ARG
        LDX ARG+1
        LDY M0
        STY ARG
        LDY M1
        STY ARG+1
        JMP rt_lt
rt_le:  JSR rt_gt
        EOR #1
        RTS
rt_land: STX T
        ORA T
        BEQ rfalse
        LDA ARG
        ORA ARG+1
        BEQ rfalse
        BNE rtrue
rt_lor: STX T
        ORA T
        BNE rtrue
        LDA ARG
        ORA ARG+1
        BNE rtrue
        BEQ rfalse
rt_not: STX T
        ORA T
        BEQ rtrue
        BNE rfalse

; ---------------- memory access ----------------
rt_ld:  STA PTR
        STX PTR+1
        LDY #1
        LDA (PTR),Y
        TAX
        DEY
        LDA (PTR),Y
        RTS
rt_st:  LDY #0
        LDA ARG
        STA (PTR),Y
        INY
        LDA ARG+1
        STA (PTR),Y
        RTS
rt_ea:  SEC                     ; AX = ARG + (AX-1)*2
        SBC #1
        STA PTR
        TXA
        SBC #0
        STA PTR+1
        ASL PTR
        ROL PTR+1
        CLC
        LDA PTR
        ADC ARG
        PHA
        LDA PTR+1
        ADC ARG+1
        TAX
        PLA
        RTS

; ---------------- output ----------------
rt_pri: PHA
        LDA #32
        JSR CHROUT
        PLA
        CPX #$80
        BCC rt_pru
        PHA
        LDA #45
        JSR CHROUT
        PLA
        JSR rt_neg
rt_pru: STA M0
        STX M1
        LDA #0                  ; rt_prz: M0/M1; A not 0: all five digits
rt_prz: STA M2
        LDY #0
pu1:    LDX #48
pu2:    SEC
        LDA M0
        SBC p10lo,Y
        STA M3
        LDA M1
        SBC p10hi,Y
        BCC pu3
        STA M1
        LDA M3
        STA M0
        INX
        BNE pu2
pu3:    CPX #48
        BNE pu4
        LDA M2
        BNE pu4
        CPY #4
        BNE pu5
pu4:    TXA
        STY M4
        JSR CHROUT
        LDY M4
        LDA #1
        STA M2
pu5:    INY
        CPY #5
        BNE pu1
        RTS
p10lo:  .byte <10000,<1000,<100,<10,<1
p10hi:  .byte >10000,>1000,>100,>10,>1
rt_nl:  LDA #13
        JMP CHROUT
rt_prs: PLA                     ; print zero-terminated string after the JSR
        STA PTR
        PLA
        STA PTR+1
ps1:    INC PTR
        BNE ps2
        INC PTR+1
ps2:    LDY #0
        LDA (PTR),Y
        BEQ ps3
        JSR CHROUT
        JMP ps1
ps3:    LDA PTR+1
        PHA
        LDA PTR
        PHA
        RTS

; ---------------- input ----------------
rt_rdbeg: LDA #0
        STA IBLEN
        STA IBPOS
        RTS
rt_rdi: LDX IBPOS
ri1:    CPX IBLEN
        BCC ri2
        LDA RDF                 ; (0.15) from a file (rt_fin): no "? ", no echo
        BNE qrf1
        LDA #63
        JSR CHROUT
        LDA #32
        JSR CHROUT
qrf1:    LDA #0
        STA IBLEN
rl1:    LDA RDF
        BEQ qrl1k
        LDA RST                 ; the file's end (or an error): what was read
        BNE qrleof
qrl1k:   JSR rt_getc
        CMP #13
        BEQ rl2
        LDX IBLEN
        CPX #88
        BCS rl1
        STA IBUF,X
        INC IBLEN
        JMP rl1
rl2:    LDA RDF
        BNE qrl3
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
qrl3:    LDA #0
        STA IBPOS
        JMP rt_rdi
qrleof:  LDA IBLEN
        BNE qrl3
        TAX                     ; nothing left: 0
        RTS
ri2:    LDA IBUF,X
        CMP #45
        BEQ ri3
        CMP #48
        BCC ri2s
        CMP #58
        BCC ri3
ri2s:   INX
        JMP ri1
ri3:    LDY #0
        STY M2
        STY M0
        STY M1
        CMP #45
        BNE ri4
        INC M2
        INX
ri4:    CPX IBLEN
        BCS ri6
        LDA IBUF,X
        SEC
        SBC #48
        BCC ri6
        CMP #10
        BCS ri6
        PHA
        LDA M0
        STA M3
        LDA M1
        STA M4
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        CLC
        LDA M0
        ADC M3
        STA M0
        LDA M1
        ADC M4
        STA M1
        ASL M0
        ROL M1
        PLA
        CLC
        ADC M0
        STA M0
        BCC ri5
        INC M1
ri5:    INX
        JMP ri4
ri6:    STX IBPOS
        LDA M0
        LDX M1
        LDY M2
        BEQ ri7
        JMP rt_neg
ri7:    RTS

; ---------------- program start / stop ----------------
rt_init: PLA                    ; JSR rt_init / .word datalow
        STA PTR
        PLA
        STA PTR+1
        LDY #1
        LDA (PTR),Y
        STA M0
        INY
        LDA (PTR),Y
        STA M1
        INY                     ; (0.15) the code's end: FRE(), the bytes
        LDA (PTR),Y             ;  between it and the data
        STA FREB
        INY
        LDA (PTR),Y
        STA FREB+1
        SEC
        LDA M0
        SBC FREB
        STA FREB
        LDA M1
        SBC FREB+1
        STA FREB+1
        CLC
        LDA PTR
        ADC #4
        TAX
        LDA PTR+1
        ADC #0
        PHA
        TXA
        PHA
        TSX
        INX
        INX
        STX SAVESP
        LDA M0
        STA PTR
        LDA M1
        STA PTR+1
        LDY #0
zi1:    LDA PTR+1
        CMP #>DATATOP
        BCS zi2
        LDA #0
        STA (PTR),Y
        INC PTR
        BNE zi1
        INC PTR+1
        BNE zi1
zi2:    LDA TIME+2
        STA SEED
        LDA TIME+1
        ORA #1
        STA SEED+1
        LDA #0
        STA IBLEN
        STA IBPOS
        JSR sndinit
        JMP rt_tset
rt_stop: LDX SAVESP
        TXS
        LDA #0
        STA SID+4
.ifdef FMOUSE
        STA SID+11              ; (0.18: NOTE's voices 2 and 3 too)
        STA SID+18
.endif
        RTS
rt_brk: JSR STOP
        BEQ bk1
        RTS
bk1:    JSR rt_prs
        .byte 13,"BREAK",13,0
        JMP rt_stop

; ---------------- intrinsic functions ----------------
rt_abs: CPX #$80
        BCC ab1
        JMP rt_neg
ab1:    RTS
rt_min: JSR mmsave
        JSR rt_lt
        JMP mm
rt_max: JSR mmsave
        JSR rt_gt
mm:     CMP #1
        BEQ mma
        LDA M6
        LDX M7
        RTS
mma:    LDA PWB
        LDX PWB+1
        RTS
mmsave: STA PWB
        STX PWB+1
        LDY ARG
        STY M6
        LDY ARG+1
        STY M7
        RTS
rt_peek: STA PTR
        STX PTR+1
        LDY #0
        LDA (PTR),Y
        LDX #0
        RTS
rt_rnd: STA ARG
        STX ARG+1
        ORA ARG+1               ; (1 to 0: 0)
        BEQ rn1
        LDA SEED+1
        LSR
        LDA SEED
        ROR
        EOR SEED+1
        STA SEED+1
        ROR
        EOR SEED
        STA SEED
        EOR SEED+1
        STA SEED+1
        AND #$7F
        TAX
        LDA SEED
        JSR rt_mod
        CLC
        ADC #1
        BCC rn1
        INX
rn1:    RTS
; the timer, as BASIC's TI: jiffies (1/60 s, the KERNAL's clock TIME)
; since the program started (rt_tset: sys_init, RUN); A/X/Y low to high
rt_tset: PHP
        SEI
        LDA TIME+2
        STA TI0
        LDA TIME+1
        STA TI0+1
        LDA TIME
        STA TI0+2
        PLP
        RTS
rt_ti:  PHP
        SEI
        SEC
        LDA TIME+2
        SBC TI0
        STA M0
        LDA TIME+1
        SBC TI0+1
        TAX
        LDA TIME
        SBC TI0+2
        TAY
        PLP
        LDA M0
        RTS
rt_key: JSR GETIN
        LDX #0
        RTS
rt_joy: CMP #1
        BNE jy2
        LDA CIA1_PRB
        JMP jy3
jy2:    LDA CIA1_PRA
jy3:    EOR #$FF
        AND #$1F
        LDX #0
        RTS
.ifdef FMOUSE
; ---------------- MOUSE(N) (FORTRAN 0.16): a 1351 in port 1 ----------------
; The first MOUSE() puts ms_irq in front of the IRQ (CINV), as run64's
; ports.inc does (docs/GUI.md, The pointer in the IRQ): once a frame, first
; thing, the SID's POT lines (port 1's: the keyboard scan leaves CIA 1's
; port A at $7F) and the buttons; the movement is added up until asked
; for. MOUSE(1), MOUSE(2): X, Y moved since last asked (down is +);
; MOUSE(3): buttons held or pressed since, 1 left, 2 right; MOUSE(0): 1
; once a mouse has moved. rt_fclall (the program's end, BREAK) and
; sys_back, rt_nmi (qu_cinv) put CINV back.
SID_POTX = SID+25
SID_POTY = SID+26
rt_mouse: PHA
        JSR ms_on
        PLA
        CPX #0
        BNE mq_msz
        TAY
        PHP
        SEI
        LDX #0
        DEY
        BEQ mq_msx
        DEY
        BEQ mq_msy
        DEY
        BEQ mq_msb
        LDA MS_SEEN             ; MOUSE(0)
        PLP
        RTS
mq_msx:    LDA MS_AX
        STX MS_AX
        JMP mq_mss
mq_msy:    LDA MS_AY
        STX MS_AY
mq_mss:    PLP
        CMP #$80                ; (signed: X the high byte)
        BCC mq_ms9
        DEX
mq_ms9:    RTS
mq_msb:    LDA MS_LAT              ; $10 left (fire), $01 right (up)
        LSR
        STA M0
        LDA MS_HELD
        STA MS_LAT
        LDA #0
        ROL                     ; (the right one: 2)
        ASL
        LDY M0
        CPY #8
        BCC mq_msb1
        ORA #1
mq_msb1:   PLP
        RTS
mq_msz:    LDA #0
        TAX
        RTS
ms_on:  LDA CINV+1
        CMP #>ms_irq
        BNE mq_mo1
        LDA CINV
        CMP #<ms_irq
        BEQ mq_mo9
mq_mo1:    JSR mk_on
        PHP
        SEI
        LDA CINV
        STA MS_OLD
        LDA CINV+1
        STA MS_OLD+1
        LDA #<ms_irq
        STA CINV
        LDA #>ms_irq
        STA CINV+1
        LDA #2                  ; two frames' lines taken as they are
        STA MS_SKIP
        LDA #0
        STA MS_AX
        STA MS_AY
        STA MS_LAT
        STA MS_HELD
        STA MS_SEEN
        PLP
mq_mo9:    RTS
ms_off: JSR mk_off
        LDA CINV+1
        CMP #>ms_irq
        BNE mq_mf9
        LDA CINV
        CMP #<ms_irq
        BNE mq_mf9
        PHP
        SEI
        LDA MS_OLD
        STA CINV
        LDA MS_OLD+1
        STA CINV+1
        PLP
mq_mf9:    RTS
ms_irq: LDA SID_POTX             ; the POT lines first (then port 1's
        STA MS_PX               ;  no more: $DC00 changes)
        LDA SID_POTY
        STA MS_PY
        LDA #$FF                ; the buttons: the keyboard's lines high
        STA CIA1_PRA
        LDA CIA1_PRB
        EOR #$FF
        AND #$11
        STA MS_HELD
        ORA MS_LAT
        STA MS_LAT
        LDA MS_SKIP
        BEQ mq_msi1
        DEC MS_SKIP             ; (the first: where the mouse is)
        LDA MS_PX
        STA MS_X
        LDA MS_PY
        STA MS_Y
        JMP mq_msi9
mq_msi1:   LDA MS_PX
        LDY MS_X
        JSR ms_d
        STY MS_X
        LDX #0
        JSR ms_add
        LDA MS_PY
        LDY MS_Y
        JSR ms_d
        STY MS_Y
        EOR #$FF                ; (the 1351's y counts up: down is +)
        CLC
        ADC #1
        LDX #1
        JSR ms_add
mq_msi9:   LDA #$7F                ; port 1's POT lines again
        STA CIA1_PRA
        JMP (MS_OLD)
; ms_add: A = a frame's movement, added to MS_AX,X (not past 127)
ms_add: TAY
        BEQ mq_ma9
        LDA #1
        STA MS_SEEN
        TYA
        CLC
        ADC MS_AX,X
        BVS mq_ma9
        STA MS_AX,X
mq_ma9:    RTS
; ms_d: A = a POT line, Y = the last -> A = the movement, Y = the one to
; keep: the 1351 counts in bits 1-6 (mod 64), bit 0 is noise (ports.inc's
; mdelta, the 1351's manual)
ms_d:   STY MS_T1
        STA MS_T2
        SEC
        SBC MS_T1
        AND #$7F
        CMP #$40
        BCS mq_msd1
        LSR
        BEQ mq_msd0
        LDY MS_T2
        RTS
mq_msd1:   ORA #$C0
        CMP #$FF
        BEQ mq_msd0
        SEC
        ROR
        LDY MS_T2
        RTS
mq_msd0:   LDA #0
        RTS
; mk_on: a button held is no key (0.85; the user: SKETCH ended at a click):
; in port 1 it pulls a keyboard line low, which the KERNAL's scan takes for
; a key. mk_key, in front of the decoding (KEYLOG), says there is none, as
; run64's ports.inc does. mk_off: the vector as it was.
mk_on:  LDA KEYLOG+1
        CMP #>mk_key
        BEQ mk_9
        PHP
        SEI
        STA MK_OLD+1
        LDA KEYLOG
        STA MK_OLD
        LDA #<mk_key
        STA KEYLOG
        LDA #>mk_key
        STA KEYLOG+1
        PLP
mk_9:   RTS
mk_off: LDA KEYLOG+1
        CMP #>mk_key
        BNE mk_9
        PHP
        SEI
        LDA MK_OLD
        STA KEYLOG
        LDA MK_OLD+1
        STA KEYLOG+1
        PLP
        RTS
mk_key: LDA #$FF                ; the lines now, or as the frame began
        STA CIA1_PRA
        LDA CIA1_PRB
        EOR #$FF
        ORA MS_HELD
        AND #$11
        BEQ mk_1
        LDA #0
        STA SHFLAG
        LDA #NOKEY
        STA SFDX
mk_1:   LDA SFDX
        JMP (MK_OLD)
.endif

; ---------------- intrinsic subroutines (args in IA) ----------------
rt_poke: JSR took
        LDY #0
        LDA IA+2
        STA (IA),Y
        RTS
rt_cls: JSR took
        LDA #147
        JMP CHROUT
rt_color: JSR took
        LDA IA
        STA PF_BORDER
        LDA IA+2
        STA PF_BG
.ifdef C128
        BIT qu_80               ; (80 columns: the VDC's background too)
        BPL rco9
        LDX #26
        JSR vdc_get
        AND #$F0
        STA qu_t
        LDA IA+2
        AND #15
        TAX
        LDA vdctab,X
        ORA qu_t
        LDX #26
        JMP vdc_set
rco9:
.endif
        RTS
rt_ink: JSR took
        LDA IA
.ifdef C128
        JMP ink_set
.else
        STA COLOR
        RTS
.endif
rt_locate: JSR took
        LDX IA
        LDY IA+2
        CLC
        JMP PLOT
rt_plot: JSR took
        LDA IA+1
        ORA IA+3
        BNE pl9
        LDA IA+2
        LDY IA
        JSR rt_scrad
        BCS pl9
        LDA IA+4
.ifdef C128
        JSR scr_st
        JSR rt_coladr
        LDA IA+6
        JSR col_st
.else
        STA (PTR),Y
        JSR rt_coladr
        LDA IA+6
        STA (PTR),Y
.endif
pl9:    RTS
.ifdef FORTRAN
; ---------------- several characters at once (FORTRAN 0.18, COBOL 0.16) ----
; straight into the screen and colour RAM as PLOT does, no CHROUT; clipped
; at the line's end. IA the column, IA+2 the row, IA+6 the colour, IA+4
; the count, ARG the characters: TXM $80 PETSCII bytes (TEXT), 0 words of
; screen codes (FORTRAN's PLOTS, an INTEGER array).
; FORTRAN's TEXT: JSR rt_text / .byte the length, the PETSCII, 0
rt_text: PLA
        STA ARG
        PLA
        STA ARG+1
        LDY #1
        LDA (ARG),Y
        STA IA+4
        CLC                     ; back after the 0
        ADC ARG
        TAX
        LDA ARG+1
        ADC #0
        TAY
        TXA
        CLC
        ADC #2
        TAX
        TYA
        ADC #0
        PHA
        TXA
        PHA
        CLC
        LDA ARG
        ADC #2
        STA ARG
        BCC rt_txs0
        INC ARG+1
rt_txs0: LDA #0
        STA IA+5
rt_txs: LDA #$80
        .byte $2C               ; (BIT abs: skips the LDA #0)
rt_plots: LDA #0
        STA TXM
        JSR took
.ifdef C128
        BIT qu_80               ; 80 columns: a character at a time (the VDC)
        BMI qzx1
.endif
        LDA IA+1                ; the screen RAM: the row's place found once
        ORA IA+3
        BNE qzf0
        LDA IA+2
        LDY IA
        JSR rt_scrad
        BCS qzf0
        SEC                     ; TXL: the room to the line's end
        LDA #40
        SBC IA
        STA TXL
        LDX #0
qzf1:   LDA IA+4
        ORA IA+5
        BEQ qzf8
        CPX TXL
        BCS qzf8
        LDY #0
        LDA (ARG),Y
        BIT TXM
        BPL qzf2
        JSR pet2scr
        BCS qzf3
qzf2:   PHA
        TXA
        TAY
        PLA
        STA (PTR),Y
        INX
qzf3:   JSR qztxinc
        BIT TXM
        BMI qzf4
        JSR qztxinc
qzf4:   LDA IA+4
        BNE qzf5
        DEC IA+5
qzf5:   DEC IA+4
        JMP qzf1
qzf0:   RTS
qzf8:   STX TXL                 ; then the colours of those written
        TXA
        BEQ qzf0
        JSR rt_coladr
        LDY #0
        LDA IA+6
qzf9:   STA (PTR),Y
        INY
        CPY TXL
        BNE qzf9
        RTS
.ifdef C128
; 80 columns (the user: "can be sped up greatly by not changing VDCs
; register and just write many bytes"): the address set once (registers
; 18, 19), register 31 chosen once, the characters a stream to $D601 (the
; VDC counts on); then the attributes the same way, one stream. Their top
; bits (the character set, reverse ...) from the row's first cell.
qzx8:   RTS
qzx1:   LDA IA+1
        ORA IA+3
        BNE qzx8
        LDA IA+2
        LDY IA
        JSR rt_scrad            ; PTR: the VDC's address
        BCS qzx8
        LDA PTR
        STA M4
        LDA PTR+1
        STA M5
        JSR rt_coladr           ; the attribute: the old top bits, the colour
        JSR vdc_at
        LDX #31
        JSR vdc_get
        AND #$F0
        STA TXC
        LDA IA+6
        AND #15
        TAX
        LDA vdctab,X
        ORA TXC
        STA TXC
        LDA M4
        STA PTR
        LDA M5
        STA PTR+1
        JSR vdc_at
        LDA #31
        STA VDC_A
        SEC
        LDA #80
        SBC IA
        STA TXL
        LDX #0
qzx2:   LDA IA+4
        ORA IA+5
        BEQ qzx6
        CPX TXL
        BCS qzx6
        LDY #0
        LDA (ARG),Y
        BIT TXM
        BPL qzx3
        JSR pet2scr
        BCS qzx4
qzx3:   BIT VDC_A
        BPL qzx3
        STA VDC_D
        INX
qzx4:   JSR qztxinc
        BIT TXM
        BMI qzx5
        JSR qztxinc
qzx5:   LDA IA+4
        BNE qzx5a
        DEC IA+5
qzx5a:  DEC IA+4
        JMP qzx2
qzx6:   STX TXL                 ; the attributes of those written
        TXA
        BEQ qzx9
        JSR rt_coladr
        JSR vdc_at
        LDA #31
        STA VDC_A
        LDX TXL
        LDA TXC
qzx7:   BIT VDC_A
        BPL qzx7
        STA VDC_D
        DEX
        BNE qzx7
.endif
qzx9:   RTS
qztxinc: INC ARG
        BNE qzx9
        INC ARG+1
        RTS
; a PETSCII character -> its screen code; carry set: none (a control code)
pet2scr: CMP #$20
        BCC qzps9
        CMP #$40
        BCC qzps8
        CMP #$60
        BCC qzps4
        CMP #$80
        BCC qzps2
        CMP #$A0
        BCC qzps9
        CMP #$C0
        BCC qzps4
        CMP #$FF
        BEQ qzps5
        SBC #$7F                ; (carry clear: $80)
        CLC
        RTS
qzps2:   SBC #$1F                ; (carry clear: $20)
        CLC
        RTS
qzps4:   SEC
        SBC #$40
qzps8:   CLC
        RTS
qzps5:   LDA #$5E                ; (pi)
        CLC
        RTS
qzps9:   SEC
        RTS
.endif
rt_wait:
wt1:    LDA IA
        ORA IA+1
        BEQ wt9
        LDA TIME+2
wt2:    CMP TIME+2
        BEQ wt2
        JSR rt_brk
        LDA IA
        BNE wt3
        DEC IA+1
wt3:    DEC IA
        JMP wt1
wt9:    RTS
rt_sound: JSR took
.ifdef FMOUSE
        JSR qnt0              ; (0.18) NOTE's, then the wait
.else
        LDA IA                ; freq register = Hz * 17
        STA M0
        LDA IA+1
        STA M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        LDX SVOF              ; (0.15) the voice, volume, waveform chosen
        CLC
        LDA M0
        ADC IA
        STA SID,X
        LDA M1
        ADC IA+1
        STA SID+1,X
        LDA SVOL
        STA SID+24
        LDA #$00
        STA SID+5,X
        LDA #$F4
        STA SID+6,X
        LDA SWAV
        ORA #1
        STA SID+4,X
.endif
        LDA IA+2
        STA IA
        LDA IA+3
        STA IA+1
        JSR rt_wait
        LDX SVOF
        LDA SWAV
        STA SID+4,X
        RTS
sndinit: LDA #15               ; SOUND's: voice 1, volume 15, a triangle
        STA SVOL
        LDA #$10
        STA SWAV
        LDA #0
        STA SVOF
        RTS
.ifdef FMOUSE
; ---------------- FORTRAN 0.18's own (FMOUSE: only build.py defines it) ----
; NOTE(HZ): SOUND's note that does not wait: the pitch, the gate on, back at
; once (the voice, volume, waveform: VOICE, VOLUME, WAVE). NOTE(0): this
; voice's gate off (its release). QUIET: all three voices' gates off.
rt_note: JSR took
        LDA IA
        ORA IA+1
        BEQ qnt9
qnt0:   LDA IA                ; freq register = Hz * 17, as SOUND's
        STA M0
        LDA IA+1
        STA M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        ASL M0
        ROL M1
        LDX SVOF
        CLC
        LDA M0
        ADC IA
        STA SID,X
        LDA M1
        ADC IA+1
        STA SID+1,X
        LDA SVOL
        STA SID+24
        LDA #$00
        STA SID+5,X
        LDA #$F4
        STA SID+6,X
        LDA SWAV
        ORA #1
        STA SID+4,X
        RTS
qnt9:   LDX SVOF
        LDA SWAV
        STA SID+4,X
        RTS
rt_quiet: LDA SWAV
        STA SID+4
        STA SID+11
        STA SID+18
        RTS
; B(I,J) of an array whose first dimension is N1 (column-major, as FORTRAN):
; AX = I, ARG = J, Y = N1 -> AX = I + (J-1)*N1, the 1-D subscript (rt_ea's)
rt_ix2: STA M4
        STX M5
        STY M0
        SEC
        LDA ARG
        SBC #1
        STA M1
        LDA ARG+1
        SBC #0
        STA M2
qix1:   LSR M0
        BCC qix2
        CLC
        LDA M4
        ADC M1
        STA M4
        LDA M5
        ADC M2
        STA M5
qix2:   LDA M0
        BEQ qix3
        ASL M1
        ROL M2
        JMP qix1
qix3:   LDA M4
        LDX M5
        RTS
; B(I,J) of an array of the program's own: AX = I, ARG = J, PTR = B;
; under B its column table, T(J) at B-2*J: the address of B(0,J)
rt_ea2: STA M4
        STX M5
        LDA ARG
        ASL
        STA M0
        LDA ARG+1
        ROL
        STA M1
        SEC
        LDA PTR
        SBC M0
        STA PTR
        LDA PTR+1
        SBC M1
        STA PTR+1
        ASL M4
        ROL M5
        LDY #0
        CLC
        LDA (PTR),Y
        ADC M4
        PHA
        INY
        LDA (PTR),Y
        ADC M5
        TAX
        PLA
        RTS
; the column table filled at the start: AX = B, ARG = N1, Y = N2
rt_tab2: STY M2
        SEC
        SBC #2
        STA PTR
        STA M4
        TXA
        SBC #0
        STA PTR+1
        STA M5
        LDA ARG
        ASL
        STA M0
        LDA #0
        ROL
        STA M1
qtb1:   LDY #0
        LDA M4
        STA (PTR),Y
        INY
        LDA M5
        STA (PTR),Y
        CLC
        LDA M4
        ADC M0
        STA M4
        LDA M5
        ADC M1
        STA M5
        SEC
        LDA PTR
        SBC #2
        STA PTR
        BCS qtb2
        DEC PTR+1
qtb2:   DEC M2
        BNE qtb1
        RTS
; DATA's initial values, set once at the start (the compiler calls this for
; each DATA item before the main program): AX = the block, its first word
; the item's address - 3, then the count of bytes + 2, then the values
rt_data: STA PTR
        STX PTR+1
        LDY #0
        LDA (PTR),Y
        STA ARG
        INY
        LDA (PTR),Y
        STA ARG+1
        INY
        LDA (PTR),Y
        STA M0
        INY
qda1:   LDA (PTR),Y
        STA (ARG),Y
        CPY M0
        INY
        BCC qda1
        RTS
.endif

; ---------------- start and end (a port of run64's common/app.inc) -------
; sys_init: keeps the stack pointer of the SYS, BASIC's zero page $02-$2A,
; the VIC-II registers, COLOR, MODE, CINV and R6510.
; ---------------- files, the drive, the clock, SYS (0.15; all three) -------
; rt_scrad: A = a row, Y = a column -> PTR its place on the screen, Y = 0;
; carry set when it is off the screen. rt_coladr: PTR to its colour.
rt_scrad: CMP #25
        BCS qsa9
.ifdef C128
        BIT qu_80
        BMI qsa80
.endif
        CPY #40
        BCS qsa9
        STA PTR
        LDA #0
        STA PTR+1
        ASL PTR
        ASL PTR
        ASL PTR
        LDA PTR
        STA M0
        ASL PTR
        ROL PTR+1
        ASL PTR
        ROL PTR+1
        TYA
        CLC
        ADC M0
        ADC PTR
        STA PTR
        LDA PTR+1
        ADC #>SCREEN
        STA PTR+1
        LDY #0
        CLC
qsa9:    RTS
.ifdef C128
; (128) on 80 columns: the VDC's RAM, row * 80 + column on from its screen
; (register 12); rt_coladr to the attributes (register 20). scr_ld,
; scr_st, col_ld, col_st: the byte, the colour (the VIC's 0-15) at PTR,
; on either screen; ink_set, ink_get, pap_get: COLOR and the paper as the
; VIC's colours (the VDC's: vdctab, the editor's own table)
qsa80:   CPY #80
        BCS qsa9
        STA M0
        ASL
        ASL
        ADC M0
        STA PTR
        LDA #0
        STA PTR+1
        LDX #4
qsa81:   ASL PTR
        ROL PTR+1
        DEX
        BNE qsa81
        TYA
        CLC
        ADC PTR
        STA PTR
        LDA PTR+1
        ADC qu_vs
        STA PTR+1
        LDY #0
        CLC
        RTS
rt_coladr: BIT qu_80
        BPL qca40
        LDA PTR+1
        SEC
        SBC qu_vs
        CLC
        ADC qu_va
        STA PTR+1
        RTS
qca40:
.else
rt_coladr:
.endif
        LDA PTR+1
        CLC
        ADC #>COLOFF
        STA PTR+1
        RTS
.ifdef C128
scr_ld:  BIT qu_80
        BMI sld80
        LDA (PTR),Y
        RTS
sld80:   JSR vdc_at
        LDX #31
        JMP vdc_get
scr_st:  BIT qu_80
        BMI sst80
        STA (PTR),Y
        RTS
sst80:   PHA
        JSR vdc_at
        PLA
        LDX #31
        JMP vdc_set
col_ld:  JSR scr_ld
        AND #15
        BIT qu_80
        BMI v2vic
        RTS
col_st:  BIT qu_80
        BPL scr_st
        AND #15
        TAX
        LDA vdctab,X
        STA qu_t
        JSR scr_ld
        AND #$F0
        ORA qu_t
        JMP scr_st
ink_set: BIT qu_80
        BMI iks80
        STA COLOR
        RTS
iks80:   AND #15
        TAX
        LDA COLOR
        AND #$F0
        ORA vdctab,X
        STA COLOR
        RTS
ink_get: LDA COLOR
        AND #15
        BIT qu_80
        BMI v2vic
        RTS
pap_get: LDA PF_BG
        AND #15
        BIT qu_80
        BPL v2v9
        LDX #26
        JSR vdc_get
        AND #15
v2vic:   LDX #15                 ; the VDC's colour A -> the VIC's
v2v1:    CMP vdctab,X
        BEQ v2v2
        DEX
        BNE v2v1
v2v2:    TXA
v2v9:    RTS
vdctab:  .byte 0,15,8,7,11,4,2,13,10,12,9,1,6,5,3,14
; vdccur: on 80 columns the VDC's cursor on where the editor's is (PNT,
; PNTR), as the editor's CHRIN turns it on (fkwait waits before it)
vdccur:  BIT qu_80
        BPL vcu9
        CLC
        LDA PNT
        ADC PNTR
        PHA
        LDA PNT+1
        ADC #0
        LDX #14
        JSR vdc_set
        PLA
        INX
        JSR vdc_set
        LDA CURMOD
        LDX #10
        JMP vdc_set
vcu9:    RTS
vdc_at:  LDA PTR+1               ; the VDC's address: PTR
        LDX #18
        JSR vdc_set
        LDA PTR
        INX
vdc_set: STX VDC_A               ; register X = A
vds1:    BIT VDC_A
        BPL vds1
        STA VDC_D
        RTS
vdc_get: STX VDC_A               ; A = register X
vdg1:    BIT VDC_A
        BPL vdg1
        LDA VDC_D
        RTS
.endif
; io_slow: 1 MHz while the drives are used; io_fast: the speed back (0.19,
; the user's U64: "breakout.for ... ?syntax error in 660", then 740, 760:
; the source read through CHRIN at 48 MHz came in with wrong bytes, as
; imon's directory did, README.md 2026-12-10). Only around the drive's
; calls (the user: "make should run fast while it's thinking"): the
; runtime's OPEN, DOS, READ and WRITE statements, CLOSE; the editors' LOAD,
; SAVE, DIR and MAKE's writing (open15 .. close15 or the prompt). TB_REG
; reads $FF without a U64's turbo registers (a C64, a C128, VICE): nothing
; done. io_fast keeps A and the flags
TB_REG = $D031
io_slow: BIT IOSF
        BMI ios9
        LDA TB_REG
        CMP #$FF
        BEQ ios9
        STA IOSV
        LDA #0
        STA TB_REG
        LDA #$80
        STA IOSF
ios9:   RTS
io_fast: PHP
        BIT IOSF
        BPL iof9
        PHA
        LDA IOSV
        STA TB_REG
        LDA #0
        STA IOSF
        PLA
iof9:   PLP
        RTS
.ifdef KFILES
; (APL: its own KERNAL calls still, docs/FILEAPI.md: no room for the stub)
; rt_fopen: open file A (its secondary address the same) on drive FA, the
; name at PTR (0 at its end; ",S,W" and the like in it) -> A = the drive's
; error number (rt_dst)
rt_fopen: STA FLFN
        JSR io_slow
        LDA FLFN
        JSR CLOSE
        JSR qfnam
        LDA FLFN
        TAY
        JSR qfdev
        JSR OPEN
        JSR qdst
        JMP io_fast
.else
; ---------------- files: the file API (0.80, docs/FILEAPI.md) ----------------
; f_call: Y = FN_OPEN ... FN_CLOSE, A/X = the FCB: xdos64's files library
; when the first call finds it there (fprobe: fx_call, the C64's builds),
; else the stub (fs_call, common/fstub.inc: the KERNAL's, as on the C128).
; One FCB for all (RTFCB): the serial bus keeps nothing in it between
; calls, so rt_fcb fills it for the file at each call; its buffer, length
; and stop byte are rt_getc's and rt_fout's (RBP, RBN, RSTOP)
FS_FNLEN = $B7        ; the KERNAL's FNLEN (LA, SA, FA, FNADR after it)
        .include "fstub.inc"
RBP    = RTFCB+FC_BUF
RBN    = RTFCB+FC_LEN
RSTOP  = RTFCB+FC_STOP
.ifdef C128
f_call: JMP fs_call
.else
f_call: JMP fprobe
XSIG   = $CDFE        ; xdos64's stub (common/ultapi.inc): "XU", the stub,
XSTUB  = $CE00        ;  the function it calls
XFN    = $CC0E
UF_FOPEN = 32         ; uf_f_open (ultapi.inc; API 11, xdos64 0.25)
fx_call: PHA
        TYA
        CLC
        ADC #UF_FOPEN
        STA XFN
        PLA
        JMP XSTUB
; fprobe: f_call to xdos64's library when it answers (an f_close of file
; 0: fpz, FA 8), else to the stub; then the call
fprobe: PHA
        TXA
        PHA
        TYA
        PHA
        LDA #<fs_call
        LDX #>fs_call
        JSR fap1
        LDA XSIG
        CMP #'X'
        BNE fap9
        LDA XSIG+1
        CMP #'U'
        BNE fap9
        LDA #<fpz
        LDX #>fpz
        LDY #FN_CLOSE
        JSR fx_call
        BCS fap9
        LDA #<fx_call
        LDX #>fx_call
        JSR fap1
fap9:   PLA
        TAY
        PLA
        TAX
        PLA
        JMP f_call
fap1:   STA f_call+1
        STX f_call+2
        RTS
fpz:    .byte 0, 0, 0, 8, 0, 0
.endif
; rt_fcb: RTFCB for file A on drive FA (8 when lower); rt_fdo: f_call
; with RTFCB, Y the function
rt_fcb: STA RTFCB+FC_LFN
        STA RTFCB+FC_SA
        LDX FA
        CPX #8
        BCS rfc1
        LDX #8
        STX FA
rfc1:   STX RTFCB+FC_DEV
        RTS
rt_fdo: LDA #<RTFCB
        LDX #>RTFCB
        JMP f_call
; rt_fopen: open file A (its secondary address the same) on drive FA, the
; name at PTR (0 at its end; ",S,W" and the like in it) -> A = the drive's
; error number (rt_dst)
rt_fopen: JSR rt_fclose
        LDY #0
qfo1:   LDA (PTR),Y
        BEQ qfo2
        INY
        BNE qfo1
qfo2:   STY RTFCB+FC_NLEN
        LDA PTR
        STA RTFCB+FC_NAME
        LDA PTR+1
        STA RTFCB+FC_NAME+1
        LDY #FN_OPEN
        JSR rt_fdo
        JMP rt_dst
.endif
; qfnam: SETNAM with the name at PTR; qfdev: SETLFS A, FA (8 when lower), Y
qfnam:   LDY #0
qfn1:    LDA (PTR),Y
        BEQ qfn2
        INY
        BNE qfn1
qfn2:    TYA
        LDX PTR
        LDY PTR+1
        JMP SETNAM
qfdev:   LDX FA
        CPX #8
        BCS qfd1
        LDX #8
        STX FA
qfd1:    JMP SETLFS
; rt_dos: a DOS command (at PTR, 0 at its end; "" sends none) to the
; command channel, 15, kept open while the program runs; then rt_dst
rt_dos: JSR io_slow
        JSR qdos
        JMP io_fast
qdos:   BIT D15
        BMI qds5
        JSR qfnam
        JSR qo15
        BCC qdst
        BCS qdserr
qds5:    LDY #0
        LDA (PTR),Y
        BEQ qdst
        LDX #15
        JSR CHKOUT
        BCS qdserr
qds6:    LDA (PTR),Y
        BEQ qds7
        JSR CHROUT
        INY
        BNE qds6
qds7:    LDA #13
        JSR CHROUT
        JSR CLRCHN
        JMP qdst
; rt_dst: the drive's error channel: A = its number (DOSMSG its line,
; "00, OK,00,00"); 255 when there is no drive
rt_dst: JSR io_slow
        JSR qdst
        JMP io_fast
qdst:   BIT D15
        BMI qdt1
        LDA #0
        JSR SETNAM
        JSR qo15
        BCS qdserr
qdt1:    LDX #15
        JSR CHKIN
        BCS qdserr
        LDY #0
qdt2:    JSR CHRIN
        CMP #13
        BEQ qdt3
        CPY #39
        BCS qdt2a
        STA DOSMSG,Y
        INY
qdt2a:   LDA STATUS
        BEQ qdt2
qdt3:    LDA #0
        STA DOSMSG,Y
        JSR CLRCHN
        CPY #2
        BCC qdserr
        LDA DOSMSG
        AND #15
        STA FLFN
        ASL
        ASL
        ADC FLFN
        ASL
        STA FLFN
        LDA DOSMSG+1
        AND #15
        ADC FLFN
        RTS
qdserr:  JSR CLRCHN
        LDA #0
        STA DOSMSG
        LDA #255
        RTS
qo15:    LDA #15
        TAY
        JSR qfdev
        JSR OPEN
        BCS qo9
        LDA #$80
        STA D15
qo9:     RTS
.ifdef KFILES
; rt_fin, rt_fout: input from, output to file A (0: back to the keyboard and
; the screen); ST cleared first
rt_fin: TAX
        BEQ rt_fend
        JSR io_slow             ; (0.19) 1 MHz until rt_fend
        LDA #0
        STA STATUS
        JMP CHKIN
rt_fout: TAX
        BEQ rt_fend
        JSR io_slow
        LDA #0
        STA STATUS
        JMP CHKOUT
rt_fend: JSR CLRCHN
        JMP io_fast
; rt_fclose: CLOSE A at 1 MHz
rt_fclose: PHA
        JSR io_slow
        PLA
        JSR CLOSE
        JMP io_fast
; rt_fclall: every file closed (1-14, then the command channel)
rt_fclall:
        JSR io_slow
.ifdef FORTRAN
.ifdef FMOUSE
        JSR ms_off              ; (MOUSE: the IRQ as it was)
.endif
.endif
        JSR CLRCHN
        LDA #14
qfc1:    PHA
        JSR CLOSE
        PLA
        SEC
        SBC #1
        BNE qfc1
        BIT D15
        BPL qfc2
        LDA #15
        JSR CLOSE
qfc2:    LDA #0
        STA D15
        JMP io_fast
.else
; rt_fin: input from file A, read with rt_getc a line at a time (f_read up
; to its RETURN into BUF: the bus as CHKIN .. CLRCHN had it); rt_fout:
; output to file A, CHROUT collected in BUF (IBSOUT hooked) and written
; (f_write) when full and at rt_fend; 0: back to the keyboard and the
; screen. The editors give a bigger buffer for LOAD and SAVE (RBP, RBN,
; RSTOP, then rt_frst or rt_fwst). rb_m: the buffer's byte (LDA for a
; read, STA for a write: one at a time), RBE the end of what is there
rt_fin: STA RDF
        TAX
        BNE rfi1
        JMP rt_fend
rfi1:   JSR rt_fcb
        JSR rt_fdef
rt_frst: LDA #0                  ; (nothing read yet)
        STA REND
        STA RST
        LDA #$AD                ; (LDA abs)
rb_set: STA rb_m
        LDA RBP
        STA rb_m+1
        STA RBE
        LDA RBP+1
        STA rb_m+2
        STA RBE+1
        RTS
rt_fdef: LDA #<BUF
        STA RBP
        LDA #>BUF
        STA RBP+1
        LDA #RBNDEF
        STA RBN
        LDA #0
        STA RBN+1
        LDA #13
        STA RSTOP
        RTS
RBNDEF = 88
; rt_getc: the next byte of the input (as CHRIN): of file RDF, RST as ST
; then ($40 with the last byte, $42 past it), else the keyboard's
rt_getc: LDX RDF
        BNE rg0
        JMP CHRIN
rg0:    JSR rb_at
        BNE rg4
        LDA REND
        BNE rg_x
        LDY #FN_READ            ; more: f_read into the buffer
        JSR rt_fdo
        BCC rg3
        CMP #FE_EOF
        BEQ rg2
        AND #FE_STOP            ; ($62: RUN/STOP, xdos64's f_read, 0.86)
        ORA #$42
        .byte $2C
rg2:    LDA #$40
        .byte $2C
rg3:    LDA #0
        STA REND
        LDA #$AD                ; from RBP, X/Y bytes: RBE
        JSR rb_set
        CLC
        TXA
        ADC RBE
        STA RBE
        TYA
        ADC RBE+1
        STA RBE+1
        JMP rg0
rg4:    JSR rb_m
        PHA
        JSR rb_at
        BNE rg5
        LDA REND
        .byte $2C
rg5:    LDA #0
        STA RST
        PLA
        RTS
rg_x:   LDA REND                ; (past the end: $42; $62: RUN/STOP)
        ORA #$02
        STA RST
        LDA #13
        RTS
rb_at:  LDA rb_m+1               ; Z: at the end of what is there
        CMP RBE
        BNE rba9
        LDA rb_m+2
        CMP RBE+1
rba9:   RTS
rb_m:   LDA $FFFF                ; (or STA)
        INC rb_m+1
        BNE rbm1
        INC rb_m+2
rbm1:   RTS
rt_fout: STA WRF
        TAX
        BNE rfo1
        JMP rt_fend
rfo1:   JSR rt_fcb
        JSR rt_fdef
rt_fwst: LDA #$8D                ; (nothing collected yet; STA abs)
        JSR rb_set
        CLC
        LDA RBE
        ADC RBN
        STA RBE
        LDA RBE+1
        ADC RBN+1
        STA RBE+1
        LDA WHKD
        BNE rfw9
        INC WHKD
        LDA #<rw_put
        STA WHK
        LDA #>rw_put
        STA WHK+1
        JMP rw_sw
rfw9:   RTS
; rw_put: CHROUT while hooked (A, X, Y kept, carry clear); not writing:
; the vector it found
rw_put: PHA
        LDA WRF
        BEQ rwp8
        PLA
        JSR rb_m
        PHA
        JSR rb_at
        BNE rwp9
        TXA
        PHA
        TYA
        PHA
        JSR rw_fl
        PLA
        TAY
        PLA
        TAX
rwp9:   PLA
        CLC
        RTS
rwp8:   PLA
        JMP (WHK)
; rw_fl: what was collected, written (the KERNAL's CHROUT meanwhile);
; RBN then the next rt_fdef's
rw_fl:  SEC
        LDA rb_m+1
        SBC RBP
        STA RBN
        LDA rb_m+2
        SBC RBP+1
        STA RBN+1
        ORA RBN
        BEQ rbm1
        LDA RBP
        STA rb_m+1
        LDA RBP+1
        STA rb_m+2
        JSR rw_sw
        LDY #FN_WRITE
        JSR rt_fdo
rw_sw:  LDX #1                  ; IBSOUT and WHK swapped
rws1:   LDA IBSOUT,X
        LDY WHK,X
        STA WHK,X
        TYA
        STA IBSOUT,X
        DEX
        BPL rws1
        RTS
rt_fend: LDA WHKD
        BEQ rfe1
        JSR rw_fl
        JSR rw_sw
        LDA #0
        STA WHKD
rfe1:   LDA #0
        STA WRF
        STA RDF
        JSR CLRCHN
        JMP io_fast
; rt_fclose: file A closed (f_close)
rt_fclose: JSR rt_fcb
        LDY #FN_CLOSE
        JMP rt_fdo
; rt_fclall: every file closed (1-14, then the command channel)
rt_fclall:
.ifdef FORTRAN
.ifdef FMOUSE
        JSR ms_off              ; (MOUSE: the IRQ as it was)
.endif
.endif
        JSR rt_fend
        LDA #14
qfc1:    PHA
        JSR rt_fclose
        PLA
        SEC
        SBC #1
        BNE qfc1
        BIT D15
        BPL qfc2
        LDA #15
        JSR rt_fclose
qfc2:    LDA #0
        STA D15
        JMP io_fast
.endif
; rt_clk: the jiffy clock (TIME, as BASIC's TI$) -> CLKH, CLKM, CLKS;
; rt_clkset: CLKH, CLKM, CLKS -> the clock
rt_clk: PHP
        SEI
        LDA TIME+2
        STA M0
        LDA TIME+1
        STA M1
        LDA TIME
        STA M2
        PLP
        JSR qd60
        JSR qd60
        STA CLKS
        JSR qd60
        STA CLKM
        LDA M0
        STA CLKH
        RTS
qd60:    LDA #0                  ; M0-M2 /= 60, A the remainder
        LDX #24
qd61:    ASL M0
        ROL M1
        ROL M2
        ROL
        CMP #60
        BCC qd62
        SBC #60
        INC M0
qd62:    DEX
        BNE qd61
        RTS
rt_clkset: LDA CLKH
        STA M0
        LDA #0
        STA M1
        STA M2
        LDA CLKM
        JSR qm60
        LDA CLKS
        JSR qm60
        LDA #0
        JSR qm60
        PHP
        SEI
        LDA M0
        STA TIME+2
        LDA M1
        STA TIME+1
        LDA M2
        STA TIME
        PLP
        RTS
qm60:    PHA                     ; M0-M2 = M0-M2 * 60 + A
        LDX #2
qm61:    LDA M0,X
        STA M3,X
        DEX
        BPL qm61
        LDX #4
qm62:    JSR qmsh
        DEX
        BNE qm62
        SEC
        LDA M0
        SBC M3
        STA M0
        LDA M1
        SBC M4
        STA M1
        LDA M2
        SBC M5
        STA M2
        JSR qmsh
        JSR qmsh
        PLA
        CLC
        ADC M0
        STA M0
        BCC qm63
        INC M1
        BNE qm63
        INC M2
qm63:    RTS
qmsh:    ASL M0
        ROL M1
        ROL M2
        RTS
; rt_sys: JSR SYSAD with A, X, Y from SYSR..SYSR+2; after it SYSR..SYSR+3
; are A, X, Y and P (the ROM as it is while the language runs: on the
; C64 BASIC's is switched out)
rt_sys: LDA #>qsy0
        PHA
        LDA #<qsy0
        PHA
        LDA SYSR
        LDX SYSR+1
        LDY SYSR+2
        JMP (SYSAD)
qsy0:    NOP                     ; (its RTS comes back after this byte)
        PHP
        STA SYSR
        STX SYSR+1
        STY SYSR+2
        PLA
        STA SYSR+3
        RTS

.ifdef FORTRAN
; ---------------- FORTRAN's (0.15): OPEN, DOS, the functions ----------------
ff_open: STA FLFN               ; A = the unit; the name follows the JSR
        JSR ffstr
        LDA FLFN
        JSR rt_fopen
        STA FERR
        LDA #0                  ; (the error channel's end: not the file's)
        STA STATUS
        RTS
ff_dos: JSR ffstr               ; CALL DOS('...'): the command follows the JSR
        JSR rt_dos
        STA FERR
        RTS
ffstr:  TSX                     ; PTR = the text after our caller's JSR, its
        LDA $0103,X             ;  return address moved past the text's 0
        STA PTR
        LDA $0104,X
        STA PTR+1
        INC PTR
        BNE qfs1
        INC PTR+1
qfs1:    LDY #0
qfs2:    LDA (PTR),Y
        BEQ qfs3
        INY
        BNE qfs2
qfs3:    TYA
        CLC
        ADC PTR
        STA $0103,X
        LDA PTR+1
        ADC #0
        STA $0104,X
        RTS
ff_fre: LDA FREB
        LDX FREB+1
        RTS
ff_st:  LDA STATUS
        JMP qffa
ff_dosn: LDA FERR
        JMP qffa
ff_reg: TAX
        LDA SYSR-1,X
        JMP qffa
ff_clk: PHA
        JSR rt_clk
        PLA
        TAX
        LDA CLKH-1,X
        JMP qffa
ff_scr: JSR qffsa
        BCS qffoff
.ifdef C128
        JSR scr_ld
.else
        LDA (PTR),Y
.endif
        JMP qffa
ff_scol: JSR qffsa
        BCS qffoff
        JSR rt_coladr
.ifdef C128
        JSR col_ld
.else
        LDA (PTR),Y
        AND #15
.endif
        JMP qffa
qffoff:  LDA #$FF
        TAX
        RTS
qffsa:   TAY
        TXA
        ORA ARG+1
        BNE qffsb
        LDA ARG
        JMP rt_scrad
qffsb:   SEC
        RTS
ff_pos: SEC
        JSR PLOT
        TYA
        JMP qffa
ff_row: SEC
        JSR PLOT
        TXA
        JMP qffa
ff_getk: JSR rt_brk
        JSR GETIN
        BEQ ff_getk
        JMP qffa
ff_bord: LDA PF_BORDER
        JMP qffc
ff_pap:
.ifdef C128
        JSR pap_get
.else
        LDA PF_BG
.endif
qffc:    AND #15
qffa:    LDX #0
        RTS
ff_sys: JSR took
        LDA IA
        STA SYSAD
        LDA IA+1
        STA SYSAD+1
        LDA IA+2
        STA SYSR
        LDA IA+4
        STA SYSR+1
        LDA IA+6
        STA SYSR+2
        JMP rt_sys
ff_setclk: LDA IA
        STA CLKH
        LDA IA+2
        STA CLKM
        LDA IA+4
        STA CLKS
        JMP rt_clkset
ff_vol: LDA IA
        AND #15
        STA SVOL
        STA SID+24
        RTS
ff_wave: LDA IA
        AND #$F0
        STA SWAV
        LDA #8                  ; (the pulse: half)
        LDX SVOF
        STA SID+3,X
        RTS
ff_voice: LDX IA
        DEX
        CPX #3
        BCS qfv9
        LDA qfvof,X
        STA SVOF
qfv9:    RTS
qfvof:   .byte 0,7,14
ff_rvs: LDA IA
        STA RVS
        RTS
.endif

; rt_hush: (0.80) the sounds off, as sys_back ends them: the three voices'
; gates, the volume (each sound statement sets it again); A = 0 after
rt_hush: LDA #0
        STA SID+4
        STA SID+11
        STA SID+18
        STA SID+24
        RTS
; ---------------- RUN/STOP + RESTORE (0.15) ----------------
; sys_init puts rt_nmi in NMINV, sys_back the system's back. RESTORE alone
; returns; with RUN/STOP: the screen, the SID, the IRQ as at the start,
; files closed, then NMIGO while NMIRUN is $80 (a program runs: the
; language's prompt), else NMIQUIT (at the prompt, or a made program: out,
; as BYE). The C64's KERNAL comes here with nothing pushed, the 128's with
; A, X, Y and its MMU's configuration.
rt_nmi:
.ifndef C128
        PHA
        TXA
        PHA
        TYA
        PHA
.endif
        JSR STOP
        BEQ qnm1
.ifdef C128
        PLA
        STA MMU_CR
.endif
        PLA
        TAY
        PLA
        TAX
        PLA
        RTI
qnm1:
.ifdef C128
        LDA #CR_RAM0
        STA MMU_CR
.endif
        LDA #0
        STA SID+4
        STA SID+11
        STA SID+18
        STA VIC_IMR
        LDA #$FF
        STA VIC_IRR
.ifdef MKEYS
        JSR mk_off              ; (the mouse's: the keys' vector)
.endif
        LDA qu_cinv
        STA CINV
        LDA qu_cinv+1
        STA CINV+1
.ifndef C128
        LDA #$81
        STA CIA1_ICR
.endif
        LDX #5
qnc1:   LDY qu_regs,X
        LDA qu_vic,X
        STA VIC,Y
        DEX
        BPL qnc1
        LDA qu_color
        STA COLOR
.ifdef C128
        JSR vdcback
.endif
        JSR rt_fclall
        LDA #0
        STA RVS
        STA QTSW
        STA INSRT
qnc2:   LDA #0                  ; the keys let go of
        STA CIA1_PRA
        LDA CIA1_PRB
        CMP #$FF
        BNE qnc2
        LDA #$7F
        STA CIA1_PRA
        LDA #0
        STA NDX
        CLI
        LDA #147
        JSR CHROUT
        BIT NMIRUN
        BPL qnm2
        LDA #0
        STA NMIRUN
        JMP (NMIGO)
qnm2:   JMP (NMIQUIT)

sys_init: TSX
        INX
        INX
        STX qu_sp
        LDA #0                  ; (0.19) no speed kept (io_slow)
        STA IOSF
        LDX #0
si1:    LDA QUIT_ZP_AT,X
        STA qu_zp,X
        INX
        CPX #QUIT_ZP_N
        BNE si1
        LDX #5
si2:    LDY qu_regs,X
        LDA VIC,Y
.ifdef C128
        CPY #$11                ; read, its top bit is the raster's; written, where the
        BNE si2a                ;  IRQ comes: the clock and RUN/STOP stood still after it
        AND #$7F
si2a:
.endif
        STA qu_vic,X
        DEX
        BPL si2
        LDA COLOR
        STA qu_color
        LDA MODE
        STA qu_mode
        LDA CINV
        STA qu_cinv
        LDA CINV+1
        STA qu_cinv+1
        JSR rt_tset             ; the timer from here (RUN starts it again)
        LDA #0
        STA D15
        STA NMIRUN
        JSR sndinit
        LDA #<sys_quit          ; RUN/STOP + RESTORE: out (the languages set
        STA NMIQUIT             ;  their own)
        LDA #>sys_quit
        STA NMIQUIT+1
        LDA NMINV+1
        CMP #>rt_nmi
        BNE qsn1
        LDA NMINV
        CMP #<rt_nmi
        BEQ qsn2
qsn1:   LDA NMINV
        STA qu_nmi
        LDA NMINV+1
        STA qu_nmi+1
qsn2:   LDA #<rt_nmi
        STA NMINV
        LDA #>rt_nmi
        STA NMINV+1
.ifdef C128
        LDA MMU_CR              ; one configuration while we run: bank 0's
        STA qu_r6510            ; RAM to $BFFF (BASIC 7's ROMs out), the
        LDA #CR_RAM0            ; I/O and the KERNAL in; BASIC is not called
        STA MMU_CR
        LDA VM1                 ; the VIC's screen and charset (APL's font)
        STA qu_vm1
        LDA #0                  ; LOAD, SAVE and the names: bank 0
        TAX
        JSR SETBNK
        LDA #0                  ; (0.16) the screen it was started on: 80
        STA qu_font             ;  columns, the VDC, when MODE80 says so
        STA qu_80
        BIT MODE80
        BPL sin40
        LDA #$80
        STA qu_80
        LDX #26                 ; its colours, its screen's and attributes'
        JSR vdc_get             ;  places
        STA qu_r26
        LDX #12
        JSR vdc_get
        STA qu_vs
        LDX #20
        JSR vdc_get
        STA qu_va
sin40:
.else
        LDA R6510
        STA qu_r6510
.endif
        RTS
; sys_quit: the keys let go, then everything given back; RTS to the SYS.
sys_quit: LDX #0
        LDY #$80
sq1:    SEI
        LDA #$FF
        STA CIA1_PRA
        LDA CIA1_PRB
        STA qu_t
        LDA #0
        STA CIA1_PRA
        LDA CIA1_PRB
        CLI
        EOR qu_t
        BEQ sq2
        DEX
        BNE sq1
        DEY
        BNE sq1
sq2:    LDA #$7F
        STA CIA1_PRA
        LDX qu_sp
        TXS
sys_back: JSR io_fast            ; (0.19) the speed as it was
        SEI
        LDA qu_nmi              ; (0.15) the system's NMI back
        STA NMINV
        LDA qu_nmi+1
        STA NMINV+1
        JSR rt_hush             ; (A = 0)
        STA VIC_IMR
        LDA #$FF
        STA VIC_IRR
.ifdef MKEYS
        JSR mk_off              ; (the mouse's: the keys' vector)
.endif
        LDA qu_cinv
        STA CINV
        LDA qu_cinv+1
        STA CINV+1
.ifndef C128
        LDA #$81                ; (C128: its IRQ is the VIC's raster, $D01A
        STA CIA1_ICR            ;  put back below)
.endif
        JSR zpback
        LDX #5
sb3:    LDY qu_regs,X
        LDA qu_vic,X
        STA VIC,Y
        DEX
        BPL sb3
        LDA qu_color
        STA COLOR
        JSR prefs_colours
        LDA qu_mode
        STA MODE
.ifdef C128
        LDA #0
        STA NDX
        STA QTSW
        STA INSRT
        STA RVS
        CLI
        JSR CLRCHN
        LDA #147                ; (the 128's editor: its own cursor)
        JSR CHROUT
        JSR vdcback
        LDA qu_vm1
        STA VM1
        LDA qu_r6510            ; the 128's configuration back
        STA MMU_CR
        RTS
.else
        LDA qu_r6510
        STA R6510
        LDA #0
        STA NDX
        STA QTSW
        STA INSRT
        STA RVS
        JSR CLSR
        SEI
        LDA #0
        STA BLNON
        LDA COLOR
        STA GDCOL
        LDA #1
        STA BLNSW
        CLI
        RTS
.endif
zpback: LDX #0
zb1:    LDA qu_zp,X
        STA QUIT_ZP_AT,X
        INX
        CPX #QUIT_ZP_N
        BNE zb1
        RTS
prefs_colours: LDY KEEP_MARK
        CPY #BB_P
        BNE pfc9
        LDA KEEP_COLS
        STA PF_BG
        LSR
        LSR
        LSR
        LSR
        STA PF_BORDER
        LDA KEEP_COLS+1
        LSR
        LSR
        LSR
        LSR
.ifdef C128
        BIT qu_80               ; (80 columns: the VDC's ink stays)
        BMI pfc9
.endif
        STA COLOR
pfc9:   RTS
.ifdef C128
vdcback: BIT qu_80              ; (80 columns) the VDC's colours back,
        BPL vdb9                ;  and its characters when APL's font
        LDA qu_r26              ;  is there (qu_font, apl4.asm's vdcfont)
        LDX #26
        JSR vdc_set
        BIT qu_font
        BPL vdb9
        LDA #0
        STA qu_font
        JSR DLCHR
vdb9:   RTS
.endif
qu_regs: .byte $11,$15,$18,$1A,$20,$21
took:   LDA #$80
        STA TOOK
        RTS

; a program made by MAKE starts here. A program that only printed text
; ends as a text command does (its output stays on the screen); one that
; took the screen (colours, PLOT, CLS, sound, POKE) ends through sys_quit.
rt_main: JSR sys_init
        LDA #0
        STA TOOK
        JSR OBJ
        JSR rt_fclall
        BIT TOOK
        BPL rm1
        JMP sys_quit
rm1:    LDX qu_sp
        TXS
        JSR zpback
        LDA #0
        STA SID+4
.ifdef C128
        LDA qu_vm1
        STA VM1
        LDA qu_r6510
        STA MMU_CR
.endif
        RTS

; ---------------- variables (kept in the TPA) ----------------
        .align 16
ARGV:   .res 16               ; 8 argument addresses for user procedures
SAVESP: .res 1
SEED:   .res 2
TI0:    .res 3                ; the timer's start (rt_tset)
IBLEN:  .res 1
IBPOS:  .res 1
M0:     .res 1
M1:     .res 1
M2:     .res 1
M3:     .res 1
M4:     .res 1
M5:     .res 1
M6:     .res 1
M7:     .res 1
.ifdef FORTRAN
TXM:    .res 1                ; (TEXT, PLOTS)
TXC:    .res 1
TXL:    .res 1
.endif
PWB:    .res 2
PWC:    .res 2
PWR:    .res 2
TOOK:   .res 1
qu_sp:  .res 1
qu_vic: .res 6
qu_color: .res 1
qu_mode: .res 1
qu_cinv: .res 2
qu_r6510: .res 1             ; (C128: MMU_CR)
qu_80:  .res 1                ; (C128: $80 started on 80 columns, the VDC)
.ifdef C128
qu_r26: .res 1                ; (C128, 80 columns) the VDC's colours,
qu_vs:  .res 1                ;  its screen's page, its attributes'
qu_va:  .res 1
qu_font: .res 1               ; (C128) $80: APL's font in the VDC's RAM
.endif
qu_vm1: .res 1                ; (C128: VM1)
qu_t:   .res 1
IOSF:   .res 1                ; (0.19) $80: the speed IOSV kept, io_slow
IOSV:   .res 1
SHHOW:  .res 1                ; (the shell) 1 back from a program, 2 started by a shell
SHLRUN: .res 2                ; the launcher's l_run - 1, its l_hook
SHLHOOK: .res 2
SHSELF: .res 1                ; the drive we were loaded from
SHUP:   .res 1                ; $80: SHKEEP has the shell above's k_id, k_state
SHS1:   .res 1                ; the sum (shadd)
SHS2:   .res 1
qu_nmi: .res 2                ; (0.15) the system's NMI vector
NMIGO:  .res 2                ; RUN/STOP + RESTORE: a program running: here
NMIQUIT: .res 2               ;  at the prompt: here
NMIRUN: .res 1                ;  $80: a program runs
SVOL:   .res 1                ; (0.15) SOUND's volume, waveform, voice (0, 7, 14)
SWAV:   .res 1
SVOF:   .res 1
FREB:   .res 2                ; FRE()
FERR:   .res 1                ; the last OPEN's or DOS's drive error
FLFN:   .res 1                ; (0.15) the file being opened; scratch
D15:    .res 1                ; $80: the command channel is open
DOSMSG: .res 40               ; the drive's last message (rt_dst)
.ifndef KFILES
RTFCB:  .res 16               ; (0.80) the FCB (FC_N) (rt_fcb; RBP, RBN, RSTOP in it)
RDF:    .res 1                ;  the file read (rt_fin; 0: the keyboard)
WRF:    .res 1                ;  the file written (rt_fout; 0: the screen)
REND:   .res 1                ;  f_read's end: 0, $40 the file's, $42 an error
RST:    .res 1                ;  rt_getc's status, as ST
RBE:    .res 2                ;  the end of what is in the buffer
WHK:    .res 2                ;  IBSOUT's vector, swapped with rw_put's
WHKD:   .res 1                ;  1: hooked
.endif
CLKH:   .res 1                ; rt_clk, rt_clkset: hours, minutes, seconds
CLKM:   .res 1
CLKS:   .res 1
SYSAD:  .res 2                ; rt_sys: the address
SYSR:   .res 4                ;  A, X, Y in; A, X, Y, P out
.ifdef FMOUSE
MS_OLD: .res 2                ; (MOUSE) the IRQ before ms_irq
MK_OLD: .res 2                ;  and the keys' vector before mk_key
MS_AX:  .res 1                ;  the movement since asked: x, y
MS_AY:  .res 1
MS_X:   .res 1                ;  the POT lines kept: x, y
MS_Y:   .res 1
MS_PX:  .res 1                ;  as read this frame
MS_PY:  .res 1
MS_T1:  .res 1                ;  ms_d's
MS_T2:  .res 1
MS_HELD: .res 1               ;  the buttons held ($10 left, $01 right)
MS_LAT: .res 1                ;  and pressed since MOUSE(3)
MS_SEEN: .res 1               ;  1: it has moved
MS_SKIP: .res 1               ;  frames to take the lines as they are
.endif
qu_zp:  .res QUIT_ZP_N
rt_end:
