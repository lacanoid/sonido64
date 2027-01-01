; CBASIC's runtime, step 2 (docs/languages/CBASIC.md, Variables and strings): strings,
; DATA, INPUT, GET, DEF FN, arrays of more dimensions; below $9D00.
; A string is a descriptor: its length, its text's address. A text made while
; the program runs is in the strings' room (heap0 to heap, upwards), behind
; two bytes: its descriptor's address, or its length and 0: garbage. So
; making room (gc) goes through it once, whatever is in it. Others are where
; they stand in the program. The string worked on: SD, its descriptor's
; address: a variable's, or a temporary's (tst).

.ifndef C128
SD      = $49                   ; (zero page neither the ROM's arithmetic nor
W       = $4B                   ;  the KERNAL writes)
L       = $4D
.endif

rt_sl:  sta SD                  ; the string A/Y
        sty SD+1
        rts
rt_sdp: lda P                   ; the array's element
        ldy P+1
        jmp rt_sl
rt_ells:
        jsr rt_elem
        jmp rt_sl
rt_ap:  lda P                   ; the element's address kept
        sta AP
        lda P+1
        sta AP+1
        rts

rt_spu: ldx ssp                 ; the string waits (+, comparisons, LEFT$)
        cpx #NSS
        bcs cplx
        lda SD
        sta ss_l,x
        lda SD+1
        sta ss_h,x
        inc ssp
        rts
spop:   dec ssp                 ; it is back, in W
        ldx ssp
        lda ss_l,x
        sta W
        lda ss_h,x
        sta W+1
        rts
rt_ixb: jsr rt_byte             ; a number waits: a byte,
        jmp ixp1
rt_ixp: jsr rt_toi              ; an index
        lda AH
        bpl ixp1
        jmp iqerr
ixp1:   ldx ixp
        cpx #NSS
        bcs cplx
        lda AL
        sta ix_l,x
        lda AH
        sta ix_h,x
        inc ixp
        rts
ixpop:  dec ixp                 ; back in AL/AH
        ldx ixp
        lda ix_h,x
        sta AH
        lda ix_l,x
        sta AL
        rts
cplx:   ldx #25                 ; ?FORMULA TOO COMPLEX
        jmp (IERROR)

; ---- the strings' room ------------------------------------------------
; a text of A characters: SR its descriptor. Z: none
salloc: sta SR
        cmp #0
        bne @a
        sta SR+1
        sta SR+2
        rts
@a:     jsr @try
        bcs @x
        jsr gc
        jsr @try
        bcs @x
        jmp fsfull
@try:   clc
        lda heap
        sta R
        adc #2
        sta SR+1
        lda heap+1
        sta R+1
        adc #0
        sta SR+2
        lda SR+1
        adc SR
        tax
        lda SR+2
        adc #0
        tay
        stx T
        lda htop
        cmp T
        sty T
        lda htop+1
        sbc T
        bcc @x
        stx heap
        sty heap+1
        ldy #0
        lda #<SR
        sta (R),y
        iny
        lda #>SR
        sta (R),y
@x:     rts

; the live texts together at the bottom
gc:     lda heap0
        sta M
        sta N
        lda heap0+1
        sta M+1
        sta N+1
@l:     lda M
        cmp heap
        lda M+1
        sbc heap+1
        bcs @end
        ldy #1
        lda (M),y
        bne @live
        dey
        lda (M),y
        clc
        adc M
        sta M
        bcc @2
        inc M+1
@2:     lda M
        clc
        adc #2
        sta M
        bcc @l
        inc M+1
        bne @l
@live:  sta (N),y
        sta R+1
        dey
        lda (M),y
        sta (N),y
        sta R
        lda M
        clc
        adc #2
        sta M
        bcc @3
        inc M+1
@3:     lda N
        clc
        adc #2
        sta N
        bcc @4
        inc N+1
@4:     lda (R),y               ; (Y 0)
        sta T
        iny
        lda N
        sta (R),y
        iny
        lda N+1
        sta (R),y
        ldy #0
@c:     lda (M),y
        sta (N),y
        iny
        cpy T
        bne @c
        tya
        clc
        adc M
        sta M
        bcc @5
        inc M+1
        clc
@5:     tya
        adc N
        sta N
        bcc @l
        inc N+1
        bcs @l
@end:   lda N
        sta heap
        lda N+1
        sta heap+1
        rts

; N = the block of the descriptor R; C: it is in the strings' room, X its
; length
block:  ldy #0
        lda (R),y
        beq @no
        tax
        iny
        lda (R),y
        sec
        sbc #2
        sta N
        iny
        lda (R),y
        sbc #0
        sta N+1
        lda N
        cmp heap0
        lda N+1
        sbc heap0+1
        rts
@no:    clc
        rts
