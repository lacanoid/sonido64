; ===========================================================================
; feedback.inc - a line of feedback (a bug, a wish) from inside a program,
; with the screen as it was, to the developers (docs/FEEDBACK.md). For
; development builds: `make FEEDBACK=1` (the default for now) defines
; FEEDBACK; without it a program includes nothing of this.
;
; C= + B (or a click on the @ in the title bar's corner) opens a line on
; the status line:  @THE LINE TYPED_    up to FB_MAX characters, DEL, RETURN
; sends, RUN/STOP cancels; the rest of the screen is not touched, and the
; status line comes back as it was. RETURN writes a record (below):
;   - an Ultimate there (its command interface on): us_send (usave.inc) to
;     /SD/RUN64/RESULTS/FEEDBACK-nnn.FBK: "SENT: FEEDBACK-003.FBK";
;   - else, or when that fails: appended to the SEQ file FEEDBACK on the
;     drive the program came from (made when not there): "SAVED: FEEDBACK
;     ON D8", or the drive's error.
; The program's IRQ goes on all the while (its music plays on), except
; while xdos64's library does a command (its stub banks the KERNAL out).
;
; The record (PETSCII; tools/fbread.py reads it, tools/u64get.py with it):
;   RUN64 FEEDBACK 1 CR        the kind and its version
;   NAME VERSION CR            FB_ID, the program's
;   DISKNAME Dn CR             the build: the name of the disk in the drive
;                              the program came from (VOLNAME), the drive
;   THE LINE TYPED CR
;   1000 bytes                 the screen (codes as in screen memory),
;                              the status line as it was before
; In the disk file the records follow one another.
;
; The program calls:
;   fb_key    right after its GETIN, in its main loop: A the key (0 none);
;             C= + B, or the left button pressed with the pointer on the
;             corner (when ports.inc is included before this file), opens
;             the line; then A = 0. Flags as A. X, Y changed.
;   fb_icon   after it draws its title bar: the @ in its corner
;   fb_init   (FB_COPY only) right after sys_init: the code copied to
;             where it runs
; and defines before the include:
;   FB_ID     (.define) its name and version: "MIDIPLAY V", MIDIPLAY_VERSION
;   SCREEN    the screen; COL_EDIT, COL_KEY (theme.inc)
;   FB_COL    the corner's column (default 39), FB_AT its code ($80: @ in
;             chars14_mac, a reversed @ in the ROM font)
;   the segment: the code goes into the one current (with FB_COPY: the
;             program does .pushseg, .segment "FBCODE"); the variables BSS
;   FB_USAVE = 1     the program includes usave.inc itself (after this
;             file): us_rewind/us_byte are then shared (fb_busy says whose)
;   uci_ptr / ptr    two bytes of zero page (usave.inc)
; Transport: usave.inc over the program's own uci.inc when it has one
; (included before), else over xdos64's library (only when it is loaded:
; else the disk). app.inc keeps app_drv, the drive, when FEEDBACK is on.
; ===========================================================================

.ifndef FB_COL
FB_COL = 39
.endif
.ifndef FB_AT
FB_AT = $80
.endif
FB_KEY   = $BF                  ; C= + B (GETIN)
.if .defined(FB_USAVE) .or .defined(uci_cmd)
FB_CORE  = 0                    ; usave.inc over the program's uci.inc
.else
FB_CORE  = 1                    ;  or over xdos64's library
.endif
FB_MAX   = 37                   ; characters typed
FB_ROW   = SCREEN + 24*40       ; the status line
FB_CROW  = $D800 + 24*40        ;  its colours
FB_LF    = 13                   ; the file (listing, FEEDBACK)
FB_LFC   = 12                   ; the drive's command channel
FB_SPACE = $A0                  ; a space, as fb_code gives it
FB_CUR   = $9F                  ; "_"

; the variables: in BSS, or from FB_VARS (a buffer of the program's,
; idle while the line is open: FB_VARS_SIZE bytes)
fb_vo .set 0
.macro fbv name, size
  .ifdef FB_VARS
name = FB_VARS + fb_vo
fb_vo .set fb_vo + size
  .else
name: .res size
  .endif
.endmacro
        .pushseg
        .segment "BSS"
