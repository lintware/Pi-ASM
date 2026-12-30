CC := clang
BUILD := build
TARGET := $(BUILD)/pi-metal
TEST_BIN := $(BUILD)/pi-metal-test
RESP_TEST_BIN := $(BUILD)/test-responses
CLOUDS_TEST_BIN := $(BUILD)/pi-metal-test-clouds
TEST_OAUTH_BIN := $(BUILD)/pi-metal-test-oauth
BENCH_BIN := $(BUILD)/pi-metal-bench

COMMON_FLAGS := -std=c11 -mcpu=native -D_FORTIFY_SOURCE=0 -fomit-frame-pointer -fno-math-errno -fvisibility=hidden -ffunction-sections -fdata-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -Wall -Wextra -Wpedantic -Werror -Iinclude -I$(BUILD)
SIZE_FLAGS := -Oz -flto -moutline -fno-stack-protector $(COMMON_FLAGS)
FAST_FLAGS := -O3 -flto $(COMMON_FLAGS)
ASFLAGS := -march=armv8.2-a+lse+crc+simd -Iinclude -I$(BUILD)
LINK_LIBS := -lobjc -lz -framework Metal
LDFLAGS_PROD := -Wl,-dead_strip -Wl,-S -Wl,-x -Wl,-exported_symbol,_main -Wl,-no_function_starts -Wl,-no_data_in_code_info $(LINK_LIBS)
LDFLAGS_DEV := -O2 -flto -mcpu=native -Wl,-dead_strip -Wl,-x $(LINK_LIBS)

ASM_SRCS := $(wildcard src/asm/*.S)
ASM_OBJS := $(patsubst src/asm/%.S,$(BUILD)/asm_%.o,$(ASM_SRCS))
ASM_LIB_OBJS := $(filter-out $(BUILD)/asm_pm_main.o,$(ASM_OBJS))
TEST_OBJS := $(BUILD)/test_pi_ported.o $(BUILD)/test_main.o
BENCH_OBJS := $(BUILD)/bench_pm_bench.o $(BUILD)/bench_main.o

.PHONY: all clean test test-responses test-clouds test-oauth bench check-pure-asm

all: $(TARGET) $(TEST_BIN) $(RESP_TEST_BIN) $(CLOUDS_TEST_BIN) $(TEST_OAUTH_BIN) $(BENCH_BIN)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/pm_metal_blob_z.inc: src/metal/pm_kernels.metal src/metal/pack_metal.py | $(BUILD)
	python3 src/metal/pack_metal.py src/metal/pm_kernels.metal $@

$(BUILD)/pm_prov_blob_z.inc: src/asm/pack_prov.py | $(BUILD)
	python3 src/asm/pack_prov.py $@

$(BUILD)/pm_auth_blob_z.inc: src/asm/pack_auth.py | $(BUILD)
	python3 src/asm/pack_auth.py $@

$(BUILD)/pm_oauth_blob_z.inc: src/asm/pack_oauth.py | $(BUILD)
	python3 src/asm/pack_oauth.py $@

$(BUILD)/pm_common_blob_z.inc: src/asm/pack_common.py | $(BUILD)
	python3 src/asm/pack_common.py $(BUILD)/pm_common_defs.inc $@

$(BUILD)/pm_common_defs.inc: $(BUILD)/pm_common_blob_z.inc
	@true

$(BUILD)/asm_pm_common.o: src/asm/pm_common.S $(BUILD)/pm_common_defs.inc $(BUILD)/pm_common_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_responses.o: src/asm/pm_responses.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_tui_app.o: src/asm/pm_tui_app.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/pm_clouds_blob_z.inc: src/asm/pack_clouds.py | $(BUILD)
	python3 src/asm/pack_clouds.py $@

$(BUILD)/asm_pm_metal.o: src/asm/pm_metal.S $(BUILD)/pm_metal_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_provider.o: src/asm/pm_provider.S $(BUILD)/pm_prov_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_auth.o: src/asm/pm_auth.S $(BUILD)/pm_auth_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_oauth.o: src/asm/pm_oauth.S $(BUILD)/pm_oauth_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_tools.o: src/asm/pm_tools.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_cli.o: src/asm/pm_cli.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_extension.o: src/asm/pm_extension.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_agent.o: src/asm/pm_agent.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_subagent.o: src/asm/pm_subagent.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_session.o: src/asm/pm_session.S $(BUILD)/pm_common_defs.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_google.o: src/asm/pm_google.S $(BUILD)/pm_clouds_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_mistral.o: src/asm/pm_mistral.S $(BUILD)/pm_clouds_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_pm_bedrock.o: src/asm/pm_bedrock.S $(BUILD)/pm_clouds_blob_z.inc include/pm_asm_abi.inc | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/asm_%.o: src/asm/%.S include/pm_asm_abi.inc | $(BUILD)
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

$(TEST_BIN): $(ASM_LIB_OBJS) $(TEST_OBJS) | $(BUILD)/probe.dylib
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

test: $(TEST_BIN) $(RESP_TEST_BIN) $(CLOUDS_TEST_BIN) $(TEST_OAUTH_BIN)
	./$(TEST_BIN)
	./$(RESP_TEST_BIN)
	./$(CLOUDS_TEST_BIN)
	./$(TEST_OAUTH_BIN)

test-responses: $(RESP_TEST_BIN)
	./$(RESP_TEST_BIN)

test-clouds: $(CLOUDS_TEST_BIN)
	./$(CLOUDS_TEST_BIN)

test-oauth: $(TEST_OAUTH_BIN)
	./$(TEST_OAUTH_BIN)

bench: $(BENCH_BIN)
	./$(BENCH_BIN) all

clean:
	rm -rf $(BUILD)
