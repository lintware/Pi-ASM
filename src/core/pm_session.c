#include "pi_metal.h"
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static _Atomic(uint64_t) g_id_seq = 1;

static void gen_id(char out[40]) {
    uint64_t seq = atomic_fetch_add_explicit(&g_id_seq, 1, memory_order_relaxed);
    uint64_t now = pm_now_ms();
    snprintf(out, 40, "%08llx-%04llx-7000-8000-%012llx",
        (unsigned long long)(now >> 16),
        (unsigned long long)(now & 0xFFFFu),
        (unsigned long long)seq);
}

static void iso_now(char out[32]) {
    time_t t = time(NULL);
    struct tm tm_utc;
    gmtime_r(&t, &tm_utc);
    strftime(out, 32, "%Y-%m-%dT%H:%M:%SZ", &tm_utc);
}

static const char *role_to_str(pm_role_t role) {
    switch (role) {
        case PM_ROLE_SYSTEM: return "system";
        case PM_ROLE_USER: return "user";
        case PM_ROLE_ASSISTANT: return "assistant";
        case PM_ROLE_TOOL_RESULT: return "toolResult";
        default: return "custom";
    }
}

static pm_role_t str_to_role(pm_str_t s) {
    if (s.len == 6 && memcmp(s.ptr, "system", 6) == 0) return PM_ROLE_SYSTEM;
    if (s.len == 4 && memcmp(s.ptr, "user", 4) == 0) return PM_ROLE_USER;
    if (s.len == 9 && memcmp(s.ptr, "assistant", 9) == 0) return PM_ROLE_ASSISTANT;
    if (s.len == 10 && memcmp(s.ptr, "toolResult", 10) == 0) return PM_ROLE_TOOL_RESULT;
    return PM_ROLE_CUSTOM;
}

static void append_file_line(pm_session_t *s, const char *line, size_t len) {
    if (s->fd < 0) return;
    size_t off = 0;
    while (off < len) {
        ssize_t n = write(s->fd, line + off, len - off);
        if (n < 0) {
            if (errno == EINTR) continue;
            break;
        }
        if (n == 0) break;
        off += (size_t)n;
    }
}

static void session_reserve(pm_session_t *s) {
    if (s->count < s->cap) return;
    size_t ncap = s->cap ? s->cap * 2 : 32;
    pm_session_entry_t *ne = (pm_session_entry_t *)realloc(s->entries, ncap * sizeof(pm_session_entry_t));
    if (!ne) return;
    s->entries = ne;
    s->cap = ncap;
}

void pm_session_init(pm_session_t *s, const char *cwd, const char *file_path, bool persist) {
    memset(s, 0, sizeof(*s));
    s->fd = -1;
    gen_id(s->session_id);
    if (cwd) strncpy(s->cwd, cwd, sizeof(s->cwd) - 1);
    if (file_path) strncpy(s->file_path, file_path, sizeof(s->file_path) - 1);
    s->persist = persist;
    if (persist && s->file_path[0]) {
        s->fd = open(s->file_path, O_WRONLY | O_CREAT | O_TRUNC | O_APPEND, 0644);
        if (s->fd >= 0) {
            char ts[32];
            iso_now(ts);
            pm_buf_t b;
            pm_buf_init(&b, 256);
            pm_buf_append_cstr(&b, "{\"type\":\"session\",\"version\":3,\"id\":");
            pm_buf_append_json_str(&b, s->session_id, strlen(s->session_id));
            pm_buf_append_cstr(&b, ",\"timestamp\":");
            pm_buf_append_json_str(&b, ts, strlen(ts));
            pm_buf_append_cstr(&b, ",\"cwd\":");
            pm_buf_append_json_str(&b, s->cwd, strlen(s->cwd));
            pm_buf_append(&b, "}\n", 2);
            append_file_line(s, b.data, b.len);
            pm_buf_free(&b);
        }
    }
}

