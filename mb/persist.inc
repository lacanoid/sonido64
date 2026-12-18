; ===========================================================================
; persist.inc - Minibench's place, kept where it survives a reset
; (docs/MINIBENCH.md, Coming back to the same place)
;
; KEEP (common/launcher.inc) holds a few bytes of the place for coming back
; from a program. This keeps the whole place: the drive, the directory's
; path (the navigation bar's levels), the fake folder, the chosen file by
; its name (its index a hint), the list's scroll, the view, TURBO, and the
; disk's name and ID to check it against:
;
; - in the REU, with xdos64: a block of one page, PS_BUF ($9F00) kept by
;   xdos64 as `MB64.STATE` (its place in XDOS's partition given once, then
;   the same; docs/SYS.md, docs/XDOS.md). Written a second after the place
;   last changed, before a program is run and on quitting. It survives a
;   reset (the REU keeps its contents), not a power-off.
; - in MB64.CFG on Minibench's drive (a SEQ file of WORD VALUE lines,
;   docs/RESOURCES.md): written on quitting, and before a program is run
;   when the last write was PS_DMIN ago or more (or not in this session);
;   read at a start only when the REU has no block. A write or a read that
;   fails is let be.
;
; At a start (back from a program, after a reset, a fresh LOAD): the REU's
; block, else (not back from a program) MB64.CFG, else as before. A drive
; that is not there, a path that is gone, another disk (its name and ID):
; the top of the drive, or Minibench's own drive, without a message.
;
; In HICODE2 (mb64.cfg: copied to $8030 at the start, copy_parts). The
; block's buffer and the file's text are in free RAM: PS_TXT, PS_BUF.
; ===========================================================================

PS_TXT  = $9D00                 ; MB64.CFG's text, read (2 pages)
PS_TXTN = $200
        .if MB_CFG_TEXT         ; (HIRUN2 reaches $9EFF: mb64.cfg)
        .assert __HIBSS_RUN__ + __HIBSS_SIZE__ <= PS_TXT, lderror, "HIBSS: over MB64.CFG's text"
        .endif
PS_BUF  = $9F00                 ; the block (a page): fixed, as xdos64
                                ; brings it back to where it was kept
PS_VER  = 3                     ; (2: the open fake folders, 0.64; 3:
                                ;  the partition, 0.74)
PS_WAIT = 50                    ; frames the place is still: kept (REU)
PS_DMIN = 140                   ; MB64.CFG again after 140 x 256 jiffies
                                ; (10 minutes)

; the block's bytes
PB_SIG   = 0                    ; "MBS" and PS_VER
PB_SUM   = 4                    ; the sum of the bytes after it (ps_sum)
PB_DRV   = 5                    ; drive (UDRV, 8-11)
PB_SEL   = 6                    ; sel, top, vflip
PB_TOP   = 7
PB_VF    = 8
PB_FF    = 9                    ; fd_ff, fd_sel, fd_top, fd_vf
PB_FSEL  = 10
PB_FTOP  = 11
PB_FVF   = 12
PB_TURBO = 13
PB_DT    = 14                   ; MB64.CFG last written (TIME+1, TIME)
PB_NAVD  = 16                   ; the drive's levels: nav_d,
PB_NLEN  = 17                   ; the chosen file's name: its length
PB_DNAME = 18                   ; the disk's name and ID (DNAME_LEN)
PB_NAME  = PB_DNAME+DNAME_LEN   ; the name (NAME_LEN)
PB_NAVR  = PB_NAME+NAME_LEN     ; nav_r, nav_s, nav_n (the drive's)
PB_NAVS  = PB_NAVR+NAMEW
PB_NAVN  = PB_NAVS+NLEV
PB_FOPN  = PB_NAVN+NLEV*NAMEW   ; the drive's open fake folders (fd_opn)
PB_PART  = PB_FOPN+2            ; the drive's partition (parts.inc: pt_cur,
PB_PHAS  = PB_PART+1            ;  pt_has, pt_nm)
PB_PNM   = PB_PHAS+1
PB_LEN   = PB_PNM+NAMEW
        .assert PB_LEN <= 256, error, "persist.inc: the block is a page"

