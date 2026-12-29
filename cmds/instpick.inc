; ===========================================================================
; instpick.inc - INSTALLER's page for where from (docs/INSTALL.md, Where
; from): the drives, and on an Ultimate the folders of its storage (the DOS
; target 2: nothing is written yet) with their .d81 files. An image chosen
; is the source alone: it need not be mounted (s_sel 1, s_path; src 0, no
; drive); else the drive src.
;
;   p_disk    the page; it ends in p_where1
;   pk_list   the folder p_path: its folders and .d81 files at PK_AT, pk_n
;             of them, PK_E bytes each: the kind (0 a .d81, 8 to 15 that
;             drive, $10 a folder, $20 the mounted disk's image, its whole
;             path), the length, the name.
;             Carry set: no such folder. pk_more: on after the ones there
;   pk_ent    cp = entry A
;   pk_file   s_path = p_path/ and the entry at cp
; ===========================================================================

PK_AT  = $8000                  ; the list: past what INSTALL.INF takes in FBUF
PK_E   = 64
PK_MAX = 255
PK_LEN = PK_E-3                 ; a name at most
PK_ROW = 5
PK_ROWS = 17
PK_CLICK = $E0                  ; (a row clicked: + n)
        .assert PK_AT >= FBUF+(INF_END-INF), error, "the list and INSTALL.INF"
        .assert PK_AT+PK_E*PK_MAX <= FBUF_END, error, "the list: room"

        .pushseg
        .segment "HICODE"
p_disk: lda #<b_disk
        ldx #>b_disk
        jsr page
        lda #2
        sta where
@list:  lda #<t_wait
        ldx #>t_wait
        jsr status
        lda #0
        sta pk_n
        sta pk_sel
        ldx p_len
        bne :+
        jsr pk_drvs             ; the top: the drives first
        lda uci_kind
        beq @got
:       jsr pk_more
        bcc @got
        lda p_len               ; not there: the one above
        beq @got
        jsr pk_cut
        jmp @list
@got:   lda #0
        sta pk_top
        sta pk_arm
        lda #<t_pkhelp
        ldx #>t_pkhelp
        ldy pk_n
        bne :+
        lda #<t_pknone
        ldx #>t_pknone
:       ldy pk_n                ; (as many as there is room for)
        iny
        bne :+
        lda #<t_pkfull
        ldx #>t_pkfull
:       jsr status
@draw:  jsr pk_draw
@k:     jsr key
        cmp #KEY_DOWN
        beq @dn
        cmp #KEY_UP
        beq @up
        cmp #$87                ; F5, F3: a page
        beq @pgdn
        cmp #$86
        beq @pgup
        cmp #KEY_RETURN
        beq @op
        cmp #'O'
        bne :+
@op:    jmp @open
:
        cmp #'U'
        beq @above
        cmp #KEY_LEFT
        beq @above
        cmp #KEY_DEL
        beq @above
        cmp #'B'
        bne :+
        jmp @back
:
        cmp #PK_CLICK
        bcc :+
        cmp #PK_CLICK+PK_ROWS
        bcs :+
        sbc #PK_CLICK-1         ; (carry clear)
        clc
        adc pk_top
        cmp pk_n
        bcs @k
        cmp pk_sel              ; (clicked again in this list: opened)
        bne :+
        ldx pk_arm
        bne @op
:       sta pk_sel
        ldx #1
        stx pk_arm
        jmp @draw
:       jsr is_quit
        bcc @k
        jmp quit
@dn:    lda #1
        .byte $2C
@pgdn:  lda #PK_ROWS-1
        clc
        adc pk_sel
        cmp pk_n
        bcc @set
        lda pk_n
        beq @k
        sbc #1
@set:   sta pk_sel
        jmp @draw
@pgup:  lda pk_sel
        sbc #PK_ROWS-1          ; (carry set: equal)
        bcs @set
        lda #0
        beq @set
@up:    lda pk_sel
        beq @k0
        dec pk_sel
        jmp @draw
@k0:    jmp @k
@above: lda p_len               ; at the top: back
        beq @back
        jsr pk_cut
        jmp @list
@back:  jmp p_where1
@drv:   sta src                 ; a drive
        lda #0
        sta s_sel
        beq @back
