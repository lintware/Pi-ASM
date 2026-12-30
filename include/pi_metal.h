#ifndef PI_METAL_H
#define PI_METAL_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdatomic.h>

#ifdef __cplusplus
extern "C" {
#endif

#define PM_CACHELINE 128
#define PM_DEFAULT_MAX_LINES 2000
#define PM_DEFAULT_MAX_BYTES (50 * 1024)
#define PM_GREP_MAX_LINE_CHARS 500
#define PM_GREP_DEFAULT_LIMIT 100
#define PM_LS_DEFAULT_LIMIT 500
#define PM_FIND_DEFAULT_LIMIT 1000
#define PM_MAX_TOOLS 64
#define PM_MAX_TOOL_CALLS 128

typedef struct {
    const char *ptr;
    size_t len;
} pm_str_t;

typedef struct {
    uint8_t *base;
    uint64_t offset;
    uint64_t capacity;
    uint64_t peak;
} pm_arena_t;

typedef struct {
    _Alignas(PM_CACHELINE) _Atomic(uint64_t) head;
    uint64_t stride;
    uint64_t capacity;
    uint8_t *storage;
    _Atomic(uint64_t) active_count;
} pm_slab_t;

typedef struct {
    uint64_t mask;
    uint64_t *slots;
    _Alignas(PM_CACHELINE) _Atomic(uint64_t) head;
    _Alignas(PM_CACHELINE) _Atomic(uint64_t) tail;
} pm_spsc_ring_t;

typedef struct {
    _Atomic(uint64_t) seq;
    uint64_t data;
} pm_mpmc_slot_t;

typedef struct {
    uint64_t mask;
    pm_mpmc_slot_t *slots;
    _Alignas(PM_CACHELINE) _Atomic(uint64_t) enqueue_pos;
    _Alignas(PM_CACHELINE) _Atomic(uint64_t) dequeue_pos;
} pm_mpmc_ring_t;

typedef struct {
    uint64_t mask;
    uint64_t *slots;
    _Alignas(PM_CACHELINE) _Atomic(int64_t) bottom;
    _Alignas(PM_CACHELINE) _Atomic(int64_t) top;
} pm_ws_deque_t;

typedef struct {
    uint64_t hash;
    const char *name;
    uint32_t name_len;
    uint32_t tool_index;
    uint64_t pad;
} pm_tool_slot_t;

typedef struct {
    pm_tool_slot_t *slots;
    uint64_t mask;
    uint64_t count;
} pm_tool_table_t;

typedef struct {
    uint32_t ch;
    uint32_t fg;
    uint32_t bg;
    uint16_t attrs;
    uint16_t width;
} pm_cell_t;

#define PM_COLOR_DEFAULT 0xFF000000u
#define PM_ATTR_BOLD 0x0001u
#define PM_ATTR_DIM 0x0002u
#define PM_ATTR_ITALIC 0x0004u
#define PM_ATTR_UNDERLINE 0x0008u
#define PM_ATTR_REVERSE 0x0010u

uint64_t pm_cntvct(void);
uint64_t pm_cntfrq(void);
void *pm_arena_alloc(pm_arena_t *arena, uint64_t size, uint64_t align);
void pm_arena_reset(pm_arena_t *arena);
void *pm_slab_alloc(pm_slab_t *slab);
void pm_slab_free(pm_slab_t *slab, void *ptr);

uint64_t pm_fnv1a64(const void *data, size_t len);
uint64_t pm_wyhash64(const void *data, size_t len);
uint32_t pm_crc32c_hw(const void *data, size_t len, uint32_t seed);
const uint8_t *pm_neon_memchr(const uint8_t *ptr, size_t len, uint8_t needle);
size_t pm_neon_count_byte(const uint8_t *ptr, size_t len, uint8_t needle);
int pm_neon_memeq(const void *a, const void *b, size_t len);
int64_t pm_neon_find_substr(const uint8_t *haystack, size_t hlen, const uint8_t *needle, size_t nlen);
void pm_neon_to_lower(uint8_t *dst, const uint8_t *src, size_t len);

int pm_spsc_push(pm_spsc_ring_t *ring, uint64_t val);
int pm_spsc_pop(pm_spsc_ring_t *ring, uint64_t *out);
int pm_mpmc_push(pm_mpmc_ring_t *ring, uint64_t val);
int pm_mpmc_pop(pm_mpmc_ring_t *ring, uint64_t *out);
int pm_ws_push(pm_ws_deque_t *deque, uint64_t task);
int pm_ws_pop(pm_ws_deque_t *deque, uint64_t *out);
int pm_ws_steal(pm_ws_deque_t *deque, uint64_t *out);

size_t pm_neon_json_scan(const uint8_t *buf, size_t len, uint32_t *out_pos, size_t max_pos);
int64_t pm_neon_json_str_end(const uint8_t *buf, size_t len);
int64_t pm_neon_sse_scan_line(const uint8_t *buf, size_t len);
size_t pm_json_escape_copy(char *dst, size_t dst_cap, const char *src, size_t src_len);

int32_t pm_tool_dispatch_asm(const pm_tool_table_t *table, uint64_t hash, const char *name, uint32_t len);

size_t pm_neon_cell_diff(const pm_cell_t *prev, const pm_cell_t *curr, size_t count, uint32_t *out_dirty, size_t max_dirty);
size_t pm_u32_to_ascii_asm(char *dst, uint32_t val);

typedef struct {
    pm_arena_t arena;
    uint8_t *backing;
} pm_arena_owner_t;

int pm_arena_init(pm_arena_t *arena, size_t capacity);
void pm_arena_destroy(pm_arena_t *arena);
int pm_slab_init(pm_slab_t *slab, size_t stride, size_t capacity);
void pm_slab_destroy(pm_slab_t *slab);
int pm_spsc_init(pm_spsc_ring_t *ring, size_t capacity_pow2);
void pm_spsc_destroy(pm_spsc_ring_t *ring);
int pm_mpmc_init(pm_mpmc_ring_t *ring, size_t capacity_pow2);
void pm_mpmc_destroy(pm_mpmc_ring_t *ring);
int pm_ws_init(pm_ws_deque_t *deque, size_t capacity_pow2);
void pm_ws_destroy(pm_ws_deque_t *deque);

double pm_ticks_to_ns(uint64_t ticks);
double pm_ticks_to_ms(uint64_t ticks);
uint64_t pm_now_ms(void);

typedef enum {
    PM_JSON_NULL = 0,
    PM_JSON_BOOL = 1,
    PM_JSON_NUMBER = 2,
    PM_JSON_STRING = 3,
    PM_JSON_ARRAY = 4,
    PM_JSON_OBJECT = 5
} pm_json_type_t;

typedef struct pm_json_val pm_json_val_t;

typedef struct {
    pm_str_t key;
    pm_json_val_t *val;
} pm_json_kv_t;

struct pm_json_val {
    pm_json_type_t type;
    union {
        bool b;
        double num;
        pm_str_t str;
        struct {
            pm_json_val_t **items;
            size_t count;
            size_t cap;
        } arr;
        struct {
            pm_json_kv_t *entries;
            size_t count;
            size_t cap;
        } obj;
    } v;
};

typedef struct {
    char *data;
    size_t len;
    size_t cap;
} pm_buf_t;

void pm_buf_init(pm_buf_t *b, size_t initial_cap);
void pm_buf_free(pm_buf_t *b);
void pm_buf_clear(pm_buf_t *b);
void pm_buf_reserve(pm_buf_t *b, size_t extra);
void pm_buf_append(pm_buf_t *b, const char *s, size_t len);
void pm_buf_append_cstr(pm_buf_t *b, const char *s);
void pm_buf_append_char(pm_buf_t *b, char c);
void pm_buf_append_u64(pm_buf_t *b, uint64_t v);
void pm_buf_append_i64(pm_buf_t *b, int64_t v);
void pm_buf_append_json_str(pm_buf_t *b, const char *s, size_t len);
void pm_buf_append_fmt(pm_buf_t *b, const char *fmt, ...);
int pm_write_all(int fd, const void *buf, size_t len);
size_t pm_utf8_encode(uint32_t cp, char *out);
size_t pm_utf8_decode(const char *s, size_t len, uint32_t *cp);

pm_json_val_t *pm_json_parse(pm_arena_t *arena, const char *src, size_t len, const char **err_out);
pm_json_val_t *pm_json_parse_streaming(pm_arena_t *arena, const char *src, size_t len);
pm_json_val_t *pm_json_obj_get(const pm_json_val_t *obj, const char *key);
bool pm_json_get_str(const pm_json_val_t *obj, const char *key, pm_str_t *out);
bool pm_json_get_num(const pm_json_val_t *obj, const char *key, double *out);
bool pm_json_get_bool(const pm_json_val_t *obj, const char *key, bool *out);
void pm_json_stringify(const pm_json_val_t *val, pm_buf_t *out);

typedef struct {
    char *event;
    char *data;
    size_t data_len;
} pm_sse_event_t;

typedef struct {
    pm_buf_t pending;
    pm_buf_t event_name;
    pm_buf_t data_buf;
    bool has_event;
    bool has_data;
    bool skip_leading_lf;
} pm_sse_decoder_t;

void pm_sse_init(pm_sse_decoder_t *dec);
void pm_sse_free(pm_sse_decoder_t *dec);
size_t pm_sse_push(pm_sse_decoder_t *dec, const char *chunk, size_t len, pm_sse_event_t *out, size_t max_out);
size_t pm_sse_end(pm_sse_decoder_t *dec, pm_sse_event_t *out, size_t max_out);
void pm_sse_event_free(pm_sse_event_t *ev);

typedef struct {
    pm_buf_t pending;
} pm_jsonl_reader_t;

typedef void (*pm_jsonl_line_cb)(const char *line, size_t len, void *ctx);

void pm_jsonl_init(pm_jsonl_reader_t *r);
void pm_jsonl_free(pm_jsonl_reader_t *r);
void pm_jsonl_push(pm_jsonl_reader_t *r, const char *chunk, size_t len, pm_jsonl_line_cb cb, void *ctx);
void pm_jsonl_end(pm_jsonl_reader_t *r, pm_jsonl_line_cb cb, void *ctx);

typedef enum {
    PM_TRUNC_NONE = 0,
    PM_TRUNC_LINES = 1,
    PM_TRUNC_BYTES = 2
} pm_trunc_by_t;

typedef struct {
    char *content;
    size_t content_len;
    bool truncated;
    pm_trunc_by_t truncated_by;
    size_t total_lines;
    size_t total_bytes;
    size_t output_lines;
    size_t output_bytes;
    bool last_line_partial;
    bool first_line_exceeds_limit;
    size_t max_lines;
    size_t max_bytes;
} pm_trunc_result_t;

void pm_trunc_free(pm_trunc_result_t *r);
pm_trunc_result_t pm_truncate_head(const char *content, size_t len, size_t max_lines, size_t max_bytes);
pm_trunc_result_t pm_truncate_tail(const char *content, size_t len, size_t max_lines, size_t max_bytes);
char *pm_truncate_line(const char *line, size_t len, size_t max_chars, bool *was_truncated);
void pm_format_size(size_t bytes, char *out, size_t out_cap);

typedef struct {
    _Atomic(bool) aborted;
} pm_abort_signal_t;

static inline void pm_abort_init(pm_abort_signal_t *s) {
    atomic_store_explicit(&s->aborted, false, memory_order_release);
}
static inline void pm_abort_trigger(pm_abort_signal_t *s) {
    atomic_store_explicit(&s->aborted, true, memory_order_release);
}
static inline bool pm_is_aborted(const pm_abort_signal_t *s) {
    return s && atomic_load_explicit(&s->aborted, memory_order_acquire);
}

typedef struct {
    char *text;
    size_t text_len;
    char *details_json;
    char *diff;
    char *patch;
    int first_changed_line;
    bool is_error;
    bool terminate;
    double duration_ms;
    bool has_duration;
    uint64_t usage_input;
    uint64_t usage_output;
    uint64_t usage_total;
    bool has_usage;
    bool is_image;
    char image_mime[32];
} pm_tool_result_t;

void pm_tool_result_free(pm_tool_result_t *r);
pm_tool_result_t pm_tool_result_ok(const char *text, size_t len);
pm_tool_result_t pm_tool_result_err(const char *msg);

typedef void (*pm_tool_update_cb)(const pm_tool_result_t *partial, void *ctx);

typedef enum {
    PM_TOOL_EXEC_DEFAULT = 0,
    PM_TOOL_EXEC_SEQUENTIAL = 1,
    PM_TOOL_EXEC_PARALLEL = 2
} pm_tool_exec_mode_t;

typedef struct {
    const char *name;
    const char *label;
    const char *description;
    pm_tool_exec_mode_t exec_mode;
    const char *required_fields[8];
    size_t required_count;
    pm_json_val_t *(*prepare_args)(pm_arena_t *arena, pm_json_val_t *args);
    pm_tool_result_t (*execute)(
        const char *tool_call_id,
        const pm_json_val_t *args,
        const char *cwd,
        pm_abort_signal_t *signal,
        pm_tool_update_cb on_update,
        void *update_ctx,
        void *user_data);
    void *user_data;
} pm_tool_def_t;

typedef struct {
    pm_tool_table_t table;
    pm_tool_def_t tools[PM_MAX_TOOLS];
    size_t count;
} pm_tool_registry_t;

void pm_tool_registry_init(pm_tool_registry_t *reg);
void pm_tool_registry_destroy(pm_tool_registry_t *reg);
int pm_tool_registry_add(pm_tool_registry_t *reg, pm_tool_def_t def);
const pm_tool_def_t *pm_tool_registry_find(const pm_tool_registry_t *reg, const char *name, size_t len);
void pm_register_builtin_tools(pm_tool_registry_t *reg);

typedef struct {
    pm_str_t old_text;
    pm_str_t new_text;
} pm_edit_op_t;

typedef struct {
    char *new_content;
    size_t new_len;
    char *diff;
    char *patch;
    int first_changed_line;
    char *error;
} pm_edit_apply_result_t;

void pm_edit_apply_result_free(pm_edit_apply_result_t *r);
pm_edit_apply_result_t pm_apply_edits_text(const char *raw_content, size_t raw_len, const pm_edit_op_t *edits, size_t edit_count, const char *path_label);

typedef struct {
    const char *command_prefix;
    const char *shell_path;
} pm_bash_opts_t;

pm_tool_result_t pm_exec_read(const char *cwd, const char *path, int64_t offset, int64_t limit, bool has_offset, bool has_limit, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_write(const char *cwd, const char *path, const char *content, size_t content_len, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_edit(const char *cwd, const char *path, const pm_edit_op_t *edits, size_t edit_count, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_ls(const char *cwd, const char *path, size_t limit, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_find(const char *cwd, const char *pattern, const char *path, size_t limit, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_grep(const char *cwd, const char *pattern, const char *path, const char *glob, bool ignore_case, bool literal, size_t context_lines, size_t limit, bool allow_metal, pm_abort_signal_t *signal);
pm_tool_result_t pm_exec_bash(const char *cwd, const char *command, double timeout_sec, const pm_bash_opts_t *opts, pm_abort_signal_t *signal);

typedef enum {
    PM_ROLE_SYSTEM = 0,
    PM_ROLE_USER = 1,
    PM_ROLE_ASSISTANT = 2,
    PM_ROLE_TOOL_RESULT = 3,
    PM_ROLE_CUSTOM = 4
} pm_role_t;

typedef enum {
    PM_STOP_STOP = 0,
    PM_STOP_TOOL_USE = 1,
    PM_STOP_LENGTH = 2,
    PM_STOP_ERROR = 3,
    PM_STOP_ABORTED = 4
} pm_stop_reason_t;

typedef struct {
    char *id;
    char *name;
    char *args_json;
    size_t args_json_len;
} pm_tool_call_t;

typedef struct {
    uint64_t input;
    uint64_t output;
    uint64_t cache_read;
    uint64_t cache_write;
    uint64_t total_tokens;
} pm_usage_t;

typedef struct {
    pm_role_t role;
    char *text;
    size_t text_len;
    char *tool_call_id;
    char *tool_name;
    bool is_error;
    double duration_ms;
    bool has_duration;
    pm_stop_reason_t stop_reason;
    char *error_message;
    pm_tool_call_t *tool_calls;
    size_t tool_call_count;
    char **tools_added;
    size_t tools_added_count;
    char **tools_removed;
    size_t tools_removed_count;
    pm_usage_t usage;
    uint64_t timestamp_ms;
} pm_message_t;

pm_message_t pm_msg_system(const char *text);
pm_message_t pm_msg_user(const char *text);
pm_message_t pm_msg_assistant(const char *text, pm_stop_reason_t stop);
pm_message_t pm_msg_clone(const pm_message_t *src);
void pm_msg_free(pm_message_t *m);
void pm_msg_add_tool_call(pm_message_t *m, const char *id, const char *name, const char *args_json);

typedef enum {
    PM_EV_AGENT_START = 0,
    PM_EV_AGENT_END = 1,
    PM_EV_TURN_START = 2,
    PM_EV_TURN_END = 3,
    PM_EV_MESSAGE_START = 4,
    PM_EV_MESSAGE_UPDATE = 5,
    PM_EV_MESSAGE_END = 6,
    PM_EV_TOOL_EXEC_START = 7,
    PM_EV_TOOL_EXEC_UPDATE = 8,
    PM_EV_TOOL_EXEC_END = 9
} pm_event_type_t;

typedef struct {
    pm_event_type_t type;
    const pm_message_t *message;
    const char *tool_call_id;
    const char *tool_name;
    const char *delta_text;
    const pm_tool_result_t *tool_result;
    bool is_error;
    double duration_ms;
    bool has_duration;
} pm_agent_event_t;

typedef enum {
    PM_QUEUE_ONE_AT_A_TIME = 0,
    PM_QUEUE_ALL = 1
} pm_queue_mode_t;

typedef enum {
    PM_TURN_NORMAL = 0,
    PM_TURN_CONTINUE = 1,
    PM_TURN_END = 2
} pm_turn_decision_t;

typedef struct {
    bool block;
    const char *reason;
    bool terminate;
} pm_before_tool_res_t;

typedef struct {
    bool override_content;
    const char *content;
    bool override_is_error;
    bool is_error;
    bool override_terminate;
    bool terminate;
    bool override_usage;
    uint64_t usage_total;
} pm_after_tool_res_t;

typedef void (*pm_event_listener_fn)(const pm_agent_event_t *ev, pm_abort_signal_t *sig, void *ctx);

typedef pm_message_t (*pm_stream_fn)(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);

typedef struct pm_agent pm_agent_t;

typedef struct {
    const char *system_prompt;
    const char *model_id;
    const char *provider;
    const char *thinking_level;
    const char *cwd;
    pm_tool_exec_mode_t tool_execution;
    pm_queue_mode_t steering_mode;
    pm_queue_mode_t follow_up_mode;
    pm_stream_fn stream_fn;
    void *stream_ctx;
    pm_before_tool_res_t (*before_tool_call)(const pm_tool_call_t *tc, pm_json_val_t *args, pm_abort_signal_t *sig, void *ctx);
    pm_after_tool_res_t (*after_tool_call)(const pm_tool_call_t *tc, const pm_tool_result_t *res, pm_abort_signal_t *sig, void *ctx);
    pm_turn_decision_t (*finish_turn)(const pm_message_t *msg, size_t tool_res_count, pm_abort_signal_t *sig, void *ctx);
    size_t (*transform_context)(pm_message_t *msgs, size_t count, pm_abort_signal_t *sig, void *ctx);
    bool (*filter_llm_message)(const pm_message_t *msg, void *ctx);
    const char *(*missing_tool_error)(const char *tool_name, void *ctx);
    void *hooks_ctx;
} pm_agent_config_t;

struct pm_agent {
    pm_agent_config_t cfg;
    pm_tool_registry_t tools;
    pm_message_t *messages;
    size_t msg_count;
    size_t msg_cap;
    pm_message_t *steering_q;
    size_t steering_count;
    size_t steering_cap;
    pm_message_t *followup_q;
    size_t followup_count;
    size_t followup_cap;
    pm_event_listener_fn listeners[16];
    void *listener_ctxs[16];
    size_t listener_count;
    pm_abort_signal_t signal;
    _Atomic(bool) is_streaming;
    char *error_message;
    char **declared_tools;
    size_t declared_tool_count;
    void **tool_gates;
    size_t tool_gate_count;
};

void pm_agent_init(pm_agent_t *agent, const pm_agent_config_t *cfg);
void pm_agent_destroy(pm_agent_t *agent);
int pm_agent_subscribe(pm_agent_t *agent, pm_event_listener_fn fn, void *ctx);
void pm_agent_unsubscribe(pm_agent_t *agent, int sub_id);
void pm_agent_steer(pm_agent_t *agent, pm_message_t msg);
void pm_agent_follow_up(pm_agent_t *agent, pm_message_t msg);
void pm_agent_clear_queues(pm_agent_t *agent);
void pm_agent_abort(pm_agent_t *agent);
int pm_agent_reset(pm_agent_t *agent);
int pm_agent_prompt_text(pm_agent_t *agent, const char *text);
int pm_agent_prompt_messages(pm_agent_t *agent, const pm_message_t *msgs, size_t count);
int pm_agent_continue(pm_agent_t *agent);

typedef struct {
    char id[40];
    char parent_id[40];
    char type[32];
    char timestamp[32];
    char *payload_json;
    pm_message_t msg;
    bool has_msg;
    char target_id[40];
    char *label;
    char *summary;
    char first_kept_id[40];
    uint64_t tokens_before;
    bool omit_target;
    char *replacement_text;
} pm_session_entry_t;

typedef struct {
    char session_id[40];
    char cwd[512];
    char file_path[512];
    char leaf_id[40];
    pm_session_entry_t *entries;
    size_t count;
    size_t cap;
    bool persist;
    int fd;
} pm_session_t;

void pm_session_init(pm_session_t *s, const char *cwd, const char *file_path, bool persist);
void pm_session_destroy(pm_session_t *s);
int pm_session_load(pm_session_t *s, const char *file_path);
const char *pm_session_append_message(pm_session_t *s, const pm_message_t *msg);
const char *pm_session_append_compaction(pm_session_t *s, const char *summary, const char *first_kept_id, uint64_t tokens_before);
const char *pm_session_append_context_edit(pm_session_t *s, const char *target_id, const char *replacement_text);
const char *pm_session_append_label(pm_session_t *s, const char *target_id, const char *label);
int pm_session_branch_to(pm_session_t *s, const char *entry_id);
size_t pm_session_project(const pm_session_t *s, pm_message_t **out_msgs);
uint64_t pm_estimate_tokens_msg(const pm_message_t *m);
uint64_t pm_estimate_context_tokens(const pm_message_t *msgs, size_t count);

typedef enum {
    PM_SUB_PENDING = 0,
    PM_SUB_RUNNING = 1,
    PM_SUB_COMPLETED = 2,
    PM_SUB_FAILED = 3,
    PM_SUB_ABORTED = 4
} pm_subagent_status_t;

typedef struct {
    uint32_t id;
    const char *agent_name;
    const char *prompt;
    const char *cwd;
    pm_stream_fn stream_fn;
    void *stream_ctx;
    pm_tool_def_t *extra_tools;
    size_t extra_tool_count;
} pm_subagent_spec_t;

typedef struct {
    uint32_t id;
    _Atomic(int) status;
    char *output;
    size_t output_len;
    char *error;
    uint64_t start_ticks;
    uint64_t end_ticks;
    uint64_t tokens;
    uint32_t turns;
    uint32_t tool_calls;
} pm_subagent_result_t;

typedef struct pm_subagent_pool pm_subagent_pool_t;

pm_subagent_pool_t *pm_subagent_pool_create(size_t worker_threads);
void pm_subagent_pool_destroy(pm_subagent_pool_t *pool);
int pm_subagent_run_batch(
    pm_subagent_pool_t *pool,
    const pm_subagent_spec_t *specs,
    size_t count,
    size_t max_concurrency,
    pm_abort_signal_t *signal,
    pm_subagent_result_t *results_out);
void pm_subagent_results_free(pm_subagent_result_t *results, size_t count);
size_t pm_subagent_run_demo(pm_subagent_pool_t *pool, const char *cwd, const char *prompt, size_t count, pm_stream_fn fn, double *elapsed_ms);

typedef struct {
    uint32_t file_id;
    uint32_t byte_offset;
} pm_gpu_match_t;

typedef struct {
    uint32_t total_completed;
    uint32_t total_failed;
    uint32_t total_aborted;
    uint32_t total_running;
    uint64_t total_tokens;
    uint64_t total_tool_calls;
    uint64_t max_latency_ticks;
} pm_gpu_subagent_summary_t;

typedef struct {
    uint32_t status;
    uint32_t tool_calls;
    uint64_t tokens;
    uint64_t latency_ticks;
    uint64_t priority;
} pm_gpu_subagent_slot_t;

typedef struct {
    bool available;
    bool metal4_active;
    char device_name[128];
    uint32_t max_threads_per_tg;
    uint64_t recommended_working_set;
} pm_metal_info_t;

int pm_metal_init(pm_metal_info_t *info_out);
void pm_metal_shutdown(void);
bool pm_metal_is_available(void);
void pm_metal_get_info(pm_metal_info_t *info_out);

int pm_metal_grep_scan(
    const uint8_t *corpus,
    size_t corpus_len,
    const uint8_t *pattern,
    size_t pattern_len,
    bool ignore_case,
    pm_gpu_match_t *out_matches,
    size_t max_matches,
    size_t *out_count);

typedef struct pm_metal_buf pm_metal_buf_t;
pm_metal_buf_t *pm_metal_buf_create(size_t bytes);
void *pm_metal_buf_data(pm_metal_buf_t *buf);
void pm_metal_buf_destroy(pm_metal_buf_t *buf);
int pm_metal_grep_resident(
    pm_metal_buf_t *corpus_buf,
    size_t corpus_len,
    const uint8_t *pattern,
    size_t pattern_len,
    bool ignore_case,
    pm_gpu_match_t *out_matches,
    size_t max_matches,
    size_t *out_count);

int pm_metal_multi_grep_resident(
    pm_metal_buf_t *corpus_buf,
    size_t corpus_len,
    const uint8_t *const *patterns,
    const uint32_t *pat_lens,
    size_t pat_count,
    bool ignore_case,
    pm_gpu_match_t *out_matches,
    size_t max_matches,
    size_t *out_count);

int pm_metal_batch_hash_score(
    const uint8_t *corpus,
    const uint32_t *doc_offsets,
    const uint32_t *doc_lengths,
    size_t doc_count,
    const uint8_t *query,
    size_t query_len,
    uint64_t *out_hashes,
    uint32_t *out_scores);

int pm_metal_subagent_reduce(
    const pm_gpu_subagent_slot_t *slots,
    size_t count,
    pm_gpu_subagent_summary_t *out_summary);

int pm_metal_batch_route(
    const pm_tool_table_t *table,
    const uint64_t *hashes,
    size_t count,
    int32_t *out_indices);

typedef struct {
    uint32_t cols;
    uint32_t rows;
    pm_cell_t *front;
    pm_cell_t *back;
    uint32_t *dirty_idx;
    pm_buf_t out_buf;
    bool first_frame;
    uint64_t frames_rendered;
    uint64_t last_diff_ticks;
    uint64_t last_emit_ticks;
    size_t last_dirty_cells;
    size_t last_bytes_written;
} pm_tui_screen_t;

int pm_tui_screen_init(pm_tui_screen_t *s, uint32_t cols, uint32_t rows);
void pm_tui_screen_resize(pm_tui_screen_t *s, uint32_t cols, uint32_t rows);
void pm_tui_screen_destroy(pm_tui_screen_t *s);
void pm_tui_clear(pm_tui_screen_t *s, uint32_t bg);
void pm_tui_put_cell(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t ch, uint32_t fg, uint32_t bg, uint16_t attrs);
void pm_tui_draw_text(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t max_w, const char *utf8, size_t len, uint32_t fg, uint32_t bg, uint16_t attrs);
void pm_tui_draw_box(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t h, uint32_t border_fg, uint32_t bg, const char *title);
void pm_tui_draw_markdown_line(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t max_w, const char *line, size_t len, bool in_code_block, uint32_t bg);
void pm_tui_draw_subagent_grid(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t h, const uint8_t *states, size_t count);
size_t pm_tui_diff_and_emit(pm_tui_screen_t *s);
typedef enum {
    PM_PROV_AUTO = 0,
    PM_PROV_ANTHROPIC = 1,
    PM_PROV_OPENAI = 2,
    PM_PROV_OPENAI_RESPONSES = 3,
    PM_PROV_AZURE_RESPONSES = 4,
    PM_PROV_GOOGLE = 5,
    PM_PROV_VERTEX = 6,
    PM_PROV_MISTRAL = 7,
    PM_PROV_BEDROCK = 8,
    PM_PROV_PI_MESSAGES = 9
} pm_provider_kind_t;

typedef enum {
    PM_AUTH_ENV = 0,
    PM_AUTH_OPENCODE = 1,
    PM_AUTH_GROK_TOML = 2,
    PM_AUTH_GROK_CMD = 3,
    PM_AUTH_PI_MODELS = 4
} pm_auth_src_t;

#define PM_AFLAG_CLI_ENV 0x01u
#define PM_AFLAG_CF_AIG  0x02u
#define PM_AFLAG_BEARER  0x04u

typedef struct {
    pm_provider_kind_t kind;
    const char *base_url;
    const char *model;
    const char *api_key_env;
    const char *system_prompt;
    uint32_t max_tokens;
    const pm_tool_registry_t *tools;
    const char *provider_name;
    const char *auth_cmd;
    uint32_t context_window;
    uint8_t auth_src;
    uint8_t auth_flags;
    uint8_t pad[2];
} pm_provider_config_t;

typedef struct {
    char provider[48];
    char id[80];
    char wire_model[80];
    char base_url[160];
    char env_key[48];
    char auth_cmd[128];
    char source[16];
    uint32_t kind;
    uint32_t context_window;
    uint8_t auth_src;
    uint8_t is_default;
    uint8_t prov_flags;
    uint8_t pad[5];
} pm_model_entry_t;

#define PM_AUTH_CRED_NONE 0u
#define PM_AUTH_CRED_API_KEY 1u
#define PM_AUTH_CRED_OAUTH 2u
#define PM_AUTH_MAX_ENV 6

#define PM_PFLAG_API_KEY       0x01u
#define PM_PFLAG_OAUTH         0x02u
#define PM_PFLAG_CF_ACCT       0x04u
#define PM_PFLAG_CF_GW         0x08u
#define PM_PFLAG_CLOUD_AMBIENT 0x10u
#define PM_PFLAG_EXTRA_URL     0x20u
#define PM_PFLAG_HONESTY_OFF   0x40u
#define PM_PFLAG_UNSUPPORTED   0x80u

typedef struct {
    char id[32];
    char display_name[40];
    char default_model[64];
    char base_url[128];
    char env_key[40];
    uint32_t kind;
    uint32_t context_window;
    uint32_t flags;
    uint32_t pad;
} pm_provider_meta_t;

#define PM_AUTH_KEY_MAX     8192
#define PM_AUTH_REFRESH_MAX 4096
#define PM_AUTH_SCOPE_MAX   1024
#define PM_AUTH_ENV_VAL_MAX 2048

typedef struct {
    char name[48];
    char value[PM_AUTH_ENV_VAL_MAX];
} pm_auth_env_kv_t;

typedef struct {
    uint32_t type;
    uint32_t env_count;
    int64_t expires;
    char key[PM_AUTH_KEY_MAX];
    char refresh[PM_AUTH_REFRESH_MAX];
    char extra_id[128];
    char extra_scope[PM_AUTH_SCOPE_MAX];
    pm_auth_env_kv_t env[PM_AUTH_MAX_ENV];
} pm_auth_cred_t;

typedef struct {
    void (*show)(const char *url, const char *user_code, void *ctx);
    void (*status)(const char *text, void *ctx);
    int (*pasted)(char *out, size_t cap, void *ctx);
    void *ctx;
} pm_oauth_ui_t;

int pm_oauth_login(const char *provider_id, const pm_oauth_ui_t *ui,
                   pm_abort_signal_t *sig, pm_auth_cred_t *out);
int pm_oauth_refresh(const char *provider_id, pm_auth_cred_t *cred);

size_t pm_auth_provider_count(void);
int pm_auth_provider_get(size_t index, pm_provider_meta_t *out);
int pm_auth_provider_find(const char *id_or_name, pm_provider_meta_t *out);
int pm_auth_agent_dir(char *out, size_t cap);
int pm_auth_path(char *out, size_t cap);
int pm_auth_lock(const char *auth_path, char *lock_path_out, size_t lock_cap, int timeout_ms);
void pm_auth_unlock(const char *lock_path);
int pm_auth_read(const char *provider_id, pm_auth_cred_t *out);
int pm_auth_write(const char *provider_id, const pm_auth_cred_t *cred);
int pm_auth_write_unlocked(const char *provider_id, const pm_auth_cred_t *cred);
int pm_auth_delete(const char *provider_id);
size_t pm_auth_list(char (*out_ids)[48], uint8_t *out_types, size_t max_items);
int pm_auth_resolve_value(const char *raw, const pm_auth_cred_t *cred_opt, char *out, size_t out_cap);
int pm_auth_get_env(const char *provider_id, const char *var_name, char *out, size_t out_cap);
void pm_auth_zero_cred(pm_auth_cred_t *cred);
void pm_auth_reset_cmd_cache(void);

typedef struct {
    const char *method;
    const char *host;
    const char *canonical_uri;
    const char *body;
    size_t body_len;
    const char *region;
    const char *service;
    const char *access_key;
    const char *secret_key;
    const char *session_token;
    const char *amz_date;
} pm_sigv4_req_t;

typedef struct {
    char amz_date[32];
    char payload_sha256[72];
    char auth_header[512];
} pm_sigv4_out_t;

int pm_aws_sigv4_sign(const pm_sigv4_req_t *req, pm_sigv4_out_t *out);

typedef struct {
    pm_model_entry_t *entries;
    size_t count;
    size_t cap;
} pm_model_catalog_t;

void pm_catalog_init(pm_model_catalog_t *cat);
void pm_catalog_free(pm_model_catalog_t *cat);
pm_model_catalog_t *pm_catalog_global(void);
void pm_catalog_reset_global(void);
const pm_model_entry_t *pm_catalog_find(const pm_model_catalog_t *cat, const char *provider, const char *model);
bool pm_catalog_apply_cfg(const pm_model_catalog_t *cat, pm_provider_config_t *cfg);
int pm_catalog_resolve_key(const pm_provider_config_t *cfg, char *out_buf, size_t out_cap);
void pm_catalog_print_models(const pm_model_catalog_t *cat, int fd);

typedef struct {
    pm_subagent_pool_t *pool;
    pm_stream_fn stream_fn;
    void *stream_ctx;
    const pm_provider_config_t *provider_cfg;
} pm_subagent_tool_ctx_t;

pm_provider_kind_t pm_provider_detect(const pm_provider_config_t *cfg);
int pm_http_stream(const char *url, const char *const *headers, const char *body, size_t body_len,
                   pm_abort_signal_t *sig, int (*on_bytes)(const char *, size_t, void *), void *ctx,
                   long *status, char *err, size_t err_cap);
pm_message_t pm_provider_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_message_t pm_responses_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_message_t pm_pi_messages_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_message_t pm_google_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_message_t pm_mistral_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_message_t pm_bedrock_stream(
    const pm_message_t *messages,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *delta, size_t len, void *dctx),
    void *dctx,
    void *stream_ctx);
pm_tool_result_t pm_exec_subagent_tool(
    const char *tool_call_id,
    const pm_json_val_t *args,
    const char *cwd,
    pm_abort_signal_t *signal,
    pm_tool_update_cb on_update,
    void *update_ctx,
    void *user_data);
void pm_agent_bind_subagent_tool(pm_agent_t *agent, pm_subagent_tool_ctx_t *ctx);

int pm_tui_run_interactive(const char *cwd, bool demo_subagents);
typedef const char *(*pm_command_fn)(const char *args);
typedef int (*pm_register_command_fn)(const char *name, pm_command_fn handler);
int pm_extension_init_v1(pm_register_command_fn register_command);
int pm_extension_load(const char *trusted_absolute_dylib_path);
const char *pm_extension_dispatch(const char *slash_line);

int pm_tui_run_interactive_cfg(const char *cwd, bool demo_subagents, pm_stream_fn stream_fn, void *stream_ctx, pm_subagent_tool_ctx_t *sub_ctx);
pm_message_t pm_default_mock_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx);

char *pm_skill_prompt(const char *path, const char *prompt);
int pm_run_cli(int argc, char **argv);
int pm_run_all_tests(void);
int pm_run_benchmarks(int argc, char **argv);

#ifdef __cplusplus
}
#endif

#endif
