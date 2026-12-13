; ===========================================================================
; ufs.inc - Minibench's drive U: an Ultimate's own file system (SD card,
; USB), through the command interface's DOS target, as GUI64 does: the
; folder's entries (OPEN_DIR, READ_DIR), into a folder and back
; (CHANGE_DIR), a disk image mounted on drive 8 (MOUNT_DISK). The DOS
; target keeps its folder, so U opens where it was left. Any firmware with
; the command interface (GET_FATNAME, 3.15, is not needed). The commands go
; through the Ultimate library (common/ult.inc): built in (ubench) or
; xdos64's (`ucall`, common/ultapi.inc).
; ===========================================================================

u_c_read: .byte $01, $14        ; DOS 1: READ_DIR
u_c_path: .byte $01, $12        ; DOS 1: GET_PATH

; k_du: U, the U button: drive U (with an Ultimate's command interface)
k_du:   lda mk
        bne :+
        lda #<txt_nouci
        ldx #>txt_nouci
        ldy ulib
        bne @m
        lda #<txt_noxdos        ; (bench, mb64 without xdos64)
        ldx #>txt_noxdos
@m:     jmp msg_bad
:       ldx #UDRV
        jmp set_drive

; read_udir: the folder's entries into the file list: one answer part
; each, its attribute ($10 a folder) and its name. A name is kept up to
; NAME_LEN characters, in capitals; the type is its extension (DIR for a
; folder); no blocks.
read_udir:
        jsr u_header
        ucall "opendir"
        bcs @fail
        lda #<u_c_read
        ldx #>u_c_read
        ldy #2
        ucall "cmd"
        bcs @fail
@e:     lda uci_n               ; no entry: the end
        beq @end
        ldy nfiles
        cpy #MAX_FILES
        bcs @full
        jsr u_entry
        inc nfiles
        lda uci_more
        beq @end
        ucall "next"
        bcc @e
@fail:  jsr u_fail              ; (the answer stays shown)
        lda #0
        beq @draw
@full:  ucall "stop"
@end:   lda #1
@draw:  sta d_ok
        jsr fd_save             ; (kept: the views from it, rd_view)
        jmp rd_done

; u_entry: uci_buf (an entry) to file nfiles (in Y)
u_entry:
        lda #0
        sta f_blk_lo,y
        sta f_blk_hi,y
        lda #' '
        sta f_flag,y
        tya
        jsr name_addr
        ldx #1                  ; the name: capitals, padded
        ldy #0
:       cpx uci_n
        bcs :+
        lda uci_buf,x
        jsr u_upper
        sta (ptr3),y
        inx
        iny
        cpy #NAME_LEN
        bcc :-
:       tya
        ldx nfiles
        sta f_len,x
        lda #' '
:       cpy #NAME_LEN
        bcs :+
        sta (ptr3),y
        iny
        bne :-
:       lda uci_buf             ; a folder: DIR
        and #$10
        beq @ext
        lda #'D'
        sta f_type,x
        lda #'I'
        sta f_type1,x
        lda #'R'
        sta f_type2,x
        rts
@ext:   lda #' '                ; a file: its extension (after the last
        sta f_type,x            ; dot, up to 3 characters)
        sta f_type1,x
        sta f_type2,x
        ldy uci_n
:       dey
        beq @r                  ; (no dot)
        lda uci_buf,y
        cmp #'.'
        bne :-
        iny
        cpy uci_n
        bcs @r
        lda uci_buf,y
        jsr u_upper
        sta f_type,x
        iny
        cpy uci_n
        bcs @r
        lda uci_buf,y
        jsr u_upper
        sta f_type1,x
        iny
        cpy uci_n
        bcs @r
        lda uci_buf,y
        jsr u_upper
        sta f_type2,x
@r:     rts

; u_upper: A in capitals (a-z)
u_upper:
        cmp #'a'
        bcc :+
        cmp #'z'+1
        bcs :+
        and #$DF
:       rts

