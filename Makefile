# run64 build (KLING, Minibench and the rest). Needs the cc65 suite (ca65, ld65) and
# c1541 (VICE).
#   make        every program, and the disk as build/sonido64.d81:
#               RUN64 first (LOAD"*",8 and RUN: it starts Minibench), ubench, then
#               everything else: bench, mb64, KLING, imon, CHOOSE, INFO,
#               XDOS64, the table GAME.SN64, the text README, the manual (*.TXT), and the
#               BASIC test programs HELLO, OOPS and TBUF
#   make d81    the disk only
#   make midi   build/midi.d81: Bench, MIDIPLAY, READ and found MIDI files (data/midi/test)
#   make languages  build/languages.d81: Bench, READ, the shells and FORTRAN, COBOL, APL (languages/)
#   make kick64 build/kick64.crt (and .bin): KICK64, the boot cartridge
#               (cart/kick64.s, docs/CARTRIDGE.md); make cart the same
#   make kick128 build/kick128.bin (32 KB) and .crt: KICK64 as a C128
#               function ROM (cart/kick128.s, docs/CARTRIDGE.md)
#   make u64    the disks to an Ultimate 64 (U64_HOST=...); make u64-d81 one
#   make u64get, u64watch  the results sent from the C64 (SEND), fetched
#   make prebuilt  copy KLING's PRG to prebuilt/ (kept in the repository)
#   make run    KLING in VICE (x64sc, PAL);  make run-ntsc  for NTSC
#   make run-mb the .d81 in VICE (Minibench boots)
#   make syscheck  common/sys.inc agrees with common/rom.inc (part of make)
#   make regextest  the regex engine's tests (tools/regex_test.py)
#   make sizes  docs/SIZES.md: the programs', options' and modules' sizes
#   make glyphs the character pictures in docs/GLYPHS.md (docs/img/glyphs)
#   make clean

AS      = ca65 $(THEME_DEF) $(FB_DEF)
LD      = ld65
C1541   ?= $(firstword $(wildcard $(VICEBIN)/c1541) c1541)
VICEBIN ?= $(firstword $(wildcard /Applications/vice-*/bin) /usr/local/bin)
X64     ?= $(VICEBIN)/x64sc
PETCAT  ?= $(VICEBIN)/petcat

BUILD   = build
KICK64_CRT = $(BUILD)/kick64.crt
KICK128_CRT = $(BUILD)/kick128.crt
# the disks' name: run64 and the build time (YYMMDDHHMM), as run64 does,
# so the disk shows which build it is (16 characters: the most a name has)
VOLNAME := run64 $(shell date +%y%m%d%H%M),s6
# the release: the number in the file RELEASE, set by hand and bumped for
# each release pushed for testing; in the names of the files sent to the
# Ultimate (common/usave.inc: RELEASE-0.58-001.CHK) and in the TO TEST
# list's first line
RELEASE := $(strip $(shell cat RELEASE))
PRG     = $(BUILD)/kling.prg
# the .d64 dropped (2026-12-14, the user: "drop the .d64 alltogether"):
# the 1541 disk was full; everything is on the .d81s
D81     = $(BUILD)/sonido64.d81
CFG     = src/kling.cfg
SRCS    = src/main.s src/sound.s src/sound_env.s
OBJS    = $(SRCS:src/%.s=$(BUILD)/%.o)
INCS    = $(wildcard src/*.inc common/*.inc)
FONTS   = data/fonts/chars14_mac.bin

MB_PRG  = $(BUILD)/bench.prg
MB_PRG_M = $(BUILD)/mb64.prg
MB_PRG_U = $(BUILD)/ubench.prg
MB_CFG  = mb/mb64.cfg
MB_INCS = $(wildcard mb/*.inc common/*.inc)

UM_PRG  = $(BUILD)/imon.prg
UM_CFG  = imon/imon.cfg
UM_INCS = $(wildcard imon/*.inc common/*.inc)
# CLI: imon built with CLI; its program file CLI.APP (a resource file
# made from data/amon/amon.app.txt) holds its commands, also built in
AM_PRG  = $(BUILD)/cli.prg
AM_INFO = $(BUILD)/cli.app.prg

# the apps made for run64, NAME.R64 (docs/RESOURCES.md, Apps as NAME.R64):
# each the program with its resource lines (data/apps/NAME.r64.txt: the
# title, the documents it opens) as BASIC REM lines after its SYS line
# (tools/lines.py --rem -> build/NAME.r64.inc, put there by prog_info),
# and Minibench's apps table made from them, -APPS (tools/apps.py, the
# letters from the built programs): a
# fresh disk needs no reading
R64S    = midiplay kling klang read txed64 checklist ishowspeed uilab sysinfo alarmclock keycaps prefs calc regex deepnote palette network
R64_INCS = $(R64S:%=$(BUILD)/%.r64.inc)
APPS_PRG = $(BUILD)/apps.prg
# the .d64's: the apps on it only (READ is on the .d81 only: its texts
# open in TXED64 there, Minibench's built-in rule for SEQ and USR files;
# no PREFS, so Bench's F7 runs UPDATEDB there, mb/apps.inc)
APPS64_PRG = $(BUILD)/apps64.prg
R64S_D64 = midiplay kling klang txed64

# small commands (cmds/): CHOOSE, the file chooser example
CMD_PRGS = $(BUILD)/choose.prg $(BUILD)/info.prg $(BUILD)/alarmclock.prg $(BUILD)/boxes.prg $(BUILD)/uilab.prg $(BUILD)/planets.prg $(BUILD)/lissajous.prg $(BUILD)/balls.prg $(BUILD)/keycaps.prg $(BUILD)/puzzle.prg $(BUILD)/midiplay.prg $(BUILD)/klang.prg $(BUILD)/checklist.prg $(BUILD)/read.prg $(BUILD)/ishowspeed.prg $(BUILD)/sysinfo.prg $(BUILD)/fbline.prg $(BUILD)/raster.prg $(BUILD)/run64.prg $(BUILD)/prefs.prg $(BUILD)/calc.prg $(BUILD)/updatedb.prg $(BUILD)/getinfo.prg $(BUILD)/pip.prg $(BUILD)/dup.prg $(BUILD)/regex.prg $(BUILD)/screen.prg $(BUILD)/scrtest.prg $(BUILD)/deepnote.prg $(BUILD)/palette.prg $(BUILD)/network.prg $(BUILD)/u64probe.prg

# xdos64, the core for a start (xdos/)
XD_PRG = $(BUILD)/xdos64.prg

# txed64, the text and BASIC editor (txed/)
TX_PRG = $(BUILD)/txed64.prg

.PHONY: netfake regextest kick64 kick128 cart c128 docindex all d81 midi languages release plain  prebuilt run run-ntsc run-mb clean syscheck sizes glyphs u64 u64cfg diagrams u64get u64watch

all: syscheck docindex $(KICK64_CRT) $(KICK128_CRT) $(CLI128_PRG) $(PREFS128_PRG) $(VI128_PRG) $(PRG) $(MB_PRG) $(MB_PRG_M) $(MB_PRG_U) $(UM_PRG) $(AM_PRG) $(CMD_PRGS) $(XD_PRG) $(TX_PRG) $(D81)

# the regular expression engine's tests (common/regex.inc, docs/REGEX.md):
# the cases against Python's re, in a 6502 simulator (tools/regex_test.py;
# --vice for VICE)
regextest:
	python3 tools/regex_test.py

# common/sys.inc must agree with common/rom.inc (and say what is unused)
# the disk on an Ultimate 64: U64_HOST=192.168.x.y make u64 (tools/u64run.py)
# make u64 only copies the disks by FTP to the Ultimate's /SD/RUN64: the .d81,
# the .d81 and the MIDI disk, midi.d81 (2026-12-13, the user: "make make
# u64 upload all disk images, midi too"; the rule is after MIDI_D81's
# definition); mount and run them from the Ultimate's menu; make
# u64-d81 copies one. make u64-run also mounts the .d81 on
# drive A, resets the C64 and runs it.

u64-d81: $(D81)
	python3 tools/u64run.py --ftp-only --ftp-dir $(U64_DIR) --ftp-name "$$(python3 tools/u64name.py $(D81))" $(D81)

u64-run: $(D81)
	python3 tools/u64run.py $(D81)

# the results sent from the C64 (CHECKLIST's SEND, common/usave.inc) to the
# Ultimate's /SD/RUN64/RESULTS: make u64get fetches the new ones by FTP
# into build/results/ and reads them (tools/u64get.py); make u64watch
# stays running and does so whenever one arrives (Ctrl-C stops it)
U64_NEEDS_HOST = @test -n "$$U64_HOST" || { echo "set U64_HOST to the Ultimate's address: U64_HOST=192.168.x.y make $@"; exit 1; }
u64get:
	$(U64_NEEDS_HOST)
	python3 tools/u64get.py

u64watch:
	$(U64_NEEDS_HOST)
	python3 tools/u64get.py --watch

# a new release on the Ultimate, in one go (2026-12-13, the user: "for each
# new release: git pull && make clean && make && make u64 && make u64watch",
# "make this a target"): U64_HOST=192.168.x.y make release. Each step a new
# make, so the Makefile just pulled is the one used; it ends watching
# /SD/RUN64/RESULTS (stop it with CTRL-C)
release:
	$(U64_NEEDS_HOST)
	git pull
	$(MAKE) clean
	$(MAKE) DEV=$(DEV)
	$(MAKE) DEV=$(DEV) u64
	$(MAKE) u64watch

# the documentation's diagrams (SVG): docs/img/diagrams/
diagrams:
	python3 tools/diagrams.py docs/img/diagrams

sizes: all
	python3 tools/sizes.py

glyphs:
	python3 tools/glyphs.py

# docs/FIGURES.md: the docs' figures and tables, listed (tools/docindex.py);
# docs/ROM.md: the ROM routines each program uses, their zero page
# (tools/romuse.py, from common/rom.inc)
docindex:
	python3 tools/docindex.py docs docs/FIGURES.md
	python3 tools/romuse.py common/rom.inc docs/ROM.md $(SYS_SRCS) \
	    $(wildcard languages/*.asm languages/*/*.asm)