; the text of the descriptor R is garbage; the last one: gone at once
sfree:  jsr block
        bcc @x
        txa
        ldy #0
        sta (N),y
        iny
        clc
        adc N
        sta T
        lda N+1
        adc #0
        pha
        lda #0
        sta (N),y
        lda T
        clc
        adc #2
        sta T
        pla
        adc #0
        cmp heap+1
        bne @x
        lda T
        cmp heap
        bne @x
        lda N
        sta heap
        lda N+1
        sta heap+1
@x:     rts
; the descriptor SD is its text's
slink:  lda SD
        sta R
        lda SD+1
        sta R+1
        jsr block
        bcc @x
        ldy #0
        lda SD
        sta (N),y
        iny
        lda SD+1
        sta (N),y
@x:     rts

; is R the last temporary? Z
istemp: lda R+1
        cmp #>tst
        bne @x
        lda tsp
        clc
        adc #<(tst-3)
        cmp R
@x:     rts
; SD, W: done with; its text too, if it is a temporary's
dropsd: lda SD
        ldy SD+1
dropay: sta R
        sty R+1
        jsr istemp
        bne @x
        lda tsp
        sec
        sbc #3
        sta tsp
        jmp sfree
@x:     rts
dropw:  lda W
        ldy W+1
        jmp dropay
; SR a temporary now, SD it
sres:   lda tsp
        cmp #3*NTST
        bcc *+5
        jmp cplx
        tax
        adc #3
        sta tsp
        lda SR
        sta tst,x
        lda SR+1
        sta tst+1,x
        lda SR+2
        sta tst+2,x
        txa
        clc
        adc #<tst
        sta SD
        lda #>tst
        sta SD+1
        jmp slink

; the text of the descriptor A/Y to M, M behind it
scopy:  sta R
        sty R+1
        ldy #0
        lda (R),y
        beq @x
        sta T
        iny
        lda (R),y
        sta N
        iny
        lda (R),y
        sta N+1
        ldy #0
@c:     lda (N),y
        sta (M),y
        iny
        cpy T
        bne @c
        tya
        clc
        adc M
        sta M
        bcc @x
        inc M+1
@x:     rts
srm:    lda SR+1                ; M = SR's text
        sta M
        lda SR+2
        sta M+1
        rts

; the text behind the call: its length, itself
rt_slit:
        pla
        sta R
        pla
        sta R+1
        ldy #1
        lda (R),y
        sta SR
        clc
        lda R
        adc #2
        sta SR+1
        lda R+1
        adc #0
        sta SR+2
        lda SR
        sec
        adc R
        tax
        lda R+1
        adc #0
        pha
        txa
        pha
        jmp sres

; the one waiting + SD
rt_cat: jsr spop
        ldy #0
        clc
        lda (W),y
        adc (SD),y
        bcs @long
        jsr salloc
        jsr srm
        lda W
        ldy W+1
        jsr scopy
        lda SD
        ldy SD+1
        jsr scopy
        jsr dropsd
        jsr dropw
        jmp sres
@long:  ldx #23                 ; ?STRING TOO LONG
        jmp (IERROR)

; the one waiting against SD: A = 0, 1 (greater), $FF, as rt_cmp
rt_scmp:
        jsr spop
        ldy #1
        lda (W),y
        sta N
        lda (SD),y
        sta M
        iny
        lda (W),y
        sta N+1
        lda (SD),y
        sta M+1
        ldy #0
        lda (W),y
        cmp (SD),y
        bcc @m
        lda (SD),y
@m:     sta T
@l:     cpy T
        beq @len
        lda (N),y
        cmp (M),y
        bne @d
        iny
        bne @l
@len:   ldy #0
        lda (W),y
        cmp (SD),y
@d:     php
        lda #0
        plp
        beq @k
        lda #1
        bcs @k
        lda #$FF
@k:     pha
        jsr dropsd
        jsr dropw
        pla
        rts

; SD to the variable A/Y, to the element at AP
rt_ssa: lda AP
        ldy AP+1
rt_sst: sta W
        sty W+1
        cmp SD
        bne @1
        cpy SD+1
        beq @x
@1:     lda SD
        sta R
        lda SD+1
        sta R+1
        jsr istemp
        bne @2
        lda tsp                 ; a temporary's text changes hands
        sec
        sbc #3
        sta tsp
        bcs @put
@2:     jsr block
        bcc @put
        txa                     ; a variable's: a copy
        jsr salloc
        jsr srm
        lda SD
        ldy SD+1
        jsr scopy
        lda #<SR
        sta SD
        lda #>SR
        sta SD+1
@put:   lda W
        sta R
        lda W+1
        sta R+1
        jsr sfree
        ldy #2
@c:     lda (SD),y
        sta (W),y
        dey
        bpl @c
        lda W
        sta SD
        lda W+1
        sta SD+1
        jmp slink
@x:     rts

; ---- the functions ----------------------------------------------------
rt_mid2:                        ; MID$(A$,I)
        lda #255
        sta L
        bne mid
rt_left:
        jsr rt_byte
        sta L
        jsr spop
        lda #0
        beq sub
rt_mid: jsr rt_byte
        sta L
mid:    jsr ixpop
        beq @e
        jsr spop
        dec AL
        lda AL
        jmp sub
