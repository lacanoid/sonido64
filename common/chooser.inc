; ===========================================================================
; chooser.inc - a file chooser: a small Minibench, in the program's skin
; (docs/GUI.md, Choosing a file)
;
; chooser: the directory of drive ch_drive as a list; the user chooses a
; file. Directories and disk images (sd2iec, CMD) are gone into with
; "CD:NAME", the parent with "CD" + left arrow; drives 8-11 with the keys
; 8 9 0 1. At the end the drive's directory is put back where it was, and
; the file is given as a path from there (sd2iec / CMD syntax):
; ch_out/ch_olen = NAME or /DIR/SUB/:NAME (a left arrow for a parent), and
; ch_drive its drive. Carry set: cancelled (RUN/STOP), or no drive
; (ch_nodrv = 1).
;
; Needs: sys.inc; four zero-page pointers ch_p, ch_q, ch_t, ch_c and the
; title, ch_t_title ($00 at the end; to column 35), from
; the program; the screen at $0400. Keys as Minibench's.
;
; The skin (docs/GUI.md, Choosing a file): the program's font, glyphs and
; colours, chosen by GLYPHS_FONT as the program sets it (glyphs.inc, or
; font.inc, included before). The chooser draws with the glyph names
; (CH_CLOSE, CH_UP, CH_SB_THUMB, CH_STRIPES, ...) and the colour names
; (theme.inc) only, and its text in the codes both fonts share (chars14_mac
; keeps the ROM's reversed codes for text: fcode gives the same). So it
; runs in the program's own font, no switch:
;   GLYPHS_FONT 0, chars14_mac: the title bar as the program's (stripes on
;     the paper, the close box), the papers as everywhere;
;   1 or 2, a ROM font: the title bar in COL_TITLE_ROM, the close box in
;     COL_CLOSE (the ROM has no stripes).
;
; The mouse (1351, port 1), as in Minibench: click a file to choose it,
; click it again soon (a double click) to open it; the scroll bar at the
; right scrolls (arrows, track, thumb); the keys on the bottom line can be clicked. It needs ports.inc
; and theme.inc included before, and glyphs.inc (the skin), with SCREEN, SPR_DATA (64 bytes for the
; pointer) and pc_t, pc_w (a byte each). While the chooser runs it has
; its own raster IRQ (then the one there was), to read the mouse once a
; frame after the keyboard scan (PORTS_IRQ: mouse_frame from that IRQ);
; it puts back the IRQ and the sprite. With PORTS_KEYS (ports.inc; needs
; PORTS_IRQ) the clicks, the double click and the wheel come as events
; through the keyboard buffer (mk_start while it runs, mk_stop at its end:
; a program using them itself starts them again), each once, in the order
; they came with the keys, the cell they were on with them (mk_pos).
;
; Where it goes: its code where it is included; its variables in BSS, or
; with CH_SEGS in the segment CHBSS, or with CH_VARS = an address laid
; over memory there (KLING: its file buffer, idle while choosing).
; CH_MAX (entries kept) may be set smaller before. With CH_STAY a file
; chosen leaves the drive in its directory, and ch_out is its name alone
; (txed64 and KLING: a save goes back where the file came from);
; CH_STAYV = a byte's address: the same while that byte is not 0.
; With CH_KEEP it opens again where it was: on the same drive the same
; grouped folder and entry (the drive's own directory is CH_STAY's); with
; CH_KEEPC a cancel leaves the drive in the directory browsed too (a
; player; not a program that saves where its file came from).
; With CH_MASK the program's ch_mask is called for each entry read (ch_n,
; its name at ch_p): carry set hides it (CHOOSE's /M). With CH_FDIR the
; directory comes through the file API (docs/FILEAPI.md: fdir.inc's
; records, fcall.inc and fstub.inc included before; txed64, CHOOSE,
; KLANG); CH_FFIND: fc_find before each read (no call of the program's).
;
; Its look is Minibench's (theme.inc, docs/GUI.md): the colour RAM as the
; paper (white, cyan for the chosen file, light grey bars), the ink black
; (text reversed in the ROM fonts); the border and background colours are
; put back.
; ===========================================================================

.ifdef CH_STAY
CH_NAMEONLY = 1                 ; the answer never a path
.endif
.ifndef CH_QUIET
CH_QUIET  = 16                  ; after a reading: frames with no key held
.endif                          ;  before RETURN counts again
.ifndef CH_MAX
CH_MAX    = 144                 ; entries kept
.endif
CH_ROWS   = 21                  ; list rows (2-22)
CH_DEPTH  = 8                   ; directories deep
CH_TRACK  = CH_ROWS-2           ; the scroll bar's track (rows 3-21)
CH_SB_DELAY = 20                ; frames before a held arrow repeats
CH_SB_REP = 3                   ; then a step every 3 frames
CH_SCREEN = $0400
CH_COLRAM = $D800
.ifndef CH_DCLICK
CH_DCLICK = 25                  ; a double click: frames
.endif
CH_VIC_CTRL1 = $D011
CH_VIC_RASTER = $D012
CH_VIC_IRR = $D019
CH_VIC_IMR = $D01A
CH_CIA1_ICR = $DC0D
CH_CIA1_PRA = $DC00
CH_VIC_BORDER = $D020
CH_VIC_BG = $D021
.ifndef GLYPHS_FONT
  .error "chooser.inc: glyphs.inc (or font.inc) first: the skin"
.endif
CH_SKIN14 = (GLYPHS_FONT = 0)   ; the skin: chars14_mac's, else the ROM's
CH_SP     = $A0                 ; a space: paper (reversed in the ROM fonts)

chooser:
        lda #0
        sta ch_depth
.ifndef CH_NOFAKE
        sta ch_ff
.endif
        sta ch_nodrv
        lda #1                  ; no cursor
        sta BLNSW
        jsr ch_there
        bcc :+
        lda #<ch_t_nodrv
        ldy #>ch_t_nodrv
        jsr ch_msg_now
        inc ch_nodrv            ; (for the caller)
        sec
        rts
:
.ifdef PORTS_KEYS
        lda #0                  ; (no events before mk_start: the BSS's)
        sta mk_on
.endif
        jsr ch_irq_on
        jsr mouse_init
.ifdef PORTS_KEYS
        jsr mk_start
.endif
        lda #0
        sta mouse_on
        sta ch_mbprev
        sta ch_sbm
        sta ch_chg
        lda #1
        sta ch_follow
.ifdef CH_KEEP
        ldx ch_kdrv             ; where it was, on the same drive
        cpx ch_drive
        bne ch_reloop
.ifndef CH_NOFAKE
        lda ch_kff
        beq @top
        sta ch_ff
        jsr ch_readf
        lda ch_n                ; (another disk: no such folder)
        bne @sel
.endif
@top:   jsr ch_read
@sel:   lda ch_ksel
        cmp ch_n
        bcs ch_loop
        sta ch_sel
        bcc ch_loop             ; (always)
.endif
ch_reloop:                      ; (the directory read, then the loop)
        jsr ch_read
ch_loop:
        jsr ch_draw
@poll:  lda ch_frame            ; once a frame: the mouse
        cmp ch_last
        beq @key
        sta ch_last
        ldx ch_quiet            ; just read: until no key was held for
        beq @qd                 ;  CH_QUIET frames
        dex
        lda SFDX                ; (a key: not $40)
        eor #$40
        beq :+
        ldx #CH_QUIET
:       stx ch_quiet
@qd:
.ifdef PORTS_IRQ
        jsr mouse_get           ; (ch_irq read it, moved the pointer)
.else
        lda #$7F                ; port 1's POT lines, then two of the
        sta CH_CIA1_PRA         ;  SID's measures (512 cycles each) after
        ldx #17                 ;  the keyboard scan: 17 raster lines,
:       lda CH_VIC_RASTER       ;  as long in a U64's turbo mode (a
:       cmp CH_VIC_RASTER       ;  counted loop was too short there:
        beq :-                  ;  the pointer jumped)
        dex
        bne :--
        jsr read_ports
.endif
.ifdef PORTS_KEYS
        lda #0                  ; (no event: the frame's part)
        sta ch_ev
.endif
        jsr ch_mouse            ; A: a key it stands for, or 0
        beq @key
        cmp #$FE                ; (the scroll bar moved the list: drawn
        bne @do                 ; as it is, the choice not followed)
        jmp ch_loop