fb_mb:  .res 1                  ; the left button, as last seen
        .popseg
        .pushseg
        .segment "BSS"
        fbv fb_srow, 40         ; the status line as it was
        fbv fb_scol, 40         ;  its colours
        fbv fb_line, FB_MAX     ; the line typed
        fbv fb_len, 1
        fbv fb_busy, 1          ; 1: usave.inc sends our record
        fbv fb_tb, 112          ; the record's text
        fbv fb_tn, 1
        fbv fb_i, 1
        fbv fb_ph, 1            ; fb_byte: 0 the text, 1 the screen
        fbv fb_es, 32           ; the drive's status
        fbv fb_esn, 1
        fbv fb_dp, 1            ; where "Dn" is in fb_tb
FB_VARS_SIZE = fb_vo
        .popseg

.ifdef FB_COPY
fb_run:                         ; (where it runs: the copy's start)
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
        sta fb_len
        sta NDX
@draw:  jsr fb_clear
        lda #FB_AT
        sta FB_ROW
        ldx #0
:       cpx fb_len
        beq :+
        lda fb_line,x
        jsr fb_code
        sta FB_ROW+1,x
        inx
        bne :-
:       lda #FB_CUR
        sta FB_ROW+1,x
        lda fb_len
        bne @key
        ldx #fb_t_hint-fb_txt
        ldy #3
        jsr fb_puts
@key:   jsr GETIN
        beq @key
        cmp #13
        beq @send
        cmp #3                  ; RUN/STOP
        beq @back
        cmp #$14                ; DEL
        bne :+
        lda fb_len
        beq @key
        dec fb_len
        bpl @draw
:       cmp #$20                ; (PETSCII $20-$5F: what the drive and
        bcc @key                ;  the reader know)
        cmp #$60
        bcs @key
        ldx fb_len
        cpx #FB_MAX
        bcs @key
        sta fb_line,x
        inc fb_len
        bne @draw
@send:  ldx fb_len               ; (the line stays while it is sent)
        lda #FB_SPACE
        sta FB_ROW+1,x
        jsr fb_send             ; the answer on the line, 2 s or a key
        lda #120
        sta fb_i
:       lda TIME+2
:       cmp TIME+2
        beq :-
        jsr GETIN
        bne @back
        dec fb_i
        bne :--
@back:  lda #0
        sta NDX
; fb_back: the status line as it was
fb_back:
        ldx #39
:       lda fb_srow,x
        sta FB_ROW,x
        lda fb_scol,x
        sta FB_CROW,x
        dex
        bpl :-
        rts

; fb_clear: the status line blank, in the colour of what is typed
fb_clear:
        ldy #39
:       lda #FB_SPACE
        sta FB_ROW,y
        lda #COL_EDIT
        sta FB_CROW,y
        dey
        bpl :-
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

; fb_msg: the line cleared, the text at fb_txt+X from its start; Y after
fb_msg: jsr fb_clear
        iny
; fb_puts: the text at fb_txt+X (to its 0) on the status line from Y;
; Y after it
fb_puts:
        lda fb_txt,x
        beq @r
        jsr fb_code
        sta FB_ROW,y
        inx
        iny
        cpy #40
        bcc fb_puts
@r:     rts

