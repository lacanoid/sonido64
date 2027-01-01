VIC_CTL = $D011
VIC_FAST = $D030                ; 1: 2 MHz
; ---- BASIC 7's own: the runtime (CBASIC128 only) ---------------------------
rt_ixad: lda AD                 ; AD waits
        sta AL
        lda AD+1
        sta AH
        jmp ixp1
rt_ixa: jsr rt_adr              ; 0 to 65535 waits
        jmp rt_ixad
rt_xor: jsr rt_adr
        jsr ixpop
        lda AL
        eor AD
        sta AD
        lda AH
        eor AD+1
        sta AD+1
; AD, 0 to 65535, to the accumulator
ldad:   lda AD
        ldy AD+1
        bmi @f
        jmp rt_ldi
@f:     sta tf2+2
        tya
        and #$7F
        sta tf2+1
        lda #0
        sta tf2+3
        sta tf2+4
        lda #$90
        sta tf2
        lda #<tf2
        ldy #>tf2
        jmp rt_ld
rt_hex: jsr rt_adr              ; HEX$: four digits
        ldx #0
        stx W
        lda AD+1
        jsr @b
        lda AD
        jsr @b
        lda #>$0100
        sta W+1
        lda #4
        jmp strn
@b:     pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @d
        pla
        and #$0F
@d:     cmp #10
        bcc @1
        adc #6
@1:     adc #'0'
        sta $0100,x
        inx
        rts
rt_dec: jsr sdtxt               ; DEC: up to four, spaces between
        sta L
        ldy #0
        sty AD
        sty AD+1
        ldx #5
@l:     cpy L
        beq @e
        lda (N),y
        iny
        cmp #' '
        beq @l
        dex
        beq @bad
        sec
        sbc #'0'
        bcc @bad
        cmp #10
        bcc @ok
        sbc #7
        cmp #10
        bcc @bad
        cmp #16
        bcs @bad
@ok:    pha
        lda #4
        sta SG
@s:     asl AD
        rol AD+1
        dec SG
        bne @s
        pla
        ora AD
        sta AD
        bcc @l
@e:     jsr dropsd
        jmp ldad
@bad:   jmp iqerr
; INSTR(the one waiting, SD), from 1; (two waiting, from the accumulator on)
rt_ins3: jsr rt_byte
        beq rt_ie
        pha
        jsr spop
        lda W
        sta SD
        lda W+1
        sta SD+1
        pla
        bne ins
rt_ie:  jmp iqerr
rt_ins2: lda #1
ins:    sta L
        jsr spop
        jsr sdtxt               ; N, AH: what to look for
        sta AH
        cmp #0
        beq @no                 ; (none: 0, as BASIC)
        ldy #1                  ; M, AL: where
        lda (W),y
        sta M
        iny
        lda (W),y
        sta M+1
        ldy #0
        lda (W),y
        sta AL
@l:     clc                     ; does it fit from L on?
        lda L
        adc AH
        bcs @no
        sbc #0                  ; (C clear: 1 less)
        cmp AL
        beq @f
        bcs @no
@f:     ldy L                   ; R = M + L - 1
        dey
        tya
        clc
        adc M
        sta R
        lda M+1
        adc #0
        sta R+1
        ldy #0
@c:     lda (N),y
        cmp (R),y
        bne @d
        iny
        cpy AH
        bne @c
        lda L
        bne @x
@d:     inc L
        bne @l
@no:    lda #0
@x:     pha
        jsr dropsd
        jsr dropw
        pla
        jmp rt_lda
rt_key: lda NDX                 ; GETKEY: until there is one
        ora KYNDX
        bne @x
        jsr rt_brk
        jmp rt_key
@x:     rts
rt_sleep:                       ; AD seconds (on PAL the clock skips jiffies)
        lda TIME+2
@s:     sta T
        lda AD
        ora AD+1
        beq @x
@w:     jsr rt_brk
        sec
        lda TIME+2
        sbc T
        cmp #60
        bcc @w
        lda AD
        bne @1
        dec AD+1
@1:     dec AD
        lda T
        adc #59                 ; (C set)
        jmp @s
@x:     rts
rt_scn: lda #147
        jmp CHROUT
rt_fast: lda VIC_CTL
        and #$6F
        sta VIC_CTL
        lda #1
        sta VIC_FAST
        rts
rt_slow: lda #0
        sta VIC_FAST
        lda VIC_CTL
        and #$7F
        ora #$10
        sta VIC_CTL
        rts
; RESTORE to the line A/Y: the first DATA from it on
rt_rsln: sta AL
        sty AH
        jsr rt_rset
@l:     ldx dnx+1
        beq @x
        stx R+1
        lda dnx
        sta R
        ldy #2
        lda (R),y
        cmp AL
        iny
        lda (R),y
        sbc AH
        bcs @x
        ldy #0
        lda (R),y
        sta dnx
        iny
        lda (R),y
        sta dnx+1
        jmp @l
@x:     rts
; SYS with X values waiting (A, X, Y, P), the address below them
rt_sysr: dex
        bmi @go
        txa
        pha
        jsr ixpop
        pla
        tax
        lda AL
        cpx #3
        beq @p
        sta SAREG,x
        bne rt_sysr
        beq rt_sysr
@p:     sta SPREG
        bne rt_sysr
        beq rt_sysr
@go:    jsr ixpop
        lda AL
        sta AP
        lda AH
        sta AP+1
        jmp rt_sys1