SYS_SRCS = $(filter-out common/rom.inc common/sys.inc, $(wildcard src/*.s src/*.inc mb/*.s mb/*.inc imon/*.s imon/*.inc cmds/*.s cmds/*.inc xdos/*.s txed/*.s cart/*.s common/*.inc))
syscheck:
	@python3 tools/syscheck.py common/rom.inc common/sys.inc $(SYS_SRCS)
	@python3 tools/syscheck.py --subset common/rom.inc $(filter-out %/build.asm %/build128.asm,$(wildcard languages/*.asm languages/*/*.asm))

$(BUILD):
	mkdir -p $@

$(BUILD)/%.o: src/%.s $(INCS) $(FONTS) | $(BUILD)
	$(AS) -I src -I common -I $(BUILD) --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/$*.lst $<

# the built-in table, rows and names, from data/tables/game.s: the
# effects without the ones with a digit in the name (except chain targets);
# included by main.s in its INIT segment (copied at the start, then filebuf)
$(BUILD)/builtin_init.s: data/tables/game.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --drop-digit-names $< bi | sed 's/"RODATA"/"INIT"/' > $@

$(PRG): $(OBJS) $(CFG)
	$(LD) -C $(CFG) -m $(BUILD)/kling.map -Ln $(BUILD)/kling.lbl -o $@ $(OBJS)


d81: $(D81)

$(BUILD)/bench.o: mb/mb64.s $(MB_INCS) $(FONTS) | $(BUILD)
	$(AS) -I mb -I common --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/bench.lst $<

$(MB_PRG): $(BUILD)/bench.o $(MB_CFG)
	$(LD) -C $(MB_CFG) -m $(BUILD)/bench.map -Ln $(BUILD)/bench.lbl -o $@ $(BUILD)/bench.o

# ubench: Minibench with the Ultimate library built in (MB_ULT_BUILTIN);
# UBENCH_DEFS: more options (mb/config.inc), the plain disk's small one
$(BUILD)/ubench.o: mb/mb64.s $(MB_INCS) $(FONTS) | $(BUILD)
	$(AS) -I mb -I common --bin-include-dir data/fonts -D MB_ULT_BUILTIN=1 $(UBENCH_DEFS) -g -o $@ -l $(BUILD)/ubench.lst $<

$(MB_PRG_U): $(BUILD)/ubench.o $(MB_CFG)
	$(LD) -C $(MB_CFG) -m $(BUILD)/ubench.map -Ln $(BUILD)/ubench.lbl -o $@ $(BUILD)/ubench.o

# TITLE_COLOR: the title bar's colour in the ROM-font programs (mb64,
# CLOCK, CHOOSE, BOXES), a C64 colour 0-15, for all of them; unset, each
# has its own (theme.inc: COL_TITLE_ROM, light blue; CLOCK white). E.g.
# make TITLE_COLOR=13 (light green everywhere).
TITLE_COLOR ?=
TITLE_INC := $(shell python3 tools/setdef.py $(BUILD)/titlecol.inc TITLE_COLOR "$(TITLE_COLOR)")
TITLE_DEF = $(if $(TITLE_COLOR),-D COL_TITLE_ROM=$(TITLE_COLOR))

# THEME: light or dark (docs/GUI.md, Light and dark): every program that
# supports the mode is built in it; unset, each in its own (CLOCK dark,
# the rest light). theme.inc: THEME_WANT.
THEME ?=
UTC_OFFSET ?=
UTC_DEF = $(if $(UTC_OFFSET),-D UTC_OFFSET=$(UTC_OFFSET))
THEME_INC := $(shell python3 tools/setdef.py $(BUILD)/theme.inc THEME "$(THEME)")
THEME_DEF = $(if $(THEME),-D THEME_WANT=$(if $(filter dark,$(THEME)),2,1))
$(BUILD)/main.o $(BUILD)/bench.o $(BUILD)/ubench.o $(BUILD)/mb64.o $(BUILD)/txed64.o $(CMD_PRGS:.prg=.o): $(THEME_INC) common/theme.inc

# FEEDBACK: 1 (the default for now: development builds) gives the apps
# the feedback line (C= + B, or the @ in the title bar's corner: a line
# typed and the screen, to the Ultimate's /SD/RUN64/RESULTS or the file
# FEEDBACK; common/feedback.inc, docs/FEEDBACK.md); 0 leaves no code of it
FEEDBACK ?= 1
FB_INC := $(shell python3 tools/setdef.py $(BUILD)/fbset.inc FEEDBACK "$(FEEDBACK)")
FB_DEF = $(if $(filter 1,$(FEEDBACK)),-D FEEDBACK=1)
$(BUILD)/main.o $(BUILD)/bench.o $(BUILD)/ubench.o $(BUILD)/mb64.o $(BUILD)/txed64.o $(CMD_PRGS:.prg=.o): $(FB_INC)
# MP_VIS: MIDIPLAY's visualizers (G, GFX: BARS, ROLL, SPARKS) and scopes,
# 1 (the default) or 0: none, smaller (the plain disk's; docs/MIDI.md)
MP_VIS ?= 1
MPV_INC := $(shell python3 tools/setdef.py $(BUILD)/mpvis.inc MP_VIS "$(MP_VIS)")
$(BUILD)/midiplay.o: $(MPV_INC)
$(BUILD)/midiplay.o: AS += -D MP_VIS=$(MP_VIS)
$(BUILD)/midiplay.prg: $(MPV_INC)
$(BUILD)/midiplay.prg: LD += $(if $(filter 0,$(MP_VIS)),-D MP_SCOPES=0)

# mb64: Minibench in the ROM font (MB_ROMFONT, mb/config.inc)
$(BUILD)/mb64.o: mb/mb64.s $(MB_INCS) $(TITLE_INC) | $(BUILD)
	$(AS) -I mb -I common -D MB_ROMFONT=1 -D MB_SMALL=1 $(TITLE_DEF) -g -o $@ -l $(BUILD)/mb64.lst $<

$(MB_PRG_M): $(BUILD)/mb64.o $(MB_CFG)
	$(LD) -C $(MB_CFG) -m $(BUILD)/mb64.map -Ln $(BUILD)/mb64.lbl -o $@ $(BUILD)/mb64.o

$(BUILD)/imon.o: imon/imon.s $(UM_INCS) | $(BUILD)
	$(AS) -I imon -I common -g -o $@ -l $(BUILD)/imon.lst $<

$(UM_PRG): $(BUILD)/imon.o $(UM_CFG)
	$(LD) -C $(UM_CFG) -m $(BUILD)/imon.map -Ln $(BUILD)/imon.lbl -o $@ $(BUILD)/imon.o

# DEV=1: the development builds of RUN64 and KICK64, with the crash dump
# (docs/XDOS.md, The crash dump; common/crashdump.inc): RUN64 saves it as
# DUMP-REL-NNN, KICK64 takes it before the reset's work from a second
# bank (cart/kick64d.s; the .crt 16 KB), xdos64 at RESTORE; 0 (the
# default): none of it. What goes to the user's own Ultimate (make u64,
# make release) is DEV=1 unless DEV is given (2026-12-18, the user: "fix
# the makefile so you get crash reports"): RUN64 then sends the dump to
# /SD/RUN64/RESULTS and make u64get / u64watch fetch it and run dumpview;
# the files sent as a release (plain make) stay DEV=0
ifneq ($(filter u64 release,$(MAKECMDGOALS)),)
DEV ?= 1
endif
DEV ?= 0
DEV_INC := $(shell python3 tools/setdef.py $(BUILD)/devset.inc DEVBUILD "$(DEV)")
$(BUILD)/run64.o $(BUILD)/kick64.o $(BUILD)/kick64c128.o: $(DEV_INC)
$(BUILD)/xdos64.o $(BUILD)/xdosemb.o: $(DEV_INC)
KICK64_DEV = $(if $(filter 1,$(DEV)),$(BUILD)/kick64d.bin)
$(BUILD)/kick64d.o: cart/kick64d.s common/crashdump.inc common/ultapi.inc common/sys.inc | $(BUILD)
	$(AS) -I cart -I common -I $(BUILD) -g -o $@ -l $(BUILD)/kick64d.lst $<
$(BUILD)/kick64d.bin: $(BUILD)/kick64d.o cart/kick64d.cfg
	$(LD) -C cart/kick64d.cfg -m $(BUILD)/kick64d.map -Ln $(BUILD)/kick64d.lbl -o $@ $<

