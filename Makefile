TARGET_OS ?= $(shell uname -s)
TARGET_ARCH ?= $(shell uname -m)
BUILD := build
TARGET := $(BUILD)/pi-metal
TEST_BIN := $(BUILD)/pi-metal-test
RESP_TEST_BIN := $(BUILD)/test-responses
CLOUDS_TEST_BIN := $(BUILD)/pi-metal-test-clouds
TEST_OAUTH_BIN := $(BUILD)/pi-metal-test-oauth
BENCH_BIN := $(BUILD)/pi-metal-bench

ifeq ($(TARGET_OS),Darwin)
CC := clang
ASM_DIR := src/asm
ABI_INC := include/pm_asm_abi.inc
PACK_COMMON_FLAGS :=
PROBE_LIB := $(BUILD)/probe.dylib
COMMON_FLAGS := -std=c11 -mcpu=native -D_FORTIFY_SOURCE=0 -fomit-frame-pointer -fno-math-errno -fvisibility=hidden -ffunction-sections -fdata-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -Wall -Wextra -Wpedantic -Werror -Iinclude -I$(BUILD)
SIZE_FLAGS := -Oz -flto -moutline -fno-stack-protector $(COMMON_FLAGS)
FAST_FLAGS := -O3 -flto $(COMMON_FLAGS)
ASFLAGS := -march=armv8.2-a+lse+crc+simd -Iinclude -I$(BUILD)
LINK_LIBS := -lobjc -lz -framework Metal
LDFLAGS_PROD := -Wl,-dead_strip -Wl,-S -Wl,-x -Wl,-exported_symbol,_main -Wl,-no_function_starts -Wl,-no_data_in_code_info $(LINK_LIBS)
LDFLAGS_DEV := -O2 -flto -mcpu=native -Wl,-dead_strip -Wl,-x $(LINK_LIBS)
METAL_DEPS := $(BUILD)/pm_metal_blob_z.inc
else
CC ?= gcc
PACK_COMMON_FLAGS := --elf
PROBE_LIB := $(BUILD)/probe.so
ifeq ($(TARGET_ARCH),riscv64)
ifeq ($(origin CC),default)
ifneq ($(shell uname -m),riscv64)
CC := riscv64-linux-gnu-gcc
endif
endif
ASM_DIR := src/asm_riscv64
ABI_INC := include/pm_asm_abi_linux_riscv64.inc
ASFLAGS := -fPIE -Wa,--noexecstack -Iinclude -I$(BUILD)
else
ASM_DIR := src/asm_x86_64
ABI_INC := include/pm_asm_abi_linux_x86_64.inc
ASFLAGS := -msse4.2 -fPIE -Wa,--noexecstack -Iinclude -I$(BUILD)
endif
COMMON_FLAGS := -std=c11 -D_GNU_SOURCE -D_FORTIFY_SOURCE=0 -fomit-frame-pointer -fno-math-errno -fvisibility=hidden -ffunction-sections -fdata-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -Wall -Wextra -Wpedantic -Werror -Iinclude -I$(BUILD)
SIZE_FLAGS := -Os -fno-stack-protector -fPIE $(COMMON_FLAGS)
FAST_FLAGS := -O3 -fPIE $(COMMON_FLAGS)
LINK_LIBS := -lz -lpthread -ldl -lutil
LDFLAGS_PROD := -pie -Wl,--gc-sections -Wl,-s -Wl,-z,noexecstack $(LINK_LIBS)
LDFLAGS_DEV := -O2 -pie -Wl,--gc-sections -Wl,-z,noexecstack $(LINK_LIBS)
METAL_DEPS :=
endif

