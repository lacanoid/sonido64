; ===========================================================================
; boot - a program or a whole disk booted from the shell, as Minibench's
; B (docs/MINIBENCH.md, Booting a program): a reset, then it is loaded and
; run on a machine as empty as after power-on. Nothing comes back.
;
;   BOOT NAME [/Dn]   a program (NAME.R64 too): loaded and run
;                     a disk image: in an Ultimate's IEC drive mounted on
;                     its drive 8, in drive 8 (sd2iec) gone into; then the
;                     disk's first program loaded and run
;   BOOT              the disk in drive 8 (Bench's SHIFT + B); BOOT 9: or
;                     BOOT /D9 the one in drive 9
;   BOOT /F           run64 itself, from where it runs, all of it loaded
;                     again: what the core keeps in the REU (the shells, the
;                     programs, the assigns, the clipboard) is dropped, and
;                     nothing else there; /F after a name or drive too
;
; NAME is looked for on the current drive (CLI's; else the one BOOT came
; from), on drive n, as 9:NAME, or by an assign, M:NAME; //PATH/:NAME and patterns as the drive
; takes them. It is looked up first: not there, or neither a program nor
; an image, and nothing is reset. The stub: common/bootstub.inc.
; ===========================================================================

        .include "sys.inc"
        .include "keep.inc"
        .include "proginfo.inc"
        .include "cartstub.inc"
.ifndef MOUNT
HM_NOCODE = 1
        .include "home.inc"     ; (HM_ alone)
.endif
ULT_XDOS = 0                    ; (the library built in: CLI alone has none)
ULT_OLDFW = 0
ULT_LOWDRV = 1
        .include "ultapi.inc"

.define BOOT_VERSION "0.03"
.ifdef MOUNT                    ; (cmds/mount.s: this source, no reset)
.define ARGS_TEMPLATE "NAME,/A,/B,/D/N"
ULT_WANT = 1
AN_D = 3
.else
.define ARGS_TEMPLATE "NAME,/D/N,/F"
AN_D = 1
AN_F = 2
.endif

KEY_RETURN = $0D
KEY_UP  = $91                   ; (the stub)
U64_TURBO = $D031
NAMEW   = 64
N_SIG   = $CF00                 ; the nucleus: "XD"
REU_CMD = $DF01                 ; the REU's registers
REU_C64 = $DF02
REU_REU = $DF04
REU_LEN = $DF07
REU_CTL = $DF0A
EBR_N   = 8                     ; the EBR's bytes looked at (docs/XDOS.md,
EBR_RES = 7                     ;  The EBR); this one: the layout of what the
                                ;  core keeps

        .segment "ZEROPAGE"
ptr:    .res 2                  ; (uci.inc)

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
.ifdef MOUNT
        prog_info "+PNCEIOA #T", ARGS_TEMPLATE
.else
        prog_info "+PNCEIOATK #T", ARGS_TEMPLATE
.endif
ARGS_TMPL = pi_tmpl

        .segment "CODE"
.ifdef MOUNT
start:  lda #0
        sta bad
        jsr boot1
        lda bad                 ; what went wrong stays to be read: Bench
        beq @r                  ;  draws its screen at once
        lda k_sig
        cmp #'S'
        bne @r
        lda k_id
        cmp #'M'
        bne @r
        ldx #t_key-t_msg
        jsr msgr
        lda #0
        sta NDX
:       jsr GETIN
        beq :-
@r:     rts
boot1:  lda FA                  ; the drive: CLI's current one, else MOUNT's
.else
start:  lda FA                  ; the drive: CLI's current one, else BOOT's
.endif
        ldx k_sig
        cpx #'S'
        bne :+
        ldx k_id
        cpx #'A'
        bne :+
        lda k_state
:       cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr args_read
        bcc :+
        rts
:       lda arg_given
        and #1<<AN_D            ; /Dn
        beq :+
        lda arg_at+AN_D
        sta drive
:       lda arg_given
        lsr a
        bcs named
.ifdef MOUNT
        jmp drives
