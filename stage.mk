# Rules for the repositories of the other languages. Their Makefile sets
#   STAGE     name of the compiler, for example c2
#   SOURCES   its files, in the order in which they are translated
#   SUFFIX    of the test programs in tests/, for example c
# and gives a rule for build/host, the same compiler built by the usual compiler of the language or by the stage before.
HOST := $(patsubst arm64,aarch64,$(shell uname -m))
ARCH := $(HOST)
B := build/$(ARCH)
S := $(FORTSEED)/build/$(ARCH)
export RUN := $(strip $(if $(filter $(ARCH),$(HOST)),,qemu-$(ARCH)) $(S)/starter)

.PHONY: all test clean
all: $(B)/$(STAGE)

$(S)/f0:
	+$(MAKE) -C $(FORTSEED) ARCH=$(ARCH) all

$(B)/$(STAGE): build/host $(SOURCES) $(S)/f0
	@mkdir -p $(B)
	cat $(SOURCES) | build/host > $@.a2
	cat $@.a2 $(FORTSEED)/runtime.a2 | $(RUN) $(S)/a2 > $@.new && mv $@.new $@

test: $(B)/$(STAGE)
	cat $(SOURCES) | $(RUN) $< | cmp - $<.a2
	sh $(FORTSEED)/stage.sh $< $(S)/a2 $(SUFFIX)
	@echo "$(STAGE) translates itself to the same bytes on $(ARCH)"

clean:
	rm -rf build