# KICK64, the boot cartridge (docs/CARTRIDGE.md): 8 KB at $8000, a Magic
# Desk (.crt type 19) that switches itself off; tools/crt.py writes the .crt
kick64 cart: $(KICK64_CRT)
$(BUILD)/kick64.o: cart/kick64.s $(wildcard common/*.inc) $(BUILD)/release.inc $(BUILD)/builddate.inc | $(BUILD)
	$(AS) -I cart -I common -I $(BUILD) -g -o $@ -l $(BUILD)/kick64.lst $<
$(BUILD)/kick64.bin: $(BUILD)/kick64.o cart/kick64.cfg
	$(LD) -C cart/kick64.cfg -m $(BUILD)/kick64.map -Ln $(BUILD)/kick64.lbl -o $@ $<
$(KICK64_CRT): $(BUILD)/kick64.bin $(KICK64_DEV) tools/crt.py $(DEV_INC)
	python3 tools/crt.py $(BUILD)/kick64.bin$(if $(KICK64_DEV),+$(KICK64_DEV)) $@ KICK64

# KICK128 (docs/CARTRIDGE.md): KICK64's image (kick64.bin) behind a C128
# function ROM front; 32 KB, $8000-$FFFF; the .crt a C128 generic one
kick128: $(KICK128_CRT)
$(BUILD)/kick128.o: cart/kick128.s c128/sys.inc $(BUILD)/kick64.bin $(BUILD)/release.inc | $(BUILD)
	$(AS) -I c128 -I $(BUILD) --bin-include-dir $(BUILD) -g -o $@ -l $(BUILD)/kick128.lst $<
# (KICK64's source built for C128 mode: KICK128's screen, at $A100)
$(BUILD)/kick64c128.o: cart/kick64.s c128/sys.inc $(wildcard common/*.inc) $(BUILD)/release.inc $(BUILD)/builddate.inc | $(BUILD)
	$(AS) -I c128 -I cart -I common -I $(BUILD) -D C128=1 -g -o $@ -l $(BUILD)/kick64c128.lst $<
$(BUILD)/kick128.bin: $(BUILD)/kick128.o $(BUILD)/kick64c128.o cart/kick128.cfg
	$(LD) -C cart/kick128.cfg -m $(BUILD)/kick128.map -Ln $(BUILD)/kick128.lbl -o $@ $(BUILD)/kick128.o $(BUILD)/kick64c128.o
$(KICK128_CRT): $(BUILD)/kick128.bin tools/crt.py
	python3 tools/crt.py $< $@ KICK128 c128

# C128 mode (docs/C128.md): imon with the 128's names (c128/sys.inc
# first on the include path), IMON128; make c128 also the C128 disk,
# build/c128.d81 (below, after the languages' disk)
c128: $(BUILD)/imon128.prg $(BUILD)/c128.d81
$(BUILD)/imon128.o: imon/imon.s $(UM_INCS) c128/sys.inc | $(BUILD)
	$(AS) -I c128 -I imon -I common -D C128=1 -g -o $@ -l $(BUILD)/imon128.lst $<
$(BUILD)/imon128.prg: $(BUILD)/imon128.o c128/imon.cfg
	$(LD) -C c128/imon.cfg -m $(BUILD)/imon128.map -Ln $(BUILD)/imon128.lbl -o $@ $<
# PREFS128: PREFS in C128 mode (text only, the tiny preferences)
PREFS128_PRG = $(BUILD)/prefs128.prg
$(BUILD)/prefs128.o: c128/prefs128.s c128/sys.inc common/prefs.inc common/proginfo.inc | $(BUILD)
	$(AS) -I c128 -I common -D C128=1 -g -o $@ -l $(BUILD)/prefs128.lst $<
$(PREFS128_PRG): $(BUILD)/prefs128.o c128/prefs128.cfg
	$(LD) -C c128/prefs128.cfg -m $(BUILD)/prefs128.map -Ln $(BUILD)/prefs128.lbl -o $@ $<
# VI128: a small vi for C128 mode, 80 columns (docs/VI128.md)
VI128_PRG = $(BUILD)/vi128.prg
$(BUILD)/vi128.o: vi128/vi128.s vi128/version.inc c128/sys.inc common/proginfo.inc | $(BUILD)
	$(AS) -I c128 -I vi128 -I common -D C128=1 -g -o $@ -l $(BUILD)/vi128.lst $<
$(VI128_PRG): $(BUILD)/vi128.o vi128/vi128.cfg
	$(LD) -C vi128/vi128.cfg -m $(BUILD)/vi128.map -Ln $(BUILD)/vi128.lbl -o $@ $<
# CLI128: CLI in C128 mode (imon.s with CLI and C128; no xdos64 part)
CLI128_PRG = $(BUILD)/cli128.prg
$(BUILD)/cli128.o: imon/imon.s $(UM_INCS) c128/sys.inc c128/help128.inc $(BUILD)/amon_info.inc | $(BUILD)
	$(AS) -I c128 -I imon -I common -I $(BUILD) -D AMON=1 -D C128=1 -g -o $@ -l $(BUILD)/cli128.lst $<
$(CLI128_PRG): $(BUILD)/cli128.o c128/cli.cfg
	$(LD) -C c128/cli.cfg -m $(BUILD)/cli128.map -Ln $(BUILD)/cli128.lbl -o $@ $<

$(BUILD)/amon_info.inc: data/amon/amon.app.txt tools/lines.py | $(BUILD)
	python3 tools/lines.py $< $@ amon_set A-Z

$(AM_INFO): data/amon/amon.app.txt tools/lines.py | $(BUILD)
	python3 tools/lines.py $< $@

$(R64_INCS): $(BUILD)/%.r64.inc: data/apps/%.r64.txt tools/lines.py | $(BUILD)
	python3 tools/lines.py --rem $< $@
$(BUILD)/main.o: $(BUILD)/kling.r64.inc $(BUILD)/builtin_init.s
$(BUILD)/txed64.o: $(BUILD)/txed64.r64.inc
$(foreach a,midiplay klang read checklist ishowspeed uilab sysinfo alarmclock keycaps prefs calc regex deepnote palette network,$(eval $(BUILD)/$(a).o: $(BUILD)/$(a).r64.inc))

# (each app's letters read from its built program: prog_info's line 20)
$(APPS_PRG): $(R64S:%=data/apps/%.r64.txt) $(R64S:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/apps.txt $(foreach a,$(R64S),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/apps.txt $@
$(APPS64_PRG): $(R64S:%=data/apps/%.r64.txt) $(R64S:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/apps64.txt $(foreach a,$(R64S_D64),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/apps64.txt $@

$(BUILD)/amon.o: imon/imon.s $(UM_INCS) $(BUILD)/amon_info.inc $(BUILD)/xdosemb.bin | $(BUILD)
	$(AS) -I imon -I common -I $(BUILD) --bin-include-dir $(BUILD) -D AMON=1 -g -o $@ -l $(BUILD)/amon.lst $<

$(AM_PRG): $(BUILD)/amon.o imon/amon.cfg
	$(LD) -C imon/amon.cfg -m $(BUILD)/amon.map -Ln $(BUILD)/amon.lbl -o $@ $(BUILD)/amon.o

# txed64: the editor (copies itself to $8400; the text is BASIC's program)
$(BUILD)/txed64.o: txed/txed64.s txed/version.inc $(wildcard common/*.inc) | $(BUILD)
	$(AS) -I txed -I common -I $(BUILD) $(TITLE_DEF) -g -o $@ -l $(BUILD)/txed64.lst $<

$(TX_PRG): $(BUILD)/txed64.o txed/txed64.cfg
	$(LD) -C txed/txed64.cfg -m $(BUILD)/txed64.map -Ln $(BUILD)/txed64.lbl -o $@ $<

# xdos64: the core, for a start (the nucleus at $CF00)
# XDOS_REU: the REU's default partitions (docs/XDOS.md, The REU), e.g.
# make XDOS_REU="XDOS 07 07,RAMDISK 00 03"; empty: XDOS is the top bank.
# tools/setdef.py writes the file only when the setting changes.
XDOS_REU ?=
XDOS_REU_INC := $(shell python3 tools/setdef.py $(BUILD)/xdosreu.inc XDOS_REU "$(XDOS_REU)")

$(BUILD)/xdos64.o: xdos/xdos64.s $(wildcard common/*.inc) src/sound.s data/tables/ui.s $(XDOS_REU_INC) $(BUILD)/fxpart.bin | $(BUILD)
	$(AS) -I xdos -I common -I src -I data/tables -I $(BUILD) --bin-include-dir $(BUILD) -g -o $@ -l $(BUILD)/xdos64.lst $<

# fxpart.bin: xdos64's effects part (ZOOM, TV, FADE: common/fx.inc), kept
# in the REU as the block FX: linked at $1000 and $2000, made relocatable
# by pages (tools/fxreloc.py), for any program's lent buffer (fx_get)
$(BUILD)/fxpart.o: xdos/fxpart.s common/fx.inc common/ultapi.inc common/theme.inc | $(BUILD)
	$(AS) -I xdos -I common -g -o $@ -l $(BUILD)/fxpart.lst $<

$(BUILD)/fxpart.bin: $(BUILD)/fxpart.o xdos/fxpart.cfg tools/fxreloc.py
	$(LD) -C xdos/fxpart.cfg -S 0x1000 -m $(BUILD)/fxpart.map -o $(BUILD)/fxpart1.bin $<
	$(LD) -C xdos/fxpart.cfg -S 0x2000 -o $(BUILD)/fxpart2.bin $<
	python3 tools/fxreloc.py $(BUILD)/fxpart1.bin $(BUILD)/fxpart2.bin $@

$(XD_PRG): $(BUILD)/xdos64.o xdos/xdos64.cfg $(DEV_INC)
	$(LD) -C xdos/xdos64.cfg $(if $(filter 1,$(DEV)),-D XD_HIGH=0x3700) -m $(BUILD)/xdos64.map -Ln $(BUILD)/xdos64.lbl -o $@ $<

# xdosemb.bin: xdos64's REU part alone (XDOS_EMBED), run at $4000; CLI
# carries it and puts it when xdos64 is not there
$(BUILD)/xdosemb.o: xdos/xdos64.s $(wildcard common/*.inc) $(XDOS_REU_INC) | $(BUILD)
	$(AS) -I xdos -I common -I src -I data/tables -I $(BUILD) -D XDOS_EMBED=1 -g -o $@ -l $(BUILD)/xdosemb.lst $<

$(BUILD)/xdosemb.bin: $(BUILD)/xdosemb.o xdos/xdosemb.cfg
	$(LD) -C xdos/xdosemb.cfg -m $(BUILD)/xdosemb.map -Ln $(BUILD)/xdosemb.lbl -o $@ $<

$(BUILD)/%.o: cmds/%.s $(wildcard common/*.inc) $(wildcard cmds/*.inc) $(TITLE_INC) | $(BUILD)
	$(AS) -I cmds -I common -I src -I $(BUILD) --bin-include-dir data/fonts $(TITLE_DEF) $(UTC_DEF) -g -o $@ -l $(BUILD)/$*.lst $<
$(BUILD)/checklist.o $(BUILD)/ishowspeed.o $(BUILD)/fbline.o $(BUILD)/run64.o $(BUILD)/u64probe.o: $(BUILD)/release.inc
# the build's date, for RUN64's line (the user, 2026-12-13: "put also a
# build date in run64 booter"): rewritten only when the day changes
BUILD_DATE := $(shell date +%Y-%m-%d)
DATE_INC := $(shell python3 tools/setdef.py $(BUILD)/builddate.inc RUN64_DATE "$(BUILD_DATE)")
$(BUILD)/run64.o: $(DATE_INC)
$(BUILD)/release.inc: RELEASE | $(BUILD)        # (common/usave.inc)
	printf '.define RUN64_RELEASE "%s"\n' '$(RELEASE)' > $@
$(BUILD)/klang.o: $(FONTS)                      # (its font)
$(BUILD)/checklist.o: $(FONTS)
$(BUILD)/read.o: $(FONTS)
$(BUILD)/getinfo.o: $(FONTS)
$(BUILD)/ishowspeed.o: $(FONTS)
$(BUILD)/ishowspeed.o: $(BUILD)/speedknown.inc     # (what is known: docs/SPEED.md)
$(BUILD)/speedknown.inc: tools/speedknown.py tools/speedchart.py | $(BUILD)
	python3 tools/speedknown.py $@
$(BUILD)/sysinfo.o: $(FONTS)
$(BUILD)/palette.o: $(FONTS)
$(BUILD)/calc.o: $(FONTS)
$(BUILD)/regex.o: $(FONTS)
$(BUILD)/network.o: $(FONTS)
# NETWORK with a fake Ultimate in it (cmds/network_fake.inc), for VICE's
# tests only (docs/NETWORK.md): not on the disk
NETFAKE_PRG = $(BUILD)/networkfake.prg
netfake: $(NETFAKE_PRG)
$(BUILD)/networkfake.o: cmds/network.s $(wildcard cmds/network*.inc) $(wildcard common/*.inc) $(BUILD)/network.r64.inc $(FONTS) | $(BUILD)
	$(AS) -I cmds -I common -I src -I $(BUILD) --bin-include-dir data/fonts -D NET_FAKE=1 -g -o $@ -l $(BUILD)/networkfake.lst $<
$(NETFAKE_PRG): $(BUILD)/networkfake.o cmds/network.cfg
	$(LD) -C cmds/network.cfg -m $(BUILD)/networkfake.map -Ln $(BUILD)/networkfake.lbl -o $@ $<

$(BUILD)/balls.o: src/sound.s $(FONTS) cmds/balls_tab.inc   # (its sound driver, its font; tools/balls_tab.py)
$(BUILD)/puzzle.o: src/sound.s $(FONTS) data/fonts/tiles_mc.bin cmds/puzzle_tab.inc   # (tools/mcfont.py, tools/puzzle_tab.py)
$(BUILD)/raster.o: $(FONTS)
$(BUILD)/deepnote.o: $(FONTS) cmds/deepnote_tab.inc   # (tools/deepnote_tab.py)
$(BUILD)/alarmclock.o: src/sound.s

$(CMD_PRGS): $(BUILD)/%.prg: $(BUILD)/%.o $(wildcard cmds/*.cfg)
	$(LD) -C $(or $(wildcard cmds/$*.cfg),cmds/cmds.cfg) -m $(BUILD)/$*.map -Ln $(BUILD)/$*.lbl -o $@ $<

$(BUILD)/%.prg: imon/%.bas | $(BUILD)
	$(PETCAT) -w2 -o $@ -- $<

# the example text file (for the editor): ASCII in data/examples, PETSCII
# on the disks, as a user file
$(BUILD)/readme.pet: data/examples/readme.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
# the help pages (docs/CLI.md, HELP): data/help/NAME.md -> NAME.MD in
# the HELP folder of the .d81 and the CLI disk (not the .d64: full, and
# no READ there); CLI's HELP NAME opens NAME.MD in READ, HELP alone HELP.MD;
# CLI128's types it a screen at a time (c128/help128.inc), alone CLI128.MD
HELPS    = help cli commands imon pip dup info choose updatedb read vi128 regex cli128
HELP_PET = $(HELPS:%=$(BUILD)/help_%.pet)
$(BUILD)/help_%.pet: data/help/%.md tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
DISK_HELP = -write $(BUILD)/empty "----help----,s" \
	    $(foreach h,$(HELPS),-write $(BUILD)/help_$(h).pet "$(h).md,s")
# CALC's example programs (docs/CALC.md, Programs), NAME.CAL in the
# .d81's MATH folder (2026-12-13, the user: "put calculator example files
# in math directory"; a fake folder, the same directory): made from their listings (data/calc) with the
# action numbers of calc_tab.inc and the state's layout of calc.lbl
CAL_PRGS = fact quad bits
$(BUILD)/%.cal: data/calc/%.cal.txt tools/calprg.py cmds/calc_tab.inc $(BUILD)/calc.prg
	python3 tools/calprg.py cmds/calc_tab.inc $(BUILD)/calc.lbl $< $@
# CALC's help (docs/CALC.md), CALC.MD in TEXTS on the .d81
$(BUILD)/calc.pet: data/examples/calc.md tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
# what to test on the real machine in this build (the .d81: the .d64 is
# full), second on the disk, RELEASE.CHK: a checklist, opened in CHECKLIST
# (docs/CHECKLIST.md); keep data/examples/totest.chk.txt current: only
# what is new, fixes of what the user reported broken, and what only the
# U64 can show (the user, 2026-12-13); one list, RELEASE2.CHK dropped
# (@RELEASE@ in it: the release; @DATE@: the day it is built)
# each disk its own items (tools/chkdisk.py; the user, 2026-12-18: "put
# only relevant items into each disks release.chk"): totest-main.pet,
# totest-cli.pet, totest-languages.pet
$(BUILD)/totest-%.pet: data/examples/totest.chk.txt tools/chkdisk.py tools/asc2pet.py RELEASE | $(BUILD)
	sed -e 's/@RELEASE@/$(RELEASE)/g' -e "s/@DATE@/$$(date +%Y-%m-%d)/g" $< > $(BUILD)/totest.txt
	python3 tools/chkdisk.py $* $(BUILD)/totest.txt $(BUILD)/totest-$*.txt
	python3 tools/asc2pet.py $(BUILD)/totest-$*.txt $@

# the manual: data/manual/NAME.txt -> NAME.TXT, a SEQ file
MANUAL  = manual minibench kling txed64 imon drives
MAN_PET = $(MANUAL:%=$(BUILD)/man_%.pet)
$(BUILD)/man_%.pet: data/manual/%.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@

# more example tables: data/tables/NAME.s -> NAME.SN64 (ALARMS: ALARM CLOCK's)
TABLES  = game arcade ui drums scifi alarms
TBL_SN  = $(TABLES:%=$(BUILD)/%.sn64)
$(BUILD)/%.sn64: data/tables/%.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --prg $< $@

# example MIDI files (docs/MIDI.md): short pieces by J. S. Bach,
# written from the scores by tools/bach_midi.py
MIDIS   = prelude
MID_DATA = invent4 invent13	# data/midi/, from the Mutopia Project (its README.md)
MID_LONG = kunst13r kunst13i	# the same, longer: on the .d81 only
# pieces composed for run64 that show GM.IN64's instruments, by
# tools/showcase_midi.py
SHOWCASE = tour groove nocturne
SHOWCASE_2 = fat chain	# on the .d81 only (FAT for two SIDs, CHAIN on one)
MID_OUT = $(MIDIS:%=$(BUILD)/%.mid) $(SHOWCASE:%=$(BUILD)/%.mid) $(SHOWCASE_2:%=$(BUILD)/%.mid)
$(SHOWCASE:%=$(BUILD)/%.mid) $(SHOWCASE_2:%=$(BUILD)/%.mid): $(BUILD)/%.mid: tools/showcase_midi.py | $(BUILD)
	python3 tools/showcase_midi.py $* $@
# CHASE: a fast piece in C64 game-music style, a test for MIDIPLAY
SHOWCASE_X = chase
MID_OUT += $(BUILD)/chase.mid
$(BUILD)/chase.mid: tools/chase_midi.py tools/showcase_midi.py | $(BUILD)
	python3 tools/chase_midi.py $@
# the same piece as a classic SID tune, to compare (not on the disks: the
# Ultimate and SID players play .sid files themselves)
MID_OUT += $(BUILD)/chase.sid
$(BUILD)/chase.sid: tools/chase_sid.py tools/chase_midi.py data/sid/chase.s data/sid/sid.cfg | $(BUILD)
	python3 tools/chase_sid.py $@
$(BUILD)/%.mid: tools/bach_midi.py | $(BUILD)
	python3 tools/bach_midi.py $* $@
# the MIDI files on the disks: on the .d81 after a separator, with the
# long ones
DISK_MID = $(foreach m,$(SHOWCASE) $(MIDIS),-write $(BUILD)/$(m).mid "$(m).mid,u")
# the .d64 (full) has fewer: TOUR (GROOVE and INVENT4 on the .d81 only,
# 2026-12-12; NOCTURNE too since 2026-12-13, for txed64 0.34's block).
# The Bach from data/midi (INVENT4, KUNST13R, KUNST13I) and PRELUDE are on
# midi.d81 instead (the user, 2026-12-13: "drop few more music files").
# TOUR too since KLANG 0.20's scopes (4 blocks more; the .d64 had 1 free):
# the MIDI files are on the .d81s
MID_D64 =
MIDI_MORE = $(foreach m,$(MID_DATA) $(MID_LONG),-write data/midi/$(m).mid "$(m).mid,u") \
	    -write $(BUILD)/prelude.mid "prelude.mid,u"
DISK_MID_D64 = $(foreach m,$(MID_D64),-write $(BUILD)/$(m).mid "$(m).mid,u")

# instrument libraries (docs/SOUND.md): data/instruments/NAME.s -> NAME.IN64
$(BUILD)/%.in64: data/instruments/%.s tools/instruments.py | $(BUILD)
	python3 tools/instruments.py $< $@

# the disk, as a .d64 (1541) and a .d81 (1581): RUN64 first, so
# LOAD"*",8 and RUN start it (it loads the shell, docs/RUN64.md), then
# Minibench (ubench); the C128 boot block (run64's, data/boot) in
# track 1, sectors 0 and 1, marked used, so a C128 starts RUN64 too
# every disk's boot sector names its own shell (2026-12-14, the user: "yes,
# configure disks so that they boot their appropriate shells"): Bench
# (UBENCH) here, CLI on the CLI disk; so KEEP's shell from another disk
# (CLI after the CLI disk) does not carry over
BOOT = $(BUILD)/bootbench.128 data/boot/autostart64.128
BOOT_WRITE = -@ "b-a 8 1 0" -@ "b-a 8 1 1" \
	-bwrite $(BUILD)/bootbench.128 1 0 -bwrite data/boot/autostart64.128 1 1
$(BUILD)/bootbench.128: data/boot/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 0
DISK_DEPS = Makefile $(BOOT) $(MB_PRG) $(MB_PRG_M) $(MB_PRG_U) $(PRG) $(UM_PRG) $(AM_PRG) $(AM_INFO) $(APPS_PRG) $(APPS64_PRG) $(CMD_PRGS) $(XD_PRG) $(TX_PRG) $(TBL_SN) $(BUILD)/gm.in64 $(MID_OUT) $(MID_DATA:%=data/midi/%.mid) $(MID_LONG:%=data/midi/%.mid) $(BUILD)/readme.pet $(HELP_PET) $(BUILD)/calc.pet $(CAL_PRGS:%=$(BUILD)/%.cal) $(BUILD)/totest-main.pet $(BUILD)/totest-cli.pet $(MAN_PET) $(BUILD)/hello.prg $(BUILD)/oops.prg $(BUILD)/tbuf.prg
DISK_FIRST = -write $(BUILD)/run64.prg run64
BOOT_PRG = $(BUILD)/run64.prg
# the disks' layout (2026-12-12, the user: "put .sn64 files in a folder",
# "found gm.in64. put it into music", the commands and shells "should go
# to bin folder", CLOCK and KEYS "are apps" and "can go into tools
# folder"): at the top Minibench, the lists, README and the apps
# (NAME.R64), Minibench's -APPS; then the groups, each after a separator
# (an empty DEL file, tools/dirsep.py): TEXTS, MUSIC (GM.IN64 and the
# MIDI files), SOUNDS (KLING's .SN64 tables), BIN (the shells and
# commands, xdos64), TOOLS (small utility apps), DEMOS and TESTS (.d81
# only). The last group ends with an empty separator (--------): files
# written later, at the directory's end, show at the top (the user,
# 2026-12-12). Display only: everything is loaded by its name as before.
# SYSTEM (2026-12-13, the user: "a folder (or fake folder) called system
# containing system stuff, so it doesn't clutter. separate "bin" folder for
# shell commands is fine as it is now"): Bench (UBENCH, BENCH, MB64), xdos64,
# FBLINE, CLI.APP, GM.IN64 and UI.SN64, all loaded by name; RUN64 stays
# the first file (LOAD"*", autostart, the C128's boot), hidden by Bench.
DISK_FILES = -write $(BUILD)/readme.pet "readme.txt,u" \
	    -write $(PRG) kling.r64 \
	    -write $(BUILD)/midiplay.prg midiplay.r64 \
	    -write $(BUILD)/klang.prg klang.r64 \
	    $(if $(DISK_TOOLS_TXED),,-write $(TX_PRG) txed64.r64) \
	    -write $(APPS_DISK) -apps
# the manual's texts: in TEXTS (the user: "make folder for text files",
# 2026-12-12; README.TXT and the .CHK lists stay at the top)
DISK_TEXTS = -write $(BUILD)/empty "----texts----,s" \
	    $(foreach m,$(MANUAL),-write $(BUILD)/man_$(m).pet "$(m).txt,s")
DISK_SOUNDS = -write $(BUILD)/empty "----sounds----,s" \
	    $(foreach t,$(filter-out ui,$(TABLES)),-write $(BUILD)/$(t).sn64 "$(t).sn64,u")
DISK_BIN = -write $(BUILD)/empty "----bin----,s" $(DISK_BIN_FILES)
# the C128 mode's (the .d81s only: KICK128 boots CLI128, or IMON128)
DISK_C128 = -write $(CLI128_PRG) cli128 -write $(PREFS128_PRG) prefs128 \
	    -write $(BUILD)/imon128.prg imon128 -write $(VI128_PRG) vi128
DISK_C128_DEPS = $(CLI128_PRG) $(PREFS128_PRG) $(BUILD)/imon128.prg $(VI128_PRG)
DISK_BIN_FILES = -write $(UM_PRG) imon \
	    -write $(AM_PRG) cli \
	    -write $(BUILD)/choose.prg choose \
	    -write $(BUILD)/info.prg info \
	    -write $(BUILD)/pip.prg pip \
	    $(if $(DISK_NO_DUP),,-write $(BUILD)/dup.prg dup) \
	    $(if $(DISK_NO_DUP),,-write $(BUILD)/screen.prg screen -write $(BUILD)/scrtest.prg scrtest) \
	    -write $(BUILD)/updatedb.prg updatedb
DISK_SYSTEM = -write $(BUILD)/empty "----system----,s" $(DISK_SYSTEM_FILES)
DISK_SYSTEM_FILES = -write $(MB_PRG_U) ubench \
	    $(if $(DISK_NO_BENCH),,-write $(MB_PRG) bench) \
	    $(if $(DISK_D81_BIN),-write $(MB_PRG_M) mb64) \
	    -write $(BUILD)/getinfo.prg getinfo \
	    -write $(XD_PRG) xdos64 \
	    -write $(AM_INFO) cli.app \
	    $(if $(FB_DEF),-write $(BUILD)/fbline.prg fbline) \
	    -write $(BUILD)/gm.in64 "gm.in64,u" \
	    -write $(BUILD)/ui.sn64 "ui.sn64,u"
DISK_MUSIC = -write $(BUILD)/empty "----music----,s"
# the .d64 (full) keeps the sound apps and the system (2026-12-11); the
# rest on the .d81 only: CHECKLIST, ISHOWSPEED, SYSINFO, MB64, all the
# MIDI files (the long ones too), ALARM CLOCK and KEYCAPS, the demos (BALLS with
# them since 2026-12-12) and the test programs
SEPS_D64_1 = ----texts---- ----sounds----   # no MUSIC: TOUR.MID off the .d64 since KLANG 0.21 (the user: "Yes, leave it off")
SEPS = ----texts---- ----help---- ----music---- ----sounds---- ----math---- ----bin---- ----tools---- ----demos---- ----tests---- ----system---- --------
# READ, SYSINFO and CALC in TOOLS since 2026-12-18 (the user's feedback
# on 0.73: "CALC GOES TO TOOLS", "SYSINFO GOES TO TOOLS", "READ GOES TO
# TOOLS"); still READ.R64 and so on by name (HELP, /?, Bench's texts)
DISK_D81_TOOLS = -write $(BUILD)/read.prg read.r64 \
	    -write $(BUILD)/calc.prg calc.r64
# PREFS and SYSINFO at the top of the disks (0.76, the user: "put prefs and
# sysinfo in topmost folder on disks"); READ in TOOLS ("put read in tools")
DISK_TOP = -write $(BUILD)/prefs.prg prefs.r64 -write $(BUILD)/sysinfo.prg sysinfo.r64
DISK_D81 = $(DISK_TOP) $(DISK_TEXTS) \
	    -write $(BUILD)/calc.pet "calc.md,s" \
	    $(DISK_HELP) \
	    $(DISK_MUSIC) \
	    $(DISK_MID) \
	    $(foreach m,$(SHOWCASE_2),-write $(BUILD)/$(m).mid "$(m).mid,u") \
	    $(foreach m,$(SHOWCASE_X),-write $(BUILD)/$(m).mid "$(m).mid,u") \
	    $(DISK_SOUNDS) \
	    -write $(BUILD)/empty "----math----,s" \
	    $(foreach c,$(CAL_PRGS),-write $(BUILD)/$(c).cal $(c).cal) \
	    $(DISK_BIN) $(DISK_C128) \
	    -write $(BUILD)/empty "----tools----,s" \
	    -write $(TX_PRG) txed64.r64 \
	    $(DISK_D81_TOOLS) \
	    -write $(BUILD)/checklist.prg checklist.r64 \
	    -write $(BUILD)/ishowspeed.prg ishowspeed.r64 \
	    -write $(BUILD)/alarmclock.prg alarmclock.r64 \
	    -write $(BUILD)/keycaps.prg keycaps.r64 \
	    -write $(BUILD)/palette.prg palette.r64 \
	    -write $(BUILD)/regex.prg regex.r64 \
	    -write $(BUILD)/network.prg network.r64 \
	    $(DISK_PROBE) \
	    -write $(BUILD)/empty "----demos----,s" \
	    -write $(BUILD)/puzzle.prg puzzle \
	    -write $(BUILD)/boxes.prg boxes \
	    -write $(BUILD)/uilab.prg uilab.r64 \
	    -write $(BUILD)/planets.prg planets \
	    -write $(BUILD)/lissajous.prg lissajous \
	    -write $(BUILD)/balls.prg balls \
	    -write $(BUILD)/raster.prg raster \
	    -write $(BUILD)/deepnote.prg deepnote.r64 \
	    -write $(BUILD)/empty "----tests----,s" \
	    -write $(BUILD)/hello.prg hello -write $(BUILD)/oops.prg oops \
	    -write $(BUILD)/tbuf.prg tbuf \
	    $(DISK_SYSTEM) \
	    -write $(BUILD)/empty "--------,s"

$(BUILD)/empty: | $(BUILD)
	: > $@

$(D81): DISK_D81_BIN = 1          # (MB64 in BIN: the .d81 only)
$(D81): APPS_DISK = $(APPS_PRG)
# TXED64, CHECKLIST and ISHOWSPEED in the .d81's TOOLS (2026-12-13, the
# user's feedback: "ISHOWSPEED, CHECKLIST GO TO TOOLS FOLDER", "TXED GOES
# INTO TOOLS"); the .d64 has no TOOLS: TXED64 stays at its top
$(D81): DISK_TOOLS_TXED = 1
$(D81): $(DISK_DEPS) $(DISK_C128_DEPS) $(BUILD)/empty tools/dirsep.py
	rm -f $@
	$(C1541) -format "$(VOLNAME)" d81 $@ $(BOOT_WRITE) $(DISK_FIRST) -write $(BUILD)/totest-main.pet "release.chk,u" $(DISK_FILES) $(DISK_D81) >/dev/null
	python3 tools/dirsep.py $@ $(SEPS)

# the CLI disk (2026-12-13, the user: "make another .d81 for primary use
# with CLI, but include GUI essentials and ubench"): RUN64 first, its boot
# sector's preferences saying CLI (tools/bootprefs.py; PREFS can change
# them), then READ, PREFS, CHECKLIST, SYSINFO and a -APPS of their own,
# the texts, BIN (the shells and commands), TESTS, and SYSTEM as on the
# main disks (UBENCH and BENCH, xdos64, CLI.APP, FBLINE, UI.SN64): no
# sound apps, music, demos or games
CLI_D81 = $(BUILD)/cli.d81
CLI_R64S = prefs sysinfo checklist   # at the top
CLI_APPS = read $(CLI_R64S)          # READ in TOOLS, still an app
$(BUILD)/bootcli.128: data/boot/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 2
$(BUILD)/appscli.prg: $(CLI_APPS:%=data/apps/%.r64.txt) $(CLI_APPS:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py Makefile | $(BUILD)
	python3 tools/apps.py $(BUILD)/appscli.txt $(foreach a,$(CLI_APPS),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/appscli.txt $@
$(CLI_D81): DISK_D81_BIN =
cli: $(CLI_D81)
$(CLI_D81): $(DISK_DEPS) $(DISK_C128_DEPS) $(BUILD)/bootcli.128 $(BUILD)/appscli.prg $(BUILD)/empty tools/dirsep.py
	rm -f $@
	$(C1541) -format "run64 cli,c1" d81 $@ -@ "b-a 8 1 0" -@ "b-a 8 1 1" \
	    -bwrite $(BUILD)/bootcli.128 1 0 -bwrite data/boot/autostart64.128 1 1 \
	    $(DISK_FIRST) -write $(BUILD)/readme.pet "readme.txt,u" \
	    -write $(BUILD)/totest-cli.pet "release.chk,u" \
	    $(foreach a,$(CLI_R64S),-write $(BUILD)/$(a).prg $(a).r64) \
	    -write $(BUILD)/appscli.prg -apps \
	    $(DISK_TEXTS) $(DISK_HELP) \
	    $(DISK_BIN) $(DISK_C128) \
	    -write $(BUILD)/empty "----tools----,s" -write $(BUILD)/read.prg read.r64 \
	    $(DISK_PROBE) \
	    -write $(BUILD)/empty "----tests----,s" \
	    -write $(BUILD)/hello.prg hello -write $(BUILD)/oops.prg oops \
	    -write $(BUILD)/tbuf.prg tbuf \
	    $(DISK_SYSTEM) -write $(BUILD)/empty "--------,s" >/dev/null
	python3 tools/dirsep.py $@ ----texts---- ----help---- ----bin---- ----tools---- ----tests---- ----system---- --------
U64_DISKS += $(CLI_D81)
# DRVPROBE (cmds/u64probe.s, common/drvprobe.inc: what a drive answers,
# for docs/INSTALL.md and docs/DISKUTIL.md) in TOOLS on the DEV disks only
# (make u64; the user, 2026-12-19: "so we have less tools"), until DISK
# UTILITY's DEV build has it as PROBE
DISK_PROBE = $(if $(filter 1,$(DEV)),-write $(BUILD)/u64probe.prg drvprobe)
$(D81) $(CLI_D81): $(DEV_INC)

# the MIDI test disk (docs/MIDI.md, The test disk; the user, 2026-12-12,
# and 2026-12-13: "perhaps you can make just 1 midi disk on .d81 and put
# everything there", "also add bench and view to the disk and start in
# bench"): MIDI files found on the web, data/midi/test (its README.md: the
# credits), the small ones and the large ones (up to the 20 KB of events
# MIDIPLAY holds). It starts as the main disks do: RUN64 first (LOAD"*",8,1
# and RUN, or the C128 boot block), which starts Bench (UBENCH); then the
# texts (README.TXT, CREDITS.TXT), MIDIPLAY and READ, a -APPS of its own
# (MIDIPLAY opens .MID, READ the texts); the files in four fake folders
# (tools/dirsep.py); UBENCH, GM.IN64 and FBLINE in SYSTEM
MIDI_D81 = $(BUILD)/midi.d81
# (2026-12-13, the user: "for bach pieces, try a selection of slightly
# less notorious pieces. a good mix of speedy and lively and more slow and
# sonically rich pieces. improve folk music selection as well": in BWV
# order, then data/midi's invent4 and the Art of Fugue's mirror fugue)
MID_TEST_BACH = cantata16 chorale trio528 trio529 omensch ichruf schmucke bourree partgigue fugue4 prelude6 fugue11 prelude15 presto sarabande gigue concerto1042 ricercar6 contra9
MID_TEST_FOLK = soldiersjoy redapplerag hornpipe johnnycock oldsimon lastrose halling bruralaat swedance krakowiak monferrina kappore
MID_TEST_ROM  = mountainking anitra troldtog troldhaugen american
# ELECTRO (2026-12-14, the user: "improve electro section of the midi
# disk. add some tracks in the spirit of jean michel jarre and kraftwerk"):
# our own new pieces first (MID_NEW, below), then the ones found, best on
# one SID first; AIRPORT left out (organ, piano and guitar, 16 notes at once)
MID_TEST_ELEC = quantum2 quantum3 empacotatron stranger elegy4096 funinfinite edenelectro rpgtitle elytra spacetune
# found ones arranged for one SID by tools/thin_midi.py (2026-12-18, the
# user: "also use tracks found on the internet"; the files as found in
# data/midi/test, the arrangement built)
MID_THIN = quantum3 stranger elegy4096 edenelectro
$(MID_THIN:%=$(BUILD)/%.mid): $(BUILD)/%.mid: data/midi/test/%.mid tools/thin_midi.py | $(BUILD)
	python3 tools/thin_midi.py $* $< $@
MID_TEST_W = $(foreach m,$(1),-write data/midi/test/$(m).mid "$(m).mid,u")
# our own electronic pieces, composed for run64 by tools/electro_midi.py
# (2026-12-13, the user: "also, try with some electro music for the music
# disk"), in a folder of their own, HOMEMADE: made for one SID
MID_TEST_ELECTRO = techno electro acid synthpop trance italo ambient
# the new ones, for ELECTRO: each with its own library, data/instruments/NAME.s
MID_NEW = nebula signalbox aurora telemetry assembly
MID_ELECTRO = $(MID_TEST_ELECTRO:%=$(BUILD)/%.mid) $(MID_NEW:%=$(BUILD)/%.mid)
$(MID_ELECTRO): $(BUILD)/%.mid: tools/electro_midi.py tools/showcase_midi.py | $(BUILD)
	python3 tools/electro_midi.py $* $@
# their own instruments (MIDIPLAY 0.25, docs/MIDI.md: NAME.IN64 beside
# NAME.MID, read in place of GM.IN64): variants of GM's sounds made for
# the piece by tools/piece_in64.py, beside the .MID on midi.d81
PIECE_IN64 = acid ambient empacotatron spacetune
IN64_U = ,u
# NAME.IN64 as MIDIPLAY looks for it: NAME cut to 11 letters
IN64_NAME = $(shell echo $(1) | cut -c1-11).in64
# a file of ELECTRO: ours from the build, with its library; the others as
# found, with theirs when piece_in64.py has one
ELEC_W = $(if $(filter $(1),$(MID_NEW)),-write $(BUILD)/$(1).mid "$(1).mid$(IN64_U)" -write $(BUILD)/$(1).in64 "$(1).in64$(IN64_U)",-write $(if $(filter $(1),$(MID_THIN)),$(BUILD),data/midi/test)/$(1).mid "$(1).mid$(IN64_U)" $(if $(filter $(1),$(PIECE_IN64)),-write $(BUILD)/$(1).in64 "$(call IN64_NAME,$(1))$(IN64_U)"))
$(PIECE_IN64:%=$(BUILD)/%.in64): $(BUILD)/%.in64: tools/piece_in64.py tools/instruments.py data/instruments/gm.s | $(BUILD)
	python3 tools/piece_in64.py $* data/instruments/gm.s $(BUILD)/$*.in64.s
	python3 tools/instruments.py $(BUILD)/$*.in64.s $@
MIDI_APPS = midiplay klang read prefs  # KLANG too (0.76, the user: "put klang on midi disk"); PREFS (0.78: "put prefs on midi disk")
MIDI_APPS_PRG = $(BUILD)/appsmidi.prg
# xdos64 too (2026-12-14, the user: "turn transition effects on in bench", "in default
# preferences, etc": the effects need xdos64 and an REU)
MIDI_SYSTEM = -write $(BUILD)/empty "----system----,s" -write $(MB_PRG_U) ubench \
	    -write $(XD_PRG) xdos64 \
	    -write $(BUILD)/gm.in64 "gm.in64,u" -write $(BUILD)/ui.sn64 "ui.sn64,u" \
	    $(if $(FB_DEF),-write $(BUILD)/fbline.prg fbline)
midi: $(MIDI_D81)
# every disk the build makes goes to the Ultimate (the user, 2026-12-13:
# "make u64 should upload all disks we build to u64"): a new disk is added
# to U64_DISKS where it is defined
U64_DISKS += $(D81) $(MIDI_D81)
$(BUILD)/midicredits.pet: data/midi/test/credits.txt tools/asc2pet.py | $(BUILD)
	tr A-Z a-z < $< > $(BUILD)/midicredits.txt
	python3 tools/asc2pet.py $(BUILD)/midicredits.txt $@
$(BUILD)/midireadme.pet: data/midi/test/readme.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
$(MIDI_APPS_PRG): $(MIDI_APPS:%=data/apps/%.r64.txt) $(MIDI_APPS:%=$(BUILD)/%.prg) tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appsmidi.txt $(foreach a,$(MIDI_APPS),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg)
	python3 tools/lines.py $(BUILD)/appsmidi.txt $@
$(MIDI_D81): Makefile $(BOOT) $(BUILD)/run64.prg $(MB_PRG_U) $(XD_PRG) $(BUILD)/midiplay.prg $(BUILD)/klang.prg $(BUILD)/read.prg $(BUILD)/prefs.prg $(BUILD)/fbline.prg $(MIDI_APPS_PRG) $(BUILD)/gm.in64 $(BUILD)/ui.sn64 $(BUILD)/midicredits.pet $(BUILD)/midireadme.pet $(BUILD)/empty tools/dirsep.py $(wildcard data/midi/test/*.mid) $(MID_DATA:%=data/midi/%.mid) $(MID_LONG:%=data/midi/%.mid) $(MID_ELECTRO) $(PIECE_IN64:%=$(BUILD)/%.in64) $(MID_NEW:%=$(BUILD)/%.in64) $(MID_THIN:%=$(BUILD)/%.mid)
	rm -f $@
	$(C1541) -format "run64 midi,mi" d81 $@ $(BOOT_WRITE) $(DISK_FIRST) \
	    -write $(BUILD)/midireadme.pet "readme.txt,u" \
	    -write $(BUILD)/midicredits.pet "credits.txt,s" \
	    -write $(BUILD)/midiplay.prg midiplay.r64 -write $(BUILD)/klang.prg klang.r64 \
	    -write $(BUILD)/prefs.prg prefs.r64 \
	    -write $(MIDI_APPS_PRG) -apps \
	    -write $(BUILD)/empty "----bach----,s" $(call MID_TEST_W,$(MID_TEST_BACH)) \
	    $(foreach m,$(MID_DATA) $(MID_LONG),-write data/midi/$(m).mid "$(m).mid,u") \
	    -write $(BUILD)/empty "----folk----,s" $(call MID_TEST_W,$(MID_TEST_FOLK)) \
	    -write $(BUILD)/empty "----romantic----,s" $(call MID_TEST_W,$(MID_TEST_ROM)) \
	    -write $(BUILD)/empty "----electro----,s" $(foreach m,$(MID_NEW) $(MID_TEST_ELEC),$(call ELEC_W,$(m))) \
	    -write $(BUILD)/empty "----homemade----,s" $(foreach m,$(MID_TEST_ELECTRO),-write $(BUILD)/$(m).mid "$(m).mid,u" $(if $(filter $(m),$(PIECE_IN64)),-write $(BUILD)/$(m).in64 "$(m).in64$(IN64_U)")) \
	    -write $(BUILD)/empty "----tools----,s" -write $(BUILD)/read.prg read.r64 \
	    $(MIDI_SYSTEM) \
	    -write $(BUILD)/empty "--------,s" >/dev/null
	python3 tools/dirsep.py $@ ----bach---- ----folk---- ----romantic---- ----electro---- ----homemade---- ----tools---- ----system---- --------

# the languages' disk (languages/, its README.md; the user, 2026-12-13:
# "when making a languages disk, add basic gui and cli environment of
# run64. shell, document viewer... so i can use it comfortably. nothing
# fancy"): build/languages.d81 starts as the MIDI disk does (BOOT64, the
# C128 boot block, then Bench); at the top the three languages' apps
# (languages/*.r64, built by their own scripts there), READ and a -APPS
# of their own (FORTRAN opens .FOR, COBOL .CBL, APL .APL, READ the
# manuals); TEXTS the manuals, a group per language (its sources and
# made programs, from languages/disk: languages/make_disks.py), BIN the
# shells and commands, SYSTEM Bench's files. COBOL's made GUESS and STARS
# are left off (FORTRAN's have the names); PEOPLE.DAT and PEOPLE.DBF are
# POLYSORT's and EDITDAT's input (SEQ, from make_disks.py). C128 the C128 mode's builds
# (the user, 2026-12-13: "start working on c128 versions of languages. no
# banking, just straight ports of c64 versions"; languages/README.md):
# fortran128 ..., with CLI128, PREFS128 and IMON128 to start them from
# (no -APPS entry: CLI128 runs them by name).
LANG_D81 = $(BUILD)/languages.d81
LANG_DIR = languages/disk
LANG_R64 = languages/fortran.r64 languages/cobol/cobol.r64 languages/apl/apl.r64
# BENCHMARKS (the user, 2026-12-13: "make more language demos. this time
# in a folder "benchmarks""): each in FORTRAN, COBOL, APL and BASIC V2
# (NAME.BAS, a PRG tokenized here), docs/LANGUAGES.md
LANG_BENCH = $(patsubst languages/benchmarks/%.bas,$(BUILD)/bench_%.prg,$(sort $(wildcard languages/benchmarks/*.bas)))
$(BUILD)/bench_%.prg: languages/benchmarks/%.bas | $(BUILD)
	$(PETCAT) -w2 -o $@ -- $<
LANG_128 = languages/fortran128.prg languages/cobol/cobol128.prg languages/apl/apl128.prg
LANG_APPS_PRG = $(BUILD)/appslang.prg
LANG_PRGS = $(sort $(wildcard $(LANG_DIR)/$(1)/*.prg))
LANG_SRC = $(foreach f,$(sort $(wildcard $(LANG_DIR)/$(1)/*.$(2))),-write $(f) "$(notdir $(f)),u")
LANG_PRG = $(foreach f,$(1),-write $(f) $(basename $(notdir $(f))))
LANG_COBOL_PRGS = $(filter-out $(addprefix $(LANG_DIR)/cobol/,$(notdir $(call LANG_PRGS,fortran))),$(call LANG_PRGS,cobol))
languages: $(LANG_D81)
# (no BIN folder: its programs are in SYSTEM; the user, 2026-12-13: "on
# languages disks, you can put bin stuff in system")
# make u64 uploads it too
U64_DISKS += $(LANG_D81)

# The three main disks (docs/ROADMAP.md, Three main disks; the user,
# 2026-12-18: "one for "plain" c64, a real c64 with 1541 ... minimalistic
# builds, small files. meant as a nice demo. d64", "one for "improved" c64
# ... d81. all supported features", "one for c128 ... containing c128
# stuff"; "disks meant for weaker systems should omit programs which won't
# run or make sense there"): the improved one is the main disk, $(D81).
#
# The plain disk, build/plain.d64 (run64-plain.d64 on the Ultimate): a
# stock C64 with a 1541 (an REU, a 1351, a joystick if there): no
# Ultimate, turbo, JiffyDOS, xdos64, 1581, CLI or C128 programs. Its
# programs are built again in build/plain (a make of its own: the apps
# without the feedback line, FEEDBACK=0, so no FBLINE; Bench as UBENCH,
# the name RUN64 starts, but small: no TURBO, effects, SCAN, BOOT or E,
# which need what the disk has not). Its boot sector's preferences:
# Bench, TURBO OFF, xdos64 not loaded (tools/bootprefs.py).
PLAIN_D64 = $(BUILD)/plain.d64
PLAIN_R64S = kling midiplay klang keycaps deepnote
PLAIN_DEMOS = boxes lissajous balls raster planets
PLAIN_MID = tour nocturne chain
PLAIN_SN = game arcade drums scifi
PLAIN_BENCH = -D MB_SMALL=1 -D MB_TURBO=0 -D MB_FX=0 -D MB_EDIT=0
.PHONY: plain plain-force
plain: $(PLAIN_D64)
ifdef PLAIN_SUB
# (in the make of build/plain: $(BUILD) is build/plain, the disk PLAIN_OUT)
$(BUILD)/appsplain.prg: $(PLAIN_R64S:%=data/apps/%.r64.txt) $(PLAIN_R64S:%=$(BUILD)/%.prg) tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appsplain.txt $(foreach a,$(PLAIN_R64S),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg)
	python3 tools/lines.py $(BUILD)/appsplain.txt $@
$(BUILD)/bootplain.128: data/boot/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 0 8
$(BUILD)/ubench.o: Makefile        # (UBENCH_DEFS)
$(PLAIN_OUT): Makefile $(BUILD)/bootplain.128 data/boot/autostart64.128 $(BUILD)/run64.prg $(MB_PRG_U) $(BUILD)/appsplain.prg \
	    $(PLAIN_R64S:%=$(BUILD)/%.prg) $(PLAIN_DEMOS:%=$(BUILD)/%.prg) $(PLAIN_MID:%=$(BUILD)/%.mid) \
	    $(TBL_SN) $(BUILD)/gm.in64 $(BUILD)/empty tools/dirsep.py
	rm -f $@
	$(C1541) -format "$(VOLNAME)" d64 $@ -@ "b-a 8 1 0" -@ "b-a 8 1 1" \
	    -bwrite $(BUILD)/bootplain.128 1 0 -bwrite data/boot/autostart64.128 1 1 \
	    $(DISK_FIRST) \
	    -write $(PRG) kling.r64 -write $(BUILD)/midiplay.prg midiplay.r64 \
	    -write $(BUILD)/klang.prg klang.r64 -write $(BUILD)/appsplain.prg -apps \
	    -write $(BUILD)/empty "----music----,s" $(foreach m,$(PLAIN_MID),-write $(BUILD)/$(m).mid "$(m).mid,u") \
	    -write $(BUILD)/empty "----sounds----,s" $(foreach t,$(PLAIN_SN),-write $(BUILD)/$(t).sn64 "$(t).sn64,u") \
	    -write $(BUILD)/empty "----demos----,s" $(foreach d,$(PLAIN_DEMOS),-write $(BUILD)/$(d).prg $(d)) \
	    -write $(BUILD)/deepnote.prg deepnote.r64 -write $(BUILD)/keycaps.prg keycaps.r64 \
	    -write $(BUILD)/empty "----system----,s" -write $(MB_PRG_U) ubench \
	    -write $(BUILD)/gm.in64 "gm.in64,u" -write $(BUILD)/ui.sn64 "ui.sn64,u" \
	    -write $(BUILD)/empty "--------,s" >/dev/null
	python3 tools/dirsep.py $@ ----music---- ----sounds---- ----demos---- ----system---- --------
	@$(C1541) -attach $@ -list 2>/dev/null | grep "blocks free"
else
$(PLAIN_D64): plain-force
	+$(MAKE) PLAIN_SUB=1 BUILD=$(BUILD)/plain FEEDBACK=0 MP_VIS=0 UBENCH_DEFS="$(PLAIN_BENCH)" PLAIN_OUT=$@ $@
endif
U64_DISKS += $(PLAIN_D64)

# The C128 disk, build/c128.d81 (run64-c128.d81): C128 mode's programs.
# run64's boot sector as on the main disk, which loads the first file and
# RUNs it in C128 mode: here CLI128 (on the main disk RUN64, which goes on
# into C64 mode); then PREFS128, IMON128, VI128 and the languages' C128
# builds; CLI.APP (its DIR, TYPE ...); the help pages CLI128 types (HELP NAME: NAME.MD) and the
# languages' manuals; each language's sources and the benchmarks; the
# BASIC tests that run under BASIC 7 (not TBUF: the 128's tape buffer).
# No C64 programs (on the main disk: a C128 boots it into C64 mode).
C128_D81 = $(BUILD)/c128.d81
C128_HELP = help cli128 cli commands imon vi128
$(C128_D81): Makefile $(BUILD)/bootbench.128 data/boot/autostart64.128 $(DISK_C128_DEPS) $(AM_INFO) $(LANG_128) $(LANG_BENCH) $(C128_HELP:%=$(BUILD)/help_%.pet) $(BUILD)/read128.pet $(BUILD)/hello.prg $(BUILD)/oops.prg $(BUILD)/empty tools/dirsep.py $(wildcard $(LANG_DIR)/*.md $(LANG_DIR)/*/*)
	rm -f $@
	$(C1541) -format "run64 c128,c8" d81 $@ $(BOOT_WRITE) \
	    -write $(CLI128_PRG) cli128 -write $(BUILD)/read128.pet "readme.txt,s" \
	    -write $(PREFS128_PRG) prefs128 -write $(BUILD)/imon128.prg imon128 -write $(VI128_PRG) vi128 \
	    -write $(AM_INFO) cli.app $(foreach f,$(LANG_128),-write $(f) $(basename $(notdir $(f)))) \
	    -write $(BUILD)/empty "----help----,s" $(foreach h,$(C128_HELP),-write $(BUILD)/help_$(h).pet "$(h).md,s") \
	    $(foreach l,fortran cobol apl,-write $(LANG_DIR)/$(l).md "$(l).md,s") \
	    -write $(BUILD)/empty "----fortran----,s" $(call LANG_SRC,fortran,for) \
	    -write $(BUILD)/empty "----cobol----,s" $(call LANG_SRC,cobol,cbl) -write $(LANG_DIR)/cobol/people.dat "people.dat,s" -write $(LANG_DIR)/cobol/people.dbf "people.dbf,s" \
	    -write $(BUILD)/empty "----apl----,s" $(call LANG_SRC,apl,apl) \
	    -write $(BUILD)/empty "---benchmarks---,s" $(call LANG_SRC,benchmarks,for) $(call LANG_SRC,benchmarks,cbl) \
	    $(call LANG_SRC,benchmarks,apl) $(foreach f,$(LANG_BENCH),-write $(f) $(patsubst bench_%,%.bas,$(basename $(notdir $(f))))) \
	    -write $(BUILD)/empty "----tests----,s" -write $(BUILD)/hello.prg hello -write $(BUILD)/oops.prg oops \
	    -write $(BUILD)/empty "--------,s" >/dev/null
	python3 tools/dirsep.py $@ ----help---- ----fortran---- ----cobol---- ----apl---- ---benchmarks--- ----tests---- --------
	@$(C1541) -attach $@ -list 2>/dev/null | grep "blocks free"