@e:     jmp iqerr
rt_right:
        jsr rt_byte
        sta L
        jsr spop
        ldy #0
        lda (W),y
        sec
        sbc L
        bcs sub
        tya
; W's text from A on, up to L characters
sub:    sta SG
        ldy #0
        lda (W),y
        sec
        sbc SG
        bcs @1
        tya
@1:     cmp L
        bcc @2
        lda L
@2:     jsr salloc
        jsr srm
        ldy #1
        lda (W),y
        clc
        adc SG
        sta N
        iny
        lda (W),y
        adc #0
        sta N+1
        ldy #0
@c:     cpy SR
        beq @d
        lda (N),y
        sta (M),y
        iny
        bne @c
@d:     jsr dropw
        jmp sres

rt_str: jsr tofac
        jsr FOUT
        lda #0
        ldy #1
; the text at A/Y, a 0 at its end, as a string
strz:   sta W
        sty W+1
        ldy #$FF
@l:     iny
        lda (W),y
        bne @l
        tya
strn:   jsr salloc              ; (A characters)
        jsr srm
        ldy #0
@c:     cpy SR
        beq @d
        lda (W),y
        sta (M),y
        iny
        bne @c
@d:     jmp sres
rt_chrs:
        jsr rt_byte
chr1:   pha
        lda #1
        jsr salloc
        jsr srm
        pla
        ldy #0
        sta (M),y
        jmp sres
rt_len: ldy #0
        lda (SD),y
lenx:   pha
        jsr dropsd
        pla
        jmp rt_lda
rt_asc: jsr sdtxt
        beq @e
        ldy #0
        lda (N),y
        jmp lenx
@e:     jmp iqerr
sdtxt:  ldy #1                  ; N = SD's text, A its length, Z
        lda (SD),y
        sta N
        iny
        lda (SD),y
        sta N+1
        ldy #0
        lda (SD),y
        rts
rt_val: jsr sdtxt
        cmp #89
        bcc @1
        lda #88
@1:     tay
        lda #0
@c:     sta BUF,y
        dey
        cpy #$FF
        beq @d
        lda (N),y
        jmp @c
@d:     jsr dropsd
        lda #<BUF
        sta TXTPTR
        lda #>BUF
        sta TXTPTR+1
        jsr CHRGOT
finn:   jsr FIN                 ; the number at TXTPTR, an integer if it is
facn:   lda #$FF                ; one (facn: FAC)
        sta AT
        ldx #<tf2
        ldy #>tf2
        jsr MOVMF
        jsr rt_int
        lda AT
        bne @b
        lda #<tf2
        ldy #>tf2
        jsr rt_cmp
        beq @x
@b:     lda #<tf2
        ldy #>tf2
        jmp rt_ld
@x:     rts
rt_sprt:                        ; PRINT it
        jsr sdtxt
        sta L
@l:     cpy L
        beq @d
        lda (N),y
        jsr CHROUT
        iny
        bne @l
@d:     jmp dropsd
rt_fre: jsr gc
        sec
        lda htop
        sbc heap
        pha
        lda htop+1
        sbc heap+1
        tay
        pla
        jmp rt_ldi
rt_pos: lda PNTR
        jmp rt_lda

.ifdef C128
rt_tis: jsr RDTIM               ; TI$: the clock in digits, each how often its
        sta AL                  ; jiffies go into it
        stx AH
        sty AT
        ldx #0
@d:     lda #'0'
        sta $0100,x
@s:     sec
        lda AL
        sbc tisl,x
        sta N
        lda AH
        sbc tism,x
        tay
        lda AT
        sbc tish,x
        bcc @n
        sta AT
        sty AH
        lda N
        sta AL
        inc $0100,x
        bne @s
@n:     inx
        cpx #6
        bne @d
        ldy #0
        sty W
        iny
        sty W+1
        lda #6
        jmp strn
tisl:   .lobytes 2160000, 216000, 36000, 3600, 600, 60
tism:   .hibytes 2160000, 216000, 36000, 3600, 600, 60
tish:   .bankbytes 2160000, 216000, 36000, 3600, 600, 60
rt_stis:                        ; TI$ = SD
        jsr sdtxt
        cmp #6
        bne @e
        ldx #0
        stx AL
        stx AH
        stx AT
        ldy #0
@l:     lda AL                  ; AT AH AL = itself * what the digit before counts
        sta M
        lda AH
        sta M+1
        lda AT
        sta SG
        ldx stisf,y
        jmp @m1
@m:     clc
        lda AL
        adc M
        sta AL
        lda AH
        adc M+1
        sta AH
        lda AT
        adc SG
        sta AT
@m1:    dex
        bne @m
        cpy #6
        beq @set
        lda (N),y               ; + this one
        sec
        sbc #'0'
        bcc @e
        cmp #10
        bcs @e
        adc AL
        sta AL
        bcc @1
        inc AH
        bne @1
        inc AT
@1:     iny
        bne @l
