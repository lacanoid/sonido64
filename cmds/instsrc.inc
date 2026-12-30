; ===========================================================================
; instsrc.inc - INSTALLER's fast reading on an Ultimate (docs/INSTALL.md,
; Fast reading): the disk it is on is a .d81 in the Ultimate's storage, so
; its files are read from there by the command interface's DOS target, not
; over the serial bus. Nothing says which file is mounted: the .d81 files
; there are looked at, all folders, the top's first, for half a minute at
; most, and it is the one when its
; INSTALL.INF is, byte for byte, the one read from the disk. Each file's sum
; is checked as before. Target 1 (instult.inc writes with 2: both open at
; once); the image stays open; at 1 MHz (u_slow). Anything wrong: s_on 0,
; that file and the rest over the bus.
;
;   s_hunt   the page for where from: the image of the disk in drive src
;            looked for, once: f_path, f_len (0: none; s_why says why)
;   s_find   the copying's start: s_on 1 when it (or the chosen one) is open
;   s_part   the file l_name to FBUF, as f_part (more: s_next goes on).
;            Carry set: A = 1 not read, 2 stopped
;   s_bad    no more of it (X = why)
;   s_end    the image closed
;   s_row    under the time: direct, or over the bus and why
; s_why: 1 no .d81 there, 2 none is this disk's, 3 not read, 4 a sum wrong,
; 5 not found in the half minute
; An image chosen (s_sel, instpick.inc): that one, and no bus to go back to
; ===========================================================================

S_DOS  = 1                      ; the DOS target
S_TRKS = 80                     ; a 1581's tracks, 40 blocks each
S_DIRT = 40                     ; its directory: 40/3 on
S_DIRS = 3
S_SECS = $30                    ; seconds, BCD
Q_AT   = INF_END+$1200          ; (past an INSTALL.INF read to FBUF)
Q_END  = $8000                  ; (PK_AT)

        .pushseg
        .segment "HICODE"
s_find: lda #0
        sta s_on
        sta s_act
        sta s_open
        lda uci_kind
        beq @r
        lda s_sel               ; chosen: that one
        beq :+
        lda #1
        sta s_why
        jsr s_try
        jmp @on
:       lda f_len               ; found: looked at again (another disk in
        beq @r                  ;  the drive since?)
        jsr f_take
        jsr s_isit
@on:    bcs @r
        inc s_on
@r:     rts

; f_take: s_path = f_path
f_take: ldx f_len
        stx s_plen
:       lda f_path-1,x
        sta s_path-1,x
        dex
        bne :-
        rts

s_hunt: lda uci_kind
        beq @r
        lda s_sel
        bne @r
        lda inf_ok
        beq @r
        lda src
        cmp f_src               ; (known)
        bne @look
@r:     rts
@look:  sta f_src
        lda #<t_sfind
        ldx #>t_sfind
        jsr status
        jsr tm_start
        lda #0
        sta f_len
        sta s_act
        sta s_open
        lda #1
        sta s_why
        lda #<Q_AT              ; the folders still to look in: none
        sta qh
        sta qt
        lda #>Q_AT
        sta qh+1
        sta qt+1
        lda #0                  ; the top
        sta p_len
@f:     jsr pk_list
        bcs @nf
        lda #0
        sta s_i
@e:     lda s_i                 ; its .d81 files, its folders for later
        cmp pk_n
        bcs @nf
        lda CIA2_TODM           ; (tm_start: from 0)
        bne @late
        lda CIA2_TODS
        cmp #S_SECS
        bcs @late
        lda STKEY
        cmp #$7F
        beq @end
        lda s_i
        jsr pk_ent
        inc s_i
        jsr pk_file
        bcs @e
        ldy #0
        lda (cp),y
        beq :+
        jsr q_add
        jmp @e
:       jsr s_isit
        bcs @e
        ldx s_plen
        stx f_len
:       lda s_path-1,x
        sta f_path-1,x
        dex
        bne :-
        jsr s_end
        jmp @end
