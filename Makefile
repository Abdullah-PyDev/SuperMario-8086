# Super Mario Engine - build with GNU make + NASM
NASM  ?= nasm
SRCS  := $(shell find src -type f)

build/mario.com: $(SRCS)
	@mkdir -p build
	$(NASM) -f bin -i src/ src/main.asm -o $@ -l build/mario.lst

run: build/mario.com
	dosbox -conf dosbox.conf

clean:
	rm -rf build

.PHONY: run clean
