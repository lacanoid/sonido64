# run64 build (KLING, Minibench and the rest). Needs the cc65 suite (ca65, ld65) and
# c1541 (VICE).
# `make` alone lists what can be made (HELP, below); `make all` builds
# every program and the disks. More: docs/BUILD.md

.DEFAULT_GOAL := help
define HELP

run64 $(RELEASE): what can be made

  Options
    make config       choose them in a menu (the theme, the Ultimate's address ...)

  Build
    make all          every program and the main disks
    make d81          the main disk only: build/sonido64.d81
    make midi         the MIDI disk: MIDIPLAY and songs
    make lessons      the music lessons' disk
    make languages    lang1: FORTRAN, COBOL, XBASE, CBASIC;  lang2: APL, ALJABR, FORTH, SNOBOL, PROLOG, MASM64
    make cli          the command line's disk
    make diag         the diagnostics disk: the test lists, measuring, tests
    make c128         the C128's disk
    make plain        a .d64 for a plain C64 with a 1541
    make cart         KICK64, the boot cartridge;  make kick128: the C128's
    make clean        build/ emptied (your reports in build/results stay)

  Ultimate 64 (its address: make config, or U64_HOST=192.168.x.y in front)
    make release      pull, clean, build, upload, then wait for reports
    make u64          every disk built and uploaded;  make u64-d81: the main one
    make u64-install  all of run64 installed there: languages, songs, lessons too
    make u64-run      the main disk uploaded, mounted and run
    make u64get       fetch your reports once;  make u64watch: as they come
    make netspeed     the computer's half of NETSPEED, the network test
    make netspeed-run the test started on the U64 too (resets it), its report fetched

  Try it in VICE
    make run-mb       the main disk
    make run          KLING, PAL;  make run-ntsc: NTSC

  For developers
    make prebuilt     KLING's program copied to prebuilt/
    make sizes        docs/SIZES.md made again;  screenshots: docs/SCREENSHOTS.md's pictures, in VICE
    make docindex     docs/FIGURES.md, docs/ROM.md, the README's changelog;  diagrams, glyphs: pictures
    make syscheck     the ROM names checked
    make regextest    the regular expressions' tests

  Faster, four jobs at once: make -j4 all

endef

# the options chosen in `make config` (tools/config.py): NAME ?= VALUE, so
# what is given to make or in the environment wins
-include config.mk
config:
	@python3 tools/config.py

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
CFG     = apps/kling/kling.cfg
SRCS    = apps/kling/main.s apps/kling/sound.s apps/kling/sound_env.s
OBJS    = $(SRCS:apps/kling/%.s=$(BUILD)/%.o)
INCS    = $(wildcard apps/kling/*.inc common/*.inc)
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
R64S    = midiplay kling klang read txed64 checklist ishowspeed uilab sysinfo alarmclock keycaps prefs calc regex deepnote palette netutil diskutil tasks cards orgel harmonix drum installer desk fly languages
# (on the diagnostics disk only, so not in the main disk's -APPS, -ICONS)
DIAG_ONLY = uilab regex checklist ishowspeed
R64_INCS = $(R64S:%=$(BUILD)/%.r64.inc)
APPS_PRG = $(BUILD)/apps.prg
# the .d64's: the apps on it only (READ is on the .d81 only: its texts
# open in TXED64 there, Minibench's built-in rule for SEQ and USR files;
# no PREFS, so Bench's F7 runs UPDATEDB there, mb/apps.inc)
APPS64_PRG = $(BUILD)/apps64.prg
R64S_D64 = midiplay kling klang txed64
all: $(APPS64_PRG)   # (on no disk since the .d64 was dropped; still made)

# small commands (cmds/): CHOOSE, the file chooser example
# OLD_TOOLS=1: the test tools no longer needed too (U64PROBE, ULTSPEED), on
# the diagnostics disk
OLD_TOOLS ?= 0
CMD_PRGS = $(BUILD)/choose.prg $(BUILD)/info.prg $(BUILD)/alarmclock.prg $(BUILD)/boxes.prg $(BUILD)/uilab.prg $(BUILD)/planets.prg $(BUILD)/lissajous.prg $(BUILD)/balls.prg $(BUILD)/keycaps.prg $(BUILD)/puzzle.prg $(BUILD)/midiplay.prg $(BUILD)/klang.prg $(BUILD)/checklist.prg $(BUILD)/read.prg $(BUILD)/ishowspeed.prg $(BUILD)/sysinfo.prg $(BUILD)/fbline.prg $(BUILD)/raster.prg $(BUILD)/run64.prg $(BUILD)/prefs.prg $(BUILD)/calc.prg $(BUILD)/updatedb.prg $(BUILD)/getinfo.prg $(BUILD)/pip.prg $(BUILD)/dup.prg $(BUILD)/regex.prg $(BUILD)/screen.prg $(BUILD)/scrtest.prg $(BUILD)/deepnote.prg $(BUILD)/palette.prg $(BUILD)/netutil.prg $(if $(filter 1,$(OLD_TOOLS)),$(BUILD)/u64probe.prg $(BUILD)/ultspeed.prg) $(BUILD)/netspeed.prg $(BUILD)/clip.prg $(BUILD)/assign.prg $(BUILD)/alias.prg $(BUILD)/boot.prg $(BUILD)/mount.prg $(BUILD)/patch64.prg $(BUILD)/cedit.prg $(BUILD)/diskutil.prg $(BUILD)/tasks.prg $(BUILD)/cards.prg $(BUILD)/orgel.prg $(BUILD)/harmonix.prg $(BUILD)/drum.prg $(BUILD)/home64.prg $(BUILD)/installer.prg $(BUILD)/desk.prg $(BUILD)/fly.prg $(BUILD)/languages.prg

# xdos64, the core for a start (xdos/)
XD_PRG = $(BUILD)/xdos64.prg
XD_PRGS = $(XD_PRG) $(BUILD)/xdos64o.prg $(BUILD)/xdos64s.prg

# txed64, the text and BASIC editor (apps/txed64/)
TX_PRG = $(BUILD)/txed64.prg

.PHONY: netfake netspeed netspeed-run nettest clitest regextest kick64 kick128 cart c128 docindex all d81 midi lessons languages release plain  prebuilt run run-ntsc run-mb clean syscheck sizes glyphs screenshots u64 u64cfg diagrams u64get u64watch vi128test

.PHONY: help config cli diag u64-d81 u64-run u64-install
help:
	$(info $(HELP))
	@:

all: syscheck docindex $(KICK64_CRT) $(KICK128_CRT) $(CLI128_PRG) $(PREFS128_PRG) $(VI128_PRG) $(PRG) $(MB_PRG) $(MB_PRG_M) $(MB_PRG_U) $(UM_PRG) $(AM_PRG) $(CMD_PRGS) $(XD_PRGS) $(TX_PRG) $(D81)

# the regular expression engine's tests (common/regex.inc, docs/REGEX.md):
# the cases against Python's re, in a 6502 simulator (tools/regex_test.py;
# --vice for VICE)
regextest:
	python3 tools/regex_test.py

# NETSPEED's half on this computer (docs/WWW64.md#netspeed); its test
netspeed:
	@python3 tools/netspeed.py
netspeed-run: $(BUILD)/netspeed.prg
	$(U64_NEEDS_HOST)
	$(U64_NEEDS_TESTS)
	@python3 tools/netspeed.py --run $(BUILD)/netspeed.prg
	@sleep 5
	@$(MAKE) --no-print-directory u64get
# the command line's parser, in VICE (tools/clitest.py): two at a time
CT = python3 tools/clitest.py "$(X64)"
clitest: all
	$(CT) cli $(BUILD)/cli.prg 1/2 & p=$$!; $(CT) cli $(BUILD)/cli.prg 2/2; r=$$?; wait $$p && exit $$r
	$(CT) c $(BUILD)/cli.prg 1/2 & p=$$!; $(CT) c $(BUILD)/cli.prg 2/2; r=$$?; wait $$p && exit $$r
	$(CT) imon $(BUILD)/imon.prg & p=$$!; $(CT) cli128 $(BUILD)/cli128.prg; r=$$?; wait $$p && exit $$r

nettest: $(BUILD)/netspeed.prg $(BUILD)/ishowspeed.prg $(BUILD)/mount.prg
	python3 tools/netspeed_test.py
	python3 tools/ishowspeed_test.py
	python3 tools/mount_test.py

# VI128's patterns against Python's re, each of the three sizes (docs/VI128.md)
vi128test:
	for v in 0 1 2; do \
	  $(AS) -I c128 -I apps/vi128 -I common -I $(BUILD) -D C128=1 -D VI_RX=$$v -g -o $(BUILD)/vit$$v.o apps/vi128/vi128.s && \
	  $(LD) -C apps/vi128/vi128.cfg -Ln $(BUILD)/vit$$v.lbl -o $(BUILD)/vit$$v.prg $(BUILD)/vit$$v.o && \
	  python3 tools/vi128_test.py $(BUILD)/vit$$v.prg $(BUILD)/vit$$v.lbl $$v || exit 1; done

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
U64_NEEDS_HOST = @test -n "$$U64_HOST" || { echo "the Ultimate's address is not set: make config, or U64_HOST=192.168.x.y make $@"; exit 1; }
U64_NEEDS_TESTS = @test "$$U64_TESTS" = 1 || { echo "tests on the U64 are switched off: make config, Tests started from here (they reset the C64)"; exit 1; }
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
	$(MAKE) DEV=$(DEV) all
	$(MAKE) DEV=$(DEV) u64
	$(MAKE) u64watch

# the documentation's diagrams (SVG): docs/img/diagrams/
diagrams:
	python3 tools/diagrams.py docs/img/diagrams

sizes: all
	python3 tools/sizes.py

# docs/SCREENSHOTS.md and its pictures, taken in VICE (tools/screenshots.py);
# SHOTS="orgel drum": those alone
screenshots: all lessons cli diag midi languages c128 cart
	python3 -u tools/screenshots.py $(SHOTS)

glyphs:
	python3 tools/glyphs.py

# docs/FIGURES.md: the docs' figures and tables, listed (tools/docindex.py);
# docs/ROM.md: the ROM routines each program uses, their zero page
# (tools/romuse.py, from common/rom.inc)
docindex:
	python3 tools/docindex.py docs docs/FIGURES.md
	python3 tools/changelog.py
	python3 tools/romuse.py common/rom.inc docs/ROM.md $(SYS_SRCS) \
	    $(wildcard languages/*.asm languages/*/*.asm)

SYS_SRCS = $(filter-out common/rom.inc common/sys.inc, $(wildcard boot/autostart64.s apps/vdc64/*.s apps/vdc64/*.inc apps/kling/*.s apps/kling/*.inc mb/*.s mb/*.inc imon/*.s imon/*.inc cmds/*.s cmds/*.inc xdos/*.s apps/txed64/*.s cart/*.s common/*.inc))
syscheck:
	@python3 tools/syscheck.py common/rom.inc common/sys.inc $(SYS_SRCS)
	@python3 tools/layouts.py --check cmds/orgellay.inc
	@python3 tools/syscheck.py --subset common/rom.inc $(filter-out %/build.asm %/build128.asm,$(wildcard languages/*.asm languages/*/*.asm))

$(BUILD):
	mkdir -p $@

$(BUILD)/%.o: apps/kling/%.s $(INCS) $(FONTS) | $(BUILD)
	$(AS) -I apps/kling -I common -I $(BUILD) --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/$*.lst $<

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
UTC_INC := $(shell python3 tools/setdef.py $(BUILD)/utcoff.inc UTC_OFFSET_SET "$(UTC_OFFSET)")
$(BUILD)/planets.o: $(UTC_INC)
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
# MP_VIS: MIDIPLAY's visualizers (G, GFX: BARS, ROLL, SPARKS) and the staff,
# 1 (the default) or 0: none, smaller (the plain disk's; docs/MIDI.md)
MP_VIS ?= 1
MPV_INC := $(shell python3 tools/setdef.py $(BUILD)/mpvis.inc MP_VIS "$(MP_VIS)")
$(BUILD)/midiplay.o: $(MPV_INC)
$(BUILD)/midiplay.o: AS += -D MP_VIS=$(MP_VIS)
$(BUILD)/midiplay.prg: $(MPV_INC)
$(BUILD)/midiplay.prg: LD += $(if $(filter 0,$(MP_VIS)),-D MP_STAFF=0 -D MP_VARS=24320 -D MP_MBUF=26624)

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
# bank (cart/kick64d.s; the .crt 24 KB), xdos64 at RESTORE; 0 (the
# default): none of it. What goes to the user's own Ultimate (make u64,
# make release) is DEV=1 unless DEV is given (2026-12-18, the user: "fix
# the makefile so you get crash reports"): RUN64 then sends the dump to
# /SD/RUN64/RESULTS and make u64get / u64watch fetch it and run dumpview;
# the files sent as a release (plain make) stay DEV=0
ifneq ($(filter u64 u64-install release,$(MAKECMDGOALS)),)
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

# KICK64, the boot cartridge (docs/CARTRIDGE.md): two banks of 8 KB at $8000, a Magic
# Desk (.crt type 19) that switches itself off; tools/crt.py writes the .crt
kick64 cart: $(KICK64_CRT)
$(BUILD)/kick64.o: cart/kick64.s $(wildcard cart/*.inc common/*.inc) $(BUILD)/release.inc $(BUILD)/builddate.inc | $(BUILD)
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
$(BUILD)/kick64c128.o: cart/kick64.s c128/sys.inc $(wildcard cart/*.inc common/*.inc) $(BUILD)/release.inc $(BUILD)/builddate.inc | $(BUILD)
	$(AS) -I c128 -I cart -I common -I $(BUILD) -D C128=1 -g -o $@ -l $(BUILD)/kick64c128.lst $<
$(BUILD)/kick128.bin: $(BUILD)/kick128.o $(BUILD)/kick64c128.o cart/kick128.cfg
	$(LD) -C cart/kick128.cfg -m $(BUILD)/kick128.map -Ln $(BUILD)/kick128.lbl -o $@ $(BUILD)/kick128.o $(BUILD)/kick64c128.o
$(KICK128_CRT): $(BUILD)/kick128.bin tools/crt.py
	python3 tools/crt.py $< $@ KICK128 c128

# C128 mode (docs/C128.md): imon with the 128's names (c128/sys.inc
# first on the include path), IMON128; make c128 also the C128 disk,
# build/c128.d81 (below, after the languages' disk)
c128: $(BUILD)/imon128.prg $(BUILD)/c128.d81
C128_INCS = $(patsubst %,$(BUILD)/%.r64.inc,cli128 imon128 prefs128 vi128)
$(C128_INCS): $(BUILD)/%.r64.inc: data/apps/%.r64.txt tools/lines.py | $(BUILD)
	python3 tools/lines.py --rem $< $@
$(BUILD)/cli128.o $(BUILD)/imon128.o $(BUILD)/prefs128.o $(BUILD)/vi128.o: $(C128_INCS)
$(BUILD)/imon128.o: imon/imon.s $(UM_INCS) c128/sys.inc | $(BUILD)
	$(AS) -I c128 -I imon -I common -I $(BUILD) -D C128=1 -g -o $@ -l $(BUILD)/imon128.lst $<
$(BUILD)/imon128.prg: $(BUILD)/imon128.o c128/imon.cfg
	$(LD) -C c128/imon.cfg -m $(BUILD)/imon128.map -Ln $(BUILD)/imon128.lbl -o $@ $<
# PREFS128: PREFS in C128 mode (text only, the tiny preferences)
PREFS128_PRG = $(BUILD)/prefs128.prg
$(BUILD)/prefs128.o: c128/prefs128.s c128/sys.inc common/prefs.inc common/proginfo.inc | $(BUILD)
	$(AS) -I c128 -I common -I $(BUILD) -D C128=1 -g -o $@ -l $(BUILD)/prefs128.lst $<
$(PREFS128_PRG): $(BUILD)/prefs128.o c128/prefs128.cfg
	$(LD) -C c128/prefs128.cfg -m $(BUILD)/prefs128.map -Ln $(BUILD)/prefs128.lbl -o $@ $<
# VI128: a small vi for C128 mode, 80 columns (docs/VI128.md)
VI128_PRG = $(BUILD)/vi128.prg
# VI128_SEARCH: its patterns: 0 text only, 1 a small matcher, 2 REGEX's engine
VI128_SEARCH ?= 1
VI_INC := $(shell python3 tools/setdef.py $(BUILD)/viset.inc VI_RX "$(VI128_SEARCH)")
$(BUILD)/vi128.o: apps/vi128/vi128.s apps/vi128/match.inc common/regex.inc apps/vi128/version.inc c128/sys.inc common/proginfo.inc $(VI_INC) | $(BUILD)
	$(AS) -I c128 -I apps/vi128 -I common -I $(BUILD) -D C128=1 -D VI_RX=$(VI128_SEARCH) -g -o $@ -l $(BUILD)/vi128.lst $<
$(VI128_PRG): $(BUILD)/vi128.o apps/vi128/vi128.cfg
	$(LD) -C apps/vi128/vi128.cfg -m $(BUILD)/vi128.map -Ln $(BUILD)/vi128.lbl -o $@ $<
# CLI128: CLI in C128 mode (imon.s with CLI and C128; no xdos64 part)
CLI128_PRG = $(BUILD)/cli128.prg
$(BUILD)/cli128.o: imon/imon.s $(UM_INCS) c128/sys.inc c128/help128.inc c128/go64.inc $(BUILD)/autostart64.128 $(BUILD)/amon_info.inc | $(BUILD)
	$(AS) -I c128 -I imon -I common -I $(BUILD) --bin-include-dir $(BUILD) -D AMON=1 -D C128=1 -g -o $@ -l $(BUILD)/cli128.lst $<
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
$(foreach a,midiplay klang read checklist ishowspeed uilab sysinfo alarmclock keycaps prefs calc regex deepnote palette netutil diskutil tasks cards orgel harmonix drum installer desk fly languages,$(eval $(BUILD)/$(a).o: $(BUILD)/$(a).r64.inc))

# DESK's icons (docs/DESK.md; tools/icons.py): -ICONS, each program's (its
# resource lines, or data/icons), and -DESK, the desk as it comes
ICON_SRC = $(filter-out data/apps/kling.r64.txt data/apps/midiplay.r64.txt $(DIAG_ONLY:%=data/apps/%.r64.txt) data/apps/desk.r64.txt data/apps/fly.r64.txt,$(R64S:%=data/apps/%.r64.txt)) $(wildcard data/icons/*.r64.txt)
$(BUILD)/icons.prg: $(ICON_SRC) tools/icons.py tools/lines.py | $(BUILD)
	python3 tools/icons.py --icons $(BUILD)/icons.txt $(ICON_SRC)
	python3 tools/lines.py $(BUILD)/icons.txt $@
$(BUILD)/desk0.prg: data/icons/desk.txt $(ICON_SRC) tools/icons.py tools/lines.py | $(BUILD)
	python3 tools/icons.py --desk $(BUILD)/desk0.txt data/icons/desk.txt $(ICON_SRC)
	python3 tools/lines.py $(BUILD)/desk0.txt $@
$(BUILD)/desk_gen.inc: data/icons/program.r64.txt tools/lines.py | $(BUILD)
	python3 tools/lines.py $< $@ gen_prog %
$(BUILD)/desk.o $(BUILD)/fly.o: $(BUILD)/desk_gen.inc
# FLY, DESK with groups, a trial (docs/DESK.md): its desk
$(BUILD)/fly0.prg: data/icons/fly.txt $(ICON_SRC) tools/icons.py tools/lines.py | $(BUILD)
	python3 tools/icons.py --desk $(BUILD)/fly0.txt data/icons/fly.txt $(ICON_SRC)
	python3 tools/lines.py $(BUILD)/fly0.txt $@

# (each app's letters read from its built program: prog_info's line 20)
$(APPS_PRG): $(R64S:%=data/apps/%.r64.txt) $(R64S:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/apps.txt $(foreach a,$(filter-out $(DIAG_ONLY),$(R64S)),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/apps.txt $@
$(APPS64_PRG): $(R64S:%=data/apps/%.r64.txt) $(R64S:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/apps64.txt $(foreach a,$(R64S_D64),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/apps64.txt $@

$(BUILD)/amon.o: imon/imon.s $(UM_INCS) $(BUILD)/amon_info.inc $(BUILD)/xdosemb.bin | $(BUILD)
	$(AS) -I imon -I common -I $(BUILD) --bin-include-dir $(BUILD) -D AMON=1 -g -o $@ -l $(BUILD)/amon.lst $<

$(AM_PRG): $(BUILD)/amon.o imon/amon.cfg
	$(LD) -C imon/amon.cfg -m $(BUILD)/amon.map -Ln $(BUILD)/amon.lbl -o $@ $(BUILD)/amon.o

# txed64: the editor (copies itself to $8400; the text is BASIC's program)
$(BUILD)/txed64.o: apps/txed64/txed64.s apps/txed64/version.inc $(wildcard common/*.inc) $(TITLE_INC) | $(BUILD)
	$(AS) -I apps/txed64 -I common -I $(BUILD) $(TITLE_DEF) -g -o $@ -l $(BUILD)/txed64.lst $<

$(TX_PRG): $(BUILD)/txed64.o apps/txed64/txed64.cfg
	$(LD) -C apps/txed64/txed64.cfg -m $(BUILD)/txed64.map -Ln $(BUILD)/txed64.lbl -o $@ $<

# xdos64: the core, for a start (the nucleus at $CF00)
# XDOS_REU: the REU's default partitions (docs/XDOS.md, The REU), e.g.
# make XDOS_REU="XDOS 07 07,RAMDISK 00 03"; empty: XDOS is the top bank.
# tools/setdef.py writes the file only when the setting changes.
XDOS_REU ?=
XDOS_REU_INC := $(shell python3 tools/setdef.py $(BUILD)/xdosreu.inc XDOS_REU "$(XDOS_REU)")
XDOS_REU_INC += $(shell python3 tools/reutab.py $(BUILD)/xdosreutab.inc "$(XDOS_REU)")

$(BUILD)/xdos64.o: xdos/xdos64.s $(wildcard common/*.inc) apps/kling/sound.s data/tables/ui.s $(XDOS_REU_INC) $(BUILD)/fxpart.bin | $(BUILD)
	$(AS) -I xdos -I common -I apps/kling -I data/tables -I $(BUILD) --bin-include-dir $(BUILD) -g -o $@ -l $(BUILD)/xdos64.lst $<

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
	$(LD) -C xdos/xdos64.cfg $(if $(filter 1,$(DEV)),-D XD_HIGH=0x4B00) -m $(BUILD)/xdos64.map -Ln $(BUILD)/xdos64.lbl -o $@ $<

# its other builds (docs/XDOS.md, Builds): XDOS64O, old firmware (the
# library whole); XDOS64S, a plain C64 (no Ultimate library, turbo,
# effects, files, crash record)
XD_OPT_xdos64o = -D XDOS_OLD=1
XD_OPT_xdos64s = -D XDOS_SMALL=1
$(BUILD)/xdos64o.o $(BUILD)/xdos64s.o: $(BUILD)/%.o: xdos/xdos64.s $(wildcard common/*.inc) apps/kling/sound.s data/tables/ui.s $(XDOS_REU_INC) $(BUILD)/fxpart.bin $(DEV_INC) | $(BUILD)
	$(AS) -I xdos -I common -I apps/kling -I data/tables -I $(BUILD) --bin-include-dir $(BUILD) $(XD_OPT_$*) -g -o $@ -l $(BUILD)/$*.lst $<
$(BUILD)/xdos64o.prg $(BUILD)/xdos64s.prg: $(BUILD)/%.prg: $(BUILD)/%.o xdos/xdos64.cfg $(DEV_INC)
	$(LD) -C xdos/xdos64.cfg $(if $(filter 1,$(DEV)),-D XD_HIGH=0x4B00) -m $(BUILD)/$*.map -Ln $(BUILD)/$*.lbl -o $@ $<

# xdosemb.bin: xdos64's REU part alone (XDOS_EMBED), run at $4000; CLI
# carries it and puts it when xdos64 is not there
$(BUILD)/xdosemb.o: xdos/xdos64.s $(wildcard common/*.inc) $(XDOS_REU_INC) | $(BUILD)
	$(AS) -I xdos -I common -I apps/kling -I data/tables -I $(BUILD) -D XDOS_EMBED=1 -g -o $@ -l $(BUILD)/xdosemb.lst $<

$(BUILD)/xdosemb.bin: $(BUILD)/xdosemb.o xdos/xdosemb.cfg
	$(LD) -C xdos/xdosemb.cfg -m $(BUILD)/xdosemb.map -Ln $(BUILD)/xdosemb.lbl -o $@ $<

$(BUILD)/%.o: cmds/%.s $(wildcard common/*.inc) $(wildcard cmds/*.inc) $(TITLE_INC) | $(BUILD)
	$(AS) -I cmds -I common -I apps/kling -I $(BUILD) --bin-include-dir data/fonts --bin-include-dir $(BUILD) $(TITLE_DEF) $(UTC_DEF) -g -o $@ -l $(BUILD)/$*.lst $<
$(BUILD)/checklist.o $(BUILD)/ishowspeed.o $(BUILD)/fbline.o $(BUILD)/run64.o $(BUILD)/u64probe.o $(BUILD)/ultspeed.o $(BUILD)/netspeed.o: $(BUILD)/release.inc
# the build's date, for RUN64's line (the user, 2026-12-13: "put also a
# build date in run64 booter"): rewritten only when the day changes
BUILD_DATE := $(shell date +%Y-%m-%d)
DATE_INC := $(shell python3 tools/setdef.py $(BUILD)/builddate.inc RUN64_DATE "$(BUILD_DATE)")
$(BUILD)/run64.o: $(DATE_INC)
$(BUILD)/release.inc: RELEASE | $(BUILD)        # (common/usave.inc)
	printf '.define RUN64_RELEASE "%s"\n' '$(RELEASE)' > $@
$(BUILD)/klang.o: $(FONTS)                      # (its font)
$(BUILD)/orgel.o: $(FONTS)
$(BUILD)/drum.o: $(FONTS) $(BUILD)/drum_tab.inc
$(BUILD)/drum_tab.inc: tools/drum_tab.py | $(BUILD)
	python3 tools/drum_tab.py $@
$(BUILD)/harmonix_regs.inc: tools/harmonix_regs.py | $(BUILD)
	python3 $< $@
$(BUILD)/harmonix.o: $(FONTS) cmds/orgel.s $(BUILD)/harmonix_regs.inc
$(BUILD)/checklist.o: $(FONTS) cmds/checkfind.inc common/home.inc
$(BUILD)/read.o: $(FONTS)
$(BUILD)/cards.o: $(FONTS)
$(BUILD)/installer.o: $(BUILD)/home64.prg   # (.incbin: the starters)
$(BUILD)/getinfo.o: $(FONTS)
$(BUILD)/ishowspeed.o: $(FONTS)
$(BUILD)/ishowspeed.o: $(BUILD)/speedknown.inc     # (what is known: docs/SPEED.md)
$(BUILD)/speedknown.inc: tools/speedknown.py tools/speedchart.py | $(BUILD)
	python3 tools/speedknown.py $@
$(BUILD)/sysinfo.o: $(FONTS) $(BUILD)/release.inc
$(BUILD)/palette.o: $(FONTS)
$(BUILD)/calc.o: $(FONTS)
$(BUILD)/regex.o: $(FONTS)
$(BUILD)/netutil.o: $(FONTS)
# the assigns set at start (tools/assigns.py): the file ASSIGNS, SYSTEM's
$(BUILD)/assigns.prg: tools/assigns.py Makefile | $(BUILD)
	python3 tools/assigns.py $@ "GAM: SYS:APPS/GAMES/, DEM: SYS:APPS/DEMOS/"

$(BUILD)/alias.o: $(BUILD)/amon_info.inc    # (CLI's own commands)
# DISK UTILITY (docs/DISKUTIL.md): DEV=1 builds its PROBE (drvprobe.inc),
# DU_PROFILE=0 leaves PROFILE out
DU_PROFILE ?= 1
DUP_INC := $(shell python3 tools/setdef.py $(BUILD)/duprof.inc DUPROFILE "$(DU_PROFILE)")
$(BUILD)/diskutil.o: $(FONTS) $(BUILD)/release.inc $(DEV_INC) $(DUP_INC)
# NETUTIL with a fake Ultimate in it (cmds/netutil_fake.inc), for VICE's
# tests only (docs/NETUTIL.md): not on the disk
NETFAKE_PRG = $(BUILD)/netutilfake.prg
netfake: $(NETFAKE_PRG)
$(BUILD)/netutilfake.o: cmds/netutil.s $(wildcard cmds/netutil*.inc) $(wildcard common/*.inc) $(BUILD)/netutil.r64.inc $(FONTS) | $(BUILD)
	$(AS) -I cmds -I common -I apps/kling -I $(BUILD) --bin-include-dir data/fonts -D NET_FAKE=1 -g -o $@ -l $(BUILD)/netutilfake.lst $<
$(NETFAKE_PRG): $(BUILD)/netutilfake.o cmds/netutil.cfg
	$(LD) -C cmds/netutil.cfg -m $(BUILD)/netutilfake.map -Ln $(BUILD)/netutilfake.lbl -o $@ $<

$(BUILD)/balls.o: apps/kling/sound.s $(FONTS) cmds/balls_tab.inc cmds/balls_spr.inc   # (its sound driver, its font; tools/balls_tab.py)
$(BUILD)/puzzle.o: apps/kling/sound.s $(FONTS) data/fonts/tiles_mc.bin cmds/puzzle_tab.inc   # (tools/mcfont.py, tools/puzzle_tab.py)
$(BUILD)/raster.o: $(FONTS)
$(BUILD)/deepnote.o: $(FONTS) cmds/deepnote_tab.inc   # (tools/deepnote_tab.py)
$(BUILD)/alarmclock.o: apps/kling/sound.s

$(CMD_PRGS): $(BUILD)/%.prg: $(BUILD)/%.o $(wildcard cmds/*.cfg)
	$(LD) -C $(or $(wildcard cmds/$*.cfg),cmds/cmds.cfg) $(LDX_$*) -m $(BUILD)/$*.map -Ln $(BUILD)/$*.lbl -o $@ $<

$(BUILD)/%.prg: imon/%.bas | $(BUILD)
	$(PETCAT) -w2 -o $@ -- $<

# the example text file (for the editor): ASCII in data/examples, PETSCII
# on the disks, as a user file
$(BUILD)/readme.pet: data/examples/readme.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
# the help pages (docs/CLI.md, HELP): data/help/NAME.md -> NAME.MD in
# the HELP folder (disks/help.group); CLI128's types it a screen at a time
# (c128/help128.inc), alone CLI128.MD
$(BUILD)/help_%.pet: data/help/%.md tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
# CALC's example programs (docs/CALC.md, Programs), NAME.CAL in the
# .d81's MATH folder: made from their listings (data/calc) with the
# action numbers of calc_tab.inc and the state's layout of calc.lbl
$(BUILD)/%.cal: data/calc/%.cal.txt tools/calprg.py cmds/calc_tab.inc $(BUILD)/calc.prg
	python3 tools/calprg.py cmds/calc_tab.inc $(BUILD)/calc.lbl $< $@
# CARDS' stacks (docs/CARDS.md), NAME.CRD on the lessons disk
$(BUILD)/%.crd: lessons/%.txt tools/stack.py tools/mml.py | $(BUILD)
	python3 tools/stack.py $< $@
# PATCH64's patch files (docs/PATCH64.md), NAME.PATCH in PATCHES, and the
# ROM entry points it protects
$(BUILD)/%.patch: data/patches/%.txt tools/patfile.py | $(BUILD)
	python3 tools/patfile.py $< $@
$(BUILD)/patentry.inc: common/rom.inc tools/patfile.py | $(BUILD)
	python3 tools/patfile.py --entries $< > $@
$(BUILD)/patch64.o: $(BUILD)/patentry.inc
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
# totest-cli.pet, totest-lang1.pet, totest-lang2.pet
$(BUILD)/totest-%.pet: data/examples/totest.chk.txt tools/chkdisk.py tools/asc2pet.py RELEASE | $(BUILD)
	sed -e 's/@RELEASE@/$(RELEASE)/g' -e "s/@DATE@/$$(date +%Y-%m-%d)/g" $< > $@.all
	python3 tools/chkdisk.py $* $@.all $(BUILD)/totest-$*.txt
	python3 tools/asc2pet.py $(BUILD)/totest-$*.txt $@

# the diagnostics disk's first list, what can be run (docs/CHECKLIST.md)
$(BUILD)/homechk.pet: data/examples/home.chk.txt tools/asc2pet.py $(BUILD)/oldtools.inc | $(BUILD)
	$(if $(filter 1,$(OLD_TOOLS)),cat,sed -e '/^\[ \]/{N;/\^U64PROBE/d;/\^ULTSPEED/d;}') $< > $(BUILD)/homechk.txt
	python3 tools/asc2pet.py $(BUILD)/homechk.txt $@

# the manual: data/manual/NAME.txt -> NAME.TXT, a SEQ file (disks/texts.group)
$(BUILD)/man_%.pet: data/manual/%.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@

# more example tables: data/tables/NAME.s -> NAME.SN64 (ALARMS: ALARM CLOCK's)
$(BUILD)/%.sn64: data/tables/%.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --prg $< $@

# example MIDI files (docs/MIDI.md): short pieces by J. S. Bach (PRELUDE),
# written from the scores by tools/bach_midi.py; pieces composed for run64
# that show GM.IN64's instruments, by tools/showcase_midi.py (FAT for two
# SIDs, CHAIN on one)
SHOWCASE = tour groove nocturne
SHOWCASE_2 = fat chain
$(SHOWCASE:%=$(BUILD)/%.mid) $(SHOWCASE_2:%=$(BUILD)/%.mid): $(BUILD)/%.mid: tools/showcase_midi.py | $(BUILD)
	python3 tools/showcase_midi.py $* $@
# tunes written in MULANG (docs/languages/MULANG.md): data/mulang/NAME.mu -> NAME.mid
MULANG = fourchords sevens canon jacques minuet
$(MULANG:%=$(BUILD)/%.mid): $(BUILD)/%.mid: data/mulang/%.mu tools/mulang.py | $(BUILD)
	python3 tools/mulang.py $< $@
# CLAY64's compiler (docs/languages/CLAY64.md): random programs against Python, both ways
.PHONY: claytest
claytest:
	python3 tools/clay64_test.py 500
	python3 tools/clay64_test.py -w 500
	python3 tools/clay64_test.py -d 300
.PHONY: mulangtest
mulangtest:
	python3 tools/mulang_test.py
# CHASE: a fast piece in C64 game-music style, a test for MIDIPLAY
$(BUILD)/chase.mid: tools/chase_midi.py tools/showcase_midi.py | $(BUILD)
	python3 tools/chase_midi.py $@
# the same piece as a classic SID tune, to compare (not on the disks: the
# Ultimate and SID players play .sid files themselves; made by make)
all: $(BUILD)/chase.sid
$(BUILD)/chase.sid: tools/chase_sid.py tools/chase_midi.py data/sid/chase.s data/sid/sid.cfg | $(BUILD)
	python3 tools/chase_sid.py $@
$(BUILD)/%.mid: tools/bach_midi.py | $(BUILD)
	python3 tools/bach_midi.py $* $@

# instrument libraries (docs/SOUND.md): data/instruments/NAME.s -> NAME.IN64
$(BUILD)/%.in64: data/instruments/%.s tools/instruments.py | $(BUILD)
	python3 tools/instruments.py $< $@

# The disks: what goes on each, in its directory's order, is its manifest,
# disks/NAME.disk (shared groups in disks/*.group; docs/BUILD.md):
# tools/mkdisk.py writes the image with c1541 and makes the folders'
# separators (tools/dirsep.py); with --deps it names the files the disk
# needs, its prerequisites here. DEV and FEEDBACK choose lines (DRVPROBE,
# FBLINE); the disks' name VOLNAME. A file to add to a disk: a line in its
# manifest (and its rule here, if it is a new file).
MKDISK = python3 tools/mkdisk.py
DISK_VARS = BUILD=$(BUILD) DEV=$(DEV) OLD_TOOLS=$(OLD_TOOLS) FEEDBACK=$(FEEDBACK) "VOLNAME=$(VOLNAME)" "RELEASE=$(RELEASE)" C1541=$(C1541)
DISK_NEEDS = disks/$(1).disk $(shell $(MKDISK) --deps disks/$(1).disk $(DISK_VARS)) \
	tools/mkdisk.py tools/dirsep.py $(DEV_INC) $(FB_INC)
DISK_MAKE = $(MKDISK) disks/$(1).disk $@ $(DISK_VARS)
# every disk's boot block (run64's, boot/: track 1, sectors 0 and 1,
# so a C128 starts RUN64 too) names its own shell (2026-12-14, the user:
# "yes, configure disks so that they boot their appropriate shells"):
# Bench (UBENCH) here, CLI on the CLI disk; so KEEP's shell from another
# disk (CLI after the CLI disk) does not carry over
# the boot block itself, from its source (boot/README.md): both sectors in
# one link, then a file each
$(BUILD)/bootblock: $(wildcard boot/*.s) boot/boot.inc boot/boot.cfg c128/sys.inc common/sys.inc | $(BUILD)
	for f in bootsect autostart128 autostart64; do \
	  $(AS) -I boot -g -o $(BUILD)/bb_$$f.o boot/$$f.s || exit 1; done
	$(LD) -C boot/boot.cfg -Ln $(BUILD)/bootblock.lbl -o $@ $(BUILD)/bb_bootsect.o $(BUILD)/bb_autostart128.o $(BUILD)/bb_autostart64.o
$(BUILD)/bootsect.128: $(BUILD)/bootblock
	head -c 256 $< > $@
$(BUILD)/autostart64.128: $(BUILD)/bootblock
	tail -c 256 $< > $@
$(BUILD)/diskutil.o: $(BUILD)/bootsect.128 $(BUILD)/autostart64.128

$(BUILD)/bootbench.128: $(BUILD)/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 0

# the diagnostics disk's: CHECKLIST (the user, 2026-12-29)
$(BUILD)/bootcheck.128: $(BUILD)/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 'CHECKLIST.R*'

$(BUILD)/empty: | $(BUILD)
	: > $@

# the main disk (disks/main.disk): everything
$(D81): $(call DISK_NEEDS,main)
	$(call DISK_MAKE,main)

# the CLI disk (disks/cli.disk; 2026-12-13, the user: "make another .d81
# for primary use with CLI, but include GUI essentials and ubench"): its
# boot sector's preferences say CLI (tools/bootprefs.py; PREFS can change
# them); READ, PREFS, SYSINFO and a -APPS of their own
CLI_D81 = $(BUILD)/cli.d81
CLI_R64S = prefs sysinfo   # at the top
CLI_APPS = read diskutil $(CLI_R64S) # (READ, DISKUTIL in TOOLS)
$(BUILD)/bootcli.128: $(BUILD)/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 2
$(BUILD)/appscli.prg: $(CLI_APPS:%=data/apps/%.r64.txt) $(CLI_APPS:%=$(BUILD)/%.prg) data/amon/amon.app.txt tools/apps.py tools/lines.py Makefile | $(BUILD)
	python3 tools/apps.py $(BUILD)/appscli.txt $(foreach a,$(CLI_APPS),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/appscli.txt $@
cli: $(CLI_D81)
$(CLI_D81): $(call DISK_NEEDS,cli)
	$(call DISK_MAKE,cli)
U64_DISKS += $(CLI_D81)

# the diagnostics disk (disks/diag.disk): the TO TEST lists, CHECKLIST, the
# measuring programs and the tests; make u64 copies it, a release has it not
DIAG_D81 = $(BUILD)/diag.d81
OLD_INC := $(shell python3 tools/setdef.py $(BUILD)/oldtools.inc OLD_TOOLS "$(OLD_TOOLS)")
DIAG_APPS = checklist ishowspeed regex uilab sysinfo read prefs
diag: $(DIAG_D81)
U64_DISKS += $(DIAG_D81)
$(BUILD)/diagreadme.pet: data/examples/readmediag.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
$(BUILD)/appsdiag.prg: $(DIAG_APPS:%=data/apps/%.r64.txt) $(DIAG_APPS:%=$(BUILD)/%.prg) tools/apps.py tools/lines.py Makefile | $(BUILD)
	python3 tools/apps.py $(BUILD)/appsdiag.txt $(foreach a,$(DIAG_APPS),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg)
	python3 tools/lines.py $(BUILD)/appsdiag.txt $@
$(DIAG_D81): $(call DISK_NEEDS,diag) $(OLD_INC)
	$(call DISK_MAKE,diag)

# the MIDI test disk (disks/midi.disk; docs/MIDI.md, The test disk): MIDI
# files found on the web (data/midi/test, its README.md: the credits) and
# our own; it starts in Bench, as the main disks do
MIDI_D81 = $(BUILD)/midi.d81
# found ones arranged for one SID by tools/thin_midi.py (2026-12-18, the
# user: "also use tracks found on the internet"; the files as found in
# data/midi/test, the arrangement built)
MID_THIN = quantum3 stranger elegy4096 edenelectro
$(MID_THIN:%=$(BUILD)/%.mid): $(BUILD)/%.mid: data/midi/test/%.mid tools/thin_midi.py | $(BUILD)
	python3 tools/thin_midi.py $* $< $@
# Bach's prelude 15 with the instruments changing all the time (2026-12-26)
$(BUILD)/prelude15mix.mid: data/midi/test/prelude15.mid tools/prelude15_midi.py | $(BUILD)
	python3 tools/prelude15_midi.py $< $@
# our own electronic pieces, composed for run64 by tools/electro_midi.py
# (2026-12-13, the user: "also, try with some electro music for the music
# disk"), on no disk since 2026-12-25 (make build/NAME.mid still makes
# them), and the new ones for ELECTRO, each with its own
# library, data/instruments/NAME.s
MID_TEST_ELECTRO = techno electro acid synthpop trance italo ambient
MID_NEW = nebula signalbox aurora telemetry assembly
MID_ELECTRO = $(MID_TEST_ELECTRO:%=$(BUILD)/%.mid) $(MID_NEW:%=$(BUILD)/%.mid)
$(MID_ELECTRO): $(BUILD)/%.mid: tools/electro_midi.py tools/showcase_midi.py | $(BUILD)
	python3 tools/electro_midi.py $* $@
# their own instruments (MIDIPLAY 0.25, docs/MIDI.md: NAME.IN64 beside
# NAME.MID, read in place of GM.IN64): variants of GM's sounds made for
# the piece by tools/piece_in64.py, beside the .MID on midi.d81
PIECE_IN64 = acid ambient empacotatron spacetune
$(PIECE_IN64:%=$(BUILD)/%.in64): $(BUILD)/%.in64: tools/piece_in64.py tools/instruments.py data/instruments/gm.s | $(BUILD)
	python3 tools/piece_in64.py $* data/instruments/gm.s $(BUILD)/$*.in64.s
	python3 tools/instruments.py $(BUILD)/$*.in64.s $@
MIDI_APPS = midiplay klang read prefs  # KLANG too (0.76, the user: "put klang on midi disk"); PREFS (0.78: "put prefs on midi disk")
MIDI_APPS_PRG = $(BUILD)/appsmidi.prg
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
$(MIDI_D81): $(call DISK_NEEDS,midi)
	$(call DISK_MAKE,midi)

# the lessons' disk (disks/lessons.disk): CARDS and every stack of
# docs/CURRICULUM.md; the main disk has room for the first eight only
LESSONS_D81 = $(BUILD)/lessons.d81
LESSONS_APPS = cards orgel klang checklist sysinfo read prefs
lessons: $(LESSONS_D81)
U64_DISKS += $(LESSONS_D81)
$(BUILD)/lessons%.pet: data/lessons/%.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@
$(BUILD)/appslessons.prg: $(LESSONS_APPS:%=data/apps/%.r64.txt) $(LESSONS_APPS:%=$(BUILD)/%.prg) tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appslessons.txt $(foreach a,$(LESSONS_APPS),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg)
	python3 tools/lines.py $(BUILD)/appslessons.txt $@
$(LESSONS_D81): $(call DISK_NEEDS,lessons)
	$(call DISK_MAKE,lessons)

# the languages' two disks (disks/lang1.disk, lang2.disk; languages/, its README.md):
# Bench, the shells and READ with the languages (their apps,
# languages/*.r64, and C128 builds, *128.prg, built by their own scripts
# there; their programs, languages/disk, by languages/make_disks.py)
LANG_D81 = $(BUILD)/lang1.d81 $(BUILD)/lang2.d81
LANG1_R64 = languages/fortran.r64 languages/cobol/cobol.r64 languages/xbase/xbase.r64 languages/cbasic/cbasic.r64
LANG2_R64 = languages/apl/apl.r64 languages/aljabr/aljabr.r64 languages/forth/forth.r64 languages/masm/masm.r64 languages/snobol/snobol.r64 languages/prolog/prolog.r64
$(BUILD)/c64.sym: data/names/c64.names tools/names.py common/rom.inc | $(BUILD)
	python3 tools/names.py data/names/c64.names $@
$(BUILD)/c128.sym: data/names/c128.names tools/names.py c128/sys.inc | $(BUILD)
	python3 tools/names.py data/names/c128.names $@ 128

# BENCHMARKS (the user, 2026-12-13: "make more language demos. this time
# in a folder "benchmarks""): each in FORTRAN, COBOL, APL and BASIC V2
# (NAME, a PRG tokenized here; NAME.BAS its text, for CBASIC), docs/languages/LANGUAGES.md
$(BUILD)/bench_%.prg: languages/benchmarks/%.bas | $(BUILD)
	$(PETCAT) -w2 -o $@ -- $<
# CBASIC's programs: tokenized, so that BASIC runs the same file
# (in small letters: petcat takes capitals as shifted ones, not as words)
$(BUILD)/cbas_%.prg: languages/cbasic/examples/%.bas | $(BUILD)
	@! grep -n '[A-Z]' $< || { echo "$<: capitals: write it in small letters"; false; }
	$(PETCAT) -w2 -o $@ -- $<
# CBASIC128's own, in BASIC 7
$(BUILD)/c7_%.prg: languages/cbasic/examples128/%.bas | $(BUILD)
	@! grep -n '[A-Z]' $< || { echo "$<: capitals: write it in small letters"; false; }
	$(PETCAT) -w70 -o $@ -- $<
languages: $(LANG_D81)
# make u64 uploads them too
U64_DISKS += $(LANG_D81)

# The three main disks (docs/ROADMAP.md, Three main disks; the user,
# 2026-12-18: "one for "plain" c64, a real c64 with 1541 ... minimalistic
# builds, small files. meant as a nice demo. d64", "one for "improved" c64
# ... d81. all supported features", "one for c128 ... containing c128
# stuff"; "disks meant for weaker systems should omit programs which won't
# run or make sense there"): the improved one is the main disk, $(D81).
#
# The plain disk, build/plain.d64 (disks/plain.disk; run64-plain.d64 on
# the Ultimate): a stock C64 with a 1541 (an REU, a 1351, a joystick if
# there): no Ultimate, turbo, JiffyDOS, xdos64, 1581, CLI or C128 programs.
# Its programs are built again in build/plain (a make of its own: the apps
# without the feedback line, FEEDBACK=0, so no FBLINE; Bench as UBENCH,
# the name RUN64 starts, but small: no TURBO, effects, SCAN, BOOT or E,
# which need what the disk has not). Its boot sector's preferences:
# Bench, TURBO OFF, xdos64 not loaded (tools/bootprefs.py).
PLAIN_D64 = $(BUILD)/plain.d64
PLAIN_R64S = kling midiplay klang keycaps deepnote
PLAIN_BENCH = -D MB_SMALL=1 -D MB_TURBO=0 -D MB_FX=0 -D MB_EDIT=0
.PHONY: plain plain-force
plain: $(PLAIN_D64)
ifdef PLAIN_SUB
# (in the make of build/plain: $(BUILD) is build/plain, the disk PLAIN_OUT)
$(BUILD)/appsplain.prg: $(PLAIN_R64S:%=data/apps/%.r64.txt) $(PLAIN_R64S:%=$(BUILD)/%.prg) tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appsplain.txt $(foreach a,$(PLAIN_R64S),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg)
	python3 tools/lines.py $(BUILD)/appsplain.txt $@
$(BUILD)/bootplain.128: $(BUILD)/bootsect.128 tools/bootprefs.py | $(BUILD)
	python3 tools/bootprefs.py $< $@ 0 8
$(BUILD)/ubench.o: Makefile        # (UBENCH_DEFS)
$(PLAIN_OUT): $(call DISK_NEEDS,plain)
	$(call DISK_MAKE,plain)
else
$(PLAIN_D64): plain-force
	+$(MAKE) PLAIN_SUB=1 BUILD=$(BUILD)/plain FEEDBACK=0 MP_VIS=0 UBENCH_DEFS="$(PLAIN_BENCH)" PLAIN_OUT=$@ $@
endif
U64_DISKS += $(PLAIN_D64)

# VDC64 (apps/vdc64/README.md): 80 columns in C64 mode on a C128
$(BUILD)/vdc64.prg: $(wildcard apps/vdc64/*.s apps/vdc64/*.inc) common/sys.inc common/proginfo.inc cmds/cmds.cfg | $(BUILD)
	$(AS) -I apps/vdc64 -I common -g -o $(BUILD)/vdc64.o -l $(BUILD)/vdc64.lst apps/vdc64/vdc64.s
	$(LD) -C cmds/cmds.cfg -Ln $(BUILD)/vdc64.lbl -o $@ $(BUILD)/vdc64.o

# The C128 disk, build/c128.d81 (disks/c128.disk; run64-c128.d81): C128
# mode's programs, CLI128 first: run64's boot sector, as on the main disk,
# loads the first file and RUNs it in C128 mode (on the main disk RUN64,
# which goes on into C64 mode). No C64 programs (on the main disk: a C128
# boots it into C64 mode).
C128_D81 = $(BUILD)/c128.d81
$(C128_D81): $(call DISK_NEEDS,c128)
	$(call DISK_MAKE,c128)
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
# run64-cli.d81, run64-lang1.d81; kick64.crt keeps its name).
# Everything goes to its own folder on the Ultimate, /SD/RUN64 (U64_DIR;
# made if missing; the user, 2026-12-13: "modify makefile to upload stuff
# to a special folder on u64, run64"), beside RESULTS; the .crt also to
# /flash/carts, where the Ultimate's cartridge list looks
U64_DIR ?= /SD/RUN64
U64_CRT_DIR ?= /flash/carts
# one .cfg for all of run64, run64.cfg (tools/u64cfg.py; docs/DEVICES.md,
# The U64's .cfg): the REU, 8 SIDs, the mouse's wheel, the command interface;
# the ones beside each disk, before 0.86 was, are deleted there
U64_CFG = $(BUILD)/run64.cfg
$(U64_CFG): tools/u64cfg.py | $(BUILD)
	python3 tools/u64cfg.py $@
u64cfg: $(U64_CFG)
u64: $(U64_DISKS) $(KICK64_CRT) $(U64_CFG)
	for d in $(U64_DISKS) $(KICK64_CRT); do C1541="$(C1541)" python3 tools/u64run.py --ftp-only $$(case $$d in (*lessons*) echo --keep cards.sav;; esac) --ftp-dir $(U64_DIR) --ftp-name "$$(python3 tools/u64name.py $$d)" $$d || exit 1; done
	python3 tools/u64run.py --ftp-only --ftp-dir $(U64_DIR) --gone "$(foreach d,$(U64_DISKS),$(basename $(shell python3 tools/u64name.py $(d))).cfg)" $(U64_CFG)
	python3 tools/u64run.py --ftp-only --ftp-dir $(U64_CRT_DIR) $(KICK64_CRT)
LANG_TOOLS = data/apps/read.r64.txt:$(BUILD)/read.prg data/amon/amon.app.txt
# every program of every disk but the diagnostics', for run64 installed by
# make u64-install (tools/u64tree.py): the main disk's, then the others'
APPSALL_PRG = $(BUILD)/appsall.prg
$(APPSALL_PRG): Makefile tools/apps.py $(APPS_PRG) $(LANG1_R64) $(LANG2_R64) data/apps/checklist.r64.txt $(BUILD)/checklist.prg
	python3 tools/apps.py $(BUILD)/appsall.txt "=.BAS *://:LANGS/CBASIC.R64" $(foreach a,$(filter-out $(DIAG_ONLY),$(R64S)),data/apps/$(a).r64.txt:$(BUILD)/$(a).prg) data/apps/checklist.r64.txt:$(BUILD)/checklist.prg $(LANG1_R64:%=%@LANGS) $(patsubst %masm.r64@LANGS,%masm.r64@LANGS=MASM64.R64,$(LANG2_R64:%=%@LANGS)) data/amon/amon.app.txt
	python3 tools/lines.py $(BUILD)/appsall.txt $@
$(BUILD)/appslang1.prg: $(LANG1_R64)
$(BUILD)/appslang2.prg: $(LANG2_R64)
$(BUILD)/appslang%.prg: Makefile data/apps/read.r64.txt $(BUILD)/read.prg data/amon/amon.app.txt tools/apps.py tools/lines.py | $(BUILD)
	python3 tools/apps.py $(BUILD)/appslang$*.txt $(LANG$*_R64:%masm.r64=%masm.r64=MASM64.R64) $(LANG_TOOLS)
	python3 tools/lines.py $(BUILD)/appslang$*.txt $@
$(BUILD)/lang1.d81: $(call DISK_NEEDS,lang1)
	$(call DISK_MAKE,lang1)
$(BUILD)/lang2.d81: $(call DISK_NEEDS,lang2)
	$(call DISK_MAKE,lang2)

# run64 installed there without INSTALLER: every disk's files but the
# diagnostics' into U64_DIR's folders, the starters above it (tools/u64tree.py;
# docs/INSTALL.md, Installed by make)
u64-install: $(D81) $(CLI_D81) $(LANG_D81) $(MIDI_D81) $(LESSONS_D81) $(C128_D81) $(APPSALL_PRG) $(BUILD)/home64.prg
	$(U64_NEEDS_HOST)
	C1541="$(C1541)" python3 tools/u64tree.py --build $(BUILD) --ftp-dir $(U64_DIR) --assigns "$(U64_ASSIGNS)" $(DISK_VARS)

prebuilt: $(PRG)
	mkdir -p prebuilt
	cp $(PRG) prebuilt/kling.prg

run: $(PRG)
	$(X64) -pal -autostart $(PRG)

run-ntsc: $(PRG)
	$(X64) -ntsc -autostart $(PRG)

run-mb: $(D81)
	$(X64) -pal -drive8type 1581 -autostart $(D81)

# (not the reports fetched from the Ultimate, build/results: once fetched
# they are nowhere else)
clean:
	@mkdir -p $(BUILD)
	find $(BUILD) -mindepth 1 -maxdepth 1 ! -name results ! -name film ! -name video ! -name venv-film -exec rm -rf {} +