.else
        ldx arg_given           ; BOOT: the disk in drive 8; /D9: in 9
        cpx #1<<AN_F
        beq again
        cpx #0
        bne @chk
        lda #8
        sta drive
@chk:   jsr drv_ok
        bcs @br
        jmp disk
@br:    rts

; again: BOOT /F alone: RUN64 in home, or the disk the system is from
again:  lda HM_MARK
        cmp #HM_SET
        bne @disk
        lda HM_DRV
        sta drive
        lda #'/'
        sta nm
        sta nm+1
        ldx #0
:       lda HM_PATH,x
        sta nm+2,x
        inx
        cpx HM_LEN
        bcc :-
        ldy #0
:       lda t_run,y
        sta nm+2,x
        inx
        iny
        cpy #RUN_N
        bcc :-
        inx
        inx
        stx nl
        jmp named2
@disk:  lda #8
        ldx k_sig
        cpx #'S'
        bne :+
        lda k_shdev
:       sta drive
        jsr drv_ok
        bcs @r
        jmp disk
@r:     rts
.endif

named:  ldx arg_at              ; the name; "9:" before it the drive
        ldy arg_len
        jsr number
        ldy #0
:       cpy ln
        beq :+
        lda BUF,x
        sta nm,y
        inx
        iny
        cpy #NAMEW-5
        bcc :-
:       sty nl
        jsr assign
named2: jsr drv_ok
        bcs @r
        lda nl                  ; "9:" alone: its disk
        bne :+
        jmp disk
:       jsr find
        bcc @got
        bne @r                  ; (told)
        ldy nl                  ; not there, no "." in it: NAME.R64
:       lda nm-1,y
        cmp #'.'
        beq @no
        dey
        bne :-
        ldy nl
        ldx #0
:       lda t_r64,x
        sta nm,y
        iny
        inx
        cpx #4
        bcc :-
        sty nl
        jsr find
        bcc @got
        bne @r
@no:    ldx #t_nof-t_msg        ; ?FILE NOT FOUND
        jmp msgr
@r:     rts
@got:   jsr is_image
        bcc :+
        jmp image
:
.ifdef MOUNT
        ldx #t_what-t_msg
        jmp msgr
.else
        lda ftype
        cmp #'P'
        beq :+
        ldx #t_what-t_msg
        jmp msgr
:       lda nl
        cmp #BL_NAME+1
        bcs :+
        jmp go
:       ldx #t_long-t_msg
        jmp msgr
.endif

; image: a disk image: mounted on drive 8, or gone into there
image:  jsr uci_detect
        lda uci_kind
        beq @cd
        lda UCI_IEC_ID
        cmp drive
        beq @mount
@cd:
.ifndef MOUNT
        lda drive
        cmp #8
        beq :+
        ldx #t_on8-t_msg
        jmp msgr
:
.endif
        lda #'D'                ; CD:NAME, CD//PATH/:NAME
        jsr spec
        lda #'C'
        sta cmd
        lda sl
        ldx #<cmd
        ldy #>cmd
        jsr status              ; (sent; the answer, told when bad)
        bcs :+
.ifdef MOUNT
        ldx #t_in-t_msg         ; "OPEN ON DRIVE 9"
        jsr msg
        lda drive
        jmp num_cr
.else
        jmp disk
.endif
:       ldx #t_nocd-t_msg       ; (after the drive's words)
        jmp msgr
@mount: ldy nl
        sty ult_nlen
:       lda nm-1,y
        sta ult_name-1,y
        dey
        bne :-
.ifdef MOUNT
        lda arg_given           ; /A, /B: that drive, else as BOOT
        and #2|4
        beq :+
        cmp #4                  ; (1: A, 4: B)
        beq :+
        lda #1
:       sta ult_want
.endif
        jsr ult_fatmnt
        bcc @ok
        lda ult_step            ; '0': the Ultimate's drives are off
        cmp #'0'
        bne :+
        ldx #t_off-t_msg
        jmp msgr
