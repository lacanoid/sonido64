; ===========================================================================
; calc_tab.inc - CALC's actions and its two keypads (calc.s)
;
; An action is what a key does (a number 1-255): its name (4 characters,
; on the keypad and in a program's listing), the routine that does it, its
; flags. A program step is an action and its argument (STO 3, LBL A).
; The actions' numbers are in the programs of NAME.CAL files (and
; tools/calprg.py reads them from here): a new action goes at the end,
; none is taken out or moved.
; ===========================================================================

AF_ARG   = $07                  ; the argument it asks for:
AK_REG   = 1                    ;  a register (STO, RCL: + - * / first, . I (i))
AK_LBL   = 2                    ;  a label 0-9, A-F (GTO, GSB: I too, 16)
AK_DIG   = 3                    ;  a digit 0-9 (FIX, SF ...)
AK_GTO   = 4                    ;  a label, or . and a step (GTO)
AF_NOREC = $08                  ; done at once, in PRGM mode too
AF_ENTRY = $10                  ; part of typing a number (it goes on)

act_n .set 0

; action SYM, "NAME", routine, flags
.macro action sym, nm, hnd, fl
sym = act_n
        .pushseg
        .segment "ANAME"
        .local s
s:      .byte nm
        .res 4 - (* - s), ' '
        .segment "AHLO"
        .byte <(hnd)
        .segment "AHHI"
        .byte >(hnd)
        .segment "AFLAG"
        .byte fl
        .popseg
act_n .set act_n + 1
.endmacro

        .segment "ANAME"
act_name:
        .segment "AHLO"
act_lo:
        .segment "AHHI"
act_hi:
        .segment "AFLAG"
act_fl:
        .segment "HICODE"

        action A_NONE,  "    ", a_nop, AF_NOREC
        action A_D0,    "0", a_digit, AF_ENTRY
        action A_D1,    "1", a_digit, AF_ENTRY
        action A_D2,    "2", a_digit, AF_ENTRY
        action A_D3,    "3", a_digit, AF_ENTRY
        action A_D4,    "4", a_digit, AF_ENTRY
        action A_D5,    "5", a_digit, AF_ENTRY
        action A_D6,    "6", a_digit, AF_ENTRY
        action A_D7,    "7", a_digit, AF_ENTRY
        action A_D8,    "8", a_digit, AF_ENTRY
        action A_D9,    "9", a_digit, AF_ENTRY
        action A_DA,    "A", a_digit, AF_ENTRY
        action A_DB,    "B", a_digit, AF_ENTRY
        action A_DC,    "C", a_digit, AF_ENTRY
        action A_DD,    "D", a_digit, AF_ENTRY
        action A_DE,    "E", a_digit, AF_ENTRY
        action A_DF,    "F", a_digit, AF_ENTRY
        action A_DOT,   ".", a_dot, AF_ENTRY
        action A_EEX,   "EEX", a_eex, AF_ENTRY
        action A_CHS,   "CHS", a_chs, AF_ENTRY
        action A_BACK,  {G_BACK}, a_back, AF_ENTRY | AF_NOREC
        action A_ENTER, "ENT", a_enter, 0
        action A_CLX,   "CLx", a_clx, 0
        action A_RDN,   {"R", G_DOWN}, a_rdn, 0
        action A_RUP,   {"R", G_UP}, a_rup, 0
        action A_XY,    {"x", G_SWAP, "y"}, a_xy, 0
        action A_LSTX,  "LST", a_lstx, 0
        action A_ADD,   "+", a_add, 0
        action A_SUB,   "-", a_sub, 0
        action A_MUL,   "*", a_mul, 0
        action A_DIV,   "/", a_div, 0
        action A_STO,   "STO", a_sto, AK_REG
        action A_RCL,   "RCL", a_rcl, AK_REG
        action A_F,     "f", a_nop, AF_NOREC
        action A_G,     "g", a_nop, AF_NOREC
        action A_PR,    "P/R", a_pr, AF_NOREC
        action A_MODE,  "MODE", a_mode, AF_NOREC
        action A_SST,   "SST", a_sst, AF_NOREC | AF_ENTRY
        action A_BST,   "BST", a_bst, AF_NOREC
        action A_CLP,   "CLP", a_clp, AF_NOREC
        action A_HYP,   "HYP", a_hyp, AF_NOREC
        action A_AHYP,  {"HYP", G_INV}, a_ahyp, AF_NOREC
