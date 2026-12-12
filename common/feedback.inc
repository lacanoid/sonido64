; ===========================================================================
; feedback.inc - a line of feedback (a bug, a wish) from inside a program,
; with the screen as it was, to the developers (docs/FEEDBACK.md). For
; development builds: `make FEEDBACK=1` (the default for now) defines
; FEEDBACK; without it a program includes nothing of this.
;
; C= + B, or a click on the @ in the title bar's top right corner, opens a
; line on the status line:  @THE LINE TYPED  (up to FB_MAX characters,
; edited with CRSR, HOME, DEL, typing over: common/lineed.inc; RETURN sends, RUN/STOP
; cancels); the rest of the screen is not
; touched, and the status line comes back as it was. RETURN loads FBLINE
; (cmds/fbline.s, one copy on the disk for all programs) from the drive the
; program came from, at $C480-$CBFF: what is there (EDITOR's top) is kept
; under the KERNAL meanwhile ($E880-$EFFF, swapped with interrupts off,
; twice about 40 ms) and put back. FBLINE makes the record (the program,
; the build, the line, the screen) and sends it to the Ultimate, or adds it
; to the file FEEDBACK on the drive; it says so on the status line: SENT,
; SAVED, NOT SAVED: and the drive's words; NO FBLINE when it is not there.
; The program's IRQ goes on all the while (its music plays on), but for
; the two swaps.
;
; The program calls:
;   fb_key    right after its GETIN, in its main loop: A the key (0 none);
;             C= + B, or the left button just pressed with the pointer on
;             the corner (when ports.inc is included before this file),
;             opens the line; then A = 0. Flags as A. X, Y changed.
;   fb_icon   after it draws its title bar: the @ in its corner
; and defines before the include:
;   FB_ID     (.define) its name and version: "MIDIPLAY V", MIDIPLAY_VERSION
;   SCREEN    the screen; COL_EDIT, COL_SEL (the cursor), COL_KEY (theme.inc); the
;             line editor (lineed.inc) is included here when the program
;             has not
;   FB_COL    the corner's column (default 39)
; and includes glyphs.inc before it: the corner is CH_FEEDBACK (docs/GLYPHS.md;
; chars14_mac's @ $C0, the ROM font's reversed @ $80)
; The program must leave $C480-$CBFF to whatever is there meanwhile: its
; IRQ must not use it (MIDIPLAY's variables end below). Uses app_drv
; (app.inc, with FEEDBACK): the drive it came from.
; ===========================================================================

.ifndef FB_COL
FB_COL = 39
.endif
.ifndef CH_FEEDBACK
        .error "feedback.inc: include glyphs.inc first (CH_FEEDBACK)"
.endif
FB_AT    = CH_FEEDBACK          ; the corner's @ (glyphs.inc)
FB_KEY   = $BF                  ; C= + B (GETIN)
FB_MAX   = 37                   ; characters typed (cmds/fbline.s)
FB_MOD   = $C480                ; FBLINE, to $CBFF (cmds/fbline.s)
FB_KEEP  = $E800                ; what was there, meanwhile (FB_KEEP+$80)
FB_ROW   = SCREEN + 24*40       ; the status line
FB_CROW  = $D800 + 24*40        ;  its colours
FB_LF    = 13
FB_SPACE = $A0                  ; a space, as fb_code gives it

.ifndef le_key                  ; the line editor (in the program's segment
LE_BUF = fb_line                ;  unless it has its own already; then
        .include "lineed.inc"   ;  the only field, at a fixed place)
.endif

fb_icon:
        lda #FB_AT
        sta SCREEN+FB_COL
        lda #COL_KEY
        sta $D800+FB_COL
        rts

fb_key: cmp #FB_KEY
        beq @go
.ifdef mouse_cell
        pha                     ; the left button just pressed, on the
        lda in_p1               ;  corner
        and #MB_LEFT
        cmp fb_mb
        sta fb_mb
        beq @no
        tax
        beq @no
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne @no
        lda mc_col
        cmp #FB_COL
        bne @no
        pla
        jmp @go
@no:    pla
.endif
        cmp #0
        rts
@go:    jsr fb_open
        lda #0
        rts

; fb_open: the line typed and sent (or not); the status line back
fb_open:
        ldx #39
:       lda FB_ROW,x
        sta fb_srow,x
        lda FB_CROW,x
        sta fb_scol,x
        dex
        bpl :-
        lda #0
        sta NDX
        sta le_len
        lda #FB_MAX
        sta le_max
.ifndef LE_BUF
        lda #<fb_line
        ldy #>fb_line
.endif
        jsr le_init
@draw:  ldx #39                 ; @, the line, the cursor (lineed.inc)
:       lda #FB_SPACE
        sta FB_ROW,x
        lda #COL_EDIT
        sta FB_CROW,x
        dex
        bpl :-
        lda #FB_AT
        sta FB_ROW
:       inx
        cpx le_len
        beq :+
        lda fb_line,x
        jsr fb_code
        sta FB_ROW+1,x
        bne :-
:       ldx le_pos
        lda #COL_SEL
        sta FB_CROW+1,x
        lda le_len
        bne @key
        ldx #fb_t_hint-fb_txt   ; empty: what to do
        ldy #3
        jsr fb_puts
@key:   jsr GETIN
        beq @key
        cmp #13
        beq @send
        cmp #3                  ; RUN/STOP
        bne :+
        jmp @back
:       jsr le_key              ; CRSR, HOME, CLR, DEL, INST
        bcc @draw
        cmp #$20                ; (PETSCII $20-$5F: what the drive and
        bcc @key                ;  the reader know)
        cmp #$60
        bcs @key
        jsr le_type
        jmp @draw
@send:  ldx le_pos              ; (the line stays while it is sent)
        lda #COL_EDIT
        sta FB_CROW+1,x
        lda le_len
        sta fb_len
        lda #<fb_t_id
        sta fb_par
        lda #>fb_t_id
        sta fb_par+1
        lda app_drv
        sta fb_par+2
        jsr fb_swap             ; EDITOR's top kept
        lda #6                  ; LOAD"FBLINE",drive,1
        ldx #<fb_t_mod
        ldy #>fb_t_mod
        jsr SETNAM
        lda #FB_LF
        ldx app_drv
        ldy #1
        jsr SETLFS
        lda #0
        jsr LOAD
        bcs @nomod
        lda #<fb_par
        ldx #>fb_par
        jsr FB_MOD              ; the record made, sent or saved
        jmp @put
@nomod: lda #0                  ; not there: the drive's status read (its
        jsr SETNAM              ;  light off), "NO FBLINE"
        lda #FB_LF
        ldx app_drv
        ldy #15
        jsr SETLFS
        jsr OPEN
        ldx #FB_LF
        jsr CHKIN
        bcs @cl
