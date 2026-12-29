; ===========================================================================
; ult.inc - the Ultimate library: the command interface (uci.inc) and what
; Minibench does with it, without any screen or KERNAL use, so xdos64 can
; keep it under the KERNAL (common/ultapi.inc). Built into a program with
; ULT_XDOS = 0 (ubench), and into xdos64.
;
; Every function: carry set when the Ultimate refused or did not answer
; (its status text in uci_st, uci_sn bytes). Names in ult_name (ult_nlen
; bytes), as the Ultimate's file system has them.
; ===========================================================================

        .include "uci.inc"

.ifndef ULT_OLDFW               ; 1: drive U's functions too (opendir, cd,
ULT_OLDFW = 1                   ;  up, mount, nameat: firmware before 3.15);
.endif                          ;  0: fatmnt alone mounts (ubench, 0.78)

; ult_detect: A = uci_kind (MK_...), carry clear
ult_detect:
        jsr uci_detect
        lda uci_kind
        clc
        rts

ult_cmd    = uci_cmd
ult_next   = uci_next

; ult_stop: the rest of a long answer is not wanted
ult_stop:
        lda uci_more
        beq :+
        lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
:       clc
        rts

; ult_ok: carry clear when the status text is "00"
ult_ok: lda uci_st
        cmp #'0'
        bne @no
        lda uci_st+1
        cmp #'0'
        bne @no
        clc
        rts
@no:    sec
        rts

; ult_c: the command in ult_cbuf, Y long, sent; carry set unless "00"
ult_c:  lda #<ult_cbuf
        ldx #>ult_cbuf
        jsr uci_cmd
        bcs :+
        jmp ult_ok
:       rts

.if ULT_OLDFW
; ult_opendir: the DOS target's folder, opened (then READ_DIR)
ult_opendir:
        lda #$01
        sta ult_cbuf
        lda #$13
        sta ult_cbuf+1
        ldy #2
        bne ult_c

.endif