@key:   jsr GETIN
        beq @poll
.ifdef PORTS_KEYS
        cmp #MK_LDOWN           ; a mouse event: the key it stands for
        bcc @do
        cmp #MK_LAST+1
        bcs @do
        sta ch_ev
        jsr ch_mouse
        beq @poll
        cmp #$FE
        bne @do
        jmp ch_loop
.endif
@do:    cmp #$0D                ; RETURN right after a reading: the one
        bne @do1                ;  that opened the folder, still held and
        ldx ch_quiet            ;  repeated; it would open the first file
        bne @poll               ;  here (0.85)
@do1:   ldx #ch_nkeys-1
:       cmp ch_keys,x
        beq :+
        dex
        bpl :-
        jmp ch_loop             ; (not one of ours: the 1351's button
:       ldy #1                  ; can read as a key, and must not bring
        sty ch_follow           ; the list back to the choice after the
        cmp #$FF                ; scroll bar moved it) one of ours: the
                                ; list follows the choice; the
        beq :+                  ; next click is a first one (not after
        ldy #0                  ; $FF, a click: a second may follow)
        sty ch_cok
:       txa                     ; to the action: it ends with jmp ch_loop,
        asl a                   ; or returns from chooser with RTS
        tax
        lda ch_acts+1,x
        pha
        lda ch_acts,x
        pha
        rts

ch_keys: .byte $11, $91, $1D, $9D, $86, $87, $13, $0D, $14, $5F
        .byte '8', '9', '0', '1', $03, $FF
ch_nkeys = * - ch_keys
ch_acts: .word ch_down-1, ch_up-1, ch_into-1, ch_parent-1, ch_pgup-1
        .word ch_pgdn-1, ch_home-1, ch_return-1, ch_parent-1, ch_parent-1
        .word ch_d8-1, ch_d9-1, ch_d10-1, ch_d11-1, ch_cancel-1, ch_loop-1
                                ; ($FF: the mouse chose another: draw)

; ch_into: CRSR right: a folder, a fake folder or a disk image gone into
; (as RETURN), as the Ultimate's menu (the user, 2026-12-18); a file:
; nothing. CRSR left: the parent (ch_parent). Pages: F1/F7
ch_into: lda ch_n
        beq @no
        jsr ch_enterable        ; (a fake folder: DIR too)
        bcs @no
        jmp ch_return
@no:    jmp ch_loop

ch_down: ldx ch_sel
        inx
        txa
        cpx ch_n
        bcc ch_ss
        bcs ch_lp
ch_up:  lda ch_sel
        beq ch_lp
        dec ch_sel
ch_lp:  jmp ch_loop
ch_pgdn: lda ch_n
        beq ch_ss
        lda ch_sel
        clc
        adc #CH_ROWS
        bcs :+
        cmp ch_n
        bcc ch_ss
:       ldx ch_n
        dex
        txa
        bcs ch_ss               ; (always)
ch_pgup: lda ch_sel
        sec
        sbc #CH_ROWS
        bcs ch_ss
ch_home: lda #0
ch_ss:  sta ch_sel
        jmp ch_loop

ch_d8:  lda #8
        .byte $2C
ch_d9:  lda #9
        .byte $2C
ch_d10: lda #10
        .byte $2C
ch_d11: lda #11
        pha
        jsr ch_restore          ; this drive's directory back first
        pla
        sta ch_drive
        lda #0
        sta ch_n
        sta ch_hlen
        jsr ch_there
        bcs :+
        jmp ch_reloop
:       lda #<ch_t_nodrv
        ldy #>ch_t_nodrv
        jmp ch_say

ch_cancel:
.ifndef CH_KEEPC
        jsr ch_restore
.endif
        jsr ch_irq_off
        sec
        rts

; RETURN: a directory or an image is gone into; a file is the answer
ch_return:
        lda ch_n
        bne :+
        jmp ch_loop
:       lda ch_sel              ; "." stays, ".." is the parent (VICE)
        jsr ch_name_at
        ldy #0
        lda (ch_p),y
        cmp #'.'
        bne @go
        lda ch_len
        cmp #1
        bne :+
        jmp ch_loop
:       cmp #2
        bne @go
        iny
        lda (ch_p),y
        cmp #'.'
        bne @go
        jmp ch_parent
@go:
.ifndef CH_NOFAKE
        ldx ch_sel              ; a fake folder: its files (the list
        lda ch_elen,x           ;  read again); ch_ff: the how-manyth
        bpl @real
        ldy #0
:       lda ch_elen,x
        bpl :+
        iny
:       dex
        bpl :--
        sty ch_ff
        jsr ch_readf
        jmp ch_loop
@real:
.endif
        jsr ch_enterable
        bcs @file
        ldx ch_depth            ; going down: back where it came up from?
        beq @push
        dex
        lda ch_kind,x
        beq @push               ; (0: went down)
        jsr ch_same
        bne @push
        dec ch_depth            ; yes: that step is undone
        jsr ch_cd_sel
        bcc @read
        inc ch_depth
        jmp ch_loop
@push:  ldx ch_depth
        cpx #CH_DEPTH
        bcs @deep
        lda #0
        sta ch_kind,x
        jsr ch_store            ; the name, to come back up past it
        inc ch_depth
        jsr ch_cd_sel
        bcc @read
        dec ch_depth            ; (did not go in)
        jmp ch_loop
@read:  jmp ch_reloop
@deep:  lda #<ch_t_deep
        ldy #>ch_t_deep
        jmp ch_say
@file:
.ifdef CH_STAY
        lda #0                  ; CH_STAY: the drive stays in the file's
        sta ch_depth            ; directory, the answer is its name
.endif
.ifdef CH_STAYV
        lda CH_STAYV            ; the same when the byte CH_STAYV is not 0
        beq :+                  ;  (CHOOSE's /S)
        lda #0
        sta ch_depth
:
.endif
        jsr ch_result           ; the answer, from where it started
.ifndef CH_NAMEONLY
        jsr ch_restore
.endif
        jsr ch_irq_off
        clc
        rts

; DEL, left arrow: the parent
ch_parent:
.ifndef CH_NOFAKE
        lda ch_ff               ; in a fake folder: back to the list
        bne @read
.endif
        ldx ch_depth
        beq @up
        dex
        lda ch_kind,x
        bne @up
        dec ch_depth            ; back out of one gone into
        jsr ch_cd_up
        bcc @read
        inc ch_depth
        jmp ch_loop
@up:    ldx ch_depth            ; above where it started: keep this
        cpx #CH_DEPTH           ; directory's name (its header) to come
        bcs @r                  ; back into it
        lda ch_hlen             ; (no name: it could not come back)
        beq @top
        lda #1
        sta ch_kind,x
        lda ch_hlen
        sta ch_clen,x
        jsr ch_slot_x
        ldy #0
:       cpy ch_hlen
        beq :+
        lda ch_head,y
        sta (ch_q),y
        iny
        bne :-
:       inc ch_depth
        jsr ch_cd_up
        bcc @read
        dec ch_depth            ; (at the top already)
@r:     jmp ch_loop
@read:  jmp ch_reloop
@top:   lda #<ch_t_top
        ldy #>ch_t_top
ch_say: jsr ch_msg_now          ; (a message, then the loop)
        jmp ch_loop

; ---------------------------------------------------------------------------
; The mouse

; ch_mouse: the pointer follows the mouse (it shows when the mouse first
; moves); a left click gives A = the key it stands for (0: none, $FF:
; another file chosen). PORTS_KEYS: ch_ev a mouse event (GETIN's) to do,
; or 0 (once a frame: the pointer, the scroll bar held)
ch_mouse:
.ifdef PORTS_KEYS
        lda ch_ev
        bne @ev
.endif
.ifdef PORTS_IRQ
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @still
        inc mouse_on
        jsr pointer_on
.else
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
.endif
@still:
.ifdef PORTS_KEYS
        lda ch_sbm              ; held on the scroll bar (pressed: its
        beq @n2                 ;  event, ch_mev): each frame, until let
        lda ir_p1               ;  go (MK_LUP)
        and #MB_LEFT
        beq @n2
        jsr mouse_cell
        jsr ch_sbhold
        jmp @moved
@ev:    jsr mk_pos              ; its cell: mc_col, mc_row
        lda ch_ev
        cmp #MK_LUP             ; let go: the scroll bar's hold ends
        bne :+
        lda #0
        sta ch_sbm
        rts
:
.ifdef PORTS_WHEEL
        ldx #<-WHEEL_LINES      ; a notch: the list scrolled
        cmp #MK_WUP
        beq :+
        ldx #WHEEL_LINES
        cmp #MK_WDOWN
        bne :++
:       stx wheel
        jsr ch_wheel
        jmp @moved
:
.endif
        cmp #MK_LDOWN
        beq @press
        cmp #MK_DOUBLE
        beq @press
.else
.ifdef PORTS_WHEEL
        jsr ch_wheel            ; the wheel scrolls the list
        bne @moved
.endif
        lda mouse_on
        beq @n2
        lda in_p1
        and #MB_LEFT
        tax
        eor ch_mbprev
        stx ch_mbprev
        bne @chgd
        txa                     ; no change: held on the scroll bar,
        beq @n2                 ; each frame
        lda ch_sbm
        beq @n2
        jsr mouse_cell
        jsr ch_sbhold
        jmp @moved
@chgd:  txa
        bne @pr0                ; (let go)
        sta ch_sbm
.endif
@n2:    jmp @none
@pr0:
        jsr mouse_cell
@press:                         ; (an event: its cell in mc_col, mc_row)
        lda mc_row
        bne :+
        lda mc_col              ; the close box: cancel
        cmp #2
        bcs @n2
        lda #$03
        rts
:       cmp #1                  ; row 1: the back button (columns 0-2,
        bne :+                  ;  the edge too): the parent, as the
        lda mc_col              ;  left arrow key
        cmp #3
        bcs @n2
        lda #$5F
        rts
:       cmp #24
        beq @keys
        sec
        sbc #2
        bcc @n2
        cmp #CH_ROWS
        bcs @n2
        tay
        lda mc_col              ; the scroll bar
        cmp #39
        bne @file
        lda ch_n
        cmp #CH_ROWS+1
        bcc @file
        jsr ch_sbpress
@moved: lda ch_chg              ; the list moved: $FE, drawn again
        beq @n2
        lda #0
        sta ch_chg
        lda #$FE
        rts
@file:  tya
        clc
        adc ch_top
        cmp ch_n
        bcs @none
        cmp ch_sel
        bne @ch
.ifdef PORTS_KEYS
        lda ch_ev               ; the chosen one double-clicked: open it
        cmp #MK_DOUBLE          ;  (the driver's: soon, on the same cell)
        bne @none
.else
        ldx ch_cok              ; (chosen by the keys: a first click)
        beq @ch
        lda ch_frame            ; the chosen one again, soon: open it
        sec
        sbc ch_click
        ldx ch_frame
        stx ch_click
        cmp #CH_DCLICK
        bcs @none
.endif
        lda #$0D
        rts
@ch:    sta ch_sel
.ifndef PORTS_KEYS
        lda ch_frame
        sta ch_click
.endif
        lda #1
        sta ch_cok
        lda #$FF
        rts
@keys:  ldx #CH_NKEYS*3-3         ; the bottom line: the keys named there
:       lda mc_col
        cmp ch_mkeys,x
        bcc :+
        cmp ch_mkeys+1,x
        bcs :+
        lda ch_mkeys+2,x
        rts
:       dex
        dex
        dex
        bpl :--
@none:  lda #0
@r:     ora #0                  ; (the flags as A: the caller tests it)
        rts

; the bottom line's keys: first column, column after the last, key
; (the drives one control, side by side: "10" and "11" twice each, so
; both their digits are light blue)
ch_mkeys: .byte 1, 10, $0D,  18, 20, '8',  20, 22, '9'
        .byte 22, 23, '0',  23, 25, '0',  25, 26, '1',  26, 27, '1'
        .byte 34, 40, $03
CH_NKEYS = (* - ch_mkeys) / 3

; ch_irq_on / ch_irq_off: a raster IRQ once a frame (ch_frame counts),
; then the IRQ there was; off: that IRQ, the CIA's timer, no pointer
ch_irq_on:
        lda CH_VIC_BORDER       ; the theme's colours (put back at the end)
        sta ch_vic
        lda CH_VIC_BG
        sta ch_vic+1
        lda #COL_FRAME
        sta CH_VIC_BORDER
        lda #COL_INK
        sta CH_VIC_BG
        sei
        lda CINV
        sta ch_cinv
        lda CINV+1
        sta ch_cinv+1
        lda #$7F                ; CIA 1 timer IRQ off: the raster drives it
        sta CH_CIA1_ICR
        lda CH_CIA1_ICR
        lda #<ch_irq
        sta CINV
        lda #>ch_irq
        sta CINV+1
.ifdef PORTS_KEYS
        lda #RS_TOP             ; (the events too: the IRQ longer, so in
.else                           ;  the top border, docs/RASTER.md)
        lda #RS_BOTTOM
.endif
        sta CH_VIC_RASTER
        lda CH_VIC_CTRL1
        and #$7F
        sta CH_VIC_CTRL1
        lda #1
        sta CH_VIC_IMR
        sta CH_VIC_IRR
        cli
        rts
ch_irq_off:
.ifdef CH_KEEP
        lda ch_drive
        sta ch_kdrv
        lda ch_sel
        sta ch_ksel
.ifndef CH_NOFAKE
        lda ch_ff
        sta ch_kff
.endif
.endif
.ifdef PORTS_KEYS
        jsr mk_stop             ; (KEYLOG as found)
.endif
        sei
        lda #0
        sta CH_VIC_IMR
        lda #$0F
        sta CH_VIC_IRR
        lda ch_cinv
        sta CINV
        lda ch_cinv+1
        sta CINV+1
        lda #$81                ; the CIA's timer IRQ again
        sta CH_CIA1_ICR
        cli
        lda VIC_SPREN           ; the pointer off, and known to be off,
        and #<~PTR_BIT          ; so the program shows it again when
        sta VIC_SPREN           ; the mouse moves (mouse_poll)
        lda #0
        sta mouse_on
        lda ch_vic
        sta CH_VIC_BORDER
        lda ch_vic+1
        sta CH_VIC_BG
        rts
ch_irq: lda #1
        sta CH_VIC_IRR
        inc ch_frame
.ifdef PORTS_IRQ
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
.endif
        jmp (ch_cinv)

; ch_restore: undo the directory changes, back to where it started
ch_restore:
        lda ch_depth
        beq @r
        dec ch_depth
        ldx ch_depth
        lda ch_kind,x
        bne @down
        jsr ch_cd_up            ; it went down: up
        jmp ch_restore
@down:  jsr ch_cd_comp          ; it went up: down into the kept name
        jmp ch_restore
@r:     rts

; ch_result: ch_out = the path to the chosen file (from the start)
ch_result:
        ldy #0
.ifndef CH_NAMEONLY             ; (CH_STAY: the name alone)
        ldx #0
        cpx ch_depth
        beq @name
@comp:  lda #'/'
        sta ch_out,y
        iny
        lda ch_kind,x
        beq :+
        lda #$5F                ; went up: the left arrow
        sta ch_out,y
        iny
        bne @next
:       stx ch_i
        jsr ch_slot_x
        lda ch_clen,x
        sta ch_j
        tya
        tax                     ; X: in ch_out
        ldy #0
:       cpy ch_j
        beq :+
        lda (ch_q),y
        sta ch_out,x
        inx
        iny
        bne :-
:       txa
        tay
        ldx ch_i
@next:  inx
        cpx ch_depth
        bne @comp
        lda #'/'
        sta ch_out,y
        iny
        lda #':'
        sta ch_out,y
        iny
.endif
@name:  sty ch_k
        lda ch_sel
        jsr ch_name_at
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq :+
        lda (ch_p),y
        sta ch_out,x
        inx
        iny
        bne :-
:       stx ch_olen
        rts

; ---------------------------------------------------------------------------
; Directories

; ch_enterable: carry clear when entry ch_sel is a directory (DIR), a CBM
; partition, or a disk image (DIR: ch_kept)
ch_enterable:
        ldx ch_sel
        lda ch_t1,x
        sec
        sbc #'C'                ; (C, D)
        cmp #2
        rts

; ch_same: Z set when entry ch_sel is named as ch_comp[depth-1]
ch_same:
        ldx ch_depth
        dex
        jsr ch_slot_x
        lda ch_sel
        jsr ch_name_at
        ldx ch_depth
        dex
        lda ch_clen,x
        cmp ch_len
        bne @r
        tay
:       dey
        bmi @eq
        lda (ch_p),y
        cmp (ch_q),y
        beq :-
        rts                     ; (Z clear)
@eq:    lda #0
@r:     rts

; ch_store: ch_comp[X] = the name of entry ch_sel
ch_store:
        stx ch_i
        lda ch_sel
        jsr ch_name_at
        ldx ch_i
        lda ch_len
        sta ch_clen,x
        jsr ch_slot_x
        ldy ch_len
:       dey
        bmi :+
        lda (ch_p),y
        sta (ch_q),y
        jmp :-
:       rts

; ch_slot_x: ch_q = ch_comp + X * 16 (X kept)
ch_slot_x:
        txa
        asl a
        asl a
        asl a
        asl a
        clc
        adc #<ch_comp
        sta ch_q
        lda #>ch_comp
        adc #0
        sta ch_q+1
        rts

; ch_name_at: A = entry: ch_p its name, ch_len its length
ch_name_at:
        tax
        lda ch_elen,x
        and #$7F                ; (bit 7: a fake folder)
        sta ch_len
        lda #0
        sta ch_p+1
        txa
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        clc
        adc #<ch_names
        sta ch_p
        lda ch_p+1
        adc #>ch_names
        sta ch_p+1
        rts

; ch_cd_sel: "CD:" + the entry's name; carry set on an error (shown)
ch_cd_sel:
        lda ch_sel
        jsr ch_name_at
        jmp ch_cd_p
; ch_cd_comp: "CD:" + ch_comp[ch_depth]
ch_cd_comp:
        ldx ch_depth
        jsr ch_slot_x
        lda ch_q
        sta ch_p
        lda ch_q+1
        sta ch_p+1
        lda ch_clen,x
        sta ch_len
ch_cd_p:
        ldy #0
        ldx #3
:       cpy ch_len
        beq :+
        lda (ch_p),y
        sta ch_cmd,x
        inx
        iny
        bne :-
:       lda #':'
        sta ch_cmd+2
        txa
        jmp ch_command
; ch_cd_up: "CD" + left arrow
ch_cd_up:
        lda #$5F
        sta ch_cmd+2
        lda #3
; ch_command: send ch_cmd (A bytes) to the drive, "CD" first; carry set
; on an error, then shown on row 23
ch_command:
        pha
.ifdef PORTS_BUSY
        jsr busy_on             ; (A changed: the length on the stack;
.endif                          ;  ch_read keeps the cloud, an error ends it)
        lda #'C'
        sta ch_cmd
        lda #'D'
        sta ch_cmd+1
        pla
        ldx #<ch_cmd
        ldy #>ch_cmd
        jsr SETNAM
        lda #15
        ldx ch_drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #15
        jsr CHKIN
        bcs @fail
        ldy #0
@rd:    jsr CHRIN               ; the status line
        sta ch_j+1
        cpy #39
        bcs :+
        sta ch_line,y
        iny
:       jsr READST
        bne :+
        lda ch_j+1
        cmp #$0D
        bne @rd
:
@end:   sty ch_k
        jsr CLRCHN
        lda #15
        jsr CLOSE
        ldy ch_k
        beq @fail2
        lda ch_line             ; "00": fine; 20 and up: an error
        cmp #'2'
        bcc @ok
        lda #0
        sta ch_line-1,y         ; (its carriage return off)
        lda #<ch_line
        ldy #>ch_line
        jsr ch_msg_now
.ifdef PORTS_BUSY
        jmp @fail2
.else
        sec
        rts
.endif
@ok:    clc
        rts
@fail:  ldy #0                  ; (no answer)
        beq @end
@fail2:
.ifdef PORTS_BUSY
        jsr busy_off
.endif
        sec
        rts

; ch_there: carry set when the drive does not answer (the KERNAL would
; wait for it for ever when talked to)
ch_there:
        lda #0
        sta STATUS
        lda ch_drive
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

; ch_read: the directory into the entries. The chooser drawn at once,
; empty, with READING THE DIRECTORY on row 23 (and the busy pointer, when
; the program has PORTS_BUSY); the list drawn again as the entries come
; (each of the first screenful, then every 8th: the scroll bar grows)
ch_read:
.ifndef CH_NOFAKE
        lda ch_ff               ; (from a fake folder: it is chosen then)
        sta ch_fb
        lda #0
        sta ch_ff
ch_readf:                       ; (ch_ff: the fake folder shown, 0 none)
.endif
        lda #0
.ifndef CH_NOFAKE
        sta ch_fcnt
        sta ch_fin
.endif
        sta ch_cok
        sta ch_n
        sta ch_sel
        sta ch_top
        sta ch_hlen
.ifdef PORTS_BUSY
        jsr busy_on
.endif
        jsr ch_drawnf           ; the chooser at once, the list empty
        lda #<ch_t_read         ; row 23: reading
        ldy #>ch_t_read
        jsr ch_msg_now          ; (A = 0 after it)
.ifdef CH_FDIR
.ifdef CH_FFIND
        jsr fc_find             ; (the library, or the stub: fcall.inc)
.endif
        lda ch_drive            ; (the file API: common/fdir.inc)
        sta fdr_fcb+FC_DEV
        lda #1
        ldx #<ch_dollar
        ldy #>ch_dollar
        jsr fdr_open
        bcs @done
@line:  jsr fdr_next
        bcs @done
        jsr ch_parse
        jmp @line
@done:  jsr fdr_close
.else
        sta ch_i                ; 0: the header line next
        lda #1
        ldx #<ch_dollar
        ldy #>ch_dollar
        jsr SETNAM
        lda #2
        ldx ch_drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @done
        ldx #2
        jsr CHKIN
        bcs @done
        jsr CHRIN               ; the load address
        jsr CHRIN
@line:  jsr CHRIN               ; the link: the end when the file is
        jsr CHRIN
        jsr READST
        bne @done
        jsr CHRIN               ; the blocks
        sta ch_dv
        jsr CHRIN
        sta ch_dv+1
        ldy #0
:       jsr CHRIN               ; the text
        beq :+
        cpy #39
        bcs :-
        sta ch_line,y
        iny
        bne :-
:       sty ch_j
        jsr ch_parse
        jsr READST
        beq @line
@done:  jsr CLRCHN
        lda #2
        jsr CLOSE
.endif
.ifdef PORTS_BUSY
        jsr busy_off
.endif
.ifndef PORTS_KEYS
.ifdef PORTS_IRQ
        jsr mouse_get           ; (a click kept since: gone. It chose OK or
.endif                          ;  CANCEL under the pointer now, 0.85)
        .assert CH_QUIET = MB_LEFT, error, "chooser.inc: ch_mbprev"
.endif
        lda #CH_QUIET
        sta ch_quiet
.ifndef PORTS_KEYS
        sta ch_mbprev           ; (the button still held: not a new click)
.endif
        lda #0                  ; the keys and clicks made while it was
        sta NDX                 ;  read: not for this list (a click more
.ifdef PORTS_KEYS               ;  opened its first file, 0.85)
        jsr mk_start            ; (the mouse's events begun anew)
.endif
        lda #<ch_t_none         ; row 23: no message
        ldy #>ch_t_none
        jmp ch_msg_now

.ifdef CH_FDIR
; ch_parse: one record (fdir.inc's fdr_rec): the header, or an entry (a
; separator's label as its name, fakedir.inc's rule in fdir.inc)
ch_parse:
        ldx fdr_rec+DE_NLEN
        lda fdr_rec+DE_KIND
        beq @entry
        lsr a                   ; (DEK_HEAD 1: carry)
        bcc @r
        stx ch_hlen             ; the header: the disk's or directory's name
:       dex
        bmi @r
        lda fdr_rec+DE_NAME,x
        sta ch_head,x
        bcs :-
@entry: lda ch_n
        cmp #CH_MAX
        bcs @r
        jsr ch_name_at          ; ch_p: its place
        ldy fdr_rec+DE_NLEN
        ldx #0
.ifndef CH_NOFAKE
        lda fdr_rec+DE_FLAG
        and #DEF_SEP
        beq :+
        ldy fdr_rec+DE_LLEN
        ldx fdr_rec+DE_LOFF
:
.endif
        sty ch_len
        ldy #0
:       cpy ch_len
        beq :+
        lda fdr_rec+DE_NAME,x
        sta (ch_p),y
        inx
        iny
        bne :-
:       ldx ch_n
        lda ch_len
        sta ch_elen,x
        lda fdr_rec+DE_TEXT
        sta ch_t1,x
        lda fdr_rec+DE_BLK
        sta ch_bl,x
        lda fdr_rec+DE_BLK+1
        sta ch_bh,x
        jmp ch_kept
@r:     rts
.else
; ch_parse: one line (ch_line, ch_j bytes): the header, or an entry
ch_parse:
        ldy #0                  ; the first quote
:       cpy ch_j
        bcs @r
        lda ch_line,y
        iny
        cmp #$22
        bne :-
        sty ch_k                ; the name starts here
:       cpy ch_j
        bcs @r
        lda ch_line,y
        cmp #$22
        beq :+
        iny
        bne :-
:       sty ch_j+1              ; the closing quote
        tya
        sec
        sbc ch_k
        cmp #17
        bcs @r
        sta ch_len
        lda ch_i
        bne @entry
        inc ch_i                ; the header: the disk's or directory's
        lda ch_len              ; name
        sta ch_hlen
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq @trim
        lda ch_line,x
        sta ch_head,y
        inx
        iny
        bne :-
@trim:  ldy ch_hlen             ; (without the spaces it is padded with)
        beq @r
        lda ch_head-1,y
        cmp #' '
        bne @r
        dec ch_hlen
        bne @trim
@r:     rts
@entry: lda ch_n
        cmp #CH_MAX
        bcs @r
        lda ch_len
        pha
        lda ch_n
        jsr ch_name_at          ; ch_p: its place
        pla
        ldx ch_n
        sta ch_elen,x
        sta ch_len
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq :+
        lda ch_line,x
        sta (ch_p),y
        inx
        iny
        bne :-
:       ldy ch_j+1              ; the type: after the spaces (and a "*")
        iny
@sp:    cpy ch_j
        bcs @t
        lda ch_line,y
        cmp #' '
        beq :+
        cmp #'*'
        bne @t
:       iny
        bne @sp
@t:     ldx ch_n
        lda ch_line,y
        sta ch_t1,x
        lda ch_dv               ; (ch_read)
        sta ch_bl,x
        lda ch_dv+1
        sta ch_bh,x
.endif
ch_kept:                        ; (the entry stored: kept, or not)
        ldy ch_len              ; a disk image, .D64 .D71 .D81 .DNP (.D6 to
        cpy #5                  ;  .D8, .DN and any): DIR, as sd2iec has them,
        bcc @ni                 ;  whatever the drive says
        dey
        dey
        dey
        dey
        lda (ch_p),y
        cmp #'.'
        bne @ni
        iny
        lda (ch_p),y
        cmp #'D'
        bne @ni
        iny
        lda (ch_p),y
        cmp #'N'
        beq :+
        sec
        sbc #'6'
        cmp #3
        bcs @ni
:       ldx ch_n
        lda #'D'
        sta ch_t1,x
@ni:
.ifndef CH_NOFAKE
        jsr ch_fake
        bcs @nk
.endif
.ifdef CH_MASK
        jsr ch_mask             ; the program's mask (CHOOSE): carry set,
        bcs @nk                 ;  hidden
.endif
        inc ch_n
        lda ch_n                ; drawn as they come: each of the first
        cmp #CH_ROWS+1          ;  screenful, then every 8th
        bcc :+
        and #7
        bne @nk
:       jmp ch_drawnf
@nk:    rts

.ifndef CH_NOFAKE
; ch_fake: the entry just parsed (ch_p, ch_len), for the fake folders
; (fakedir.inc): carry set when it is not kept. A separator: at the top a
; folder (its label, "DIR", ch_elen's bit 7), in a folder its label as
; the header when it is this folder's; one with no label the end of a
; folder (not kept); a file: kept when it is in the folder shown (none
; at the top: in no folder)
.ifdef PORTS_WHEEL
.ifdef PORTS_WHEEL_HI
        .pushseg
        .segment "HICODE"
.endif
; ch_wheel: the wheel (ports.inc) scrolls the list when it is longer than
; the screen (ch_sbmax set); Z clear when it moved (ch_chg)
ch_wheel:
.ifndef PORTS_KEYS
        jsr wheel_poll          ; (PORTS_KEYS: wheel set by ch_mev)
.endif
        lda ch_n
        cmp #CH_ROWS+1
        bcc @no
        lda ch_top
        ldx ch_sbmax
        jsr wheel_top
        beq @r
        jsr ch_sbset
        lda ch_chg
        rts
@no:    lda #0
@r:     rts
.ifdef PORTS_WHEEL_HI
        .popseg
.endif
.endif

.ifdef CH_FAKEHI                 ; (its code in HICODE: MIDIPLAY)
        .pushseg
        .segment "HICODE"
.endif
ch_fake:
.ifdef CH_FDIR
        lda fdr_rec+DE_FLAG     ; (the label already the name: ch_parse)
        and #DEF_SEP
        beq @file
        lda ch_len
        beq @end                ; (no label: the end of a folder)
.else
        lda ch_len
        jsr fd_sep
        sta ch_len
        bcc @file
        beq @end                ; (no label: the end of a folder)
.endif
        inc ch_fcnt
        lda ch_fcnt
        sta ch_fin
        lda ch_ff
        bne @in
        ldx ch_n                ; the top: a folder
        lda ch_len
        ora #$80
        sta ch_elen,x
        lda #'D'
        sta ch_t1,x
        lda ch_fcnt             ; (the one come back from: chosen)
        cmp ch_fb
        bne :+
        stx ch_sel
:       clc
        rts
@in:    cmp ch_fcnt
        bne @skip
        ldy ch_len              ; this folder's: the header
        sty ch_hlen
@h:     dey
        bmi @skip
        lda (ch_p),y
        sta ch_head,y
        bcs @h                  ; (carry set)
@skip:  sec
        rts
@end:   lda #0                  ; the files after it: the top's
        sta ch_fin
        beq @skip
@file:  lda ch_fin              ; carry set unless ch_fin = ch_ff
        eor ch_ff
        cmp #1
        rts

.ifndef CH_FDIR
FD_P = ch_p
.ifdef CH_FDFONT                ; (fakedir.inc's code in FONT2: KLANG)
        .pushseg
        .segment "FONT2"        ; (after the font)
.endif
        .include "fakedir.inc"
.ifdef CH_FDFONT
        .popseg
.endif
.endif
.ifdef CH_FAKEHI
        .popseg
.endif
.endif

; ---------------------------------------------------------------------------
; The screen

; ch_draw: the title, the header, the list, the keys
; ---------------------------------------------------------------------------
; The scroll bar (column 39, rows 2-22, as Minibench's: docs/GUI.md): the
; arrows scroll a line, the track a page, both repeating while held; the
; thumb is dragged. Scrolling does not change the chosen file.

; ch_sbgeom: ch_sbmax (the highest top), ch_sbsize, ch_sbroom (where the
; thumb can move), ch_sbpos (its first cell in the track)
ch_sbgeom:
        lda ch_n
        sec
        sbc #CH_ROWS
        bcc @none
        beq @none
        sta ch_sbmax
        lda #<(CH_TRACK*CH_ROWS) ; the size: the track x the screen's
        sta ch_dv               ; share of the list (at least 1)
        lda #>(CH_TRACK*CH_ROWS)
        sta ch_dv+1
        lda ch_n
        jsr ch_sbdiv
        bne :+
        lda #1
:       sta ch_sbsize
        lda #CH_TRACK
        sec
        sbc ch_sbsize
        sta ch_sbroom
        lda #0                  ; the place: room x top / max
        sta ch_dv
        sta ch_dv+1
        ldx ch_sbroom
        beq @div
:       lda ch_dv
        clc
        adc ch_top
        sta ch_dv
        bcc :+
        inc ch_dv+1
:       dex
        bne :--
@div:   lda ch_sbmax
        jsr ch_sbdiv
        cmp ch_sbroom
        bcc :+
        lda ch_sbroom
:       sta ch_sbpos
        rts
@none:  lda #0
        sta ch_sbmax
        sta ch_sbpos
        lda #CH_TRACK
        sta ch_sbsize
        rts

; ch_sbdiv: A = ch_dv / A (the answer under 256)
ch_sbdiv:
        sta ch_dvd
        ldx #0
:       lda ch_dv
        sec
        sbc ch_dvd
        tay
        lda ch_dv+1
        sbc #0
        bcc :+
        sta ch_dv+1
        sty ch_dv
        inx
        bne :-
:       txa
        rts

; ch_sbdraw: the bar, when the list is longer than the screen
ch_sbdraw:
        lda ch_n
        cmp #CH_ROWS+1
        bcc @r
        jsr ch_sbgeom
        ldx #0                  ; X: the row in the list
@row:   txa
        clc
        adc #2
        tay
        lda ch_lo,y
        sta ch_t
        lda ch_hi,y
        sta ch_t+1
        lda #CH_UP
        cpx #0
        beq @put
        lda #CH_DOWN
        cpx #CH_ROWS-1
        beq @put
        txa                     ; the track: the thumb where it is
        sec
        sbc #1
        sec
        sbc ch_sbpos
        cmp ch_sbsize
        lda #CH_SB_TRACK
        bcs @put
        lda #CH_SB_THUMB
@put:   ldy #39
        sta (ch_t),y
        lda ch_t+1              ; its colour: the bar's
        clc
        adc #>(CH_COLRAM-CH_SCREEN)
        sta ch_t+1
        lda #COL_BTN
        sta (ch_t),y
        inx
        cpx #CH_ROWS
        bne @row
@r:     rts

; ch_sbpress: the button down on the bar, Y its row in the list
ch_sbpress:
        lda #CH_SB_DELAY
        sta ch_sbr
        tya
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #CH_ROWS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below it,
        tya                     ; on it
        sec
        sbc ch_sbpos
        bcs :+
        lda #3
        bne @go
:       cmp ch_sbsize
        bcc :+
        lda #4
        bne @go
:       sta ch_sbgrab           ; the thumb: where it was taken
        lda #5
        sta ch_sbm
        rts
@go:    sta ch_sbm
        jmp ch_sbstep

; ch_sbhold: each frame while the button is held after ch_sbpress
ch_sbhold:
        lda ch_sbm
        cmp #5
        bne :+
        jmp ch_sbdrag
:       dec ch_sbr
        bne @r
        lda #CH_SB_REP
        sta ch_sbr
        lda ch_sbm              ; the track: until the thumb is there
        cmp #3
        bcc ch_sbstep
        jsr ch_sbptr
        bcc @r
        sec
        sbc ch_sbpos
        ldx ch_sbm
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc ch_sbstep
:       bcc @r                  ; (4: below it)
        cmp ch_sbsize
        bcs ch_sbstep
@r:     rts

; ch_sbstep: a step of ch_sbm: 1 a line up, 2 down, 3 a page up, 4 down
ch_sbstep:
        lda ch_top
        ldx ch_sbm
        cpx #3
        bcs @page
        cpx #1
        bne @dn
        cmp #0
        beq @r
        sec
        sbc #1
        jmp ch_sbset
@dn:    cmp ch_sbmax
        bcs @r
        clc
        adc #1
        jmp ch_sbset
@page:  bne @pdn
        sec
        sbc #CH_ROWS-1
        bcs ch_sbset
        lda #0
        beq ch_sbset
@pdn:   clc
        adc #CH_ROWS-1
        bcs :+
        cmp ch_sbmax
        bcc ch_sbset
:       lda ch_sbmax
        jmp ch_sbset
@r:     rts

; ch_sbset: the list's top = A (ch_chg: it moved)
ch_sbset:
        cmp ch_top
        beq :+
        sta ch_top
        inc ch_chg
        jsr ch_sbgeom
:       rts

; ch_sbptr: A = the pointer's cell in the track (carry set), or carry
; clear when it is not on it
ch_sbptr:
        lda mc_row
        sec
        sbc #3
        bcc @no
        cmp #CH_TRACK
        bcs @no
        sec
        rts
@no:    clc
        rts

; ch_sbdrag: the thumb follows the pointer (as far as it goes), the list
; with it
ch_sbdrag:
        lda mc_row              ; the thumb's first cell: the pointer's
        sec                     ; row less where it was taken
        sbc #3
        bcs :+
        lda #0
:       sec
        sbc ch_sbgrab
        bcs :+
        lda #0
:       cmp ch_sbroom
        bcc :+
        lda ch_sbroom
:       sta ch_tt               ; top: the cell x max / room, the nearest
        lda #0
        sta ch_dv
        sta ch_dv+1
        ldx ch_tt
        beq @div
:       lda ch_dv
        clc
        adc ch_sbmax
        sta ch_dv
        bcc :+
        inc ch_dv+1
:       dex
        bne :--
@div:   lda ch_sbroom
        lsr a
        clc
        adc ch_dv
        sta ch_dv
        bcc :+
        inc ch_dv+1
:       lda ch_sbroom
        jsr ch_sbdiv
        cmp ch_sbmax
        bcc :+
        lda ch_sbmax
:       jmp ch_sbset

ch_draw:
        lda ch_follow           ; after a key: the chosen one on screen
        beq ch_drawnf
        lda #0
        sta ch_follow
        lda ch_sel
        cmp ch_top
        bcs :+
        sta ch_top
:       sec
        sbc ch_top
        cmp #CH_ROWS
        bcc ch_drawnf
        lda ch_sel
        sec
        sbc #CH_ROWS-1
        sta ch_top
ch_drawnf:                      ; (as it is: while reading, ch_follow kept)
        ldx #0                  ; row 0: the title bar, reversed
        lda #<ch_t_title
        ldy #>ch_t_title
        jsr ch_title_rev
@head:  lda #COL_BTN             ; row 1: the navigation bar, as
        sta ch_col              ;  Minibench's (GUI.md): the back
        ldx #1                  ;  button at column 1 (the arrow, as a
        jsr ch_row              ;  key), then the header in quotes
        jsr ch_clear
        lda #COL_PAPER
        sta (ch_c),y            ; (column 0 and 3: paper)
        ldy #3
        sta (ch_c),y
        ldy #1
        lda #CH_LEFT
        sta (ch_q),y
        lda #COL_KEY
        sta (ch_c),y
        ldy #4
        lda #$A2
        sta (ch_q),y
        ldx #0
:       cpx ch_hlen
        beq :+
        lda ch_head,x
        jsr ch_scr
        iny
        sta (ch_q),y
        inx
        bne :-
:       iny
        lda #$A2
        sta (ch_q),y
@rows:  lda #0
        sta ch_i                ; the row in the list
@row:   ldx #COL_PAPER          ; (the chosen one: cyan)
        lda ch_i
        clc
        adc ch_top
        cmp ch_n
        bcs :+
        cmp ch_sel
        bne :+
        ldx #COL_SEL
:       stx ch_col
        lda ch_i
        clc
        adc #2
        tax
        jsr ch_row
        jsr ch_clear
        lda ch_i
        clc
        adc ch_top
        cmp ch_n
        bcs @next
        sta ch_k
        jsr ch_name_at          ; " NAME              TYP BLOCKS"
        ldy #0
:       cpy ch_len
        beq :+
        lda (ch_p),y
        jsr ch_scr
        iny
        sta (ch_q),y
        bne :-
:       ldx ch_k
        ldy #19
        jsr ch_tysz
@next:  inc ch_i
        lda ch_i
        cmp #CH_ROWS
        bcc @row
        jsr ch_sbdraw           ; longer than the screen: the scroll bar
@keys:  ldx #24                 ; row 24: the keys, as buttons on the
        lda #<ch_t_keys         ;  paper, a paper cell between any two,
        ldy #>ch_t_keys         ;  the drives one control (docs/GUI.md)
        jsr ch_text_rev
        ldx #CH_NKEYS*3-3       ; each one grey, its first letter light
@kb:    ldy ch_mkeys,x          ;  blue
        lda #COL_KEY
@kc:    sta (ch_c),y
        iny
        tya
        cmp ch_mkeys+1,x
        lda #COL_BTN
        bcc @kc
        dex
        dex
        dex
        bpl @kb
        lda ch_drive            ; the drive's number lit
        sbc #8                  ; (carry set)
        cmp #4
        bcs :+
        tax
        ldy ch_dcol,x
        lda #COL_SEL
        sta (ch_c),y
        cpx #2                  ; (10, 11: two digits)
        bcc :+
        iny
        sta (ch_c),y
:       rts
ch_dcol: .byte 18, 20, 22, 25

; ch_tysz: entry X's (ch_k) type and size on row ch_q, Y the type's column
ch_tysz:
        lda ch_t1,x             ; the type, by its first letter
        jsr ch_scr
        sta (ch_q),y
        ldx #CH_TYPES-1
:       cmp ch_ty1,x
        beq :+
        dex
        bpl :-
        bmi @s                  ; (another: the letter alone)
:       iny
        lda ch_ty2,x
        sta (ch_q),y
        iny
        lda ch_ty3,x
        sta (ch_q),y
@s:     cpx #CH_TY_DIR          ; its blocks, to the right (the user: "file
        beq @r                  ;  chooser could really show file sizes"); a
        ldx ch_k                ;  folder, a disk image: none
        lda ch_bl,x
        sta ch_dv
        lda ch_bh,x
        sta ch_dv+1
        ldy #27                 ; (its digits from the right: / 10)
@dig:   lda #0
        ldx #16
:       asl ch_dv
        rol ch_dv+1
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc ch_dv
:       dex
        bne :--
        ora #$B0
        sta (ch_q),y
        dey
        lda ch_dv
        ora ch_dv+1
        bne @dig
@r:     rts
CH_TY_DIR = 4
CH_TYPES = 6                    ; PRG SEQ USR REL DIR CBM, screen codes
ch_ty1: .byte $90, $93, $95, $92, $84, $83
ch_ty2: .byte $92, $85, $93, $85, $89, $82
ch_ty3: .byte $87, $91, $92, $8C, $92, $8D

; ch_row: X = row: ch_q = its address on the screen; its colour RAM to
; ch_col
ch_row: lda ch_lo,x
        sta ch_q
        sta ch_c
        lda ch_hi,x
        sta ch_q+1
        clc
        adc #>(CH_COLRAM-CH_SCREEN)
        sta ch_c+1
        ldy #39
        lda ch_col
:       sta (ch_c),y
        dey
        bpl :-
        rts

; ch_clear: the row (ch_q) blank (reversed spaces: paper); Y = 0
ch_clear:
        ldy #39
        lda #CH_SP
:       sta (ch_q),y
        dey
        bpl :-
        iny
        rts

; ch_text_rev: X = row, A/Y = text ($00 at the end): the row reversed, on the paper,
; the text from column 1
ch_title_rev:                   ; (the title bar, X = 0): the close box
        sta ch_t                ; at column 0, the title from column 2,
        sty ch_t+1              ; one space fewer in its first run of
.if CH_SKIN14                   ; spaces
        .assert CH_STRIPES < $80, error, "chooser.inc: the stripes below $80"
        lda #COL_PAPER          ; chars14_mac: stripes on the paper, as
        sta ch_col              ; the program's own title bar
        jsr ch_row
        ldy #39
        lda #CH_STRIPES
:       sta CH_SCREEN,y
        dey
        bpl :-
.else
        lda #COL_TITLE_ROM      ; the ROM: COL_TITLE_ROM
        jsr ch_trc
.endif
        lda #CH_SP              ; (column 1: a space)
        sta CH_SCREEN+1
        lda #0
        sta ch_tdrop
        tay                     ; Y: in the title, X: the column
        ldx #2
@c:     lda (ch_t),y
        beq @end
        cmp #' '
        bne @put
        lda ch_tdrop
        bne @sp
        iny                     ; two spaces: this one dropped
        lda (ch_t),y
        dey
        cmp #' '
        bne @sp
        inc ch_tdrop
        iny
        bne @c
@sp:
.if CH_SKIN14                   ; chars14_mac: inside a run of spaces
        iny                     ; (a space before, a space after) the
        lda (ch_t),y            ; stripes are left showing
        dey
        cmp #' '
        bne @sp1
        lda CH_SCREEN-1,x       ; (before: a space, or the stripes, < $80)
        bpl @skip
        cmp #CH_SP
        beq @skip
@sp1:
.endif
        lda #' '
@put:   jsr ch_scr
        sta CH_SCREEN,x
@skip:  inx
        iny
        bne @c
@end:
.if CH_SKIN14
        lda #CH_SP              ; a space after it, stripes on to the
        sta CH_SCREEN,x         ;  end
        lda #CH_CLOSE
        sta CH_SCREEN
.else
        lda #CH_CLOSE
        sta CH_SCREEN
        lda #COL_CLOSE          ; (its own colour)
        sta CH_COLRAM
.endif
        rts
ch_text_rev:                    ; (the row on the paper: the keys' line)
        sta ch_t
        sty ch_t+1
        lda #COL_PAPER
ch_trc: sta ch_col
        jsr ch_row
        jsr ch_clear
:       lda (ch_t),y
        beq :+
        jsr ch_scr
        iny
        sta (ch_q),y
        bne :-
:       rts

; ch_msg_now: the text A/Y ($00 at the end) on row 23
ch_msg_now:
        sta ch_t
        sty ch_t+1
        ldy #0                  ; yellow, or white when there is none
        lda (ch_t),y
        beq :+
        lda #COL_EDIT-COL_PAPER
:       clc
        adc #COL_PAPER
        ldx #23
        bne ch_trc              ; (always; A = 0 after it)

; ch_scr: PETSCII A to a screen code (the ROM font), reversed
ch_scr: jsr ch_scr0
        ora #$80
        rts
ch_scr0:
        cmp #$20
        bcc @q
        cmp #$40
        bcc @r                  ; space, digits, signs: the same
        cmp #$60
        bcc @a                  ; @, letters, [ \ ] ^ <-: minus $40
        cmp #$A0
        bcc @q
        cmp #$C0
.if CH_SKIN14
        bcc @q                  ; $A0-$BF: graphics (chars14_mac's $E0-$FF
.else                           ;  are the program's own): "?"
        bcc @b                  ; $A0-$BF: minus $40
.endif
        cmp #$E0
        bcc @c                  ; $C0-$DF: minus $80
@q:     lda #'?'
@r:     rts
@a:     and #$3F
        rts
@b:     sec
        sbc #$40
        rts
@c:     and #$7F
        rts

ch_lo:  .repeat 25, i
        .byte <(CH_SCREEN + i*40)
        .endrepeat
ch_hi:  .repeat 25, i
        .byte >(CH_SCREEN + i*40)
        .endrepeat

ch_dollar:  .byte "$"
ch_t_keys:  .byte "RETURN OK        8 9 10 11       CANCEL", 0  ; (up: the back
                                ;  button on row 1, as in Minibench)
ch_t_nodrv: .byte "NO DRIVE", 0
ch_t_deep:  .byte "TOO DEEP", 0
ch_t_top:   .byte "NOT ABOVE HERE: IT HAS NO NAME", 0
ch_t_read:  .byte "READING THE DIRECTORY" ; (its $00: ch_t_none's)
ch_t_none:  .byte 0

.ifdef CH_KEEP
        .segment "BSS"          ; (kept from one use to the next)
ch_kdrv:  .res 1                ; the drive it was on (0: none yet)
ch_ksel:  .res 1                ; the entry
ch_kff:   .res 1                ; the grouped folder
.endif

.macro chvar nm, sz
.ifdef CH_VARS
        nm = CH_VARS + ch_vo
        ch_vo .set ch_vo + (sz)
.else
nm:     .res sz
.endif
.endmacro
ch_vo   .set 0
.ifndef CH_VARS
.ifdef CH_SEGS
        .segment "CHBSS"
.else
        .segment "BSS"
.endif
.endif
        chvar ch_drive, 1
        chvar ch_frame, 1                ; frames (ch_irq)
        chvar ch_last, 1
        chvar ch_quiet, 1               ; (CH_QUIET)
        chvar ch_click, 1                ; the frame of the last click
        chvar ch_mbprev, 1
.ifdef PORTS_KEYS
        chvar ch_ev, 1                 ; the mouse event (ch_mev)
.endif
        chvar ch_cinv, 2
        chvar ch_vic, 2                ; the border and background colours
        chvar ch_col, 1                ; the colour of the row drawn (ch_row)
        chvar ch_nodrv, 1                ; 1: the drive did not answer at the start
        chvar ch_n, 1
        chvar ch_sel, 1
        chvar ch_top, 1
        chvar ch_i, 1
        chvar ch_j, 2
        chvar ch_k, 1
        chvar ch_len, 1
        chvar ch_depth, 1
        chvar ch_kind, CH_DEPTH         ; 0 went down, 1 went up
        chvar ch_clen, CH_DEPTH
        chvar ch_comp, CH_DEPTH*16      ; the names
        chvar ch_hlen, 1
        chvar ch_head, 16
        chvar ch_cmd, 3+16
        chvar ch_line, 40
        chvar ch_olen, 1
        chvar ch_out, 2+CH_DEPTH*17+16
        chvar ch_elen, CH_MAX
        chvar ch_t1, CH_MAX
        chvar ch_bl, CH_MAX             ; the blocks
        chvar ch_bh, CH_MAX
.ifdef CH_NAMES3                 ; (HARMONIX: ch_names its own, under the ROM)
.else
        chvar ch_names, CH_MAX*16
.endif
        chvar ch_tdrop, 1               ; (ch_title_rev)
        chvar ch_cok, 1                 ; 1: ch_sel chosen by a click
        chvar ch_follow, 1              ; 1: the list follows ch_sel (a key)
        chvar ch_chg, 1                 ; the scroll bar moved the list
        chvar ch_sbm, 1                 ; held on the bar: 1-4 a step, 5 the thumb
        chvar ch_sbr, 1                 ; frames to the next repeat
        chvar ch_sbmax, 1
        chvar ch_sbsize, 1
        chvar ch_sbroom, 1
        chvar ch_sbpos, 1
        chvar ch_sbgrab, 1
        chvar ch_dv, 2
        chvar ch_dvd, 1
        chvar ch_tt, 1
.ifndef CH_NOFAKE
        chvar ch_ff, 1                  ; the fake folder shown (0: none)
        chvar ch_fb, 1                  ; the one come back from
        chvar ch_fcnt, 1                ; separators read
        chvar ch_fin, 1                 ; the folder the entries are in
        chvar fd_a, 1                   ; (fakedir.inc)
        chvar fd_b, 1
        chvar fd_c, 1
.endif
CH_VARS_SIZE = ch_vo
        .assert <ch_cinv <> $FF, lderror, "chooser.inc: ch_cinv on a page's last byte (JMP ($xxFF) reads $xx00): move the variables"
        .segment "CODE"
