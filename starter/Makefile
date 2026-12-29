# A run64 program in a folder of its own (docs/NEW-PROGRAM.md). RUN64 is a
# checkout of run64: only read, for its shared code and tools. Needs
# ca65 and ld65 (cc65), Python 3, VICE's c1541.
RUN64 ?= ..
NAME   = starter
C1541 ?= c1541
B      = build

all: $(B)/$(NAME).d81

$(B)/$(NAME).r64.inc: $(NAME).r64.txt | $(B)
	python3 "$(RUN64)/tools/lines.py" --rem $< $@
$(B)/$(NAME).prg: $(NAME).s $(B)/$(NAME).r64.inc
	ca65 -I "$(RUN64)/common" -I $(B) -g -o $(B)/$(NAME).o $(NAME).s
	ld65 -C "$(RUN64)/cmds/cmds.cfg" -Ln $(B)/$(NAME).lbl -o $@ $(B)/$(NAME).o
$(B)/$(NAME).d81: $(B)/$(NAME).prg
	$(C1541) -format "$(NAME),st" d81 $@ -write $< "$(NAME).r64"
$(B):
	mkdir -p $@

# a picture of it in VICE (docs/VICE.md): build/shot.png
VICE ?= /Applications/vice-x86-64-sdl2-3.10/bin/x64sc
test: $(B)/$(NAME).prg
	perl -e 'alarm 60; exec @ARGV' python3 -u "$(RUN64)/tools/vicetest.py" $(VICE) \
	  $(B)/$(NAME).prg $(B)/$(NAME).lbl "pal,nowait,rom,-warp" \
	  'wait 5;png $(B)/shot.png' </dev/null
clean:
	rm -rf build
.PHONY: all test clean