@late:  lda #5
        sta s_why
@end:   lda #0                  ; (the page for where from: at the top)
        sta p_len
        rts
@nf:    jsr q_get
        bcc @f
        bcs @end

; q_add: s_path one of the folders to look in later (no room: not); q_get:
; p_path = the next one. Carry set: none
q_add:  lda qt
        sta bp
        lda qt+1
        sta bp+1
        cmp #>(Q_END-$100)
        bcs @r
        ldy #0
        lda s_plen
        sta (bp),y
:       lda s_path,y
        iny
        sta (bp),y
        cpy s_plen
        bne :-
        tya
        sec
        adc qt
        sta qt
        bcc @r
        inc qt+1
@r:     rts
q_get:  lda qh
        sta bp
        cmp qt
        bne :+
        lda qh+1
        cmp qt+1
        beq @no
:       lda qh+1
        sta bp+1
        ldy #0
        lda (bp),y
        beq @no
        cmp #U_PMAX+1
        bcs @no
        sta p_len
:       iny
        lda (bp),y
        sta p_path-1,y
        cpy p_len
        bne :-
        tya
        sec
        adc qh
        sta qh
        bcc :+
        inc qh+1
:       clc
        rts
@no:    sec
        rts

; s_isit: s_path the mounted disk's file (its list the disk's)? Carry
; clear: yes, open
s_isit: jsr s_try
        bcs @r
        ldx #t_inf_n-1
:       lda t_inf,x
        sta l_name,x
        dex
        bpl :-
        lda #t_inf_n
        sta l_nlen
        jsr s_part
        bcs @no
        lda more
        bne @no
        jsr s_same
        clc
        beq @r
@no:    lda #2                  ; (another release's, another disk's)
        sta s_why
        lda #0
        sta more
        sta s_act
        jsr s_end
        sec
@r:     rts

; s_same: FBUF to fend the list at INF? Z set: yes
s_same: lda fend
        cmp iend
        bne @r
        lda fend+1
        sec
        sbc #>(FBUF-INF)
        cmp iend+1
        bne @r
        lda #<INF
        sta cp
        sta bp
        lda #>INF
        sta cp+1
        lda #>FBUF
        sta bp+1
        ldy #0
@l:     lda cp+1
        cmp iend+1
        bne :+
        cpy iend
        beq @r
:       lda (cp),y
        cmp (bp),y
        bne @r
        iny
        bne @l
        inc cp+1
        inc bp+1
        bne @l
@r:     rts

; s_try: the image s_path opened, to read
s_try:  jsr u_slow
        jsr @go
        jmp u_fast
@go:    jsr uci_wait_idle
        bcs @r
        lda #S_DOS
        sta UCI_CMD
        lda #$02                ; OPEN_FILE, read, the path, $00
        sta UCI_CMD
        lda #$01
        sta UCI_CMD
        ldx #0
:       lda s_path,x
        sta UCI_CMD
        inx
        cpx s_plen
        bcc :-
        lda #0
        sta UCI_CMD
        jsr s_go
        bcs @r
        inc s_open
        lda #S_DIRT             ; the directory from its start
        sta s_dt
        lda #S_DIRS
        sta s_ds
        lda #$FF
        sta s_pos
        sta s_pos+1
        clc
@r:     rts

; s_go: the command sent, its answer: carry clear "00", or none
s_go:   lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_answer
        bcs :+
        jmp u_00
:       rts

s_end:  lda s_open
        beq @r
        lda #0
        sta s_open
        jsr u_slow
        jsr uci_wait_idle
        bcs :+
        lda #S_DOS
        sta UCI_CMD
        lda #$03                ; CLOSE_FILE
        sta UCI_CMD
        jsr s_go
:       jmp u_fast
@r:     rts

s_bad:  stx s_why
        lda #0
        sta s_on
        sta s_act
        rts

s_part: jsr u_slow
        jsr s_look
        lda #1
        bcs s_x
        sta s_act
        jsr s_file