ASM_SRCS := $(wildcard $(ASM_DIR)/*.S)
ASM_OBJS := $(patsubst $(ASM_DIR)/%.S,$(BUILD)/asm_%.o,$(ASM_SRCS))
ASM_LIB_OBJS := $(filter-out $(BUILD)/asm_pm_main.o,$(ASM_OBJS))
TEST_OBJS := $(BUILD)/test_pi_ported.o $(BUILD)/test_main.o
BENCH_OBJS := $(BUILD)/bench_pm_bench.o $(BUILD)/bench_main.o

.PHONY: all clean test test-responses test-clouds test-oauth bench check-pure-asm

all: $(TARGET) $(TEST_BIN) $(RESP_TEST_BIN) $(CLOUDS_TEST_BIN) $(TEST_OAUTH_BIN) $(BENCH_BIN)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/pm_metal_blob_z.inc: src/metal/pm_kernels.metal src/metal/pack_metal.py | $(BUILD)
	python3 src/metal/pack_metal.py src/metal/pm_kernels.metal $@

$(BUILD)/pm_common_blob_z.inc: src/asm/pack_common.py | $(BUILD)
	python3 src/asm/pack_common.py $(PACK_COMMON_FLAGS) $(BUILD)/pm_common_defs.inc $@

$(BUILD)/pm_common_defs.inc: $(BUILD)/pm_common_blob_z.inc
	@true

$(BUILD)/asm_pm_common.o: $(ASM_DIR)/pm_common.S $(BUILD)/pm_common_defs.inc $(BUILD)/pm_common_blob_z.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_responses.o: $(ASM_DIR)/pm_responses.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_tui_app.o: $(ASM_DIR)/pm_tui_app.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_metal.o: $(ASM_DIR)/pm_metal.S $(METAL_DEPS) $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_provider.o: $(ASM_DIR)/pm_provider.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_auth.o: $(ASM_DIR)/pm_auth.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_oauth.o: $(ASM_DIR)/pm_oauth.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_catalog.o: $(ASM_DIR)/pm_catalog.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_tools.o: $(ASM_DIR)/pm_tools.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_cli.o: $(ASM_DIR)/pm_cli.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_extension.o: $(ASM_DIR)/pm_extension.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_agent.o: $(ASM_DIR)/pm_agent.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_subagent.o: $(ASM_DIR)/pm_subagent.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_session.o: $(ASM_DIR)/pm_session.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_google.o: $(ASM_DIR)/pm_google.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_mistral.o: $(ASM_DIR)/pm_mistral.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_bedrock.o: $(ASM_DIR)/pm_bedrock.S $(BUILD)/pm_common_defs.inc $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_%.o: $(ASM_DIR)/%.S $(ABI_INC) | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/test_pi_ported.o: tests/test_pi_ported.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_main.o: tests/test_main.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_responses.o: tests/test_responses.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_clouds.o: tests/test_clouds.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_oauth.o: tests/test_oauth.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -DPM_OAUTH_STANDALONE_MAIN -c $< -o $@

$(BUILD)/bench_pm_bench.o: bench/pm_bench.c include/pi_metal.h | $(BUILD)
	$(CC) $(FAST_FLAGS) -c $< -o $@

$(BUILD)/bench_main.o: bench/bench_main.c include/pi_metal.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(TARGET): $(ASM_OBJS)
	$(CC) $^ $(LDFLAGS_PROD) -o $@

$(BUILD)/probe.dylib: tests/probe.S | $(BUILD)
	$(CC) -dynamiclib $< -o $@

$(BUILD)/probe.so: tests/probe.S | $(BUILD)
	$(CC) -shared -fPIC -Wa,--noexecstack $< -o $@

$(TEST_BIN): $(ASM_LIB_OBJS) $(TEST_OBJS) | $(PROBE_LIB)
	$(CC) $^ $(LDFLAGS_DEV) -o $@

$(RESP_TEST_BIN): $(ASM_LIB_OBJS) $(BUILD)/test_responses.o
	$(CC) $^ $(LDFLAGS_DEV) -o $@

$(CLOUDS_TEST_BIN): $(ASM_LIB_OBJS) $(BUILD)/test_clouds.o
	$(CC) $^ $(LDFLAGS_DEV) -o $@

$(TEST_OAUTH_BIN): $(ASM_LIB_OBJS) $(BUILD)/test_oauth.o
	$(CC) $^ $(LDFLAGS_DEV) -o $@

$(BENCH_BIN): $(ASM_LIB_OBJS) $(BENCH_OBJS)
	$(CC) $^ $(LDFLAGS_DEV) -o $@

check-pure-asm:
	@test -z "$$(find src -name '*.c' -o -name '*.m')" && echo "pure-asm verified: 0 C/ObjC files in src/"

TEST_RUNNER ?=

test: $(TEST_BIN) $(RESP_TEST_BIN) $(CLOUDS_TEST_BIN) $(TEST_OAUTH_BIN)
	$(TEST_RUNNER) ./$(TEST_BIN)
	$(TEST_RUNNER) ./$(RESP_TEST_BIN)
	$(TEST_RUNNER) ./$(CLOUDS_TEST_BIN)
	$(TEST_RUNNER) ./$(TEST_OAUTH_BIN)

test-responses: $(RESP_TEST_BIN)
	$(TEST_RUNNER) ./$(RESP_TEST_BIN)

test-clouds: $(CLOUDS_TEST_BIN)
	$(TEST_RUNNER) ./$(CLOUDS_TEST_BIN)

test-oauth: $(TEST_OAUTH_BIN)
	$(TEST_RUNNER) ./$(TEST_OAUTH_BIN)

bench: $(BENCH_BIN)
	$(TEST_RUNNER) ./$(BENCH_BIN) all

clean:
	rm -rf $(BUILD)