; the scientific functions (FLOAT; calc_fp.inc)
        action A_SQRT,  {G_SQRT, "x"}, a_sqrt, 0
        action A_SQ,    {"x", G_SQ}, a_sq, 0
        action A_INV,   {"x", G_INV}, a_inv, 0
        action A_POW,   {"y", G_SUPX}, a_pow, 0
        action A_LN,    "LN", a_ln, 0
        action A_EXP,   {"e", G_SUPX}, a_exp, 0
        action A_LOG,   "LOG", a_log, 0
        action A_ALOG,  {"10", G_SUPX}, a_alog, 0
        action A_PCT,   "%", a_pct, 0
        action A_DPCT,  {G_DELTA, "%"}, a_dpct, 0
        action A_SIN,   "SIN", a_sin, 0
        action A_COS,   "COS", a_cos, 0
        action A_TAN,   "TAN", a_tan, 0
        action A_ASIN,  "ASN", a_asin, 0
        action A_ACOS,  "ACS", a_acos, 0
        action A_ATAN,  "ATN", a_atan, 0
        action A_SINH,  "SINH", a_sinh, 0
        action A_COSH,  "COSH", a_cosh, 0
        action A_TANH,  "TANH", a_tanh, 0
        action A_ASINH, {"SNH", G_INV}, a_asinh, 0
        action A_ACOSH, {"CSH", G_INV}, a_acosh, 0
        action A_ATANH, {"TNH", G_INV}, a_atanh, 0
        action A_TOH,   ">H", a_toh, 0
        action A_TOHMS, "HMS", a_tohms, 0
        action A_TORAD, ">RD", a_torad, 0
        action A_TODEG, ">DG", a_todeg, 0
        action A_TOP,   ">P", a_top, 0
        action A_TOR,   ">R", a_tor, 0
        action A_INT,   "INT", a_int, 0
        action A_FRAC,  "FRC", a_frac, 0
        action A_RND,   "RND", a_rnd, 0
        action A_ABS,   "ABS", a_abs, 0
        action A_FACT,  "x!", a_fact, 0
        action A_PI,    {G_PI}, a_pi, 0
        action A_RAN,   "RAN", a_ran, 0
        action A_CYX,   "Cyx", a_cyx, 0
        action A_PYX,   "Pyx", a_pyx, 0
        action A_SPLUS, {G_SIGMA, "+"}, a_splus, 0
        action A_SMINUS, {G_SIGMA, "-"}, a_sminus, 0
        action A_MEAN,  {G_XBAR}, a_mean, 0
        action A_SDEV,  "s", a_sdev, 0
        action A_LR,    "L.R", a_lr, 0
        action A_YR,    {"y", ",", "r"}, a_yr, 0
        action A_CLS,   {"CL", G_SIGMA}, a_cls, 0
        action A_CLR,   "CLR", a_clr, 0
        action A_FIX,   "FIX", a_fix, AK_DIG
        action A_SCI,   "SCI", a_sci, AK_DIG
        action A_ENG,   "ENG", a_eng, AK_DIG
        action A_DEG,   "DEG", a_deg, 0
        action A_RAD,   "RAD", a_rad, 0
        action A_GRD,   "GRD", a_grd, 0
