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
.SECONDARY:

$(B)/starter $(B)/seed: $(B)/%: $(ARCH)/%.hex
	@mkdir -p $(B)
	for byte in $$(sed 's/!.*//' $<); do printf "\\$$(printf %o 0x$$byte)"; done > $@
	chmod +x $@

$(B)/seed-checked: $(B)/starter $(B)/seed
	$(RUN) $(B)/seed < $(ARCH)/seed.hex | cmp - $(B)/seed
	$(RUN) $(B)/seed < $(ARCH)/starter.hex | cmp - $(B)/starter
	touch $@

$(B)/a1: $(ARCH)/a1.hex $(B)/seed-checked
	$(RUN) $(B)/seed < $< > $@.new && mv $@.new $@

# A1 translates A2 once, with longer instructions. That one translates A2 again, and the result translates itself to the same bytes
$(B)/a2: a2.a2 $(ARCH)/table.a2 $(ARCH)/instructions.a1 $(B)/a1
	cat $(ARCH)/instructions.a1 a2.a2 $(ARCH)/table.a2 | $(RUN) $(B)/a1 > $@.first
	cat a2.a2 $(ARCH)/table.a2 | $(RUN) $@.first > $@.new
	cat a2.a2 $(ARCH)/table.a2 | $(RUN) $@.new | cmp - $@.new
	mv $@.new $@

$(B)/f0: f0.a2 $(B)/a2
	$(RUN) $(B)/a2 < $< > $@.new && mv $@.new $@

test: test-instructions test-programs test-random
	@echo "all tests passed on $(ARCH)"
test-all:
	$(MAKE) ARCH=x86_64 test
	$(MAKE) ARCH=riscv64 test
	$(MAKE) ARCH=aarch64 test

# Test programs, each of them translated and run on its own:
#   tests/a1/NAME.a1  tests/a2/NAME.a2  tests/f0/NAME.f90, and tests/ARCH/a2/NAME.a2 for one processor
#   NAME.expected     output of the program, for A1 the translation in the format of the seed. For Fortran it comes from gfortran with all checks
#   NAME.input, NAME.status   input and status of the program, otherwise empty and 0
#   rejected_NAME.*   has to be rejected with status 1, and the offending text shown
#   stopped_NAME.f90  has to stop with status 2 and a message
T := $(B)/tests
PROGRAMS := $(wildcard tests/a1/*.a1 tests/a2/*.a2 tests/f0/*.f90 tests/$(ARCH)/a2/*.a2)
test-programs: $(patsubst tests/%,$(T)/%.passed,$(basename $(PROGRAMS)))
	@echo "$(words $^) programs passed on $(ARCH)"

define rejected =
$(T)/$(1)/rejected_%.passed: tests/$(1)/rejected_%.$(2) $(B)/$(2)
	@mkdir -p $$(@D)
	$$(RUN) $(B)/$(2) < $$< > /dev/null 2> $$@.error; test $$$$? = 1
	@test -s $$@.error
	@touch $$@
endef
$(eval $(call rejected,a1,a1))
$(eval $(call rejected,a2,a2))
$(eval $(call rejected,$(ARCH)/a2,a2))

# F0 leaves wrong arguments and unknown procedures to A2, which then misses a name
$(T)/f0/rejected_%.passed: tests/f0/rejected_%.f90 $(B)/f0 f0_runtime.a2
	@mkdir -p $(@D)
	( $(RUN) $(B)/f0 < $< && cat f0_runtime.a2 runtime.a2 ) > $@.a2 2> $@.error && $(RUN) $(B)/a2 < $@.a2 > /dev/null 2> $@.error; test $$? = 1
	@test -s $@.error
	@touch $@
$(T)/f0/stopped_%.passed: $(T)/f0/stopped_%.program
	timeout 20 $(RUN) $< < /dev/null > /dev/null 2> $@.error; test $$? = 2
	@test -s $@.error
	@touch $@

$(T)/a1/%.passed: tests/a1/%.a1 tests/a1/%.expected $(B)/a1
	@mkdir -p $(@D)
	$(RUN) $(B)/a1 < $< > $@.program
	$(RUN) $(B)/seed < $(word 2,$^) | cmp - $@.program
	@touch $@

$(T)/a2/%.program: tests/a2/%.a2 $(B)/a2
	@mkdir -p $(@D)
	$(RUN) $(B)/a2 < $< > $@.new && mv $@.new $@

$(T)/f0/%.program: tests/f0/%.f90 $(B)/f0 f0_runtime.a2 runtime.a2
	@mkdir -p $(@D)
	$(RUN) $(B)/f0 < $< > $@.a2
	cat $@.a2 f0_runtime.a2 runtime.a2 | $(RUN) $(B)/a2 > $@.new && mv $@.new $@

$(T)/%.passed: $(T)/%.program tests/%.expected
	timeout 20 $(RUN) $< < $(or $(wildcard tests/$*.input),/dev/null) > $@.output; test $$? = $(if $(wildcard tests/$*.status),$(file < tests/$*.status),0)
	cmp $@.output tests/$*.expected
	@touch $@

# A2 against GNU as, all instructions. For RISC-V and ARM both write the same bytes. For x86-64 as chooses shorter forms of some numbers, so the
# bytes and the addresses of jumps differ, but both must disassemble to the same instructions.
TOOL := $(if $(filter aarch64,$(ARCH)),aarch64-linux-gnu-,$(if $(shell command -v riscv64-elf-as),riscv64-elf-,riscv64-linux-gnu-))
AS_OPTIONS := $(if $(filter riscv64,$(ARCH)),-march=rv64im)
$(B)/a2_instructions.a2-bytes: tests/a2_instructions.a2 $(B)/a2
	$(RUN) $(B)/a2 < $< > $@
ifeq ($(ARCH),x86_64)
LIST = objdump -D -b binary -m i386:x86-64 -M intel $< | sed -n 's/^ *[0-9a-f]*:\t[0-9a-f ]*\t//p' | \
	sed -E 's/^(j[a-z]+|call) +0x[0-9a-f]+/\1 NAME/; s/rip[+-]0x[0-9a-f]+\].*/rip NAME]/; s/[+]riz[*]1//; s/ +/ /g; s/ $$//' > $@
$(B)/a2_instructions.as-bytes: tests/$(ARCH)/a2_instructions.s $(B)/a2
	as -o $@.o $<
	objcopy -O binary -j .text $@.o $@
$(B)/a2_instructions.%-list: $(B)/a2_instructions.%-bytes
	$(LIST)
test-instructions: $(B)/a2_instructions.as-list $(B)/a2_instructions.a2-list
	diff $^
else
$(B)/a2_instructions.as-bytes: tests/$(ARCH)/a2_instructions.s $(B)/a2
	$(TOOL)as $(AS_OPTIONS) -o $@.o $<
	$(TOOL)ld --no-relax -Ttext=0 -e 0 -o $@.elf $@.o
	$(TOOL)objcopy -O binary -j .text $@.elf $@
test-instructions: $(B)/a2_instructions.as-bytes $(B)/a2_instructions.a2-bytes
	cmp $^
endif

test-random: $(B)/f0 $(B)/random_programs
	$(B)/random_programs $(B)
$(B)/random_programs: tests/tools.f90 tests/random_programs.f90
	@mkdir -p $(B)/modules
	gfortran -O1 -std=f2018 -Wall -Wextra -Werror -fcheck=all -J$(B)/modules -o $@ $^

clean:
	rm -rf build