s_x:    jmp u_fast
s_next: jsr u_slow
        jsr s_file
        jmp u_fast

; s_file: from the block s_t, s_s on, to FBUF, as much as fits
s_file: lda #0
        sta more
        lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
@l:     jsr stopped
        bcs @stop
        lda bp                  ; its 256 bytes from 2 before: the link,
        sec                     ;  then the file's; those 2 put back
        sbc #2
        sta bp
        bcs :+
        dec bp+1
:       ldy #0
        lda (bp),y
        sta s_k
        iny
        lda (bp),y
        sta s_k+1
        jsr s_block
        ldy #0
        lda (bp),y
        tax
        lda s_k
        sta (bp),y
        iny
        lda (bp),y
        sta s_s
        lda s_k+1
        sta (bp),y
        bcs @err
        stx s_t
        inc bp+1                ; (2 back, 254 on: a page)
        cpx #0
        bne @fw
        ldx s_s                 ; the last: s_s its last byte's place
        dec bp+1
        txa
        sec
        adc bp
        sta bp
        bcc :+
        inc bp+1
:       lda #0
        sta s_act
        beq @to
@fw:    lda bp+1
        cmp #>FBUF_END-1        ; (room for one more)
        bcc @l
        inc more
@to:    lda bp
        sta fend
        lda bp+1
        sta fend+1
        clc
        rts
@stop:  lda #2
        .byte $2C
@err:   lda #1
        ldx #0
        stx s_act
        stx more
        sec
        rts

; s_look: l_name in the directory, from where the last one was: s_t, s_s
; its first block. Carry set: not there
s_look: lda s_dt                ; (round to there: not in it)
        sta s_d0
        lda s_ds
        sta s_d0+1
@blk:   lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
        lda s_dt
        sta s_t
        lda s_ds
        sta s_s
        jsr s_block
        bcs @r
        lda #0                  ; its 8 entries, 32 bytes each
@ent:   sta s_e
        tax
        lda FBUF+2,x
        beq @nx
        ldy #0
@ch:    lda FBUF+5,x            ; the name, padded with $A0
        cpy l_nlen
        beq @end
        cmp l_name,y
        bne @nx
        inx
        iny
        cpy #16
        bcc @ch
        bcs @hit
@end:   cmp #$A0
        bne @nx
@hit:   ldx s_e
        lda FBUF+3,x
        sta s_t
        lda FBUF+4,x
        sta s_s
        clc
@r:     rts
@nx:    lda s_e
        clc
        adc #32
        bne @ent
        ldx FBUF                ; the next block, or the first again
        ldy FBUF+1
        txa
        bne :+
        ldx #S_DIRT
        ldy #S_DIRS
:       stx s_dt
        sty s_ds
        cpx s_d0
        bne @blk
        cpy s_d0+1
        bne @blk
        sec
        rts

; s_block: the block s_t, s_s (256 bytes) to bp. Carry set: not read
s_block:
        lda s_t
        beq @bad
        cmp #S_TRKS+1
        bcs @bad
        lda #0                  ; its place in the file, in pages
        sta s_l+1
        lda s_s
        ldx s_t
        clc
:       dex
        beq :+
        adc #40
        bcc :-
        inc s_l+1
        clc
        bcc :-
:       sta s_l
        cmp s_pos
        bne @seek
        lda s_l+1
        cmp s_pos+1
        beq @rd
        bne @seek
@bad:   jmp @no
@seek:  jsr uci_wait_idle
        bcs @bad
        lda #S_DOS
        sta UCI_CMD
        lda #$06                ; FILE_SEEK, 4 bytes, the low first
        sta UCI_CMD
        ldx #0
        stx UCI_CMD
        lda s_l
        sta UCI_CMD
        lda s_l+1
        sta UCI_CMD
        stx UCI_CMD
        jsr s_go
        bcs @bad