; ult_drive: ult_drv = the bus number of the Ultimate's emulated drive an
; image goes on: the first that is on (A, else B), from GET_DRVINFO (a
; count, then type, number, on for each: A, B, then the software IEC drive
; and the rest, whose types are $0F and up); carry set when none is. With
; ULT_LOWDRV (ubench; xdos64's library has no room) the one of the two with
; the lower number: 8, when either is
ult_drive:
        lda #$04
        sta ult_cbuf
        lda #$29
        sta ult_cbuf+1
        ldy #2
        jsr ult_c
        bcs @r
.ifdef ULT_LOWDRV
        ldx #$FF
        stx ult_drv
.endif
        ldx #1
@d:     cpx uci_n
        bcs @no
        lda uci_buf,x           ; a 1541, 1571, 1581: types 0-7
        cmp #8
        bcs @no
        lda uci_buf+2,x         ; on?
        beq @n
.ifdef ULT_WANT                 ; (ult_want: 0 any, 1 A, 4 B)
        lda ult_want
        beq :+
        cpx ult_want
        bne @n
:
.endif
        lda uci_buf+1,x
.ifdef ULT_LOWDRV
        cmp ult_drv
        bcs @n
        sta ult_drv
.else
        sta ult_drv
        clc
        rts
.endif
@n:     inx
        inx
        inx
        bne @d
@no:
.ifdef ULT_LOWDRV
        lda ult_drv
        eor #$80
        asl a                   ; (carry set: one was on)
        bcc :+
        clc
        rts
:
.endif
        lda #0                  ; (no status text: "the drives are off")
        sta uci_sn
        sec
@r:     rts

; ult_with: DOS command A with ult_name from byte Y of ult_cbuf, and a NUL
ult_with:
        sta ult_cbuf+1
        lda #$01
        sta ult_cbuf
        ldx #0
:       cpx ult_nlen
        beq :+
        lda ult_name,x
        sta ult_cbuf,y
        inx
        iny
        bne :-
:       lda #0
        sta ult_cbuf,y
        iny
        jmp ult_c

.if ULT_OLDFW
; ult_cd: into the folder ult_name
ult_cd: lda #$11
        ldy #2
        bne ult_with

; ult_up: the folder above
ult_up: lda #'.'
        sta ult_name
        sta ult_name+1
        lda #2
        sta ult_nlen
        bne ult_cd

; ult_mount: the image ult_name (in the DOS target's folder) on the first
; drive that is on (ult_drv)
ult_mount:
        jsr ult_drive
        bcs :+
        lda ult_drv
        sta ult_cbuf+2
        lda #$23
        ldy #3
        bne ult_with
:       rts

; ult_nameat: ult_name = entry A of the folder, whole (READ_DIR again up to
; it)
ult_nameat:
        sta ult_step
        jsr ult_opendir
        bcs @r
        lda #$14
        sta ult_cbuf+1
        ldy #2
        lda #<ult_cbuf
        ldx #>ult_cbuf
        jsr uci_cmd
        bcs @r
@e:     lda uci_n
        beq @no
        lda ult_step
        beq @this
        dec ult_step
        lda uci_more
        beq @no
        jsr uci_next
        bcc @e
@r:     rts
@this:  ldx #1
        ldy #0
:       cpx uci_n
        bcs :+
        lda uci_buf,x
        sta ult_name,y
        inx
        iny
        bne :-
:       sty ult_nlen
        jmp ult_stop
@no:    jsr ult_stop
        sec
        rts

.endif

; ult_fatmnt: the file ult_name on the software IEC drive, mounted: 1 its
; path on the Ultimate (GET_FATNAME, firmware 3.15; older firmware answers
; $01 alone), 2 the DOS target into its folder, 3 MOUNT_DISK on the first
; drive that is on (ult_drv). ult_step: the step that failed, '0' when no
; drive is on.
ult_fatmnt:
        lda #'0'
        sta ult_step
        jsr ult_drive
        bcc :+
@r1:    rts
:
        inc ult_step            ; 1
        lda #$05                ; software IEC: GET_FATNAME, channel 2
        sta ult_cbuf
        lda #$22
        sta ult_cbuf+1
        lda #2
        sta ult_cbuf+2
        ldx #0
        ldy #3
:       cpx ult_nlen
        beq :+
        lda ult_name,x
        sta ult_cbuf,y
        inx
        iny
        bne :-
:       lda #<ult_cbuf
        ldx #>ult_cbuf
        jsr uci_cmd
        bcs @r1
        lda uci_st              ; (one byte, 0 = all right)
        beq :+
@f1:    sec
        rts
:       ldx uci_n               ; the last "/": the folder before it, the
        beq @f1                 ; file after it
        cpx #UCI_BUF
        bcs @f1
@s:     dex
        bmi @f1
        lda uci_buf,x
        cmp #'/'
        bne @s
        stx uci_len             ; (kept a moment: where the "/" is)
        ldy #0                  ; the file's name
:       inx
        cpx uci_n
        beq :+
        lda uci_buf,x
        sta ult_name,y
        iny
        bne :-
:       sty ult_nlen
        inc ult_step            ; 2: CHANGE_DIR to the folder
        ldy #0
:       cpy uci_len
        beq :+
        lda uci_buf,y
        sta ult_cbuf+2,y
        iny
        bne :-
:       cpy #0                  ; (the root: "/")
        bne :+
        lda #'/'
        sta ult_cbuf+2
        iny
:       iny
        iny
        lda #$01
        sta ult_cbuf
        lda #$11
        sta ult_cbuf+1
        jsr ult_c
        bcs @r
        inc ult_step            ; 3: the mount
        lda ult_drv
        sta ult_cbuf+2
        lda #$23
        ldy #3
        jmp ult_with
@f:     sec
@r:     rts

.if !ULT_XDOS
        .pushseg
        .segment "BSS"
ult_nlen: .res 1
ult_drv:  .res 1
ult_step: .res 1
.ifdef ULT_WANT
ult_want: .res 1
.endif
ult_name: .res UCI_BUF
ult_cbuf: .res 3+UCI_BUF+1
        .popseg
.endif
