; ===================================================================
; RUN64 APL, part 5: the quick way (0.24): whole numbers in functions
; ===================================================================

; ---------------- the quick way: a statement of whole numbers ----------------
; A statement in braces, or a guard, whose values are all whole numbers
; -32768..32767 is worked out here, its tokens read once from right to left,
; on a stack of 16-bit numbers (FXL, FXH; X its top), no arrays made. What
; it does not know, or a result that does not fit, and it gives up (C
; clear) before anything is changed: the evaluator proper does it all.
; Marks in the token before the statement (stmtrange): not to be tried
; again when it has tokens this does not know.
FXMAX = 16
; fxval: the tokens TI..TEND -> C set, FXK: 0 a value (FXC numbers), 1 a tail
; call (FXA: with a left argument, FXC numbers; the right one FXR), 2 the
; value of the name at IP, 3 the argument of system function FXO
fxval:  TSX
        STX FXSP
        LDA LOCBASE             ; WA = the entry of the right argument
        CMP FXLB
        BEQ fxv1
        STA FXLB
        JSR symptr
        LDA SYMP
        STA FXE
        LDA SYMP+1
        STA FXE+1
fxv1:   LDA FXE
        STA WA
        LDA FXE+1
        STA WA+1
        LDA TEND                ; IP = the last token
        SEC
        SBC TI
        STA FXI
        LDA TEND
        SEC
        SBC #1
        ASL
        ASL
        TAY
        LDA #0
        STA FXD
        ADC TB+1
        STA IP+1
        TYA
        CLC
        ADC TB
        STA IP
        BCC fxv2
        INC IP+1
fxv2:   LDX #$FF
        JSR fxexp
        LDA FXI
        BNE fxns
        BEQ fxok                ; (A = 0: a value)
fxok1:  LDA #1
fxok:   STA FXK
        STX FXX
        LDX FXSP
        TXS
        SEC
        RTS
fxns:   LDA #0                  ; tokens it does not know
        BEQ fxn1
fxno:   LDA #1                  ; a value it does not know
fxn1:   STA FXK
        LDX FXSP
        TXS
        CLC
        RTS
; the token at IP is done
fxtake: DEC FXI
        LDA IP
        SEC
        SBC #4
        STA IP
        BCS fxt1
        DEC IP+1
fxt1:   RTS