@set:   jsr dropsd
        ldx AH
        ldy AT
        lda AL
        jmp SETTIM
@e:     jmp iqerr
stisf:  .byte 1, 10, 6, 10, 6, 10, 60
.else
rt_tis: jsr GETTIM              ; TI$: the ROM's own way
        sty $5E
        dey
        sty $71
        ldy #6
        sty $5D
        ldy #$24
        jsr FOUTIM
        lda #$FF
        ldy #0
        sta W
        sty W+1
        lda #6
        jmp strn
rt_stis:                        ; TI$ = SD
        jsr sdtxt
        cmp #6
        bne @e
        lda N
        sta $22
        lda N+1
        sta $23
        jsr dropsd              ; (the text stays until the next is made)
        jmp TIMSET
@e:     jmp iqerr
.endif

; ---- GET, DATA, INPUT -------------------------------------------------
rt_gets:
        jsr GETIN
        cmp #0
        beq @0
        jmp chr1
@0:     jsr salloc
        jmp sres
rt_getn:
        jsr GETIN
        sta BUF
        lda #0
        sta BUF+1
        jsr tobuf
        jsr fldn
        bcs @e
        rts
@e:     lda #$FF                ; ?SYNTAX ERROR, no line, as BASIC
        sta CURLIN+1
snerr:  ldx #11
        jmp c_err

; a number's, a string's field behind TXTPTR; C: something else behind it
fldn:   jsr CHRGET
        jsr finn
        jsr CHRGOT
delim:  beq @y
        cmp #','
        beq @y
        sec
        rts
@y:     clc
        rts
flds:   jsr CHRGET
        ldx #','
        stx T
        ldx #':'
        stx L
        cmp #'"'
        bne @s
        sta T
        sta L
        inc TXTPTR
        bne @s
        inc TXTPTR+1
@s:     ldy #0
@l:     lda (TXTPTR),y
        beq @e
        cmp T
        beq @e
        cmp L
        beq @e
        iny
        bne @l
@e:     sty SR
        cmp #'"'
        bne @1
        iny
@1:     lda TXTPTR
        sta SR+1
        lda TXTPTR+1
        sta SR+2
        tya
        clc
        adc TXTPTR
        sta TXTPTR
        bcc @2
        inc TXTPTR+1
@2:     jsr CHRGOT
        jmp delim

; DATA: linked blocks: the next one's address, the line, a comma, the text, 0
rt_rset:                        ; RESTORE
        lda dfirst
        sta dnx
        lda dfirst+1
        sta dnx+1
        lda #<zero
        sta dptr
        lda #>zero
        sta dptr+1
        rts
rdnx:   lda dptr
        ldx dptr+1
        sta TXTPTR
        stx TXTPTR+1
        ldy #0
        lda (TXTPTR),y
        bne @x
        ldx dnx+1
        beq @od
        lda dnx
        sta R
        stx R+1
        lda (R),y
        sta dnx
        iny
        lda (R),y
        sta dnx+1
        iny
        lda (R),y
        sta dlin
        iny
        lda (R),y
        sta dlin+1
        clc
        lda R
        adc #4
        sta TXTPTR
        lda R+1
        adc #0
        sta TXTPTR+1
@x:     rts
@od:    ldx #13                 ; ?OUT OF DATA
        jmp (IERROR)
rt_rdn: jsr rdnx
        jsr fldn
rdfin:  lda TXTPTR
        sta dptr
        lda TXTPTR+1
        sta dptr+1
        bcc @x
        lda dlin
        sta CURLIN
        lda dlin+1
        sta CURLIN+1
        jmp snerr
@x:     rts
rt_rds: jsr rdnx
        jsr flds
        jsr rdfin
        jmp sres

tobuf:  lda #<(BUF-1)
        sta TXTPTR
        lda #>(BUF-1)
        sta TXTPTR+1
        rts
; INPUT: the call, then the address behind the statement (an empty line)
rt_inp: pla
        sta iret
        pla
        sta iret+1
        tsx
        stx isp
