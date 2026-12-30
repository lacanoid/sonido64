; ===========================================================================
; cardscore.inc - CARDS' lessons page and its scores (docs/CARDS.md, The
; scores): the .CRD files of the stack's drive in the directory's order,
; each with its stars and best score; CARDS.SAV beside them. In HICODE.
;
;   k_list    F5: the page (from a card, and at the start); no stack on the
;             drive: the file chooser
;   ls_key    its keys, ls_click its clicks (map_on and ls_on 1 meanwhile)
;   sv_go     go_card: A the card to be opened (kept): from the last card to
;             the first a new run; the time for the next answer from 0
;   sv_open   a stack was loaded: a new run
;   sv_tick   once a frame: the time to think counted (no script, no phrase)
;   sv_right  is_right, before the card's state changes: the points
;   sv_wrong  wrong_a: the row of right ones ends
;   sv_head   the points in the title's row
;   sv_end    the last card drawn: the score, the best, the stars; the file
;
; A question right the first time: 50, up to 50 more by the time (5 s
; free, then 1 less each 16 frames), 10 for each right one before it in a
; row (50 at most); right later: 10. Stars: 3 all right the first time, 2
; two thirds, 1 a third.
; CARDS.SAV (SEQ): "CSV", 1, how many, 3 zeros; 16 bytes a lesson: its name
; (12, zeros after), the best score (2), the stars, how many times to the end
; ===========================================================================

SV       = $C000                ; the file, as it is (EDITOR: FBLINE keeps it)
SV_N     = SV+4
SV_E     = SV+8
SV_EN    = 16                   ; an entry: the name,
SV_NL    = 12
SV_BEST  = 12                   ;  the best score, the stars, the times
SV_STAR  = 14
SV_PLAY  = 15
SV_MAX   = 42                   ; (the page's two columns; ls_at's 3 A: under 128)
LS_NM    = SV_E+SV_MAX*SV_EN    ; the page's names, SV_NL each
sv_nm    = LS_NM+SV_MAX*SV_NL   ; a name looked for
sv_v     = sv_nm+SV_NL
ls_n     = sv_v                 ; the page: how many, the one chosen, the
ls_s     = sv_v+1               ;  drive they were read from (0: none)
ls_drv   = sv_v+2
ls_i     = sv_v+3
ls_l     = sv_v+4               ; (ls_read)
ls_c     = sv_v+5
ls_on    = sv_v+6
sv_pts   = sv_v+7               ; this run: the points (2), the right ones in
sv_row   = sv_v+9               ;  a row, the time (16 frames each), 1 when
sv_qt    = sv_v+10              ;  it was counted
sv_run   = sv_v+11
sv_st    = sv_v+12              ; (sv_end) the stars, 1: a new best, 1: to be
sv_new   = sv_v+13              ;  written
sv_chg   = sv_v+14
sv_t     = sv_v+15
sv_k     = sv_v+16
dk_sp    = sv_v+17
dk_tb    = sv_v+18
ls_e     = sv_v+19              ; (ls_read) how much of CRD
hm_y     = sv_v+20             ; (homecd.inc)
ls_hm    = sv_v+21             ; 1: LESSONS was tried
sv_end_v = sv_v+22
        .assert SV_MAX <= 2*LS_ROWS && SV_MAX*3 < 128, error, "cardscore: too many lessons"
        .assert sv_end_v <= $CC00, error, "cardscore: past $CBFF"
LS_ROWS  = 21                   ; the page's rows, 2-22
SV_FREE  = 16                   ; 256 frames without a loss

sv_init:                        ; (the start: these are not in BSS)
        ldx #sv_end_v-sv_v-1
        lda #0
:       sta sv_v,x
        dex
        bpl :-
        rts

; dk_on, dk_off: a drive is used: silence, no sprites, 1 MHz; and after
dk_on:  jsr sound_off
        lda VIC_SPREN
        sta dk_sp
        lda SF_TURBO
        sta dk_tb
        lda #0
        sta VIC_SPREN
        sta SF_TURBO
        rts
