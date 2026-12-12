; ===========================================================================
; calc_int.inc - CALC's INTEGER mode (calc.s): to come (step 3: HEX DEC
; OCT BIN, word sizes 1-64, 1's and 2's complement, unsigned, the bit
; operations). CALC 0.01 has FLOAT only: these do nothing yet.
; ===========================================================================

i_digit:
i_chs:
i_back:
i_add:
i_sub:
i_mul:
i_div:
i_sto_op:
i_rcl_op:
i_sqrt:
i_abs:
a_sl:
a_sr:
a_rl:
a_rr:
a_rlc:
a_rrc:
a_rln:
a_rrn:
a_rlcn:
a_rrcn:
a_maskl:
a_maskr:
a_rmd:
a_xor:
a_and:
a_or:
a_not:
a_sb:
a_cb:
a_bq:
a_nb:
a_lj:
a_asr:
a_dblm:
a_dbld:
a_dblr:
a_wsize:
a_ones:
a_twos:
a_uns:
a_hex:
a_decm:
a_oct:
a_bin:
a_flt:
a_intg:
int_setws:
        rts

; fmt_int: an integer slot as text (to come)
fmt_int:
        lda #0
        sta olen
        rts