void pm_session_destroy(pm_session_t *s) {
    if (s->fd >= 0) close(s->fd);
    for (size_t i = 0; i < s->count; i++) {
        free(s->entries[i].payload_json);
        if (s->entries[i].has_msg) pm_msg_free(&s->entries[i].msg);
        free(s->entries[i].label);
        free(s->entries[i].summary);
        free(s->entries[i].replacement_text);
    }
    free(s->entries);
    memset(s, 0, sizeof(*s));
    s->fd = -1;
}

static void serialize_msg_json(pm_buf_t *b, const pm_message_t *m) {
    pm_buf_append_cstr(b, "{\"role\":");
    const char *rs = role_to_str(m->role);
    pm_buf_append_json_str(b, rs, strlen(rs));
    pm_buf_append_cstr(b, ",\"content\":");
    pm_buf_append_json_str(b, m->text ? m->text : "", m->text_len);
    if (m->tool_call_id) {
        pm_buf_append_cstr(b, ",\"toolCallId\":");
        pm_buf_append_json_str(b, m->tool_call_id, strlen(m->tool_call_id));
    }
    if (m->tool_name) {
        pm_buf_append_cstr(b, ",\"toolName\":");
        pm_buf_append_json_str(b, m->tool_name, strlen(m->tool_name));
    }
    if (m->is_error) {
        pm_buf_append_cstr(b, ",\"isError\":true");
    }
    pm_buf_append_cstr(b, ",\"timestamp\":");
    pm_buf_append_u64(b, m->timestamp_ms);
    pm_buf_append_char(b, '}');
}

const char *pm_session_append_message(pm_session_t *s, const pm_message_t *msg) {
    session_reserve(s);
    pm_session_entry_t *e = &s->entries[s->count++];
    memset(e, 0, sizeof(*e));
    gen_id(e->id);
    strncpy(e->parent_id, s->leaf_id, sizeof(e->parent_id) - 1);
    strcpy(e->type, "message");
    iso_now(e->timestamp);
    e->msg = pm_msg_clone(msg);
    e->has_msg = true;
    strncpy(s->leaf_id, e->id, sizeof(s->leaf_id) - 1);

    if (s->persist) {
        pm_buf_t b;
        pm_buf_init(&b, 512);
        pm_buf_append_cstr(&b, "{\"type\":\"message\",\"id\":");
        pm_buf_append_json_str(&b, e->id, strlen(e->id));
        pm_buf_append_cstr(&b, ",\"parentId\":");
        if (e->parent_id[0]) pm_buf_append_json_str(&b, e->parent_id, strlen(e->parent_id));
        else pm_buf_append_cstr(&b, "null");
        pm_buf_append_cstr(&b, ",\"timestamp\":");
        pm_buf_append_json_str(&b, e->timestamp, strlen(e->timestamp));
        pm_buf_append_cstr(&b, ",\"message\":");
        serialize_msg_json(&b, msg);
        pm_buf_append(&b, "}\n", 2);
        append_file_line(s, b.data, b.len);
        pm_buf_free(&b);
    }
    return e->id;
}

const char *pm_session_append_compaction(pm_session_t *s, const char *summary, const char *first_kept_id, uint64_t tokens_before) {
    session_reserve(s);
    pm_session_entry_t *e = &s->entries[s->count++];
    memset(e, 0, sizeof(*e));
    gen_id(e->id);
    strncpy(e->parent_id, s->leaf_id, sizeof(e->parent_id) - 1);
    strcpy(e->type, "compaction");
    iso_now(e->timestamp);
    e->summary = strdup(summary ? summary : "");
    if (first_kept_id) strncpy(e->first_kept_id, first_kept_id, sizeof(e->first_kept_id) - 1);
    e->tokens_before = tokens_before;
    strncpy(s->leaf_id, e->id, sizeof(s->leaf_id) - 1);

    if (s->persist) {
        pm_buf_t b;
        pm_buf_init(&b, 512);
        pm_buf_append_cstr(&b, "{\"type\":\"compaction\",\"id\":");
        pm_buf_append_json_str(&b, e->id, strlen(e->id));
        pm_buf_append_cstr(&b, ",\"parentId\":");
        if (e->parent_id[0]) pm_buf_append_json_str(&b, e->parent_id, strlen(e->parent_id));
        else pm_buf_append_cstr(&b, "null");
        pm_buf_append_cstr(&b, ",\"timestamp\":");
        pm_buf_append_json_str(&b, e->timestamp, strlen(e->timestamp));
        pm_buf_append_cstr(&b, ",\"summary\":");
        pm_buf_append_json_str(&b, e->summary, strlen(e->summary));
        pm_buf_append_cstr(&b, ",\"firstKeptEntryId\":");
        pm_buf_append_json_str(&b, e->first_kept_id, strlen(e->first_kept_id));
        pm_buf_append_cstr(&b, ",\"tokensBefore\":");
        pm_buf_append_u64(&b, tokens_before);
        pm_buf_append(&b, "}\n", 2);
        append_file_line(s, b.data, b.len);
        pm_buf_free(&b);
    }
    return e->id;
}