; u_header: the navigation bar's names from the folder's path: the
; folder (nu_title; "/" at the top) and the one above (nu_back, "/" for
; the top; none at the top)
u_header:
        lda #'/'
        sta nu_title
        lda #0
        sta nu_title+1
        sta nu_back
        lda #<u_c_path
        ldx #>u_c_path
        ldy #2
        ucall "cmd"
        bcs @r
        ldy uci_n
@t:     dey                     ; the folder's last character
        bmi @r
        lda uci_buf,y
        cmp #'/'
        beq @t
        sty nav_len
:       dey                     ; the "/" before it
        bmi :+
        lda uci_buf,y
        cmp #'/'
        bne :-
:       sty nav_t
        lda #<nu_title
        ldx #>nu_title
        jsr u_cpy
        lda nav_t
        bmi @r                  ; (no "/" before it)
        beq @top
        tay
        dey
        sty nav_len
:       dey
        bmi :+
        lda uci_buf,y
        cmp #'/'
        bne :-
:       sty nav_t
        lda #<nu_back
        ldx #>nu_back
        jmp u_cpy
@top:   lda #'/'
        sta nu_back
        lda #0
        sta nu_back+1
@r:     rts

; u_cpy: uci_buf after nav_t up to nav_len, up to NAMEW characters, in
; capitals, to A/X with a 0
u_cpy:  sta ptr3
        stx ptr3+1
        ldx nav_t
        ldy #0
@l:     inx
        cpx nav_len
        beq :+
        bcs @z
:       cpy #NAMEW
        bcs @z
        lda uci_buf,x
        jsr u_upper
        sta (ptr3),y
        iny
        bne @l
@z:     lda #0
        sta (ptr3),y
        rts

; u_isimg: X = file: carry set when its extension is a disk image's
; (D64 D71 D81 DNP, G64 G71)
u_isimg:
        lda f_type,x
        cmp #'G'
        beq @g
        cmp #'D'
        bne @no
        lda f_type1,x
        cmp #'N'
        beq @yes
        cmp #'8'
        beq @yes
@g:     lda f_type1,x
        cmp #'6'
        beq @yes
        cmp #'7'
        beq @yes
@no:    clc
        rts
@yes:   sec
        rts

; u_run: RETURN, a double click on U: into a folder, or a disk image
; mounted on the Ultimate's first drive that is on (then it is shown)
u_run:  lda nfiles
        bne :+
        rts
:       jsr u_name              ; the whole name, as it is
        bcs @fail
        ldx sel
        lda f_type,x
        cmp #'D'
        bne @img
        lda f_type1,x
        cmp #'I'
        bne @img
        ucall "cd"              ; CHANGE_DIR into it
        bcs @fail
        lda #0
        sta sel
        sta top
        jmp read_dir
@img:   jsr u_isimg
        bcs :+
        jmp u_prg
:       ucall "mount"           ; MOUNT_DISK on drive A or B
        bcc :+
        lda uci_sn              ; (no status text: no drive is on)
        bne @fail
        jmp no_udrv
:
        lda #UDRV               ; PARENT there comes back to U
        sta mount_from
        jmp mounted
@fail:  jmp u_fail

; u_prg: a program (PRG) on U: the software IEC drive is sent to the same
; folder (CD: and the folder's path from the DOS target: an absolute path
; is taken by firmware 3.14 and later), Minibench goes to that drive and
; runs the program there (the IEC drive lists NAME.PRG as NAME, a PRG):
; it then comes back to that drive and folder.
u_prg:  lda f_type,x
        cmp #'P'
        bne @not
        lda f_type1,x
        cmp #'R'
        bne @not
        lda f_type2,x
        cmp #'G'
        beq :+
@not:   lda #<txt_uonly
        ldx #>txt_uonly
        jmp msg
:       lda #<u_c_path          ; the folder
        ldx #>u_c_path
        ldy #2
        ucall "cmd"
        bcc :+
        jmp u_fail
:       lda #'C'                ; CD: and the path
        sta pbuf
        lda #'D'
        sta pbuf+1
        lda #':'
        sta pbuf+2
        ldx #0
        ldy #3
