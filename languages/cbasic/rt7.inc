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

; ---- what the ROM does (rom7.inc): the slots, BASIC's variables A to P. Here
; as they stand in BASIC's table, 7 bytes each; a line gets its first ones in
; bank 1 at B1VAR; a string's text has its place behind BASIC's strings
B1VAR   = $0400
B1TXT   = $EE00                 ; 16 of $0102 bytes; BASIC's strings below
NSLOT1  = 16
ZN1     = 10                    ; our zero page, kept: $18,
ZN2     = 29                    ;  $31,
ZN3     = cgend - cgcode        ;  CHRGOT
        .pushseg
        .segment "RLOW"
slots:  .res 7*NSLOT1
        .assert >slots = >(*-1), error, "slots: a page boundary"
zs1:    .res ZN1
zs2:    .res ZN2
zs3:    .res ZN3
b7p:    .res 14                 ; BASIC's pointers from $2D on,
b7ds:   .res ZN3                ;  what it has at CHRGOT: DS$'s text, colours
rrn:    .res 1
sln:    .res 1
slp:    .res 2
gbl:    .res 2
xct:    .res 1
grs:    .res 1                  ; B7_GRAPHIC as it was
        .popseg
b7new:  ldx #ZN3+13             ; a program starts: BASIC has no variables
@l:     lda b7p0,x
        sta b7p,x
        dex
        bpl @l
        rts
