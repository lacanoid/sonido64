; ===========================================================================
; apps.inc - Minibench's apps table: which program opens which documents
; (docs/RESOURCES.md, Program files; docs/MINIBENCH.md, Opening documents)
;
; The table, in memory while Minibench runs: up to NAPPS programs, each its
; drive and its file name ("//:MIDIPLAY.R64", the .R64 itself or -APPS's ^ line, * the
; drive the file was found on, a name without a path in the root), and up
; to NDOCS document kinds, each an extension (".MID") or a CBM type (",U")
; and the program that claims it. Filled from -APPS, a resource file in
; Minibench's home (//:-APPS on its drive), at the start; from the apps
; (NAME.R64: the program with its resource lines as REM lines after its
; SYS line) of a directory read that it lacks (then -APPS written again);
; or all over again from the folder's .R64 files (F7, the SCAN button).
; Without any of it the built-in rules of k_run hold.
;
; -APPS is a resource file as a .APP is (tools/lines.py): numbered lines,
; linked as BASIC keeps a program, at $A000. App n (from 0) is lines
; 100*(n+1) on: its ^ line ("^*://:NAME", * the drive -APPS is on, or
; "^10://:NAME"), then its letters, one line ("+PNCEIDAGKJ !B #TEBR",
; docs/SYS.md, The letters; 0.62), then a line for each document kind
; (".MID", ",U"). Extensions are compared with their letters in any
; PETSCII case (fold). The letters are what RUN goes by when there is an
; -APPS (`!B` booted, `+H` for TURBO AUTO; mb/boot.inc, pi_get): no
; program's first block is read then. Kept small on purpose: no titles or
; assigns (the core is to keep a fuller table later, docs/RESOURCES.md).
; ===========================================================================

NAPPS    = 32                   ; programs
SPEC_LEN = 24                   ; a program's name ("//:NAME", 0) at most
NDOCS    = 64                   ; document kinds
DOC_LEN  = 8                    ; one: "." or "," and up to 6, then 0
KEY_LEN  = 20                   ; a program's file name (the key), at most
LET_LEN  = 24                   ; its letters ("+... !... #...", 0) at most
RES_AT   = $A000                ; a resource file's address (lines.py)
TOK_SYS  = $9E                  ; BASIC's SYS token (a program's first line)
TOK_REM  = $8F                  ; BASIC's REM token (REMX: a resource line)