dk_off: lda dk_tb
        sta SF_TURBO
        lda dk_sp
        sta VIC_SPREN
        lda #0
        sta quiet
        rts

; ---------------------------------------------------------------------------
; The page

k_home: ldx #7                  ; HOME: the stack HOME.CRD; there already:
:       lda fname,x             ;  its first card
        cmp txt_home,x
        bne ls_start
        dex
        bpl :-
        jmp k_first
ls_start:                       ; CARDS alone: HOME.CRD; not here: the page
        ldx #3
:       lda txt_home,x
        sta fname,x
        dex
        bpl :-
        ldx #4
        jsr ls_crd
        bcc ls_r
        jsr ls_home             ; an installed run64: its folder LESSONS
        bcc ls_start
        lda #0                  ; (the stack is still the one before)
        sta fname
k_list: lda ls_on               ; (there already: back to the card)
        and map_on
        jne ls_x
        jsr ls_get
        lda ls_n
        bne :+
        jmp k_open              ; (none here: the chooser)
:       jsr ls_next
        lda #1
        sta map_on
        sta ls_on
        jmp ls_draw
ls_r:   rts

; ls_home: the drive's directory to home's LESSONS (docs/INSTALL.md). Carry
; set: no home on it, no such folder, or there already
ls_home:
        lda HM_MARK
        cmp #HM_SET
        bne @no
        lda drive
        cmp HM_DRV
        bne @no
        lda ls_hm               ; (once)
        bne @no
        inc ls_hm
        jsr cd_home
        bcs @no
        lda #<txt_les
        ldx #>txt_les
        jmp cd_in
@no:    sec
        rts
        .pushseg
        .segment "CODE"         ; (HICODE is full)
command:
        ldx #$FF
:       inx
        lda cbuf,x
        bne :-
        txa
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        jsr cmd_open
        bcs :+
        jsr read_status
        php
        jsr cmd_close
        plp
:       rts
        .popseg
        .include "homecd.inc"
txt_les: .byte "LESSONS", 0
cbuf    = stbuf                 ; (the answer comes over the command)

; ls_get: the names and the scores read, when the drive is another one
ls_get: lda drive
        cmp ls_drv
        bne :+
        rts
:       sta ls_drv
        jsr dk_on
        lda #<txt_reading
        ldy #>txt_reading
        jsr msg
        jsr ls_read
        jsr sv_read
        jsr dk_off
        jmp msg_none

; ls_next: the first lesson never played to its end chosen
ls_next:
        ldx #0
@l:     stx ls_s
        cpx ls_n
        bcs @f
        txa
        jsr ls_name
        jsr sv_find
        ldx ls_s
        bcs @r                  ; (not in the file)
        inx
        bne @l
@f:     lda #0                  ; (every one: the first)
        sta ls_s
@r:     rts

; ls_read: the directory, *.CRD: the names without it
ls_read:
        lda #0
        sta ls_n
        sta ls_l
        lda #txt_dir_n
        ldx #<txt_dir
        ldy #>txt_dir
        jsr SETNAM
        lda #LF_FILE
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        jcs @end
        ldx #LF_FILE
        jsr CHKIN
        jcs @end
        jsr CHRIN               ; (the load address)
        jsr CHRIN
@line:  jsr CHRIN               ; the link, the blocks
        jsr CHRIN
        jsr READST
        jne @end
        jsr CHRIN
        jsr CHRIN
        lda ls_n                ; its place, blank
        cmp #SV_MAX
        bcs @end
        jsr ls_at
        ldy #SV_NL-1
        lda #0
:       sta (ip),y
        dey
        bpl :-
        sta ls_c
        sta ls_e
        lda #$FF                ; (before the quote)
        sta sv_k
@ch:    jsr CHRIN
        tax
        beq @eol
        jsr READST
        bne @end
        txa
        cmp #'"'
        bne :+
        inc sv_k                ; 0 in the name, 1 after it
        jmp @ch