b7p0:   .word $1C01, B1VAR, B1VAR+7*NSLOT1, B1VAR+7*NSLOT1, B1TXT, B1TXT, B1TXT
        .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 13  ; ($84: the colours' sources)
        .res ZN3-13, 0
rused:  .byte 0                 ; (1: sprites, sound, a window to put back)

slad:   sta sln                 ; M: the slot A, its name there; Y 1
        asl a
        asl a
        asl a
        sec
        sbc sln
        clc
        adc #<slots
        sta M
        lda #>slots
        sta M+1
        ldy #0
        lda sln
        clc
        adc #'A'
        sta (M),y
        tya
        iny
        sta (M),y
        rts
; a function's result slot gets its name before the line (an earlier line may
; have left it a string's, and BASIC would make a new variable)
rt_slns: jsr slad
        lda #$80
        sta (M),y
        iny
        lda #0                  ; no text yet
        sta (M),y
        rts
rt_slot: pha                    ; the accumulator to the slot A
        jsr tofac
        pla
        jsr slad
        ldx M
        inx
        inx
        ldy M+1
        jmp MOVMF
rt_sloti: pha                   ; as an integer, N%
        jsr rt_toi
        pla
        jsr slad
        lda #$80
        sta (M),y
        dey
        ora (M),y
        sta (M),y
        ldy #2
        lda AH
        sta (M),y
        iny
        lda AL
        sta (M),y
        rts
rt_slil: jsr slad               ; and back
        iny
        lda (M),y
        sta AH
        iny
        lda (M),y
        sta AL
        lda #0
        sta AT
        rts
rt_slotl: jsr slad              ; the accumulator from the slot A
        lda M
        clc
        adc #2
        ldy M+1
        jsr MOVFM
        jmp facn
rt_slots: pha                   ; the string SD to it
        jsr sdtxt
        sta L
        pla
        jsr slad
        lda #$80
        sta (M),y
        iny
        lda L
        sta (M),y
        iny
        lda sln
        asl a
        sta (M),y
        sta LNP2
        iny
        lda #>B1TXT
        adc sln
        sta (M),y
        sta LNP2+1
        lda L
        beq @e
        ldx N
        stx LNK
        ldx N+1
        stx LNK+1
        sec
        jsr xcopy
@e:     jmp dropsd
rt_slsl: jsr slad               ; and back: SD
        iny
        lda (M),y
        sta L
        iny
        lda (M),y
        sta slp
        iny
        lda (M),y
        sta slp+1
        lda L
        jsr salloc
        lda L
        beq @z
        ldx slp
        stx LNK
        ldx slp+1
        stx LNK+1
        ldx SR+1
        stx LNP2
        ldx SR+2
        stx LNP2+1
        clc
        jsr xcopy
        lda slp+1               ; among BASIC's strings: garbage there
        cmp #>B1TXT
        bcs @z
        lda slp
        adc L
        sta LNP2
        lda slp+1
        adc #0
        sta LNP2+1
        lda L
        sta gbl
        lda #$FF
        sta gbl+1
        lda #<gbl
        sta LNK
        lda #>gbl
        sta LNK+1
        lda #2
        sec
        jsr xcopy
@z:     jmp sres
; the first slots, as many as rrn says: C to bank 1, else back
slcopy: php
        lda rrn
        and #$1F
        beq @x
        sta sln
        asl a
        asl a
        asl a
        sec
        sbc sln
        plp
        php
        pha
        bcc @b
        lda #<slots
        ldx #>slots
        sta LNK
        stx LNK+1
        lda #<B1VAR
        ldx #>B1VAR
        sta LNP2
        stx LNP2+1
        bcs @go
@b:     lda #<B1VAR
        ldx #>B1VAR
        sta LNK
        stx LNK+1
        lda #<slots
        ldx #>slots
        sta LNP2
        stx LNP2+1
@go:    pla
        plp
        jmp xcopy
@x:     plp
        rts
; A bytes (1 to 255) from LNK to LNP2; C: bank 0 to 1, else 1 to 0
xcopy:  php
        eor #$FF                ; (CPLOOP counts Y up to 256)
        tay
        iny
        sty xct
        sec
        lda LNK
        sbc xct
        sta LNK
        bcs *+4
        dec LNK+1
        sec
        lda LNP2
        sbc xct
        sta LNP2
        bcs *+4
        dec LNP2+1
        plp
        jsr cpinst
        ldy xct
        jsr CPLOOP
        lda #CR_RAM0
        sta MMU_CR
        rts

; the line behind the call is run
rt_rom: tsx
        lda $0101,x
        sta P
        lda $0102,x
        sta P+1
        ldy #1
        lda (P),y
        sta rrn
        sec
        jsr slcopy
        ldx #ZN1-1
@1:     lda $18,x
        sta zs1,x
        dex
        bpl @1
        ldx #ZN2-1
@2:     lda $31,x
        sta zs2,x
        dex
        bpl @2
        ldx #ZN3-1
@3:     lda CHRGOT,x
        sta zs3,x
        dex
        bpl @3
        clc                     ; TXTPTR: before the line
        lda P
        adc #3
        sta B7_TXTPTR
        lda P+1
        adc #0
        sta B7_TXTPTR+1
        ldx #13
@4:     lda b7p,x
        sta B7_PTRS,x
        dex
        bpl @4
        ldx #ZN3-1
@5:     lda b7ds,x
        sta B7_DSDESC,x
        dex
        bpl @5
        lda #$1B
        sta B7_TEMPPT
        lda #<$09FF             ; its own stack (FOR), empty
        sta B7_STACK
        lda #>$09FF
        sta B7_STACK+1
        lda #$80
        sta B7_RUNMODE
        lda #0
        sta B7_SUBFLG
        sta B7_TRAPNO
        ldy #2                  ; its line: for BREAK IN
        lda (P),y
        sta B7_CURLIN
        iny
        lda (P),y
        sta B7_CURLIN+1
        lda B7_GRAPHIC          ; (given back: the next program's GRAPHIC CLR
        sta grs                 ;  would move it, docs/C128.md, The head)
        lda #1
        sta B7_GRAPHIC          ; (GRAPHIC: nothing is moved)
        sta rused
        inc running             ; (2: herr)
        jsr b7run
        tsx                     ; on behind the line
        clc
        lda B7_TXTPTR
        adc #2
        sta $0101,x
        lda B7_TXTPTR+1
        adc #0
        sta $0102,x
        jsr b7zp
        bit rrn
        bpl @x
        clc
        jmp slcopy
@x:     rts
; our zero page again, BASIC's pointers kept (X kept)
b7zp:   stx xct
        lda grs
        sta B7_GRAPHIC
        dec running
        ldx #13
@4:     lda B7_PTRS,x
        sta b7p,x
        dex
        bpl @4
        ldx #ZN3-1
@5:     lda B7_DSDESC,x
        sta b7ds,x
        dex
        bpl @5
        ldx #ZN1-1
@1:     lda zs1,x
        sta $18,x
        dex
        bpl @1
        ldx #ZN2-1
@2:     lda zs2,x
        sta $31,x
        dex
        bpl @2
        ldx #ZN3-1
@3:     lda zs3,x
        sta CHRGOT,x
        dex
        bpl @3
        lda #$FF
        sta B7_TRAPNO
        lda #0                  ; (the disk commands': names in bank 1)
        tax
        jsr SETBNK
        ldx xct
        rts
; the program is over: no sprites, no sound, the whole screen
b7end:  lda rused
        beq @x
        lda #0
        sta rused
        sta VIC_SPREN
        jsr b7quiet
        lda #0                  ; the text
        sta GRAPHM
        lda PNTR              ; no window; the cursor stays
        pha
        lda TBLX
        pha
        lda #19
        jsr CHROUT
        lda #19
        jsr CHROUT
        pla
        tax
        pla
        tay
        clc
        jmp PLOT
@x:     rts
VIC_SPREN = $D015
        .assert zs3 + ZN3 <= b7p, error
