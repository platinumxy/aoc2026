CLANG ?= clang
LLVM_LINK ?= llvm-link
BUILD_DIR := $(CURDIR)/build
COMMANDS := build run build_opt run_opt opt clean
LLVM_ARCH_FLAGS := -m64 -Wno-override-module -ffunction-sections -fdata-sections
LINK_FLAGS := -Wl,--gc-sections
OPT_FLAGS := -O3 -ffast-math -march=native -mtune=native -flto -fno-plt
HOST_ARCH := $(shell uname -m 2>/dev/null)
DAY_INPUT := $(or $(DAY),$(filter-out $(COMMANDS),$(MAKECMDGOALS)))
DAY_DIR := $(if $(filter day%,$(DAY_INPUT)),$(DAY_INPUT),day$(DAY_INPUT))
PROGRAM := $(notdir $(patsubst %/,%,$(DAY_DIR)))
DAY_SOURCES := $(wildcard $(DAY_DIR)/*.ll)
SHARED_SOURCES := $(addprefix $(CURDIR)/,$(wildcard shared/*.ll))
ALL_DAYS := $(patsubst %/,%,$(wildcard day*/))
OPT_DAYS := $(if $(strip $(DAY_INPUT)),$(DAY_DIR),$(ALL_DAYS))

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
	@test -n "$(DAY_INPUT)" || { echo "Usage: make build <day-number|all>"; exit 2; }
	@if [ "$(DAY_INPUT)" = all ]; then \
		test -n "$(ALL_DAYS)" || { echo "No day folders found"; exit 2; }; \
		set -e; \
		for day_dir in $(ALL_DAYS); do \
			$(MAKE) --no-print-directory build "$$day_dir"; \
		done; \
	else \
		test -d "$(DAY_DIR)" || { echo "Day folder not found: $(DAY_DIR)"; exit 2; }; \
		test -n "$(DAY_SOURCES)" || { echo "No .ll files found in $(DAY_DIR)"; exit 2; }; \
		mkdir -p "$(BUILD_DIR)"; \
		cd "$(DAY_DIR)" && $(LLVM_LINK) *.ll $(SHARED_SOURCES) -o "$(BUILD_DIR)/$(PROGRAM).bc"; \
		$(CLANG) $(LLVM_ARCH_FLAGS) -O0 $(LINK_FLAGS) "$(BUILD_DIR)/$(PROGRAM).bc" -o "$(BUILD_DIR)/$(PROGRAM)"; \
	fi

build_opt:
	@test -n "$(DAY_INPUT)" || { echo "Usage: make build_opt <day-number|all>"; exit 2; }
	@if [ "$(DAY_INPUT)" = all ]; then \
		test -n "$(ALL_DAYS)" || { echo "No day folders found"; exit 2; }; \
		set -e; \
		for day_dir in $(ALL_DAYS); do \
			$(MAKE) --no-print-directory build_opt "$$day_dir"; \
		done; \
	else \
		test -d "$(DAY_DIR)" || { echo "Day folder not found: $(DAY_DIR)"; exit 2; }; \
		test -n "$(DAY_SOURCES)" || { echo "No .ll files found in $(DAY_DIR)"; exit 2; }; \
		mkdir -p "$(BUILD_DIR)"; \
		cd "$(DAY_DIR)" && $(LLVM_LINK) *.ll $(SHARED_SOURCES) -o "$(BUILD_DIR)/$(PROGRAM).bc"; \
		$(CLANG) $(LLVM_ARCH_FLAGS) $(OPT_FLAGS) $(LINK_FLAGS) "$(BUILD_DIR)/$(PROGRAM).bc" -o "$(BUILD_DIR)/$(PROGRAM)"; \
	fi

opt:
	@test -n "$(OPT_DAYS)" || { echo "No day folders found"; exit 2; }
	@mkdir -p "$(BUILD_DIR)"
	@set -e; \
	for day_dir in $(OPT_DAYS); do \
		test -d "$$day_dir" || { echo "Day folder not found: $$day_dir"; exit 2; }; \
		set -- "$$day_dir"/*.ll; \
		test -e "$$1" || { echo "No .ll files found in $$day_dir"; exit 2; }; \
		day=$$(basename "$$day_dir"); \
		echo "Optimised IR: $(BUILD_DIR)/$$day.opt.ll"; \
		( cd "$$day_dir" && $(LLVM_LINK) *.ll $(SHARED_SOURCES) -o "$(BUILD_DIR)/$$day.bc" ); \
		$(CLANG) $(LLVM_ARCH_FLAGS) $(OPT_FLAGS) -S -emit-llvm "$(BUILD_DIR)/$$day.bc" -o "$(BUILD_DIR)/$$day.opt.ll"; \
	done

run: build
	@if [ "$(DAY_INPUT)" = all ]; then \
		set -e; \
		for day_dir in $(ALL_DAYS); do \
			day=$$(basename "$$day_dir"); \
			echo "Day $${day#day}:"; \
			( cd "$$day_dir" && "$(BUILD_DIR)/$$day" ); \
		done; \
	else \
		cd "$(DAY_DIR)" && "$(BUILD_DIR)/$(PROGRAM)"; \
	fi

run_opt: build_opt
	@if [ "$(DAY_INPUT)" = all ]; then \
		set -e; \
		for day_dir in $(ALL_DAYS); do \
			day=$$(basename "$$day_dir"); \
			echo "Day $${day#day}:"; \
			( cd "$$day_dir" && "$(BUILD_DIR)/$$day" ); \
		done; \
	else \
		cd "$(DAY_DIR)" && "$(BUILD_DIR)/$(PROGRAM)"; \
	fi

clean:
	@rm -rf "$(BUILD_DIR)"
