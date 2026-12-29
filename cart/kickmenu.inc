; ===========================================================================
; kickmenu.inc - KICK64's second bank: the boot menu (docs/CARTRIDGE.md, The
; menu), C64 mode only. In the ROM bank 1; cold copies it to $6000 (KICK128's
; go64 does the same), so it calls the rest and is called as one program.
;
; scan    looks at drive X once: what can be booted there becomes menu
;         entries (addent), numbered as they are found: a number never changes
;         while the menu stands, so a key pressed early means what is shown.
;         1. a drive with folders (look): KICK.MNU at its root (mfile), then
;            BOOT64 and C64OS there
;         2. track 1 sector 0 (qread): run64's disk (nothing else is looked
;            for then), or a C128 boot block's program
;         3. RUN64, GEOS, or with nothing else the first program
; qread   a 1541 or 1571 is first initialized (I0) with its retries at one and the head's bump
;         off (REVCNT, its $6A), so an empty drive only turns its motor for a
;         moment: "21" (no sync) is no disk. Then, or after any other error, the
;         block is read the usual way (after a reset the head may be in another speed zone)
; ===========================================================================

ME_MAX   = 7                    ; the menu's lines (keys 1-7)
R_MENU   = 14
MF       = $5400                ; KICK.MNU's text (1 KB at most)
MF_N     = 4                    ;  its pages
PNAMES   = $5C00                ; a boot block's program, 32 bytes a drive
DLABEL   = $5C80                ; its disk's label, the same (to a 0)
REVCNT   = $6A                  ; (1541, 1571) tries; bit 7 no bump, bit 6
                                ;  no half-track steps
P_DISK   = 1                    ; an entry's kind: run64's disk
P_BLOCK  = 2                    ;  a boot block's program
P_RUN64  = 3                    ;  the file RUN64
P_FIRST  = 4                    ;  the first file
P_INST   = 5                    ;  run64 installed (BOOT64)
P_C64OS  = 6
P_GEOS   = 7
P_FILE   = 8                    ;  a line of KICK.MNU

        .segment "CODE2"

; menu_ini: no entries yet
menu_ini:
        ldx #dnod-men+3
        lda #0
:       sta men,x
        dex
        bpl :-
        sta loud
        sta mf_on
        sta cd_ph
        ldx #3
:       sta dkind,x
        dex
        bpl :-
        sta DLABEL
        sta DLABEL+32
        sta DLABEL+64
        sta DLABEL+96
        rts
        .assert dnod > men && dnod-men < 60, error, "kickmenu: menu_ini"

; scan_n: a drive there and not looked at yet: the chosen one first
scan_n: ldx sel
        jsr unseen
        bcs scan
        ldx #0
:       jsr unseen
        bcs scan
        inx
        cpx #4
        bne :-
        rts

; unseen: carry set: drive X is there, not looked at
unseen: clc
        lda dpres,x
        beq :+
        lda dhas,x
        bne :+
        sec
:       rts

; pending: carry set: a drive is still to be looked at
pending:
        ldx #3
:       jsr unseen
        bcs :+
        dex
        bpl :-
        clc
:       rts

scan:   stx sx
        jsr bus_busy            ; (busy: the next time)
        bcc :+
        rts
:       txa
        jsr numdrv
        jsr mrow
        lda #<t_look
        ldy #>t_look
        jsr pstr
        lda drive
        jsr pdec
        ldx sx
        lda #0
        sta dnod,x
        lda men
        sta men0
        lda drive               ; its kind
        jsr di_id
        ldx sx
        lda di_kind
        sta dkind,x
        bne :+
        sta dpres,x             ; (gone again)
        rts
:       jsr draw_drive
        ldx sx
        lda dkind,x             ; a 1541, 1571 or 1581: no folders
        cmp #DK_1541
        bcc :+
        cmp #DK_1581+1
        bcs :+
        lda #DH_SEEN
        sta dhas,x
        bne @flop