; programs (calc_prg.inc)
        action A_LBL,   "LBL", a_lbl, AK_LBL
        action A_GTO,   "GTO", a_gto, AK_GTO
        action A_GSB,   "GSB", a_gsb, AK_LBL
        action A_RTN,   "RTN", a_rtn, 0
        action A_RS,    "R/S", a_rs, 0
        action A_PSE,   "PSE", a_pse, 0
        action A_DSE,   "DSE", a_dse, 0
        action A_ISG,   "ISG", a_isg, 0
        action A_DSZ,   "DSZ", a_dsz, 0
        action A_ISZ,   "ISZ", a_isz, 0
        action A_SF,    "SF", a_sf, AK_DIG
        action A_CF,    "CF", a_cf, AK_DIG
        action A_FQ,    "F?", a_fq, AK_DIG
        action A_XI,    {"x", G_SWAP, "I"}, a_xi, 0
        action A_XLEY,  {"x", G_LE, "y"}, a_test, 0
        action A_XLT0,  "x<0", a_test, 0
        action A_XGTY,  "x>y", a_test, 0
        action A_XGT0,  "x>0", a_test, 0
        action A_XNEY,  {"x", G_NE, "y"}, a_test, 0
        action A_XNE0,  {"x", G_NE, "0"}, a_test, 0
        action A_XEQY,  "x=y", a_test, 0
        action A_XEQ0,  "x=0", a_test, 0
; INTEGER mode (calc_int.inc)
        action A_SL,    "SL", a_sl, 0
        action A_SR,    "SR", a_sr, 0
        action A_RL,    "RL", a_rl, 0
        action A_RR,    "RR", a_rr, 0
        action A_RLC,   "RLC", a_rlc, 0
        action A_RRC,   "RRC", a_rrc, 0
        action A_RLN,   "RLn", a_rln, 0
        action A_RRN,   "RRn", a_rrn, 0
        action A_RLCN,  "RLCn", a_rlcn, 0
        action A_RRCN,  "RRCn", a_rrcn, 0
        action A_MASKL, "MKL", a_maskl, 0
        action A_MASKR, "MKR", a_maskr, 0
        action A_RMD,   "RMD", a_rmd, 0
        action A_XOR,   "XOR", a_xor, 0
        action A_AND,   "AND", a_and, 0
        action A_OR,    "OR", a_or, 0
        action A_NOT,   "NOT", a_not, 0
        action A_SB,    "SB", a_sb, 0
        action A_CB,    "CB", a_cb, 0
        action A_BQ,    "B?", a_bq, 0
        action A_NB,    "#B", a_nb, 0
        action A_LJ,    "LJ", a_lj, 0
        action A_ASR,   "ASR", a_asr, 0
        action A_DBLM,  "DBL*", a_dblm, 0
        action A_DBLD,  "DBL/", a_dbld, 0
        action A_DBLR,  "DBLR", a_dblr, 0
        action A_WSIZE, "WSZ", a_wsize, 0
        action A_ONES,  "1'S", a_ones, 0
        action A_TWOS,  "2'S", a_twos, 0
        action A_UNS,   "UNS", a_uns, 0
        action A_HEX,   "HX", a_hex, 0
        action A_DECM,  "DC", a_decm, 0
        action A_OCT,   "OC", a_oct, 0
        action A_BIN,   "BN", a_bin, 0
        action A_FLT,   "FLT", a_flt, 0
        action A_INTG,  "INTG", a_intg, 0
NACTS = act_n

; ---------------------------------------------------------------------------
; The keypads: 4 rows of 10 keys; for each key the face's action, f's,
; g's, and its C64 key

.macro kp a0, a1, a2, a3, a4, a5, a6, a7, a8, a9
        .byte a0, a1, a2, a3, a4, a5, a6, a7, a8, a9
.endmacro
__ = A_NONE

        .segment "RODATA"
kp_tab_lo: .byte <kp_float, <kp_int
kp_tab_hi: .byte >kp_float, >kp_int