; ps_keep: back from a program, without the REU: into the fake folder it
; was run from (KEEP, keep_place; 0.61); else to `to`
.macro ps_keep to
        lda K_FD
        tax
        eor #$FF
        cmp K_FD+1
        bne to
        stx fd_ff
        .if MB_TRIANGLES
        lda drive               ; the drive's open fake folders (0.64)
        asl a
        tax
        lda K_OPN
        sta fd_opn,x
        lda K_OPN+1
        sta fd_opn+1,x
        .endif
        lda #$FF                ; (its line at the top: found on the way
        sta fd_sel              ;  out, fd_upv)
.endmacro

        .segment "HICODE2"

        .if MB_PERSIST
; ps_start: the place at a start, then the directory read (read_dir)
ps_start:
        lda #0
        sta ps_on
        sta ps_cnt
        .if MB_CFG_TEXT
        lda #$FF
        sta ps_wview
        .endif
        jsr ps_now              ; (back without the REU: not written soon)
        jsr xd_here             ; xdos64 and an REU
        bne @nore
        lda app_caps
        and #CM_REU
        beq @nore
        inc ps_on
        lda #0
        sta PS_BUF              ; (no old block in the memory)
        jsr ps_rxn
        xcall "rx_get"
        bcs @nore
        jsr ps_ok
        bcc @have
@nore:  lda back
        bne @pj                 ; back from a program: KEEP, as before
        lda #$FF                ; MB64.CFG: written at the first run
        sta ps_dt
        sta ps_dt+1
        jsr ps_dload
        bcs @pj
        lda #$FF                ; (from MB64.CFG: written at the first run)
        sta PS_BUF+PB_DT
        sta PS_BUF+PB_DT+1
        bne @have
@pj:    jmp @plain
@have:  ldx PS_BUF+PB_DRV       ; a drive Minibench shows, and there
        cpx #UDRV
        bne @iec
        .if MB_DRIVE_U
        lda mk                  ; (U: an Ultimate's command interface)
        bne @dok
        .endif
        beq @pj
@iec:   cpx #8
        bcc @pj
        cpx #NDRV
        bcs @pj
@dok:   stx drive
        lda #1                  ; the place
        sta ps_dir
        jsr ps_xfer
        sec
        jsr pt_psnm
        .if MB_TURBO
        jsr tb_get              ; (TURBO: KEEP's, the system's, not the
        lda mk                  ;  file's: PREFS sets it)
        cmp #MK_U64
        bne :+
        jsr tb_apply
:
        .endif
        ldx drive
        lda nav_d,x
        cmp #NLEV+1
        bcs @top                ; (deeper than is kept)
        cmp #0
        beq @read
        cpx #UDRV               ; down the path again, from the root:
        beq @read               ;  after a program too (0.61: the drive
                                ;  may have been left elsewhere, as the
                                ;  Ultimate's IEC drive was: the header
                                ;  said MUSIC over its root's list, a
                                ;  71,DIRECTORY ERROR after); U keeps its
                                ;  own folder
        jsr ps_cd
        bcs @top
@read:  jsr read_dir
        lda d_ok
        beq @bad
        ldx #DNAME_LEN-1        ; the same disk?
:       lda dname,x
        cmp PS_BUF+PB_DNAME,x
        bne @top
        dex
        bpl :-
        .if MB_CFG_TEXT
        jsr ps_view
        .endif
        jsr ps_pick
        jmp ps_done
@top:   ldx drive               ; another disk, a path gone: the top
        lda nav_d,x
        pha
        jsr ps_clr
        pla
        beq @rd
        cpx #UDRV
        beq @rd
        jsr ps_root
@rd:    jsr read_dir
        jmp ps_done
@bad:   lda mb_drive            ; no drive: Minibench's own, its top
        sta drive
        jsr ps_clr
        jmp @rd
@plain: lda back                ; back from a program, without the REU:
        beq @rd                 ;  into the fake folder it was run from
        ps_keep @rd
        jmp @rd
ps_done:
        jsr ps_sg
        sta ps_last
        rts
        .else
; ps_start (without MB_PERSIST, the small Bench): KEEP's few bytes only
ps_start:
        lda back
        beq @r
        ps_keep @r
@r:     jmp read_dir
        .endif

; fd_upv: out of the fake folder, the list from the one kept; the
; folder's line chosen at the top when not known (fd_sel $FF: come back
; into the folder from a program, without the REU)
fd_upv: lda fd_ff
        pha
        jsr fd_up
        jsr rd_view
        pla
        ldy fd_sel
        iny
        bne @r
        sta ps_i                ; the how-manyth folder
        ldx #0
@l:     cpx nfiles
        bcs @r
        lda f_flag,x
        cmp #FD_FLAG
        bne @n
        iny                     ; (Y from 0)
        cpy ps_i
        beq @hit
@n:     inx
        bne @l
@hit:   stx sel
        stx fd_sel
        jsr fix_top
        jmp draw_list
@r:     rts

        .if MB_PERSIST
; ps_clr: the drive's top (sel, top, the view, no fake folder, no levels)
ps_clr: lda #0
        sta sel
        sta top
        sta vflip
        sta fd_ff
        ldx drive
        sta nav_d,x
        rts
        .endif

; ps_root: "CD//", quietly: the root directory (sd2iec, CMD); the
; drive's root made sure of (nav_rt; a drive without directories refuses
; it, harmlessly: it is at its root)
ps_root:
        ldx drive
        lda #1
        sta nav_rt,x
        sta cs_quiet
        jsr pt_cpq              ; (a partition: CP n first, parts.inc)
        lda #4
        ldx #<ps_cdr
        ldy #>ps_cdr
        jsr cmd_status
        lda #0
        sta cs_quiet
        rts