$(BUILD)/read128.pet: data/examples/readme128.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
U64_DISKS += $(C128_D81)
all: $(PLAIN_D64) $(C128_D81)

# (after every U64_DISKS +=: a rule's prerequisites are read where it stands)
# and KICK64's .crt to the Ultimate's cartridges, /flash/carts (U64_CRT_DIR),
# where its menu's Cartridge setting lists it
# The disks are named run64-... there (tools/u64name.py; the user,
# 2026-12-13: "disk images to run64 folder on u64. and call them
# run64-something": run64-main.d81, run64-main.d64, run64-midi.d81,
# run64-cli.d81, run64-languages.d81; kick64.crt keeps its name).
# Everything goes to its own folder on the Ultimate, /SD/RUN64 (U64_DIR;
# made if missing; the user, 2026-12-13: "modify makefile to upload stuff
# to a special folder on u64, run64"), beside RESULTS; the .crt also to
# /flash/carts, where the Ultimate's cartridge list looks
U64_DIR ?= /SD/RUN64
U64_CRT_DIR ?= /flash/carts
# each disk's .cfg beside it, the same name (run64-main.cfg; the user,
# 2026-12-18: "add a .cfg file for the u64 used to start run64 disks"):
# the Ultimate's Run Disk applies it (firmware 3.15 and later): the REU,
# the mouse's wheel, the turbo registers, the command interface; one table
# in tools/u64cfg.py, docs/DEVICES.md (The U64's .cfg)
U64_CFG_DIR = $(BUILD)/u64cfg
U64_CFG = $(U64_CFG_DIR)/$(basename $(shell python3 tools/u64name.py $(1))).cfg
U64_CFGS = $(foreach d,$(filter-out $(C128_D81),$(U64_DISKS)),$(call U64_CFG,$(d)))   # (none for the C128 disk: the U64 is a C64)
$(U64_CFG_DIR)/%.cfg: tools/u64cfg.py | $(BUILD)
	mkdir -p $(U64_CFG_DIR)
	python3 tools/u64cfg.py $* $@
