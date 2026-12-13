; ===================================================================
; RUN64 FORTRAN and RUN64 COBOL runtime library, shared by the editor/compiler and by
; every compiled program (it is saved with programs made by MAKE).
; Calling convention: 16-bit value in A (low) / X (high); 2nd operand in ARG.
; System names as in run64's common/sys.inc; built with C128 (the C128
; mode's build: .ifdef C128), the names c128/sys.inc has take its values
; (asm6502's names), and MMU_CR, SETBNK, SWAPPER, MODE80 come from there.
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
CLSR   = $E544
R6510  = $01
COUNT  = $0B
FA     = $BA
NDX    = $C6
KEYD   = $0277
RVS    = $C7
BLNSW  = $CC
BLNON  = $CF
QTSW   = $D4
INSRT  = $D8
TIME   = $A0
BUF    = $0200
CINV   = $0314
COLOR  = $0286
GDCOL  = $0287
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
KYNDX  = $D1          ; (128) a function key's text: its bytes left
KEYIDX = $D2          ; (128) and where it is in PKYBUF
PKYBUF = $1000        ; (128) the function keys' lengths, then their texts
.endif
SHKEEP = $C000-16        ; (ours) 16 bytes the languages leave alone: a running
                      ;  program's sum and the shell above's state (comp.asm)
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
        LDA #0
        STA M2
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
        LDA #63
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDA #0
        STA IBLEN
rl1:    JSR CHRIN
        CMP #13
        BEQ rl2
        LDX IBLEN
        CPX #88
        BCS rl1
        STA IBUF,X
        INC IBLEN
        JMP rl1
rl2:
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
        LDA #0
        STA IBPOS
        JMP rt_rdi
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
        CLC
        LDA PTR
        ADC #2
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
        JMP rt_tset
rt_stop: LDX SAVESP
        TXS
        LDA #0
        STA SID+4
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
        RTS
rt_ink: JSR took
        LDA IA
        STA COLOR
        RTS
rt_locate: JSR took
        LDX IA
        LDY IA+2
        CLC
        JMP PLOT
rt_plot: JSR took
        LDA IA+1
        ORA IA+3
        BNE pl9
        LDA IA
        CMP #40
        BCS pl9
        LDA IA+2
        CMP #25
        BCS pl9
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
        CLC
        LDA PTR
        ADC M0
        STA PTR
        LDA PTR+1
        ADC #0
        STA PTR+1
        CLC
        LDA PTR
        ADC IA
        STA PTR
        LDA PTR+1
        ADC #>SCREEN
        STA PTR+1
        LDY #0
        LDA IA+4
        STA (PTR),Y
        LDA PTR+1
        CLC
        ADC #>COLOFF
        STA PTR+1
        LDA IA+6
        STA (PTR),Y
pl9:    RTS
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
        CLC
        LDA M0
        ADC IA
        STA SID
        LDA M1
        ADC IA+1
        STA SID+1
        LDA #15
        STA SID+24
        LDA #$00
        STA SID+5
        LDA #$F4
        STA SID+6
        LDA #$11
        STA SID+4
        LDA IA+2
        STA IA
        LDA IA+3
        STA IA+1
        JSR rt_wait
        LDA #$10
        STA SID+4
        RTS

; ---------------- start and end (a port of run64's common/app.inc) -------
; sys_init: keeps the stack pointer of the SYS, BASIC's zero page $02-$2A,
; the VIC-II registers, COLOR, MODE, CINV and R6510.
sys_init: TSX
        INX
        INX
        STX qu_sp
        LDX #0
si1:    LDA QUIT_ZP_AT,X
        STA qu_zp,X
        INX
        CPX #QUIT_ZP_N
        BNE si1
        LDX #5
si2:    LDY qu_regs,X
        LDA VIC,Y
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
        LDA #0                  ; 40 columns, the VIC (back at the end)
        STA qu_80
        BIT MODE80
        BPL sin40
        JSR SWAPPER
        LDA #$80
        STA qu_80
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
sys_back: SEI
        LDA #0
        STA SID+4
        STA SID+11
        STA SID+18
        STA SID+24
        STA VIC_IMR
        LDA #$FF
        STA VIC_IRR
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
        BIT qu_80
        BPL sb80
        JSR SWAPPER
sb80:   LDA qu_vm1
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
        STA COLOR
pfc9:   RTS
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
        BIT TOOK
        BPL rm1
        JMP sys_quit
rm1:    LDX qu_sp
        TXS
        JSR zpback
        LDA #0
        STA SID+4
.ifdef C128
        BIT qu_80
        BPL rm2
        JSR SWAPPER
rm2:    LDA qu_vm1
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
qu_80:  .res 1                ; (C128: $80 started on 80 columns)
qu_vm1: .res 1                ; (C128: VM1)
qu_t:   .res 1
SHHOW:  .res 1                ; (the shell) 1 back from a program, 2 started by a shell
SHLRUN: .res 2                ; the launcher's l_run - 1, its l_hook
SHLHOOK: .res 2
SHSELF: .res 1                ; the drive we were loaded from
SHUP:   .res 1                ; $80: SHKEEP has the shell above's k_id, k_state
SHS1:   .res 1                ; the sum (shadd)
SHS2:   .res 1
qu_zp:  .res QUIT_ZP_N
rt_end:
