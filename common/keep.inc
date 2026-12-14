; ===========================================================================
; keep.inc - the names of KEEP's launcher part ($0110-$0135, docs/SHELL.md,
; The launcher): what the shells keep through a reset. Names only (no
; code), so a program can read KEEP without the launcher (INFO /K);
; launcher.inc includes it. The tiny preferences after it: sys.inc,
; prefs.inc.
; ===========================================================================

.ifndef k_sig
; KEEP: the shells' data (KEEP = $0110 in sys.inc; see docs/SYS.md)
k_sig    = KEEP                 ; "SH" when the rest is valid
k_old    = KEEP+2               ; IERROR as it was before the hook
k_dev    = KEEP+4               ; the program's drive
k_len    = KEEP+5               ; its name's length (at BUF)
k_err    = KEEP+6               ; how it ended: $80 READY, a BASIC error
                                ; number, $F0 + the KERNAL's error when it
                                ; was not loaded; $FF: nothing to report
k_id     = KEEP+7               ; the shell that ran it (SHELL_ID)
k_state  = KEEP+8               ; 2 bytes, that shell's own (Minibench: the
                                ; list's place)
k_shdev  = KEEP+10              ; the shell to return to: its drive,
k_shlen  = KEEP+11              ; its file's name: the length (0: ":*")
k_shname = KEEP+12              ; and the name, K_NAME bytes, without the
K_NAME   = 12                   ; "//:" (the launcher puts it before)
k_updev  = k_shname+K_NAME      ; the shell that started this one, if
k_uplen  = k_updev+1            ; one did (imon from Minibench): back to
k_upname = k_uplen+1            ; it when this one is left (0: none)
K_END    = k_upname+K_NAME
.if KEEP < KEEP_TINY            ; (C128 mode: the launcher's part after its code, c128/sys.inc)
        .assert K_END <= KEEP_TINY, error, "KEEP: the launcher's part reaches the tiny preferences"
.endif
.endif
