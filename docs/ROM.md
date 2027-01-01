# ROM: the BASIC and KERNAL routines the programs use

Made by `make docindex` (`tools/romuse.py`) from `common/rom.inc` and the sources; do not edit. Programs may call the undocumented routines inside the BASIC and KERNAL ROMs, but we keep evidence of what we use, and of the zero page each touches, so a program knows what to save and what it need not swap in and out (the user, 2026-12-13: "it's not really well documented anywhere"). The routines, their addresses and the RAM they read and write are settled in `common/rom.inc`, section 2; "(traced in c64disasm)" there marks lists we made by following the code in c64ref's c64disasm. Note BITS $68: FADD and all built on it (FOUT, LINPRT, LOG, ...) shift it in and need it 0, as BASIC keeps it. Later, our own implementation of a routine can come in behind a build define (say `ROM_OWN_FOUT`), for a machine without BASIC's ROM.

65 of the 79 undocumented routines and tables are used, by 52 of the 66 programs.

## The undocumented routines used

| Name | Address | For | Reads | Writes | Used by |
|---|---|---|---|---|---|
| RESLST | $A09E | the keywords, in token order; the last letter of each with bit 7 set |  | data, no RAM | cedit, txed64 |
| ERRPTRS | $A328 | (our name) the error messages' addresses, a word each from error 1; each message's last letter with bit 7 set |  | data, no RAM | txed64 |
| READY | $A474 | print READY. and go to the main loop |  | (no return) BASIC's main loop; first the string stack TEMPPT-LASTPT $16-$17 and TEMPST $19-$1B (the READY. text), MSGFLG $9D, then BUF, TXTPTR $7A-$7B, CURLIN+1 $3A and what is typed (traced in c64disasm) | cedit, kick64 |
| INSLIN | $A4A2 | (our name) the main loop's line insert, after LINGET and CRUNCH: Y the line's length (CRUNCH's Y: the text + 5), LINNUM its number, BUF its text | LINNUM $14-$15, BUF, TXTTAB-VARTAB | (no return: the main loop, through IMAIN) COUNT $0B, as FNDLIN, RUNC, BLTU and LNKPRG, $01FC-$01FF, the program (traced in the ROM) | cedit |
| LNKPRG | $A533 | set every line's link (linkprg in the 1994 map) | TXTTAB $2B-$2C, the program | INDEX $22-$23, the links (traced in c64disasm) | autostart64, mb64, imon, boot, cedit, checklist, desk, fly, getinfo, home64, languages, prefs, read, run64, screen, xdos64, kick64 |
| RUNC | $A659 | clear the variables, as RUN | TXTTAB $2B-$2C, VARTAB $2D-$2E, MEMSIZ $37-$38 | TXTPTR $7A-$7B, ARYTAB-STREND $2F-$32, FRETOP $33-$34, TEMPPT $16, OLDTXT+1 $3E, DATPTR $41-$42, SUBFLG $10; CLALL (LDTND-DFLTO $98-$9A; to a serial device STATUS $90, C3PO-BSOUR $94-$95, $A3, $A5); the stack reset (S to $01FA), only the return address kept ($01F9-$01FA), the caller's frames gone (traced in c64disasm) | autostart64, mb64, imon, boot, checklist, desk, fly, getinfo, home64, languages, prefs, read, run64, screen, xdos64, txed64, kick64 |
| STXTPT | $A68E | the text pointer to the program's start | TXTTAB $2B-$2C | TXTPTR $7A-$7B | autostart64, mb64, imon, boot, checklist, desk, fly, getinfo, home64, languages, prefs, read, run64, xdos64, txed64, kick64 |
| LISTCH | $A6F3 | (our name) LIST: print A as it is and go on with the line (IQPLOP's way back for a byte not to be listed as a keyword) | A, LOWTR $5F-$60, Y the place in it | (no return) as QPLOP (traced in the ROM) | cedit |
| NEWSTT | $A7AE | run the next statement |  | (no return) runs the program: OLDTXT $3D-$3E, CURLIN $39-$3A, TXTPTR $7A-$7B, then BASIC's state (traced in c64disasm) | autostart64, mb64, imon, boot, checklist, desk, fly, getinfo, home64, languages, prefs, read, run64, xdos64, txed64, kick64 |
| LINGET | $A96B | read a line number into LINNUM | TXTPTR $7A-$7B (CHRGET $73), the digit in A | LINNUM $14-$15, CHARAC $07, INDEX $22, TXTPTR $7A-$7B; 64000 or more a syntax error (traced in c64disasm) | cedit |
| PIVAL | $AEA8 | constants (MFLPT): pi |  | data, no RAM | calc |
| GIVAYF | $B391 | FAC = the signed integer A (high) Y (low) |  | FAC $61-$66, FACOV $70, VALTYP $0D | calc, FORTRAN |
| SNGFLT | $B3A2 | FAC = Y (0-255) |  | FAC $61-$66, FACOV $70, VALTYP $0D | calc, FORTRAN |
| FSUB | $B850 | FAC = mem - FAC | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it), the number at A/Y | FAC $61-$66, FACOV $70, INDEX $22-$23, OLDOV $56, ARG $69-$6E, ARISGN $6F (traced in c64disasm) | calc, FORTRAN |
| FADD | $B867 | FAC = mem + FAC | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it), the number at A/Y | FAC $61-$66, FACOV $70, INDEX $22-$23, OLDOV $56, ARG $69-$6E, ARISGN $6F (traced in c64disasm) | calc, FORTRAN |
| FONE | $B9BC | 1 |  | data, no RAM | calc |
| LOG | $B9EA | FAC = LOG(FAC), natural | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$2A, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc, FORTRAN |
| FMULT | $BA28 | FAC = mem * FAC | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it), the number at A/Y | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$29, ARG $69-$6E, ARISGN $6F (traced in c64disasm) | calc, FORTRAN |
| CONUPK | $BA8C | ARG = mem | FACEXP $61, FACSGN $66 | INDEX $22-$23, ARG $69-$6E, ARISGN $6F | calc, FORTRAN |
| FDIV | $BB0F | FAC = mem / FAC | FAC $61-$66, FACOV $70, the number at A/Y | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$2A, ARG $69-$6E, ARISGN $6F (traced in c64disasm) | calc, FORTRAN |
| MOVFM | $BBA2 | FAC = mem |  | FAC $61-$66, FACOV $70, INDEX $22-$23 | calc, FORTRAN |
| MOVMF | $BBD4 | mem (X/Y) = FAC, rounded | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70 (rounded), INDEX $22-$23 | calc, FORTRAN |
| ROUND | $BC1B | FAC rounded to its 4 mantissa bytes | FAC $61-$66, FACOV $70 | FAC $61-$65, FACOV $70 | FORTRAN |
| SIGN | $BC2B | A = the sign of FAC: $FF, 0, 1 | FACEXP $61, FACSGN $66 |  | FORTRAN |
| ABS | $BC58 | FAC = ABS(FAC) |  | FACSGN $66 | calc, FORTRAN |
| FCOMP | $BC5B | compare FAC with mem: A = 0, 1 (FAC greater), $FF (FAC less) | FAC $61-$66, FACOV $70, the number at A/Y | INDEX2 $24-$25 (traced in c64disasm) | calc, FORTRAN |
| QINT | $BC9B | FAC to a 32-bit integer in FACHO.. | FAC $61-$66, FACOV $70 | FACHO-FACLO $62-$65, BITS $68 (left 0), FACOV $70 (traced in c64disasm) | calc, FORTRAN |
| INT | $BCCC | FAC = INT(FAC), the floor | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, CHARAC $07, BITS $68 (traced in c64disasm) | calc, FORTRAN |
| FIN | $BCF3 | the number at TXTPTR (after CHRGET) to FAC | TXTPTR $7A-$7B (CHRGET $73), BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$2A, OLDOV $56, DECCNT-EXPSGN $5D-$60, SGNFLG $67, ARG $69-$6E, ARISGN $6F, TXTPTR $7A-$7B (traced in c64disasm) | calc, FORTRAN |
| LINPRT | $BDCD | print the number X (low) A (high) | TEMPPT-LASTPT $16-$18, FRETOP $33-$34 (compared only), BITS $68 (0, as BASIC keeps it) | CHARAC-ENDCHR $07-$08, VALTYP $0D, TEMPPT-LASTPT $16-$17 and a descriptor at TEMPPT (TEMPST $19-$1B when empty; pushed and dropped), INDEX $22-$25, FDECPT $47, OLDOV $56, DECCNT-TENEXP $5D-$5E, FAC $61-$66, BITS $68, ARG $69-$6E, ARISGN $6F, FACOV $70, FBUFPT $71-$72, the digits at $00FF-$0109 (not copied to the string space); CHROUT (traced in c64disasm) | vdc64, imon, alias, cedit, choose, clip, info, xdos64 |
| FOUT | $BDDD | FAC as text at $0100 (A/Y), 0 at its end | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, INDEX $22-$25, RESHO $26-$2A, FDECPT $47, OLDOV $56, DECCNT-TENEXP $5D-$5E, BITS $68, ARG $69-$6E, ARISGN $6F, FBUFPT $71, the text at $0100-$010F (traced in c64disasm) | FORTRAN |
| FHALF | $BF11 | 0.5 |  | data, no RAM | calc |
| SQR | $BF71 | FAC = SQR(FAC) | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, CHARAC $07, INDEX $22-$25, RESHO $26-$2A, TEMPF3 $4E-$52, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc |
| FPWRT | $BF7B | FAC = ARG ^ FAC (A = FACEXP before) | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it), ARG $69-$6E | FAC $61-$66, FACOV $70, CHARAC $07, INDEX $22-$25, RESHO $26-$2A, TEMPF3 $4E-$52, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc, FORTRAN |
| NEGOP | $BFB4 | FAC = -FAC | FACEXP $61 | FACSGN $66 | calc, FORTRAN |
| EXP | $BFED | FAC = e ^ FAC | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, CHARAC $07, INDEX $22-$23, RESHO $26-$29, OLDOV $56, TEMPF2 $5C-$60, SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc |
| RND | $E097 | FAC = RND(FAC) | FAC $61-$66, BITS $68 (0, as BASIC keeps it), RNDX $8B-$8F; the CIA timers for RND(0) | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$29, OLDOV $56, ARG $69-$6E, ARISGN $6F, RNDX $8B-$8F (traced in c64disasm) | calc, FORTRAN |
| COS | $E264 | FAC = COS(FAC), radians | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, CHARAC $07, TANSGN $12, INDEX $22-$23, RESHO $26-$2A, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc |
| SIN | $E26B | FAC = SIN(FAC) | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, CHARAC $07, TANSGN $12, INDEX $22-$23, RESHO $26-$2A, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc |
| POLYX | $E043 | FAC = FAC * P(FAC^2): A/Y the table: the degree (a byte), the factors, the highest first | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, TEMPF1 $57-$5B, INDEX $22-$23, $26-$29, DEGREE $67, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 | FORTRAN |
| PI2 | $E2E0 | pi/2 |  | data, no RAM | calc |
| ATN | $E30E | FAC = ATN(FAC) | FAC $61-$66, FACOV $70, BITS $68 (0, as BASIC keeps it) | FAC $61-$66, FACOV $70, INDEX $22-$23, RESHO $26-$2A, OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG $67, ARG $69-$6E, ARISGN $6F, POLYPT $71-$72 (traced in c64disasm) | calc, FORTRAN |
| BASSFT | $E37B | BASIC's warm start (RUN/STOP + RESTORE) |  | (no return) CLRCHN, CHANNL $13, TEMPPT $16, OLDTXT+1 $3E, SUBFLG $10, the stack reset, then READY (IERROR with X = $80) (traced in c64disasm) | screen |
| NERROR | $E38B | (our name) IERROR's value after a reset: BASIC's own error handler |  | (a vector value for IERROR, not called) if called: CLRCHN, CHANNL $13, TEMPPT $16, the stack reset, the message, then READY (traced in c64disasm) | prefs |
| INITCZ | $E3BF | BASIC's RAM to start: CHRGET, the pointers (initcz in the 1994 map) | MEMSTR-MEMSIZ $0281-$0284 (MEMBOT, MEMTOP) | ADRAY1-2 $03-$06, CHANNL $13, TEMPPT $16, LASTPT+1 $18, TXTTAB $2B-$2C (MEMBOT + 1), FRETOP $33-$34, MEMSIZ $37-$38, FOUR6 $53, JMPER $54 (a JMP), BITS $68, CHRGET $73-$8A, RNDX $8B-$8F, $01FC-$01FD, USRPOK $0310-$0312, a 0 at MEMBOT ($0800); not VARTAB-STREND (traced in c64disasm) | autostart64, mb64, boot, xdos64, kick64 |
| INITMS | $E422 | the power-on message and BYTES FREE, then NEW (initms) | TXTTAB $2B-$2C, FRETOP $33-$34, MEMSIZ $37-$38 | as LINPRT (the BYTES FREE number); then NEW: a 0 link at TXTTAB, VARTAB $2D-$2E, and as RUNC (traced in c64disasm) | autostart64, mb64, boot |
| INITV | $E453 | BASIC's vectors $0300-$030B to start (initv) |  | IERROR-IEVAL $0300-$030B | autostart64, mb64, boot, kick64 |
| CLSR | $E544 | clear the screen, cursor home | HIBASE $0288; the VIC's background colour (KERNAL 3; KERNAL 2 takes COLOR) | PNT $D1-$D2, PNTR $D3, LNMX $D5, TBLX $D6, LDTB1 $D9-$F2, USER $F3-$F4, the screen and colours (traced in c64disasm) | kling, mb64, alarmclock, balls, boxes, calc, cards, checklist, choose, deepnote, desk, diskutil, drum, fly, getinfo, harmonix, installer, ishowspeed, keycaps, klang, languages, lissajous, midiplay, netutil, orgel, palette, planets, prefs, puzzle, raster, read, regex, sysinfo, tasks, uilab, txed64, FORTRAN, COBOL, APL |
| LP2 | $E5B4 | the first key out of the keyboard buffer (A), interrupts on | KEYD $0277-$0280, NDX $C6 | KEYD, NDX (traced in the ROM) | cedit |
| MOVLIN | $E9C8 | (our name) a screen row copied, colours too: from SAL $AC (low) and A (its LDTB1 byte) to the row at PNT | SAL $AC, HIBASE $0288, PNT $D1-$D2 | SAL+1-EAL+1 $AD-$AF, USER $F3-$F4, the row (traced in the ROM) | cedit |
| SETPNT | $E9F0 | (our name) PNT to row X's start | LDTB1 $D9-$F1, HIBASE $0288 | PNT $D1-$D2 (traced in the ROM) | cedit |
| CLRLN | $E9FF | clear row X (spaces, the colour COLOR) | LDTB1, HIBASE, COLOR $0286 | PNT $D1-$D2, USER $F3-$F4, the row (traced in the ROM) | cedit |
| KEY | $EA31 | the KERNAL's IRQ: clock, keys, cursor |  | (no return: RTI) R6510 $01 (the tape motor bit: read, changed, written back), TIME $A0-$A2, STKEY $91, CAS1 $C0, LSTX $C5, NDX $C6, SFDX $CB, BLNCT-BLNON $CD-$CF, USER $F3-$F4, KEYTAB $F5-$F6, KEYD $0277-$0280, GDCOL $0287, KOUNT-DELAY $028B-$028C, SHFLAG-LSTSHF $028D-$028E, the cursor's character and colour; through KEYLOG $028F (traced in c64disasm) | vdc64, mb64, lissajous, xdos64 |
| CHRIN_DEV | $F157 | (our name) CHRIN from a device other than 0 |  |  | vdc64 |
| CHROUT_DEV | $F1D5 | (our name) CHROUT to one other than the screen |  |  | vdc64 |
| IRQ_END | $EA81 | the end of an IRQ: registers back, RTI (our name) | the stack: Y, X, A | (no return: RTI) | lissajous |
| KBD_NORM | $EB81 | the keys' codes by matrix place, 64 (KERNAL 3; our names) |  | data, no RAM | harmonix, keycaps, orgel |
| KBD_SHIFT | $EBC2 | the same, with SHIFT |  | data, no RAM | harmonix, keycaps, orgel |
| KBD_CBM | $EC03 | the same, with C= |  | data, no RAM | harmonix, keycaps, orgel |
| KBD_CTRL | $EC78 | the same, with CTRL |  | data, no RAM | keycaps |
| LDTB2 | $ECF0 | the screen rows' addresses, low bytes |  | data, no RAM | cedit |
| SER_LO | $ED09 | (our name) the KERNAL's serial bus code, from talk ($ED09) to the 1 ms delay's end: a PC from SER_LO to below SER_HI is in a bus transfer (the suspend refuses it) |  | data, no RAM | xdos64 |
| SER_HI | $EEBB | (our name) the end of it (the RS-232 NMI's code starts here) |  | data, no RAM | xdos64 |
| NMI_KERNAL | $FE47 | (our name) the KERNAL's NMI routine: NMINV as RESTOR sets it |  |  | xdos64 |
| NMI_STOP | $FE5E | (our name) the NMI after its cartridge test: RUN/STOP + RESTORE | STKEY $91 | (no return) STKEY $91; on RUN/STOP: RESTOR ($0314-$0333), IOINIT (D6510-R6510 $00-$01: the ROMs back in), CINT (DFLTN-DFLTO $99-$9A, BLNSW-BLNCT $CC-$CD, BLNON $CF, PNT-PNTR $D1-$D3, LNMX-TBLX $D5-$D6, LDTB1-USER $D9-$F4, COLOR $0286, XMAX $0289, KOUNT-DELAY $028B-$028C, KEYLOG-MODE $028F-$0291), then BASIC's warm start through ($A002); else the RS-232 NMI ($A7-$AB, $B4-$B6, $BD, $0297, $029B, $029D, $02A1) and RTI (traced in c64disasm) | autostart64, mb64, boot, kick64 |

Not used: BLTU, CRUNCH, FNDLIN, QPLOP, TIMSET, GETTIM, PTRGET, FADDH, MUL10, DIV10, MOVFA, MOVAF, FOUTIM, TAN.

## By unit

The ROMs by functional unit (the KERNAL's are its source files'), with the entry points our programs use: these stay where they are in a patched ROM ([PATCH64.md](PATCH64.md)).

| Unit | Addresses | Bytes | What it does | Its RAM | Our entry points |
|---|---|---|---|---|---|
| BASIC TABLES | $A000-$A389 | 906 | the start vectors, statement and function addresses, keywords, error messages, OK texts | - | RESLST $A09E ERRPTRS $A328 |
| BASIC MEMORY | $A38A-$A473 | 234 | the stack looked through (FOR, GOSUB), a block moved up, room checked, errors | LOWTR $5F, HIGHTR $5A, HIGHDS $58, STREND $31, FRETOP $33, CHANNL $13 | - |
| BASIC EDIT | $A474-$A741 | 718 | READY and the main loop, a line put in, links, CRUNCH, a line found, NEW, CLR, LIST | LINNUM $14, TXTTAB-MEMSIZ $2B-$38, TXTPTR $7A, COUNT $0B, GARBFL $0F, BUF $0200 | READY $A474 INSLIN $A4A2 LNKPRG $A533 RUNC $A659 STXTPT $A68E LISTCH $A6F3 |
| BASIC STATEMENTS | $A742-$AA7F | 830 | FOR, the next statement, RUN, GOTO, GOSUB, IF, ON, a line number, LET | CURLIN-OLDTXT $39-$3E, FORPNT $49, TXTPTR $7A, the stack | NEWSTT $A7AE LINGET $A96B |
| BASIC PRINT AND INPUT | $AA80-$AD1D | 670 | PRINT, strings out, GET, INPUT, READ | CHANNL $13, INPPTR $43, DATPTR $41, INPFLG $11 | - |
| BASIC EXPRESSIONS | $AD1E-$B07F | 866 | NEXT, an expression worked out, the comparisons, AND, OR | VALTYP $0D, INTFLG $0E, OPMASK $4D, DEFPNT $4E | PIVAL $AEA8 |
| BASIC VARIABLES | $B080-$B464 | 997 | DIM, a variable found or made, arrays, FRE, POS, DEF FN, numbers from integers | VARNAM $45, VARPNT $47, ARYTAB $2F, STREND $31, DIMFLG $0C, SUBFLG $10 | GIVAYF $B391 SNGFLT $B3A2 |
| BASIC STRINGS | $B465-$B7EA | 902 | STR$, a string made, the garbage collected, CHR$ to ASC and VAL | TEMPPT-TEMPST $16-$21, INDEX $22, FRETOP $33, FRESPC $35, DSCPNT $50 | - |
| BASIC PEEK AND POKE | $B7EB-$B848 | 94 | two numbers read, PEEK, POKE, WAIT | LINNUM $14 | - |
| BASIC FLOATING POINT | $B849-$BFFF | 1975 | the arithmetic, LOG, compared, text to a number and back, SQR, powers, EXP (to $E042) | FAC $61-$66, ARG $69-$6E, ARISGN-FACOV $6F-$70, RESHO $26-$2A, INDEX $22, $57-$60, BITS $68, FBUFFR $0100 | FSUB $B850 FADD $B867 FONE $B9BC LOG $B9EA FMULT $BA28 CONUPK $BA8C FDIV $BB0F MOVFM $BBA2 MOVMF $BBD4 ROUND $BC1B SIGN $BC2B ABS $BC58 FCOMP $BC5B QINT $BC9B INT $BCCC FIN $BCF3 LINPRT $BDCD FOUT $BDDD FHALF $BF11 SQR $BF71 FPWRT $BF7B NEGOP $BFB4 EXP $BFED |
| BASIC FUNCTIONS IN THE KERNAL | $E000-$E0F8 | 249 | EXP's end, polynomials, RND | POLYPT $71, RNDX $8B-$8F and as FLOATING POINT | POLYX $E043 RND $E097 |
| BASIC FILES | $E0F9-$E263 | 363 | BASIC's calls into the KERNAL, SYS, SAVE, VERIFY, LOAD, OPEN, CLOSE | SAREG-SPREG $030C-$030F, VERCK $0A, FORPNT $49 | - |
| BASIC TRIGONOMETRY | $E264-$E37A | 279 | COS, SIN, TAN, ATN | as FLOATING POINT, TANSGN $12 | COS $E264 SIN $E26B PI2 $E2E0 ATN $E30E |
| BASIC START | $E37B-$E4FF | 389 | warm and cold start, CHRGET's copy, the power-on message, patches | $00-$8F set, $0300-$030B | BASSFT $E37B NERROR $E38B INITCZ $E3BF INITMS $E422 INITV $E453 |
| KERNAL EDITOR | $E500-$ED08 | 2057 | EDITOR.1-3: the screen, the cursor, the keyboard, the IRQ, the tables | BLNSW-PNT $CC-$D2, PNTR-USER $D3-$F4, KEYTAB $F5, LSTX $C5, NDX $C6, SFDX $CB, $0277-$0291 | CLSR $E544 LP2 $E5B4 MOVLIN $E9C8 SETPNT $E9F0 CLRLN $E9FF KEY $EA31 IRQ_END $EA81 KBD_NORM $EB81 KBD_SHIFT $EBC2 KBD_CBM $EC03 KBD_CTRL $EC78 LDTB2 $ECF0 |
| KERNAL SERIAL | $ED09-$EEBA | 434 | SERIAL4.0: talk and listen, a byte out and in, the 1 ms delay | STATUS $90, C3PO $94, BSOUR $95, $A3-$A5 | SER_LO $ED09 |
| KERNAL RS-232 OUT | $EEBB-$EF58 | 158 | RS232TRANS: the bits sent (in the NMI) | $B4-$B6, $BD, ENABL-RODBE $0293-$029E | SER_HI $EEBB |
| KERNAL RS-232 IN | $EF59-$EFE0 | 136 | RS232RCVR: the bits received (in the NMI) | INBIT-RINONE $A7-$AB, $0293-$029C | - |
| KERNAL RS-232 FILES | $EFE1-$F0BC | 220 | RS232INOUT: its CHKOUT, CHROUT, CHKIN, GETIN; the wait before the serial bus | RIBUF-ROBUF $F7-$FA, $0293-$02A1 | - |
| KERNAL MESSAGES | $F0BD-$F13D | 129 | MESSAGES: I/O ERROR, SEARCHING, PRESS PLAY ... | MSGFLG $9D | - |
| KERNAL CHARACTERS | $F13E-$F20D | 208 | CHANNELIO: GETIN, CHRIN, CHROUT | DFLTN-DFLTO $99-$9A, CRSW $D0, STATUS $90 | CHRIN_DEV $F157 CHROUT_DEV $F1D5 |
| KERNAL CHANNELS | $F20E-$F349 | 316 | OPENCHANNEL, CLOSE, CLALL: CHKIN, CHKOUT, CLOSE, CLALL, CLRCHN | LDTND $98, LAT-SAT $0259-$0276, LA-FA $B8-$BA | - |
| KERNAL OPEN | $F34A-$F49D | 340 | OPEN: a file opened (tape, serial, RS-232) | as CHANNELS, FNLEN $B7, FNADR $BB | - |
| KERNAL LOAD AND SAVE | $F49E-$F69A | 509 | LOAD, SAVE: (tape, serial) | STAL-MEMUSS $C1-$C4, SAL-EAL $AC-$AF, VERCK $93, FNLEN-FNADR $B7-$BC | - |
| KERNAL TIME AND STOP | $F69B-$F72B | 145 | TIME, ERRORHANDLER: UDTIM, RDTIM, SETTIM, STOP, the errors | TIME $A0-$A2, STKEY $91 | - |
| KERNAL TAPE | $F72C-$FCE1 | 1462 | TAPEFILE, TAPECONTROL, READ, WRITE: the datassette ($FB8E, $FCD1, $FCDB: SAVE's pointer, for the drives too) | $92-$B6, CAS1 $C0, the tape buffer $033C-$03FB, IRQTMP $029F | - |
| KERNAL START | $FCE2-$FE42 | 353 | INIT: the reset, the cartridge test, RAMTAS, the vectors, IOINIT, SETNAM, SETLFS, MEMTOP | $00-$01, $0000-$0101 and $0200-$03FF cleared, MEMSTR-MEMSIZ $0281-$0284 | - |
| KERNAL NMI | $FE43-$FF42 | 256 | RS232NMI: RESTORE, RUN/STOP + RESTORE, the RS-232 timers and rates | NMINV $0318, ENABL $02A1 | NMI_KERNAL $FE47 NMI_STOP $FE5E |
| KERNAL IRQ AND JUMP TABLE | $FF43-$FFFF | 189 | IRQFILE, VECTORS: the IRQ entry, CINT with the TV standard, $FF81-$FFF5, the 6510 vectors | CINV $0314, PALNTS $02A6 | - |

## By program

The zero page and low RAM (below $0400) the program's undocumented routines read or write, together.

| Program | Routines | Zero page and low RAM |
|---|---|---|
| kling | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| autostart64 | LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITMS, INITV, NMI_STOP | $00-$01, $03-$06, $10, $13, $16, $18, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $53-$54, $68, $73-$91, $94-$95, $98-$9A, $A3, $A5, $A7-$AB, $B4-$B6, $BD, $CC-$CD, $CF, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $01FC-$01FD, $0281-$0284, $0286, $0289, $028B-$028C, $028F-$0291, $0297, $029B, $029D, $02A1, $0300-$030B, $0310-$0312, $0314-$0333 |
| vdc64 | LINPRT, KEY, CHRIN_DEV, CHROUT_DEV | $01, $07-$08, $0D, $16-$1B, $22-$25, $33-$34, $47, $56, $5D-$5E, $61-$66, $68-$72, $91, $A0-$A2, $C0, $C5-$C6, $CB, $CD-$CF, $F3-$F6, $00FF-$0109, $0277-$0280, $0287, $028B-$028F |
| mb64 | LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITMS, INITV, CLSR, KEY, NMI_STOP | $00-$01, $03-$06, $10, $13, $16, $18, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $53-$54, $68, $73-$91, $94-$95, $98-$9A, $A0-$A3, $A5, $A7-$AB, $B4-$B6, $BD, $C0, $C5-$C6, $CB-$CF, $D1-$D3, $D5-$D6, $D9-$F6, $01F9-$01FA, $01FC-$01FD, $0277-$0284, $0286-$0289, $028B-$0291, $0297, $029B, $029D, $02A1, $0300-$030B, $0310-$0312, $0314-$0333 |
| imon | LNKPRG, RUNC, STXTPT, NEWSTT, LINPRT | $07-$08, $0D, $10, $16-$1B, $22-$25, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $47, $56, $5D-$5E, $61-$66, $68-$72, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $00FF-$0109, $01F9-$01FA |
| alarmclock | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| alias | LINPRT | $07-$08, $0D, $16-$1B, $22-$25, $33-$34, $47, $56, $5D-$5E, $61-$66, $68-$72, $00FF-$0109 |
| balls | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| boot | LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITMS, INITV, NMI_STOP | $00-$01, $03-$06, $10, $13, $16, $18, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $53-$54, $68, $73-$91, $94-$95, $98-$9A, $A3, $A5, $A7-$AB, $B4-$B6, $BD, $CC-$CD, $CF, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $01FC-$01FD, $0281-$0284, $0286, $0289, $028B-$028C, $028F-$0291, $0297, $029B, $029D, $02A1, $0300-$030B, $0310-$0312, $0314-$0333 |
| boxes | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| calc | PIVAL, GIVAYF, SNGFLT, FSUB, FADD, FONE, LOG, FMULT, CONUPK, FDIV, MOVFM, MOVMF, ABS, FCOMP, QINT, INT, FIN, FHALF, SQR, FPWRT, NEGOP, EXP, RND, COS, SIN, PI2, ATN, CLSR | $07, $0D, $12, $22-$2A, $4E-$52, $56-$73, $7A-$7B, $8B-$8F, $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| cards | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| cedit | RESLST, READY, INSLIN, LNKPRG, LISTCH, LINGET, LINPRT, LP2, MOVLIN, SETPNT, CLRLN, LDTB2 | $07-$08, $0B, $0D, $14-$1B, $22-$25, $2B-$2C, $33-$34, $3A, $47, $56, $5D-$66, $68-$73, $7A-$7B, $9D, $AC-$AF, $C6, $D1-$D2, $D9-$F1, $F3-$F4, $00FF-$0109, $01FC-$01FF, $0277-$0280, $0286, $0288 |
| checklist | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| choose | LINPRT, CLSR | $07-$08, $0D, $16-$1B, $22-$25, $33-$34, $47, $56, $5D-$5E, $61-$66, $68-$72, $D1-$D3, $D5-$D6, $D9-$F4, $00FF-$0109, $0288 |
| clip | LINPRT | $07-$08, $0D, $16-$1B, $22-$25, $33-$34, $47, $56, $5D-$5E, $61-$66, $68-$72, $00FF-$0109 |
| deepnote | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| desk | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| diskutil | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| drum | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| fly | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| getinfo | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| harmonix | CLSR, KBD_NORM, KBD_SHIFT, KBD_CBM | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| home64 | LNKPRG, RUNC, STXTPT, NEWSTT | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $01F9-$01FA |
| info | LINPRT | $07-$08, $0D, $16-$1B, $22-$25, $33-$34, $47, $56, $5D-$5E, $61-$66, $68-$72, $00FF-$0109 |
| installer | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| ishowspeed | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| keycaps | CLSR, KBD_NORM, KBD_SHIFT, KBD_CBM, KBD_CTRL | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| klang | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| languages | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| lissajous | CLSR, KEY, IRQ_END | $01, $91, $A0-$A2, $C0, $C5-$C6, $CB, $CD-$CF, $D1-$D3, $D5-$D6, $D9-$F6, $0277-$0280, $0287-$0288, $028B-$028F |
| midiplay | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| netutil | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| orgel | CLSR, KBD_NORM, KBD_SHIFT, KBD_CBM | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| palette | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| planets | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| prefs | LNKPRG, RUNC, STXTPT, NEWSTT, NERROR, CLSR | $10, $13, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| puzzle | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| raster | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| read | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| regex | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| run64 | LNKPRG, RUNC, STXTPT, NEWSTT | $10, $16, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $01F9-$01FA |
| screen | LNKPRG, RUNC, BASSFT | $10, $13, $16, $22-$23, $2B-$34, $37-$38, $3E, $41-$42, $7A-$7B, $80, $90, $94-$95, $98-$9A, $A3, $A5, $01F9-$01FA |
| sysinfo | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| tasks | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| uilab | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| xdos64 | LNKPRG, RUNC, STXTPT, NEWSTT, LINPRT, INITCZ, KEY, SER_LO, SER_HI, NMI_KERNAL | $01, $03-$08, $0D, $10, $13, $16-$1B, $22-$25, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $47, $53-$54, $56, $5D-$5E, $61-$66, $68-$91, $94-$95, $98-$9A, $A0-$A3, $A5, $C0, $C5-$C6, $CB, $CD-$CF, $F3-$F6, $00FF-$0109, $01F9-$01FA, $01FC-$01FD, $0277-$0284, $0287, $028B-$028F, $0310-$0312 |
| txed64 | RESLST, ERRPTRS, RUNC, STXTPT, NEWSTT, CLSR | $10, $16, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $7A-$7B, $90, $94-$95, $98-$9A, $A3, $A5, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $0288 |
| kick64 | READY, LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITV, NMI_STOP | $00-$01, $03-$06, $10, $13, $16-$1B, $22-$23, $2B-$34, $37-$3A, $3D-$3E, $41-$42, $53-$54, $68, $73-$91, $94-$95, $98-$9A, $9D, $A3, $A5, $A7-$AB, $B4-$B6, $BD, $CC-$CD, $CF, $D1-$D3, $D5-$D6, $D9-$F4, $01F9-$01FA, $01FC-$01FD, $0281-$0284, $0286, $0289, $028B-$028C, $028F-$0291, $0297, $029B, $029D, $02A1, $0300-$030B, $0310-$0312, $0314-$0333 |
| FORTRAN | CLSR, MOVMF, MOVFM, GIVAYF, POLYX, FOUT, FADD, NEGOP, ROUND, QINT, SIGN, FSUB, CONUPK, FPWRT, FMULT, FDIV, FCOMP, INT, ABS, ATN, LOG, SNGFLT, RND, FIN | $07, $0D, $22-$2A, $47, $4E-$52, $56-$73, $7A-$7B, $8B-$8F, $D1-$D3, $D5-$D6, $D9-$F4, $0100-$010F, $0288 |
| COBOL | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |
| APL | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0288 |

None: assign, dup, fbline, mount, netspeed, patch64, pip, scrtest, u64probe, ultspeed, updatedb, fxpart, kick128, kick64d.

## The KERNAL jump table, by program

- **kling**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **autostart64**: CINT IOINIT RAMTAS RESTOR SETMSG SETLFS SETNAM OPEN CLOSE CHKIN CLRCHN CHRIN CHROUT LOAD CLALL
- **vdc64**: SCNKEY CLRCHN CHROUT UDTIM KSCREEN PLOT
- **mb64**: CINT IOINIT RAMTAS RESTOR SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN CLALL
- **imon**: SECOND TKSA ACPTR CIOUT UNTLK UNLSN LISTEN TALK READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN
- **alarmclock**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **alias**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN
- **assign**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT
- **balls**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **boot**: CINT IOINIT RAMTAS RESTOR SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CLRCHN CHRIN CHROUT LOAD GETIN
- **boxes**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **calc**: SCNKEY READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **cards**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **cedit**: SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN PLOT
- **checklist**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **choose**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **clip**: READST SETLFS SETNAM OPEN CLOSE CHKIN CLRCHN CHRIN CHROUT LOAD SAVE STOP
- **deepnote**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **desk**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **diskutil**: SETMSG SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE STOP GETIN UDTIM
- **drum**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **dup**: SECOND UNLSN LISTEN SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT STOP GETIN
- **fbline**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **fly**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **getinfo**: SCNKEY READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN CLALL UDTIM
- **harmonix**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **home64**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD
- **info**: SECOND CIOUT UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT
- **installer**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **ishowspeed**: SETMSG SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN UDTIM
- **keycaps**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **klang**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **languages**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **lissajous**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **midiplay**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **netspeed**: SETMSG CHRIN CHROUT
- **netutil**: SCNKEY READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **orgel**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **palette**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN
- **patch64**: SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP
- **pip**: SECOND TKSA ACPTR CIOUT UNTLK UNLSN LISTEN TALK READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN KSCREEN PLOT
- **planets**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **prefs**: SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN
- **puzzle**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **raster**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **read**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **regex**: SCNKEY READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN UDTIM
- **run64**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN CLALL
- **screen**: CINT IOINIT RESTOR READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT PLOT
- **scrtest**: CHROUT GETIN PLOT
- **sysinfo**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **tasks**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **u64probe**: SETMSG SECOND UNLSN LISTEN SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN
- **uilab**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **ultspeed**: SETMSG SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CLRCHN CHRIN CHROUT LOAD SAVE
- **updatedb**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP
- **xdos64**: CINT IOINIT RESTOR SECOND TKSA ACPTR CIOUT UNTLK UNLSN LISTEN TALK READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD
- **txed64**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **kick128**: CHROUT
- **kick64**: CINT IOINIT RAMTAS RESTOR SETMSG SECOND MEMTOP MEMBOT UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN CLALL
- **FORTRAN**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT
- **COBOL**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT
- **APL**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT

## The languages' sources

Their assembler takes plain addresses; JSR and JMP into $A000-$BFFF, $E000-$E4FF or an undocumented routine of rom.inc:

- **FORTRAN** (languages/comp.asm, languages/editor.asm, languages/rt.asm, languages/cplx.asm, languages/real.asm): CLSR $E544 (languages/rt.asm:2625); MOVMF $BBD4 (languages/cplx.asm:368); MOVFM $BBA2 (languages/cplx.asm:376); GIVAYF $B391 (languages/cplx.asm:391); MOVMF $BBD4 (languages/cplx.asm:394); MOVMF $BBD4 (languages/cplx.asm:409); MOVFM $BBA2 (languages/cplx.asm:413); MOVMF $BBD4 (languages/cplx.asm:416); POLYX $E043 (languages/cplx.asm:596); MOVMF $BBD4 (languages/cplx.asm:599); FOUT $BDDD (languages/cplx.asm:618); MOVMF $BBD4 (languages/cplx.asm:631); GIVAYF $B391 (languages/real.asm:156); FADD $B867 (languages/real.asm:164); NEGOP $BFB4 (languages/real.asm:167); ROUND $BC1B (languages/real.asm:169); QINT $BC9B (languages/real.asm:177); SIGN $BC2B (languages/real.asm:195); MOVFM $BBA2 (languages/real.asm:206); MOVMF $BBD4 (languages/real.asm:243); GIVAYF $B391 (languages/real.asm:257); MOVMF $BBD4 (languages/real.asm:260); MOVFM $BBA2 (languages/real.asm:263); FSUB $B850 (languages/real.asm:268); NEGOP $BFB4 (languages/real.asm:269); CONUPK $BA8C (languages/real.asm:270); FPWRT $BF7B (languages/real.asm:272); MOVFM $BBA2 (languages/real.asm:288); MOVMF $BBD4 (languages/real.asm:300); FMULT $BA28 (languages/real.asm:303); FMULT $BA28 (languages/real.asm:308); FDIV $BB0F (languages/real.asm:314); MOVFM $BBA2 (languages/real.asm:319); FCOMP $BC5B (languages/real.asm:325); FCOMP $BC5B (languages/real.asm:336); FCOMP $BC5B (languages/real.asm:341); MOVMF $BBD4 (languages/real.asm:349); FDIV $BB0F (languages/real.asm:351); FMULT $BA28 (languages/real.asm:355); FSUB $B850 (languages/real.asm:357); INT $BCCC (languages/real.asm:362); SIGN $BC2B (languages/real.asm:370); ABS $BC58 (languages/real.asm:373); NEGOP $BFB4 (languages/real.asm:376); SIGN $BC2B (languages/real.asm:388); MOVFM $BBA2 (languages/real.asm:393); NEGOP $BFB4 (languages/real.asm:396); FDIV $BB0F (languages/real.asm:398); ATN $E30E (languages/real.asm:399); SIGN $BC2B (languages/real.asm:402); FADD $B867 (languages/real.asm:407); FSUB $B850 (languages/real.asm:410); NEGOP $BFB4 (languages/real.asm:411); LOG $B9EA (languages/real.asm:413); FMULT $BA28 (languages/real.asm:416); SNGFLT $B3A2 (languages/real.asm:419); RND $E097 (languages/real.asm:420); FOUT $BDDD (languages/real.asm:422); FIN $BCF3 (languages/real.asm:503); MOVMF $BBD4 (languages/real.asm:585)
- **COBOL** (languages/comp.asm, languages/editor.asm, languages/rt.asm, languages/cobol/cob.asm): CLSR $E544 (languages/rt.asm:2625)
- **APL** (languages/comp.asm, languages/editor.asm, languages/rt.asm, languages/cobol/cob.asm, languages/apl/apl1.asm, languages/apl/apl2.asm, languages/apl/apl3.asm, languages/apl/apl4.asm, languages/apl/apl5.asm, languages/apl/arith.asm): CLSR $E544 (languages/rt.asm:2625)