:       jsr CHRIN
        cmp #13
        beq @cl
        jsr READST
        beq :-
@cl:    jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
        ldx #fb_t_nomod-fb_txt
        ldy #0
        jsr fb_puts
@put:   jsr fb_swap             ; EDITOR's top back
        lda #120                ; the answer: 2 s, or until a key
        sta fb_len
:       lda TIME+2
:       cmp TIME+2
        beq :-
        jsr GETIN
        bne @back
        dec fb_len
        bne :--
@back:  ldx #39
:       lda fb_srow,x
        sta FB_ROW,x
        lda fb_scol,x
        sta FB_CROW,x
        dex
        bpl :-
        lda #0
        sta NDX
        rts

; fb_swap: $C480-$CBFF and FB_KEEP+$80.. swapped (interrupts off, the
; RAM under the KERNAL in)
fb_swap:
        php
        sei
        lda R6510
        pha
        lda #$35
        sta R6510
        lda #>FB_MOD
        sta @a+2
        sta @b+2
        lda #>FB_KEEP
        sta @c+2
        sta @d+2
        ldx #<FB_MOD
@a:     lda FB_MOD & $FF00,x
@c:     ldy FB_KEEP,x
@d:     sta FB_KEEP,x
        tya
@b:     sta FB_MOD & $FF00,x
        inx
        bne @a
        inc @a+2
        inc @b+2
        inc @c+2
        inc @d+2
        lda @a+2
        cmp #$CC
        bne @a
        pla
        sta R6510
        plp
        rts

; fb_code: PETSCII A -> the code on the screen ($80 + the screen code:
; chars14_mac's text, the ROM font's reversed)
fb_code:
        and #$7F
        cmp #$60
        bcc :+
        sbc #$20
:       cmp #$40
        bcc :+
        sbc #$40
:       ora #$80
        rts

; fb_puts: the text at fb_txt+X (to its 0) on the status line from Y
fb_puts:
        lda fb_txt,x
        beq @r
        jsr fb_code
        sta FB_ROW,y
        inx
        iny
        bne fb_puts
@r:     rts

fb_txt:
fb_t_hint:  .byte "FEEDBACK: RETURN SENDS", 0
fb_t_nomod: .byte "NO FBLINE", 0
fb_t_mod:   .byte "FBLINE"
fb_t_id:    .byte FB_ID, 0

        .pushseg
        .segment "BSS"
fb_mb:   .res 1                 ; the left button, as last seen
fb_scol: .res 40                ; the status line's colours as they were
fb_par:  .res 4                 ; FBLINE's parameters: the program, the
fb_len:  .res 1                 ;  drive; the line;
fb_line: .res FB_MAX
fb_srow: .res 40                ;  the status line as it was
        .popseg