const char *pm_session_append_context_edit(pm_session_t *s, const char *target_id, const char *replacement_text) {
    session_reserve(s);
    pm_session_entry_t *e = &s->entries[s->count++];
    memset(e, 0, sizeof(*e));
    gen_id(e->id);
    strncpy(e->parent_id, s->leaf_id, sizeof(e->parent_id) - 1);
    strcpy(e->type, "context_edit");
    iso_now(e->timestamp);
    if (target_id) strncpy(e->target_id, target_id, sizeof(e->target_id) - 1);
    e->omit_target = (replacement_text == NULL);
    if (replacement_text) e->replacement_text = strdup(replacement_text);
    strncpy(s->leaf_id, e->id, sizeof(s->leaf_id) - 1);

    if (s->persist) {
        pm_buf_t b;
        pm_buf_init(&b, 256);
        pm_buf_append_cstr(&b, "{\"type\":\"context_edit\",\"id\":");
        pm_buf_append_json_str(&b, e->id, strlen(e->id));
        pm_buf_append_cstr(&b, ",\"parentId\":");
        if (e->parent_id[0]) pm_buf_append_json_str(&b, e->parent_id, strlen(e->parent_id));
        else pm_buf_append_cstr(&b, "null");
        pm_buf_append_cstr(&b, ",\"timestamp\":");
        pm_buf_append_json_str(&b, e->timestamp, strlen(e->timestamp));
        pm_buf_append_cstr(&b, ",\"targetId\":");
        pm_buf_append_json_str(&b, e->target_id, strlen(e->target_id));
        pm_buf_append_cstr(&b, ",\"replacement\":");
        if (e->omit_target) {
            pm_buf_append_cstr(&b, "null");
        } else {
            pm_buf_append_cstr(&b, "{\"content\":");
            pm_buf_append_json_str(&b, e->replacement_text, strlen(e->replacement_text));
            pm_buf_append_char(&b, '}');
        }
        pm_buf_append(&b, "}\n", 2);
        append_file_line(s, b.data, b.len);
        pm_buf_free(&b);
    }
    return e->id;
}

const char *pm_session_append_label(pm_session_t *s, const char *target_id, const char *label) {
    session_reserve(s);
    pm_session_entry_t *e = &s->entries[s->count++];
    memset(e, 0, sizeof(*e));
    gen_id(e->id);
    strncpy(e->parent_id, s->leaf_id, sizeof(e->parent_id) - 1);
    strcpy(e->type, "label");
    iso_now(e->timestamp);
    if (target_id) strncpy(e->target_id, target_id, sizeof(e->target_id) - 1);
    if (label) e->label = strdup(label);
    strncpy(s->leaf_id, e->id, sizeof(s->leaf_id) - 1);
    return e->id;
}

typedef struct {
    pm_session_t *s;
    pm_arena_t *arena;
} session_load_ctx_t;

