; :: and the rest of its line, left to the BASIC interpreter when the program
; runs. Four parts, each at LINEB while it is needed (ovget); they wait in the
; editor's part, behind fini.inc (cbbuild.py).
;
; In the program: JSR ilrun (one copy, behind the last line: only in a
; program with ::), then
;   for each simple variable named in the line: its type + 1, its address, its
;   name; 0
;   1, 1, the line's number, the line, 0    as BASIC's own lines stand, so
;   1, 1, the number, SYS ilret, 0          NEWSTT runs the first, then the
;                                           second, which leads back here
; The variables are copied to BASIC's own before and back after. Those have
; ILPG pages behind the program's variables (keep.inc), 0 at the start and
; after CLR: the first byte tells whether BASIC's pointers are set.
ILPG    = 4

        .import __OVER2_SIZE__, __OVER3_SIZE__, __OVER4_SIZE__, __OVER5_SIZE__, __OVER6_SIZE__
ILO3    = __OVER2_SIZE__        ; where they are, for ovget
ILO4    = ILO3 + __OVER3_SIZE__
ILO5    = ILO4 + __OVER4_SIZE__
ILO6    = ILO5 + __OVER5_SIZE__

; ---- compiling one: TXTPTR at the second colon. The names ---------------
        .segment "OVER3"
        .assert * = LINEB, error
ilstmt: lda #ILPG
        sta ilused
        lda ilad
        ldx ilad+1
        jsr ejsr
        lda TXTPTR
        pha
        lda TXTPTR+1
        pha
@n:     jsr CHRGET
@g:     cmp #0
        bne @1
@e:     jmp @end
@1:     cmp #'"'
        bne @4
@q:     jsr CHRGET
        cmp #0
        beq @e
        cmp #'"'
        bne @q
        beq @n
@4:     cmp #T_REM
        beq @e
        ldx #NILNO-1            ; what needs BASIC's program, or ends it
@c:     cmp ilno,x
        beq @cant
        dex
        bpl @c
        cmp #T_THEN
        bne @2
        jsr CHRGET
        bcs @g                  ; (THEN 100: a GOTO)
@cant:  jmp c_cant
@2:     cmp #T_FN               ; (a function: BASIC's own)
        bne @3
        jsr CHRGET
        jsr getname
        clc
        bcc @g
@3:     jsr letter
        bcc @n
        jsr getname
        cmp #'('
        bne @v
        ldx na                  ; an array: BASIC's own, not one of ours
@a:     dex
        bmi @next
        lda atab0,x
        cmp NAM
        bne @a
        lda atab1,x
        cmp NAM+1
        bne @a
        beq @cant
@v:     jsr special             ; (TI, TI$, ST)
        bcs @next
        jsr findvar
        jsr vtyp
        clc
        adc #1
        jsr emit
        lda OPA
        jsr emit
        lda OPA+1
        jsr emit
        lda NAM
        and #$7F
        jsr emit
        lda NAM+1
        and #$7F
        beq @t
        jsr emit
@t:     lda #'%'
        bit NAM
        bmi @s
        lda #'$'
        bit NAM+1
        bpl @next
@s:     jsr emit
@next:  jsr CHRGOT
        jmp @g
@end:   pla
        sta TXTPTR+1
        pla
        sta TXTPTR
        lda #>(LINEB-1)         ; then the part below, in place of this one
        pha
        lda #<(LINEB-1)
        pha
        lda #<ILO4
        ldx #>ILO4
        jmp ovget
ilno:   .byte T_DATA, T_READ, T_RESTORE, T_GOTO, T_GO, T_GOSUB, T_RETURN, T_RUN
        .byte T_LOAD, T_LOAD+1, T_CLR-2, T_CLR-1, T_CLR, T_GET+1 ; (SAVE, CONT, LIST, NEW)
NILNO   = * - ilno

; ---- the line itself -----------------------------------------------------
        .segment "OVER4"
        .assert * = LINEB, error
        jsr ilhead
@l:     inc TXTPTR
        bne *+4
        inc TXTPTR+1
        ldy #0
        lda (TXTPTR),y
        beq @x
        jsr emit
        clc
        bcc @l
@x:     jsr ilhead
        lda #T_SYS
        jsr emit
        clc
        lda ilad
        adc #<(ilret - ilrun)
        sta RL
        lda ilad+1
        adc #0
        sta RH
        ldx #4                  ; in decimal
@d:     lda #'0'
        sta sep
@u:     sec
        lda RL
        sbc p10l,x
        tay
        lda RH
        sbc p10h,x
        bcc @o
        sta RH
        sty RL
        inc sep
        bne @u
@o:     lda sep
        jsr emit
        dex
        bpl @d
        lda #0
        jmp emit
ilhead: lda #0
        jsr emit
        lda #1
        jsr emit
        jsr emit
        lda CURLIN
        jsr emit
        lda CURLIN+1
        jmp emit
p10l:   .lobytes 1, 10, 100, 1000, 10000
p10h:   .hibytes 1, 10, 100, 1000, 10000