:       ldy sv_k
        beq :+
        bmi @ch
        ldy ls_e                ; after the dot: CRD?
        cmp txt_crd+1,y
        bne @ch
        inc ls_e
        bne @ch
:       cmp #'.'
        bne :+
        inc sv_k
        jmp @ch
:       ldy ls_c
        cpy #SV_NL
        bcs @ch
        sta (ip),y
        inc ls_c
        bne @ch
@eol:   lda ls_l                ; (the first line: the disk's name)
        beq @nx
        lda ls_e                ; (.CRD only: a 1541 and 1581 give all for
        cmp #3                  ;  "*.CRD"; the last line: no name)
        bcc @nx
        ldy #3                  ; (HOME: no lesson)
:       lda (ip),y
        cmp txt_home,y
        bne :+
        dey
        bpl :-
        bmi @nx
:       inc ls_n
@nx:    inc ls_l
        jne @line
@end:   jsr CLRCHN
        lda #LF_FILE
        jmp CLOSE

; ls_at: ip = the page's name A; ls_name: it copied to sv_nm too
ls_at:  sta ip                  ; 12 A
        lda #0
        sta ip+1
        lda ip
        asl a
        adc ip                  ; (3 A: under 128)
        asl a
        asl a
        rol ip+1
        adc #<LS_NM
        sta ip
        lda ip+1
        adc #>LS_NM
        sta ip+1
        rts
ls_name:
        jsr ls_at
        ldy #SV_NL-1
:       lda (ip),y
        sta sv_nm,y
        dey
        bpl :-
        rts

; ls_place: X the lesson -> X its row, Y its column, carry set in the second
; half (more than LS_ROWS: two columns)
ls_place:
        ldy #3
        cpx #LS_ROWS
        bcc :+
        txa
        sbc #LS_ROWS
        tax
        ldy #22
:       inx
        inx
        rts

ls_draw:
        jsr clear_rows
        ldx #HEAD_ROW
        ldy #1
        jsr at
        lda #COL_SEL
        sta pcol
        lda #<txt_list
        ldy #>txt_list
        jsr puts
        jsr sv_total
        ldx #0
@l:     stx ls_i
        cpx ls_n
        bcs @r
        jsr ls_place
        jsr at
        lda #COL_PAPER
        ldx ls_i
        cpx ls_s
        bne :+
        lda #COL_SEL
:       sta pcol
        txa
        jsr ls_name
        ldx #0
@c:     lda sv_nm,x
        beq :+
        jsr scr_rev
        .byte $2C
:       lda #CH_BLOCK
        jsr putc
        inx
        cpx #SV_NL
        bcc @c
        jsr sv_find
        bcc :+
        lda #0                  ; never played: no stars
        jsr stars
        jmp @nx
:       ldy #SV_STAR
        lda (cp),y
        jsr stars
        lda ls_n                ; one column: the score too
        cmp #LS_ROWS+1
        bcs @nx
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldy #SV_BEST
        jsr put_at
@nx:    ldx ls_i
        inx
        bne @l
@r:     lda #<txt_lhint
        ldy #>txt_lhint
        jmp msg

; stars: a space, then three, A of them lit
stars:  sta sv_t
        lda #CH_BLOCK
        jsr putc
stars_3:
        ldx #3
@s:     lda #COL_ON
        sta pcol
        lda #CH_STAR
        dec sv_t
        bpl :+
        lda #COL_PAPER
        sta pcol
        lda #CH_DOT
:       jsr putc
        dex
        bne @s
        rts

; put_at: the number at (cp),Y
put_at: lda (cp),y
        sta num
        iny
        lda (cp),y
        sta num+1
        lda #0
        jmp put_num

; tx_stars: it_text's {STARS:NAME}: the name at (ip), tx_y to its 5
tx_stars:
        ldx #SV_NL-1
        lda #0
:       sta sv_nm,x
        dex
        bpl :-
        ldx #0
:       inc tx_y
        ldy tx_y
        lda (ip),y
        cmp #5
        beq :+
        sta sv_nm,x
        inx
        bne :-
:       lda cp                  ; (the card's)
        pha
        lda cp+1
        pha
        jsr sv_find
        lda #0
        bcs :+
        ldy #SV_STAR
        lda (cp),y
:       sta sv_t
        jsr stars_3
        beq tx_x                ; (always)
tx_total:
        lda cp
        pha
        lda cp+1
        pha
        jsr sv_level
tx_x:   pla
        sta cp+1
        pla
        sta cp
        lda tx_col
        sta pcol
        rts

; op_open: OPEN NAME, op_list: LIST
op_open:
        ldx #0
:       stx sv_k
        jsr sc_byte
        ldx sv_k
        sta fname,x
        inx
        cmp #0
        bne :-
        dex
        jmp ls_crd
op_list: jsr k_list             ; (no more of this script)
        lda #0
        sta sc_on
        rts

; sv_total: the best scores together and what that makes you, in the title's
; row
sv_total:
        ldy #20
        jsr at
        lda #COL_ON
        sta pcol
        lda #<txt_total
        ldy #>txt_total
        jsr puts
sv_level:                       ; (it_text's {TOTAL})
        lda #0
        sta num
        sta num+1
        jsr sv_first
        ldx SV_N
        beq @p
@l:     ldy #SV_BEST
        clc
        lda (cp),y
        adc num
        sta num
        iny
        lda (cp),y
        adc num+1
        sta num+1
        jsr sv_step
        dex
        bne @l
@p:     ldx #0                  ; 256s: the first it is under
:       lda num+1
        cmp lv_max,x
        bcc :+
        inx
        bne :-
:       stx sv_t
        lda #0
        jsr put_num
        lda #CH_BLOCK
        jsr putc
        ldx sv_t
        lda lv_lo,x
        ldy lv_hi,x
        jmp puts

; the page's keys
ls_key: cmp #KEY_RETURN
        beq @go
        cmp #KEY_DOWN
        beq @dn
        cmp #KEY_UP
        beq @up
        cmp #KEY_RIGHT
        beq @rt
        cmp #KEY_LEFT
        beq @lf
        cmp #KEY_HOME
        beq @hm
        cmp #KEY_CBM_O
        beq @op
        cmp #KEY_CLOSE
        beq @q
        cmp #KEY_CBM_Q
        beq @q
        cmp #KEY_F5
        beq ls_x
        cmp #KEY_STOP
        beq ls_x
        rts
@q:     jmp quit
@op:    jmp k_open
@go:    lda ls_s
        jmp ls_run
@hm:    ldx #0
        beq @set
@dn:    ldx ls_s
        inx
        bne @set
@up:    ldx ls_s
        dex
        jmp @set
@rt:    lda ls_s
        clc
        adc #LS_ROWS
        tax
        bne @set
@lf:    lda ls_s
        sec
        sbc #LS_ROWS
        tax
@set:   cpx ls_n
        bcs @r
        stx ls_s
        jmp ls_draw
@r:     rts
ls_x:   lda have                ; closed: the card (none: the end)
        beq @q2
        lda #0
        sta map_on
        jsr msg_none
        jmp draw_card
@q2:    jmp quit

; ls_run: the lesson A opened
ls_run: ldx #0
        stx map_on
        sta ls_s
        jsr ls_name
        ldx #0
:       lda sv_nm,x
        beq :+
        sta fname,x
        inx
        cpx #SV_NL
        bcc :-
:
ls_crd: ldy #0                  ; fname, X its length: .CRD after it, opened
:       lda txt_crd,y
        sta fname,x
        inx
        iny
        cpy #4
        bcc :-
        stx flen
        jmp stk_open

ls_click:
        ldx #0
@c:     stx ls_i
        cpx ls_n
        bcs @r
        jsr ls_place
        cpx mc_row
        bne @n
        lda ls_n
        cmp #LS_ROWS+1
        bcc @go
        lda mc_col              ; (two columns: this one's half?)
        cmp #21
        lda #0
        rol a
        cpy #22
        bne :+
        eor #1
:       lsr a
        bcc @go
@n:     ldx ls_i
        inx
        bne @c
@r:     rts
@go:    lda ls_i
        jmp ls_run

; ---------------------------------------------------------------------------
; The file

sv_first:
        lda #<SV_E
        sta cp
        lda #>SV_E
        sta cp+1
        rts
sv_step:
        clc
        lda cp
        adc #SV_EN
        sta cp
        bcc :+
        inc cp+1
:       rts

; sv_find: cp = the entry of sv_nm; carry set: none (cp after the last)
sv_find:
        jsr sv_first
        ldx SV_N
        beq @no
@e:     ldy #SV_NL-1
:       lda (cp),y
        cmp sv_nm,y
        bne @nx
        dey
        bpl :-
        clc
        rts
@nx:    jsr sv_step
        dex
        bne @e
@no:    sec
        rts

; sv_io: SV to SV+7 (carry clear), or its entries, SV_N of them, through
; sv_byte's KERNAL call: cp the byte, sv_t how many of 8 bytes
sv_name:
        jsr SETNAM
        lda #LF_FILE
        ldx drive
        tay
        jsr SETLFS
        jmp OPEN

sv_read:
        ldx #7                  ; none yet
:       lda sv_sig,x
        sta SV,x
        dex
        bpl :-
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcs @r
        lda #txt_sr_n
        ldx #<txt_sr
        ldy #>txt_sr
        jsr sv_name
        bcs @c
        jsr read_status         ; (62: none)
        bcs @c
        ldx #LF_FILE
        jsr CHKIN
        bcs @c
        ldx #0                  ; its head
:       stx st_y
        jsr CHRIN
        ldx st_y
        sta head,x
        inx
        cpx #8
        bcc :-
        ldx #3
:       lda head,x
        cmp sv_sig,x
        bne @c
        dex
        bpl :-
        lda head+4
        beq @c
        cmp #SV_MAX+1
        bcs @c
        sta sv_k
        jsr sv_first
@e:     ldy #0
:       sty st_y
        jsr CHRIN
        ldy st_y
        sta (cp),y
        iny
        cpy #SV_EN
        bcc :-
        jsr READST              ; (cut short: what was whole)
        and #$BF
        bne @c
        inc SV_N
        jsr sv_step
        dec sv_k
        bne @e
@c:     jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp cmd_close
@r:     rts

; sv_write: the file made again; carry set: not (stbuf the drive's words)
sv_write:
        lda #txt_ss_n           ; scratched
        ldx #<txt_ss
        ldy #>txt_ss
        jsr SETNAM
        jsr cmd_open
        bcs @r
        jsr read_status
        bcs @c
        lda #txt_sw_n
        ldx #<txt_sw
        ldy #>txt_sw
        jsr sv_name
        bcs @c
        jsr read_status
        bcs @c
        ldx #LF_FILE
        jsr CHKOUT
        lda #<SV
        sta cp
        lda #>SV
        sta cp+1
        lda #0                  ; the head, then the entries: 8 bytes each
        sta sv_t
        lda SV_N
        asl a
        tax
        inx
        stx sv_k
@h:     ldy #0
:       lda (cp),y
        jsr CHROUT
        iny
        cpy #8
        bcc :-
        lda cp
        adc #7                  ; (carry set)
        sta cp
        bcc :+
        inc cp+1
:       dec sv_k
        bne @h
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
@c:     php
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        plp
@r:     rts

; ---------------------------------------------------------------------------
; The points

sv_open:                        ; a stack loaded: a new run; one without
        lda #0                  ;  questions (HOME) may show the scores
        jsr sv_clr
        lda STK+H_QUEST
        bne sv_gr
        jmp ls_get
sv_go:  ldx #0
        stx sv_qt
        cmp #0
        bne sv_gr
        ldx cur                 ; from the last card to the first: again
        inx
        cpx STK+H_CARDS
        bne sv_gr
        ldx #MAX_CARDS-1
:       lda ct_st,x
        and #CS_SEEN
        sta ct_st,x
        dex
        bpl :-
        lda #0
sv_clr: sta sv_pts
        sta sv_pts+1
        sta sv_row
        sta sv_run
sv_gr:  rts

sv_tick:
        lda sc_on
        ora sq_on
        ora mo_on
        ora map_on
        bne @r
        lda frame
        and #15
        bne @r
        inc sv_qt
        bne @r
        dec sv_qt
@r:     rts

; sv_q: carry clear: a question, not answered right yet (A its state)
sv_q:   ldx cur
        jsr card_at
        ldy #C_FLAGS
        lda (cp),y
        lsr a
        bcc @no
        ldx cur
        lda ct_st,x
        and #CS_RIGHT
        bne @no
        lda ct_st,x
        clc
        rts
@no:    sec
        rts

sv_wrong:
        jsr sv_q
        bcs :+
        lda #0
        sta sv_row
:       rts

; sv_right: the points for the card cur
sv_right:
        jsr sv_q
        bcc :+
        rts
:
        and #CS_WRONG
        beq :+
        lda #10
        bne @add
:       lda sv_row              ; 10 for each before it, 5 at most
        cmp #5
        bcc :+
        lda #5
:       asl a
        sta sv_t
        asl a
        asl a
        adc sv_t
        sta sv_t
        inc sv_row
        lda sv_qt               ; the time
        sec
        sbc #SV_FREE
        bcs :+
        lda #0
:       cmp #50
        bcc :+
        lda #50
:       eor #$FF                ; 100 - it
        sec
        adc #100
        clc
        adc sv_t
@add:   clc
        adc sv_pts
        sta sv_pts
        bcc sv_head
        inc sv_pts+1
sv_head:                        ; the points, before "3 OF 18"
        lda sv_pts
        ora sv_pts+1
        beq @r
        ldx #HEAD_ROW
        ldy #26
        jsr at
        lda #COL_ON
        sta pcol
        jsr put_pts
@r:     rts
put_pts:
        lda sv_pts
        sta num
        lda sv_pts+1
        sta num+1
        lda #0
        jmp put_num

; sv_end: the card drawn is the last one (else nothing), and there are
; questions: this run's score, the best one; the file when one changed
sv_end: jsr sv_head
        ldx cur
        inx
        cpx STK+H_CARDS
        bne @r
        lda sv_pts
        ora sv_pts+1
        bne :+
@r:     rts
:       jsr ls_get              ; (the file read, the first time)
        jsr sv_stack            ; sv_nm: this stack
        jsr sv_find
        bcc @have
        lda SV_N
        cmp #SV_MAX
        bcs @r
        inc SV_N                ; a new one
        ldy #SV_NL-1
:       lda sv_nm,y
        sta (cp),y
        dey
        bpl :-
        ldy #SV_EN-1
        lda #0
:       sta (cp),y
        dey
        cpy #SV_NL
        bcs :-
@have:  lda #0
        sta sv_new
        sta sv_chg
        lda sv_run              ; once a run: played
        bne :+
        inc sv_run
        inc sv_chg
        ldy #SV_PLAY
        lda (cp),y
        cmp #$FF
        beq :+
        adc #1
        sta (cp),y
:       lda cp                  ; (count and the words change cp)
        pha
        lda cp+1
        pha
        jsr count               ; the stars: right the first time, of all
        sta sv_t
        ldx #3
        cmp STK+H_QUEST
        bcs @st
        dex
        asl a                   ; 3 R >= 2 Q; 3 R >= Q
        adc sv_t
        sta sv_t
        lda STK+H_QUEST
        asl a
        cmp sv_t
        beq @st
        bcc @st
        dex
        lda sv_t
        cmp STK+H_QUEST
        bcs @st
        dex
@st:    stx sv_st
        pla
        sta cp+1
        pla
        sta cp
        ldy #SV_STAR
        lda (cp),y
        cmp sv_st
        bcs :+
        lda sv_st
        sta (cp),y
        inc sv_chg
:       ldy #SV_BEST            ; better than the best?
        lda (cp),y
        cmp sv_pts
        iny
        lda (cp),y
        sbc sv_pts+1
        bcs :+
        lda sv_pts+1
        sta (cp),y
        dey
        lda sv_pts
        sta (cp),y
        inc sv_new
        inc sv_chg
:       ldx #C_ROW              ; "SCORE 640  BEST 720  **.  NEW BEST"
        ldy #3
        jsr at
        lda #COL_ON
        sta pcol
        lda cp
        pha
        lda cp+1
        pha
        lda #<txt_score
        ldy #>txt_score
        jsr puts
        jsr put_pts
        lda #COL_PAPER
        sta pcol
        lda #<txt_best
        ldy #>txt_best
        jsr puts
        pla
        sta cp+1
        pla
        sta cp
        ldy #SV_BEST
        jsr put_at
        lda #CH_BLOCK
        jsr putc
        lda sv_st
        jsr stars
        lda sv_new
        beq :+
        lda #COL_SEL
        sta pcol
        lda #<txt_newb
        ldy #>txt_newb
        jsr puts
:       lda sv_chg
        beq @r2
        jsr dk_on
        lda #<txt_keep
        ldy #>txt_keep
        jsr msg
        jsr sv_write
        php
        jsr dk_off
        plp
        bcs :+
        jmp msg_none
:       lda #<txt_nokeep
        ldy #>txt_nokeep
        jsr msg_drv
@r2:    rts

; sv_stack: sv_nm = the stack's name, from fname: after a colon, to its dot
sv_stack:
        ldx #SV_NL-1
        lda #0
:       sta sv_nm,x
        dex
        bpl :-
        tay
        tax
@l:     cpy flen
        bcs @r
        lda fname,y
        iny
        cmp #'.'
        beq @r
        cmp #':'
        bne :+
        ldx #0
        beq @l
:       cpx #SV_NL
        bcs @l
        sta sv_nm,x
        inx
        bne @l
@r:     rts

        .segment "RODATA"
sv_sig:      .byte "CSV", 1, 0, 0, 0, 0
txt_dir:     .byte "$0:*.CRD"
txt_dir_n = * - txt_dir
txt_ss:      .byte "S0:CARDS.SAV"
txt_ss_n = * - txt_ss
txt_sr:      .byte "0:CARDS.SAV,S,R"
txt_sr_n = * - txt_sr
txt_sw:      .byte "0:CARDS.SAV,S,W"
txt_sw_n = * - txt_sw
txt_home:    .byte "HOME.CRD"
txt_list:    fcode " THE LESSONS "
             .byte 0
txt_total:   fcode "TOTAL "
             .byte 0
txt_lhint:   fcode "RETURN opens it, C= O another disk"
             .byte 0
txt_score:   fcode "SCORE "
             .byte 0
txt_best:    fcode "  BEST "
             .byte 0
txt_newb:    fcode "  NEW BEST"
             .byte 0
txt_keep:    fcode "KEEPING THE SCORE"
             .byte 0
txt_nokeep:  fcode "SCORE NOT KEPT: "
             .byte 0
; what the total makes you: under 256 x
lv_max:      .byte 2, 6, 12, 24, 48, 255
lv_lo:       .byte <lv0, <lv1, <lv2, <lv3, <lv4, <lv5
lv_hi:       .byte >lv0, >lv1, >lv2, >lv3, >lv4, >lv5
lv0:         fcode "LISTENER"
             .byte 0
lv1:         fcode "SINGER"
             .byte 0
lv2:         fcode "PLAYER"
             .byte 0
lv3:         fcode "MUSICIAN"
             .byte 0
lv4:         fcode "COMPOSER"
             .byte 0
lv5:         fcode "MAESTRO"
             .byte 0
        .segment "HICODE"
