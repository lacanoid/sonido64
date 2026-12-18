; ===========================================================================
; usave.inc - a file written into the Ultimate's own file system (its SD
; card, USB stick), through the command interface's DOS target 2 (target
; 1 is Minibench's drive U, mb/ufs.inc: its folder is not touched). For
; results to reach the developers without copying a disk: CHECKLIST's
; SEND (docs/CHECKLIST.md), ISHOWSPEED's results; tools/u64get.py fetches
; them by FTP. (docs/SYS.md, Files and drives.)
;
; us_send   A/X the file's name, Y its length (1-24; PETSCII capitals,
;           which are ASCII). Writes the program's bytes as a new file in
;           the folder US_DIR (default "/SD/RUN64/RESULTS"; each folder
;           of the path made when missing), named NAME-REL-nnn: the name
;           with run64's release (RUN64_RELEASE: the file RELEASE, put
;           into build/release.inc by the Makefile; 0.58) and a number
;           before its extension (RELEASE-0.58-007.CHK; an empty release:
;           RELEASE-007.CHK), the number the first that is not there yet,
;           001-250, so a send never overwrites another. The numbers are
;           tried with FILE_STAT, which makes nothing; the file is then
;           made with one OPEN. Any other answer stops the send (no next
;           number), and a file made but not written whole is deleted
;           again. (Until 0.63 each number was tried with an OPEN, any
;           error taken for "there already": an answer lost, the
;           Ultimate slow, made an empty file for each number, up to
;           250: RELEASE-0.60-002 ... -248.CHK, docs/CHECKLIST.md.) The release in
;           the name keeps the files of two releases apart when old ones
;           are deleted from the card and the numbers start at 001 again
;           (tools/u64get.py); the build itself (the disk's name, "run64
;           2612120708") is in the records.
;           The bytes come from two routines of the program:
;             us_rewind  the start (called once)
;             us_byte    the next byte in A, carry clear; carry set at the
;                        end (any register may change)
;           Returns carry clear: sent, us_num the number (1-250), us_fn the
;           file's name (us_fnl bytes). Carry set: A says why:
;             US_E_NOULT  no command interface (no Ultimate, or it is off
;                         in the Ultimate's menu): nothing was done
;             US_E_DIR    a folder of US_DIR could not be gone into
;             US_E_FULL   no number free, or the file could not be made
;                         (nothing left behind)
;             US_E_WRITE  writing (or closing) failed (the file deleted)
;           and uci_st (uci_sn bytes) the Ultimate's own status text.
; us_dir    the folder (US_DIR, $00 at its end). (The status lines show
;           only us_fn: "SENT: ", the folder and the name are more than
;           40 columns.)
;
; Needs: release.inc (build/: -I build), uci.inc's zero-page pointer uci_ptr (2 bytes; define it before,
; else `ptr`); uci.inc is included here unless the program has (UCI_DEFS
; and uci_cmd defined). BSS: about 160 bytes (here and uci.inc's). The
; Ultimate library is built in (uci.inc, about 300 bytes), not xdos64's:
; smaller for one program than the stub's calls, and it works without
; the core. Each command's status is read; a file opened is closed again
; whatever happens.
;
; The DOS commands (1541ultimate's command interface, dos target; as
; common/ult.inc and Scott Hutter's ultimate_dos library send them):
;   $11 CHANGE_DIR  name, $00          $16 CREATE_DIR  name, $00
;   $02 OPEN_FILE   attrib, name, $00  ($06 write + create new: fails if
;                                       the file is there)
;   $05 WRITE_DATA  $00 $00, the bytes (up to US_CHUNK a command)
;   $03 CLOSE_FILE
;   $08 FILE_STAT   name, $00          ("82,FILE NOT FOUND": not there)
;   $09 DELETE_FILE name, $00
; Each command is sent only when the interface is idle (one pushed while
; busy is refused, an error bit), and its answer waited for up to 10
; seconds (UCI_LONG: uci.inc's second is too short for an SD card's
; slow moments); none: the status "NO ANSWER".
; Untested on a real Ultimate when written (2026-12-12): VICE has no
; command interface.
; ===========================================================================

.ifndef US_DIR
.define US_DIR "/SD/RUN64/RESULTS"
.endif
US_TARGET = 2                   ; the DOS target (1: Minibench's drive U)
US_CHUNK  = 124                 ; bytes a WRITE_DATA command
US_MAXN   = 250                 ; the numbers tried
.ifndef US_HAVEREL               ; (the includer has release.inc: RUN64)
        .include "release.inc"  ; RUN64_RELEASE (the Makefile makes it)
.endif
US_RLN    = .strlen(RUN64_RELEASE)
        .assert US_RLN < 8, error, "usave.inc: RELEASE too long"
US_E_NOULT = 0
US_E_DIR   = 1
US_E_FULL  = 2
US_E_WRITE = 3

.ifndef uci_cmd
UCI_LONG = 10                   ; (uci.inc: an answer waited for 10 s)
        .include "uci.inc"
.endif

us_send:
        sta uci_ptr             ; the name, kept
        stx uci_ptr+1
        cpy #25
        bcc :+
        ldy #24
:       sty us_nml
        jsr us_name             ; us_fn: NAME-REL-nnn.EXT   (the number
        jsr uci_detect          ;  later: us_dig)          ; an Ultimate's command interface?
        lda uci_kind
        bne :+
        lda #0                  ; (no status text)
        sta uci_sn
        lda #US_E_NOULT
        sec
        rts
:       lda #'/'                ; the folders: from the root, each one
        sta us_cbuf+2           ;  made (an error ignored: it may be
        ldy #3                  ;  there) and gone into
        jsr us_cd
        bcs @dir
        ldx #1                  ; X: in us_dir, past the "/"
@comp:  lda us_dir,x
        beq @file
        ldy #2                  ; the folder's name into the command
:       lda us_dir,x
        beq :+
        cmp #'/'
        beq :+
        sta us_cbuf,y
        inx
        iny
        bne :-
:       stx us_x
        sty us_y
        lda #0
        sta us_cbuf,y
        iny
        lda #$16                ; CREATE_DIR name, $00
        jsr us_cmd
        ldy us_y
        jsr us_cd               ; CHANGE_DIR name, $00 (the name still there)
        bcs @dir
        ldx us_x
        lda us_dir,x
        beq @file
        inx                     ; (past the "/")
        bne @comp
@dir:   lda #US_E_DIR
        sec
        rts
@file:  lda #0                  ; the first number free: asked with
        sta us_num              ;  FILE_STAT, which makes nothing (an
@try:   inc us_num              ;  OPEN to try a number would make the
        lda us_num              ;  file even when its answer is lost)
        cmp #US_MAXN+1
        bcs @all
        jsr us_dig              ; the number into us_fn
        ldy #2
        jsr us_nm
        lda #$08                ; FILE_STAT name, $00
        jsr us_cmd
        bcc @try                ; "00": there, the next number
        lda uci_sn              ; "82,FILE NOT FOUND": free; any other
        beq @full               ;  answer (or none): stopped, the
        lda uci_st              ;  status says why
        cmp #'8'
        bne @full
        lda uci_st+1
        cmp #'2'
        bne @full
        lda #$06                ; OPEN_FILE write + create new, once
        sta us_cbuf+2
        ldy #3
        jsr us_nm
        lda #$02
        jsr us_cmd
        bcs @ofail              ; (not made, or no answer: cleaned up)
        jsr us_rewind           ; the bytes, in chunks
@chunk: ldy #4
:       sty us_y
        jsr us_byte
        ldy us_y
        bcs @last
        sta us_cbuf,y
        iny
        cpy #4+US_CHUNK
        bcc :-
        jsr us_wr
        bcs @werr
        jmp @chunk
@last:  cpy #4
        beq @close
        jsr us_wr
        bcs @werr
@close: ldy #2                  ; CLOSE_FILE
        lda #$03
        jsr us_cmd
        bcs @werr
        clc
        rts
@all:   lda #0                  ; (every number taken: no status)
        sta uci_sn
@full:  lda #US_E_FULL
        sec
        rts
@ofail: jsr us_clean
        bcs @full
@werr:  jsr us_clean            ; not written whole: closed, deleted
        lda #US_E_WRITE
        sec
        rts

; us_clean: the file closed and deleted again (a file made and not
; written whole is not left behind), the status of what failed kept;
; carry set
us_clean:
        ldx uci_sn              ; the status kept (in us_cbuf past
        stx us_x                ;  the name)
        dex
        bmi :++
:       lda uci_st,x
        sta us_cbuf+64,x
        dex
        bpl :-
:       ldy #2                  ; CLOSE_FILE (an error ignored: "84,NO
        lda #$03                ;  FILE TO CLOSE")
        jsr us_cmd
        ldy #2                  ; DELETE_FILE name, $00 (the number was
        jsr us_nm               ;  free a moment ago: only ours to delete)
        lda #$09
        jsr us_cmd
        ldx us_x
        stx uci_sn
        dex
        bmi :++
:       lda us_cbuf+64,x
        sta uci_st,x
        dex
        bpl :-
:       sec
        rts

; us_nm: us_fn into us_cbuf from Y, $00 after it; Y the command's length
us_nm:  ldx #0
:       lda us_fn,x
        sta us_cbuf,y
        inx
        iny
        cpx us_fnl
        bcc :-
        lda #0                  ; ($00 at the end, as ult.inc's commands)
        sta us_cbuf,y
        iny
        rts

; us_wr: WRITE_DATA, the bytes in us_cbuf from 4, Y the command's length
us_wr:  lda #$00
        sta us_cbuf+2
        sta us_cbuf+3
        lda #$05
; us_cmd: DOS command A, its bytes in us_cbuf from 2, Y the length; carry
; set unless the Ultimate answers "00"
us_cmd: sta us_cbuf+1
        sty us_cl
        jsr uci_wait_idle       ; (a command only when idle: one sent
        bcs @lost               ;  while busy is refused)
        lda #US_TARGET
        sta us_cbuf
        lda #<us_cbuf
        ldx #>us_cbuf
        ldy us_cl
        jsr uci_cmd
        bcs @lost
        lda uci_st
        cmp #'0'
        bne @no
        lda uci_st+1
        cmp #'0'
        bne @no
        clc
        rts
@no:    sec
        rts
@lost:  ldx #us_tlost-us_lost-1 ; no answer: the status "NO ANSWER"
:       lda us_lost,x
        sta uci_st,x
        dex
        bpl :-
        lda #us_tlost-us_lost
        sta uci_sn
        sec
        rts
us_lost: .byte "NO ANSWER"
us_tlost:

; us_cd: CHANGE_DIR, the name in us_cbuf from 2 to Y, then $00
us_cd:  lda #0
        sta us_cbuf,y
        iny
        lda #$11
        jmp us_cmd

; us_name: us_fn = the name (uci_ptr, us_nml bytes) with "-", the
; release and "-" (none: only "-") and room for the number (us_dp)
; before its extension (the last "."; none: at the end)
us_name:
        ldy us_nml              ; the last "."
:       dey
        bmi :+
        lda (uci_ptr),y
        cmp #'.'
        bne :-
        tya
        bpl :++
:       lda us_nml
:       sta us_dot
        ldx #0
        ldy #0
:       cpy us_dot
        beq :+
        lda (uci_ptr),y
        sta us_fn,x
        inx
        iny
        bne :-
:       lda #'-'
        sta us_fn,x
        inx
.if US_RLN > 0
        ldy #0                  ; the release and "-"
:       lda us_rel,y
        sta us_fn,x
        inx
        iny
        cpy #US_RLN+1
        bcc :-
.endif
        stx us_dp               ; the number's three digits (us_dig)
        inx
        inx
        inx
        ldy us_dot              ; the extension
:       cpy us_nml
        bcs :+
        lda (uci_ptr),y
        sta us_fn,x
        inx
        iny
        bne :-
:       stx us_fnl
        rts

; us_dig: us_num's three digits into us_fn at us_dp
us_dig: ldy us_dp
        lda us_num
        ldx #'0'-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        sta us_fn,y
        iny
        pla
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        sta us_fn+1,y
        txa
        sta us_fn,y
        rts

us_dir: .byte US_DIR, 0
.if US_RLN > 0
us_rel: .byte RUN64_RELEASE, '-'
.endif

        .pushseg
        .segment "BSS"
us_nml:  .res 1                 ; the name's length (the name: uci_ptr)
us_fn:   .res 24+1+US_RLN+1+3   ; the file's name: NAME-REL-nnn.EXT
us_fnl:  .res 1
us_num:  .res 1
us_dot:  .res 1
us_dp:   .res 1                 ; the number's place in us_fn
us_x:    .res 1
us_y:    .res 1
us_cl:   .res 1                 ; (us_cmd: the command's length)
us_cbuf: .res 4+US_CHUNK        ; a command
        .popseg