:       jsr look
@flop:  ldx sx
        lda dhas,x
        and #DH_BIG
        beq :+
        jsr mfile
:       lda men                 ; (entries of its own from here)
        sta men1
        jsr qread
        php
        bcc @lab
        ldx sx
        lda dhas,x
        and #DH_BIG
        bne @lab
        lda bb_st+1             ; 21, 74: no disk
        ldx bb_st
        cpx #'2'
        bne :+
        cmp #'1'
        beq @none
:       cpx #'7'
        bne @lab
        cmp #'4'
        beq @none
@lab:   jsr dlab                ; its label (74: a card reader without one)
        bcc :+
@none:  plp
        ldx sx
        inc dnod,x
        jmp @done
:       ldx sx
        jsr draw_drive
        plp
        bcs @disk
        lda k_kv                ; run64's disk. STAY: the sector's, when
        ora k_tog               ;  KEEP had none and it was not changed
        bne :+                  ;  here
        lda sx
        cmp sel
        bne :+
        lda a:sector+BB_MARK
        cmp #BB_P
        bne :+
        lda a:sector+BB_MARK+KEEP_DRIVE-KEEP_MARK
        and #KD_NOSTAY
        eor #KD_NOSTAY
        sta k_stay
        jsr draw_keys
:       lda #P_DISK
        jsr addent
        jmp @done
@disk:  ldx sx
        lda dhas,x
        lsr a
        bcc :+
        lda #P_INST
        jsr addent
:       jsr blockn
        bcs :+
        lda #P_BLOCK
        jsr addent
:       ldx sx
        lda dhas,x
        lsr a
        bcs :+
        ldx #n_run64-names
        jsr @is
        bcs :+
        lda #P_RUN64
        jsr addent
:       ldx sx
        lda dhas,x
        and #DH_C64OS
        beq :+
        lda #P_C64OS
        jsr addent
:       ldx #n_geos-names
        jsr @is
        bcs :+
        lda #P_GEOS
        jsr addent
:       lda men                 ; nothing: the first file
        cmp men1
        bne @done
        ldx #n_first-names
        jsr @is
        bcs @done
        lda #P_FIRST
        jsr addent
@done:  ldx sx
        jsr draw_drive
        lda umov                ; the one lit: run64 when it was found,
        bne @end                ;  installed first, on any drive
        tay
@rk:    ldx #0
@re:    cpx men
        bcs @rn
        lda me_kind,x
        cmp run_k,y
        beq @hit
        inx
        bne @re