:       ldx #t_nomt-t_msg       ; the step, the Ultimate's words
        jsr msg
        lda ult_step
        jsr CHROUT
        lda #' '
        jsr CHROUT
        ldy #0
        lda uci_st
        cmp #'0'
        bcc @e
:       cpy uci_sn
        bcs @e
        lda uci_st,y
        jsr CHROUT
        iny
        bne :-
@e:     lda #KEY_RETURN
        jmp CHROUT
.ifdef MOUNT
@ok:    ldx #t_ok-t_msg         ; "MOUNTED ON DRIVE 8"
        jsr msg
        lda ult_drv
        jsr num_cr
.else
@ok:    lda ult_drv
        cmp #8
        beq :+
        ldx #t_no8-t_msg
        jmp msgr
:
.endif
        ldx #30                 ; half a second for the drive
@w:     lda TIME+2
:       cmp TIME+2
        beq :-
        dex
        bne @w
.ifdef MOUNT
        rts

; num_cr: A in decimal (0-99), a RETURN
num_cr: ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #10+'0'
        cpx #'0'
        beq :+
        pha
        txa
        jsr CHROUT
        pla
:       jsr CHROUT
        lda #KEY_RETURN
        jmp CHROUT

; drives: MOUNT alone: the Ultimate's drives A and B: "A ON  8 1541"
drives: jsr uci_detect
        lda uci_kind
        beq @nu
        jsr ult_drive           ; (GET_DRVINFO's answer in uci_buf; carry
        lda uci_n               ;  set too when both are off)
        beq @nu
        ldx #1
@d:     cpx uci_n
        bcs @r
        lda uci_buf,x
        cmp #8                  ; (0-7: a 1541, 1571, 1581)
        bcs @r
        stx t
        lda #'A'
        cpx #1
        beq :+
        lda #'B'
:       jsr CHROUT
        ldx t
        lda uci_buf+2,x
        beq :+
        ldx #t_on-t_msg
        .byte $2C
:       ldx #t_of-t_msg
        jsr msg
        ldx t
        lda uci_buf,x
        cmp #3
        bcs @num
        asl a
        asl a
        adc uci_buf,x           ; x 5
        adc #t_41-t_msg
        tax
        jsr msg
        lda #' '
        jsr CHROUT
@num:   ldx t
        lda uci_buf+1,x
        jsr num_cr
        ldx t
        inx
        inx
        inx
        cpx #7                  ; (A and B)
        bcc @d
@r:     rts
@nu:    ldx #t_nou-t_msg
        jmp msgr
.else
        lda #8
        sta drive
.endif
; disk: the disk in the drive: its directory read first
disk:
.ifdef MOUNT                    ; ("9:": no name)
        ldx #t_nof-t_msg
        jmp msgr
.else
        lda #1
        ldx #<t_dir
        ldy #>t_dir
        jsr dir
        bcs @r
        jsr dir_end
        bcs @r
        lda #0
        sta nl
        beq go
@r:     rts
.endif

; drv_ok: carry set: drive is not 8-30, told
drv_ok: lda drive
        cmp #8
        bcc @bd
        cmp #31
        bcc @r
@bd:    ldx #t_drv-t_msg
        jsr msgr
        sec
@r:     rts

.ifndef MOUNT
; go: the program nm (nl; 0: the disk) on drive: booted, as mb/boot.inc's
; boot_2
go:     jsr uci_detect          ; 1 MHz, as after a reset
        lda uci_kind
        cmp #MK_U64
        bne :+
        lda #0
        sta U64_TURBO
:       jsr sid_off
        jsr keys_up
        sei
        lda #0
        jsr left
        jsr fresh
        lda #0
        sta k_sig               ; no shell, no core: nothing of ours
        sta N_SIG
        tax
:       lda bs_img,x
        sta CART_COLD,x
        lda bs_img+BS_N-256,x
        sta CART_COLD+BS_N-256,x
        inx
        bne :-
        jsr go_drv
        ldx nl
        stx BS_LEN
        beq :++
:       lda nm-1,x
        sta BS_NAME-1,x
        dex
        bne :-
:       lda drive
        sta BS_DEV
        jmp (RESETV)