; an expression, up to its ( or the statement's start: FXC numbers pushed
fxexp:  JSR fxopd
fxl:    LDA FXI
        BEQ fxt1
        LDY #0
        LDA (IP),Y
        CMP #TT_PRIM
        BEQ zbfxe587
        JMP fxe5
zbfxe587:
        INY
        LDA (IP),Y
        STA FXO
        JSR fxtake
        LDA FXI
        BEQ fxmon
        LDY #0
        LDA (IP),Y
        TAY
        LDA fxleft,Y
        BMI fxns
        BEQ fxmon
        LDA FXO
        CMP #P_COMMA
        BEQ fxcat
        CMP #20
        BCS fxns
        PHA
        LDA FXC
        CMP #1
        BNE fxno
        JSR fxopd
        LDA FXC
        CMP #1
        BNE fxno
        PLA
        ASL
        TAY
        LDA fxdt+1,Y
        STA JV+1
        LDA fxdt,Y
        STA JV
        JMP (JV)
fxcat:  LDA FXC
        PHA
        JSR fxopd
        PLA
        CLC
        ADC FXC
        STA FXC
        BNE fxl
fxmon:  LDA FXC
        CMP #1
        BEQ zbfxno133
        JMP fxno
zbfxno133:
        LDA FXO
        BEQ fxl                 ; +
        CMP #P_FLOOR
        BEQ fxl
        CMP #P_CEIL
        BNE zbfxl141
        JMP fxl
zbfxl141:
        CMP #P_MINUS
        BEQ fxneg
        CMP #P_TILDE
        BEQ fxnot
        CMP #P_STILE
        BNE fxns1
        LDA FXH,X
        BMI zbfxl149
        JMP fxl
zbfxl149:
fxneg:  SEC
        LDA #0
        SBC FXL,X
        STA FXL,X
        LDA #0
        SBC FXH,X
        BVS fxno1
        STA FXH,X
        JMP fxl
fxnot:  LDA FXL,X
        CMP #2
        BCS fxno1
        EOR #1
        STA FXL,X
        LDA FXH,X
        BNE fxno1
        JMP fxl
fxns1:  JMP fxns
fxno1:  JMP fxno
fxe9:   RTS
; not a primitive: the end, or the statement's own function
fxe5:   CMP #TT_LP
        BEQ fxe9
        LDY FXD
        BNE fxns1
        CMP #TT_DEL
        BEQ fxdel
        CMP #TT_ASSIGN
        BEQ fxasg
        CMP #TT_SYS
        BNE fxns1
        LDY #3
        LDA (IP),Y
        CMP #11
        BCC fxns1
        STA FXO
        JSR fxtake
        LDA FXI
        BNE fxns1
        LDA #3
        JMP fxok
fxasg:  JSR fxtake
        LDY FXI
        DEY
        BNE fxns1
        LDA (IP),Y
        CMP #TT_NAME
        BNE fxns1
        LDA #2
        JMP fxok
fxdel:  JSR fxtake
        LDA FXC
        STA FXR
        LDA FXI
        STA FXA
        BEQ fxd1
        JSR fxopd
        LDA FXI
        BNE fxns1
fxd1:   JMP fxok1
; what a token to the left of a primitive makes it: 0 one argument, 1 two,
; $80 not here
fxleft: .byte 0,1,$80,1,0,0,0,1,$80,$80,$80,0,0,$80,1,1,0,$80,$80,$80,$80,$80,$80,$80,$80
fxdt:   .word fxadd,fxsub,fxmul,fxdiv,fxmax,fxmin,fxres,fxno,fxno,fxno
        .word fxno,fxno,fxeq,fxne,fxlt,fxle,fxgt,fxge,fxand,fxor

; an operand: numbers side by side, an argument, a name, ( ... )
fxopd:  LDA FXI
        BNE zbfxns220
        JMP fxns1
zbfxns220:
        LDY #0
        LDA (IP),Y
        CMP #TT_OMEGA
        BEQ fxom
        CMP #TT_NUM
        BNE zbfxnu222
        JMP fxnum
zbfxnu222:
        CMP #TT_ALPHA
        BEQ fxal
        CMP #TT_RP
        BEQ fxpar
        CMP #TT_NAME
        BEQ zbfxns234
        JMP fxns1
zbfxns234:
        INY
        LDA (IP),Y
        STA NL
        INY
        LDA (IP),Y
        STA NP
        INY
        LDA (IP),Y
        STA NP+1
        STX FXX
        JSR findsym
        LDX FXX
        BCC fxno2
.ifdef C128
        LDY #18                 ; (in bank 1)
        LDA (SYMP),Y
        CMP #2
        BCS fxno2
.endif
        LDY #16
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
        JMP fxld
fxno2:  JMP fxno
fxpar:  JSR fxtake
        INC FXD
        LDA FXD
        CMP #6
        BCS fxno2
        JSR fxexp
        LDA FXI
        BEQ fxns2
        DEC FXD
        JMP fxtake              ; (the parenthesis fxexp stopped at)
fxns2:  JMP fxns
fxal:   LDY LOCBASE             ; the left argument: the entry after the
        INY                     ;  right one's
        CPY SYMN
        BCS fxno2
        LDY #21
        LDA (WA),Y
        CMP #C_ALPHA
        BNE fxno2
        LDY #36
        BNE fxom1
fxom:   LDY #16
fxom1:  LDA (WA),Y
        STA Z0
        INY
        LDA (WA),Y
        STA Z0+1
; the array Z0 pushed: one whole number of 16 bits
fxld:   LDY #0
        LDA (Z0),Y
        INY
        ORA (Z0),Y
        LDY #12
        ORA (Z0),Y
        BNE fxno2
        INX
        CPX #FXMAX
        BCS fxno2
        LDY #8
        LDA (Z0),Y
        STA FXL,X
        INY
        LDA (Z0),Y
        STA FXH,X
        ASL
        LDA #0
        ADC #$FF
        EOR #$FF
        INY
        CMP (Z0),Y
        BNE fxno2
        INY
        CMP (Z0),Y
        BNE fxno2
        LDA #1
        STA FXC
        JMP fxtake
; numbers
fxnum:  LDA #0
        STA FXC
fxn2:   INX
        CPX #FXMAX
        BCC zbfxno324
        JMP fxno2
zbfxno324:
        LDY #1
        LDA (IP),Y
        STA FXT
        INY
        LDA (IP),Y
        STA XT
        INY
        LDA (IP),Y
        STA XT+1
        LDY #0
        STY FXS
        TYA
        STA FXH,X
        LDA (XT),Y
        CMP #C_HIMIN
        BNE fxn3
        STA FXS
        INY
        LDA (XT),Y
fxn3:   SEC
        SBC #48
        CMP #10
        BCC zbfxno345
        JMP fxno2
zbfxno345:
        STA FXL,X
fxn4:   INY
        CPY FXT
        BCS fxn6
        LDA (XT),Y              ; one more digit: 10 times, + it
        SEC
        SBC #48
        CMP #10
        BCS fxno3
        STA FXQ
        LDA FXH,X
        CMP #$0C                ; (up to 30719: the rest the slow way)
        BCS fxno3
        STA FXQ+1
        LDA FXL,X
        ASL
        ROL FXQ+1
        ASL
        ROL FXQ+1
        CLC
        ADC FXL,X
        STA FXL,X
        LDA FXQ+1
        ADC FXH,X
        ASL FXL,X
        ROL
        STA FXH,X
        LDA FXL,X
        CLC
        ADC FXQ
        STA FXL,X
        BCC fxn4
        INC FXH,X
        BNE fxn4
fxno3:  JMP fxno
fxn6:   LDA FXS
        BEQ fxn7
        SEC
        LDA #0
        SBC FXL,X
        STA FXL,X
        LDA #0
        SBC FXH,X
        STA FXH,X
fxn7:   INC FXC
        JSR fxtake
        LDA FXI
        BEQ fxn8
        LDY #0
        LDA (IP),Y
        CMP #TT_NUM
        BNE zbfxn2393
        JMP fxn2
zbfxn2393:
fxn8:   RTS

; two numbers: the left one FXL,X the right one FXL-1,X
fxadd:  CLC
        LDA FXL-1,X
        ADC FXL,X
        STA FXL-1,X
        LDA FXH-1,X
        ADC FXH,X
fxas:   BVS fxno3
        STA FXH-1,X
fxpop:  DEX
        JMP fxl
fxsub:  SEC
        LDA FXL,X
        SBC FXL-1,X
        STA FXL-1,X
        LDA FXH,X
        SBC FXH-1,X
        JMP fxas
fxeq:   JSR fxcmp
        BEQ fxb1x
fxb0x:    LDA #0
        BEQ fxb
fxne:   JSR fxcmp
        BEQ fxb0x
fxb1x:    LDA #1
fxb:    STA FXL-1,X
        LDA #0
        STA FXH-1,X
        BEQ fxpop
fxlt:   JSR fxless
        BMI fxb1x
        BPL fxb0x
fxge:   JSR fxless
        BPL fxb1x
        BMI fxb0x
fxle:   JSR fxmore
        BPL fxb1x
        BMI fxb0x
fxgt:   JSR fxmore
        BMI fxb1x
        BPL fxb0x
fxmax:  JSR fxless
        BMI fxpop
fxmx1:  LDA FXL,X
        STA FXL-1,X
        LDA FXH,X
        STA FXH-1,X
        JMP fxpop
fxmin:  JSR fxless
        BMI fxmx1
        JMP fxpop
fxand:  JSR fxbit
        AND FXL-1,X
        JMP fxb
fxor:   JSR fxbit
        ORA FXL-1,X
        JMP fxb
fxbit:  LDA FXL,X               ; both 0 or 1
        ORA FXL-1,X
        CMP #2
        BCS fxno4
        LDA FXH,X
        ORA FXH-1,X
        BNE fxno4
        LDA FXL,X
        RTS
fxno4:  JMP fxno
fxcmp:  LDA FXL,X               ; Z: the same
        CMP FXL-1,X
        BNE fxc1
        LDA FXH,X
        CMP FXH-1,X
fxc1:   RTS
fxless: LDA FXL,X               ; N: left < right
        CMP FXL-1,X
        LDA FXH,X
        SBC FXH-1,X
        BVC fxc2
        EOR #$80
fxc2:   CMP #0
        RTS
fxmore: LDA FXL-1,X             ; N: left > right
        CMP FXL,X
        LDA FXH-1,X
        SBC FXH,X
        BVC fxc2
        EOR #$80
        CMP #0
        RTS
; x: not negative, one of them below 256
fxmul:  LDA FXH,X
        ORA FXH-1,X
        BMI fxno4
        LDA FXH,X
        BNE fxm1
        LDY FXL,X               ; the short one: FXQ
        LDA FXL-1,X
        STA FXS
        LDA FXH-1,X
        JMP fxm2
fxm1:   LDA FXH-1,X
        BNE fxno4
        LDY FXL-1,X
        LDA FXL,X
        STA FXS
        LDA FXH,X
fxm2:   STA FXS+1
        STY FXQ
        LDA #0
        STA FXH-1,X
        STA FXL-1,X
fxm3:   LSR FXQ
        BCC fxm4
        CLC
        LDA FXL-1,X
        ADC FXS
        STA FXL-1,X
        LDA FXH-1,X
        ADC FXS+1
        BMI fxno6
        BCS fxno6
        STA FXH-1,X
fxm4:   LDA FXQ
        BEQ fxm5
        ASL FXS
        ROL FXS+1
        BPL fxm3
fxno6:  JMP fxno
fxm5:   JMP fxpop
; left | right
fxres:  LDA FXL-1,X
        STA FXQ
        LDA FXH-1,X
        STA FXQ+1
        ORA FXH,X
        BMI fxno5
        LDA FXL,X
        STA FXS
        ORA FXH,X
        BEQ fxm5                ; (0 | x: x)
        LDA FXH,X
        STA FXS+1
        JSR fxquo
        STA FXL-1,X
        LDA FXT
        STA FXH-1,X
        JMP fxpop
; left / right: exact, or a floor to the left of it
fxdiv:  LDA FXL,X
        STA FXQ
        LDA FXH,X
        STA FXQ+1
        ORA FXH-1,X
        BMI fxno5
        LDA FXL-1,X
        STA FXS
        ORA FXH-1,X
        BEQ fxno5
        LDA FXH-1,X
        STA FXS+1
        JSR fxquo
        ORA FXT
        BEQ fxdv2
        LDA FXI
        BEQ fxno5
        LDY #0
        LDA (IP),Y
        CMP #TT_PRIM
        BNE fxno5
        INY
        LDA (IP),Y
        CMP #P_FLOOR
        BNE fxno5
        JSR fxtake
        LDY FXI                 ; (with one argument?)
        BEQ fxdv2
        LDY #0
        LDA (IP),Y
        TAY
        LDA fxleft,Y
        BNE fxno5
fxdv2:  LDA FXQ
        STA FXL-1,X
        LDA FXQ+1
        STA FXH-1,X
        JMP fxpop
fxno5:  JMP fxno
; FXQ / FXS -> FXQ, what is left A and FXT (its high byte)
fxquo:  LDA #0
        STA FXT
        LDY FXS+1
        BNE fxq5
        LDY #16
        LDA FXQ+1
        BNE fxq1
        LDA FXQ
        STA FXQ+1
        LDY #8
        LDA #0
        STA FXQ
fxq1:   LDA #0
fxq2:   ASL FXQ
        ROL FXQ+1
        ROL
        BCS fxq3
        CMP FXS
        BCC fxq4
fxq3:   SBC FXS
        INC FXQ
fxq4:   DEY
        BNE fxq2
        RTS
fxq5:   LDY #0                  ; by 256 or more: taken away
fxq6:   LDA FXQ
        CMP FXS
        LDA FXQ+1
        SBC FXS+1
        BCC fxq7
        STA FXQ+1
        LDA FXQ
        SBC FXS
        STA FXQ
        INY
        BNE fxq6
fxq7:   LDA FXQ+1
        STA FXT
        LDA FXQ
        STY FXQ
        LDY #0
        STY FXQ+1
        RTS

; the top A numbers -> the array AV (one: a scalar)
fxarr:  STA FXT
        STA ND0
        LDY #0
        STY NT
        STY ND0+1
        STY ND1
        STY ND1+1
        CMP #1
        BEQ fxr1
        INY
fxr1:   STY NR
        JSR newarr
        JSR datav
fxr2:   JSR fxput
        CLC
        LDA EP
        ADC #5
        STA EP
        BCC fxr3
        INC EP+1
fxr3:   DEC FXT
        BNE fxr2
        RTS
; the top number -> the five bytes at EP
fxput:  LDX FXX
        DEC FXX
        LDY #0
        LDA FXL,X
        STA (EP),Y
        INY
        LDA FXH,X
        STA (EP),Y
        ASL
        LDA #0
        ADC #$FF
        EOR #$FF
        INY
        STA (EP),Y
        INY
        STA (EP),Y
        INY
        LDA #0
        STA (EP),Y
        RTS

; fxguard: the guard TI..TEND: C set, A its value (0 or 1)
fxguard: LDA SFL
        AND #2
        BNE fxg9
        JSR fxval
        BCC fxg8
        LDA FXK
        BNE fxg9
        LDY FXC
        DEY
        BNE fxg9
        LDA FXH
        BNE fxg9
        LDA FXL
        CMP #2
        BCS fxg9
        SEC
        RTS
fxg8:   LDY #2
        JMP fxmark
fxg9:   CLC
        RTS
; tokens the quick way does not know: marked, not tried again (Y the bit)
fxmark: LDA FXK
        BNE fxg9
        LDA SINF
        STA Z3
        LDA SINF+1
        STA Z3+1
        TYA
        LDY #1
        ORA (Z3),Y
        STA (Z3),Y
        CLC
        RTS
; fxbody: the statement, or a guard's result, TI..TEND: C set, done: A 1 a
; tail call (the function starts again), 0 AV and SHY as expr leaves them
fxbody: LDA SFL
        AND #4
        BNE fxg9
        JSR fxval
        LDY #4
        BCC fxmark
        LDA FXK
        BNE fxb1
        STA SHY
        LDA FXC
        JSR fxarr
fxb0:   LDA #0
        SEC
        RTS
fxb1:   CMP #2
        BCC fxtail
        BNE fxb3
        LDA FXC                 ; NAME <- value
        JSR fxarr
        LDY #1
        STY SHY
        LDA (IP),Y
        STA NL
        INY
        LDA (IP),Y
        STA NP
        INY
        LDA (IP),Y
        STA NP+1
        JSR setlocal
        JMP fxb0
fxb3:   LDA TTOP                ; a system function
        LDX TTOP+1
        JSR epush
        LDA FXC
        JSR fxarr
        LDA AV
        STA AR
        LDA AV+1
        STA AR+1
        LDA #K_SYS
        LDX FXO
        JSR mkfunc
        LDA #0
        STA AL+1
        STA MSHY
        JSR monadw
        LDA MSHY
        STA SHY
        JSR freeto
        JMP fxb0
; the function again with new arguments. The second time on they are one
; number each where tailtry puts them, right after the tokens: the new
; ones written over them
fxtail: LDA FXA
        BEQ fxta1
        LDY FXC
        DEY
        BNE fxta5
        LDY LOCBASE             ; the left one there?
        INY
        CPY SYMN
        BCS fxta5
        LDY #21
        LDA (WA),Y
        CMP #C_ALPHA
        BNE fxta5
fxta1:  LDY FXR
        DEY
        BNE fxta5
        LDA FULL                ; TB + 4 * (FULL + 1)
        CLC
        ADC #1
        ASL
        ASL
        TAY
        LDA #0
        ADC TB+1
        STA EP+1
        TYA
        CLC
        ADC TB
        STA EP
        BCC fxta2
        INC EP+1
fxta2:  LDY #16
        CMP (WA),Y
        BNE fxta5
        INY
        LDA EP+1
        CMP (WA),Y
        BNE fxta5
        LDY #0
        LDA (EP),Y
        INY
        ORA (EP),Y
        BNE fxta5
        LDA FXA
        BEQ fxta4
        CLC
        LDA EP
        ADC #13
        TAY
        LDA EP+1
        ADC #0
        STA Z0+1
        STY Z0
        LDY #37
        CMP (WA),Y
        BNE fxta5
        DEY
        LDA Z0
        CMP (WA),Y
        BNE fxta5
        LDY #0
        LDA (Z0),Y
        INY
        ORA (Z0),Y
        BEQ fxta4
fxta5:  JMP fxta8
fxta4:  LDA #8                  ; the right one is deeper on the stack
        JSR fxadv
        LDA FXA
        BEQ fxta6
        LDA EP                  ; the left one first
        PHA
        LDA EP+1
        PHA
        LDA #13
        JSR fxadv
        JSR fxput
        PLA
        STA EP+1
        PLA
        STA EP
fxta6:  JSR fxput
        LDX LOCBASE
        INX
        LDA #5
        LDY FXA
        BEQ fxta7
        INX
        LDA #18
fxta7:  STX SYMN
        JSR fxadv
        LDA EP
        STA TTOP
        STA LOCTOP
        LDA EP+1
        STA TTOP+1
        STA LOCTOP+1
        LDA #0
        STA TI
        LDA FULL
        STA TEND
fxta9:  JSR rt_brk              ; RUN/STOP
        LDA #1
        SEC
        RTS
fxadv:  CLC
        ADC EP
        STA EP
        BCC fxad1
        INC EP+1
fxad1:  RTS
fxta8:  LDA #0                  ; as tailtry does it
        STA AL+1
        LDA FXA
        BEQ fxta3
        LDA FXC
        JSR fxarr
        LDA AV
        STA AL
        LDA AV+1
        STA AL+1
fxta3:  LDA FXR
        JSR fxarr
        LDA CURDFN
        STA TFT
        LDA CURDFN+1
        STA TFT+1
        LDA CURDL
        STA TFL
        JSR tt5
        JMP fxta9

; (the end of the quick way)

