; ===========================================================================
; mbparts.inc - Bench: partitions as folders, the way up, the path, names
; alike, the blocks free of a big drive (docs/PARTITIONS.md). In HICODE3
; ($4900-$4CFF, copied there at the start: mb64.cfg); cd_cmd in MAIN.
;
; A drive with partitions (G-P answers, or it is the Ultimate's software
; IEC drive) and more than one: at its top (no partition chosen: pt_cur 0)
; "$=P" is read and its rows made folders, "#NAME", DIR; RETURN on one
; (k_cd: pt_cdk) sends CP n and shows its root (ps_root: CP n, CD//); at a
; partition's root back (pt_up) comes to the list. pt_cur, pt_has, pt_nm
; per drive, kept in the place (persist.inc).
; ===========================================================================

PT_ANS = d_buf
PT_ZP  = ptr
PH_NONE = 1                     ; pt_has: no partitions (0: not asked)
PH_MANY = 2                     ;  more than one: the list at the top
PH_ONE  = 3                     ;  one: the drive as before

        .segment "HICODE3"
        .include "parts.inc"    ; (common/)

; pt_dname: SETNAM's A, X/Y for read_dir: "$", or "$=P" at the top of a
; drive with partitions when none is chosen (pt_list 1); the drive asked
; the first time
pt_dname:
        lda #0
        sta pt_list
        ldx drive
        lda nav_d,x
        bne @d
        lda pt_has,x
        bne :+
        jsr pt_probe
        ldx drive
        lda pt_has,x
:       cmp #PH_MANY
        bne @d
        lda pt_cur,x
        bne @d
        inc pt_list
        .if MB_FAKEPT
        lda #FK_DIRN
        ldx #<fk_dirp
        ldy #>fk_dirp
        .else
        lda #PT_DIRN
        ldx #<pt_dirp
        ldy #>pt_dirp
        .endif
        rts
@d:     lda #1
        ldx #<pt_dol
        ldy #>pt_dol
        rts
pt_dol: .byte "$"

; pt_probe: X = the drive: pt_has from G-P's answer (or the Ultimate's
; software IEC drive: partitions, firmware 3.15a); back from a program, the
; partition the drive is in (when the place kept did not say)
pt_probe:
        lda #PH_NONE
        sta pt_has,x
        lda #0
        sta d_n
        lda #1
        sta cs_quiet
        lda #PT_GPN
        ldx #<pt_gp
        ldy #>pt_gp
        jsr cmd_status
        lda #0
        sta cs_quiet
        ldx drive
        lda d_n
        jsr pt_gpok
        bcc @yes
        lda mk
        beq @r
        lda UCI_IEC_ID
        cmp drive
        bne @r
        lda #0                  ; (its number not known)
@yes:   sta pt_t
        lda #PH_MANY
        sta pt_has,x
        lda back
        beq @r
        lda pt_cur,x
        bne @r
        lda pt_t
        beq @r
        sta pt_cur,x
        jsr pt_nmp
        jmp pt_gpnm
@r:     rts

; pt_nmp: X = a drive: ptr = its partition's name (pt_nm); X kept
pt_nmp: txa
        asl a
        asl a
        asl a
        asl a
        clc
        adc #<pt_nm             ; (X 8-11)
        sta ptr
        lda #>pt_nm
        adc #0
        sta ptr+1
        rts

; pt_after: read_dir's end: the drive's answer; the partition list's rows
; made folders (one or none: no list, read again); else names alike marked
pt_after:
        jsr read_status
        lda pt_list
        bne :+
        jmp pt_alike
:       lda nfiles
        cmp #2
        bcs @rows
        ldx drive
        lda #PH_ONE
        sta pt_has,x
        pla                     ; (read_dir again, from its start)
        pla
        jmp read_dir
@rows:  ldx #0
@l:     stx pt_i
        lda #'D'
        sta f_type,x
        lda #'I'
        sta f_type1,x
        lda #'R'
        sta f_type2,x
        lda #' '
        sta f_flag,x
        lda f_len,x
        cmp #NAME_LEN
        bcs :+
        inc f_len,x
:       txa
        jsr name_addr
        ldy #NAME_LEN-2         ; "#" before the name
:       lda (ptr3),y
        iny
        sta (ptr3),y
        dey
        dey
        bpl :-
        lda #'#'
        ldy #0
        sta (ptr3),y
        ldx pt_i
        inx
        cpx nfiles
        bcc @l
        rts

; pt_alike: names of 16 characters that are the same (the Ultimate cuts
; long names to 16, with no aliases): "(1)", "(2)" ... after each
pt_alike:
        ldx #0
