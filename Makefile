CC := clang
BUILD := build
TARGET := $(BUILD)/pi-metal
TEST_BIN := $(BUILD)/pi-metal-test
BENCH_BIN := $(BUILD)/pi-metal-bench

COMMON_FLAGS := -std=c11 -mcpu=native -D_FORTIFY_SOURCE=0 -fomit-frame-pointer -fno-math-errno -fvisibility=hidden -ffunction-sections -fdata-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -Wall -Wextra -Wpedantic -Werror -Iinclude -I$(BUILD)
SIZE_FLAGS := -Oz -flto -moutline -fno-stack-protector $(COMMON_FLAGS)
JSON_FLAGS := -O2 -flto -fno-stack-protector $(COMMON_FLAGS)
FAST_FLAGS := -O3 -flto $(COMMON_FLAGS)
ASFLAGS := -march=armv8.2-a+lse+crc+simd
LINK_LIBS := -lobjc -lz -framework Metal
LDFLAGS_PROD := -Oz -flto -moutline -fomit-frame-pointer -mcpu=native -Wl,-mllvm,-machine-outliner-reruns=3 -Wl,-dead_strip -Wl,-S -Wl,-x -Wl,-exported_symbol,_main -Wl,-no_function_starts -Wl,-no_data_in_code_info $(LINK_LIBS)
LDFLAGS_DEV := -O2 -flto -mcpu=native -Wl,-dead_strip -Wl,-x $(LINK_LIBS)

ASM_SRCS := $(wildcard src/asm/*.S)
CORE_SRCS := $(wildcard src/core/*.c)
METAL_SRC := src/metal/pm_metal.c

ASM_OBJS := $(patsubst src/asm/%.S,$(BUILD)/asm_%.o,$(ASM_SRCS))
CORE_OBJS := $(patsubst src/core/%.c,$(BUILD)/core_%.o,$(CORE_SRCS))
METAL_OBJ := $(BUILD)/metal_pm_metal.o
MAIN_OBJ := $(BUILD)/src_main.o
TEST_OBJS := $(BUILD)/test_pi_ported.o $(BUILD)/test_main.o
BENCH_OBJS := $(BUILD)/bench_pm_bench.o $(BUILD)/bench_main.o

.PHONY: all clean test bench

all: $(TARGET) $(TEST_BIN) $(BENCH_BIN)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/pm_metal_blob_z.h: src/metal/pm_kernels.metal src/metal/pack_metal.py | $(BUILD)
	python3 src/metal/pack_metal.py src/metal/pm_kernels.metal $@

$(BUILD)/asm_%.o: src/asm/%.S | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/core_pm_json.o: src/core/pm_json.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/core_%.o: src/core/%.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(MAIN_OBJ): src/main.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(METAL_OBJ): $(METAL_SRC) $(BUILD)/pm_metal_blob_z.h | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_pi_ported.o: tests/test_pi_ported.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/test_main.o: tests/test_main.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(BUILD)/bench_pm_bench.o: bench/pm_bench.c | $(BUILD)
	$(CC) $(FAST_FLAGS) -c $< -o $@

$(BUILD)/bench_main.o: bench/bench_main.c | $(BUILD)
	$(CC) $(SIZE_FLAGS) -c $< -o $@

$(TARGET): $(ASM_OBJS) $(CORE_OBJS) $(METAL_OBJ) $(MAIN_OBJ)
	$(CC) $^ $(LDFLAGS_PROD) -o $@

$(TEST_BIN): $(ASM_OBJS) $(CORE_OBJS) $(METAL_OBJ) $(TEST_OBJS)
	$(CC) $^ $(LDFLAGS_DEV) -o $@

$(BENCH_BIN): $(ASM_OBJS) $(CORE_OBJS) $(METAL_OBJ) $(BENCH_OBJS)
	$(CC) $^ $(LDFLAGS_DEV) -o $@

test: $(TEST_BIN)
	./$(TEST_BIN)

bench: $(BENCH_BIN)
	./$(BENCH_BIN) all

clean:
	rm -rf $(BUILD)