@rd:    jsr uci_wait_idle
        bcs @bad
        lda #S_DOS
        sta UCI_CMD
        lda #$04                ; READ_DATA, 256
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        sta s_y
        sta s_full
        lda #1
        sta UCI_CMD
        lda #UCI_PUSH
        sta UCI_CTRL
@p:     jsr uci_wait
        bcs @no
        ldy s_y
@b:     lda UCI_STATUS
        bpl @e
        lda UCI_DATA
        ldx s_full              ; (more than asked: not kept)
        bne @b
        sta (bp),y
        iny
        bne @b
        inc s_full
        bne @b
@e:     sty s_y
:       bit UCI_STATUS          ; (a text)
        bvc :+
        lda UCI_STAT
        jmp :-
:       lda UCI_STATUS
        and #UCI_STATE
        tax
        lda #UCI_ACCEPT
        sta UCI_CTRL
        cpx #UCI_STATE          ; more parts
        beq @p
        lda s_full
        beq @no
        lda s_l                 ; the next one follows
        clc
        adc #1
        sta s_pos
        lda s_l+1
        adc #0
        sta s_pos+1
        clc
        rts
@no:    lda #$FF
        sta s_pos
        sta s_pos+1
        sec
        rts

; one: one0; a sum wrong from the Ultimate's file: A = 3, by the bus again
one:    jsr one0
        bcc :+
        cmp #1                  ; (read by the Ultimate: again, by the bus)
        sec
        bne :+
        ldx s_sel               ; (chosen: no bus)
        bne :+
        ldx s_on
        beq :+
        ldx #4
        jsr s_bad
        lda #3
        sec
:       rts

; s_first: f_part's start: the disk's by the Ultimate, else the bus
s_first:
        cmp src
        bne @bus
        ldx s_on                ; the disk's, by the Ultimate
        beq @no
        jsr s_part
        bcc :+
        cmp #2                  ; (stopped)
        sec
        beq :+
        ldx s_sel
        bne :+
        ldx #3
        jsr s_bad
        lda src
@bus:   jmp f_bus
:       rts
@no:    ldx s_sel
        beq @bus
        lda #1
        sec
        rts

; s_done: on the last page
s_done: lda #13
        ldx #5
        jsr at
        jmp s_tell

s_row:  lda uci_kind
        beq s_r
        lda #TM_ROW+3
        ldx #10
        jsr at
; s_tell: "READING: DIRECT", or "READING: BUS 1"
s_tell: lda uci_kind
        beq s_r
        lda #<t_sdir
        ldx #>t_sdir
        ldy s_on
        bne :+
        lda #<t_sbus
        ldx #>t_sbus
:       jsr puts
        lda s_on
        bne s_r
        lda s_why
        ora #'0'
        jmp putc
s_r:    rts

t_sdir: .byte "READING: DIRECT", 0
t_sbus: .byte "READING: BUS ", 0
        .pushseg
        .segment "RODATA"
t_sfind: .byte "LOOKING FOR THIS DISK'S .D81", 0
        .popseg

        .segment "HIBSS"
s_on:   .res 1                  ; 1: files are read there
s_act:  .res 1                  ; 1: a file goes on there (more)
s_open: .res 1                  ; 1: the image is open
s_why:  .res 1
f_path: .res U_PMAX+1           ; the mounted disk's image
f_len:  .res 1                  ; 0: not found
f_src:  .res 1                  ; the drive it was looked for
        .pushseg
        .segment "BSS"          ; (the room is there)
qh:     .res 2                  ; the folders to look in: the next, the end
qt:     .res 2
s_i:    .res 1
s_d0:   .res 2
s_e:    .res 1
s_dt:   .res 1                  ; the directory's block looked at last
s_ds:   .res 1
s_t:    .res 1
s_s:    .res 1
s_l:    .res 2                  ; the block's place
s_pos:  .res 2                  ; the place the file is at ($FFFF: not known)
s_k:    .res 2
s_y:    .res 1
s_full: .res 1
        .popseg
        .popseg