@i:     cpx nfiles
        bcs @r
        lda f_len,x
        cmp #16
        bne @ni
        stx pt_i
        txa
        jsr name_addr
        lda ptr3
        sta ptr
        lda ptr3+1
        sta ptr+1
        lda #0
        sta pt_k                ; the same before it
        sta pt_m                ; the same anywhere
        tay
@j:     cpy nfiles
        bcs @mk
        cpy pt_i
        beq @nj
        lda f_len,y
        cmp #16
        bne @nj
        sty pt_j
        tya
        jsr name_addr
        ldy #15
:       lda (ptr),y
        cmp (ptr3),y
        bne @nj0
        dey
        bpl :-
        inc pt_m
        lda pt_j
        cmp pt_i
        bcs @nj0
        inc pt_k
@nj0:   ldy pt_j
@nj:    iny
        bne @j
@mk:    lda pt_m
        beq @ni0
        ldy #16
        lda #'('
        sta (ptr),y
        iny
        lda pt_k
        clc
        adc #'1'
        cmp #'9'+1
        bcc :+
        lda #'+'
:       sta (ptr),y
        iny
        lda #')'
        sta (ptr),y
@ni0:   ldx pt_i
@ni:    inx
        bne @i
@r:     rts

        .segment "HICODE3"
; pt_cdk: k_cd's start: A = 'C'; on the partition list: pt_open instead
pt_cdk: lda pt_list
        bne :+
        lda #'C'
        rts
:       pla
        pla