; ---- the program's end: ilrun behind it, a page at a time from TOKB ------
        .segment "OVER5"
        .assert * = LINEB, error
        ldx #0
@c:     lda LINEB,x
        sta TOKB,x
        inx
        bne @c
        jmp TOKB + ilend - LINEB
ilend:  lda PC
        sta ilad
        sta codend              ; (herr: ilrun is not one of the lines)
        lda PC+1
        sta ilad+1
        sta codend+1
        lda #<ILO6
        ldx #>ILO6
        jsr ovget
        ldx #0
@1:     lda LINEB,x
        jsr emit
        inx
        bne @1
        lda #<(ILO6 + $100)
        ldx #>(ILO6 + $100)
        jsr ovget
        ldx #0
@2:     lda LINEB,x
        jsr emit
        inx
        cpx #<__OVER6_SIZE__
        bne @2
        rts
        .assert __OVER6_SIZE__ > $100 && __OVER6_SIZE__ < $200, lderror, "ilend: two pages"

; ---- running one --------------------------------------------------------
; It is copied into the program: branches only, no address of its own
        .segment "OVER6"
        .assert * = LINEB, error
ilrun:  tsx
        stx ilsp
        lda FSP
        sta ilfsp
        inc running             ; (2: herr)
        lda vend
        sta INDEX
        lda vend+1
        sec
        sbc #ILPG
        sta INDEX+1
        ldy #0
        lda (INDEX),y
        bne il_on
        lda #1
        sta (INDEX),y
        inc INDEX
        bne *+4
        inc INDEX+1
        ldx #4
il_i:   lda INDEX               ; no variables yet
        sta VARTAB,x
        lda INDEX+1
        sta VARTAB+1,x
        dex
        dex
        bpl il_i
        lda vend
        sta FRETOP
        sta MEMSIZ
        lda vend+1
        sta FRETOP+1
        sta MEMSIZ+1
il_on:  lda #TEMPST
        sta TEMPPT
        lda #0
        sta SUBFLG
        sta ildir
il_pass: ldx ilsp                ; the variables, once each way
        lda $0101,x
        sta TXTPTR
        lda $0102,x
        sta TXTPTR+1
        inc TXTPTR
        bne il_e
        inc TXTPTR+1
il_e:   ldy #0
        lda (TXTPTR),y
        beq il_end
        sta ilt
        iny
        lda (TXTPTR),y
        sta ilv
        iny
        lda (TXTPTR),y
        sta ilv+1
        tya
        sec
        adc TXTPTR
        sta TXTPTR
        bcc *+4
        inc TXTPTR+1
        jsr ilptr
        ldx ildir
        lda VALTYP
        bmi il_str
        txa
        bne il_nout
        lda ilv                 ; a number to BASIC's
        ldy ilv+1
        jsr rt_ld
        ldy #0
        bit INTFLG
        bmi il_ii
        jsr tofac
        ldx VARPNT
        ldy VARPNT+1
        jsr MOVMF
        clc
        bcc il_e
il_ii:  lda AH
        sta (VARPNT),y
        iny
        lda AL
        sta (VARPNT),y
il_e1:  clc
        bcc il_e
il_end: lda ildir
        bne il_back
        pha                     ; (NEXT finds no FOR of ours)
        jmp NEWSTT
il_p1:  bne il_pass
il_back: dec running
        lda ilfsp
        sta FSP
        ldx ilsp
        lda ile
        sta $0101,x
        lda ile+1
        sta $0102,x
        rts
ilret:  ldx ilsp                ; SYS: the line is done
        txs
        lda TXTPTR
        sta ile
        lda TXTPTR+1
        sta ile+1
        inc ildir
        bne il_p1
il_str: txa
        bne il_sout
        lda ilv                 ; a string: BASIC's has the same text
        sta P
        lda ilv+1
        sta P+1
        ldy #2
il_c:   lda (P),y
        sta (VARPNT),y
        dey
        bpl il_c
il_e3:  clc
        bcc il_e1
il_nout: ldy #0                  ; a number back
        bit INTFLG
        bmi il_io
        lda VARPNT
        ldy VARPNT+1
        jsr MOVFM
        jsr facn
        clc
        bcc il_st
il_io:  sty AT
        lda (VARPNT),y
        sta AH
        iny
        lda (VARPNT),y
        sta AL
il_st:  lda ilt
        cmp #3
        php
        lda ilv
        ldy ilv+1
        plp
        beq il_sti
        jsr rt_st
        clc
        bcc il_e3
il_sti: jsr rt_sti
il_e2:  clc
        bcc il_e3
il_sout: ldy #1                  ; a string back, unless it is still ours
        lda vend                ;  (ours are behind vend, BASIC's before)
        cmp (VARPNT),y
        iny
        lda vend+1
        sbc (VARPNT),y
        bcc il_e2
        ldy #0
        lda (VARPNT),y
        jsr salloc
        jsr srm
        lda VARPNT
        ldy VARPNT+1
        jsr scopy
        jsr sres
        lda ilv
        ldy ilv+1
        jsr rt_sst
        clc
        bcc il_e2