static void on_session_line(const char *line, size_t len, void *vctx) {
    if (len == 0) return;
    session_load_ctx_t *ctx = (session_load_ctx_t *)vctx;
    pm_arena_reset(ctx->arena);
    const char *err = NULL;
    pm_json_val_t *root = pm_json_parse(ctx->arena, line, len, &err);
    if (!root || root->type != PM_JSON_OBJECT) return;
    pm_str_t typ = {0};
    if (!pm_json_get_str(root, "type", &typ)) return;
    if (typ.len == 7 && memcmp(typ.ptr, "session", 7) == 0) {
        pm_str_t id = {0}, cwd = {0};
        if (pm_json_get_str(root, "id", &id) && id.len < sizeof(ctx->s->session_id)) {
            memcpy(ctx->s->session_id, id.ptr, id.len);
            ctx->s->session_id[id.len] = '\0';
        }
        if (pm_json_get_str(root, "cwd", &cwd) && cwd.len < sizeof(ctx->s->cwd)) {
            memcpy(ctx->s->cwd, cwd.ptr, cwd.len);
            ctx->s->cwd[cwd.len] = '\0';
        }
        return;
    }

    session_reserve(ctx->s);
    pm_session_entry_t *e = &ctx->s->entries[ctx->s->count++];
    memset(e, 0, sizeof(*e));
    size_t tlen = typ.len < sizeof(e->type) - 1 ? typ.len : sizeof(e->type) - 1;
    memcpy(e->type, typ.ptr, tlen);

    pm_str_t id = {0}, pid = {0}, ts = {0};
    if (pm_json_get_str(root, "id", &id) && id.len < sizeof(e->id)) {
        memcpy(e->id, id.ptr, id.len);
        strncpy(ctx->s->leaf_id, e->id, sizeof(ctx->s->leaf_id) - 1);
    }
    if (pm_json_get_str(root, "parentId", &pid) && pid.len < sizeof(e->parent_id)) {
        memcpy(e->parent_id, pid.ptr, pid.len);
    }
    if (pm_json_get_str(root, "timestamp", &ts) && ts.len < sizeof(e->timestamp)) {
        memcpy(e->timestamp, ts.ptr, ts.len);
    }

    if (strcmp(e->type, "message") == 0) {
        pm_json_val_t *mv = pm_json_obj_get(root, "message");
        if (mv && mv->type == PM_JSON_OBJECT) {
            pm_str_t role = {0}, content = {0}, tcid = {0}, tname = {0};
            pm_json_get_str(mv, "role", &role);
            pm_json_get_str(mv, "content", &content);
            e->msg.role = str_to_role(role);
            e->msg.text = strndup(content.ptr ? content.ptr : "", content.len);
            e->msg.text_len = content.len;
            if (pm_json_get_str(mv, "toolCallId", &tcid)) e->msg.tool_call_id = strndup(tcid.ptr, tcid.len);
            if (pm_json_get_str(mv, "toolName", &tname)) e->msg.tool_name = strndup(tname.ptr, tname.len);
            bool is_err = false;
            if (pm_json_get_bool(mv, "isError", &is_err)) e->msg.is_error = is_err;
            e->has_msg = true;
        }
    } else if (strcmp(e->type, "compaction") == 0) {
        pm_str_t sum = {0}, fk = {0};
        double tb = 0;
        if (pm_json_get_str(root, "summary", &sum)) e->summary = strndup(sum.ptr, sum.len);
        if (pm_json_get_str(root, "firstKeptEntryId", &fk) && fk.len < sizeof(e->first_kept_id)) {
            memcpy(e->first_kept_id, fk.ptr, fk.len);
        }
        if (pm_json_get_num(root, "tokensBefore", &tb)) e->tokens_before = (uint64_t)tb;
    } else if (strcmp(e->type, "context_edit") == 0) {
        pm_str_t tid = {0};
        if (pm_json_get_str(root, "targetId", &tid) && tid.len < sizeof(e->target_id)) {
            memcpy(e->target_id, tid.ptr, tid.len);
        }
        pm_json_val_t *rep = pm_json_obj_get(root, "replacement");
        if (!rep || rep->type == PM_JSON_NULL) {
            e->omit_target = true;
        } else if (rep->type == PM_JSON_OBJECT) {
            pm_str_t rc = {0};
            if (pm_json_get_str(rep, "content", &rc)) e->replacement_text = strndup(rc.ptr, rc.len);
        }
    }
}

