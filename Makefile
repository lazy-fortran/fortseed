# Builds A1, A2 and F0 from the seed and tests them. Only the first rule uses a tool that is not built here: it turns the digits of the
# seed and the starter into bytes, which the seed then checks.
#   make -j test                 for this processor
#   make -j test ARCH=riscv64    for another one, in an emulator (qemu-user)
HOST := $(patsubst arm64,aarch64,$(shell uname -m))
ARCH := $(HOST)
B := build/$(ARCH)
export RUN := $(strip $(if $(filter $(ARCH),$(HOST)),,qemu-$(ARCH)) $(B)/starter)

.PHONY: all test test-all test-instructions test-programs test-random clean
all: $(B)/f0

$(B)/starter $(B)/seed: $(B)/%: $(ARCH)/%.hex
	@mkdir -p $(B)
	sed 's/!.*//' $< | xxd -r -p > $@
	chmod +x $@

$(B)/seed-checked: $(B)/starter $(B)/seed
	$(RUN) $(B)/seed < $(ARCH)/seed.hex | cmp - $(B)/seed
	$(RUN) $(B)/seed < $(ARCH)/starter.hex | cmp - $(B)/starter
	touch $@

$(B)/a1: $(ARCH)/a1.hex $(B)/seed-checked
	$(RUN) $(B)/seed < $< > $@.new && mv $@.new $@

$(B)/a2: $(ARCH)/a2.a1 $(B)/a1
	$(RUN) $(B)/a1 < $< > $@.new && mv $@.new $@

$(B)/f0: f0.a2 $(B)/a2
	$(RUN) $(B)/a2 < $< > $@.new && mv $@.new $@

test: test-instructions test-programs test-random
	@echo "all tests passed on $(ARCH)"
test-all:
	$(MAKE) ARCH=x86_64 test
	$(MAKE) ARCH=riscv64 test
	$(MAKE) ARCH=aarch64 test

test-instructions: $(B)/a2
	sh tests/a2_instructions.sh $(B)
test-programs: $(B)/f0
	sh tests/run.sh $(B)
test-random: $(B)/f0 $(B)/random_programs
	$(B)/random_programs $(B)
$(B)/random_programs: tests/tools.f90 tests/random_programs.f90
	@mkdir -p $(B)/modules
	gfortran -O1 -std=f2018 -Wall -Wextra -Werror -fcheck=all -J$(B)/modules -o $@ $^

clean:
	rm -rf build