.if CALC_STEP >= 4
kp_float:                       ; FLOAT: the faces
        kp A_SQRT,  A_LN,    A_LOG,   A_POW,   A_INV,   A_CHS,   A_D7,  A_D8,   A_D9,  A_DIV
        kp A_SST,   A_GTO,   A_SIN,   A_COS,   A_TAN,   A_EEX,   A_D4,  A_D5,   A_D6,  A_MUL
        kp A_RS,    A_GSB,   A_RDN,   A_XY,    A_BACK,  A_ENTER, A_D1,  A_D2,   A_D3,  A_SUB
        kp A_F,     A_G,     A_STO,   A_RCL,   A_SPLUS, A_PCT,   A_D0,  A_DOT,  A_HYP, A_ADD
                                ; f
        kp A_SQ,    A_EXP,   A_ALOG,  A_DPCT,  A_FACT,  A_ABS,   A_FIX, A_SCI,  A_ENG, A_XLEY
        kp A_LBL,   A_DSE,   A_ASIN,  A_ACOS,  A_ATAN,  A_PI,    A_INT, A_FRAC, A_CYX, A_XGTY
        kp A_PSE,   A_RTN,   A_RUP,   __,       A_CLX,   A_LSTX,  A_MEAN, A_SDEV, A_LR, A_XNEY
        kp __,       __,       __,       __,       A_SMINUS, __,      __,     __,      A_AHYP, A_XEQY
                                ; g
        kp A_TOH,   A_TOHMS, A_TORAD, A_TODEG, A_TOP,   A_TOR,   A_DEG, A_RAD,  A_GRD, A_XLT0
        kp A_BST,   A_ISG,   A_SF,    A_CF,    A_FQ,    A_RAN,   A_RND, A_XI,   A_PYX, A_XGT0
        kp A_PR,    A_CLP,   A_CLR,   __,       __,       __,       A_YR,  __,      __,     A_XNE0
        kp __,       __,       __,       __,       A_CLS,   __,       __,     __,      A_INTG, A_XEQ0
                                ; the C64 keys
        .byte "QLG^IH789/"
        .byte KEY_DOWN, "JSCTE456*"
        .byte "PUVX", KEY_BACK, KEY_RETURN, "123-"
        .byte KEY_F1, KEY_F3, "ORA%0.Y+"

.else
kp_float:                       ; FLOAT (0.02: the RPN core, the functions)
        kp A_SQRT,  A_LN,    A_LOG,   A_POW,   A_INV,   A_CHS,   A_D7,  A_D8,   A_D9,  A_DIV
        kp __,      __,      A_SIN,   A_COS,   A_TAN,   A_EEX,   A_D4,  A_D5,   A_D6,  A_MUL
        kp __,      __,      A_RDN,   A_XY,    A_BACK,  A_ENTER, A_D1,  A_D2,   A_D3,  A_SUB
        kp A_F,     A_G,     A_STO,   A_RCL,   A_SPLUS, A_PCT,   A_D0,  A_DOT,  A_HYP, A_ADD
                                ; f
        kp A_SQ,    A_EXP,   A_ALOG,  A_DPCT,  A_FACT,  A_ABS,   A_FIX, A_SCI,  A_ENG, __
        kp __,      __,      A_ASIN,  A_ACOS,  A_ATAN,  A_PI,    A_INT, A_FRAC, A_CYX, __
        kp __,      __,      A_RUP,   __,      A_CLX,   A_LSTX,  A_MEAN, A_SDEV, A_LR, __
        kp __,      __,      __,      __,      A_SMINUS, __,     __,    __,     A_AHYP, __
                                ; g
        kp A_TOH,   A_TOHMS, A_TORAD, A_TODEG, A_TOP,   A_TOR,   A_DEG, A_RAD,  A_GRD, __
        kp __,      __,      __,      __,      __,      A_RAN,   A_RND, __,     A_PYX, __
        kp __,      __,      A_CLR,   __,      __,      __,      A_YR,  __,     __,    __
        kp __,      __,      __,      __,      A_CLS,   __,      __,    __,     __,    __
                                ; the C64 keys
        .byte "QLG^IH789/"
        .byte KEY_DOWN, "JSCTE456*"
        .byte "PUVX", KEY_BACK, KEY_RETURN, "123-"
        .byte KEY_F1, KEY_F3, "ORA%0.Y+"