; left: xdos64's crash record told that this is no crash, as PREFS's REBOOT:
; the next start neither logs it nor (DEV) asks for a core dump
left:   lda XSIG
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
        bne @r
        lda #CRA_DONE
        xcall "cr_ask"
@r:     rts

; fresh: /F: the EBR (the REU's last page: a smaller REU repeats its banks,
; so bank $FF is its last) with no layout: xdos64 makes its blocks and the
; assigns anew at its start. The partitions' table, the partitions and the
; suspended programs in theirs stay. No REU, or not ours: nothing
fresh:  lda arg_given
        and #1<<AN_F
        beq @r
        lda #$55                ; an REU's registers keep what is written
        sta REU_C64
        cmp REU_C64
        bne @r
        lda #$AA
        sta REU_C64
        cmp REU_C64
        bne @r
        lda #$91                ; REU -> C64
        jsr @dma
        ldx #3
:       lda ebr,x
        cmp t_ebr,x
        bne @r
        dex
        bpl :-
        lda #0
        sta ebr+EBR_RES
        lda #$90                ; C64 -> REU
@dma:   pha
        ldx #0
        stx REU_CTL
        stx REU_REU
        stx REU_LEN+1
        dex
        stx REU_REU+1
        stx REU_REU+2
        lda #<ebr
        sta REU_C64
        lda #>ebr
        sta REU_C64+1
        lda #EBR_N
        sta REU_LEN
        pla
        sta REU_CMD
@r:     rts

; go_drv: the drive's number in the stub's LOAD":*",8,1 (two digits: what
; follows one place on)
go_drv: lda drive
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #10+'0'             ; (carry clear)
        cpx #'0'
        beq @one
        pha
        stx BS_TXTD
        ldx #5                  ; ",1", the cursor up twice, 0
:       lda BS_TXTD,x
        sta BS_TXTD+1,x
        dex
        bne :-
        pla
        sta BS_TXTD+1
        rts
@one:   sta BS_TXTD
        rts

; keys_up: until no key is held, or about a second
keys_up:
        ldy #60
@w:     lda SFDX
        cmp #64
        beq @r
        lda TIME+2
:       cmp TIME+2
        beq :-
        dey
        bne @w
@r:     rts
.endif

; number: BUF from X, Y long: "9:" (8-30) taken off as the drive; X, ln
; the rest
number: sty ln
        stx nx
        lda #0
        sta t
@d:     lda BUF,x
        sec
        sbc #'0'
        cmp #10
        bcs @e
        pha
        lda t                   ; x 10
        asl a
        asl a
        adc t
        asl a
        sta t
        pla
        adc t
        sta t
        inx
        bne @d
@e:     cmp #':'-'0'
        bne @no
        lda t
        cmp #8
        bcc @no
        sta drive
        inx
        txa
        sec
        sbc nx
        sta t
        lda ln
        sec
        sbc t
        sta ln
        rts
@no:    ldx nx
        rts

