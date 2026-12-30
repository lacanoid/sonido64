; ===========================================================================
; assign - the assigns from the shell (docs/COMMANDS.md, File specs and
; assigns; docs/FILEAPI.md, Names and assigns), as AmigaDOS's ASSIGN:
;
;   ASSIGN              the assigns: the name, the drive (right-aligned),
;                       the path; PROG: and SYS: the given ones; "+" one
;                       more place for the name above
;   ASSIGN M: 10//MUSIC/  M: set: drive 10, the folder MUSIC ("10://MUSIC/"
;                       too; "*" the system's drive, KEEP's shell drive)
;   ASSIGN M: R:MUSIC/  M: the folder MUSIC in what R: is, then
;   ASSIGN M: 8 /A      M: one more place, looked in after the others
;   ASSIGN M:           M: cleared, all its places
;   ASSIGN M: 10 /S     set and saved; ASSIGN /S: saved as they are, in the
;                       file ASSIGNS (home's SYSTEM), read at each start
;
; The table is xdos64's (0.32, API 15: f_assign, in the REU), so they
; last through programs, xdos64 put again and a reset; past the power with
; /S; without xdos64 or
; an REU there are none: said so. A transient command, not CLI's own:
; CLI has no room (docs/CLI.md).
; The work is common/asgedit.inc's, shared with PREFS.
; ===========================================================================

        .include "sys.inc"
        .include "keep.inc"
        .include "proginfo.inc"
ULT_XDOS = 1
        .include "ultapi.inc"

.define ASSIGN_VERSION "0.03"

KEY_RETURN = $0D
ASG_TAB = $2000                 ; the table, two pages
ASG_OUT = CHROUT
HM_NAMES = 1                    ; (the file ASSIGNS: home's)
HM_DEV  = asg_drv

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIODATKH #T", "NAME,TARGET,ADD/S,SAVE/S"

        .segment "CODE"

start:  jsr asg_get             ; xdos64 with its table (an REU)?
        bcs msgr
        lda BUF                 ; a token: run from BASIC, no arguments
        bmi @list
        ldy COUNT
:       lda BUF,y
        beq @list
        iny
        cmp #' '
        beq :-
        dey
        jsr asg_line
        bcs msgr
        rts
@list:  jmp asg_list

; msgr: the text X (asg_t; $FF the drive's answer), a RETURN
msgr:   inx
        beq @a
:       lda asg_t-1,x
        beq @e
        jsr CHROUT
        inx
        bne :-
@a:     lda asg_ans,x
        beq @e
        jsr CHROUT
        inx
        bne @a
@e:     lda #KEY_RETURN
        jmp CHROUT

        .include "home.inc"
        .include "asgedit.inc"