@open:  lda pk_sel
        cmp pk_n
        bcs @k0
        jsr pk_ent
        ldy #0
        lda (cp),y
        beq @pf
        cmp #$10
        bcc @dr
        beq @pf
        jsr f_take              ; (the mounted disk's image)
        jmp @img
@dr:    ldx uci_kind            ; the Ultimate's own drive: its folder
        beq @drv
        cmp UCI_IEC_ID
        bne @drv
        jsr pk_iec
        bcc :+                  ; (not told: the folders are in the list)
        jmp @k
:       jmp @list
@pf:    jsr pk_file
        bcs @k0                 ; (too long a path)
        ldy #0
        lda (cp),y
        beq @img
        ldx s_plen              ; a folder: into it
        stx p_len
:       lda s_path-1,x
        sta p_path-1,x
        dex
        bne :-
        jmp @list
@img:   lda #1
        sta s_sel
        lda #0
        sta src
        jmp p_where1

; pk_drvs: the drives that are there, pk_sel the source
pk_drvs:
        lda #DRV_1ST
        sta dn
@l:     ldx dn
        lda d_kind-DRV_1ST,x
        beq @n
        cpx src
        bne :+
        lda pk_n
        sta pk_sel
:       lda pk_n
        jsr pk_ent
        inc pk_n
        ldy #0
        lda dn
        sta (cp),y
@n:     inc dn
        lda dn
        cmp #DRV_1ST+DRV_N
        bcc @l
        ldx f_len               ; and the image of the mounted disk
        beq @r
        cpx #PK_LEN+1
        bcs @r
        lda pk_n
        jsr pk_ent
        inc pk_n
        ldy #0
        lda #$20
        sta (cp),y
        iny
        lda f_len
        sta (cp),y
        ldx #0
:       iny
        lda f_path,x
        sta (cp),y
        inx
        cpx f_len
        bne :-
@r:     rts

; pk_iec: p_path = the folder the Ultimate's drive is in (GET_FATNAME of a
; name there, without its last part). Carry set: not told
        .pushseg
        .segment "CODE"
pk_iec: jsr u_slow
        ldx #5
:       lda pk_fat,x
        sta u_cb,x
        dex
        bpl :-
        ldy #6
        jsr u_send
        jsr u_fast
        bcs @r
        ldx uci_n
        beq @no
        cpx #U_PMAX
        bcs @r
        lda uci_buf
        cmp #'/'
        bne @no
:       dex                     ; its last "/"
        lda uci_buf,x
        cmp #'/'
        bne :-
        stx p_len
:       dex
        bmi @ok
        lda uci_buf,x
        sta p_path,x
        jmp :-
@ok:    clc
@r:     rts
@no:    sec
        rts
pk_fat: .byte $05, $22, 2, "X,P"
        .popseg

; pk_cut: p_path without its last part
pk_cut: ldx p_len
:       dex
        lda p_path,x
        cmp #'/'
        bne :-
        stx p_len
        rts

; pk_file: carry set: longer than U_PMAX
pk_file:
        ldx #0
:       cpx p_len
        beq :+
        lda p_path,x
        sta s_path,x
        inx
        bne :-
:       lda #'/'
        sta s_path,x
        inx
        ldy #1
        lda (cp),y
        sta pk_l
:       iny
        cpx #U_PMAX
        bcs @r
        lda (cp),y
        sta s_path,x
        inx
        dec pk_l
        bne :-
        stx s_plen
        clc
@r:     rts

pk_ent: pha                     ; PK_AT + 64 A
        and #3
        lsr a
        ror a
        ror a
        sta cp
        pla
        lsr a
        lsr a
        clc
        adc #>PK_AT
        sta cp+1
        rts

pk_list:
        lda #0
        sta pk_n
pk_more:
        jsr u_slow
        jsr @go
        jmp u_fast
@go:    lda #U_DOS              ; CHANGE_DIR, the path ("/": the top), $00
        sta u_cb
        lda #$11
        sta u_cb+1
        lda #'/'
        sta u_cb+2
        ldx #0
        ldy #3
        lda p_len
        beq @z
        dey
:       lda p_path,x
        sta u_cb+2,x
        inx
        iny
        cpx p_len
        bne :-
@z:     lda #0
        sta u_cb,y
        iny
        jsr u_send
        bcs @r
        jsr u_00
        bcs @r
        lda #$13                ; OPEN_DIR (not "00": nothing in it)
        jsr @cmd
        bcs @r
        jsr u_00
        bcs @end
        lda #$14                ; READ_DIR: an entry a part: its
        jsr @cmd                ;  attributes, its name
@e:     bcs @r
        lda uci_n
        beq @end
        jsr pk_add
        lda uci_more
        beq @end
        jsr uci_next
        jmp @e
@end:   clc
@r:     rts
@cmd:   sta u_cb+1
        ldy #2
        jmp u_send

; pk_add: uci_buf's entry into the list, when it is a folder or a .d81
pk_add: lda uci_buf
        and #$0E                ; (hidden, the system's, the volume's name)
        bne @r
        lda uci_buf+1
        cmp #'.'
        beq @r
        ldy uci_n
        dey
        beq @r
        cpy #PK_LEN+1
        bcs @r
        sty pk_l
        lda uci_buf
        and #$10
        bne @in
        cpy #5
        bcc @r
        ldx #3                  ; its last 4 letters
@x:     lda uci_buf,y
        jsr pk_up
        cmp pk_ext,x
        bne @r
        dey
        dex
        bpl @x