; assign: nm M:NAME, with an assign M: (xdos64's, docs/FILEAPI.md): nm as
; the drive takes it, drive its drive; else as it was
assign: lda nl
        beq @r
        lda XSIG                ; the core's stub there?
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
        bne @r
        lda nl
        ldx #<nm
        ldy #>nm
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #FAS_NTH            ; (the first place)
        ldx #0
        xcall "f_assign"
        bcs @r
        lda FNADR+1
        cmp #>AS_BUF
        bne @r
        lda FNLEN
        cmp #NAMEW-5+1
        bcs @r
        sta nl
        ldy #0
:       lda (FNADR),y
        sta nm,y
        iny
        cpy nl
        bne :-
        lda FA
        sta drive
@r:     rts

; spec: cmd: a character free, A, ":" unless nm has its own, then nm; sl
; its length
spec:   sta cmd+1
        ldy #0
        ldx #2
:       lda nm,y
        cmp #':'
        beq @n
        iny
        cpy nl
        bcc :-
        lda #':'
        sta cmd,x
        inx
@n:     ldy #0
:       cpy nl
        beq :+
        lda nm,y
        sta cmd,x
        inx
        iny
        bne :-
:       stx sl
        rts

; find: nm in the drive's directory: carry clear: there, nm its whole
; name, ftype its type's first letter, blk its blocks; else carry set, Z
; set: not there, Z clear: told
find:   lda #'$'
        jsr spec
        ldx sl
        dex
        txa
        ldx #<(cmd+1)
        ldy #>(cmd+1)
        jsr dir
        bcs @bad
        jsr line                ; the file's: its blocks,
        bcs @none
:       jsr CHRIN               ;  its name in quotes (else BLOCKS FREE)
        ldx STATUS
        bne @none
        tax
        beq @none
        cmp #'"'
        bne :-
        ldy nl                  ; after nm's path, if it has one
:       lda nm-1,y
        cmp #':'
        beq :+
        dey
        bne :-
:       sty t
@nm:    jsr CHRIN
        ldx STATUS
        bne @none
        cmp #'"'
        beq :+
        sta nm,y
        iny
        cpy #NAMEW
        bcc @nm
:       sty nl
        tya
        sec
        sbc t
        sta fl                  ; (the name's own length)
:       jsr CHRIN               ; the type
        ldx STATUS
        bne @none
        cmp #' '
        beq :-
        cmp #'*'
        beq :-
        sta ftype
        jsr dir_end
        bcs @bad
        rts
@none:  jsr dir_end             ; (62 on some drives: not there)
        lda #0
        sec
        rts
@bad:   lda #1
        sec
        rts

; dir: the directory "$..." (A its length, X/Y) opened, its first line
; read: carry set: told
dir:    jsr SETNAM
        lda #2
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @no
        ldx #2
        jsr CHKIN
        bcs @no
        jsr CHRIN               ; the load address
        jsr CHRIN
        lda STATUS
        bmi @no
        bne @st
        jsr line
:       jsr CHRIN
        ldx STATUS
        bne @st
        tax
        bne :-
        clc
        rts
@no:    jsr shut
        ldx #t_dev-t_msg        ; ?DEVICE NOT PRESENT
        jsr msgr
        sec
        rts
@st:    jsr dir_end             ; no directory: the drive says why
        bcs :+
        ldx #t_nod-t_msg
        jsr msgr
:       sec
        rts
; line: a line's link and blocks: carry set: no more
line:   jsr CHRIN
        jsr CHRIN
        jsr CHRIN
        sta blk
        jsr CHRIN
        sta blk+1
        lda STATUS
        cmp #1
        rts
shut:   jsr CLRCHN
        lda #2
        jmp CLOSE

; dir_end: the directory closed, the drive's status read; status: the
; command A long at X/Y sent, then so: carry set when it is an error, told
dir_end:
        jsr shut
        lda #0
status: jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @x
        ldx #15
        jsr CHKIN
        bcs @x
        ldy #0
:       jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        sta BUF,y
        iny
        cpy #80
        bcs :+
        lda STATUS
        beq :-
:       lda #0
        sta BUF,y
        jsr CLRCHN
        lda #15
        jsr CLOSE
        lda BUF                 ; 00, 01, 02 (a partition): well
        cmp #'2'
        bcc @ok
        lda BUF                 ; (73: the DOS's name, after a reset)
        cmp #'7'
        bne :+
        lda BUF+1
        cmp #'3'
        beq @ok
:       lda BUF
        cmp #'6'                ; (62: find says it)
        bne :+
        lda BUF+1
        cmp #'2'
        beq @q
:
.ifdef MOUNT
        inc bad
.endif
        ldy #0
:       lda BUF,y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       lda #KEY_RETURN
        jsr CHROUT
@q:     sec
        rts
@ok:    clc
        rts
@x:     jsr CLRCHN
        lda #15
        jsr CLOSE
        sec
        rts

; is_image: carry set: nm is a disk image, as Minibench's is_image: by its
; extension, whatever its type; a name cut at 16 characters by its size
is_image:
        lda fl
        sec
        sbc #4
        bcc @no
        ldy nl
        lda nm-4,y
        cmp #'.'
        bne @cut
        ldx #0
@e:     lda nm-3,y
        cmp t_ext,x
        bne @n
        lda nm-2,y
        cmp t_ext+1,x
        bne @n
        lda nm-1,y
        cmp t_ext+2,x
        beq @yes
@n:     inx
        inx
        inx
        cpx #EXT_N
        bcc @e
@no:    clc
        rts
@cut:   lda fl
        cmp #16
        bcc @no
        lda ftype
        cmp #'P'
        beq :+
        cmp #'S'
        beq :+
        cmp #'U'
        bne @no
:       ldx #SZ_N-3
@s:     lda blk
        sec
        sbc t_sz,x
        sta t
        lda blk+1
        sbc t_sz+1,x
        bne :+
        lda t
        cmp t_sz+2,x
        bcc @yes
:       dex
        dex
        dex
        bpl @s
        bmi @no
@yes:   sec
        rts

; msgr: the text at t_msg + X, then a RETURN; msg: without it
msgr:   jsr msg
        lda #KEY_RETURN
        jmp CHROUT
msg:    lda t_msg,x
        beq :+
.ifdef MOUNT
        cmp #'?'
        bne @p
        sta bad
@p:
.endif
        jsr CHROUT
        inx
        bne msg
:       rts

        .include "args.inc"
.ifndef MOUNT
        .include "sidoff.inc"
.endif
        .include "ult.inc"

        .segment "RODATA"
t_msg:
t_drv:  .byte "?BAD DRIVE (8-30)", 0
t_nof:  .byte "?FILE NOT FOUND", 0
.ifdef MOUNT
t_what: .byte "?NOT A DISK IMAGE", 0
t_off:  .byte "?THAT DRIVE IS OFF", 0
t_nou:  .byte "?NO ULTIMATE", 0
t_ok:   .byte "MOUNTED ON DRIVE ", 0
t_in:   .byte "OPEN ON DRIVE ", 0
t_on:   .byte " ON  ", 0
t_of:   .byte " OFF ", 0
t_41:   .byte "1541", 0, "1571", 0, "1581", 0
t_key:  .byte "PRESS A KEY", 0
.else
t_what: .byte "?A PRG OR A DISK IMAGE", 0
t_on8:  .byte "?THE IMAGE MUST BE ON DRIVE 8", 0
t_no8:  .byte "?NO ULTIMATE DRIVE IS NUMBER 8", 0
t_off:  .byte "?THE ULTIMATE'S DRIVES ARE OFF", 0
.endif
t_nomt: .byte "?COULD NOT MOUNT ", 0
t_dev:  .byte "?DEVICE NOT PRESENT", 0
t_nod:  .byte "?NO DIRECTORY", 0
t_long: .byte "?NAME TOO LONG", 0
t_nocd: .byte "?THIS DRIVE CANNOT OPEN IMAGES", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"
t_dir:  .byte "$"
t_r64:  .byte ".R64"
t_ext:  .byte "D64D71D81DNPG64G71"
EXT_N = * - t_ext
t_sz:   .word 683               ; (mb64.s's im_sz)
        .byte 10
        .word 768
        .byte 11
        .word 1303
        .byte 12
        .word 1366
        .byte 18
        .word 3200
        .byte 39
SZ_N = * - t_sz
.ifndef MOUNT
t_run:  .byte ":RUN64"
RUN_N = * - t_run
t_ebr:  .byte "XEBR"
BS_TURBO = 0
BS_ANYDRV = 1
        .include "bootstub.inc"
.endif

        .segment "BSS"
.ifdef MOUNT
bad:    .res 1                  ; an error was told
.endif
drive:  .res 1
.ifndef MOUNT
ebr:    .res EBR_N
.endif
nl:     .res 1                  ; the name, its length
nm:     .res NAMEW+1
fl:     .res 1                  ;  (without its path)
ftype:  .res 1
blk:    .res 2
cmd:    .res NAMEW+4
sl:     .res 1
ln:     .res 1
nx:     .res 1
t:      .res 1
