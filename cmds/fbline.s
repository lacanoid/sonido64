; ===========================================================================
; fbline.s - FBLINE, the feedback line (docs/FEEDBACK.md): typed, the
; record made and sent to the Ultimate, or saved on the drive. One copy
; on the disk for every program: a program built with FEEDBACK
; (common/feedback.inc) catches C= + B (or the click on its corner), then
; loads this file at FB_MOD ($C100-$CBFF, EDITOR: what was there is kept
; under the KERNAL meanwhile and put back) and calls it with A/X its
; parameters:
;   +0  the program's name and version (an address: PETSCII, 0 at the end)
;   +2  the drive it came from
;   +3  COL_EDIT, +4 COL_SEL (the program's theme: the field, the cursor)
;   +5  a text to send at once (an address: PETSCII, 0 at the end), read
;       only when bit 7 of +2 is set (feedback.inc's fb_text: UILAB's like
;       buttons): it is shown in the field and sent, nothing typed
; Returns carry set when the record was sent or saved.
; The lowest FB_NR rows (20-24) are kept, then become the field: "@" and
; up to FB_MAX characters over the five rows (common/lineed.inc: CRSR
; left and right, HOME, DEL, typing inserts; fb_more: INST, CLR, CRSR up
; and down; RETURN sends, RUN/STOP cancels). The text always fits the
; field (FB_MAX), so it never scrolls. The answer on the status line ("SENT", "SAVED", "NOT SAVED:"
; and the drive's words) for 2 seconds or until a key; then the rows are
; put back as they were and it returns; registers changed. Zero page:
; TAPE1 ($B2-$B3, the tape's), kept and given back, for usave.inc and
; uci.inc.
;
; The record (PETSCII; tools/fbread.py reads it):
;   RUN64 FEEDBACK 1 CR        the kind and its version
;   NAME VERSION CR            the program's
;   DISKNAME Dn CR             the build: the name of the disk in the drive
;                              the program came from (VOLNAME), the drive
;   THE TEXT TYPED CR          (one line, up to FB_MAX characters)
;   1000 bytes                 the screen as it was before the field
; Sent: /SD/RUN64/RESULTS/FEEDBACK-REL-nnn.FBK (common/usave.inc, the
; command interface built in; REL run64's release, FEEDBACK-0.58-001.FBK);
; else, or when that fails, added
; at the end of the SEQ file FEEDBACK on the drive (made when not there).
; ===========================================================================

        .include "sys.inc"

.define FBLINE_VERSION "0.02"   ; (0.02: INST, CLR, CRSR up and down; in
                                ;  the hint, the field still empty)

FB_MOD   = $C100                ; (common/feedback.inc, fbline.cfg)
FB_NR    = 5                    ; the rows of the field (the lowest)
FB_NC    = FB_NR * 40           ;  its cells
FB_MAX   = FB_NC - 2            ; characters typed ("@", the cursor at the end)
FB_IDN   = 24                   ; the program's name and version: at most
FB_PN    = 7                    ; the parameters' bytes (+5: fb_text's;
                                ;  read past an older program's 5, not used)
SCREEN   = $0400
FB_TOP   = SCREEN + (25-FB_NR)*40 ; the field
FB_CTOP  = $D800 + (25-FB_NR)*40  ;  its colours
FB_ROW   = SCREEN + 24*40       ; the status line
FB_LF    = 13                   ; the file (listing, FEEDBACK)
FB_LFC   = 12                   ; the drive's command channel
FB_SPACE = $A0                  ; a space, as fb_code gives it

        .segment "LOADADDR"
        .word FB_MOD
        .segment "CODE"
        .assert * = FB_MOD, error, "FBLINE: not at FB_MOD"

; The first bytes are also a BASIC line, for when FBLINE is started as a
; program (opened in Bench's BIN, LOAD"FBLINE",8 and RUN: loaded at the
; start of BASIC, it ran its code as BASIC and crashed, the user: "feedback
; seems to crash when activated from bench"). A program calls FB_MOD: the
; JMP. Loaded to $0801 and RUN, the same bytes read as a line (the link
; $xx4C, re-made by the load; the line number 193, $C1), which prints
; FEEDBACK and ends; the launcher then goes back to the shell (20 bytes).
fb_stub:
        jmp fb_main             ; the link and the line number's low byte
        .byte 0                 ; the line number's high byte
        .byte $99, $22, "FEEDBACK", $22, ":", $80, 0
        .byte 0, 0              ; the program's end
        .assert <fb_main <> 0, error, "FBLINE: the link's high byte 0"
        .assert >fb_main = $C1, error, "FBLINE: the line number not 193"

fb_main:
        sta @p+1                ; the parameters, copied
        stx @p+2
        ldx #FB_PN-1
@p:     lda $FFFF,x
        sta fb_par,x
        dex
        bpl @p
        lda fb_drv              ; bit 7: the text given, sent at once
        asl a
        ror fb_auto
        lsr a
        sta fb_drv
        lda #0
        sta fb_res
        lda TAPE1               ; (usave.inc's pointer: kept)
        pha
        lda TAPE1+1
        pha
        jsr fb_type             ; the text typed (carry set: cancelled)
        bcs :+
        jsr fb_send
        jsr fb_wait             ; the answer shown
:       ldx #FB_NC-1            ; the rows back
:       lda fb_rows,x
        sta FB_TOP,x
        dex
        cpx #$FF
        bne :-
        ldx #FB_NC/2-1          ; their colours (two a byte; colour RAM
:       lda fb_rcol,x           ;  keeps the low four bits)
        sta FB_CTOP,x
        lsr a
        lsr a
        lsr a
        lsr a
        sta FB_CTOP+FB_NC/2,x
        dex
        bpl :-
        lda #0
        sta NDX
        pla
        sta TAPE1+1
        pla
        sta TAPE1
        lda fb_res              ; carry set: sent or saved
        lsr a
        rts

; fb_type: the rows kept, the field typed; carry set: RUN/STOP
fb_type:
        ldx #FB_NC-1
:       lda FB_TOP,x
        sta fb_rows,x
        dex
        cpx #$FF
        bne :-
        ldx #FB_NC/2-1          ; their colours, two a byte (the second
:       lda FB_CTOP+FB_NC/2,x   ;  half's in the high four bits)
        asl a
        asl a
        asl a
        asl a
        sta fb_i
        lda FB_CTOP,x
        and #$0F
        ora fb_i
        sta fb_rcol,x
        dex
        bpl :-
        lda #0
        sta NDX
        sta le_len
        bit fb_auto             ; a text given: copied in (fb_text)
        bpl @le
        lda fb_tx
        sta @rd+1
        lda fb_tx+1
        sta @rd+2
        ldx #0
@rd:    lda $FFFF,x
        beq :+
        sta fb_line,x
        inx
        cpx #FB_MAX
        bcc @rd
:       stx le_len
@le:    lda #FB_MAX
        sta le_max
        jsr le_init
@draw:  ldx #FB_NC-1            ; "@", the text, the cursor
:       lda #FB_SPACE
        sta FB_TOP,x
        lda fb_ced
        sta FB_CTOP,x
        dex
        cpx #$FF
        bne :-
        lda #$80                ; (@: $80 + its screen code, 0)
        sta FB_TOP
:       inx
        cpx le_len
        beq :+
        lda fb_line,x
        jsr fb_code
        sta FB_TOP+1,x
        bne :-
:       ldx le_pos
        lda fb_csel
        sta FB_CTOP+1,x
        lda le_len
        bne @key
        ldx #fb_t_hint-fb_txt   ; empty: what to do
        ldy #3
        jsr fb_puts
@key:   bit fb_auto             ; (given: sent as it is)
        bmi @send
        jsr GETIN
        beq @key
        cmp #13
        beq @send
        cmp #3                  ; RUN/STOP
        beq @r
        jsr le_key              ; CRSR, HOME, DEL
        bcc @draw
        jsr fb_more             ; INST, CLR, CRSR up and down
        bcc @draw
        cmp #$20                ; (PETSCII $20-$5F: what the drive and
        bcc @key                ;  the reader know)
        cmp #$60
        bcs @key
        jsr le_type
        jmp @draw
@send:  ldx le_len              ; empty, or only spaces: cancelled
:       dex                     ;  (the user: "DO NOT SEND EMPTY
        bmi @r                  ;  FEEDBACK"; carry set by the CMP #13)
        lda fb_line,x
        cmp #' '
        beq :-
        ldx le_pos              ; (the text stays while it is sent)
        lda fb_ced
        sta FB_CTOP+1,x
        clc
@r:     rts

; fb_more: A a key: INST a space at the cursor (the cursor stays), CLR
; the cursor to the end, CRSR up and down a row (40) back and on (the
; start, the end at most); carry clear when done, else set (A kept)
fb_more:
        ldx le_pos
        cmp #$94                ; INST
        bne @c
        lda #' '
        jsr le_type             ; (full: nothing)
        stx le_pos
        clc
        rts
@c:     cmp #$93                ; CLR
        beq @e
        cmp #$91                ; CRSR up
        bne @d
        txa
        sbc #40                 ; (carry set)
        bcs @set
        lda #0
        beq @set
@d:     cmp #$11                ; CRSR down
        bne @no
        txa
        adc #40-1               ; (carry set)
        cmp le_len
        bcc @set
@e:     lda le_len
@set:   sta le_pos
        clc
        rts
@no:    sec
        rts

; fb_wait: 2 seconds, or until a key
fb_wait:
        lda #120
        sta fb_i
:       lda TIME+2
:       cmp TIME+2
        beq :-
        jsr GETIN
        bne :+
        dec fb_i
        bne :--
:       rts

fb_send:
        lda #0
        sta fb_tn
        ldx #fb_t_head-fb_txt   ; "RUN64 FEEDBACK 1", the program
        jsr fb_tadd
        lda fb_par              ; its name and version
        sta @id+1
        lda fb_par+1
        sta @id+2
        ldx #0
@id:    lda $FFFF,x
        beq :+
        jsr fb_tput
        inx
        cpx #FB_IDN
        bcc @id
:       lda #13
        jsr fb_tput
        lda #FB_LFC             ; the drive's command channel
        ldx fb_drv
        ldy #15
        jsr SETLFS
        lda #0
        jsr SETNAM
        jsr OPEN
        lda #5                  ; the build: the disk's name, from the
        ldx #<fb_t_dir          ;  header of a listing that matches no
        ldy #>fb_t_dir          ;  file ($:Q#Q: two lines, quick)
        jsr SETNAM
        ldy #0                  ; (as LOAD: the listing)
        jsr fb_fopsa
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
        lda #'D'
        jsr fb_tput
        lda fb_drv              ; the drive: 8-19
        cmp #10
        bcc :+
        pha
        lda #'1'
        jsr fb_tput
        pla
        sbc #10
:       ora #'0'
        jsr fb_tput
        lda #13
        jsr fb_tput
        ldx le_len              ; the text typed, a CR after it (us_byte)
        lda #13
        sta fb_line,x
        inx
        txa
        clc
        adc #<fb_line
        sta fb_elo+1
        lda #>fb_line
        adc #0
        sta fb_ehi+1
        lda fb_tn
        clc
        adc #<fb_tb
        sta fb_elo
        lda #>fb_tb
        adc #0
        sta fb_ehi
        lda #<fb_t_fbk          ; the Ultimate: /SD/RUN64/RESULTS/
        ldx #>fb_t_fbk          ;  FEEDBACK-REL-nnn.FBK
        ldy #12
        jsr us_send
        ldx #fb_t_sent-fb_txt   ; "SENT"
        bcc @msg
        lda #12                 ; else the drive: FEEDBACK,S,A (added at
        ldx #<fb_t_app          ;  the end)
        ldy #>fb_t_app
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        beq @wr
        jsr fb_fclose           ; (62: not there yet) made
        lda #12                 ; FEEDBACK,S,W
        ldx #<fb_t_new
        ldy #>fb_t_new
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        bne @err
@wr:    ldx #FB_LF
        jsr CHKOUT
        jsr us_rewind
:       jsr us_byte
        bcs :+
        jsr CHROUT
        jmp :-
:       jsr fb_fclose
        jsr fb_ok
        bne @err
        ldx #fb_t_saved-fb_txt  ; "SAVED"
@msg:   inc fb_res              ; (SENT, SAVED)
        jsr fb_msg
        jmp @cl
@nodrv: lda #0
        sta fb_esn
@err:   ldx #fb_t_not-fb_txt    ; "NOT SAVED: " the drive's words
        jsr fb_msg
        ldx #0
:       cpx fb_esn
        beq @cl
        lda fb_es,x
        jsr fb_code
        sta FB_TOP,y
        inx
        iny
        cpy #FB_NC
        bcc :-
@cl:    jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
        lda #FB_LFC
        jmp CLOSE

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

; fb_msg: the status line cleared, the text at fb_txt+X on it; Y after
; (from FB_TOP)
fb_msg: ldy #39
        lda #FB_SPACE
:       sta FB_ROW,y
        dey
        bpl :-
        ldy #FB_ROW-FB_TOP
; fb_puts: the text at fb_txt+X (to its 0) at FB_TOP+Y
fb_puts:
:       lda fb_txt,x
        beq @r
        jsr fb_code
        sta FB_TOP,y
        inx
        iny
        bne :-
@r:     rts

; fb_code: PETSCII A -> the code on the screen ($80 + the screen code)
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

; fb_fopen: OPEN FB_LF,drive,2, the name A/X/Y as SETNAM's, then the
; drive's status read (fb_es); carry set: no drive
fb_fopen:
        jsr SETNAM
        ldy #2
fb_fopsa:                       ; (Y the secondary address)
        lda #FB_LF
        ldx fb_drv
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr fb_err
        clc
:       rts

; fb_fclose: the file closed, the drive's status read
fb_fclose:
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

; us_rewind, us_byte: the record, a byte at a time (for usave.inc and the
; drive): four parts (fb_rlo/hi to fb_elo/hi): the text, the line typed
; and its CR, the screen above the field, the field's rows as they were
us_rewind:
        lda #$FF
        sta fb_ph
fb_part:                        ; the next part; carry set: none
        inc fb_ph
        ldx fb_ph
        cpx #4
        bcs @r
        lda fb_rlo,x
        sta us_rd+1
        lda fb_rhi,x
        sta us_rd+2
@r:     rts
us_byte:
        ldx fb_ph
        lda us_rd+1
        cmp fb_elo,x
        bne us_rd
        lda us_rd+2
        cmp fb_ehi,x
        bne us_rd
        jsr fb_part
        bcc us_byte
        rts
us_rd:  lda SCREEN
        inc us_rd+1
        bne :+
        inc us_rd+2
:       clc
        rts

fb_rlo:     .byte <fb_tb, <fb_line, <SCREEN, <fb_rows
fb_rhi:     .byte >fb_tb, >fb_line, >SCREEN, >fb_rows
fb_elo:     .byte 0, 0, <FB_TOP, <(fb_rows+FB_NC)   ; (the first two: set
fb_ehi:     .byte 0, 0, >FB_TOP, >(fb_rows+FB_NC)   ;  by fb_ends)

fb_txt:
fb_t_hint:  .byte "FBLINE ", FBLINE_VERSION, " RETURN SENDS STOP CANCELS", 0
fb_t_head:  .byte "RUN64 FEEDBACK 1", 13, 0
fb_t_sent:  .byte "SENT", 0
fb_t_saved: .byte "SAVED", 0
fb_t_not:   .byte "NOT SAVED: ", 0
fb_t_dir:   .byte "$:Q#Q"
fb_t_app:   .byte "FEEDBACK,S,A"
fb_t_new:   .byte "FEEDBACK,S,W"
fb_t_fbk:   .byte "FEEDBACK.FBK"

; the Ultimate: usave.inc over its own uci.inc (no xdos64 needed); the
; answers over the command being sent (it has gone by then)
LE_BUF = fb_line                ; the line editor (one field)
        .include "lineed.inc"

uci_ptr = TAPE1
UCI_EXT = 1
UCI_SMALL = 1                   ; (0.02: room for INST, CLR, CRSR up, down)
        .include "usave.inc"
        .segment "BSS"
uci_kind: .res 1
uci_len:  .res 1
uci_n:    .res 1
uci_more: .res 1
uci_sn:   .res 1
uci_st:   .res UCI_ST
uci_buf = us_cbuf               ; (UCI_BUF bytes: the answers, unused)

fb_par:                         ; the parameters
          .res 2
fb_drv:   .res 1
fb_ced:   .res 1                ; COL_EDIT
fb_csel:  .res 1                ; COL_SEL
fb_tx:    .res 2                ; the text given (with bit 7 of the drive)
          .assert * - fb_par = FB_PN, error, "fb_par"
fb_line:  .res FB_MAX+1         ; the text typed (and its CR)
fb_rows:  .res FB_NC            ; the field's rows as they were
fb_rcol:  .res FB_NC/2          ;  their colours, two a byte
fb_tb:    .res 17 + FB_IDN+1 + 16+5 ; the record's first three lines
fb_tn:    .res 1
fb_auto:  .res 1                ; bit 7: the text given, not typed
fb_res:   .res 1                ; 1: sent or saved
fb_i:     .res 1
fb_ph:    .res 1
fb_es     = us_fn               ; the drive's status (32 bytes; after
                                ;  us_send, or before it builds us_fn)
fb_esn:   .res 1
          .assert us_fnl - us_fn >= 32, error, "fb_es: us_fn too short"
          .assert * <= $CC00, error, "FBLINE: past $CBFF (CORE)"