int pm_session_load(pm_session_t *s, const char *file_path) {
    FILE *f = fopen(file_path, "rb");
    if (!f) return -1;
    pm_session_init(s, "", file_path, false);
    pm_arena_t arena;
    pm_arena_init(&arena, 2 * 1024 * 1024);
    pm_jsonl_reader_t jr;
    pm_jsonl_init(&jr);
    session_load_ctx_t ctx = { s, &arena };
    char buf[8192];
    size_t n;
    while ((n = fread(buf, 1, sizeof(buf), f)) > 0) {
        pm_jsonl_push(&jr, buf, n, on_session_line, &ctx);
    }
    pm_jsonl_end(&jr, on_session_line, &ctx);
    fclose(f);
    pm_jsonl_free(&jr);
    pm_arena_destroy(&arena);
    s->persist = true;
    s->fd = open(file_path, O_WRONLY | O_APPEND, 0644);
    return 0;
}

size_t pm_session_project(const pm_session_t *s, pm_message_t **out_msgs) {
    size_t cap = s->count + 4;
    pm_message_t *msgs = (pm_message_t *)calloc(cap, sizeof(pm_message_t));
    size_t count = 0;

    int last_compact = -1;
    for (size_t i = 0; i < s->count; i++) {
        if (strcmp(s->entries[i].type, "compaction") == 0) last_compact = (int)i;
    }

    size_t start_idx = 0;
    if (last_compact >= 0) {
        const pm_session_entry_t *ce = &s->entries[last_compact];
        msgs[count++] = pm_msg_user(ce->summary ? ce->summary : "");
        if (ce->first_kept_id[0]) {
            for (size_t i = 0; i < s->count; i++) {
                if (strcmp(s->entries[i].id, ce->first_kept_id) == 0) {
                    start_idx = i;
                    break;
                }
            }
        } else {
            start_idx = (size_t)last_compact + 1;
        }
    }

    for (size_t i = start_idx; i < s->count; i++) {
        const pm_session_entry_t *e = &s->entries[i];
        if (!e->has_msg) continue;
        bool omitted = false;
        const char *replaced = NULL;
        for (size_t j = i + 1; j < s->count; j++) {
            if (strcmp(s->entries[j].type, "context_edit") == 0 &&
                strcmp(s->entries[j].target_id, e->id) == 0) {
                if (s->entries[j].omit_target) {
                    omitted = true;
                    replaced = NULL;
                } else {
                    omitted = false;
                    replaced = s->entries[j].replacement_text;
                }
            }
        }
        if (omitted) continue;
        pm_message_t m = pm_msg_clone(&e->msg);
        if (replaced) {
            free(m.text);
            m.text = strdup(replaced);
            m.text_len = strlen(replaced);
        }
        msgs[count++] = m;
    }

    *out_msgs = msgs;
    return count;
}

uint64_t pm_estimate_tokens_msg(const pm_message_t *m) {
    if (!m) return 0;
    uint64_t chars = m->text_len;
    for (size_t i = 0; i < m->tool_call_count; i++) {
        chars += m->tool_calls[i].args_json_len + (m->tool_calls[i].name ? strlen(m->tool_calls[i].name) : 0);
    }
    return (chars + 3u) / 4u;
}

uint64_t pm_estimate_context_tokens(const pm_message_t *msgs, size_t count) {
    for (size_t i = count; i > 0; i--) {
        const pm_message_t *m = &msgs[i - 1];
        if (m->role == PM_ROLE_ASSISTANT &&
            m->stop_reason != PM_STOP_ABORTED &&
            m->stop_reason != PM_STOP_ERROR) {
            uint64_t total = m->usage.total_tokens ? m->usage.total_tokens :
                (m->usage.input + m->usage.output + m->usage.cache_read + m->usage.cache_write);
            if (total > 0) {
                uint64_t trailing = 0;
                for (size_t j = i; j < count; j++) {
                    trailing += pm_estimate_tokens_msg(&msgs[j]);
                }
                return total + trailing;
            }
        }
    }
    uint64_t total = 0;
    for (size_t i = 0; i < count; i++) {
        total += pm_estimate_tokens_msg(&msgs[i]);
    }
    return total;
}
