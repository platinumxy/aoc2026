CLANG ?= clang
LLVM_LINK ?= llvm-link
BUILD_DIR := $(CURDIR)/build
COMMANDS := build run build_opt run_opt clean
LLVM_ARCH_FLAGS := -m64 -Wno-override-module -ffunction-sections -fdata-sections
LINK_FLAGS := -Wl,--gc-sections
OPT_FLAGS := -O3 -ffast-math -march=native -mtune=native -flto -fno-plt
HOST_ARCH := $(shell uname -m 2>/dev/null)
DAY_INPUT := $(or $(DAY),$(filter-out $(COMMANDS),$(MAKECMDGOALS)))
DAY_DIR := $(if $(filter day%,$(DAY_INPUT)),$(DAY_INPUT),day$(DAY_INPUT))
PROGRAM := $(notdir $(patsubst %/,%,$(DAY_DIR)))
DAY_SOURCES := $(wildcard $(DAY_DIR)/*.ll)
SHARED_SOURCES := $(addprefix $(CURDIR)/,$(wildcard shared/*.ll))

.PHONY: $(COMMANDS)

ifneq ($(strip $(DAY_INPUT)),)
.PHONY: $(DAY_INPUT)
$(DAY_INPUT):
	@:
endif

ifeq ($(filter x86_64 amd64,$(HOST_ARCH)),)
$(error This project supports x86-64 Linux only)
endif

build:
	@test -n "$(DAY_INPUT)" || { echo "Usage: make build <day-number>"; exit 2; }
	@test -d "$(DAY_DIR)" || { echo "Day folder not found: $(DAY_DIR)"; exit 2; }
	@test -n "$(DAY_SOURCES)" || { echo "No .ll files found in $(DAY_DIR)"; exit 2; }
	@mkdir -p "$(BUILD_DIR)"
	@cd "$(DAY_DIR)" && $(LLVM_LINK) *.ll $(SHARED_SOURCES) -o "$(BUILD_DIR)/$(PROGRAM).bc"
	@$(CLANG) $(LLVM_ARCH_FLAGS) -O0 $(LINK_FLAGS) "$(BUILD_DIR)/$(PROGRAM).bc" -o "$(BUILD_DIR)/$(PROGRAM)"

build_opt:
	@test -n "$(DAY_INPUT)" || { echo "Usage: make build_opt <day-number>"; exit 2; }
	@test -d "$(DAY_DIR)" || { echo "Day folder not found: $(DAY_DIR)"; exit 2; }
	@test -n "$(DAY_SOURCES)" || { echo "No .ll files found in $(DAY_DIR)"; exit 2; }
	@mkdir -p "$(BUILD_DIR)"
	@cd "$(DAY_DIR)" && $(LLVM_LINK) *.ll $(SHARED_SOURCES) -o "$(BUILD_DIR)/$(PROGRAM).bc"
	@$(CLANG) $(LLVM_ARCH_FLAGS) $(OPT_FLAGS) $(LINK_FLAGS) "$(BUILD_DIR)/$(PROGRAM).bc" -o "$(BUILD_DIR)/$(PROGRAM)"

run: build
	@cd "$(DAY_DIR)" && "$(BUILD_DIR)/$(PROGRAM)"

run_opt: build_opt
	@cd "$(DAY_DIR)" && "$(BUILD_DIR)/$(PROGRAM)"

clean:
	@rm -rf "$(BUILD_DIR)"