; pt_open: the chosen partition: CP n (refused: the answer shown), then
; its root (read_dir: ps_root sends CP n, CD//)
pt_open:
        ldx sel
        lda f_blk_lo,x
        sta pt_t
        jsr pt_cpstr
        jsr cmd_status
        lda d_ok
        beq @r
        ldx drive
        lda pt_t
        sta pt_cur,x
        lda sel
        sta pt_sel,x
        jsr pt_nmp              ; its name, without the "#"
        lda sel
        jsr name_addr
        ldy #1
:       lda (ptr3),y
        dey
        sta (ptr),y
        iny
        iny
        cpy #NAMEW+1
        bcc :-
        ldx drive
        lda #0
        sta nav_d,x
        sta nav_rt,x
        sta sel
        sta top
        jmp rd_new
@r:     rts

; pt_cpq: X = the drive: CP n when a partition is chosen (ps_root)
pt_cpq: lda pt_cur,x
        beq @r
        jsr pt_cpstr
        jmp cmd_status
@r:     rts

; pt_up: X = the drive, at its top: from a partition to the list, the
; partition chosen
pt_up:  lda pt_cur,x
        beq @r
        lda #0
        sta pt_cur,x
        sta top
        lda pt_sel,x
        sta sel
        jmp rd_new
@r:     rts

; pt_nb: X = the drive, at its top (nav_w0): A = 1 and ptr3 "PARTITIONS"
; (the back button) in a partition, else 0; X kept
pt_nb:  lda pt_cur,x
        beq @r
        lda #<pt_tpart
        sta ptr3
        lda #>pt_tpart
        sta ptr3+1
        lda #1
@r:     rts
pt_tpart: .byte "PARTITIONS", 0

        .segment "CODE"         ; (MAIN)
; cd_cmd: cd_send's command (A, X/Y); going up (nav_dir $FF): CD← quietly;
; if the drive refuses it (FEEDBACK-0.73-015: 71 on the Ultimate's drive;
; VICE's host-folder drive) CD:..; then the levels above gone down again
; from the root (ps_cd); if that fails too, the root (as if one level down)
cd_cmd: bit nav_dir
        bmi :+
        jmp cmd_status
:       pha
        lda #1
        sta cs_quiet
        pla
        jsr cmd_status
        lda d_ok
        bne @r
        lda #':'                ; "CD:.."
        sta cmdbuf+2
        lda #'.'
        sta cmdbuf+3
        sta cmdbuf+4
        lda #5
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr cmd_status
        lda d_ok
        bne @r
        ldx drive
        dec nav_d,x
        jsr ps_cd
        ldx drive
        inc nav_d,x
        bcc @ok
        lda #1
        sta nav_d,x
@ok:    lda #1
        sta d_ok
@r:     lda #0
        sta cs_quiet
        rts

        .segment "HICODE3"
; hd_lvl: draw_header's level shown (ptr3): in a partition the whole path,
; "SD/MUSIC/BONZILLOSCOPE" (cut at the left: "..."), counted, then drawn
; (pt_walk); on the list "PARTITIONS"
hd_lvl: ldx drive
        cpx #8
        bcc @n
        lda fd_ff
        bne @n
        lda pt_list
        bne @pl
        lda pt_cur,x
        bne @path
@n:     ldx #NAMEW
        jmp put_nm
@pl:    lda #<pt_tpart
        sta ptr3
        lda #>pt_tpart
        sta ptr3+1
        bne @n                  ; (always)
@path:  lda #0
        sta pt_m                ; counted first
        sta pt_pn
        jsr pt_walk
        lda #<(HDR+31)          ; the room: to column 30
        sec
        sbc scr
        sta pt_t
        lda #0
        sta pt_sk
        lda pt_pn
        cmp pt_t
        bcc @all
        beq @all
        sec                     ; skipped: all but room-3, after "..."
        sbc pt_t
        adc #2                  ; (carry set: +3)
        sta pt_sk
        lda #'.'
        jsr pt_put
        jsr pt_put
        jsr pt_put
@all:   inc pt_m
; pt_walk: the partition's name, "/" and each level's (pt_seg)
pt_walk:
        ldx drive
        jsr pt_nmp
        jsr pt_seg
        lda #0
        sta pt_k
@lv:    ldx drive
        lda pt_k
        cmp nav_d,x
        bcs @r
        cmp #NLEV
        bcs @r
        jsr nav_at
        lda ptr3
        sta ptr
        lda ptr3+1
        sta ptr+1
        lda #'/'
        jsr pt_emit
        jsr pt_seg
        inc pt_k
        bne @lv
@r:     rts

; pt_seg: the name at ptr (up to NAMEW or a 0, its spaces at the end left
; out) to pt_emit
pt_seg: ldy #0
:       lda (ptr),y
        beq @t
        iny
        cpy #NAMEW
        bcc :-
@t:     dey
        bmi @e
        lda (ptr),y
        cmp #' '
        beq @t
        iny
        sty pt_j
        ldy #0
:       lda (ptr),y
        jsr pt_emit
        iny
        cpy pt_j
        bcc :-
@e:     rts

; pt_emit: a character of the path: counted (pt_m 0), skipped (pt_sk), or
; drawn; Y kept
pt_emit:
        ldx pt_m
        bne :+
        inc pt_pn
        rts
:       ldx pt_sk
        beq pt_put
        dec pt_sk
        rts
pt_put: sty pt_y
        pha
        jsr ascii_to_font
        jsr put_char
        pla
        ldy pt_y
        rts


        .segment "HICODE2"      ; (HICODE3 is full)
; st_free: draw_status's blocks free: "PARTITIONS:" on the list, 65535
; (a big drive's most: the Ultimate's SD card) "16 MB+ FREE"
st_free:
        lda pt_list
        beq :+
        lda #<pt_fparts
        ldx #>pt_fparts
        jmp print_txt
:       lda free
        and free+1
        cmp #$FF
        bne :+
        lda #<pt_flots
        ldx #>pt_flots
        jmp print_txt
:       lda free
        sta num
        lda free+1
        sta num+1
        ldx #3                  ; 3 digits, more on a 1581 or a CMD drive
        lda num
        cmp #<1000
        lda num+1
        sbc #>1000
        bcc :+
        inx
        lda num
        cmp #<10000
        lda num+1
        sbc #>10000
        bcc :+
        inx
:       jsr print_u16w
        lda #<txt_free
        ldx #>txt_free
        jmp print_txt
txt_free:  stext " BLOCKS FREE  "
pt_fparts: stext "PARTITIONS:  "
pt_flots:  stext "16 MB+ FREE  "
        .segment "HICODE3"

        .if MB_PERSIST
; pt_psnm: the drive's partition's name into the place's block (carry
; clear) or from it (set)
pt_psnm:
        php
        ldx drive
        cpx #8
        bcc @x
        jsr pt_nmp
        plp
        ldy #NAMEW-1
@l:     bcs @ld
        lda (ptr),y
        sta PS_BUF+PB_PNM,y
        bcc @n
@ld:    lda PS_BUF+PB_PNM,y
        sta (ptr),y
@n:     dey
        bpl @l
        rts
@x:     plp
        rts
        .endif

        .if MB_FAKEPT
        .include "fakept.inc"   ; (a test build: a fake partitioned drive)
        .endif

        .segment "BSS"
pt_cur:   .res NDRV             ; each drive's partition (0: the list)
pt_has:   .res NDRV             ; PH_...
pt_sel:   .res NDRV             ; the list's line chosen
pt_list:  .res 1                ; 1: the list shown
pt_t:     .res 1
pt_i:     .res 1
pt_j:     .res 1
pt_k:     .res 1
pt_m:     .res 1
pt_pn:    .res 1
pt_sk:    .res 1
pt_y:     .res 1
        .segment "HIBSS"
pt_nmb:   .res 4*16             ; drives 8-11: their partitions' names
pt_nm = pt_nmb - 8*16      ; each drive's partition's name
        .segment "CODE"
