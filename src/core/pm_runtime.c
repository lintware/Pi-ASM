#include "pi_metal.h"
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/time.h>

_Static_assert(offsetof(pm_arena_t, base) == 0, "pm_arena_t.base");
_Static_assert(offsetof(pm_arena_t, offset) == 8, "pm_arena_t.offset");
_Static_assert(offsetof(pm_arena_t, capacity) == 16, "pm_arena_t.capacity");
_Static_assert(offsetof(pm_arena_t, peak) == 24, "pm_arena_t.peak");

_Static_assert(offsetof(pm_slab_t, head) == 0, "pm_slab_t.head");
_Static_assert(offsetof(pm_slab_t, stride) == 8, "pm_slab_t.stride");
_Static_assert(offsetof(pm_slab_t, capacity) == 16, "pm_slab_t.capacity");
_Static_assert(offsetof(pm_slab_t, storage) == 24, "pm_slab_t.storage");
_Static_assert(offsetof(pm_slab_t, active_count) == 32, "pm_slab_t.active_count");

_Static_assert(offsetof(pm_spsc_ring_t, mask) == 0, "pm_spsc_ring_t.mask");
_Static_assert(offsetof(pm_spsc_ring_t, slots) == 8, "pm_spsc_ring_t.slots");
_Static_assert(offsetof(pm_spsc_ring_t, head) == 128, "pm_spsc_ring_t.head");
_Static_assert(offsetof(pm_spsc_ring_t, tail) == 256, "pm_spsc_ring_t.tail");

_Static_assert(offsetof(pm_mpmc_slot_t, seq) == 0, "pm_mpmc_slot_t.seq");
_Static_assert(offsetof(pm_mpmc_slot_t, data) == 8, "pm_mpmc_slot_t.data");
_Static_assert(sizeof(pm_mpmc_slot_t) == 16, "pm_mpmc_slot_t size");
_Static_assert(offsetof(pm_mpmc_ring_t, mask) == 0, "pm_mpmc_ring_t.mask");
_Static_assert(offsetof(pm_mpmc_ring_t, slots) == 8, "pm_mpmc_ring_t.slots");
_Static_assert(offsetof(pm_mpmc_ring_t, enqueue_pos) == 128, "pm_mpmc_ring_t.enqueue_pos");
_Static_assert(offsetof(pm_mpmc_ring_t, dequeue_pos) == 256, "pm_mpmc_ring_t.dequeue_pos");

_Static_assert(offsetof(pm_ws_deque_t, mask) == 0, "pm_ws_deque_t.mask");
_Static_assert(offsetof(pm_ws_deque_t, slots) == 8, "pm_ws_deque_t.slots");
_Static_assert(offsetof(pm_ws_deque_t, bottom) == 128, "pm_ws_deque_t.bottom");
_Static_assert(offsetof(pm_ws_deque_t, top) == 256, "pm_ws_deque_t.top");

_Static_assert(offsetof(pm_tool_slot_t, hash) == 0, "pm_tool_slot_t.hash");
_Static_assert(offsetof(pm_tool_slot_t, name) == 8, "pm_tool_slot_t.name");
_Static_assert(offsetof(pm_tool_slot_t, name_len) == 16, "pm_tool_slot_t.name_len");
_Static_assert(offsetof(pm_tool_slot_t, tool_index) == 20, "pm_tool_slot_t.tool_index");
_Static_assert(sizeof(pm_tool_slot_t) == 32, "pm_tool_slot_t size");

_Static_assert(offsetof(pm_tool_table_t, slots) == 0, "pm_tool_table_t.slots");
_Static_assert(offsetof(pm_tool_table_t, mask) == 8, "pm_tool_table_t.mask");
_Static_assert(offsetof(pm_tool_table_t, count) == 16, "pm_tool_table_t.count");

_Static_assert(sizeof(pm_cell_t) == 16, "pm_cell_t size");

static double g_ns_per_tick = 0.0;