@in:    lda pk_n
        cmp #PK_MAX
        bcs @r
        jsr pk_ent
        ldy #0
        lda uci_buf
        and #$10
        sta (cp),y
        iny
        lda pk_l
        sta (cp),y
        ldx #1
:       iny
        lda uci_buf,x
        sta (cp),y
        inx
        dec pk_l
        bne :-
        inc pk_n
@r:     rts

; pk_up: a small letter as a capital
pk_up:  cmp #'a'
        bcc :+
        cmp #'z'+1
        bcs :+
        sbc #$1F                ; (carry clear: $20)
:       rts

; pk_draw: the folder's path, the list, the chosen one in its colour
pk_draw:
        lda pk_sel              ; pk_top: so that it is on the page
        cmp pk_top
        bcs :+
        sta pk_top
:       sec
        sbc pk_top
        cmp #PK_ROWS
        bcc :+
        sbc #PK_ROWS-1
        adc pk_top              ; (carry set: taken with the - 1)
        sbc #0
        sta pk_top
:       lda #3
        ldx #2
        ldy #COL_PAPER
        jsr row_col
        lda #3
        ldx #2
        jsr at
        lda #'/'
        ldx p_len
        beq @top
        txa                     ; (its last 35)
        sec
        sbc #35
        bcs :+
        lda #0
:       tax
@p:     lda p_path,x
        jsr pk_put
        inx
        cpx p_len
        bcc @p
        bcs @rows
@top:   jsr pk_put
@rows:  lda #0
        sta pk_r
@row:   ldy #COL_PAPER
        lda pk_r
        clc
        adc pk_top
        sta pk_i
        cmp pk_sel
        bne :+
        cmp pk_n
        bcs :+
        ldy #COL_SEL
:       lda pk_r
        clc
        adc #PK_ROW
        pha
        ldx #2
        jsr row_col
        pla
        ldx #3
        jsr at
        lda pk_i
        cmp pk_n
        bcs @n
        jsr pk_ent
        ldy #0
        lda (cp),y
        beq :+
        cmp #$10
        bcs :+
        jsr drv_text            ; (a drive)
        jmp @n
:       jsr pk_name
        ldy #0
        lda (cp),y
        beq @n
        lda pk_r                ; a folder: DIR, at the right
        clc
        adc #PK_ROW
        ldx #34
        jsr at
        ldy #0                  ; (the mounted disk's: FAST)
        lda (cp),y
        cmp #$20
        lda #<t_pkdir
        ldx #>t_pkdir
        bcc :+
        lda #<t_pkfast
        ldx #>t_pkfast
:       jsr puts
@n:     inc pk_r
        lda pk_r
        cmp #PK_ROWS
        bcs :+
        jmp @row
:       rts

; pk_name: the name at cp, 30 characters of it
pk_name:
        ldy #1
        lda (cp),y
        cmp #30
        bcc :+
        lda #30
:       sta pk_l
        iny
:       lda (cp),y
        sty pk_y
        jsr pk_put
        ldy pk_y
        iny
        dec pk_l
        bne :-
        rts
pk_put: stx pk_x
        jsr pk_up
        jsr putc
        ldx pk_x
        rts

; pk_click: A a row clicked on this page
pk_click:
        sec
        sbc #PK_ROW
        bcc @no
        cmp #PK_ROWS
        bcs @no
        adc #PK_CLICK
        sec
        rts
@no:    clc
        rts

; src_on, src_off: the source for INSTALL.INF: the drive's command channel,
; or the image opened
src_on: lda s_sel
        bne :+
        lda src
        ldx #LF_SRC
        jsr ch_open
        jmp stat_s
:       jsr s_try
        lda #0
        rol a
        eor #1
        sta s_on
        rts
src_off:
        lda s_sel
        bne :+
        ldx #LF_SRC
        jmp ch_close
:       lda #0
        sta s_on
        jmp s_end

b_disk:  .byte " ^OPEN ^UP ^BACK ^QUIT", 0
t_pkhelp: .byte "A DRIVE OR A .D81 TO INSTALL FROM", 0
t_pknone: .byte "NO FOLDERS, NO .D81 HERE", 0
t_pkdir: .byte "DIR", 0
t_pkfast: .byte "FAST", 0
t_pkfull: .byte "ONLY THE FIRST 255 ARE SHOWN", 0
pk_ext:  .byte ".D81"

        .segment "HIBSS"
s_sel:   .res 1                 ; 1: an image was chosen,
s_path:  .res U_PMAX+1          ;  its path; or the one found (s_find)
s_plen:  .res 1
p_path:  .res U_PMAX+1          ; the folder; no "/" at its end: the top 0
p_len:   .res 1
pk_n:    .res 1
pk_sel:  .res 1
pk_top:  .res 1
pk_arm:  .res 1                 ; 1: pk_sel by a click
pk_l:    .res 1
pk_r:    .res 1
pk_i:    .res 1
pk_x:    .res 1
pk_y:    .res 1
        .popseg
