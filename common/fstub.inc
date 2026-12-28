; ===========================================================================
; fstub.inc - the file API's serial bus source (docs/FILEAPI.md): f_open,
; f_read, f_write, f_close (and f_dir, FS_DIR) on the KERNAL, with the
; 1 MHz switch. The stub
; a program carries to work without xdos64; xdos64's files library is the
; same code (FS_LIB: the KERNAL through its own calls, the switch where
; tb_find found the U64's turbo, tg_ok).
;
;   fs_call   Y = FN_OPEN, FN_READ, FN_WRITE, FN_CLOSE or FN_DIR, A/X =
;             the FCB: carry clear, or carry set and A = the error (FE_EOF,
;             FE_IO, or the KERNAL's 1-9); f_read, f_write, f_dir: X/Y the
;             bytes done. f_read of 256 bytes or more, with FS_BRK defined
;             (the library; a program that knows FE_STOP: 47 bytes): FE_STOP
;             when RUN/STOP is held (looked at every 256 bytes; the key
;             let go and forgotten before it returns)
;   f_dir     (FS_DIR; the library has it) a directory's next line, as
;             f_read but ended by its 0: the link, the blocks, the text and
;             its 0 (FC_LEN at most; the listing's end: FE_EOF). The file
;             opened as "$" (SA 0), its 2-byte load address read first;
;             the line made a record by common/fdir.inc
;
; The FCB, 16 bytes in the program's memory (the core keeps nothing):
;   FC_NLEN .. FC_NAME  f_open: as SETNAM and SETLFS take them (the
;             KERNAL's FNLEN, LA, SA, FA, FNADR, in its order): the name's
;             length, the file's number, its secondary address, the drive,
;             the name's address; the type and mode in the name, as the
;             drive takes them ("@0:NAME,S,W", ",S,A")
;   FC_LEN    f_read, f_write: the length (2 bytes), FC_BUF the buffer
;   FC_STOP   f_read: a byte that ends the read too (13: a line), or 0
;   FC_SRC    the source: 0, the serial bus (the only one now)
;
; Assigns (docs/FILEAPI.md, Names and assigns): a name that starts with
; one, 1-4 letters and ":" (after a "$" or "@"; not on channel 15), is
; xdos64's: its library makes it the assign's drive and path. The stub
; has none: f_open answers FE_AS (fs_as, 58 bytes; FS_NOAS leaves it
; out, and so does FS_DIR unless FS_AS: a directory reader opens "$"
; names only). Every other name goes to the drive as it is.
;
; The program defines FS_FNLEN, the KERNAL's FNLEN (sys.inc's; the
; languages have a variable of that name). Written in what both assemblers
; take (ca65 and languages/asm6502.py): plain labels, no macros. The
; switch: $D031 kept, 0 written, put back after (a C64, a C128 and VICE
; read $FF there: nothing changes). About 190 bytes.
; ===========================================================================

FC_NLEN  = 0
FC_LFN   = 1
FC_SA    = 2
FC_DEV   = 3
FC_NAME  = 4
FC_LEN   = 6
FC_STOP  = 8
FC_SRC   = 9
FC_BUF   = 10
FC_N     = 16
FN_OPEN  = 0
FN_READ  = 1
FN_WRITE = 2
FN_CLOSE = 3
FN_DIR   = 5                    ; (4 is the clipboard's place: uf_f_open + 4)
FE_EOF   = $40                  ; f_read: the file's end (X/Y: what came)
FE_IO    = $80                  ; the bus's status says no (ST: STATUS)
FE_STOP  = $20                  ; f_read (FS_BRK): RUN/STOP ended it
FE_AS    = $41                  ; f_open: NAME: an assign, not set (or no
                                ;  assigns here: the stub, no REU)
FS_TB    = $D031                ; the U64's speed (common/turbo.inc)
FS_CIA   = $DC00                ; the keyboard's ports (FS_BRK)

.ifndef FS_NOCODE
.ifndef FS_LIB
.ifndef FS_NOAS
.ifdef FS_DIR
.ifndef FS_AS
FS_NOAS = 1
.endif
.endif
.endif
fk_open   = OPEN
fk_close  = CLOSE
fk_chkin  = CHKIN
fk_chkout = CHKOUT
fk_clrchn = CLRCHN
fk_chrin  = CHRIN
fk_chrout = CHROUT
.endif

fs_call: STA fs_f+1
        STX fs_f+2
        LDA FS_TB               ; the speed kept, 1 MHz for the call
        STA fs_sp
.ifdef FS_LIB
        LDA tg_ok               ; (xdos64: where the speed switches)
        BEQ fs_c1
.endif
        LDA #0
        STA FS_TB
fs_c1:  JSR fs_go
        PHA
.ifdef FS_LIB
        LDA tg_ok
        BEQ fs_c2
.endif
        LDA fs_sp
        STA FS_TB
fs_c2:  PLA
        RTS
fs_go:  STY fs_k
        LDY #FC_NAME+1          ; (f_open: SETNAM's and SETLFS's bytes)
fs_o1:  JSR fs_f
        STA FS_FNLEN,Y
        DEY
        BPL fs_o1
        LDA fs_k
        BEQ fs_op
        CMP #FN_CLOSE
        BCC fs_rw
.ifdef FS_DIR
        BNE fs_rw               ; (f_dir: a read, fs_k 2 after the LSR)
.endif
        LDA FS_FNLEN+FC_LFN
        JMP fk_close
fs_op:
.ifndef FS_LIB
.ifndef FS_NOAS
        JSR fs_as
        BCS fs_x
.endif
.endif
        JMP fk_open
; f_read, f_write: the length, the stop byte, the buffer (into fs_m, the
; byte after fs_stop: FC_SRC's place there is the opcode's)
fs_rw:  LDY #FC_BUF+1
fs_r1:  JSR fs_f
        STA fs_n-FC_LEN,Y
        DEY
        CPY #FC_LEN
        BCS fs_r1
        LDX FS_FNLEN+FC_LFN
        LDA #0
        STA fs_d
        STA fs_d+1
        STA STATUS
        LSR fs_k                ; (carry: FN_READ, FN_DIR)
        BCC fs_w
        LDA #$8D                ; (fs_m: STA abs)
        STA fs_m
        JSR fk_chkin
        BCS fs_x
fs_rl:  JSR fs_end
        BEQ fs_ok
.ifdef FS_BRK                  ; (the program or the library wants it)
        LDA fs_d                ; RUN/STOP held? Each 256 bytes (not in a
        BNE fs_rk               ;  line's or a directory's short read). The
        LDA fs_n+1              ;  key's line itself, its row chosen (port
        BEQ fs_rk               ;  A $7F, as each keyboard scan leaves it;
        LDA FS_CIA+1            ;  else a joystick in port 2 pulls)
        BMI fs_rk
        LDA FS_CIA
        CMP #$7F
        BNE fs_rk
        JSR fk_clrchn
fs_s1:  LDX #0                  ; let go (256 looks alike: it bounces) and
fs_s2:  LDA FS_CIA+1            ;  forgotten: the program must not take it
        BPL fs_s1               ;  for a key of its own (many quit)
        DEX
        BNE fs_s2
        STX NDX
        LDA #$FF
        STA STKEY
        LDA #FE_STOP
        SEC
        BCS fs_dn
fs_rk:
.endif
        JSR fk_chrin
        JSR fs_m
        LDX STATUS
        BNE fs_st
.ifdef FS_DIR
        LDX fs_k                ; (f_dir 2, f_read 0)
        BEQ fs_r2
        TAX                     ; a 0 after the link and the blocks: the
        BNE fs_rl               ;  line's end
        LDX fs_d
        CPX #5
        BCS fs_ok
        BCC fs_rl
fs_r2:
.endif
        LDX fs_stop
        BEQ fs_rl
        CMP fs_stop
        BNE fs_rl
fs_ok:  JSR fk_clrchn
        CLC
fs_dn:  LDX fs_d
        LDY fs_d+1
fs_x:   RTS
fs_w:   LDA #$AD                ; (fs_m: LDA abs)
        STA fs_m
        JSR fk_chkout
        BCS fs_x
fs_wl:  JSR fs_end
        BEQ fs_ok
        JSR fs_m
        JSR fk_chrout
        LDX STATUS
        BEQ fs_wl
fs_st:  TXA                     ; the end, or the bus's error
        AND #$BF
        BEQ fs_eof
        LDA #FE_IO
        .byte $2C
fs_eof: LDA #FE_EOF
        PHA
        JSR fk_clrchn
        PLA
        SEC
        BCS fs_dn
; fs_end: Z set when the length is done
fs_end: LDX fs_d
        CPX fs_n
        BNE fs_e9
        LDX fs_d+1
        CPX fs_n+1
fs_e9:  RTS
fs_f:   LDA $FFFF,Y             ; (the FCB: fs_call; fs_as: the name)
        RTS
.ifndef FS_LIB
.ifndef FS_NOAS
; fs_as: carry set and A = FE_AS when the name SETNAM's bytes (FS_FNLEN
; ...) give starts with an assign; X, Y lost
fs_as:  LDA FS_FNLEN+FC_SA
        CMP #15
        BEQ fs_a9
        LDA FS_FNLEN+FC_NAME
        STA fs_f+1
        LDA FS_FNLEN+FC_NAME+1
        STA fs_f+2
        LDY #0
        JSR fs_f
        CMP #'$'
        BEQ fs_a1
        CMP #'@'
        BNE fs_a2
fs_a1:  INY
fs_a2:  LDX #0
fs_a3:  CPY FS_FNLEN
        BCS fs_a9
        JSR fs_f
        INY
        CMP #':'
        BEQ fs_a4
        CMP #'A'
        BCC fs_a9
        CMP #'Z'+1
        BCS fs_a9
        INX
        CPX #5
        BCC fs_a3
fs_a9:  CLC
        RTS
fs_a4:  TXA
        BEQ fs_a9
        LDA #FE_AS
        SEC
        RTS
.endif
.endif
fs_k:   .byte 0                 ; the function
fs_sp:  .byte 0                 ; the speed found
fs_d:   .byte 0, 0              ; the bytes done
fs_n:   .byte 0, 0              ; FC_LEN, FC_STOP, then fs_m's address
fs_stop: .byte 0
fs_m:   STA $FFFF               ; (STA or LDA: the buffer's byte; A kept)
        INC fs_m+1              ; the buffer's place on, one byte more done
        BNE fs_m1
        INC fs_m+2
fs_m1:  INC fs_d
        BNE fs_m2
        INC fs_d+1
fs_m2:  RTS
.endif
