CC := clang
BUILD := build
TARGET := $(BUILD)/pi-metal

CFLAGS := -O3 -std=c11 -mcpu=native -Wall -Wextra -Wpedantic -Werror -Iinclude -I$(BUILD)
OBJCFLAGS := -O3 -fobjc-arc -Wall -Wextra -Werror -Iinclude -I$(BUILD)
ASFLAGS := -march=armv8.2-a+lse+crc+simd
LDFLAGS := -lpthread -lm -framework Metal -framework Foundation

ASM_SRCS := $(wildcard src/asm/*.S)
CORE_SRCS := $(wildcard src/core/*.c) src/main.c
TEST_SRCS := $(wildcard tests/*.c)
BENCH_SRCS := $(wildcard bench/*.c)

ASM_OBJS := $(patsubst src/asm/%.S,$(BUILD)/asm_%.o,$(ASM_SRCS))
CORE_OBJS := $(patsubst %.c,$(BUILD)/%.o,$(subst /,_,$(CORE_SRCS)))
TEST_OBJS := $(patsubst tests/%.c,$(BUILD)/test_%.o,$(TEST_SRCS))
BENCH_OBJS := $(patsubst bench/%.c,$(BUILD)/bench_%.o,$(BENCH_SRCS))
METAL_OBJ := $(BUILD)/metal_pm_metal.o

.PHONY: all clean test bench

all: $(TARGET)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/pm_kernels_src.h: src/metal/pm_kernels.metal | $(BUILD)
	python3 -c 'import sys; d=open(sys.argv[1],"rb").read(); o=open(sys.argv[2],"w"); o.write("static const unsigned char pm_kernels_metal_src[] = {\n"); [o.write(",".join(str(b) for b in d[i:i+20])+",\n") for i in range(0,len(d),20)]; o.write("0};\n")' $< $@

$(BUILD)/asm_%.o: src/asm/%.S | $(BUILD)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD)/src_core_%.o: src/core/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/src_main.o: src/main.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/test_%.o: tests/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/bench_%.o: bench/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(METAL_OBJ): src/metal/pm_metal.m $(BUILD)/pm_kernels_src.h | $(BUILD)
	$(CC) $(OBJCFLAGS) -c $< -o $@

$(TARGET): $(ASM_OBJS) $(CORE_OBJS) $(TEST_OBJS) $(BENCH_OBJS) $(METAL_OBJ)
	$(CC) $^ $(LDFLAGS) -o $@

test: $(TARGET)
	./$(TARGET) --test

bench: $(TARGET)
	./$(TARGET) --bench

clean:
	rm -rf $(BUILD)