; ps_cd: down the drive's levels from the root (nav_n), quietly; carry
; set when one fails (then at the root); also going up (parts.inc: cd_cmd)
ps_cd:  jsr ps_root
        lda d_ok
        beq @f
        lda #0
        sta ps_i
@l:     lda ps_i
        ldx drive
        cmp nav_d,x
        bcs @ok
        jsr nav_at              ; ptr3: its name
        ldy #0
:       lda (ptr3),y
        beq :+
        sta cmdbuf+3,y
        iny
        cpy #NAMEW
        bcc :-
:       tya
        beq @f
        clc
        adc #3
        pha
        lda #'C'
        sta cmdbuf
        lda #'D'
        sta cmdbuf+1
        lda #':'
        sta cmdbuf+2
        lda #1
        sta cs_quiet
        pla
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr cmd_status
        lda #0
        sta cs_quiet
        lda d_ok
        beq @f
        inc ps_i
        bne @l
@ok:    clc
        rts
@f:     jsr ps_root             ; (back to the root for the top)
        sec
        rts

        .if MB_PERSIST

.if MB_CFG_TEXT
; ps_view: the view MB64.CFG asked for (VIEW), if not the one shown
ps_view:
        lda ps_wview
        bmi @r
        cmp vshort
        beq @r
        lda vflip
        eor #$80
        sta vflip
        jmp rd_view             ; (the list kept: not read again)
@r:     rts

.endif

; ps_pick: the file of the block's name chosen, if it is in the list
ps_pick:
        lda PS_BUF+PB_NLEN
        beq @r
        lda #0
        sta ps_i
@l:     lda ps_i
        cmp nfiles
        bcs @r
        tax
        lda f_len,x
        cmp PS_BUF+PB_NLEN
        bne @nx
        lda ps_i
        jsr name_addr
        ldy PS_BUF+PB_NLEN
:       dey
        bmi @hit
        lda (ptr3),y
        cmp PS_BUF+PB_NAME,y
        beq :-
@nx:    inc ps_i
        bne @l
@hit:   lda ps_i
        cmp sel
        beq @r
        sta sel
        jsr fix_top
        jmp draw_list
@r:     rts

; ps_tick: once a frame: the place kept in the REU when it has stayed the
; same PS_WAIT frames after a change
ps_tick:
        lda ps_on
        beq @r
        jsr ps_sg
        cmp ps_last
        beq @same
        sta ps_last
        lda #PS_WAIT
        sta ps_cnt
@r:     rts
@same:  lda ps_cnt
        beq @r
        dec ps_cnt
        bne @r
        jmp ps_rput

; ps_sg: A = a short sum of the place (to see that it changed)
ps_sg:  lda sel
        clc
        adc top
        rol a
        eor vflip
        rol a
        eor fd_ff
        rol a
        eor drive
        rol a
        eor nfiles
        ldx drive
        eor nav_d,x
        rts

