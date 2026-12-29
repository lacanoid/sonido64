; ===========================================================================
; patch64 - BASIC and the KERNAL copied to the RAM under them, patched by
; patch files, and started from there (docs/PATCH64.md)
;
;   PATCH64 NAME ...  each NAME.PATCH read and checked, then the ROMs
;                     copied to RAM (unless they run there already), the
;                     patches applied in turn, and the machine started
;                     afresh from the RAM; /C: the copy, with no patch
;   PATCH64           what is patched: the ranges that differ; then the
;                     patches there are
;   PATCH64 /L        the patches there are, each with what it is (its
;                     first "?" line), here and in home's LIBS
;   PATCH64 /L NAME   what NAME.PATCH does; nothing applied
;   PATCH64 /G NAME "TEXT"  genpatch: the differences saved as NAME.PATCH,
;                     TEXT what it is
;   PATCH64 /R        the ROMs again
;   /F                though the ROM is another, or an entry point changes
;
; Run from BASIC (a patched machine has no shell) it shows what is patched
; and asks for the rest of the line.
;
; Nothing is written before every file is read and checked. A patched
; machine is a BASIC machine: xdos64's library is in the same RAM, so the
; shells, and programs that use that RAM, put the ROMs back (sys_init,
; common/app.inc; the shells' starts).
; ===========================================================================

        .include "sys.inc"
        .include "keep.inc"
        .include "proginfo.inc"

.define PATCH64_VERSION "0.03"

KEY_RETURN = $0D
N_SIG   = $CF00                 ; the nucleus: "XD"
ROMS_ON = $07                   ; R6510's bits: both ROMs and the I/O
RAM_ON  = $05                   ;  the RAM under the ROMs, the I/O
BASROM  = $A000
KERROM  = $E000
FILES   = $2C00                 ; the patch files, one after another
FILES_E = $98                   ;  (their last page + 1; what is loaded
                                ;  past it would reach BASIC's ROM)
NF_MAX  = 12                    ; patch files in one go
GAP     = 8                     ; differences this close: one line
PACKED  = 32                    ; longer: a packed line
LINE_N  = 100                   ; bytes in a line at most (packed: 200)
; what is always patched: the reset's R6510, and RAMTAS's search for the
; top of memory, which stops at $A000
P_01    = $FDD6                 ; (in IOINIT: LDA #$E7)
P_TOP   = $FD6C                 ; (in RAMTAS)

M_CHECK = 0                     ; scan: the lines checked,
M_APPLY = $80                   ;  written to the RAM,
M_LIST  = $40                   ;  shown

        .segment "ZEROPAGE"
p:      .res 2                  ; in a file
d:      .res 2                  ; in the ROM

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
        prog_info "+PNCEIOATK #T", "NAME ...,/L,/G,/R,/C,/F"

        .segment "CODE"
start:  jmp main
        .include "args.inc"     ; (its macro is used below)

main:   lda #0
        sta nf
        jsr SETMSG
        lda FA                  ; the drive: CLI's current one, else ours
        ldx k_sig
        cpx #'S'
        bne :+
        ldx k_id
        cpx #'A'
        bne :+
        lda k_state
:       cmp #8
        bcs :+
        lda #8
:       sta drive
        lda R6510
        and #ROMS_ON
        ldx #0
        cmp #RAM_ON
        bne :+
        inx
:       stx patched
        lda BUF                 ; from BASIC: what is, then the line asked
        bpl @args
        jsr report
        jsr list
        ldx #t_ask-t_msg
        jsr msg
        lda #' '
        sta BUF
        ldy #1                  ; (args_word: a word is never at BUF)
        sty COUNT
:       jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        sta BUF,y
        iny
        cpy #80
        bcc :-
:       lda #0
        sta BUF,y
        lda #KEY_RETURN
        jsr CHROUT
        lda BUF+1
        bne @args
        rts
@args:  jsr args_mask
        arg_test 'R'
        beq :+
        jmp roms
:       arg_test 'G'
        beq :+
        jmp gen
:       ldy COUNT
        sty ay
        lda #<FILES
        sta fend
        lda #>FILES
        sta fend+1
; each file loaded and checked
@file:  ldy ay
        jsr args_word
        beq @all
        sty ay
        jsr name
        bcs @r
        jsr load
        bcs @r
        ldx #M_CHECK
        arg_test 'L'
        beq :+
        ldx #M_LIST
:       txa
        jsr scan
        bcc @file
@r:     rts
@all:   lda nf
        bne :+
        arg_test 'C'
        bne @go
        arg_test 'L'
        bne @ls
        jsr report
@ls:    jmp list
:       arg_test 'L'
        beq @go
        rts
@go:    jsr known               ; the KERNAL's reset as we know it?
        bcs @r

; the point of no return: nothing of ours after it
        jsr turbo_off
        jsr sid_off
        sei
        lda #0
        sta k_sig
        sta N_SIG
        sta CART_SIG
        lda patched
        bne :+
        jsr copy
:       ldx #0                  ; the patches, in turn
        stx fi
@p:     ldx fi
        cpx nf
        bcs @sys
        lda f_lo,x
        sta p
        lda f_hi,x
        sta p+1
        lda #M_APPLY
        jsr scan
        inc fi
        bne @p
@sys:   ldx #TOP_N-1
:       lda top_new,x
        sta P_TOP,x
        dex
        bpl :-
        lda #$E0 | RAM_ON
        sta P_01
        lda #RAM_ON
        bne restart

; roms: /R
roms:   lda patched
        bne :+
        ldx #t_not-t_msg
        jmp msgr
:       sei
        lda #ROMS_ON
restart:
        sta t
        lda R6510
        and #$F8
        ora t
        sta R6510
        jmp (RESETV)

; turbo_off: 1 MHz, as after a reset (an Ultimate 64)
turbo_off:
        lda $D031
        cmp #$FF
        beq :+
        lda #0
        sta $D031
:       rts

; copy: the ROMs to the RAM under them (written through); sei
copy:   lda #0
        sta d
        tay
        ldx #>BASROM
@pg:    stx d+1
:       lda (d),y
        sta (d),y
        iny
        bne :-
        inx
        beq @r
        cpx #>(BASROM+$2000)
        bne @pg
        ldx #>KERROM
        bne @pg
@r:     rts

; known: carry clear when P_01 and P_TOP are what we replace; else told
known:  lda #<P_01
        sta d
        lda #>P_01
        sta d+1
        jsr rom
        cmp #$E7
        bne @no
        lda #<P_TOP
        sta d
        lda #>P_TOP
        sta d+1
        ldx #0
:       jsr rom
        cmp top_old,x
        bne @no
        inc d
        inx
        cpx #TOP_N
        bcc :-
        clc
        rts
@no:    ldx #t_unk-t_msg
        jsr msgr
        sec
        rts

; RAMTAS's loop (each byte tested), and ours (a byte of each page, up to
; $A000; the RAM's content stays)
top_old:
        .byte $E6,$C2,$B1,$C1,$AA,$A9,$55,$91,$C1,$D1,$C1,$D0,$0F,$2A
        .byte $91,$C1,$D1,$C1,$D0,$08,$8A,$91,$C1,$C8,$D0,$E8,$F0,$E4
TOP_N = * - top_old
top_new:
.org P_TOP
tn_l:   inc $C2
        lda $C2
        cmp #>BASROM
        beq tn_r
        lda ($C1),y
        tax
        eor #$FF
        sta ($C1),y
        cmp ($C1),y
        bne tn_r
        txa
        sta ($C1),y
        jmp tn_l
        .res P_TOP + TOP_N - *, $EA
tn_r:
.reloc
        .assert * - top_new = TOP_N, error, "RAMTAS's loop: its length"

; rom, ram: A = the byte at (d) in the ROM, in the RAM under it; X, Y kept
rom:    lda #ROMS_ON
        .byte $2C
ram:    lda #RAM_ON
        sty ry
        php
        sei
        sta t2
        lda R6510
        pha
        and #$F8
        ora t2
        sta R6510
        ldy #0
        lda (d),y
        sta t2
        pla
        sta R6510
        plp
        ldy ry
        lda t2
        rts

; name: the word at BUF+X (to ag_we): "9:" before it its drive; nm, nl:
; the name, .PATCH added when it has no "."; carry set: told
name:   lda drive
        sta dv
        stx t
        lda #0                  ; digits, then ":": 8-30
@d:     sta t2
        lda BUF,x
        sec
        sbc #'0'
        cmp #10
        bcs @e1
        pha
        lda t2                  ; x 10
        asl a
        asl a
        adc t2
        asl a
        sta t2
        pla
        adc t2
        inx
        bne @d
@e1:    cmp #':'-'0'
        bne @no
        cpx t                   ; (":" first: no number)
        beq @no
        inx
        lda t2
        sta dv
        cmp #8
        bcc @bad
        cmp #31
        bcc @nm
@bad:   ldx #t_drv-t_msg
        jsr msgr
        sec
        rts
@no:    ldx t
@nm:    ldy #0
        sty t                   ; a "." in it?
@c:     cpx ag_we
        bcs @e
        lda BUF,x
        cmp #'.'
        bne :+
        inc t
:       sta nm,y
        inx
        iny
        cpy #NAMEW-7
        bcc @c
@e:     lda t
        bne @ok
        ldx #0
:       lda t_ext,x
        sta nm,y
        iny
        inx
        cpx #6
        bcc :-
@ok:    sty nl
        clc
        rts

; load: nm from dv to fend: p its first line, f_lo, f_hi; carry set: told
load:   lda #0
        sta hp_try
        ldx nf
        cpx #NF_MAX
        bcc :+
        ldx #t_many-t_msg
        jsr msgr
        sec
        rts
:       lda nl
        ldx #<nm
        ldy #>nm
        jsr SETNAM
        lda dv
@op:    tax
        lda #1
        ldy #0
        jsr SETLFS
        lda #0
        ldx fend
        ldy fend+1
        jsr LOAD
        bcc @in
        cmp #5
        beq @dev
        jsr pa_home             ; run64 in a folder: home's LIBS
        bcc @op
        jsr status              ; the drive's words (its light off)
        sec
        rts
@dev:   ldx #t_dev-t_msg
        jsr msgr
        sec
        rts
@in:    stx t
        sty t+1
        lda fend
        sta p
        lda fend+1
        sta p+1
        lda t
        sta fend
        lda t+1
        sta fend+1
        cmp #FILES_E
        bcs @not
        ldy #4                  ; "0 PRINT"RUN64 RESOURCE"
        lda (p),y
        cmp #$99
        bne @not
        ldy #6
:       lda (p),y
        cmp t_res-6,y
        bne @not
        iny
        cpy #6+5
        bcc :-
        ldx nf
        lda p
        sta f_lo,x
        lda p+1
        sta f_hi,x
        inc nf
        clc
        rts
@not:   ldx #t_nopat-t_msg
        jmp fail

; pa_home: nm not there: run64 in a folder of a big drive has its patches in
; LIB there (docs/INSTALL.md, Home). Carry clear: that name set, A the
; drive; not for a drive given (9:NAME) that is another
pa_home:
        lda hp_try
        bne @n1
        inc hp_try
        lda HM_MARK
        cmp #HM_SET
        bne @no
        lda dv
        cmp HM_DRV
        beq :+
        cmp drive
@n1:    bne @no
:       ldy nl
        cpy #17
        bcs @no
        jsr hp_path
        ldy #0
:       lda nm,y
        cmp #':'
        beq @no
        sta hp_nm+2,x
        inx
        iny
        cpy nl
        bcc :-
        inx
        inx
        txa
        ldx #<hp_nm
        ldy #>hp_nm
        jsr SETNAM
        lda HM_DRV
        sta dv
        clc
        rts
@no:    sec
        rts
; hp_path: hp_nm = "//PATH/LIBS/:", X = its length - 2
hp_path:
        lda #'/'
        sta hp_nm
        sta hp_nm+1
        ldx #0
:       lda HM_PATH,x
        sta hp_nm+2,x
        inx
        cpx HM_LEN
        bcc :-
        ldy #0
:       lda hp_dir,y
        sta hp_nm+2,x
        inx
        iny
        cpy #hp_n
        bcc :-
        rts
hp_dir: .byte "LIBS/:"
hp_n = * - hp_dir
HM_NOCODE = 1
        .include "home.inc"     ; (HOME's names alone)

; scan: the file at p, mode A; carry set: told, not to be applied
scan:   sta mode
        lda #0
        sta any
        bit mode
        bvc @l
        jsr pname               ; NAME.PATCH
        lda #KEY_RETURN
        jsr CHROUT
@l:     ldy #1                  ; (the link's high byte: 0 at the end)
        lda (p),y
        beq @end
        iny
        lda (p),y
        sta d
        iny
        lda (p),y
        sta d+1
        lda p                   ; the line's text: (p),y from here
        clc
        adc #4
        sta p
        bcc :+
        inc p+1
:       ldy #0
        lda (p),y
        cmp #$8F
        bne @skip
        iny
        lda (p),y
        cmp #'X'
        bne @skip
        ldy #3
        jsr line
        bcs @r
@skip:  ldy #0
:       lda (p),y
        beq :+
        iny
        bne :-
:       tya
        sec
        adc p
        sta p
        bcc @l
        inc p+1
        bne @l
@end:   lda any
        bne :+
        ldx #t_nopat-t_msg
        jmp fail
:       clc
@r:     rts

; line: line number d, its text at (p),y
line:   lda d+1
        bne @bytes
        lda d
        cmp #10
        bcs @bytes
        lda (p),y
        cmp #'!'
        bne :+
        jmp guard
:       cmp #'?'                ; what it is
        bne @ok
        bit mode
        bvc @ok
        iny
        jsr ptext
@ok:    clc
        rts
@bytes: inc any
        lda d+1                 ; $FA00 up: written less $8000
        bmi :+
        ora #$80
        sta d+1
:       jsr pe_seek
        bit mode
        bvc :+
        jsr paddr
:       lda (p),y
        cmp #'%'
        beq @pack
@run:   lda (p),y
        bne :+
        jmp @done
:       iny
        cmp #' '
        beq @run
        cmp #'"'
        beq @text
        cmp #'$'
        beq @hex
        cmp #'*'
        beq @many
@bad:   ldx #t_bad-t_msg
        jmp fail
@pack:  iny
@pk:    lda (p),y
        bne :+
        jmp @done
:
        iny
        cmp #1
        bne :+
        lda (p),y
        beq @bad
        iny
        eor #$40
:       jsr emit
        bcc @pk
        rts
@text:  lda (p),y
        beq @bad
        iny
        cmp #'"'
        beq @run
        cmp #$5C                ; \" \\, \Y: bit 7 set
        bne @tx
        lda (p),y
        beq @bad
        iny
        cmp #'A'
        bcc @tx
        cmp #'Z'+1
        bcs @tx
        ora #$80
@tx:    jsr emit
        bcc @text
        rts
@hex:   jsr hex2                ; pairs of digits
        bcs @bad
@hx:    jsr emit
        bcs @r
        jsr hex2
        bcc @hx
        bcs @run
@many:  ldx #0                  ; *COUNT,HEX
@mc:    lda (p),y
        iny
        cmp #','
        beq @mv
        sec
        sbc #'0'
        cmp #10
        bcs @bad
        sta t
        txa
        asl a
        asl a
        stx t2
        adc t2
        asl a
        adc t
        tax
        bne @mc
        beq @bad
@mv:    jsr hex2
        bcs @bad
        sta t
        stx cnt
@ml:    lda t
        jsr emit
        bcs @r
        dec cnt
        bne @ml
        jmp @run
@done:  bit mode
        bvc :+
        lda #KEY_RETURN
        jsr CHROUT
:       clc
@r:     rts

; emit: A the byte for d; d + 1; Y kept; carry set: told
emit:   sta eb
        lda d+1                 ; in a ROM? (past $FFFF: $00)
        cmp #>KERROM
        bcs @in
        cmp #>(BASROM+$2000)
        bcs @out
        cmp #>BASROM
        bcs @in
@out:   ldx #t_addr-t_msg
        jmp fail
@in:    bit mode
        bmi @put
        bvs @show
        jsr entry               ; an entry point there?
        bcc @next
        jsr rom
        cmp eb
        beq @next
        arg_test 'F'
        bne @next
        ldx #t_entry-t_msg
        jsr msg
        jsr paddr0
        jsr in_file
        sec
        rts
@put:   tya
        pha
        ldy #0
        lda eb
        sta (d),y
        pla
        tay
        jmp @next
@show:  lda PNTR                ; a character or its hex, to the line's end
        cmp #36
        bcs @next
        lda #' '
        jsr CHROUT
        lda eb
        jsr phex
@next:  inc d
        bne :+
        inc d+1
:       clc
        rts

; pe_seek: pi = the first entry point at d or later (they are in order)
pe_seek:
        ldx #$FF
:       inx
        cpx #PE_N
        bcs :+
        lda pe_lo,x
        cmp d
        lda pe_hi,x
        sbc d+1
        bcc :-
:       stx pi
        rts
; entry: carry set when d is one: from the list, or in the jump table
; ($FF81-$FFF5)
entry:  lda d+1
        cmp #$FF
        bne :+
        lda d
        cmp #$81
        bcc @no
        cmp #$F6
        bcs @no
        rts
:       ldx pi
        cpx #PE_N
        bcs @no
        lda pe_lo,x
        cmp d
        bne @no
        lda pe_hi,x
        cmp d+1
        bne @no
        inc pi
        sec
        rts
@no:    clc
        rts

; guard: "!A000=3F2C,E535=0E": a ROM's sum, or the bytes it has there
guard:  lda mode
        bne @ok
        arg_test 'F'
        bne @ok
@one:   iny
        jsr hex2
        bcs @bad
        sta d+1
        jsr hex2
        bcs @bad
        sta d
        lda (p),y
        cmp #'='
        bne @bad
        iny
        lda d
        bne @b
        lda d+1
        cmp #>BASROM
        beq @sum
        cmp #>KERROM
        bne @b
@sum:   jsr sum
        jsr hex2
        bcs @bad
        cmp sm+1
        bne @no
        jsr hex2
        bcs @bad
        cmp sm
        bne @no
        beq @n
@b:     jsr hex2
        bcs @n
        sta t
        jsr rom
        cmp t
        bne @no
        inc d
        bne @b
@n:     lda (p),y
        beq @ok
        cmp #','
        beq @one
@bad:   ldx #t_bad-t_msg
        jmp fail
@no:    ldx #t_rom-t_msg
        jmp fail
@ok:    clc
        rts

; sum: sm = the sum of the 8 KB of ROM at d+1's page; Y kept
sum:    sty sy
        lda #0
        sta sm
        sta sm+1
        ldx #32
@pg:    php
        sei
        lda R6510
        pha
        ora #ROMS_ON
        sta R6510
        ldy #0
:       lda (d),y
        clc
        adc sm
        sta sm
        bcc :+
        inc sm+1
:       iny
        bne :--
        pla
        sta R6510
        plp
        inc d+1
        dex
        bne @pg
        ldy sy
        rts

; hex2: two hex digits at (p),y: A the byte, Y past them; carry set, Y
; kept: none
hex2:   lda (p),y
        jsr @dg
        bcs @r
        asl a
        asl a
        asl a
        asl a
        sta hx
        iny
        lda (p),y
        jsr @dg
        bcs @b
        iny
        ora hx
        clc
@r:     rts
@b:     dey
        rts
@dg:    sec
        sbc #'0'
        cmp #10
        bcc @r
        sbc #'A'-'0'
        cmp #6
        bcs @r
        adc #10
        rts

; next: d = the next address at which the RAM differs from the ROM, from d
; on; carry set: none. What is always patched is passed over
next:   lda d+1
        cmp #>(BASROM+$2000)
        bne :+
        lda #>KERROM
        sta d+1
:       jsr differs
        bne @yes
        inc d
        bne next
        inc d+1
        bne next
        sec
        rts
@yes:   clc
        rts
; differs: Z clear when the RAM at d is not the ROM's; X, Y changed
differs:
        lda d+1
        cmp #>P_01
        bne @cmp
        lda d
        cmp #<P_01
        beq @r0
        cmp #<P_TOP
        bcc @cmp
        cmp #<P_TOP+TOP_N
        bcc @r0
@cmp:   jsr rom
        sta eb
        jsr ram
        cmp eb
        rts
@r0:    lda #0
        rts

; range: from d the next range that differs: r0 its start, r1 its end
; (+ 1), rn its bytes that differ, A = its length (LINE_N at most); d = r1;
; carry set: none
range:  jsr next
        bcs @r
        lda d
        sta r0
        lda d+1
        sta r0+1
        lda #0
        sta len
        sta rn
@d:     inc rn
        lda len                 ; one more byte that differs
        clc
        adc #1
        sta last
        ldx #GAP                ; and up to GAP that do not
        stx cnt
@g:     inc len
        inc d
        bne :+
        inc d+1
        beq @end
:       lda d+1
        cmp #>(BASROM+$2000)
        beq @end
        lda len
        cmp #LINE_N
        bcs @end
        jsr differs
        bne @d
        dec cnt
        bpl @g
@end:   lda r0
        clc
        adc last
        sta d
        sta r1
        lda r0+1
        adc #0
        sta d+1
        sta r1+1
        lda last
        clc
@r:     rts

; report: the ranges that differ
report: lda patched
        bne :+
        ldx #t_none-t_msg
        jmp msgr
:       lda #0
        sta d
        sta tot
        sta tot+1
        lda #>BASROM
        sta d+1
@l:     jsr range
        bcs @e
        sta len
        lda rn
        clc
        adc tot
        sta tot
        bcc :+
        inc tot+1
:       lda d
        pha
        lda d+1
        pha
        lda r0                  ; $A378-$A37D  6
        sta d
        lda r0+1
        sta d+1
        jsr paddr0
        lda #'-'
        jsr CHROUT
        lda r1
        sec
        sbc #1
        sta d
        lda r1+1
        sbc #0
        sta d+1
        jsr paddr0
        lda len
        ldx #0
        jsr pdec
        ldx #t_bytes-t_msg
        jsr msgr
        pla
        sta d+1
        pla
        sta d
        jsr STOP
        beq @r
        lda d
        ora d+1
        bne @l
@e:     lda tot
        ldx tot+1
        jsr pdec
        ldx #t_diff-t_msg
        jmp msgr
@r:     rts

; list: the .PATCH files of the drive's directory, then of home's LIBS
; (run64 in a folder), each with its first "?" line. The names are read
; first (to FILES, NAMEZ bytes each), then each file as far as that line
NAMEZ   = 16
NAMES_N = 64                    ; names at most
list:   lda drive
        sta dv
        lda #0
        sta tot                 ; (files shown)
        sta pre
        jsr l_dir
        bcs @r                  ; (told)
        lda HM_MARK
        cmp #HM_SET
        bne @e
        jsr hp_path             ; (X its length - 2)
        inx
        inx
        stx pre
        lda HM_DRV
        sta dv
        jsr l_dir               ; (not there: nothing said)
@e:     lda tot
        bne @r
        ldx #0
:       lda t_nofil,x
        beq @r
        jsr CHROUT
        inx
        bne :-
@r:     rts

; l_dir: those of dv, in hp_nm's folder (pre its length; 0: the current
; one); carry set: the drive did not answer, or an error
l_dir:  ldx #0                  ; "$", or "$" and the path
        lda #'$'
        sta lb
:       cpx pre
        bcs :+
        lda hp_nm,x
        sta lb+1,x
        inx
        bne :-
:       txa
        beq :+
        lda #'*'                ; (a path alone: an empty list on a CMD drive)
        sta lb+1,x
        inx
:       inx
        txa
        ldy #0                  ; (secondary address 0: the listing)
        jsr l_open
        bcc :+
        jmp @dv
:
        lda #<FILES
        sta p
        lda #>FILES
        sta p+1
        lda #0
        sta cnt                 ; the names kept
        jsr CHRIN               ; (the load address)
        jsr CHRIN
        lda STATUS              ; not a listing: the drive's words
        beq @ln
        jmp @bad
@ln:    jsr CHRIN               ; a line: its link (0: the end), blocks
        sta t
        jsr CHRIN
        ora t
        beq @end
        jsr CHRIN
        jsr CHRIN
        ldy #$FF                ; the name between its quotes
@q:     jsr CHRIN
        ldx STATUS
        bne @end
        cmp #0
        beq @ln
        cmp #'"'
        bne @q
        iny
@nm:    jsr CHRIN
        cmp #'"'
        beq @got
        cmp #0
        beq @ln
        cpy #NAMEZ
        bcs @nm
        sta (p),y
        iny
        bne @nm
@got:   cpy #7                  ; ends with .PATCH?
        bcc @tail
        sty t2
        ldx #5
:       dey
        lda (p),y
        cmp t_ext,x
        bne @tail
        dex
        bpl :-
        ldy t2
        cpy #NAMEZ
        bcs :+
        lda #0
        sta (p),y
:       lda p
        clc
        adc #NAMEZ
        sta p
        bcc :+
        inc p+1
:       inc cnt
@tail:  jsr CHRIN
        ldx STATUS
        bne @end
        cmp #0
        bne @tail
        lda cnt
        cmp #NAMES_N
        bcc @ln
@end:   jsr l_close
        lda cnt
        beq @ok
        lda #<FILES             ; each file
        sta p
        lda #>FILES
        sta p+1
@f:     jsr l_file
        jsr STOP
        beq @ok
        lda p
        clc
        adc #NAMEZ
        sta p
        bcc :+
        inc p+1
:       dec cnt
        bne @f
@ok:    clc
        rts
@bad:   jsr l_close
        lda pre                 ; (no LIB folder: all right)
        bne @ok
        lda #1
        sta nl
        lda #'$'
        sta nm
        jmp status1
@dv:    jsr l_close
        ldx #t_dev-t_msg
        jsr msgr
        sec
        rts

; l_file: the file named at p: "NAME       WHAT IT IS"
l_file: ldy #0
:       lda (p),y
        beq :+
        jsr CHROUT
        iny
        cpy #NAMEZ
        bcc :-
:       sty nl
        tya                     ; (without .PATCH: taken back)
        tax
        ldy #6
:       lda #$14                ; DEL
        jsr CHROUT
        dey
        bne :-
        txa
        sec
        sbc #6
        tax
:       lda #' '
        jsr CHROUT
        inx
        cpx #11
        bcc :-
        ldx #0                  ; its name, with the path
:       cpx pre
        bcs :+
        lda hp_nm,x
        sta lb,x
        inx
        bne :-
:       ldy #0
:       lda (p),y
        sta lb,x
        inx
        iny
        cpy nl
        bcc :-
        txa
        ldy #2
        jsr l_open
        bcs @x
        inc tot
        jsr CHRIN
        jsr CHRIN
        lda #3                  ; the first lines: 0, then the "?" one
        sta any
@l:     jsr CHRIN               ; the link, the number
        sta t
        jsr CHRIN
        ora t
        beq @x
        jsr CHRIN
        jsr CHRIN
        jsr CHRIN               ; REM, X, a space, "?"
        jsr CHRIN
        jsr CHRIN
        jsr CHRIN
        ldx STATUS
        bne @x
        cmp #'?'
        beq @t
:       jsr CHRIN               ; another line: past it
        ldx STATUS
        bne @x
        cmp #0
        bne :-
        dec any
        bne @l
        beq @x
@t:     ldy #28                 ; what it is, to the line's end
:       jsr CHRIN
        cmp #0
        beq @x
        jsr CHROUT
        ldx STATUS
        bne @x
        dey
        bne :-
@x:     jsr l_close
        lda PNTR                ; (a full line has gone on already)
        beq :+
        lda #KEY_RETURN
        jsr CHROUT
:       rts

; l_open: lb, A long, from dv, secondary address Y, and input from it
l_open: sty t
        ldx #<lb
        ldy #>lb
        jsr SETNAM
        lda #2
        ldx dv
        ldy t
        jsr SETLFS
        jsr OPEN
        bcs :+
        ldx #2
        jmp CHKIN
:       rts
l_close:
        jsr CLRCHN
        lda #2
        jmp CLOSE

; gen: /G NAME: the ranges that differ, a line each, as NAME.PATCH
gen:    lda patched
        bne :+
        ldx #t_not-t_msg
        jmp msgr
:       ldy COUNT
        jsr args_word
        bne :+
        ldx #t_name-t_msg
        jmp msgr
:       sty ay                  ; (what it is, after the name)
        jsr name
        bcc :+
        rts
:       lda #0                  ; none? (before a file is made)
        sta d
        lda #>BASROM
        sta d+1
        jsr next
        bcc :+
        ldx #t_same-t_msg
        jmp msgr
:       lda d+1                 ; which ROMs: their sums
        sta gfrom
        ldy nl
        ldx #0
:       lda t_pw,x
        sta nm,y
        iny
        inx
        cpx #4
        bcc :-
        tya
        pha
        jsr o15                 ; (the drive's channel stays open: its CLOSE
        pla                     ;  would close the file too)
        bcs @dv
        ldx #<nm
        ldy #>nm
        jsr SETNAM
        lda #2
        ldx dv
        tay
        jsr SETLFS
        jsr OPEN
        bcc :+
@dv:    jmp @dev
:       jsr words               ; (63, FILE EXISTS: told)
        bcc :+
        jmp @close
:
        lda #<$0801
        sta at
        lda #>$0801
        sta at+1
        ldx #2
        jsr CHKOUT
        lda #<$0801
        jsr CHROUT
        lda #>$0801
        jsr CHROUT
        ldx #0                  ; line 0
:       lda t_head,x
        sta lb,x
        inx
        cpx #HEAD_N
        bcc :-
        stx ll
        lda #0
        tax
        jsr put
        ldy ay                  ; line 1: what it is
        jsr args_word
        beq @nt
        jsr rem
        lda #'?'
        jsr add
:       lda BUF,x
        jsr add
        inx
        cpx ag_we
        bcc :-
        lda #0
        ldx #1
        jsr put
@nt:    jsr sums
        lda #0
        sta d
        lda #>BASROM
        sta d+1
@l:     jsr range
        bcs @e
        sta len
        jsr text
        lda r0+1                ; the line number (d is past the range)
        ldx r0
        cmp #$FA
        bcc :+
        and #$7F
:       jsr put
        lda d
        ora d+1
        bne @l
@e:     lda #0
        jsr CHROUT
        lda #0
        jsr CHROUT
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr words
        php
        jsr c15
        plp
        bcs @r
        lda nl
        jsr pname
        ldx #t_saved-t_msg
        jmp msgr
@close: jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr c15
@r:     rts
@dev:   jsr @close
        ldx #t_dev-t_msg
        jmp msgr

; sums: line 2, the sums of the ROMs that have differences
sums:   jsr rem
        lda #'!'
        jsr add
        lda gfrom               ; BASIC's?
        cmp #>KERROM
        bcs @k
        lda #>BASROM
        jsr @s
        lda #>KERROM            ; the KERNAL's too?
        sta d+1
        lda #0
        sta d
        jsr next
        bcs @out
        lda #','
        jsr add
@k:     lda #>KERROM
        jsr @s
@out:   lda #0
        ldx #2
        jmp put
@s:     sta d+1
        pha
        lda #0
        sta d
        jsr sum
        pla
        jsr addhex
        lda #0
        jsr addhex
        lda #'='
        jsr add
        lda sm+1
        jsr addhex
        lda sm
        jmp addhex

; text: lb = the REMX line of the len bytes of RAM at r0: runs of
; characters and hex, or packed
text:   jsr rem
        lda d
        pha
        lda d+1
        pha
        lda r0
        sta d
        lda r0+1
        sta d+1
        lda #0
        sta quo                 ; 0 nothing open, 1 a text, 2 hex
        lda len
        sta cnt
        cmp #PACKED+1
        bcc @t
        lda #'%'
        jsr add
@p:     jsr ram
        cmp #2
        bcs :+
        ora #$40
        pha
        lda #1
        jsr add
        pla
:       jsr add
        jsr @inc
        bne @p
        jmp @x
@t:     jsr ram
        sta eb
        cmp #' '
        bcc @h
        cmp #$60
        bcc @c
        cmp #'A'|$80            ; a letter with bit 7, after others
        bcc @h
        cmp #('Z'|$80)+1
        bcs @h
        lda quo
        cmp #1
        bne @h
        lda #$5C
        jsr add
        lda eb
        and #$7F
        jsr add
        jmp @n
@c:     lda quo
        cmp #1
        beq :+
        lda #'"'
        jsr add
        lda #1
        sta quo
:       lda eb
        cmp #'"'
        beq :+
        cmp #$5C
        bne :++
:       lda #$5C
        jsr add
:       lda eb
        jsr add
        jmp @n
@h:     lda quo
        cmp #2
        beq :++
        lsr a
        bcc :+
        lda #'"'
        jsr add
:       lda #'$'
        jsr add
        lda #2
        sta quo
:       lda eb
        jsr addhex
@n:     jsr @inc
        bne @t
        lda quo
        lsr a
        bcc @x
        lda #'"'
        jsr add
@x:     pla
        sta d+1
        pla
        sta d
        rts
@inc:   inc d
        bne :+
        inc d+1
:       dec cnt
        rts

; rem: lb started: REM, X, a space; add: A put on lb; addhex: as hex
rem:    lda #0
        sta ll
        lda #$8F
        jsr add
        lda #'X'
        jsr add
        lda #' '
add:    sty ry
        ldy ll
        sta lb,y
        inc ll
        ldy ry
        rts
addhex: pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       jsr digit
        jmp add
digit:  cmp #10
        bcc :+
        adc #6
:       adc #'0'
        rts

; put: the line lb, ll long, with the number A (high) and X, to the file
put:    sta t+1
        stx t
        lda at                  ; its link
        clc
        adc ll
        sta at
        bcc :+
        inc at+1
        clc
:       lda at
        adc #5
        sta at
        bcc :+
        inc at+1
:       jsr CHROUT
        lda at+1
        jsr CHROUT
        lda t
        jsr CHROUT
        lda t+1
        jsr CHROUT
        ldx #0
:       lda lb,x
        jsr CHROUT
        inx
        cpx ll
        bcc :-
        lda #0
        jmp CHROUT

; status: dv's error channel read; carry set: an error, told
status1:
        jsr status
        sec
        rts
status: jsr o15
        bcs c15
        jsr words
        php
        jsr c15
        plp
        rts
o15:    lda #0
        jsr SETNAM
        lda #15
        ldx dv
        tay
        jsr SETLFS
        jmp OPEN
c15:    jsr CLRCHN
        lda #15
        jsr CLOSE
        sec
        rts
; words: the channel's line, 15 open
words:  ldx #15
        jsr CHKIN
        bcs @r
        ldy #0
:       jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        sta lb,y
        iny
        cpy #60
        bcs :+
        lda STATUS
        beq :-
:       lda #0
        sta lb,y
        jsr CLRCHN
        lda lb
        cmp #'2'
        bcc @r
        ldy #0
:       lda lb,y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       jmp in_file
@r:     rts

; fail: the text X, the file's name; carry set
fail:   jsr msg
in_file:
        lda #':'
        jsr CHROUT
        lda #' '
        jsr CHROUT
        jsr pname
        lda #KEY_RETURN
        jsr CHROUT
        sec
        rts
pname:  ldy #0
:       lda nm,y
        jsr CHROUT
        iny
        cpy nl
        bcc :-
        rts
; ptext: the line's text from (p),y, and a RETURN
ptext:  lda (p),y
        beq :+
        jsr CHROUT
        iny
        bne ptext
:       lda #KEY_RETURN
        jmp CHROUT
; paddr: "$A378 ", from the line's start; paddr0: without the space
paddr:  jsr paddr0
        lda #' '
        jmp CHROUT
paddr0: lda #'$'
        jsr CHROUT
        lda d+1
        jsr phex
        lda d
phex:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       jsr digit
        jmp CHROUT
; pdec: X (high), A in decimal, right-aligned to 7
pdec:   sta t
        stx t+1
        lda #' '
        jsr CHROUT
        jsr CHROUT
        ldx #4
        lda #0
        sta t2                  ; (a digit printed yet?)
@d:     ldy #'0'
:       lda t
        sec
        sbc ten_lo,x
        pha
        lda t+1
        sbc ten_hi,x
        bcc :+
        sta t+1
        pla
        sta t
        iny
        bne :-
:       pla
        cpx #0
        beq @p
        cpy #'0'
        bne @p
        lda t2
        bne @p
        lda #' '
        bne @o
@p:     inc t2
        tya
@o:     jsr CHROUT
        dex
        bpl @d
        rts
ten_lo: .byte <1, <10, <100, <1000, <10000
ten_hi: .byte >1, >10, >100, >1000, >10000

msgr:   jsr msg
        lda #KEY_RETURN
        jmp CHROUT
msg:    lda t_msg,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       rts

        .include "sidoff.inc"
        .include "patentry.inc" ; (made: tools/patfile.py --entries)

        .segment "RODATA"
t_msg:
t_ask:  .byte "PATCHES? ", 0
t_none: .byte "THE ROMS, NOT PATCHED", 0
t_not:  .byte "?NOT PATCHED", 0
t_unk:  .byte "?KERNAL'S RESET NOT KNOWN", 0
t_many: .byte "?TOO MANY PATCHES", 0
t_dev:  .byte "?DEVICE NOT PRESENT", 0
t_drv:  .byte "?BAD DRIVE", 0
t_nopat: .byte "?NOT A PATCH", 0
t_bad:  .byte "?BAD LINE", 0
t_addr: .byte "?NOT IN A ROM", 0
t_rom:  .byte "?FOR ANOTHER ROM (/F)", 0
t_entry: .byte "?ENTRY POINT (/F) ", 0
t_bytes: .byte " BYTES", 0
t_diff: .byte " BYTES DIFFER", 0
t_name: .byte "?WHAT NAME", 0
t_same: .byte "?NOTHING DIFFERS", 0
t_saved: .byte " SAVED", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"
t_nofil: .byte "?NO PATCHES", $0D, 0
t_ext:  .byte ".PATCH"
t_pw:   .byte ",P,W"
t_head: .byte $99, '"'
t_res:  .byte "RUN64 RESOURCE", '"', ":", $80
HEAD_N = * - t_head

        .segment "BSS"
NAMEW   = 48
drive:  .res 1                  ; the current drive; dv the name's
dv:     .res 1
patched: .res 1                 ; 1: we run on the RAM's ROMs
nm:     .res NAMEW
nl:     .res 1
hp_try: .res 1                  ; 1: home's LIBS looked at
pre:    .res 1                  ; list: hp_nm's length (0: no folder)
hp_nm:  .res 2+HM_MAX+hp_n+16
ay:     .res 1                  ; where in the command line
fend:   .res 2                  ; past the last file
nf:     .res 1                  ; the files
fi:     .res 1
f_lo:   .res NF_MAX
f_hi:   .res NF_MAX
mode:   .res 1
any:    .res 1                  ; a line that patches
pi:     .res 1
eb:     .res 1
cnt:    .res 1
t:      .res 2
t2:     .res 1
hx:     .res 1
ry:     .res 1
sy:     .res 1
sm:     .res 2
r0:     .res 2                  ; range
r1:     .res 2
rn:     .res 1
len:    .res 1
last:   .res 1
tot:    .res 2
gfrom:  .res 1
at:     .res 2                  ; /G: the next line's address in BASIC
quo:    .res 1
ll:     .res 1
lb:     .res 256
        .assert * <= FILES, lderror, "patch64: the files start in its memory"