static void ensure_freq_init(void) {
    if (g_ns_per_tick == 0.0) {
        uint64_t freq = pm_cntfrq();
        g_ns_per_tick = freq > 0 ? (1e9 / (double)freq) : 1.0;
    }
}

double pm_ticks_to_ns(uint64_t ticks) {
    ensure_freq_init();
    return (double)ticks * g_ns_per_tick;
}

double pm_ticks_to_ms(uint64_t ticks) {
    return pm_ticks_to_ns(ticks) * 1e-6;
}

uint64_t pm_now_ms(void) {
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return (uint64_t)tv.tv_sec * 1000u + (uint64_t)(tv.tv_usec / 1000);
}

int pm_arena_init(pm_arena_t *arena, size_t capacity) {
    void *mem = NULL;
    if (posix_memalign(&mem, PM_CACHELINE, capacity) != 0) return -1;
    arena->base = (uint8_t *)mem;
    arena->offset = 0;
    arena->capacity = capacity;
    arena->peak = 0;
    return 0;
}

void pm_arena_destroy(pm_arena_t *arena) {
    free(arena->base);
    memset(arena, 0, sizeof(*arena));
}

int pm_slab_init(pm_slab_t *slab, size_t stride, size_t capacity) {
    if (stride < sizeof(uint64_t)) stride = sizeof(uint64_t);
    stride = (stride + 15u) & ~15u;
    void *mem = NULL;
    if (posix_memalign(&mem, PM_CACHELINE, stride * capacity) != 0) return -1;
    uint8_t *base = (uint8_t *)mem;
    for (size_t i = 0; i < capacity; i++) {
        uint8_t *node = base + i * stride;
        uint64_t next = (i + 1 < capacity) ? ((uint64_t)(uintptr_t)(base + (i + 1) * stride) & 0x0000ffffffffffffULL) : 0ULL;
        memcpy(node, &next, sizeof(next));
    }
    uint64_t first = capacity > 0 ? ((uint64_t)(uintptr_t)base & 0x0000ffffffffffffULL) : 0ULL;
    atomic_store_explicit(&slab->head, first, memory_order_release);
    slab->stride = stride;
    slab->capacity = capacity;
    slab->storage = base;
    atomic_store_explicit(&slab->active_count, 0, memory_order_release);
    return 0;
}

void pm_slab_destroy(pm_slab_t *slab) {
    free(slab->storage);
    memset(slab, 0, sizeof(*slab));
}

int pm_spsc_init(pm_spsc_ring_t *ring, size_t capacity_pow2) {
    if (capacity_pow2 < 2 || (capacity_pow2 & (capacity_pow2 - 1)) != 0) return -1;
    void *mem = NULL;
    if (posix_memalign(&mem, PM_CACHELINE, capacity_pow2 * sizeof(uint64_t)) != 0) return -1;
    memset(mem, 0, capacity_pow2 * sizeof(uint64_t));
    ring->mask = capacity_pow2 - 1;
    ring->slots = (uint64_t *)mem;
    atomic_store_explicit(&ring->head, 0, memory_order_relaxed);
    atomic_store_explicit(&ring->tail, 0, memory_order_relaxed);
    return 0;
}

void pm_spsc_destroy(pm_spsc_ring_t *ring) {
    free(ring->slots);
    memset(ring, 0, sizeof(*ring));
}

int pm_mpmc_init(pm_mpmc_ring_t *ring, size_t capacity_pow2) {
    if (capacity_pow2 < 2 || (capacity_pow2 & (capacity_pow2 - 1)) != 0) return -1;
    void *mem = NULL;
    if (posix_memalign(&mem, PM_CACHELINE, capacity_pow2 * sizeof(pm_mpmc_slot_t)) != 0) return -1;
    pm_mpmc_slot_t *slots = (pm_mpmc_slot_t *)mem;
    for (size_t i = 0; i < capacity_pow2; i++) {
        atomic_store_explicit(&slots[i].seq, i, memory_order_relaxed);
        slots[i].data = 0;
    }
    ring->mask = capacity_pow2 - 1;
    ring->slots = slots;
    atomic_store_explicit(&ring->enqueue_pos, 0, memory_order_relaxed);
    atomic_store_explicit(&ring->dequeue_pos, 0, memory_order_relaxed);
    return 0;
}