; ps_run: before a program is run (keep_place): kept in the REU, and in
; MB64.CFG when it was written PS_DMIN or more ago (or not yet)
ps_run: lda ps_dt
        and ps_dt+1
        cmp #$FF
        beq ps_quit
        lda TIME+1
        sec
        sbc ps_dt
        sta ps_t
        lda TIME
        sbc ps_dt+1
        bne ps_quit             ; (long ago, or the clock went back)
        lda ps_t
        cmp #PS_DMIN
        bcs ps_quit
        jmp ps_rput
; ps_quit: on quitting: kept in the REU and in MB64.CFG
ps_quit:
        jsr ps_now
        jsr ps_rput
        jmp ps_dwrite

; ps_now: ps_dt = the clock now (its middle and high bytes)
ps_now: lda TIME+1
        sta ps_dt
        lda TIME
        sta ps_dt+1
        rts

; ps_rput: the block made, and kept in the REU (with one)
ps_rput:
        jsr ps_fill
        lda ps_on
        beq @r
        jsr ps_rxn
        xcall "rx_put"
@r:     rts

; ps_rxn: rx_name, rx_start, rx_end for the block
ps_rxn: ldx #PS_NL-1
:       lda ps_rname,x
        sta rx_name,x
        dex
        bpl :-
        lda #PS_NL
        sta rx_nlen
        lda #<PS_BUF
        sta rx_start
        sta rx_end
        lda #>PS_BUF
        sta rx_start+1
        lda #>(PS_BUF+$100)
        sta rx_end+1
        rts