; ap_load: -APPS from Minibench's home, if it is there
ap_load:
        lda #ta_rlen
        ldx #<txt_apps
        ldy #>txt_apps
        jsr SETNAM
        lda mb_drive
        sta ap_drv
        jsr ap_read
        lda d_ok                ; (read: RUN goes by the table's letters)
        sta ap_file
        rts
; ap_read: the resource file named (SETNAM) read from drive ap_drv, each
; line given to ap_line (counted in ap_lines); then the drive's answer,
; quietly. Secondary address 0, so a directory ("$:NAME") reads too
ap_read:
        lda drive
        pha
        lda ap_drv
        sta drive
        lda #$FF                ; (no ^ line yet)
        sta ap_cur
        jsr CLALL
        lda #2
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @close
        ldx #2
        jsr CHKIN
        bcs @close
        jsr getb                ; the address (a file not there: an error)
        jsr getb
        lda d_st
        bne @close
@line:  jsr getb                ; the link: 0 at the end
        sta d_link
        jsr getb
        ora d_link
        beq @close
        jsr getb                ; the line's number
        jsr getb
        lda d_st
        bne @close
        ldx #0                  ; the text, to its 0
@ch:    jsr getb
        beq @eol
        cpx #79
        bcs :+
        sta d_buf,x
        inx
:       cpx #2                  ; REMX first (a resource line): the text
        bne @nx                 ;  is what follows its space (the third
        lda d_buf               ;  byte, passed over); other lines are
        cmp #TOK_REM            ;  passed over by ap_line (a SYS seen)
        bne @nx
        lda d_buf+1
        cmp #'X'
        bne @nx
        ldx #0
        jsr getb
        beq @eol
@nx:    lda d_st
        beq @ch
@eol:   stx d_n
        inc ap_lines
        jsr ap_line
        lda d_st
        beq @line
@close: jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_quiet
        pla
        sta drive
        rts

; st_quiet: the drive's answer read, not shown (d_ok 1 when 00)
st_quiet:
        lda #1
        sta cs_quiet
        jsr read_status
        lda #0
        sta cs_quiet
        rts

; ap_line: a line of a resource file (d_buf, d_n): ^ a program, + ! # its
; letters, . , its documents, = an override (PREFS's TYPES page); the
; other kinds passed over. A SYS line (a program, not a
; resource file): ap_sys set; a NAME.R64 being scanned (ap_self, ap_i the
; file): it is the program, its REM lines after the SYS line read on (to
; BASIC's end); else the reading stopped
ap_line:
        lda d_n
        beq ap_r
        lda d_buf
        cmp #TOK_SYS
        bne :+
        sta ap_sys
        .if MB_SCAN
        lda ap_self
        jne ap_me
        .endif
        lda #$40                ; (as the file's end)
        sta d_st
        rts
:       cmp #'^'
        jeq ap_spec
        cmp #'.'
        beq ap_docs
        cmp #','
        beq ap_docs
        cmp #'='
        beq ap_ovr
        .if MB_LETTERS
        cmp #'+'
        beq :+
        cmp #'!'
        beq :+
        cmp #'#'
        bne ap_r
:       jmp ap_lets             ; (HICODE)
        .endif
ap_r:   rts

; ap_ovr: an override line, "=.MID *://:KLANG.R64" (PREFS's TYPES page,
; before the apps' lines): the kind's default app, the program after the
; space, put in the table now (its own ^ line later finds it) and the
; kind claimed for it first, so doc_ext finds it before any other claim.
; Not "=." or "=,": an assign (a .APP's), passed over
ap_ovr: lda d_buf+1
        cmp #'.'
        beq :+
        cmp #','
        bne ao_r
:       ldy #1                  ; past the kind, to its space
:       iny
        cpy d_n
        bcs ao_r
        lda d_buf,y
        cmp #' '
        bne :-
        iny
        jsr ap_spy              ; the program, as a ^ line's
        ldy #1
        bne ap_dy               ; the kind, for it (Y 1)
ao_r:   rts

; ap_docs: the document kinds on the line ("." an extension, "," a CBM
; type; several, between spaces), for the program of the last ^ line
ap_docs:
        ldy #0
ap_dy:  lda ap_cur
        bmi ap_r
@tok:   cpy d_n
        bcs ap_r
        lda d_buf,y
        cmp #' '
        bne :+
        iny
        bne @tok
:       cmp #'.'
        beq @ok
        cmp #','
        beq @ok
@skip:  iny                     ; (not a kind: passed over)
        cpy d_n
        bcs ap_r
        lda d_buf,y
        cmp #' '
        bne @skip
        beq @tok
@ok:    ldx ndocs
        cpx #NDOCS
        bcs ap_r
        lda ap_cur
        sta doc_app,x
        .if MB_SCAN             ; (a table made again in the session;
        lda #0                  ;  else BSS starts cleared): no run
        sta doc_opt,x           ;  switch yet
        .endif
        sty ap_s
        txa
        jsr doc_addr
        ldx ap_s
        ldy #0
:       cpx d_n
        bcs @e
        lda d_buf,x
        cmp #' '
        beq @e
        cmp #'/'                ; ".FOR/R": RETURN runs it with /R (0.73)
        beq @op
        cpy #DOC_LEN-1
        bcs @sk
        sta (ptr),y
        iny
@sk:    inx
        bne :-
@op:    lda d_buf+1,x           ; the switch's letter
        stx ap_s
        ldx ndocs
        sta doc_opt,x
        ldx ap_s
        inx
        bne @sk
@e:     lda #0
        sta (ptr),y
        inc ndocs
        txa
        tay
        jmp @tok
as_r:   rts

; ap_spec: a ^ line: the program, "*:NAME" (the drive the file was read
; from) or "8:NAME"; a NAME without a path ":" is in the root ("//:NAME").
; Another drive (U:): passed over; a program the table has (by its name):
; the lines after it are its (an override line put it there first).
; ap_spy: the same from d_buf + Y
ap_spec:
        ldy #1
ap_spy: lda #$FF
        sta ap_cur
        lda napps
        cmp #NAPPS
        bcs as_r
        lda d_buf,y
        cmp #'*'
        bne @num
        iny
        lda ap_drv
        bne @drv
@num:   lda #0
        sta ap_t
@dig:   lda d_buf,y
        sec
        sbc #'0'
        cmp #10
        bcs @nd
        sta ap_t2
        lda ap_t                ; x 10, + the digit
        asl a
        asl a
        adc ap_t
        asl a
        adc ap_t2
        sta ap_t
        iny
        cpy d_n
        bcc @dig
        rts
@nd:    lda ap_t
@drv:   cmp #8                  ; 8-30
        jcc ap_r
        cmp #31
        jcs ap_r
        sta ap_d
        lda d_buf,y
        cmp #':'
        jne ap_r
        iny
        sty ap_s
        lda #0                  ; the name: to a space or the end; a path?
        sta ap_t
:       cpy d_n
        bcs :++
        lda d_buf,y
        cmp #' '
        beq :++
        cmp #':'
        bne :+
        inc ap_t
:       iny
        bne :--
:       sty ap_e
        cpy ap_s
        jeq ap_r                ; (no name)
        lda napps               ; into the next place
        sta ap_hit              ; (k_appf: the program of a NAME.APP)
        jsr app_addr
        ldy #0
        lda ap_t
        bne @cp
        lda #'/'                ; no path: the root's
        sta (ptr),y
        iny
        sta (ptr),y
        iny
        lda #':'
        sta (ptr),y
        iny
@cp:    ldx ap_s
:       cpx ap_e
        bcs :+
        cpy #SPEC_LEN-1
        bcs :+
        lda d_buf,x
        sta (ptr),y
        inx
        iny
        bne :-
:       lda #0
        sta (ptr),y
        jsr spec_key            ; its name, as the key
        ldx #0
:       lda (ptr),y
        beq :+
        cpx #KEY_LEN
        bcs :+
        sta ap_key,x
        inx
        iny
        bne :-
:       stx ap_klen
        jsr app_find            ; the table has it: the lines are its
        bcc :+
        ldx ap_j
        stx ap_cur
        rts
:       ldx napps
        lda ap_d
        sta apt_drv,x
        stx ap_cur
        .if MB_LETTERS
        txa                     ; no letters yet
        jsr let_addr
        lda #0
        tay
        sta (ptr),y
        .endif
        inc napps
        rts

        .if MB_SCAN
; ap_me: the NAME.R64 read (ap_i) is the program: as the line "^*:NAME.R64"
ap_me:  lda ap_i
        jsr name_addr
        ldx ap_i
        ldy f_len,x
        sty ap_t
        ldy #0
:       lda (ptr3),y
        sta d_buf+3,y
        iny
        cpy ap_t
        bne :-
        iny
        iny
        iny
        sty d_n
        ldy #2
:       lda ap_star,y
        sta d_buf,y
        dey
        bpl :-
        jmp ap_spec
        .endif

; app_addr: A = an app -> ptr = its name (app_spec + A x 24); X = 0
app_addr:
        sta ptr
        asl a
        adc ptr                 ; x 3
        ldx #0
        stx ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1               ; x 24
        adc #<app_spec
        sta ptr
        lda ptr+1
        adc #>app_spec
        sta ptr+1
        rts
        .assert SPEC_LEN = 24 && NAPPS <= 32, error, "app_addr: x 24, under 32"

; doc_addr: A = a document kind -> ptr = it (doc_txt + A x 8); X = 0
doc_addr:
        ldx #0
        stx ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        adc #<doc_txt
        sta ptr
        lda ptr+1
        adc #>doc_txt
        sta ptr+1
        rts
        .assert DOC_LEN = 8, error, "doc_addr: x 8"

; spec_key: ptr = a program's name -> Y = where its key starts (after the
; last ":")
spec_key:
        ldy #0
        sty ap_t
@l:     lda (ptr),y
        beq @e
        iny
        cmp #':'
        bne @l
        sty ap_t
        beq @l
@e:     ldy ap_t
        rts

; app_find: carry set when a program in the table has the key ap_key
; (ap_klen characters)
app_find:
        ldx #0
@a:     cpx napps
        bcs @no
        stx ap_j
        txa
        jsr app_addr
        jsr spec_key
        ldx #0
@m:     lda (ptr),y
        cpx ap_klen
        beq @end
        jsr fold                ; (letters in any case)
        sta ne_t
        lda ap_key,x
        jsr fold
        cmp ne_t
        bne @nx
        iny
        inx
        bne @m
@end:   cmp #0
        beq @yes
@nx:    ldx ap_j
        inx
        bne @a
@no:    clc
        rts
@yes:   sec
        rts

; doc_ext: A = a file: carry set when a program claims its name's
; extension (letters in any case), A = that program
doc_ext:
        sta de_f
        jsr name_addr           ; (ptr3)
        ldx de_f
        lda f_len,x
        sta de_l
        lda #'.'
        sta de_k
        ldx #0
de_lp:  cpx ndocs
        bcs de_no
        stx de_i
        txa
        jsr doc_addr
        ldy #0
        lda (ptr),y
        cmp de_k
        bne de_nx
        cmp #','
        beq de_ty
        jsr name_ends           ; an extension
        bcs de_yes
        bcc de_nx
de_ty:  iny                     ; a type: its letter
        lda (ptr),y
        cmp de_l
        beq de_yes
de_nx:  ldx de_i
        inx
        bne de_lp
de_no:  clc
        rts
de_yes: ldx de_i
        lda doc_app,x
        sec
        rts

; doc_type: A = a type's first letter (S, U ...): carry set when a program
; claims it, A = that program
doc_type:
        sta de_l
        lda #','
        sta de_k
        ldx #0
        beq de_lp

; k_appf: RETURN on a NAME.APP (PRG): the program it is about, with no
; arguments (docs/RESOURCES.md, Program files): 1. the file itself when its
; first line is a SYS; 2. its ^ line's program; 3. NAME on the same drive
; (a "$:NAME" listing finds it); else NAME.APP NAMES NO PROGRAM
k_appf: lda sel
        jsr name_addr
        ldx sel
        lda f_len,x
        ldx ptr3
        ldy ptr3+1
        jsr ap_rd0              ; (ap_hit $FF, ap_sys 0)
        lda ap_sys              ; 1. a program itself
        jne run_prg
        lda ap_hit              ; 2. the ^ line's (* the .APP's drive)
        bmi @name
        jsr app_addr
        lda ptr
        sta ptr3
        lda ptr+1
        sta ptr3+1
        ldy #0
:       lda (ptr3),y
        beq :+
        iny
        bne :-
:       sty k_len
        lda ap_d
        jmp run_len
@name:  ldx sel                 ; 3. NAME, if it is there
        lda f_len,x
        sec
        sbc #4
        beq @none
        sta k_len
        lda #'$'                ; "$:NAME"
        sta d_buf
        lda #':'
        sta d_buf+1
        lda sel
        jsr name_addr
        ldy #0
:       lda (ptr3),y
        sta d_buf+2,y
        iny
        cpy k_len
        bne :-
        iny
        iny
        tya
        ldx #<d_buf
        ldy #>d_buf
        jsr ap_rd0
        lda ap_lines            ; the header, NAME, the blocks free
        cmp #3
        bcc @none
        lda sel
        jsr name_addr
        lda drive
        jmp run_len
@none:  lda #SFX_ERROR          ; NAME.APP NAMES NO PROGRAM
        jsr snd_play
        jsr msg_row
        lda sel
        jsr name_addr
        ldx sel
        lda f_len,x
        sta ap_t
        ldy #0
:       lda (ptr3),y
        jsr ascii_to_font
        sty ap_y
        jsr put_char
        ldy ap_y
        iny
        cpy ap_t
        bne :-
        lda #<txt_noprog
        ldx #>txt_noprog
        jsr print_txt
        jmp msg_end

; ap_rd0: the file A/X/Y names (SETNAM's) read with ap_read from the
; drive shown, its lines counted, a SYS or ^ line noted
ap_rd0: jsr SETNAM
        lda drive
        sta ap_drv
        lda #$FF
        sta ap_hit
        lda #0
        sta ap_sys
        sta ap_lines
        jmp ap_read

; ---------------------------------------------------------------------------
; The apps (.R64 files) of a directory

        .if MB_SCAN
; k_apps: F7, the SCAN button: the table made again from every .R64 file
; in the folder shown, and saved
k_apps:
        .if MB_DRIVE_U
        lda drive
        cmp #UDRV
        beq @r
        .endif
        lda #SFX_ACTIVATE
        jsr snd_play
        lda #0
        sta napps
        sta ndocs
        inc ap_force
        jsr busy_on
        jsr ap_scan
        dec ap_force
        jmp busy_off
@r:     rts

; ap_scan: the list's .R64 files the table lacks, read
; (the status line says how many); something added, -APPS written
ap_scan:
        lda #0
        sta ap_n
        jsr ap_each             ; (0: counted)
        lda ap_n
        ora ap_force
        bne :+
        rts
:       jsr msg_row             ; READING n .R64 FILES...
        lda #<txt_rdapp
        ldx #>txt_rdapp
        jsr print_txt
        lda ap_n
        jsr print_n2
        lda #<txt_appf
        ldx #>txt_appf
        jsr print_txt
        jsr msg_end
        lda napps
        sta ap_old
        lda #1                  ; (1: read)
        jsr ap_each
        lda napps
        cmp ap_old
        bne :+
        lda ap_force
        bne :+
        jmp msg_clear
:       jsr draw_list           ; (the icons)
        jsr ap_save
        bcs @fail
        lda ap_force
        bne :+
        jmp msg_clear
:       jsr msg_row             ; n APPS, SAVED
        lda napps
        jsr print_n2
        lda #<txt_saved
        ldx #>txt_saved
        jsr print_txt
        jmp msg_end
@fail:  lda #<txt_nosave
        ldx #>txt_nosave
        jmp msg

        .elseif MB_PREFSCAN | MB_UPDATEDB
; k_apps: F7, the SCAN button, in a Bench without its own SCAN (every
; build now): PREFS /SCAN (cmds/prefs.s, its APPS page) from Bench's
; drive when the apps table has PREFS.R64, else (or without MB_PREFSCAN)
; the command UPDATEDB (cmds/updatedb.s; the .d64 has no PREFS); either
; scans Bench's drive and writes //:-APPS there, and Bench, back, reads
; it as at any start (ap_load; from the REU too: it starts again)
k_apps:
        lda #SFX_ACTIVATE
        jsr snd_play
        jsr busy_on
        jsr keep_place
        lda mb_drive            ; from Bench's drive
        sta k_dev
        jsr sh_self
        .if MB_PREFSCAN
        ldx #TP_KEY-1           ; PREFS.R64 in the table?
        stx ap_klen
:       lda txt_prefs+3,x
        sta ap_key,x
        dex
        bpl :-
        inc ap_klen
        jsr app_find
        ldx #0
          .if MB_UPDATEDB
        bcs :+
        ldx #txt_updb-txt_prefs
:
          .endif
        .else
        ldx #0
        .endif
        ldy #0                  ; the command line: the name (k_len,
@nm:    lda txt_prefs,x         ;  COUNT), then its argument
        beq @e
        cmp #' '
        beq @e
        sta BUF,y
        inx
        iny
        bne @nm
@e:     sty k_len
        sty COUNT
:       lda txt_prefs,x
        sta BUF,y
        beq :+
        inx
        iny
        bne :-
:       jmp run_go
txt_prefs:
        .if MB_PREFSCAN
          .byte "//:PREFS.R64 /SCAN", 0
TP_KEY = 9                      ; ("PREFS.R64")
        .endif
        .if MB_UPDATEDB
txt_updb: .byte "//:UPDATEDB", 0
        .endif
        .endif
; print_n2, print_n3: A (0-255), in as many digits as it needs
print_n2:
print_n3:
        sta num
        ldx #0
        stx num+1
        inx
        cmp #10
        bcc :+
        inx
        cmp #100
        bcc :+
        inx
:       jmp print_u16w

        .if MB_SCAN
; ap_each: A = 0: ap_n counts the NAME.R64 files (PRG) the table lacks
; (by the file's name, the key); 1: they are read, each the program
ap_each:
        sta ap_pass
        ldx #0
@f:     cpx nfiles
        bcs @r
        stx ap_i
        lda f_type,x
        cmp #'P'
        bne @nx
        lda f_len,x             ; NAME.R64: the key
        cmp #KEY_LEN+1
        bcs @nx
        sta ap_klen
        txa
        ldx #<ext_r64
        ldy #>ext_r64
        jsr file_ends
        bcc @nx
        ldy #0
:       lda (ptr3),y
        sta ap_key,y
        iny
        cpy ap_klen
        bne :-
        jsr app_find
        bcs @nx
        lda ap_pass
        bne @rd
        inc ap_n
        bne @nx
@rd:    lda ap_i                ; read it
        jsr name_addr
        ldx ap_i
        lda f_len,x
        ldx ptr3
        ldy ptr3+1
        jsr SETNAM
        lda drive
        sta ap_drv
        inc ap_self
        jsr ap_read
        dec ap_self
@nx:    ldx ap_i
        inx
        bne @f
@r:     rts

; ap_save: the table written to -APPS in Minibench's home (scratched,
; then written); carry set when the drive refused (write protected, full)
ap_save:
        lda drive
        pha
        lda mb_drive
        sta drive
        lda #1
        sta cs_quiet
        lda #ta_slen            ; S//:-APPS (its answer not looked at)
        ldx #<txt_scr
        ldy #>txt_scr
        jsr cmd_status
        jsr CLALL
        lda #ta_wlen
        ldx #<txt_apps
        ldy #>txt_apps
        jsr SETNAM
        lda #2
        ldx drive
        ldy #2
        jsr SETLFS
        jsr OPEN
        jcs @end
        ldx #2
        jsr CHKOUT
        jcs @end
        lda #<RES_AT            ; the address, and the first line's
        sta wr_a
        jsr CHROUT
        lda #>RES_AT
        sta wr_a+1
        jsr CHROUT
        lda #0                  ; line 0: PRINT"RUN64 RESOURCE":END, so
        sta ln_num              ;  RUN says what it is (0.63; tools/
        sta ln_num+1            ;  lines.py; ap_read passes it over:
        tax                     ;  not REMX)
:       lda ap_stub,x
        sta d_buf,x
        inx
        cpx #AP_STUB_N
        bne :-
        lda #AP_STUB_N-3        ; (wr_line adds REMX's 3)
        sta d_n
        jsr wr_line
        ldx #2                  ; then every line REMX and a space first,
:       lda ap_remx,x           ;  the text from d_buf+3
        sta d_buf,x
        dex
        bpl :-
        lda #0
        sta ln_base
        sta ln_base+1
        ldx #0
@app:   cpx napps
        jcs @fin
        stx ap_j
        lda ln_base             ; its lines from 100 x (n + 1)
        clc
        adc #100
        sta ln_base
        sta ln_num
        lda ln_base+1
        adc #0
        sta ln_base+1
        sta ln_num+1
        lda #'^'                ; ^*://:NAME (* the drive -APPS is on), or
        sta d_buf+3             ;  ^9://:NAME
        ldy #1
        lda apt_drv,x
        cmp mb_drive
        bne :+
        lda #'*'
        bne :++
:       jsr dec_split
        cpx #'0'
        beq :+
        pha
        txa
        sta d_buf+3,y
        iny
        pla
:       sta d_buf+3,y
        iny
        lda #':'
        sta d_buf+3,y
        iny
        sty ap_s
        lda ap_j
        jsr app_addr
        ldx ap_s
        ldy #0
:       lda (ptr),y
        beq :+
        sta d_buf+3,x
        inx
        iny
        bne :-
:       stx d_n
        jsr wr_line
        jsr ap_wlet             ; its letters (HICODE)
        ldx #0                  ; its documents, a line each
@d:     cpx ndocs
        bcs @na
        lda doc_app,x
        cmp ap_j
        bne @dn
        stx de_i
        inc ln_num
        bne :+
        inc ln_num+1
:       txa
        jsr doc_addr
        ldy #0
:       lda (ptr),y
        beq :+
        sta d_buf+3,y
        iny
        bne :-
:       sty d_n
        jsr wr_line
        ldx de_i
@dn:    inx
        bne @d
@na:    ldx ap_j
        inx
        jne @app
@fin:   lda #0                  ; the end: a 0 link
        jsr CHROUT
        lda #0
        jsr CHROUT
@end:   jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_quiet
        pla
        sta drive
        lda d_ok                ; (saved: there is an -APPS)
        ora ap_file
        sta ap_file
        lda d_ok                ; carry set: not saved
        eor #1
        lsr a
        rts
        .endif

        .segment "RODATA"
ap_stub:  .byte $99, $22, "RUN64 RESOURCE", $22, ":", $80  ; PRINT ... :END
AP_STUB_N = * - ap_stub
ap_remx:  .byte TOK_REM, "X "    ; a resource line's first 3 bytes
; "S//:-APPS,P,W": the scratch, the name to read, the name to write (the
; stub was between them from 0.63: the scratch was "S<stub>//:-APPS")
txt_scr:  .byte "S"
txt_apps: .byte "//:-APPS"
ta_rlen = * - txt_apps
ta_slen = * - txt_scr
          .byte ",P,W"
ta_wlen = * - txt_apps
ext_app:  .byte ".APP", 0
ext_r64:  .byte ".R64", 0
        .if MB_SCAN
ap_star:  .byte "^*:"
txt_rdapp: stext "READING "
txt_appf:  stext " .R64 FILES..."
txt_saved: stext " APPS, SAVED"
txt_nosave: stext "-APPS NOT SAVED"
        .endif
txt_noprog: stext " NAMES NO PROGRAM"

        .segment "BSS"
napps:    .res 1                ; the programs in the table
ndocs:    .res 1                ; the document kinds
apt_drv:  .res NAPPS            ; each program's drive
app_spec: .res NAPPS*SPEC_LEN   ;  and its name ("//:NAME", 0)
doc_app:  .res NDOCS            ; each document kind's program
doc_opt:  .res NDOCS            ;  the switch RETURN runs it with (R: /R; 0 none)
op_opt:   .res 1                ; k_open_d: that switch, for the document opened
doc_txt:  .res NDOCS*DOC_LEN    ;  and the kind (".MID", ",U"; 0)
apt_let:  .res NAPPS*LET_LEN    ; each program's letters ("+... #...", 0)
ap_file:  .res 1                ; not 0: there is an -APPS (read or saved)
ap_key:   .res KEY_LEN          ; a program's key: its name
ap_klen:  .res 1
ap_cur:   .res 1                ; the program of the last ^ line ($FF none)
ap_drv:   .res 1                ; the drive of the file read
ap_d:     .res 1
ap_s:     .res 1
ap_e:     .res 1
ap_t:     .res 1
ap_t2:    .res 1
ap_j:     .res 1
ap_i:     .res 1
ap_y:     .res 1
ap_n:     .res 1                ; .R64 files to read
ap_old:   .res 1
ap_pass:  .res 1
ap_force: .res 1                ; 1: F7 (all again, saved even if none)
ap_lines: .res 1                ; ap_read: the lines read
ap_sys:   .res 1                ;  not 0: the file is a program (SYS)
ap_self:  .res 1                ;  not 0: a NAME.R64 scanned (ap_each)
ap_hit:   .res 1                ;  the place its ^ line's program went
cs_quiet: .res 1                ; 1: cmd_status shows nothing
op_drv:   .res 1                ; k_open_d: the program's drive
op_sel:   .res 1                ; k_open_d: the document
de_f:     .res 1
de_l:     .res 1
de_i:     .res 1
de_n:     .res 1
de_o:     .res 1
de_y:     .res 1
ne_t:     .res 1                ; (name_ends, app_find)
de_k:     .res 1                ; the kind looked for: . or ,
wr_a:     .res 2                ; ap_save: the next line's address
ln_num:   .res 2                ;  this line's number
ln_base:  .res 2                ;  this app's first

        .segment "HICODE"
        .if MB_LETTERS
; let_addr: A = an app -> ptr = its letters (apt_let + A x 24); X = 0
let_addr:
        jsr app_addr
        lda ptr
        clc
        adc #<(apt_let - app_spec)
        sta ptr
        lda ptr+1
        adc #>(apt_let - app_spec)
        sta ptr+1
        rts
        .assert LET_LEN = SPEC_LEN, error, "let_addr: x 24, as app_addr"

; ap_lets: a + ! # line (d_buf, d_n): the letters of the program of the
; last ^ line (in a NAME.R64, line 20: REM+... #...), after those it has
; (a space between), cut at LET_LEN - 1
ap_lets:
        lda ap_cur
        bmi @r
        jsr let_addr
        ldy #$FF                ; (to the end of what it has)
:       iny
        lda (ptr),y
        bne :-
        tya
        beq @cp
        lda #' '
        bne @put
@cp:    cpx d_n
        bcs @e
        lda d_buf,x
        inx
@put:   cpy #LET_LEN-1
        bcs @e
        sta (ptr),y
        iny
        bne @cp
@e:     lda #0
        sta (ptr),y
@r:     rts

        .if MB_SCAN
; ap_wlet: ap_save: the letters of app ap_j as the next line, if it has
; any
ap_wlet:
        lda ap_j
        jsr let_addr
        ldy #0
:       lda (ptr),y
        beq :+
        sta d_buf+3,y
        iny
        bne :-
:       tya
        beq @r
        sty d_n
        inc ln_num
        bne :+
        inc ln_num+1
:       jmp wr_line
@r:     rts

; wr_line: d_buf (d_n characters after REMX and its space, its first 3)
; as the line ln_num: the link (the next line's address), the number, the
; text, 0 (HICODE)
wr_line:
        lda d_n
        clc
        adc #3
        sta d_n
        adc #5
        adc wr_a
        sta wr_a
        lda wr_a+1
        adc #0
        sta wr_a+1
        lda wr_a
        jsr CHROUT
        lda wr_a+1
        jsr CHROUT
        lda ln_num
        jsr CHROUT
        lda ln_num+1
        jsr CHROUT
        ldy #0
:       cpy d_n
        bcs :+
        lda d_buf,y
        sty ap_y
        jsr CHROUT
        ldy ap_y
        iny
        bne :-
:       lda #0
        jmp CHROUT
        .endif
        .endif

        .segment "CODE"