@again: lda chan                ; (INPUT#: no question mark)
        bne @f
        jsr rt_ptxt
        .byte "? ", 0
@f:     jsr getl
        lda iret
        sta R
        lda iret+1
        sta R+1
        lda BUF
        bne @go
        lda chan                ; a file's empty lines: passed over, unless
        beq @skip               ; the device does not answer
        jsr rt_brk
        lda STATUS
        and #2
        beq @again
@skip:  ldy #1
        lda (R),y
        tax
        iny
        lda (R),y
        sta R+1
        stx R
        jmp (R)
@go:    lda #0
        sta inxt
        lda R
        clc
        adc #2
        tax
        lda R+1
        adc #0
        pha
        txa
        pha
        rts
redo:   lda chan
        beq @k
        ldx #24                 ; ?FILE DATA
        jmp (IERROR)
@k:     jsr rt_ptxt
        .byte "?REDO FROM START", 13, 0
        ldx isp
        txs
        lda #0
        sta tsp
        sta ssp
        sta ixp
        lda iret+1              ; the statement's call again
        pha
        lda iret
        pha
        jmp rt_inp
getl:   ldx #0                  ; a line to BUF
@l:     jsr CHRIN
        cmp #13
        beq @e
        sta BUF,x
        inx
        cpx #89
        bcc @l
        ldx #23
        jmp (IERROR)
@e:     lda #0
        sta BUF,x
        jsr tobuf
        lda chan
        bne @r
        jmp rt_cr
@r:     rts
nxf:    lda inxt                ; the next field; the line over: another one
        beq @f
        jsr CHRGOT
        bne @x
        lda chan
        bne @n
        jsr rt_ptxt
        .byte "?? ", 0
@n:     jmp getl
@f:     inc inxt
@x:     rts
rt_iin: jsr nxf
        jsr fldn
        bcc *+5
        jmp redo
        rts
rt_iis: jsr nxf
        jsr flds
        bcc *+5
        jmp redo
        lda SR+1
        sta W
        lda SR+2
        sta W+1
        lda SR
        jmp strn
rt_ine: ldy #0
        lda (TXTPTR),y
        beq @x
        lda chan
        bne @x
        jsr rt_ptxt
        .byte "?EXTRA IGNORED", 13, 0
@x:     rts

; ---- DEF FN -----------------------------------------------------------
; the call, the function's variable, JMP over, its number's variable, its code
rt_def: pla
        sta R
        pla
        sta R+1
        ldy #1
        lda (R),y
        sta P
        iny
        lda (R),y
        sta P+1
        lda R
        clc
        adc #6
        ldx R+1
        bcc @1
        inx
@1:     ldy #1
        sta (P),y
        txa
        iny
        sta (P),y
        lda R
        clc
        adc #2
        tax
        lda R+1
        adc #0
        pha
        txa
        pha
        rts
; FN: its variable at A/Y, the number in the accumulator, X temporaries used
rt_fn:  sta R
        sty R+1
        stx T
        ldy #2
        lda (R),y
        bne *+5
        jmp @u
        pha
        dey
        lda (R),y
        sta R
        pla
        sta R+1
        txa                     ; the temporaries kept
        asl a
        asl a
        adc T
        sta T
        tax
@t:     dex
        bmi @td
        lda temps,x
        pha
        jmp @t
@td:    lda T
        pha
        ldy #0                  ; the variable kept
        lda (R),y
        sta P
        iny
        lda (R),y
        sta P+1
        ldy #4
@v:     lda (P),y
        pha
        dey
        bpl @v
        lda P
        pha
        lda P+1
        pha
        lda R
        clc
        adc #2
        sta R
        bcc @1
        inc R+1
@1:     jsr rt_stp
        jsr @go
        pla
        sta P+1
        pla
        sta P
        ldy #0
@w:     pla
        sta (P),y
        iny
        cpy #5
        bne @w
        pla
        sta T
        ldx #0
@r:     cpx T
        beq @x
        pla
        sta temps,x
        inx
        bne @r
@x:     rts
@go:    jmp (R)
@u:     ldx #27                 ; ?UNDEF'D FUNCTION
        jmp (IERROR)

; ---- arrays -----------------------------------------------------------
; the pointer at A/Y, X indices waiting: its element: P, A/Y
rt_eln: sta P
        sty P+1
        stx dims
        ldy #1
        lda (P),y
        bne @have
        lda P
        pha
        lda P+1
        pha
        ldx dims
@ten:   stx T
        lda #10
        ldy #0
        jsr rt_ldi
        jsr ixp1
        ldx T
        dex
        bne @ten
        lda dims
        pha
        jsr dimp
        pla
        sta dims
        pla
        sta P+1
        pla
        sta P
@have:  ldy #0
        lda (P),y
        sta M
        iny
        lda (P),y
        sta M+1                 ; M the block; the dimensions below it
        lda dims
        asl a
        sta T
        lda M
        sec
        sbc T
        sta M
        bcs @1
        dec M+1
@1:     lda #0
        sta R
        sta R+1
        sta SG
@l:     ldy SG
        lda (M),y               ; R = R * this one's count + its index
        sta N
        iny
        lda (M),y
        sta N+1
        jsr mul16
        jsr ixpop
        ldy SG
        cmp (M),y
        iny
        lda AH
        sbc (M),y
        bcs @bad
        iny
        sty SG
        clc
        lda R
        adc AL
        sta R
        lda R+1
        adc AH
        sta R+1
        dec dims
        bne @l
        lda R
        ldy R+1
        jsr rt_ldi
        lda M
        clc
        adc SG
        ldy M+1
        bcc @2
        iny
@2:     jmp rt_idx
@bad:   ldx #18                 ; ?BAD SUBSCRIPT
        jmp (IERROR)
; R = R * N (C: too big)
mul16:  lda R
        sta AD
        lda R+1
        sta AD+1
        ldy #0
        sty R
        sty R+1
@l:     lda AD
        ora AD+1
        beq @x
        lsr AD+1
        ror AD
        bcc @n
        clc
        lda R
        adc N
        sta R
        lda R+1
        adc N+1
        sta R+1
        bcs @x
@n:     asl N
        rol N+1
        bcc @l
        lda AD
        ora AD+1
        cmp #1
@x:     rts

; DIM: the pointer at A/Y, X last indices waiting
rt_dim: sta P
        sty P+1
        stx dims
        ldy #1
        lda (P),y
        beq dimp
        ldx #19                 ; ?REDIM'D ARRAY
        jmp (IERROR)
dimp:   lda dims
        sta SG
        lda #1
        sta R
        lda #0
        sta R+1
        ldx ixp
        stx L
@l:     jsr ixpop               ; the counts, and their product
        inc AL
        bne @1
        inc AH
@1:     ldx ixp
        lda AL
        sta ix_l,x
        sta N
        lda AH
        sta ix_h,x
        sta N+1
        jsr mul16
        bcs @m
        dec SG
        bne @l
        lda R                   ; * 5, + 2 and 2 for each
        sta N
        sta AL
        lda R+1
        sta N+1
        sta AH
        ldx #2
@5:     asl N
        rol N+1
        bcs @m
        dex
        bne @5
        clc
        lda N
        adc AL
        sta N
        lda N+1
        adc AH
        bcs @m
        sta N+1
        lda dims
        sec
        rol a
        sec
        adc N
        sta N
        bcc @3
        inc N+1
        beq @m
@3:     jsr @room
        bcs @ok
        lda N
        pha
        lda N+1
        pha
        jsr gc
        pla
        sta N+1
        pla
        sta N
        jsr @room
        bcs @ok
@m:     jmp fsfull
@room:  sec                     ; R = htop - N; C clear: no room
        lda htop
        sbc N
        sta R
        lda htop+1
        sbc N+1
        sta R+1
        bcc @no
        lda R
        cmp heap
        lda R+1
        sbc heap+1
@no:    rts
@ok:    lda R
        sta htop
        sta M
        lda R+1
        sta htop+1
        sta M+1
        ldy #0
        tya
        ldx N+1
        beq @r
@c:     sta (M),y
        iny
        bne @c
        inc M+1
        dex
        bne @c
@r:     cpy N
        beq @z
        sta (M),y
        iny
        bne @r
@z:     ldx L                   ; the counts, the last one first
        ldy #0
@d:     dex
        lda ix_l,x
        sta (R),y
        iny
        lda ix_h,x
        sta (R),y
        iny
        dec dims
        bne @d
        lda AL                  ; all of them
        sta (R),y
        iny
        lda AH
        sta (R),y
        dey
        tya
        clc
        adc R
        ldy #0
        sta (P),y
        lda R+1
        adc #0
        iny
        sta (P),y
        rts

; ---- files ------------------------------------------------------------
; OPEN's and CLOSE's numbers, X of them (4: the name, SD, too)
fpar:   stx L
        cpx #4
        bne @n
        dec L
        jsr sdtxt
        ldx N
        ldy N+1
        jsr SETNAM
        jsr dropsd              ; (the text stays until the next is made)
        jmp @p
@n:     lda #0
        jsr SETNAM
@p:     lda #1
        jsr devsa
        jsr ixpop
        ldx M
        cpx #2                  ; (RS-232: its buffers would be our tables)
        beq @ill
        cpx #3
        bcs @k
        ldy L
        cpy #3
        bcs @k
        inc M+1                 ; no secondary address: 0
@k:     ldy M+1
        jsr SETLFS
        lda AL
        rts
@ill:   ldx #9                  ; ?ILLEGAL DEVICE NUMBER
        jmp (IERROR)
; M the device, M+1 the secondary address: L - A of them given
devsa:  sta T
        ldx #1
        stx M
        ldx #$FF
        stx M+1
        lda L
        sec
        sbc T
        beq @x
        cmp #1
        beq @1
        jsr ixpop
        sta M+1
@1:     jsr ixpop
        sta M
@x:     rts
rt_open:
        jsr fpar
        jsr OPEN
        bcs ioerr
        rts
rt_close:
        jsr fpar
        jsr CLOSE
        bcs ioerr
        rts
ioerr:  tax                     ; the KERNAL's error A: BASIC's number
        bne *+4
        ldx #30                 ; (0: RUN/STOP)
        jmp (IERROR)
rt_cmd: jsr rt_byte             ; what is printed goes to the file
        sta L
        tax
        jsr CHKOUT
io1:    bcs ioerr
        lda L
        sta chan
        rts
rt_fin: jsr rt_byte             ; what is read comes from it
        sta L
        tax
        jsr CHKIN
        jmp io1
noch:   jsr CLALL
rt_unch:
        jsr CLRCHN
        lda #0
        sta chan
        rts
; LOAD "NAME",D,1: the name waits, X numbers. Then the program from its
; first line, as BASIC does it, its variables kept
rt_load:
        stx L
        lda #0
        jsr devsa
        jsr spop
        ldy #1
        lda (W),y
        tax
        iny
        lda (W),y
        pha
        ldy #0
        lda (W),y
        sta T
        pla
        tay
        lda T
        jsr SETNAM
        ldy M+1
        beq @no
        lda L
        cmp #2
        bcc @no
        lda #1
        ldx M
        jsr SETLFS
        lda #0
        jsr LOAD
        bcc *+5
        jmp ioerr
        lda STATUS
        and #$BF
        bne @e
        jsr dropw
        jsr rtstr
        ldx spsave
        txs
        jmp (code)
@e:     ldx #29                 ; ?LOAD
        jmp (IERROR)
; the next program: a made one ends, mk_main starts it (chain; its name FNADR's);
; in the editor it would load over the text
@no:    lda made
        bne *+5
        jmp c_cant
        lda M
        ldx L
        bne @d
        lda FA                  ; (no drive given: the last one)
@d:     sta chain
        jmp finish

rt_wai2:                        ; WAIT AP,mask
        lda #0
        beq wai1
rt_wai3:
        jsr rt_byte
wai1:   sta L
        jsr ixpop
        sta M
@l:     jsr rt_brk
        ldy #0
        lda (AP),y
        eor L
        and M
        beq @l
        rts

chan:   .byte 0                 ; the file CMD, PRINT#, INPUT#, GET# use; 0: none
zero:   .byte 0
dfirst: .word 0                 ; the compiler's: the first DATA
; ---- the REU: while the program is compiled and runs, all of the memory
; from the editor's end is its own; the editor and the source wait in
; xdos64's block CBASIC.MEM (rx_put: always the same pages again)
XSIG    = $CDFE                 ; (common/ultapi.inc: the stub, the function,
XSTUB   = $CE00                 ;  the exchange area)
XFN     = $CC0E
rx_name = $CDC1
rx_nlen = $CDD1
rx_start = $CDD2
rx_end  = $CDD4
rxc_ok  = $CDD8
CAP_REU = $CFDF
REU_CMD = $DF01
REU_C64 = $DF02
REU_ADDR = $DF04
REU_BANK = $DF06
REU_LEN = $DF07
REU_ACR = $DF0A
.ifndef C128                    ; (C128: bank 1, gates.inc)
; the memory from morg's page to BASTOP there. C: no xdos64, REU, room
rout1:  sec
        rts
rout:   lda XSIG
        cmp #'X'
        bne rout1
        lda XSIG+1
        cmp #'U'
        bne rout1
        lda rxc_ok
        cmp #1
        bne rout1
        ldx #rxnl
        stx rx_nlen
@n:     lda rxnm-1,x
        sta rx_name-1,x
        dex
        bne @n
        stx rx_start
        stx rx_end
        lda morg+1
        sta rx_start+1
        lda #>BASTOP
        sta rx_end+1
        lda #16                 ; uf_rx_put
        sta XFN
        jsr XSTUB
        bcs rout1
rfind:  lda #0                  ; the EBR, the REU's last page: where it is
        ldy #$FF
        ldx CAP_REU
        jsr rfar
        ldx #80
@b:     lda LINEB+16,x
        cmp #rxnl
        bne @nb
        lda LINEB+17,x
        bne @nb
        lda LINEB+18,x
        cmp morg+1
        bne @nb
        lda LINEB,x
        cmp #'C'
        bne @nb
        lda LINEB+1,x
        cmp #'B'
        bne @nb
        lda LINEB+21,x
        sec
        sbc morg+1
        sta reupg
        lda LINEB+22,x
        sta reubk
        lda #1
        sta reuout
        clc
        rts
@nb:    txa
        clc
        adc #24
        tax
        cpx #248
        bcs *+5
        jmp @b
        sec
        rts
rxnm:   .byte "CBASIC.MEM"
rxnl    = * - rxnm
; the source's line at LNK (there) to LINEB; LNK = LINEB
rline:  lda LNK+1
        clc
        adc reupg
        tay
        lda LNK
        ldx #<LINEB
        stx LNK
        ldx #>LINEB
        stx LNK+1
        ldx reubk
; 256 bytes from the REU's A, Y, X to LINEB
rfar:   sta REU_ADDR
        sty REU_ADDR+1
        stx REU_BANK
        lda #>LINEB
        ldx #1
; X pages from there to the page A
rget:   sta REU_C64+1
        stx REU_LEN+1
        ldx #0
        stx REU_C64
        stx REU_LEN
        stx REU_ACR
        lda #$91
        sta REU_CMD
        rts
; all of it back
rback:  lda reuout
        beq @x
        lda #0
        sta reuout
        sta REU_ADDR
        lda morg+1
        clc
        adc reupg
        sta REU_ADDR+1
        lda reubk
        sta REU_BANK
        sec
        lda #>BASTOP
        sbc morg+1
        tax
        lda morg+1
        jmp rget
@x:     rts
rnmi:   jsr rback
        jmp (nmiv)
.endif
toobig: lda making              ; (RUN with the text in memory, too)
        ora reuout
        bne @x
        jsr rt_ptxt
        .byte 13, "NO ROOM BESIDE THE TEXT: TRY MAKE", 0
@x:     rts
reuout: .byte 0
.ifndef C128
reupg:  .byte 0
reubk:  .byte 0
.endif
heap0:  .word 0                 ; the strings' room begins
vend:   .word 0                 ; the variables end
dnx:    .word 0
dptr:   .word 0
dlin:   .word 0
iret:   .word 0
isp:    .byte 0
inxt:   .byte 0
tsp:    .byte 0
ssp:    .byte 0
ixp:    .byte 0
dims:   .byte 0


; ---- CLR, RUN, SYS ----------------------------------------------------
rt_clr: jsr noch
        lda vbase               ; (vbase to vend: the variables, 0)
        sta M
        lda vbase+1
        sta M+1
        ldy #0
@l:     lda M
        cmp vend
        lda M+1
        sbc vend+1
        bcs @d
        tya
        sta (M),y
        inc M
        bne @l
        inc M+1
        bne @l
@d:     lda heap0
        sta heap
        lda heap0+1
        sta heap+1
        lda htop0
        sta htop
        lda htop0+1
        sta htop+1
rtstr:  lda #0                  ; (rt_init, too)
        sta tsp
        sta ssp
        sta ixp
        sta FSP
        jmp rt_rset
rt_run: ldx spsave
        txs
        jsr rt_clr
        lda code
        sta R
        lda code+1
        sta R+1
        jmp (R)
rt_adk: sta AD                  ; the address A/Y
        sty AD+1
        rts
rt_sys: lda AD                  ; the address in AD
        sta AP
        lda AD+1
        sta AP+1
rt_sys1:
        lda SPREG
        pha
        lda SAREG
        ldx SAREG+1
        ldy SAREG+2
        plp
        jsr @go
        php
        sta SAREG
        stx SAREG+1
        sty SAREG+2
        pla
        sta SPREG
        rts
@go:    jmp (AP)

        .segment "RSEG"             ; (the room left at $C000)
; ---- the screen -------------------------------------------------------
; PRINT @X,Y: X waits, Y in the accumulator. PLOT X,Y,CH,C: all wait
.ifdef C128
cols:   bit MODE80              ; C: the column A is not on the screen
        bmi @8
        cmp #40
        rts
@8:     cmp #80
        rts
rt_at:  jsr rt_byte
        cmp #25
        bcs @e
        pha
        jsr ixpop
        jsr cols
        bcs @e
        tay
        pla
        tax
        clc
        jmp PLOT
@e:     jmp iqerr
rt_plot:                        ; the colour given
        jsr ixpop
        bit MODE80
        bpl plo_
        and #$0F                ; (the VDC's for it, the text's character set)
        tax
        lda COLOR
        and #$80
        ora COLADJ,x
        jmp plo_
rt_plo3:                        ; (the text's)
        lda COLOR
plo_:   sta L
        jsr ixpop
        sta SG
        jsr ixpop
        cmp #25
        bcs @e
        sta M                   ; * 40, * 80
        asl a
        asl a
        adc M
        sta M
        lda #0
        ldx #3
        bit MODE80
        bpl @m
        inx
@m:     asl M
        rol a
        dex
        bne @m
        sta M+1
        jsr ixpop
        jsr cols
        bcs @e
        bit MODE80
        bmi @v
        tay
        lda M+1
        pha
        ora HIBASE
        sta M+1
        lda SG
        sta (M),y
        pla
        ora #$D8
        sta M+1
        lda L
        sta (M),y
        rts
@e:     jmp iqerr
@v:     adc M                   ; (C clear)
        sta M
        bcc *+4
        inc M+1
        ldy SG                  ; the character, then its attribute
        lda VM3
        jsr @w
        ldy L
        lda VM4
@w:     clc
        adc M+1
        ldx #18
        jsr VDCOUT
        inx
        lda M
        jsr VDCOUT
        tya
        ldx #31
        jmp VDCOUT
.else
rt_at:  jsr rt_byte
        cmp #25
        bcs @e
        pha
        jsr ixpop
        cmp #40
        bcs @e
        tay
        pla
        tax
        clc
        jmp PLOT
@e:     jmp iqerr
rt_plot:                        ; the colour given
        jsr ixpop
        jmp plo_
rt_plo3:                        ; (the text's)
        lda COLOR
plo_:   sta L
        jsr ixpop
        sta SG
        jsr ixpop
        cmp #25
        bcs @e
        sta M                   ; * 40
        asl a
        asl a
        adc M
        sta M
        lda #0
        asl M
        rol a
        asl M
        rol a
        asl M
        rol a
        sta M+1
        jsr ixpop
        cmp #40
        bcs @e
        tay
        lda M+1
        pha
        ora HIBASE
        sta M+1
        lda SG
        sta (M),y
        pla
        ora #$D8
        sta M+1
        lda L
        sta (M),y
        rts
@e:     jmp iqerr
.endif
