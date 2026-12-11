; ===========================================================================
; disk.inc - load, save and export the table (part of main.s)
;
; Files go to the drive the program was loaded from. The drive status
; (channel 15) is read after every command and shown when it is an error.
; A table file (docs/FILES.md): load address $C000, "SFX", format 1, the
; number of effects n, n rows of 12 bytes, n names of 8 characters.
; ===========================================================================

        .macpack longbranch

P_NAME  = 4                     ; prompt modes after load, save, export
P_COPY  = 5
P_QUIT  = 6                     ; "save changes?" before quitting

LF_FILE = 2                     ; logical file and secondary address
LF_CMD  = 15
NAME_MAX = 16
FILE_MAX = 7 + MAX_FX*20        ; the largest table file
FMT     = 1                     ; file format

; ---------------------------------------------------------------------------
; Drive status

; Channel 15 stays open while a file is open: closing it would close the
; drive's other channels too.

; cmd_open: open channel 15 with the name set by SETNAM (a command, or
; none); carry set when there is no drive (stbuf says so)
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts

; cmd_close: close channel 15
cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: read the status line into stbuf (channel 15 open). A = the
; error number (00-99; 99: no drive), carry set when it is an error (20 or
; more).
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    jsr CHRIN
        cmp #$0D
        beq @end
        cpy #39
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80                ; device not present
        bne nodev
        jsr READST
        and #$40                ; end of the line
        beq @rd
@end:   sty stlen
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y                ; tens * 10
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        lda #99
        sec
        rts

; status_msg: show the status line (stbuf) as a message
status_msg:
        lda #<stbuf
        ldx #>stbuf
        ldy stlen
        jmp msg_ascii

; ---------------------------------------------------------------------------
; Names: pname is what was typed (PETSCII), plen its length

; set_cmd: cmdbuf = A/X (prefix, $FF-terminated ASCII) + pname + Y/... no:
; set_name: cmdbuf = prefix (A/X, 0-terminated) + pname + suffix (st_suf,
; 0-terminated); SETNAM with it
set_name:
        sta ptr3
        stx ptr3+1
        ldx #0
        ldy #0
@p:     lda (ptr3),y
        beq @n
        sta cmdbuf,x
        inx
        iny
        bne @p
@n:     ldy #0
:       cpy plen
        beq @s
        lda pname,y
        sta cmdbuf,x
        inx
        iny
        bne :-
@s:     lda suf_lo
        sta ptr3
        lda suf_hi
        sta ptr3+1
        ldy #0
:       lda (ptr3),y
        beq @set
        sta cmdbuf,x
        inx
        iny
        bne :-
@set:   txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; set_suffix: A/X = the suffix for set_name
set_suffix:
        sta suf_lo
        stx suf_hi
        rts

; scratch: "S0:name" on channel 15; carry set on an error (shown)
scratch:
        lda #<sfx_none
        ldx #>sfx_none
        jsr set_suffix
        lda #<pre_scratch
        ldx #>pre_scratch
        jsr set_name
        jsr cmd_open
        bcs @e
        jsr read_status
        php
        jsr cmd_close
        plp
        bcc :+
@e:     jsr status_msg
        sec
:       rts

; open_write: open the file pname for writing, A/X = suffix (",U,W" or
; ",S,W"), then CHKOUT; carry set on an error (shown)
open_write:
        jsr set_suffix
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp status_msg          ; (carry stays set)
:       lda #<pre_drive
        ldx #>pre_drive
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @err
        jsr read_status         ; did the drive take it?
        bcs @bad
        ldx #LF_FILE
        jsr CHKOUT
        bcs @err
        clc
        rts
@err:   jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        jsr status_msg
        sec
        rts

; close_file: end the file; then the drive status. Carry set on an error.
close_file:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        bcc :+
        jsr status_msg
        sec
:       rts

; ---------------------------------------------------------------------------
; Load

; choose_load: L, the LOAD button: a table chosen with the file chooser
; (main.s), then loaded; the drive is left in its directory
choose_load:
        jsr stop_all
        ldx #7                  ; the chooser's pointers are ours: kept
