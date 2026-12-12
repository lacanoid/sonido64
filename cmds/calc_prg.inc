; ===========================================================================
; calc_prg.inc - CALC's programs and files (calc.s): to come (step 4:
; PRGM mode, labels, GTO GSB RTN, tests, flags, DSE ISG, SAVE and LOAD of
; NAME.CAL). CALC 0.01: these do nothing yet; HYP waits for step 2.
; ===========================================================================

a_lbl:
a_gto:
a_gsb:
a_rtn:
a_rs:
a_pse:
a_dse:
a_isg:
a_dsz:
a_isz:
a_sf:
a_cf:
a_fq:
a_xi:
a_test:
a_pr:
a_mode:
a_sst:
a_bst:
a_clp:
a_hyp:
a_ahyp:
prg_insert:
prg_delete:
prg_stop:
prg_goto_step:
run_steps:
draw_prog:
do_load:
k_save:
k_load:
        rts

; take_args: a file named on the command line (to come): none
take_args:
        lda #0
        sta nlen
        rts

; k_new: C= + N: everything as new
k_new:  jsr calc_reset
        jmp draw_screen

        .segment "BSS"
nlen:   .res 1                  ; the length of the file's name
        .segment "HICODE"