u64cfg: $(U64_CFGS)
u64: $(U64_DISKS) $(KICK64_CRT) $(U64_CFGS)
	for d in $(U64_DISKS) $(KICK64_CRT); do python3 tools/u64run.py --ftp-only --ftp-dir $(U64_DIR) --ftp-name "$$(python3 tools/u64name.py $$d)" $$d || exit 1; done
	for c in $(U64_CFGS); do python3 tools/u64run.py --ftp-only --ftp-dir $(U64_DIR) $$c || exit 1; done
	python3 tools/u64run.py --ftp-only --ftp-dir $(U64_CRT_DIR) $(KICK64_CRT)
$(LANG_APPS_PRG): Makefile $(LANG_R64) data/apps/read.r64.txt $(BUILD)/read.prg data/apps/checklist.r64.txt $(BUILD)/checklist.prg data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appslang.txt $(LANG_R64) data/apps/read.r64.txt:$(BUILD)/read.prg data/apps/checklist.r64.txt:$(BUILD)/checklist.prg data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/appslang.txt $@
$(LANG_D81): Makefile $(BOOT) $(BOOT_PRG) $(MB_PRG_U) $(MB_PRG) $(MB_PRG_M) $(XD_PRG) $(UM_PRG) $(AM_PRG) $(AM_INFO) $(BUILD)/read.prg $(BUILD)/checklist.prg $(BUILD)/totest-languages.pet $(BUILD)/choose.prg $(BUILD)/info.prg $(BUILD)/updatedb.prg $(BUILD)/fbline.prg $(LANG_R64) $(LANG_128) $(LANG_BENCH) $(DISK_C128_DEPS) $(LANG_APPS_PRG) $(BUILD)/empty tools/dirsep.py $(wildcard $(LANG_DIR)/*.md $(LANG_DIR)/*/*)
	rm -f $@
	$(C1541) -format "run64 languages,la" d81 $@ $(BOOT_WRITE) $(DISK_FIRST) \
	    -write $(BUILD)/totest-languages.pet "release.chk,u" \
	    -write languages/fortran.r64 fortran.r64 -write languages/cobol/cobol.r64 cobol.r64 \
	    -write languages/apl/apl.r64 apl.r64 \
	    -write $(BUILD)/checklist.prg checklist.r64 -write $(LANG_APPS_PRG) -apps \
	    -write $(BUILD)/empty "----texts----,s" $(foreach l,fortran cobol apl,-write $(LANG_DIR)/$(l).md "$(l).md,s") \
	    -write $(BUILD)/empty "----fortran----,s" $(call LANG_SRC,fortran,for) $(call LANG_PRG,$(call LANG_PRGS,fortran)) \
	    -write $(BUILD)/empty "----cobol----,s" $(call LANG_SRC,cobol,cbl) $(call LANG_PRG,$(LANG_COBOL_PRGS)) \
	    -write $(LANG_DIR)/cobol/people.dat "people.dat,s" -write $(LANG_DIR)/cobol/people.dbf "people.dbf,s" \
	    -write $(BUILD)/empty "----apl----,s" $(call LANG_SRC,apl,apl) $(call LANG_PRG,$(call LANG_PRGS,apl)) \
	    -write $(BUILD)/empty "---benchmarks---,s" $(call LANG_SRC,benchmarks,for) $(call LANG_SRC,benchmarks,cbl) \
	    $(call LANG_SRC,benchmarks,apl) $(foreach f,$(LANG_BENCH),-write $(f) $(patsubst bench_%,%.bas,$(basename $(notdir $(f))))) \
	    -write $(BUILD)/empty "----c128----,s" $(foreach f,$(LANG_128),-write $(f) $(basename $(notdir $(f)))) $(DISK_C128) \
	    -write $(BUILD)/empty "----tools----,s" -write $(BUILD)/read.prg read.r64 \
	    -write $(BUILD)/empty "----system----,s" $(DISK_BIN_FILES) -write $(MB_PRG_U) ubench -write $(MB_PRG) bench \
	    -write $(MB_PRG_M) mb64 -write $(XD_PRG) xdos64 -write $(AM_INFO) cli.app \
	    $(if $(FB_DEF),-write $(BUILD)/fbline.prg fbline) \
	    -write $(BUILD)/empty "--------,s" >/dev/null
	python3 tools/dirsep.py $@ ----texts---- ----fortran---- ----cobol---- ----apl---- ---benchmarks--- ----c128---- ----tools---- ----system---- --------

prebuilt: $(PRG)
	mkdir -p prebuilt
	cp $(PRG) prebuilt/kling.prg

run: $(PRG)
	$(X64) -pal -autostart $(PRG)

run-ntsc: $(PRG)
	$(X64) -ntsc -autostart $(PRG)

run-mb: $(D81)
	$(X64) -pal -drive8type 1581 -autostart $(D81)

clean:
	rm -rf $(BUILD)