.endif
.if CALC_STEP >= 4
kp_int:                         ; INTEGER
        kp A_DA,    A_DB,    A_DC,    A_DD,    A_DE,    A_DF,    A_D7,  A_D8,   A_D9,  A_DIV
        kp A_SST,   A_GTO,   A_HEX,   A_DECM,  A_OCT,   A_BIN,   A_D4,  A_D5,   A_D6,  A_MUL
        kp A_RS,    A_GSB,   A_RDN,   A_XY,    A_BACK,  A_ENTER, A_D1,  A_D2,   A_D3,  A_SUB
        kp A_F,     A_G,     A_STO,   A_RCL,   A_SQRT,  A_CHS,   A_D0,  A_DOT,  A_FLT, A_ADD
                                ; f
        kp A_SL,    A_SR,    A_RL,    A_RR,    A_RLN,   A_RRN,   A_MASKL, A_MASKR, A_RMD, A_XOR
        kp A_LBL,   A_DSZ,   A_TWOS,  A_ONES,  A_UNS,   A_WSIZE, A_SB,  A_CB,   A_BQ,  A_AND
        kp A_PSE,   A_RTN,   A_RUP,   __,       A_CLX,   A_LSTX,  A_OR,  A_NOT,  __,     __
        kp __,       __,       __,       __,       __,       A_ABS,   __,     __,      __,     __
                                ; g
        kp A_LJ,    A_ASR,   A_RLC,   A_RRC,   A_RLCN,  A_RRCN,  A_NB,  __,      A_DBLR, A_DBLD
        kp A_BST,   A_ISZ,   A_SF,    A_CF,    A_FQ,    A_XI,    A_XLEY, A_XLT0, A_XGTY, A_DBLM
        kp A_PR,    A_CLP,   A_CLR,   __,       __,       __,       A_XGT0, A_XNEY, A_XNE0, __
        kp __,       __,       __,       __,       __,       __,       A_XEQY, A_XEQ0, __,     __
                                ; the C64 keys
        .byte "ABCDEF789/"
        .byte KEY_DOWN, "JHKTI456*"
        .byte "PUVX", KEY_BACK, KEY_RETURN, "123-"
        .byte KEY_F1, KEY_F3, "ORQS0.L+"
.else
kp_int:                         ; INTEGER (0.03: the program steps to come)
        kp A_DA,    A_DB,    A_DC,    A_DD,    A_DE,    A_DF,    A_D7,  A_D8,   A_D9,  A_DIV
        kp __,      __,      A_HEX,   A_DECM,  A_OCT,   A_BIN,   A_D4,  A_D5,   A_D6,  A_MUL
        kp __,      __,      A_RDN,   A_XY,    A_BACK,  A_ENTER, A_D1,  A_D2,   A_D3,  A_SUB
        kp A_F,     A_G,     A_STO,   A_RCL,   A_SQRT,  A_CHS,   A_D0,  A_DOT,  A_FLT, A_ADD
                                ; f
        kp A_SL,    A_SR,    A_RL,    A_RR,    A_RLN,   A_RRN,   A_MASKL, A_MASKR, A_RMD, A_XOR
        kp __,      __,      A_TWOS,  A_ONES,  A_UNS,   A_WSIZE, A_SB,  A_CB,   A_BQ,  A_AND
        kp __,      __,      A_RUP,   __,      A_CLX,   A_LSTX,  A_OR,  A_NOT,  __,    __
        kp __,      __,      __,      __,      __,      __,      __,    __,     __,    __
                                ; g
        kp A_LJ,    A_ASR,   A_RLC,   A_RRC,   __,      __,      A_NB,  A_ABS,  __,    A_DBLD
        kp __,      __,      A_RLCN,  __,      A_RRCN,  __,      __,    __,     __,    A_DBLM
        kp __,      __,      A_CLR,   __,      __,      __,      __,    __,     __,    A_DBLR
        kp __,      __,      __,      __,      __,      __,      __,    __,     __,    __
                                ; the C64 keys
        .byte "ABCDEF789/"
        .byte KEY_DOWN, "JHKTI456*"
        .byte "PUVX", KEY_BACK, KEY_RETURN, "123-"
        .byte KEY_F1, KEY_F3, "ORQS0.L+"
.endif

        .segment "HICODE"