:       lda scr,x
        pha
        dex
        bpl :-
        lda VIC_SPREN           ; no sprites but its pointer
        pha
        lda #0
        sta VIC_SPREN
        lda VIC_MEM             ; the ROM's upper case set
        pha
        and #$F1
        ora #$04
        sta VIC_MEM
        lda drive
        sta ch_drive
        jsr chooser
        bcs @out
        ldx ch_olen             ; its name
        cpx #NAME_MAX+1
        bcs @out
        stx plen
:       dex
        bmi :+
        lda ch_out,x
        sta pname,x
        jmp :-
:       lda ch_drive
        sta drive
        clc
@out:   php
        pla                     ; (the flags)
        tay
        pla
        sta VIC_MEM
        pla
        sta VIC_SPREN
        ldx #0
:       pla
        sta scr,x
        inx
        cpx #8
        bne :-
        tya
        pha
        jsr irq_init            ; our raster IRQ again (the chooser put
        jsr draw_all            ; back the CIA's)
        plp
        bcs :+
        lda #0                  ; the name as chosen
        sta ext_add
        jmp do_load
:       rts

do_load:
        jsr stop_all
        lda #<txt_loading
        ldx #>txt_loading
        jsr msg
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp status_msg
:       lda #<sfx_none         ; as typed: a PRG (older tables) or SEQ
        ldx #>sfx_none
@open:  jsr set_suffix
        lda #<pre_drive
        ldx #>pre_drive
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #2                  ; a data channel
        jsr SETLFS
        jsr OPEN
        jcs @kerr
        jsr read_status         ; found? (62: file not found)
        bcc @found
        cmp #62                 ; not found, with the extension added:
        bne :+                  ; once more as typed (tables saved before
        lda ext_add             ; V0.25 have none)
        beq :+
        lda #0
        sta ext_add
        lda plen
        sec
        sbc #EXT_LEN
        sta plen
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        lda #<sfx_none
        ldx #>sfx_none
        jmp @open
:       cmp #64                 ; 64, FILE TYPE MISMATCH: a USR table
        jne @bad                ; (a USR file opens only by its type)
        lda suf_lo
        cmp #<sfx_usr_r
        jeq @bad                ; (tried already)
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        lda #<sfx_usr_r
        ldx #>sfx_usr_r
        jmp @open
@found:
        ldx #LF_FILE
        jsr CHKIN
        bcs @kerr
        lda #<filebuf
        sta ptr
        lda #>filebuf
        sta ptr+1
        lda #0
        sta cnt
        sta cnt+1
@rd:    jsr CHRIN
        ldy #0
        sta (ptr),y
        inc ptr
        bne :+
        inc ptr+1
:       inc cnt
        bne :+
        inc cnt+1
:       jsr READST
        bne @eof
        lda cnt+1               ; the header read: a table? (else stop now)
        bne :+
        lda cnt
        cmp #7
        bne :+
        jsr check_head
        bne @long
:
        lda cnt+1               ; full: the file is too long
        cmp #>FILE_MAX
        bcc @rd
        bne @long
        lda cnt
        cmp #<FILE_MAX
        bcc @rd
@long:  jsr close_file
        lda #<txt_notable
        ldx #>txt_notable
        jmp msg
@eof:   and #$BF                ; anything but "end of file": an error
        bne @kerr
        jsr close_file
        bcs @r
        jmp install
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        jmp status_msg
@r:     rts

; check_head: Z set when filebuf starts as a table file does: "SFX",
; the format, 1-255 effects
check_head:
        ldx #3
:       lda filebuf+2,x
        cmp magic,x
        bne @r
        dex
        bpl :-
        lda filebuf+6
        beq @no
        lda #0
@r:     rts
@no:    lda #1
        rts

; install: check the file in filebuf (cnt bytes) and make it the table
install:
        lda cnt+1               ; at least the header
        bne :+
        lda cnt
        cmp #8
        jcc @no
:       jsr check_head
        jne @no
        lda filebuf+6           ; n effects: 7 + n*20 bytes
        jsr row_off             ; off = n*12
        lda filebuf+6
        sta nfx
        lda off                 ; + n*8 = n*20
        sta cnt2
        lda off+1
        sta cnt2+1
        lda nfx
        ldx #0
        stx num+1
        asl a
        rol num+1
        asl a
        rol num+1
        asl a
        rol num+1
        clc
        adc cnt2
        sta cnt2
        lda num+1
        adc cnt2+1
        sta cnt2+1
        lda cnt2                ; + 7
        clc
        adc #7
        sta cnt2
        bcc :+
        inc cnt2+1
:       lda cnt+1               ; file long enough?
        cmp cnt2+1
        jcc @no
        bne @ok
        lda cnt
        cmp cnt2
        jcc @no
@ok:    ldx #0                  ; new effects: no slots
        stx names_dirty
        txa
:       sta slot_used,x
        inx
        bne :-
        lda nfx
        sta fx_count
        sta orig_count
        lda #<(filebuf+7)       ; rows: to the table and the loaded copy
        sta ptr
        lda #>(filebuf+7)
        sta ptr+1
        lda #<fx_tab
        sta dst
        lda #>fx_tab
        sta dst+1
        lda off
        ldx off+1
        jsr copy_mem
        lda #<(filebuf+7)
        sta ptr
        lda #>(filebuf+7)
        sta ptr+1
        lda #<orig_tab
        sta dst
        lda #>orig_tab
        sta dst+1
        lda off
        ldx off+1
        jsr copy_mem
        lda #<(filebuf+7)       ; names: after the rows, n*8 bytes
        clc
        adc off
        sta ptr
        lda #>(filebuf+7)
        adc off+1
        sta ptr+1
        lda #<fx_names
        sta dst
        lda #>fx_names
        sta dst+1
        lda nfx
        ldx #0
        stx cnt2+1
        asl a
        rol cnt2+1
        asl a
        rol cnt2+1
        asl a
        rol cnt2+1
        ldx cnt2+1
        jsr copy_mem
        jsr take_name           ; the table's name: the one typed
        lda #0
        sta sel
        sta ltop
        sta hex_on
        jsr draw_all
        lda #<txt_loaded
        ldx #>txt_loaded
        jmp msg
@no:    lda #<txt_notable
        ldx #>txt_notable
        jmp msg

; take_args: the command line (SHELL.md, Arguments): SONIDO64 ["]NAME["]
; [,T] [/Dn] -> pname, plen (0: none), drive; as Minibench gives it
take_args:
        lda #0
        sta plen
        lda BUF                 ; run from BASIC: none
        bpl :+
        rts
:       ldy COUNT
        jsr @sp
        ldx #0
        lda BUF,y
        cmp #'"'
        bne @pl
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        iny
        cmp #'"'
        beq @got
        jsr @add
        jmp :-
@pl:    lda BUF,y               ; NAME up to a space or a comma
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        jsr @add
        iny
        bne @pl
@got:   stx plen
        lda BUF,y               ; ,T: the type (the load finds it)
        cmp #','
        bne @opt
        iny
        iny
@opt:   jsr @sp
        lda BUF,y
        cmp #'/'
        bne @r
        lda BUF+1,y
        iny
        iny
        cmp #'D'
        bne @opt
        lda #0                  ; /Dn: the drive
        sta arg_n
:       lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        pha
        lda arg_n
        asl a
        asl a
        adc arg_n
        asl a
        sta arg_n
        pla
        adc arg_n
        sta arg_n
        iny
        bne :-
:       lda arg_n
        cmp #8
        bcc @opt
        cmp #31
        bcs @opt
        sta drive
        bcc @opt
@r:     rts
@sp:    lda BUF,y
        cmp #' '
        bne :+
        iny
        bne @sp
:       rts
@add:   cpx #NAME_MAX
        bcs :+
        sta pname,x
        inx
:       rts

; add_ext: a name typed without a dot gets ".SN64" (the base cut to
; fit 16 characters); ext_add = 1 when it did (SYS.md, File names)
add_ext:
        lda #0
        sta ext_add
        ldx #0
:       cpx plen
        beq :+
        lda pname,x
        cmp #'.'
        beq @r                  ; an extension already: as typed
        inx
        bne :-
:       cpx #NAME_MAX-EXT_LEN+1
        bcc :+
        ldx #NAME_MAX-EXT_LEN
:       ldy #0
:       lda ext_son,y
        sta pname,x
        inx
        iny
        cpy #EXT_LEN
        bne :-
        stx plen
        inc ext_add
@r:     rts

; take_name: fname = pname (the name typed)
take_name:
        ldx plen
        stx flen
        dex
        bmi @r
:       lda pname,x
        sta fname,x
        dex
        bpl :-
@r:     rts

; ---------------------------------------------------------------------------
; Save

do_save:
        lda quit_after          ; quit once saved?
        sta q_go
        lda #0
        sta quit_after
        lda #<txt_saving
        ldx #>txt_saving
        jsr msg
        jsr scratch             ; replace: scratch first (stops on an error,
        jcs @r                  ; e.g. 26, write protect on)
        lda #<sfx_usr
        ldx #>sfx_usr
        jsr open_write
        jcs @r
        lda #$00                ; load address $C000
        jsr CHROUT
        lda #$C0
        jsr CHROUT
        ldx #0
:       lda magic,x             ; "SFX", format
        jsr CHROUT
        inx
        cpx #4
        bne :-
        lda fx_count
        jsr CHROUT
        lda fx_count            ; rows
        jsr row_off
        lda #<fx_tab
        ldx #>fx_tab
        jsr write_mem
        lda fx_count            ; names: n*8
        ldx #0
        stx off+1
        asl a
        rol off+1
        asl a
        rol off+1
        asl a
        rol off+1
        sta off
        lda #<fx_names
        ldx #>fx_names
        jsr write_mem
        jsr close_file
        bcs @r
        jsr take_name           ; saved: this is now the table as loaded
        lda fx_count
        sta orig_count
        jsr row_off
        lda #<fx_tab
        sta ptr
        lda #>fx_tab
        sta ptr+1
        lda #<orig_tab
        sta dst
        lda #>orig_tab
        sta dst+1
        lda off
        ldx off+1
        jsr copy_mem
        jsr draw_all
        lda #0
        sta names_dirty
        lda q_go
        beq :+
        jmp quit
:       lda #<txt_saved
        ldx #>txt_saved
        jmp msg
@r:     rts

; write_mem: CHROUT off (16 bits) bytes from A/X
write_mem:
        sta ptr
        stx ptr+1
@l:     lda off
        ora off+1
        beq @d
        ldy #0
        lda (ptr),y
        jsr CHROUT
        inc ptr
        bne :+
        inc ptr+1
:       lda off
        bne :+
        dec off+1
:       dec off
        jmp @l
@d:     rts

; ---------------------------------------------------------------------------
; Export: a SEQ file of .byte lines, one per effect with its name as a
; comment (the format of data/joust64_fx.s). ASCII, CR LF at line ends.

do_export:
        lda #<txt_saving
        ldx #>txt_saving
        jsr msg
        jsr scratch
        jcs @r
        lda #<sfx_seq
        ldx #>sfx_seq
        jsr open_write
        jcs @r
        lda #<asc_head
        ldx #>asc_head
        jsr out_str
        lda #0
        sta li
@row:   lda li
        cmp fx_count
        bcs @done
        lda #<asc_byte
        ldx #>asc_byte
        jsr out_str
        lda li
        jsr row_addr
        lda #0
        sta vi                  ; byte index
@b:     ldy vi
        lda (ptr),y
        cpy #6
        bne @hex
        jsr out_dec3            ; the length: decimal, 3 wide
        jmp @sep
@hex:   pha
        lda #'$'
        jsr CHROUT
        pla
        jsr out_hex
@sep:   inc vi
        lda vi
        cmp #12
        beq @cmt
        lda #','
        jsr CHROUT
        lda #' '
        jsr CHROUT
        lda li                  ; (row_addr again: out_ calls keep ptr)
        jmp @b
@cmt:   lda #<asc_cmt
        ldx #>asc_cmt
        jsr out_str
        lda li
        jsr out_dec
        lda #' '
        jsr CHROUT
        jsr out_name
        lda #$0D
        jsr CHROUT
        lda #$0A
        jsr CHROUT
        inc li
        jmp @row
@done:  jsr close_file
        bcs @r
        lda #<txt_exported
        ldx #>txt_exported
        jmp msg
@r:     rts

; out_str: A/X -> ASCII text, 0-terminated
out_str:
        sta ptr3
        stx ptr3+1
        ldy #0
@l:     lda (ptr3),y
        beq @d
        jsr CHROUT
        iny
        bne @l
@d:     rts

; out_hex: A as two hex digits (ASCII)
out_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @n
        pla
        and #$0F
@n:     cmp #10
        bcc :+
        adc #'A'-10-1-'0'       ; carry set
:       adc #'0'
        jmp CHROUT

; out_dec3: A as 3 decimal digits, leading spaces; out_dec: no spaces
out_dec3:
        ldx #1
        bne out_d
out_dec:
        ldx #0
out_d:  stx od_pad
        sta num
        lda #0
        sta num+1
        jsr u16_digits          ; dbuf: font codes; the last 3 digits
        ldx #2
@l:     lda dbuf,x
        cmp #CH_SPACE
        bne @dig
        lda od_pad
        beq @n
        lda #' '
        bne @o
@dig:   and #$0F
        ora #'0'
@o:     jsr CHROUT
@n:     inx
        cpx #5
        bne @l
        rts

; out_name: the name of effect li, trailing spaces left out
out_name:
        lda li
        ldx #0
        stx ptr3+1
        asl a
        rol ptr3+1
        asl a
        rol ptr3+1
        asl a
        rol ptr3+1
        clc
        adc #<fx_names
        sta ptr3
        lda ptr3+1
        adc #>fx_names
        sta ptr3+1
        ldy #7                  ; the last character that is not a space
:       lda (ptr3),y
        cmp #' '
        bne :+
        dey
        bpl :-
        rts
:       sty od_pad
        ldy #0
:       lda (ptr3),y
        jsr CHROUT
        cpy od_pad
        beq :+
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; Typing a file name (row 24)

; prompt_start: A = 1 load, 2 save, 3 export, 4 rename, 5 copy
prompt_start:
        sta pmode
        jsr hex_cancel
        lda pmode
        cmp #P_NAME
        bne :+
        jmp name_start
:       cmp #P_COPY
        bne :+
        jmp copy_start
:       ldx flen                ; start from the table's name
        stx plen
        dex
        bmi @x
:       lda fname,x
        sta pname,x
        dex
        bpl :-
@x:     lda pmode
        cmp #3                  ; export: name + ".S"
        bne draw_prompt
        ldx #0                  ; (the name up to its extension)
:       cpx plen
        beq :+
        lda pname,x
        cmp #'.'
        beq :+
        inx
        bne :-
:       stx plen
        lda plen
        cmp #NAME_MAX-1
        bcc :+
        lda #NAME_MAX-2
        sta plen
:       ldx plen
        lda #'.'
        sta pname,x
        lda #'S'
        sta pname+1,x
        inx
        inx
        stx plen
; draw_prompt: "LOAD NAME_          RETURN, STOP"
draw_prompt:
        lda #COL_EDIT
        sta pcolor
        ldx #24
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #24
        lda #0
        jsr set_pos
        ldx pmode
        lda pr_lo-1,x
        pha
        lda pr_hi-1,x
        tax
        pla
        jsr print_txt
        ldx #0
:       cpx plen
        beq :+
        lda pname,x
        jsr ascii_to_font
        jsr put_char
        inx
        bne :-
:       lda #CH_UNDER
        jsr put_char
        lda #29
        jsr at_col
        lda #<txt_retstop
        ldx #>txt_retstop
        jsr print_txt
        lda #COL_PAPER
        sta pcolor
        rts

; prompt_key: A = a key while typing a name (or answering "save
; changes?")
prompt_key:
        ldx pmode
        cpx #P_QUIT
        bne @name
        cmp #'Y'
        bne :+
        jmp quit_save
:       cmp #'N'
        bne :+
        jmp quit
:       cmp #KEY_STOP
        jne @r
        jmp prompt_cancel
@name:  cmp #KEY_RETURN
        bne @n1
        lda plen
        jeq @r
        lda pmode
        pha
        lda #0
        sta pmode
        jsr draw_status
        pla
        cmp #3                  ; load, save: the extension
        bcs :+
        pha
        jsr add_ext
        pla
:       cmp #2
        beq @sv
        bcc @ld
        cmp #P_NAME
        bcc @ex
        bne :+
        jmp do_rename
:       jmp do_copy
@ld:    jmp do_load
@sv:    jmp do_save
@ex:    jmp do_export
@n1:    cmp #KEY_STOP
        bne @n2
        jmp prompt_cancel
@n2:    cmp #KEY_DEL
        bne @n3
        lda plen
        beq @r
        dec plen
        jmp draw_prompt
@n3:    ldx pmode               ; copy: digits only
        cpx #P_COPY
        bne :+
        cmp #'0'
        bcc @r
        cmp #'9'+1
        bcs @r
:       cmp #' '                ; a character for a name
        bcc @r
        cmp #'Z'+1
        bcs @r
        ldx #name_bad_n-1
:       cmp name_bad,x
        beq @r
        dex
        bpl :-
        ldx pmode
        ldy pmax-1,x
        sty pc_t
        ldx plen
        cpx pc_t
        bcs @r
        sta pname,x
        inc plen
        jmp draw_prompt
@r:     rts

; ---------------------------------------------------------------------------
; Rename (M) and copy to another number (P)

k_rename:
        lda #P_NAME
        .byte $2C               ; (skips the lda)
k_copy: lda #P_COPY
        ldx lmode               ; effects only
        bne :+
        jmp prompt_start
:       rts

; name_start: the prompt starts with the effect's name (no trailing spaces)
name_start:
        lda sel
        jsr name_ptr
        ldy #7
:       lda (ptr3),y
        cmp #' '
        bne :+
        dey
        bpl :-
:       iny
        sty plen
        dey
        bmi :++
:       lda (ptr3),y
        sta pname,y
        dey
        bpl :-
:       jmp draw_prompt

; copy_start: the prompt starts with the first free number (a new effect)
copy_start:
        lda fx_count
        ldx #0
        ldy #0
:       cmp #100                ; hundreds
        bcc :+
        sbc #100
        inx
        bne :-
:       sta pc_t
        txa
        beq :+
        ora #'0'
        sta pname,y
        iny
:       lda pc_t
        ldx #0
:       cmp #10                 ; tens
        bcc :+
        sbc #10
        inx
        bne :-
:       sta pc_t
        txa
        bne :+
        cpy #0
        beq :++
:       ora #'0'
        sta pname,y
        iny
:       lda pc_t
        ora #'0'
        sta pname,y
        iny
        sty plen
        jmp draw_prompt

; name_ptr: A = effect -> ptr3 = its name
name_ptr:
        jsr mul8
        clc
        adc #<fx_names
        sta ptr3
        txa
        adc #>fx_names
        sta ptr3+1
        rts

; do_rename: the chosen effect gets the name typed (padded with spaces)
do_rename:
        lda #1
        sta names_dirty
        lda sel
        jsr name_ptr
        ldy #0
:       lda #' '
        cpy plen
        bcs :+
        lda pname,y
:       sta (ptr3),y
        iny
        cpy #8
        bne :--
        jmp draw_effect

; do_copy: the chosen effect to the number typed: the first free number
; adds one (bytes and name); an effect there gets the bytes, keeping its
; name (so R reverts the copy)
do_copy:
        lda #0                  ; the number (more than 255: no such)
        ldx #0
@d:     cpx plen
        beq @n
        sta pc_t
        cmp #26
        jcs @bad
        asl a                   ; * 10
        asl a
        adc pc_t
        asl a
        sta pc_t
        lda pname,x
        and #$0F
        adc pc_t
        jcs @bad
        inx
        bne @d
@n:     cmp sel
        beq @r                  ; itself: nothing to do
        cmp fx_count
        bcc @ok
        jne @bad                ; past the end
        cmp #MAX_FX
        jcs @bad
        tax                     ; a new one at the end
        inc fx_count
        lda #0
        sta slot_used,x
        txa
        ldy #1
        bne @new
@ok:    ldy #0
@new:   sty cp_new
        sta cp_to
        jsr row_addr            ; ptr2: the target row
        lda ptr
        sta ptr2
        lda ptr+1
        sta ptr2+1
        jsr fx_row
        ldy #11
:       lda (ptr),y
        sta (ptr2),y
        dey
        bpl :-
        lda cp_new              ; a new effect: the name too (one that is
        beq @shown              ; replaced keeps its own: R reverts it)
        lda sel
        jsr name_ptr
        lda ptr3
        sta ptr2
        lda ptr3+1
        sta ptr2+1
        lda cp_to
        jsr name_ptr
        ldy #7
:       lda (ptr2),y
        sta (ptr3),y
        dey
        bpl :-
@shown: lda cp_to               ; the copy is now the chosen one
        sta sel
        jsr show_sel
        jsr draw_effect
        jsr draw_status
        lda #<txt_copied
        ldx #>txt_copied
        jmp msg
@bad:   lda #<txt_nonum
        ldx #>txt_nonum
        jmp msg
@r:     rts

; ---------------------------------------------------------------------------
; Quit (C=+Q, or the close box at the top left): back to BASIC; first
; "save changes?" when the table differs from the one loaded or saved

k_quit: jsr hex_cancel
        jsr has_changes
        bcs :+
        jmp quit
:       lda #P_QUIT
        sta pmode
        jsr msg_row             ; "SAVE CHANGES?  YES  NO  CANCEL"
        lda #<txt_savech
        ldx #>txt_savech
        jsr print_txt
        ldx #24
        lda #<btn_quit
        ldy #>btn_quit
        jmp draw_bnc

; quit_save: YES: the save prompt; once saved, quit
quit_save:
        lda #1
        sta quit_after
        lda #2
        jmp prompt_start

; has_changes: carry set when the table differs from the one loaded or
; saved (effects added, bytes changed, a name changed)
has_changes:
        lda names_dirty
        bne @y
        lda fx_count
        cmp orig_count
        bne @y
        lda #0
        sta qi
:       lda qi
        cmp fx_count
        bcs @n
        jsr is_changed
        bcs @y
        inc qi
        bne :-
@n:     clc
        rts
@y:     sec
        rts

; sys_save (at start) / quit: what the program changes is kept and given
; back, so it returns as it came (to BASIC, or to a shell such as run64's
; loader, which hooks BASIC's READY in $0300 and lives in the tape buffer:
; neither is touched; no RESTOR, IOINIT or CINT)
sys_save:
        ldx #0                  ; (more than 128: count up)
:       lda ZP_SAVE_AT,x
        sta zp_save,x
        inx
        cpx #ZP_SAVE_N
        bne :-
        ldx #5                  ; VIC-II registers
:       ldy sys_regs,x
        lda $D000,y
        sta vic_save,x
        dex
        bpl :-
        lda COLOR
        sta vic_save+6
        lda MODE
        sta vic_save+7
        lda CINV
        sta cinv_save
        lda CINV+1
        sta cinv_save+1
        rts

; quit: back to whoever started the program (BASIC: READY.)
quit:   ldx #0                  ; first let go of the keys (C= + Q), at
        ldy #0                  ; most about a second: none are typed
@k:     lda #0                  ; into BASIC or a shell
        sta CIA1_PRA
        lda $DC01
        cmp #$FF
        beq @up
        dex
        bne @k
        dey
        bne @k
@up:    lda #$7F
        sta CIA1_PRA
        sei
        jsr sound_init          ; silence
        lda #0
        sta $D418               ; volume 0
        sta VIC_IMR             ; no raster IRQ
        lda #$FF
        sta VIC_IRR
        lda cinv_save           ; the IRQ as it was, from CIA 1's timer
        sta CINV
        lda cinv_save+1
        sta CINV+1
        lda #$81
        sta CIA1_ICR
        lda #$37                ; BASIC ROM back
        sta R6510
        ldx #0                  ; BASIC's zero page back
:       lda zp_save,x
        sta ZP_SAVE_AT,x
        inx
        cpx #ZP_SAVE_N
        bne :-
        ldx #5                  ; VIC-II: sprites, font, colours
:       ldy sys_regs,x
        lda vic_save,x
        sta $D000,y
        dex
        bpl :-
        lda vic_save+6
        sta COLOR               ; the cursor's colour
        lda vic_save+7
        sta MODE                ; SHIFT+C= as it was
        lda #0
        sta NDX                 ; no keys waiting
        sta QTSW                ; not in quotes
        sta INSRT               ; no inserts
        sta RVS                 ; no reverse
        jsr CLSR                ; clear the screen, cursor home
        ldx sp_save             ; back to SYS: BASIC carries on
        txs
        cli
        rts

sys_regs: .byte $11, $15, $18, $1A, $20, $21

prompt_cancel:
        lda #0
        sta quit_after
        sta pmode
        jmp draw_status

; ---------------------------------------------------------------------------
; Messages (row 24), for a few seconds

; msg: A/X -> font text, $FF-terminated
msg:    pha
        txa
        pha
        jsr msg_row
        pla
        tax
        pla
        jsr print_txt
        jmp msg_end

; msg_ascii: A/X -> ASCII (the drive status), Y characters
msg_ascii:
        sta ptr3
        stx ptr3+1
        sty st_y
        jsr msg_row
        ldy #0
:       cpy st_y
        beq msg_end
        lda (ptr3),y
        sty pc_y
        jsr ascii_to_font
        jsr put_char
        ldy pc_y
        iny
        bne :-
msg_end:
        lda #COL_PAPER
        sta pcolor
        lda #200                ; 4 seconds
        sta msg_t
        rts

msg_row:
        lda #COL_EDIT
        sta pcolor
        ldx #24
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #24
        lda #0
        jmp set_pos

; msg_clear: the status line back now
msg_clear:
        lda #0
        sta msg_t
        lda pmode
        bne :+
        jmp draw_status
:       rts

; msg_tick: once a frame; the status line again when the time is up
msg_tick:
        lda msg_t
        beq :+
        dec msg_t
        bne :+
        lda pmode
        bne :+
        jmp draw_status
:       rts

        .segment "RODATA"

magic:        .byte "SFX", FMT
pre_scratch:  .byte "S0:", 0
pre_drive:    .byte "0:", 0
sfx_none:     .byte 0
ext_son:      .byte ".SN64"         ; Sonido64's tables (SYS.md, File names)
EXT_LEN = * - ext_son
sfx_usr:      .byte ",U,W", 0      ; tables: user files (SYS.md)
sfx_usr_r:    .byte ",U", 0
sfx_seq:      .byte ",S,W", 0
name_bad:     .byte $22, "*,:=?@"    ; not in file names
name_bad_n = * - name_bad
txt_nodrive:  .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive

asc_head:     .byte "; Sonido64 export", $0D, $0A, "fx_tab:", $0D, $0A, 0
asc_byte:     .byte "        .byte ", 0
asc_cmt:      .byte "   ; ", 0

pr_lo:  .byte <txt_p_load, <txt_p_save, <txt_p_export, <txt_p_name, <txt_p_copy
pr_hi:  .byte >txt_p_load, >txt_p_save, >txt_p_export, >txt_p_name, >txt_p_copy
pmax:   .byte NAME_MAX, NAME_MAX, NAME_MAX, 8, 3
txt_p_name:   stext "NAME "
txt_p_copy:   stext "COPY TO NUMBER "
txt_p_load:   stext "LOAD "
txt_p_save:   stext "SAVE "
txt_p_export: stext "EXPORT "
txt_retstop:  stext "RETURN STOP"
txt_loading:  stext "LOADING..."
txt_saving:   stext "WRITING..."
txt_loaded:   stext "LOADED"
txt_saved:    stext "SAVED"
txt_exported: stext "EXPORTED"
txt_notable:  stext "NOT A SONIDO64 TABLE"
txt_copied:   stext "COPIED"
txt_savech:   stext "SAVE CHANGES? "
txt_nonum:    stext "NO SUCH NUMBER: UP TO THE FIRST FREE ONE"

        .segment "CODE"