; ps_fill: the place into the block
ps_fill:
        lda drive
        sta PS_BUF+PB_DRV
        lda #0
        sta ps_dir
        jsr ps_xfer
        clc                     ; (the partition's name: mbparts.inc)
        jsr pt_psnm
        lda #0
        sta PS_BUF+PB_NLEN
        lda nfiles
        beq @s
        lda sel
        jsr name_addr
        ldx sel
        lda f_len,x
        cmp #NAME_LEN+1
        bcs @s
        sta PS_BUF+PB_NLEN
        tay
:       dey
        bmi @s
        lda (ptr3),y
        sta PS_BUF+PB_NAME,y
        jmp :-
@s:     ldx #3
:       lda ps_sig,x
        sta PS_BUF+PB_SIG,x
        dex
        bpl :-
        jsr ps_sum
        sta PS_BUF+PB_SUM
        rts

; ps_sum: A = the sum of the block's bytes after PB_SUM
ps_sum: lda #$A5
        ldx #PB_DRV
:       clc
        adc PS_BUF,x
        inx
        cpx #PB_LEN
        bne :-
        rts

; ps_ok: carry clear when the block is one (its mark, its sum)
ps_ok:  ldx #3
:       lda PS_BUF+PB_SIG,x
        cmp ps_sig,x
        bne @no
        dex
        bpl :-
        jsr ps_sum
        cmp PS_BUF+PB_SUM
        bne @no
        clc
        rts
@no:    sec
        rts

; ps_xfer: the variables of ps_tab to the block (ps_dir 0) or from it
; (1); the arrays at the drive's place in them
ps_xfer:
        ldx #0
@e:     stx ps_i
        lda ps_tab,x
        sta ptr
        lda ps_tab+1,x
        sta ptr+1
        lda ps_tab+2,x
        sta ptr3
        lda #>PS_BUF
        sta ptr3+1
        ldy ps_tab+4,x          ; the drive's place: drive << Y
        bmi @c
        lda drive
        sta ps_t
        lda #0
        sta ps_t+1
:       dey
        bmi :+
        asl ps_t
        rol ps_t+1
        jmp :-
:       lda ptr
        clc
        adc ps_t
        sta ptr
        lda ptr+1
        adc ps_t+1
        sta ptr+1
@c:     lda ps_tab+3,x
        tay
@b:     dey
        bmi @nx
        lda ps_dir
        bne @ld
        lda (ptr),y
        sta (ptr3),y
        jmp @b
@ld:    lda (ptr3),y
        sta (ptr),y
        jmp @b
@nx:    lda ps_i
        clc
        adc #5
        tax
        cpx #PS_TABN*5
        bne @e
        rts

.macro ps_e var, off, len, sh
        .word var
        .byte <(PS_BUF+off), len, sh
.endmacro
ps_tab: ps_e sel,    PB_SEL,   1, $FF
        ps_e top,    PB_TOP,   1, $FF
        ps_e vflip,  PB_VF,    1, $FF
        ps_e fd_ff,  PB_FF,    1, $FF
        ps_e fd_sel, PB_FSEL,  1, $FF
        ps_e fd_top, PB_FTOP,  1, $FF
        ps_e fd_vf,  PB_FVF,   1, $FF
        .if MB_TURBO
        ps_e turbo,  PB_TURBO, 1, $FF
        .endif
        ps_e ps_dt,  PB_DT,    2, $FF
        ps_e dname,  PB_DNAME, DNAME_LEN, $FF
        ps_e nav_d,  PB_NAVD,  1, 0
        ps_e nav_r,  PB_NAVR,  NAMEW, 4
        ps_e nav_s,  PB_NAVS,  NLEV, 3
        ps_e nav_n,  PB_NAVN,  NLEV*NAMEW, 7
        .if MB_TRIANGLES
        ps_e fd_opn, PB_FOPN,  2, 1
        .endif
        ps_e pt_cur, PB_PART,  1, 0
        ps_e pt_has, PB_PHAS,  1, 0
PS_TABN = (* - ps_tab) / 5
        .assert NAMEW = 16 && NLEV = 8, error, "ps_tab: the shifts"

; ---------------------------------------------------------------------------
; MB64.CFG: with MB_CFG_TEXT (config.inc) the block as lines (DRIVE 8,
; DISK NAME ID, PATH /A/B, FOLDER 1, FILE NAME, INDEX 3, TOP 0, VIEW SHORT,
; TURBO AUTO), about 1.1 KB of code; else (the default) the block as it is,
; a PRG of one block (SAVE, LOAD: about 0.1 KB)

; ps_dwrite: the block written to MB64.CFG on Minibench's drive (scratched,
; then written: no @: for the 1541's sake); anything that fails let be
ps_dwrite:
        lda drive
        pha
        lda mb_drive
        sta drive
        lda #1
        sta cs_quiet
        lda #0
        sta d_n
        lda #ps_scrn
        ldx #<ps_scr
        ldy #>ps_scr
        jsr cmd_status
        lda d_n                 ; (no drive: no answer at all)
        beq @x
        jsr CLALL
        jsr ps_wr
        jsr read_status         ; (quiet)
@x:     lda #0
        sta cs_quiet
        pla
        sta drive
        rts

.if MB_CFG_TEXT
; ps_wr: MB64.CFG written: the lines
ps_wr:  lda #ps_wnn
        ldx #<ps_wn
        ldy #>ps_wn
        jsr SETNAM
        lda #2
        ldx drive
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @e
        ldx #2
        jsr CHKOUT
        bcs @e
        jsr ps_text
@e:     jsr CLRCHN
        lda #2
        jmp CLOSE

; ps_text: the lines, to the output channel
ps_text:
        ldx #pw_drive-ps_w
        jsr ps_word
        lda PS_BUF+PB_DRV
        cmp #UDRV
        bne :+
        lda #'U'
        jsr ps_out
        jmp @d
:       jsr ps_num
@d:     jsr ps_eol
        ldx #pw_disk-ps_w
        jsr ps_word
        ldx #0
:       lda PS_BUF+PB_DNAME,x
        jsr ps_out
        inx
        cpx #DNAME_LEN
        bne :-
        jsr ps_eol
        lda PS_BUF+PB_NAVD      ; PATH /A/B (not at the top)
        beq @f
        cmp #NLEV+1
        bcs @f
        ldx #pw_path-ps_w
        jsr ps_word
        lda #0
        sta ps_i
@pl:    lda #'/'
        jsr ps_out
        lda ps_i
        asl a
        asl a
        asl a
        asl a
        tax
        ldy #NAMEW
:       lda PS_BUF+PB_NAVN,x
        beq :+
        jsr ps_out
        inx
        dey
        bne :-
:       inc ps_i
        lda ps_i
        cmp PS_BUF+PB_NAVD
        bcc @pl
        jsr ps_eol
@f:     lda PS_BUF+PB_FF
        beq @n
        ldx #pw_folder-ps_w
        jsr ps_word
        lda PS_BUF+PB_FF
        jsr ps_num
        jsr ps_eol
@n:     lda PS_BUF+PB_NLEN
        beq @i
        ldx #pw_file-ps_w
        jsr ps_word
        ldx #0
:       lda PS_BUF+PB_NAME,x
        jsr ps_out
        inx
        cpx PS_BUF+PB_NLEN
        bne :-
        jsr ps_eol
@i:     ldx #pw_index-ps_w
        jsr ps_word
        lda PS_BUF+PB_SEL
        jsr ps_num
        jsr ps_eol
        ldx #pw_top-ps_w
        jsr ps_word
        lda PS_BUF+PB_TOP
        jsr ps_num
        jsr ps_eol
        ldx #pw_view-ps_w
        jsr ps_word
        ldx #pv_full-ps_w
        lda vshort
        beq :+
        ldx #pv_short-ps_w
:       jsr ps_str
        jsr ps_eol
        ldy PS_BUF+PB_TURBO
        cpy #3
        bcs @r
        ldx #pw_turbo-ps_w
        jsr ps_word
        ldx ps_tv,y
        jsr ps_str
        jsr ps_eol
@r:     rts

; ps_word: the word at ps_w+X and a space; ps_str: without the space
ps_word:
        jsr ps_str
        lda #' '
        bne ps_out
ps_str: lda ps_w,x
        beq @r
        jsr ps_out
        inx
        bne ps_str
@r:     rts
ps_eol: lda #$0D
; ps_out: CHROUT, X and Y kept
ps_out: stx ps_x
        sty ps_y
        jsr CHROUT
        ldx ps_x
        ldy ps_y
        rts

; ps_num: A (0-255) in decimal
ps_num: sta ps_t
        lda #0
        sta ps_t+1              ; (a digit written)
        ldx #2
@d:     ldy #'0'
        lda ps_t
@s:     cmp ps_pow,x
        bcc @o
        sbc ps_pow,x
        iny
        bne @s
@o:     sta ps_t
        cpx #0
        beq @p
        cpy #'0'
        bne @p
        lda ps_t+1
        beq @n
@p:     tya
        jsr ps_out
        inc ps_t+1
@n:     dex
        bpl @d
        rts

; ps_dload: MB64.CFG read from Minibench's drive into the block (ps_parse);
; carry set when there is none to use
ps_dload:
        lda drive
        pha
        lda mb_drive
        sta drive
        lda #<PS_TXT
        sta ptr
        lda #>PS_TXT
        sta ptr+1
        jsr CLALL
        lda #ps_rnn
        ldx #<ps_rn
        ldy #>ps_rn
        jsr SETNAM
        lda #2
        ldx drive
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @c
        ldx #2
        jsr CHKIN
        bcs @c
@l:     jsr getb
        ldy #0
        sta (ptr),y
        inc ptr
        bne :+
        inc ptr+1
        lda ptr+1
        cmp #>(PS_TXT+PS_TXTN)
        beq @c
:       lda d_st
        beq @l
@c:     lda #0                  ; (the end)
        tay
        sta (ptr),y
        jsr CLRCHN
        lda #2
        jsr CLOSE
        lda #1
        sta cs_quiet
        jsr read_status         ; (quiet: a file not there, its LED)
        lda #0
        sta cs_quiet
        pla
        sta drive
; ps_parse: the lines at PS_TXT into the block: a word, a space, its
; value; words not known and values not right passed over. Carry clear
; when DRIVE and DISK were there
ps_parse:
        ldx #0
        txa
:       sta PS_BUF,x
        inx
        bne :-
        stx ps_got
        dex
        stx PS_BUF+PB_DT
        stx PS_BUF+PB_DT+1
        lda turbo
        sta PS_BUF+PB_TURBO
        ldx #DNAME_LEN-1
        lda #' '
:       sta PS_BUF+PB_DNAME,x
        dex
        bpl :-
        lda #<PS_TXT
        sta ptr
        lda #>PS_TXT
        sta ptr+1
@line:  ldy #0
        lda (ptr),y
        beq @end
        ldx #0
        stx ps_wi
@w:     ldy #0
@c:     lda ps_w,x              ; the word...
        beq @eow
        cmp (ptr),y
        bne @nx
        inx
        iny
        bne @c
@eow:   lda (ptr),y             ; ...and a space
        cmp #' '
        bne @nx
:       iny
        lda (ptr),y
        cmp #' '
        beq :-
        sty ps_y
        lda ps_wi
        asl a
        tax
        jsr @go
        jmp @skip
@go:    lda ps_hand+1,x
        pha
        lda ps_hand,x
        pha
        rts
@nx:    lda ps_w,x              ; the next word
        beq :+
        inx
        bne @nx
:       inx
        inc ps_wi
        lda ps_wi
        cmp #PS_NW
        bcc @w
@skip:  ldy #0                  ; to the next line
:       lda (ptr),y
        beq @end
        iny
        beq @end
        cmp #$0D
        beq :+
        cmp #$0A
        bne :-
:       tya
        clc
        adc ptr
        sta ptr
        bcc @line
        inc ptr+1
        bne @line
@end:   lda ps_got
        cmp #3
        bne @no
        ldx #DISK_LEN-1         ; nav_r: the disk's name (nav_root)
:       lda PS_BUF+PB_DNAME,x
        sta PS_BUF+PB_NAVR,x
        dex
        bpl :-
        jsr ps_fsig
        clc
        rts
@no:    sec
        rts

; ps_fsig: the block's mark and sum
ps_fsig:
        ldx #3
:       lda ps_sig,x
        sta PS_BUF+PB_SIG,x
        dex
        bpl :-
        jsr ps_sum
        sta PS_BUF+PB_SUM
        rts

; the words' values: at (ptr),Y (ps_y); each ends at the line's end
pr_drive:
        lda (ptr),y
        cmp #'U'
        bne :+
        lda #UDRV
        bne @s
:       jsr ps_rnum
        bcs pr_r
@s:     sta PS_BUF+PB_DRV
        lda ps_got
        ora #1
        sta ps_got
pr_r:   rts
pr_disk:
        ldx #0
:       lda (ptr),y
        jsr ps_eolq
        beq :+
        sta PS_BUF+PB_DNAME,x
        iny
        inx
        cpx #DNAME_LEN
        bcc :-
:       lda ps_got
        ora #2
        sta ps_got
        rts
pr_path:
        ldx #0                  ; the level
@l:     lda (ptr),y
        cmp #'/'
        bne @end
        iny
        lda (ptr),y             ; ("/" alone: the top)
        jsr ps_eolq
        beq @end
        cpx #NLEV
        bcs @end
        txa
        asl a
        asl a
        asl a
        asl a
        sta ps_t
        lda #NAMEW
        sta ps_t+1
@c:     lda (ptr),y
        jsr ps_eolq
        beq @nx
        cmp #'/'
        beq @nx
        stx ps_x
        ldx ps_t
        sta PS_BUF+PB_NAVN,x
        inc ps_t
        ldx ps_x
        iny
        dec ps_t+1
        bne @c
@nx:    inx
        bne @l
@end:   stx PS_BUF+PB_NAVD
        rts
pr_folder:
        jsr ps_rnum
        bcs pr_r
        sta PS_BUF+PB_FF
        rts
pr_file:
        ldx #0
:       lda (ptr),y
        jsr ps_eolq
        beq :+
        sta PS_BUF+PB_NAME,x
        iny
        inx
        cpx #NAME_LEN
        bcc :-
:       stx PS_BUF+PB_NLEN
        rts
pr_r2:  rts
pr_index:
        jsr ps_rnum
        bcs pr_r2
        sta PS_BUF+PB_SEL
        rts
pr_top:
        jsr ps_rnum
        bcs pr_r2
        sta PS_BUF+PB_TOP
        rts
pr_view:
        lda (ptr),y
        ldx #1
        cmp #'S'
        beq :+
        dex
        cmp #'F'
        bne pr_r2
:       stx ps_wview
        rts
pr_turbo:
        lda (ptr),y             ; AUTO, ON, OFF
        ldx #1
        cmp #'A'
        beq @s
        cmp #'O'
        bne pr_r2
        iny
        lda (ptr),y
        ldx #2
        cmp #'N'
        beq @s
        ldx #0
        cmp #'F'
        bne pr_r2
@s:     stx PS_BUF+PB_TURBO
        rts

; ps_eolq: Z set when A ends the line (0, CR, LF)
ps_eolq:
        cmp #0
        beq :+
        cmp #$0D
        beq :+
        cmp #$0A
:       rts

; ps_rnum: A = the number (0-255) at (ptr),Y; carry set when none
ps_rnum:
        ldx #0
        stx ps_t
@l:     lda (ptr),y
        sec
        sbc #'0'
        cmp #10
        bcs @e
        sta ps_t+1
        lda ps_t                ; x 10, + the digit
        cmp #26
        bcs @bad
        asl a
        asl a
        adc ps_t
        asl a
        adc ps_t+1
        bcs @bad
        sta ps_t
        inx
        iny
        bne @l
@e:     txa
        beq @bad
        lda ps_t
        clc
        rts
@bad:   sec
        rts

ps_hand: .word pr_drive-1, pr_disk-1, pr_path-1, pr_folder-1, pr_file-1
        .word pr_index-1, pr_top-1, pr_view-1, pr_turbo-1
PS_NW = (* - ps_hand) / 2
ps_w:                           ; (in ps_hand's order)
pw_drive:  .byte "DRIVE", 0
pw_disk:   .byte "DISK", 0
pw_path:   .byte "PATH", 0
pw_folder: .byte "FOLDER", 0
pw_file:   .byte "FILE", 0
pw_index:  .byte "INDEX", 0
pw_top:    .byte "TOP", 0
pw_view:   .byte "VIEW", 0
pw_turbo:  .byte "TURBO", 0
pv_full:   .byte "FULL", 0
pv_short:  .byte "SHORT", 0
pv_off:    .byte "OFF", 0
pv_auto:   .byte "AUTO", 0
pv_on:     .byte "ON", 0
ps_tv:     .byte pv_off-ps_w, pv_auto-ps_w, pv_on-ps_w
ps_pow:    .byte 1, 10, 100
ps_wn:     .byte "//:MB64.CFG,S,W"
ps_wnn = * - ps_wn
ps_rn:     .byte "//:MB64.CFG,S,R"
ps_rnn = * - ps_rn
.else
; ps_wr: MB64.CFG written: the block, a PRG
ps_wr:  jsr ps_fnam
        lda #<PS_BUF
        sta ptr
        lda #>PS_BUF
        sta ptr+1
        lda #ptr
        ldx #<(PS_BUF+PB_LEN)
        ldy #>(PS_BUF+PB_LEN)
        jmp SAVE

; ps_dload: MB64.CFG loaded from Minibench's drive into the block; carry
; set when it is not one
ps_dload:
        lda drive
        pha
        lda mb_drive
        sta drive
        lda #0
        sta PS_BUF
        jsr CLALL
        jsr ps_fnam
        lda #0
        ldx #<PS_BUF
        ldy #>PS_BUF
        jsr LOAD
        lda #1
        sta cs_quiet
        jsr read_status         ; (quiet: a file not there, its LED)
        lda #0
        sta cs_quiet
        pla
        sta drive
        jmp ps_ok

ps_fnam: lda #ps_fnn
        ldx #<ps_fn
        ldy #>ps_fn
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0
        jmp SETLFS
ps_fn:     .byte "//:MB64.CFG"
ps_fnn = * - ps_fn
.endif

ps_sig:    .byte "MBS", PS_VER
ps_rname:  .byte "MB64.STATE"
PS_NL = * - ps_rname
        .endif
ps_cdr:    .byte "CD//"
        .if MB_PERSIST
ps_scr:    .byte "S//:MB64.CFG"
ps_scrn = * - ps_scr
        .endif

        .segment "BSS"
ps_on:    .res 1                ; 1: xdos64 and an REU: the block kept there
ps_dir:   .res 1                ; ps_xfer: 0 to the block, 1 from it
ps_i:     .res 1
ps_t:     .res 2
ps_x:     .res 1
ps_y:     .res 1
ps_wi:    .res 1
ps_got:   .res 1                ; ps_parse: 1 DRIVE, 2 DISK
ps_wview: .res 1                ; VIEW: 0 FULL, 1 SHORT, $FF none
ps_last:  .res 1                ; ps_sg's last
ps_cnt:   .res 1                ; frames to keeping it
ps_dt:    .res 2                ; MB64.CFG written (TIME+1, TIME; $FFFF not yet)
