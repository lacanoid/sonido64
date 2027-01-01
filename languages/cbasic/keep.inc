; Between the compiler's two passes: where all goes. Runs at $9D00 (the running
; program's tables, BASIC's words: not in use then); it waits in the editor's
; part (cbbuild.py). C: it does not fit. A 1: the code starts elsewhere, once
; more
        .assert * = $9D00, error
places: jsr places1
        bcs @x
        tay
        bne @ok
        lda making
        beq @ok
        lda FP                  ; MAKE: the longest line's code between the
        sta obuf                ;  source and the lines' table, till it is
        clc                     ;  written
        adc maxl
        tax
        lda FP+1
        sta obuf+1
        adc maxl+1
        cpx LNP
        sbc LNP+1
        bcs @x
        lda vbase
        sta mkend
        lda vbase+1
        sta mkend+1
        ldy #0
@ok:    tya
        clc
@x:     rts

places1:
        lda PC                  ; the constants behind the code, then the
        sta codend              ; variables, the arrays' pointers, the arrays
        sta kbase
        lda PC+1
        sta codend+1
        sta kbase+1
        ldy nstub                 ; (the stubs between)
        jsr staddr
        sta kbase
        stx kbase+1
        lda nk
        ldx kbase
        ldy kbase+1
        jsr add5
        stx vbase
        sty vbase+1
        lda nvar
        jsr add5
        stx abase
        sty abase+1
        txa
        clc
        adc na
        bcc @1
        iny
        clc
@1:     adc na
        bcc @2
        iny
@2:     sta heap
        tya
        clc
        adc ilused              ; (::, room for BASIC's own variables)
        sta heap+1
        lda LNP
        sta htop
        lda LNP+1
        sta htop+1
        lda heap+1              ; (MAKE: a page free, for its start)
        clc
        adc making
        ldy making
        bne @m
        adc compact             ; (the stubs' table: 4 pages below htop)
@m:     tay
        lda heap
        cmp htop
        tya
        sbc htop+1
        bcs @no
        ldx #1                  ; the strings behind the variables, the table
@d:     lda heap,x              ;  at the top
        sta vend,x
        sta heap0,x
        lda htop,x
        sta htop0,x
        sta ltab,x
        dex
        bpl @d
        lda #>BASTOP
        sta ltop+1
        lda nkf
        bne place
        clc
        rts
@no:    sec
        rts

; REM ** KF $3000-$3FFF: memory the program must keep free (sprites, letters,
; a bitmap). By pages: kfa to kfe, nkf of
; them, then the lines' table, then the code.
; The table: as high as it can be. The code with its variables: the first
; free stretch that holds them. The strings and arrays: the longest left
.ifdef C128
kpg     = $31
klim    = $32
kn      = $33
kbest   = $34
korg    = $35
kbase0  = $36
.else
kpg     = $4E                   ; the page looked at (the interpreter's)
klim    = $4F                   ; pages from here on are not free
kn      = $50
kbest   = $51
korg    = $52
kbase0  = $46
.endif
place:  lda VARTAB              ; where the program's memory starts
        ldy VARTAB+1
        ldx making
        beq @o
        lda morg
        ldy morg+1
@o:     sta kbase0
        sty korg
        ldx nkf
@v:     dex
        bmi @table
        lda kfe,x
        cmp #$08                ; the screen and below: we are not there
        bcc @v
        lda kfa,x
        cmp #$D0
        bcs @v
        cmp #$A0
        bcc @in
        ldy making              ; under the BASIC ROM: the compiler, else free
        beq @bad
        lda kfe,x
        cmp #$C0
        bcc @v
        bcs @bad
@in:    cmp korg
        beq @bad
        bcc @bad
        lda kfe,x
        cmp #>BASTOP
        bcc @v
@bad:   lda kfln
        sta CURLIN
        lda kfln+1
        sta CURLIN+1
        lda making
        bne @ill
        jsr rt_ptxt
        .byte 13, "THIS MEMORY IS IN USE: TRY MAKE", 0
@ill:   ldx #14                 ; ?ILLEGAL QUANTITY
        jmp c_err
; the lines' table
@table: lda #>BASTOP
        tay                     ; (Y: its end)
        sec
        sbc htop+1
        sta kn
@t:     tya
        sec
        sbc kn
        bcc @no
        sta kpg                 ; its first page
        cmp korg
        bcc @no
        beq @no
        ldx nkf
@t1:    dex
        bmi @tok
        lda kfe,x
        cmp kpg
        bcc @t1
        tya
        cmp kfa,x
        beq @t1
        bcc @t1
        ldy kfa,x               ; below that one
        jmp @t
@tok:   sty ltop+1
        ldx nkf
        lda kpg
        sta klim
        sta kfa,x
        dey
        tya
        sta kfe,x
        inc nkf
; the code
        sec
        lda heap                ; R: its length
        sbc code
        sta R
        lda heap+1
        sbc code+1
        sta R+1
        lda korg
        sta kpg
        lda kbase0
@c:     sta P                   ; it would start at P
        lda kpg
        sta P+1
        jsr kend
        clc
        lda P
        adc R
        tax
        lda P+1
        adc R+1
        bcs @no
        cpx #1
        sbc #0                  ; (its last page)
        cmp kpg
        bcc @here
        jsr kfree               ; the next stretch
        bcs @no
        lda #0
        beq @c
@no:    sec
        rts
@here:  lda P
        cmp code
        bne @move
        lda P+1
        cmp code+1
        beq @heap
@move:  lda P
        sta code
        lda P+1
        sta code+1
        lda #1
        clc
        rts
; the strings and arrays: behind the code first
@heap:  lda #>BASTOP
        sta klim
        lda heap+1
        sta kpg
        jsr kend
        sta htop0+1
        sec
        sbc heap+1
        sta kbest
        ldx nkf
        lda code+1
        sta kfa,x
        lda heap+1
        sta kfe,x
        inc nkf
        lda korg
        ldx ilused              ; (::, only behind it: ilin.inc)
        beq @h0
        lda code+1
@h0:    sta kpg
@h:     jsr kfree               ; then the other stretches
        bcs @x
        lda kpg
        sta P+1
        jsr kend
        sec
        sbc P+1
        cmp kbest
        bcc @h
        beq @h
        sta kbest
        lda kpg
        sta htop0+1
        lda P+1
        sta heap0+1
        lda #0
        sta heap0
        beq @h
@x:     lda #0
        sta htop0
        clc
        rts

; kpg: the end of the free pages from it on
kend0:  inc kpg
kend:   jsr used
        bcc kend0
        lda kpg
        rts
; kpg: the next free page behind it; C: none
kfree:  inc kpg
        lda kpg
        cmp klim
        bcs @x
        jsr used
        bcs kfree
@x:     rts
; C: kpg is not free
used:   lda kpg
        cmp klim
        bcs @x
        ldx nkf
@l:     dex
        bmi @f
        cmp kfa,x
        bcc @l
        lda kfe,x
        cmp kpg
        lda kpg
        bcc @l
@x:     rts
@f:     clc
        rts
