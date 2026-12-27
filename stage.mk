# Rules for the repositories of the other languages. Their Makefile sets
#   STAGE     name of the compiler, for example c2
#   SOURCES   its files, in the order in which they are translated
#   SUFFIX    of the test programs, for example c
# and gives a rule for build/host, the same compiler built by the usual compiler of the language or by the stage before.
#
# Test programs, each of them translated and run on its own:
#   tests/NAME.SUFFIX            has to give NAME.expected, with NAME.input as input if there is one.
#                                NAME.expected comes from the usual compiler of the language
#   tests/rejected_NAME.SUFFIX   has to be rejected with status 1 and a message
#   tests/stopped_NAME.SUFFIX    has to stop with status 2 and a message
HOST := $(patsubst arm64,aarch64,$(shell uname -m))
ARCH := $(HOST)
B := build/$(ARCH)
S := $(FORTSEED)/build/$(ARCH)
export RUN := $(strip $(if $(filter $(ARCH),$(HOST)),,qemu-$(ARCH)) $(S)/starter)

.PHONY: all test clean
all: $(B)/$(STAGE)
.SECONDARY:

$(S)/f0:
	+$(MAKE) -C $(FORTSEED) ARCH=$(ARCH) all

$(B)/$(STAGE): build/host $(SOURCES) $(S)/f0
	@mkdir -p $(B)
	cat $(SOURCES) | build/host > $@.a2
	cat $@.a2 $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@

T := $(B)/tests
test: $(patsubst tests/%.$(SUFFIX),$(T)/%.passed,$(wildcard tests/*.$(SUFFIX))) $(B)/same
	@echo "$(STAGE) translates itself to the same bytes and $(words $(filter $(T)/%,$^)) test programs correctly on $(ARCH)"

$(B)/same: $(B)/$(STAGE)
	cat $(SOURCES) | $(RUN) $< | cmp - $<.a2
	@touch $@

$(T)/rejected_%.passed: tests/rejected_%.$(SUFFIX) $(B)/$(STAGE)
	@mkdir -p $(@D)
	$(RUN) $(B)/$(STAGE) < $< > /dev/null 2> $@.error; test $$? = 1
	@test -s $@.error
	@touch $@

$(T)/%.program: tests/%.$(SUFFIX) $(B)/$(STAGE)
	@mkdir -p $(@D)
	$(RUN) $(B)/$(STAGE) < $< > $@.a2
	cat $@.a2 $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@

$(T)/stopped_%.passed: $(T)/stopped_%.program
	timeout 20 $(RUN) $< < /dev/null > /dev/null 2> $@.error; test $$? = 2
	@test -s $@.error
	@touch $@

$(T)/%.passed: $(T)/%.program tests/%.expected
	timeout 20 $(RUN) $< < $(or $(wildcard tests/$*.input),/dev/null) > $@.output
	cmp $@.output tests/$*.expected
	@touch $@

clean:
	rm -rf build
