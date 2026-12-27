# Rules for the repositories of the other languages. Their Makefile sets
#   FIRST     name of stage 1, for example c1. It is written in the Fortran of F0, in the file c1.f90, and uses
#             the modules first_stage and small_language of this repository. Empty as long as it does not exist
#   STAGE     name of the compiler that it translates, for example c2
#   SOURCES   the files of that one, in the order in which they are translated
#   SUFFIX    of the test programs, for example c
# and gives a rule for build/host, the same compiler built by the usual compiler of the language. With stage 1 this is only a test:
# both ways have to lead to the same bytes. gfortran also checks stage 1 itself, because F0 does not know types.
#
# Test programs, in tests/ for the compiler and in tests/FIRST/ for stage 1, each of them translated and run on its own:
#   NAME.SUFFIX            has to give NAME.expected, with NAME.input as input if there is one.
#                          NAME.expected comes from the usual compiler of the language
#   rejected_NAME.SUFFIX   has to be rejected with status 1 and a message
#   stopped_NAME.SUFFIX    has to stop with status 2 and a message
HOST := $(patsubst arm64,aarch64,$(shell uname -m))
ARCH := $(HOST)
B := build/$(ARCH)
S := $(FORTSEED)/build/$(ARCH)
export RUN := $(strip $(if $(filter $(ARCH),$(HOST)),,qemu-$(ARCH)) $(S)/starter)

.PHONY: all test clean
all: $(B)/$(STAGE)
.SECONDARY:
.DELETE_ON_ERROR:

$(S)/f0:
	+$(MAKE) -C $(FORTSEED) ARCH=$(ARCH) all

ifneq ($(FIRST),)
FIRST_SOURCES := $(FORTSEED)/first_stage.f90 $(FORTSEED)/small_language.f90 $(FIRST).f90
# stage.mk stands for the version of fortseed: with another one everything is built again
$(B)/$(FIRST): $(FIRST).f90 $(S)/f0 $(FORTSEED)/stage.mk
	@mkdir -p $(B)
	cat $(FIRST_SOURCES) | $(RUN) $(S)/f0 > $@.a2
	cat $@.a2 $(FORTSEED)/f0_runtime.a2 $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@
$(B)/checked: $(FIRST).f90 $(SOURCES) $(B)/$(FIRST)
	gfortran -std=f2008 -Wall -Wextra -Werror -Wno-integer-division -fcheck=all -fsanitize=undefined -fno-sanitize-recover \
		-J$(B) -o $@.new $(FIRST_SOURCES) $(FORTSEED)/tests/bytes.f90
	cat $(SOURCES) | $(B)/checked.new > $@.a2
	cat $(SOURCES) | $(RUN) $(B)/$(FIRST) | cmp - $@.a2
	mv $@.new $@
$(B)/$(STAGE)-by-$(FIRST): $(SOURCES) $(B)/$(FIRST)
	cat $(SOURCES) | $(RUN) $(B)/$(FIRST) > $@.a2
	cat $@.a2 $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@
$(B)/$(STAGE).a2: $(SOURCES) $(B)/$(STAGE)-by-$(FIRST)
	cat $(SOURCES) | $(RUN) $(B)/$(STAGE)-by-$(FIRST) > $@
else
$(B)/$(STAGE).a2: build/host $(SOURCES) $(S)/f0 $(FORTSEED)/stage.mk
	@mkdir -p $(B)
	cat $(SOURCES) | build/host > $@
endif
$(B)/$(STAGE): $(B)/$(STAGE).a2
	cat $< $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@

T := $(B)/tests
PROGRAMS := $(wildcard tests/*.$(SUFFIX) $(if $(FIRST),tests/$(FIRST)/*.$(SUFFIX)))
test: $(PROGRAMS:tests/%.$(SUFFIX)=$(T)/%.passed) $(B)/same $(if $(FIRST),$(B)/checked)
	@echo "$(STAGE) translates itself to the same bytes and $(words $(PROGRAMS)) test programs correctly on $(ARCH)"

$(B)/same: $(B)/$(STAGE) build/host
	cat $(SOURCES) | $(RUN) $< | cmp - $<.a2
	cat $(SOURCES) | build/host | cmp - $<.a2
	@touch $@

# $(1) = folder of the tests, $(2) = the compiler
define tests =
$(T)/$(1)rejected_%.passed: tests/$(1)rejected_%.$(SUFFIX) $(B)/$(2)
	@mkdir -p $$(@D)
	$$(RUN) $(B)/$(2) < $$< > /dev/null 2> $$@.error; test $$$$? = 1
	@test -s $$@.error
	@touch $$@

$(T)/$(1)%.program: tests/$(1)%.$(SUFFIX) $(B)/$(2)
	@mkdir -p $$(@D)
	$$(RUN) $(B)/$(2) < $$< > $$@.a2
	cat $$@.a2 $(FORTSEED)/runtime.a2 | $$(RUN) $(S)/a2 > $$@.new && mv $$@.new $$@

$(T)/$(1)stopped_%.passed: $(T)/$(1)stopped_%.program
	timeout 20 $$(RUN) $$< < /dev/null > /dev/null 2> $$@.error; test $$$$? = 2
	@test -s $$@.error
	@touch $$@
endef
$(eval $(call tests,,$(STAGE)))
$(if $(FIRST),$(eval $(call tests,$(FIRST)/,$(FIRST))))

$(T)/%.passed: $(T)/%.program tests/%.expected
	timeout 20 $(RUN) $< < $(or $(wildcard tests/$*.input),/dev/null) > $@.output
	cmp $@.output tests/$*.expected
	@touch $@

clean:
	rm -rf build