void pm_mpmc_destroy(pm_mpmc_ring_t *ring) {
    free(ring->slots);
    memset(ring, 0, sizeof(*ring));
}

int pm_ws_init(pm_ws_deque_t *deque, size_t capacity_pow2) {
    if (capacity_pow2 < 2 || (capacity_pow2 & (capacity_pow2 - 1)) != 0) return -1;
    void *mem = NULL;
    if (posix_memalign(&mem, PM_CACHELINE, capacity_pow2 * sizeof(uint64_t)) != 0) return -1;
    memset(mem, 0, capacity_pow2 * sizeof(uint64_t));
    deque->mask = capacity_pow2 - 1;
    deque->slots = (uint64_t *)mem;
    atomic_store_explicit(&deque->bottom, 0, memory_order_relaxed);
    atomic_store_explicit(&deque->top, 0, memory_order_relaxed);
    return 0;
}

void pm_ws_destroy(pm_ws_deque_t *deque) {
    free(deque->slots);
    memset(deque, 0, sizeof(*deque));
}

void pm_buf_init(pm_buf_t *b, size_t initial_cap) {
    if (initial_cap < 64) initial_cap = 64;
    b->data = (char *)malloc(initial_cap);
    b->len = 0;
    b->cap = b->data ? initial_cap : 0;
    if (b->data) b->data[0] = '\0';
}

void pm_buf_free(pm_buf_t *b) {
    free(b->data);
    b->data = NULL;
    b->len = 0;
    b->cap = 0;
}

void pm_buf_clear(pm_buf_t *b) {
    b->len = 0;
    if (b->data) b->data[0] = '\0';
}

void pm_buf_reserve(pm_buf_t *b, size_t extra) {
    size_t need = b->len + extra + 1;
    if (need <= b->cap) return;
    size_t ncap = b->cap ? b->cap : 64;
    while (ncap < need) ncap <<= 1;
    char *nd = (char *)realloc(b->data, ncap);
    if (!nd) return;
    b->data = nd;
    b->cap = ncap;
}

void pm_buf_append(pm_buf_t *b, const char *s, size_t len) {
    if (len == 0) return;
    pm_buf_reserve(b, len);
    memcpy(b->data + b->len, s, len);
    b->len += len;
    b->data[b->len] = '\0';
}

void pm_buf_append_cstr(pm_buf_t *b, const char *s) {
    if (!s) return;
    pm_buf_append(b, s, strlen(s));
}

void pm_buf_append_char(pm_buf_t *b, char c) {
    pm_buf_reserve(b, 1);
    b->data[b->len++] = c;
    b->data[b->len] = '\0';
}

void pm_buf_append_u64(pm_buf_t *b, uint64_t v) {
    char tmp[32];
    if (v <= UINT32_MAX) {
        size_t n = pm_u32_to_ascii_asm(tmp, (uint32_t)v);
        pm_buf_append(b, tmp, n);
        return;
    }
    int n = snprintf(tmp, sizeof(tmp), "%llu", (unsigned long long)v);
    if (n > 0) pm_buf_append(b, tmp, (size_t)n);
}

void pm_buf_append_i64(pm_buf_t *b, int64_t v) {
    if (v < 0) {
        pm_buf_append_char(b, '-');
        pm_buf_append_u64(b, (uint64_t)(-(v + 1)) + 1u);
    } else {
        pm_buf_append_u64(b, (uint64_t)v);
    }
}

void pm_buf_append_json_str(pm_buf_t *b, const char *s, size_t len) {
    pm_buf_reserve(b, len * 6 + 2);
    b->data[b->len++] = '"';
    size_t written = pm_json_escape_copy(b->data + b->len, b->cap - b->len - 2, s, len);
    b->len += written;
    b->data[b->len++] = '"';
    b->data[b->len] = '\0';
}