:       cpx uci_n
        beq :+
        cpy #3+UCI_BUF-1
        bcs :+
        lda uci_buf,x
        sta pbuf,y
        inx
        iny
        bne :-
:       lda drive
        pha
        lda UCI_IEC_ID          ; to the software IEC drive
        sta drive
        tya
        ldx #<pbuf
        ldy #>pbuf
        jsr cmd_status
        pla
        ldx d_ok
        bne :+
        sta drive               ; refused: still U (the answer shown)
        rts
:       ldx drive
        jsr set_drive           ; that drive, its folder
        ldx ult_nlen               ; the name without its extension (".PRG")
:       dex
        bmi @nf
        lda ult_name,x
        cmp #'.'
        bne :-
        stx ult_nlen
        lda #0                  ; that name in the list
        sta ii
@f:     lda ii
        cmp nfiles
        bcs @nf
        jsr u_same
        bcs @run
        inc ii
        bne @f
@nf:    rts                     ; (not found: the list is there to choose)
@run:   lda ii
        sta sel
        jsr fix_top
        jsr draw_list
        jmp k_run

; u_same: carry set when file ii's name is ult_name (ult_nlen characters, or
; its first NAME_LEN when longer), letters compared in either case
u_same: lda ii
        jsr name_addr
        ldx ii
        lda f_len,x
        cmp ult_nlen
        beq :+
        cmp #NAME_LEN           ; (a long name, cut)
        bne @no
        lda ult_nlen
        cmp #NAME_LEN
        bcc @no
:       ldy f_len,x
        dey
        bmi @no
:       lda (ptr3),y
        jsr u_fold
        sta ii+1
        lda ult_name,y
        jsr u_fold
        cmp ii+1
        bne @no
        dey
        bpl :-
        sec
        rts
@no:    clc
        rts

; u_fold: a letter as an ASCII capital (ASCII or PETSCII, either case)
u_fold: and #$7F
        jmp u_upper

; u_name: the chosen entry's whole name into ult_name (the list keeps
; NAME_LEN characters, in capitals); carry set when it is not there
u_name: lda sel
        ucall "nameat"
        rts

; u_parent: PARENT on U: the folder above
u_parent:
        ucall "up"
        bcs u_fail
        lda #0
        sta sel
        sta top
        jmp read_dir

; u_fail: the Ultimate's answer at the bottom (its status text)
u_fail: jsr msg_row
        ldx #0
:       cpx uci_sn
        bcs :+
        lda uci_st,x
        jsr ascii_to_font
        jsr put_char
        inx
        bne :-
:       jmp msg_end

; u_mfind: the chosen file (on the software IEC drive) mounted from drive
; U's folder, for firmware before 3.15, where the IEC drive's folder
; cannot be asked (GET_FATNAME): the folder's entry with the same name
; (u_same: in either case; a name the list cut, by its start), then
; MOUNT_DISK. U's folder is the IEC drive's when U sent it there (a PRG
; run from U) or both are where they started. Carry set when it failed:
; ult_step 'F' not there, 'M' the mount refused, '0' no drive is on.
u_mfind:
        ucall "opendir"
        bcs @no
        lda #<u_c_read
        ldx #>u_c_read
        ldy #2
        ucall "cmd"
        bcs @no
@e:     lda uci_n               ; (no entry: the end)
        beq @no
        ldx #1                  ; the entry's name
        ldy #0
:       cpx uci_n
        bcs :+
        lda uci_buf,x
        sta ult_name,y
        inx
        iny
        bne :-
:       sty ult_nlen
        lda sel
        sta ii
        jsr u_same
        bcs @this
        lda uci_more
        beq @no
        ucall "next"
        bcc @e
@no:    ucall "stop"
        lda #'F'
        sta ult_step
        sec
        rts
@this:  ucall "stop"
        lda #'M'
        sta ult_step
        ucall "mount"
        bcc :+
        lda uci_sn              ; (no status text: no drive is on)
        bne :+
        lda #'0'
        sta ult_step
        sec
:       rts