@rn:    iny
        cpy #RUN_KN
        bcc @rk
        lda sx                  ; else the chosen drive's first
        cmp sel
        bne @end
        lda men1
        cmp men
        bcc :+
        lda men0                ; (only KICK.MNU's lines there)
        cmp men
        bcs @end
        bcc :+
@hit:   txa
        cmp mecur               ; (another line: the countdown anew)
        beq :+
        ldy #0
        sty cd_ph
:       sta mecur
        lda #1
        sta mown
        jsr draw_menu
@end:   lda cd_on
        bne :+
        jmp cd_stop             ; (the prompt again)
:       rts
@is:    jsr bname
        jmp exists
run_k:  .byte P_INST, P_DISK, P_RUN64   ; run64, the best first
RUN_KN = * - run_k

; addent: an entry of kind A on drive sx, drawn
addent: ldy men
        cpy #ME_MAX
        bcs :+
        sta me_kind,y
        lda sx
        sta me_drv,y
        inc men
        tya
        tax
        jmp draw_ent
:       rts

; forget: drive X's entries out, the drive to be looked at again
forget: stx sx
        lda #0
        sta dhas,x
        sta dnod,x
        sta dkind,x
        sta mown
        sta mecur
        cpx mf_drv              ; (KICK.MNU read again too)
        bne :+
        sta mf_on
:       tay                     ; Y to, X from
        tax
@l:     cpx men
        bcs @e
        lda me_drv,x
        cmp sx
        beq @n
        sta me_drv,y
        lda me_kind,x
        sta me_kind,y
        lda me_lo,x
        sta me_lo,y
        lda me_hi,x
        sta me_hi,y
        iny
@n:     inx
        bne @l
@e:     sty men
        ; (falls into draw_menu)

; draw_menu: every line of it, the free ones empty
draw_menu:
        ldx #ME_MAX-1
:       txa
        pha
        jsr draw_ent
        pla
        tax
        dex
        bpl :-
        rts

; draw_ent: line X: its key, what it starts, the drive; lit: the one
; RETURN and the countdown boot
draw_ent:
        stx ei
        txa
        clc
        adc #R_MENU
        tax
        ldy ei
        cpy men
        bcc :+
        jmp prow
:       lda #COL_PAPER
        cpy mecur
        bne :+
        lda #COL_SEL
:       jsr row
        lda #COL_BTN
        sta colr
        lda #' '
        jsr pchr
        lda #COL_KEY
        sta colr
        ldx ei
        jsr ekey
        jsr pchr
        lda #COL_BTN
        sta colr
        lda #' '
        jsr pchr
        lda colb
        sta colr
        lda #5
        sta col
        ldx ei
        ldy me_kind,x
        cpy #P_FILE
        bne :+
        lda me_lo,x
        ldy me_hi,x
        bne @p                  ; (always)
:       cpy #P_BLOCK
        bne :+
        lda me_drv,x
        jsr pn_at
        ldy #>PNAMES
        bne @p                  ; (always)
:       lda me_tl-1,y
        ldx me_th-1,y
        pha
        txa
        tay
        pla
@p:     jsr pstr
        lda #30
        sta col
        lda #<t_drv
        ldy #>t_drv
        jsr pstr
        ldx ei
        lda me_drv,x
        cmp #2
        bcs :+
        pha
        lda #' '
        jsr pchr
        pla
:       clc
        adc #8
        jmp pdec

; ekey: A = line X's key (X kept): the first line of a floppy in drive 8,
; 9 or 10 has its drive's, 8 9 0 (its number starts it too); else its number
ekey:   ldy me_drv,x
        cpy #3                  ; (drive 11's would be 1, the first line's)
        bcs @n
        lda dhas,y
        and #DH_BIG
        bne @n
        stx ek
:       dex
        bmi @f
        tya
        cmp me_drv,x
        bne :-
        ldx ek
@n:     txa
        clc
        adc #'1'
        rts
@f:     ldx ek
        lda @k,y
        rts
@k:     .byte "890"

; pn_at: A = drive A's place in PNAMES
pn_at:  asl a
        asl a
        asl a
        asl a
        asl a
        rts
        .assert <PNAMES = 0, error, "kickmenu: PNAMES"

; blockn: a C128 boot block's program into PNAMES; carry set: none for C64
; mode. The block names one after its message, or it is run64's loader (JMP
; $0B22 at 14, DISKUTIL's BOOTBLOCK) with a name of its own at BB_NAME
blockn: ldx #2
:       lda sector,x
        cmp bb_cbm,x
        bne @no
        dex
        bpl :-
        lda sx
        jsr pn_at
        tax
        ldy #7                  ; the message, to a 0
:       lda sector,y
        beq @nm
        iny
        cpy #BB_N
        bcc :-
@no:    sec
        rts
@nm:    lda #0
        sta ex_n
@c:     iny
        cpy #BB_N
        bcs @no
        lda sector,y
        beq @e
        sta PNAMES,x
        inx
        inc ex_n
        lda ex_n
        cmp #16
        bcc @c
@e:     lda #0
        sta PNAMES,x
        lda ex_n
        bne @ok
        cpy #BB_NAME            ; (its own was empty too)
        bcs @no
        lda sector+15
        cmp #$22
        bne @no
        bit sector+17           ; (a program for C128 mode: not here)
        bvc @no
        ldy #BB_NAME-1
        lda sector+BB_NAME      ; (":*": the first file, below)
        cmp #':'
        bne @nm
        beq @no
@ok:    clc
        rts

; qread: bb_read, quietly on a 1541 or 1571 (above): its carry, bb_st
qread:  lda #0
        sta bb_st
        lda loud                ; (its key pressed: the usual way)
        bne @loud
        ldx sx
        lda dkind,x
        cmp #DK_1541
        beq :+
        cmp #DK_1571
        bne @loud
:       ldx #mr_rev-mr_t
        ldy #6
        jsr mcmd
        lda stbuf
        ldx stn
        bne :+
        lda #5
:       sta qv
        lda #$C1                ; one try, no bump
        jsr setrev
        ldx #mr_i-mr_t          ; initialize: 21, 74 without a disk (opening
        ldy #2                  ;  "#" would do it too, and say 70)
        jsr mput
        lda #2
        jsr msend
        lda st_d
        sta bb_st
        lda st_d+1
        sta bb_st+1
        lda qv
        jsr setrev
        lda bb_st+1
        ldx bb_st
        cpx #'2'
        bne :+
        cmp #'1'
        beq @r                  ; (carry set)
:       cpx #'7'
        bne @loud
        cmp #'4'
        beq @r
@loud:  lda drive
        jmp bb_read
@r:     rts

; setrev: the drive's REVCNT = A
setrev: sta BUF+6
        ldx #mw_rev-mr_t
        ldy #6
        jsr mput
        lda #7
        bne msend

; mcmd: the Y bytes at mr_t+X to the command channel, the answer (stbuf)
mcmd:   jsr mput
        lda #6
msend:  jsr st_opn
        bcs :+
        jsr st_read
        jsr st_close
        clc
:       rts
mput:   sty ex_n
        ldy #0
:       lda mr_t,x
        sta BUF,y
        inx
        iny
        cpy ex_n
        bne :-
        rts

; mfile: KICK.MNU at the root of drive sx, its lines to the menu. A line is
; TEXT=FILE, TEXT=FILE,DRIVE or TEXT=FILE,DRIVE,1 as after LOAD; ; a
; comment. One file only, the first found. Lower case and a Mac's or PC's
; line ends are taken too
mfile:  lda mf_on
        beq :+
        rts
:
        ldx #n_mnu-names
        ldy sx
        jsr rname
        stx ex_n
        jsr st_open
        bcc :+
        rts
:       lda ex_n
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #2
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        jsr st_read
        bcc :+
        jmp @cl
:       ldx #2
        jsr CHKIN
        lda #<MF
        sta zp_s
        lda #>MF
        sta zp_s+1
        ldx #MF_N
        ldy #0
@c:     stx ex_n
        jsr CHRIN
        ldx ex_n
        cmp #10
        bne :+
        lda #13
:       cmp #$61                ; ASCII's lower case
        bcc @p
        cmp #$7B
        bcs :+
        sbc #$1F                ; (carry clear: $20)
        bne @p
:       cmp #$C1                ; PETSCII's capitals
        bcc @p
        cmp #$DB
        bcs @p
        and #$7F
@p:     sta (zp_s),y
        iny
        bne :+
        inc zp_s+1
        dex
        beq @full
:       lda STATUS
        beq @c
        bne @end
@full:  dec zp_s+1
        dey
@end:   lda #0
        sta (zp_s),y
        jsr CLRCHN
        lda #1
        sta mf_on
        lda sx
        sta mf_drv
@cl:    lda #2
        jsr CLOSE
        jsr st_close
        lda mf_on
        beq @r
        jmp mparse
@r:     rts

; mparse: MF's lines: the = and the line's end become 0, the line's start
; the entry's text
mparse: lda #<MF
        sta det_p
        lda #>MF
        sta det_p+1
@line:  lda det_p
        sta mls
        lda det_p+1
        sta mls+1
        lda #0
        sta meq
        tay
        lda (det_p),y
        cmp #';'
        bne @c
        dec meq                 ; (a comment: no = is looked for)
@c:     lda (det_p),y           ; (Y 0)
        beq @eol
        cmp #13
        beq @eol
        cmp #'='
        bne @n
        lda meq
        bne @n
        inc meq
        tya
        sta (det_p),y
@n:     jsr @inc
        jmp @c
@eol:   pha
        tya
        sta (det_p),y
        lda meq
        cmp #1
        bne @no
        ldy men
        cpy #ME_MAX
        bcs @no
        lda mls
        sta me_lo,y
        lda mls+1
        sta me_hi,y
        lda #P_FILE
        jsr addent
@no:    ldy #0
        jsr @inc
        pla
        bne @line
        rts
@inc:   inc det_p
        bne :+
        inc det_p+1
:       rts

; ---------------------------------------------------------------------------
; The keys

; k_num: 1-7: that line, at once (X: the key's place in keys)
k_num:  txa
        sec
        sbc #K_NUM
        cmp men
        bcs @no
        sta mecur
        jsr draw_menu
        jmp boot
@no:    jmp cd_stop

k_down: ldx mecur
        inx
        bne k_mv
k_up:   ldx mecur
        dex
k_mv:   cpx men                 ; (and $FF)
        bcs :+
        stx mecur
        lda #1
        sta umov
        jsr draw_menu
:       jmp cd_stop

; k_boot: RETURN: the lit line; none: the chosen drive looked at again
k_boot: lda men
        beq :+
        jmp boot
:       ldx sel
        lda dpres,x
        bne rescan
        jmp t_notthere

; k_drv: 8 9 0: the floppy's line of that key, at once; else, and F1-F7:
; the drive chosen, and looked at again (another disk)
k_drv:  lda keys,x              ; (X: the key's place in keys, 2-9)
        sta ekc
        txa
        pha
        ldx #0
:       cpx men
        bcs :+
        jsr ekey
        cmp ekc
        beq @go
        inx
        bne :-
@go:    pla
        stx mecur
        jsr draw_menu
        jmp boot
:       pla
        tax
        dex
        dex
        txa
        and #3
        sta sel
        jsr draw_drives
        jsr cd_stop
        ldx sel
        lda dpres,x
        beq :+
rescan: lda #0
        sta umov
        ldx sel
        jsr forget
        lda #1
        sta loud
        ldx sel
        jsr scan
        dec loud
:       rts

; k_ebr: E: the REU's blocks in the menu's place, to the next key
k_ebr:  jsr cd_stop
        ldx #R_MSG
:       jsr prow
        dex
        cpx #R_MENU
        bcs :-
        jsr draw_reu
        jsr getk
        jsr draw_menu
        jmp cd_stop

; cd_run: the countdown's turn of the loop: the drives first (the chosen
; one waited for, 5 s at most), then 2 s to the lit line; nothing on the
; chosen drive: the menu waits
cd_run: jsr pending
        bcs @r
        lda cd_ph
        bne @cnt
        lda mown                ; (run64 found: no waiting for drive 8)
        bne :+
        ldx sel
        lda dpres,x
        bne @go
        jsr elaps
        lda el+1
        cmp #>CD_WAIT
        bcc @w
        lda el
        cmp #<CD_WAIT
        bcs @stop
@w:     jsr seldrv              ; (8-11; drawn once, as cd_show)
        jsr cd_new
        beq @r
        lda #<t_waitn
        ldy #>t_waitn
        jsr pstr
        jsr seldrv
        jmp pdec
@go:    lda mown
        bne :+                  ; (never: seen above)
@stop:  jmp cd_stop
:       inc cd_ph
        jsr cd_t0
@cnt:   jsr elaps
        lda el+1
        bne @boot
        lda el
        cmp #CD_TIME
        bcs @boot
        jmp cd_show
@boot:  jmp boot
@r:     rts

; cd_t0: the time from now; elaps: el, the jiffies since
cd_t0:  sei
        lda TIME+2
        sta t0
        lda TIME+1
        sta t0+1
        cli
        rts
elaps:  sei
        lda TIME+2
        sec
        sbc t0
        sta el
        lda TIME+1
        sbc t0+1
        sta el+1
        cli
        rts

; cd_stop: no countdown: what the keys do
cd_stop:
        lda #0
        sta cd_on
        lda men
        beq @none
        lda #COL_PAPER
        jsr mrowc
        lda #<t_prs
        ldy #>t_prs
        jmp pstr
@none:  jsr pending             ; (more to come)
        bcs :+
        jsr mrow
        lda #<t_nothing
        ldy #>t_nothing
        jmp pstr
:       rts

; bfile: a KICK.MNU line's file to BUF (X its length), drive its device, A
; the secondary address
bfile:  ldx mecur
        lda me_lo,x
        sta zp_s
        lda me_hi,x
        sta zp_s+1
        ldy #0
:       lda (zp_s),y            ; past its text
        beq :+
        iny
        bne :-
:       iny
        ldx #0
@n:     lda (zp_s),y
        beq @end
        cmp #','
        beq @num
        sta BUF,x
        iny
        inx
        cpx #47                 ; (the wipe is at BUF+48)
        bcc @n
@end:   lda #0
        rts
@num:   jsr @dec
        lda pw
        beq :+
        sta drive
:       lda (zp_s),y
        beq @end
        jsr @dec
        lda pw
        rts
@dec:   lda #0                  ; the number after the comma at Y
        sta pw
@d:     iny
        lda (zp_s),y
        sec
        sbc #'0'
        cmp #10
        bcs @x
        pha
        lda pw
        asl a
        asl a
        adc pw
        asl a
        sta pw
        pla
        adc pw
        sta pw
        bcc @d
@x:     rts

; ---------------------------------------------------------------------------
; dlab: the disk's label (the directory's first line) into DLABEL; carry
; set: 74, no disk or card
dlab:   lda sx
        jsr pn_at
        tax
        lda #0
        sta DLABEL,x
        jsr st_open
        bcs @ok
        lda #1
        ldx #<t_dollar
        ldy #>t_dollar
        jsr open2
        ldx #2
        jsr CHKIN
        lda #0
        sta ex_n
@s:     jsr CHRIN               ; to the first quote
        ldx STATUS
        bne @x
        cmp #'"'
        bne @s
        lda sx
        jsr pn_at
        tax
:       jsr CHRIN
        cmp #'"'
        beq @e
        cmp #0
        beq @e
        sta DLABEL,x
        lda STATUS
        bne @e
        inx
        inc ex_n
        lda ex_n
        cmp #16
        bcc :-
@e:     lda #0
        sta DLABEL,x
@x:     jsr CLRCHN
        jsr st_read
        lda #2
        jsr CLOSE
        jsr st_close
        lda st_d
        cmp #'7'
        bne @ok
        lda st_d+1
        cmp #'4'
        beq @r                  ; (carry set)
@ok:    clc
@r:     rts

; draw_drive: drive X: two side by side (8 9, under them 10 11): its button
; and its kind, under them its disk's label or NO DISK (the user, 2026-12-29:
; "you can show device type and below disk label or "no disk" for all
; drives")
draw_drive:
        stx dx
        ldy #1                  ; the label's row, then the button's
@row:   sty dy2
        jsr @at
        ldx #19
        ldy col
:       lda #$A0
        sta (zp_c),y
        lda #COL_PAPER
        sta (zp_d),y
        iny
        dex
        bne :-
        ldy dy2
        dey
        bpl @row
        ldy #0
        jsr @at
        lda #COL_BTN            ; lit: the chosen one
        ldx dx
        cpx sel
        bne :+
        lda #COL_SEL
:       sta colb
        sta colr
        lda #' '
        jsr pchr
        lda dx
        cmp #2
        lda #' '
        bcc :+
        lda #'1'
:       jsr pchr
        ldx dx
        cpx #3                  ; (11: F7 only; 1 is the menu's)
        beq :+
        lda #COL_KEY
        sta colr
:       lda m_num,x
        jsr pchr
        lda #5                  ; (pctl: the button's end)
        jsr pctl
        inc col
        ldx dx
        lda dpres,x
        bne :+
        lda #<di_kname
        ldy #>di_kname
        bne @kn
:       lda dkind,x
        asl a
        sta pw_t
        asl a
        adc pw_t
        adc #<di_kname
        ldy #>di_kname
        bcc @kn
        iny
@kn:    sta zp_s                ; (6 characters, no 0 after them)
        sty zp_s+1
        ldy #0
:       sty dy2
        lda (zp_s),y
        jsr pchr
        ldy dy2
        iny
        cpy #6
        bcc :-
        ldx dx                  ; its label
        lda dpres,x
        beq @r
        ldy #1
        jsr @at
        inc col
        inc col
        ldx dx
        lda dnod,x
        beq :+
        lda #<t_nodisk
        ldy #>t_nodisk
        jmp pstr
:       txa
        jsr pn_at
        ora #<DLABEL
        ldy #>DLABEL
        jmp pstr
@r:     rts
@at:    lda dx                  ; row Y (0, 1) of drive dx's place
        and #2
        beq :+
        lda #3
:       sty pw_t
        clc
        adc pw_t
        adc #R_DRV
        tax
        lda dx
        lsr a
        ldy #1
        bcc :+
        ldy #21
:       jmp at

        .include "drive_id.inc"

        .segment "RODATA2"
mr_t:                           ; (mput)
mr_rev: .byte "M-R", REVCNT, 0, 1
mw_rev: .byte "M-W", REVCNT, 0, 1
mr_i:   .byte "I0"
t_look: .byte "LOOKING AT DRIVE ", 0
t_waitn: .byte "WAITING FOR DRIVE ", 0
t_prs:  .byte 1, "A KEY", 2, " BOOTS, OR CURSOR AND ", 1, "RETURN", 2, 0
t_nothing: .byte "NOTHING TO BOOT: A DISK, THEN ", 1, "RETURN", 2, 0
t_drv:  .byte "DRIVE ", 0
t_nodisk: .byte "NO DISK", 0
.define ME_T t_m1, t_m1, t_m3, t_m4, t_m5, t_m6, t_m7
me_tl:  .lobytes ME_T
me_th:  .hibytes ME_T
t_m1:   .byte "RUN64 DISK", 0
t_m3:   .byte "RUN64", 0
t_m4:   .byte "THE FIRST PROGRAM", 0
t_m5:   .byte "RUN64 INSTALLED", 0
t_m6:   .byte "C64 OS", 0
t_m7:   .byte "GEOS", 0
        .assert * <= MENU_AT+$0C80, lderror, "kickmenu: KICK128 keeps $0C80 bytes of it (MENU_B)"

        .segment "BSS2"          ; (kick64.cfg: $5E00; boot: set by menu_ini)
me_kind: .res ME_MAX            ; the menu's lines: P_, the drive (0-3), the
me_drv: .res ME_MAX             ;  text of KICK.MNU's
me_lo:  .res ME_MAX
me_hi:  .res ME_MAX
men:    .res 1                  ; how many
mecur:  .res 1                  ; the lit one
mown:   .res 1                  ; 1: it is the chosen drive's (countdown)
ek:     .res 1                  ; (ekey, k_drv)
ekc:    .res 1
umov:   .res 1                  ; 1: moved by hand
ei:     .res 1
sx:     .res 1                  ; the drive scanned
men0:   .res 1                  ; men before it, and after KICK.MNU
men1:   .res 1
dnod:   .res 4                  ; not 0: no disk in it
loud:   .res 1                  ; 1: qread the usual way
qv:     .res 1
dkind:  .res 4                  ; the drives' kinds (DK_)
dy2:    .res 1
mf_on:  .res 1                  ; KICK.MNU read, from this drive
mf_drv: .res 1
mls:    .res 2
meq:    .res 1
cd_ph:  .res 1                  ; 1: counting