; fb_pute: fb_es (the drive's status) on the line from Y
fb_pute:
        ldx #0
:       cpx fb_esn
        beq @r
        lda fb_es,x
        jsr fb_code
        sta FB_ROW,y
        inx
        iny
        cpy #40
        bcc :-
@r:     rts

; fb_tadd: the text at fb_txt+X (to its 0) added to the record's text
fb_tadd:
        lda fb_txt,x
        beq @r
        jsr fb_tput
        inx
        bne fb_tadd
@r:     rts
fb_tput:
        ldy fb_tn
        sta fb_tb,y
        inc fb_tn
        rts

; fb_send: the record made and sent, or saved; the answer on the line
fb_send:
        lda #0
        sta fb_tn
        ldx #fb_t_head-fb_txt   ; "RUN64 FEEDBACK 1", the program
        jsr fb_tadd
        lda #FB_LFC             ; the drive's command channel
        ldx app_drv
        ldy #15
        jsr SETLFS
        lda #0
        jsr SETNAM
        jsr OPEN
        lda #5                  ; the build: the disk's name, from the
        ldx #<fb_t_dir          ;  header of a listing that matches no
        ldy #>fb_t_dir          ;  file ($:Q#Q: two lines, quick)
        jsr fb_fopen
        bcs @nob
        ldx #FB_LF
        jsr CHKIN
        lda #6+24               ; the load address, link, line number,
        sta fb_i                ;  then up to the quote
:       jsr CHRIN
        cmp #'"'
        beq @nm0
        jsr READST
        bne @nob
        dec fb_i
        bne :-
        beq @nob
@nm0:   lda #16                 ; the name: at most 16
        sta fb_i
@nm:    jsr CHRIN
        cmp #'"'
        beq @nob
        pha
        jsr READST
        tax
        pla
        cpx #0
        bne @nob
        jsr fb_tput
        dec fb_i
        bne @nm
@nob:   jsr fb_fclose
        lda #' '
        jsr fb_tput
        lda fb_tn
        sta fb_dp
        lda #'D'
        jsr fb_tput
        lda app_drv             ; the drive: 8-30
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        cmp #'0'
        beq :+
        jsr fb_tput
:       pla
        jsr fb_tput
        lda #13
        jsr fb_tput
        ldx #0                  ; the line
:       cpx fb_len
        beq :+
        lda fb_line,x
        jsr fb_tput
        inx
        bne :-
:       lda #13
        jsr fb_tput
.if FB_CORE
        lda app_xd              ; xdos64's library: only when it is there
        beq @disk
        lda XSIG
        cmp #'X'
        bne @disk
        lda XSIG+1
        cmp #'U'
        bne @disk
.endif
        lda #1
        sta fb_busy
        lda #<fb_t_fbk
        ldx #>fb_t_fbk
        ldy #12
        jsr us_send
        lda #0
        sta fb_busy
        bcs @disk
        ldx #fb_t_sent-fb_txt   ; "SENT: FEEDBACK-003.FBK"
        jsr fb_msg
        ldx #0
:       lda us_fn,x
        jsr fb_code
        sta FB_ROW,y
        iny
        inx
        cpx us_fnl
        bcc :-
        bcs @cl
@disk:  lda #12                 ; FEEDBACK,S,A: added at the end
        ldx #<fb_t_app
        ldy #>fb_t_app
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        beq @wr
        lda fb_es               ; 62: not there yet, made
        cmp #'6'
        bne @err
        lda fb_es+1
        cmp #'2'
        bne @err
        jsr fb_fclose1
        lda #12                 ; FEEDBACK,S,W
        ldx #<fb_t_new
        ldy #>fb_t_new
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        bne @err
@wr:    ldx #FB_LF
        jsr CHKOUT
        jsr fb_rewind
:       jsr fb_byte
        bcs :+
        jsr CHROUT
        jmp :-
:       jsr fb_fclose1
        jsr fb_ok
        bne @err
        ldx #fb_t_saved-fb_txt  ; "SAVED: FEEDBACK ON D8"
        jsr fb_msg
        ldx fb_dp               ; (the drive: in the record's text, "Dn")
:       lda fb_tb,x
        cmp #13
        beq @cl
        jsr fb_code
        sta FB_ROW,y
        iny
        inx
        bne :-
@nodrv: lda #0
        sta fb_esn
        ldx #fb_t_nodrv-fb_txt
        .byte $2C
@err:   ldx #fb_t_not-fb_txt    ; "NOT SAVED: " the drive's words
        jsr fb_msg
        jsr fb_pute
@cl:    jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
        lda #FB_LFC
        jmp CLOSE

; fb_fopen: OPEN FB_LF,drive,2, the name A/X/Y as SETNAM's, then the
; drive's status read (fb_es); carry set: no drive
fb_fopen:
        jsr SETNAM
        lda #FB_LF
        ldx app_drv
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr fb_err
        clc
:       rts

; fb_fclose: the file closed (fb_fclose1: and the drive's status read)
fb_fclose:
fb_fclose1:
        jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
; fb_err: the drive's status into fb_es (fb_esn bytes)
fb_err: lda #0
        sta fb_esn
        sta fb_es
        ldx #FB_LFC
        jsr CHKIN
        bcs @x
@l:     jsr CHRIN
        cmp #13
        beq @x
        ldx fb_esn
        cpx #31
        bcs :+
        sta fb_es,x
        inc fb_esn
:       jsr READST
        beq @l
@x:     jmp CLRCHN

; fb_ok: Z set when the drive said "00"
fb_ok:  lda fb_es
        cmp #'0'
        bne :+
        lda fb_es+1
        cmp #'0'
:       rts

; fb_rewind, fb_byte: the record, a byte at a time (usave.inc's routines)
fb_rewind:
        lda #0
        sta fb_ph
        sta fb_i
        rts
fb_byte:
        lda fb_ph
        bne @scr
        ldx fb_i
        cpx fb_tn
        bcs @t
        inc fb_i
        lda fb_tb,x
        clc
        rts
@t:     inc fb_ph               ; the screen (its status line as it was)
        lda #<SCREEN
        sta @rd+1
        lda #>SCREEN
        sta @rd+2
@scr:   lda @rd+1
        ldx @rd+2
        cmp #<FB_ROW            ; the status line: as it was
        bne :+
        cpx #>FB_ROW
        bne :+
        lda #<fb_srow
        sta @rd+1
        lda #>fb_srow
        sta @rd+2
:       cmp #<(fb_srow+40)      ; the end
        bne @rd
        cpx #>(fb_srow+40)
        bne @rd
        sec
        rts
@rd:    lda SCREEN
        inc @rd+1
        bne :+
        inc @rd+2
:       clc
        rts

.ifdef FB_USAVE
; usave.inc's us_rewind and us_byte: the program's, or ours while we send
fb_usrw:
        lda fb_busy
        bne fb_rewind
        jmp us_rewind
fb_usby:
        lda fb_busy
        bne fb_byte
        jmp us_byte
.endif

fb_txt:
fb_t_head:  .byte "RUN64 FEEDBACK 1", 13, FB_ID, 13, 0
fb_t_hint:  .byte "FEEDBACK: RETURN SENDS", 0
fb_t_dir:   .byte "$:Q#Q"
fb_t_app:   .byte "FEEDBACK,S,A"
fb_t_new:   .byte "FEEDBACK,S,W"
fb_t_sent:  .byte "SENT: ", 0
fb_t_saved: .byte "SAVED: FEEDBACK ON ", 0
fb_t_not:   .byte "NOT SAVED: ", 0
fb_t_nodrv: .byte "NOT SAVED: NO DRIVE", 0
fb_t_fbk:   .byte "FEEDBACK.FBK"
        .assert * - fb_txt < 256, error, "feedback.inc: fb_txt too long"

; the Ultimate: usave.inc, over the program's uci.inc or xdos64's library
.ifndef FB_USAVE
  .if FB_CORE
    .ifndef uci_ptr
uci_ptr = ptr
    .endif
    .ifndef XCHG
XCHG     = $CC00                ; (common/ultapi.inc: the exchange area,
XSTUB    = $CE00                ;  the stub, its "XU", the function, the
XSIG     = XSTUB - 2            ;  answer)
XFN      = XCHG+8
uci_kind = XCHG+0
uci_sn   = XCHG+4
uci_st   = XCHG+$10
    .endif
uci_detect:
        lda #0                  ; (uf_detect)
        sta XFN
        jmp XSTUB
uci_cmd:
        pha
        lda #1                  ; (uf_cmd)
        sta XFN
        pla
        jmp XSTUB
  .endif
us_rw = fb_rewind
us_by = fb_byte
        .include "usave.inc"
.else
us_rw = fb_usrw                 ; (before the program's usave.inc)
us_by = fb_usby
.endif

.ifdef FB_COPY
fb_end:
        .popseg                 ; (the program's: pushed before FBCODE)
; fb_init: the code from where it was loaded to where it runs
        .import __FBCODE_LOAD__
fb_init:
        ldx #>(fb_end - fb_run + 255)
        ldy #0
@l:     lda __FBCODE_LOAD__,y
@d:     sta fb_run,y
        iny
        bne @l
        inc @l+2
        inc @d+2
        dex
        bne @l
        rts
.endif
