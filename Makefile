CA65 ?= ca65
LD65 ?= ld65
PYTHON ?= python3
ORIGIN ?= 0x1000

BUILD ?= build

.PHONY: all clean FORCE
all: $(BUILD)/connect4.bin $(BUILD)/connect4.wozmon

FORCE:

$(BUILD):
	mkdir -p $@

$(BUILD)/connect4.o: connect4.s | $(BUILD)
	$(CA65) -o $@ $<

$(BUILD)/connect4.bin: $(BUILD)/connect4.o apple1.cfg FORCE
	$(LD65) -D GAME_ORIGIN=$(ORIGIN) -C apple1.cfg -o $@ $<

$(BUILD)/connect4.wozmon: $(BUILD)/connect4.bin bin_to_wozmon.py
	$(PYTHON) bin_to_wozmon.py $< $@ $(ORIGIN)

clean:
	rm -rf build
