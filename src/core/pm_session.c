#include "pi_metal.h"
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static _Atomic(uint64_t) g_id_seq;

static void gen_id(char out[40]) {
    uint64_t seq = atomic_fetch_add_explicit(&g_id_seq, 1, memory_order_relaxed) + 1u;
    uint64_t now = pm_now_ms();
    snprintf(out, 40, "%08llx-%04llx-7000-8000-%012llx",
        (unsigned long long)(now >> 16), (unsigned long long)(now & 0xFFFFu), (unsigned long long)seq);
}

static void iso_now(char out[32]) {
    time_t t = (time_t)(pm_now_ms() / 1000u);
    struct tm tm_utc;
    gmtime_r(&t, &tm_utc);
    strftime(out, 32, "%Y-%m-%dT%H:%M:%SZ", &tm_utc);
}

static const char *const k_roles[5] = { "system", "user", "assistant", "toolResult", "custom" };

static pm_role_t str_to_role(pm_str_t s) {
    for (int i = 0; i < 4; i++) {
        size_t l = strlen(k_roles[i]);
        if (s.len == l && memcmp(s.ptr, k_roles[i], l) == 0) return (pm_role_t)i;
    }
    return PM_ROLE_CUSTOM;
}

static pm_session_entry_t *session_new_entry(pm_session_t *s, const char *type) {
    if (s->count == s->cap) {
        size_t ncap = s->cap ? s->cap * 2 : 32;
        pm_session_entry_t *ne = (pm_session_entry_t *)realloc(s->entries, ncap * sizeof(*ne));
        if (!ne) return NULL;
        s->entries = ne;
        s->cap = ncap;
    }
    pm_session_entry_t *e = &s->entries[s->count++];
    memset(e, 0, sizeof(*e));
    if (type) {
        gen_id(e->id);
        strncpy(e->parent_id, s->leaf_id, sizeof(e->parent_id) - 1);
        strncpy(e->type, type, sizeof(e->type) - 1);
        iso_now(e->timestamp);
        strncpy(s->leaf_id, e->id, sizeof(s->leaf_id) - 1);
    }
    return e;
}

static void json_kv_str(pm_buf_t *b, const char *k, const char *v, size_t vlen) {
    pm_buf_append_cstr(b, k);
    pm_buf_append_json_str(b, v ? v : "", vlen);
}

static void session_begin_json(pm_buf_t *b, const pm_session_entry_t *e) {
    pm_buf_init(b, 384);
    json_kv_str(b, "{\"type\":", e->type, strlen(e->type));
    json_kv_str(b, ",\"id\":", e->id, strlen(e->id));
    pm_buf_append_cstr(b, ",\"parentId\":");
    if (e->parent_id[0]) pm_buf_append_json_str(b, e->parent_id, strlen(e->parent_id));
    else pm_buf_append(b, "null", 4);
    json_kv_str(b, ",\"timestamp\":", e->timestamp, strlen(e->timestamp));
}

static void session_finish_json(pm_session_t *s, pm_buf_t *b) {
    pm_buf_append(b, "}\n", 2);
    if (s->fd >= 0) pm_write_all(s->fd, b->data, b->len);
    pm_buf_free(b);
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
            json_kv_str(&b, "{\"type\":\"session\",\"version\":3,\"id\":", s->session_id, strlen(s->session_id));
            json_kv_str(&b, ",\"timestamp\":", ts, strlen(ts));
            json_kv_str(&b, ",\"cwd\":", s->cwd, strlen(s->cwd));
            session_finish_json(s, &b);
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

const char *pm_session_append_message(pm_session_t *s, const pm_message_t *msg) {
    pm_session_entry_t *e = session_new_entry(s, "message");
    if (!e) return NULL;
    e->msg = pm_msg_clone(msg);
    e->has_msg = true;
    if (s->persist) {
        pm_buf_t b;
        session_begin_json(&b, e);
        const char *rs = k_roles[msg->role < 5 ? msg->role : 4];
        json_kv_str(&b, ",\"message\":{\"role\":", rs, strlen(rs));
        json_kv_str(&b, ",\"content\":", msg->text, msg->text_len);
        if (msg->tool_call_id) json_kv_str(&b, ",\"toolCallId\":", msg->tool_call_id, strlen(msg->tool_call_id));
        if (msg->tool_name) json_kv_str(&b, ",\"toolName\":", msg->tool_name, strlen(msg->tool_name));
        if (msg->is_error) pm_buf_append_cstr(&b, ",\"isError\":true");
        pm_buf_append_cstr(&b, ",\"timestamp\":");
        pm_buf_append_u64(&b, msg->timestamp_ms);
        pm_buf_append_char(&b, '}');
        session_finish_json(s, &b);
    }
    return e->id;
}

const char *pm_session_append_compaction(pm_session_t *s, const char *summary, const char *first_kept_id, uint64_t tokens_before) {
    pm_session_entry_t *e = session_new_entry(s, "compaction");
    if (!e) return NULL;
    e->summary = strdup(summary ? summary : "");
    if (first_kept_id) strncpy(e->first_kept_id, first_kept_id, sizeof(e->first_kept_id) - 1);
    e->tokens_before = tokens_before;
    if (s->persist) {
        pm_buf_t b;
        session_begin_json(&b, e);
        json_kv_str(&b, ",\"summary\":", e->summary, strlen(e->summary));
        json_kv_str(&b, ",\"firstKeptEntryId\":", e->first_kept_id, strlen(e->first_kept_id));
        pm_buf_append_cstr(&b, ",\"tokensBefore\":");
        pm_buf_append_u64(&b, tokens_before);
        session_finish_json(s, &b);
    }
    return e->id;
}

const char *pm_session_append_context_edit(pm_session_t *s, const char *target_id, const char *replacement_text) {
    pm_session_entry_t *e = session_new_entry(s, "context_edit");
    if (!e) return NULL;
    if (target_id) strncpy(e->target_id, target_id, sizeof(e->target_id) - 1);
    e->omit_target = (replacement_text == NULL);
    if (replacement_text) e->replacement_text = strdup(replacement_text);
    if (s->persist) {
        pm_buf_t b;
        session_begin_json(&b, e);
        json_kv_str(&b, ",\"targetId\":", e->target_id, strlen(e->target_id));
        if (e->omit_target) {
            pm_buf_append_cstr(&b, ",\"replacement\":null");
        } else {
            json_kv_str(&b, ",\"replacement\":{\"content\":", e->replacement_text, strlen(e->replacement_text));
            pm_buf_append_char(&b, '}');
        }
        session_finish_json(s, &b);
    }
    return e->id;
}

const char *pm_session_append_label(pm_session_t *s, const char *target_id, const char *label) {
    pm_session_entry_t *e = session_new_entry(s, "label");
    if (!e) return NULL;
    if (target_id) strncpy(e->target_id, target_id, sizeof(e->target_id) - 1);
    if (label) e->label = strdup(label);
    return e->id;
}

int pm_session_branch_to(pm_session_t *s, const char *entry_id) {
    if (!entry_id || !entry_id[0]) {
        s->leaf_id[0] = '\0';
        return 0;
    }
    for (size_t i = 0; i < s->count; i++) {
        if (strcmp(s->entries[i].id, entry_id) == 0) {
            strncpy(s->leaf_id, entry_id, sizeof(s->leaf_id) - 1);
            return 0;
        }
    }
    return -1;
}

static bool copy_jstr(const pm_json_val_t *obj, const char *key, char *dst, size_t cap) {
    pm_str_t s = {0};
    if (!pm_json_get_str(obj, key, &s)) return false;
    size_t n = s.len < cap - 1 ? s.len : cap - 1;
    memcpy(dst, s.ptr, n);
    dst[n] = '\0';
    return true;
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
    char typ[32];
    if (!root || root->type != PM_JSON_OBJECT || !copy_jstr(root, "type", typ, sizeof(typ))) return;
    if (strcmp(typ, "session") == 0) {
        copy_jstr(root, "id", ctx->s->session_id, sizeof(ctx->s->session_id));
        copy_jstr(root, "cwd", ctx->s->cwd, sizeof(ctx->s->cwd));
        return;
    }
    pm_session_entry_t *e = session_new_entry(ctx->s, NULL);
    if (!e) return;
    strcpy(e->type, typ);
    if (copy_jstr(root, "id", e->id, sizeof(e->id))) strncpy(ctx->s->leaf_id, e->id, sizeof(ctx->s->leaf_id) - 1);
    copy_jstr(root, "parentId", e->parent_id, sizeof(e->parent_id));
    copy_jstr(root, "timestamp", e->timestamp, sizeof(e->timestamp));

    if (strcmp(typ, "message") == 0) {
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
            pm_json_get_bool(mv, "isError", &e->msg.is_error);
            e->has_msg = true;
        }
    } else if (strcmp(typ, "compaction") == 0) {
        pm_str_t sum = {0};
        double tb = 0;
        if (pm_json_get_str(root, "summary", &sum)) e->summary = strndup(sum.ptr, sum.len);
        copy_jstr(root, "firstKeptEntryId", e->first_kept_id, sizeof(e->first_kept_id));
        if (pm_json_get_num(root, "tokensBefore", &tb)) e->tokens_before = (uint64_t)tb;
    } else if (strcmp(typ, "context_edit") == 0) {
        copy_jstr(root, "targetId", e->target_id, sizeof(e->target_id));
        pm_json_val_t *rep = pm_json_obj_get(root, "replacement");
        if (!rep || rep->type == PM_JSON_NULL) e->omit_target = true;
        else {
            pm_str_t rc = {0};
            if (pm_json_get_str(rep, "content", &rc)) e->replacement_text = strndup(rc.ptr, rc.len);
        }
    }
}

int pm_session_load(pm_session_t *s, const char *file_path) {
    int fd = open(file_path, O_RDONLY);
    if (fd < 0) return -1;
    pm_session_init(s, "", file_path, false);
    pm_arena_t arena;
    pm_arena_init(&arena, 2 * 1024 * 1024);
    pm_jsonl_reader_t jr;
    pm_jsonl_init(&jr);
    session_load_ctx_t ctx = { s, &arena };
    char buf[2048];
    ssize_t n;
    while ((n = read(fd, buf, sizeof(buf))) > 0) pm_jsonl_push(&jr, buf, (size_t)n, on_session_line, &ctx);
    pm_jsonl_end(&jr, on_session_line, &ctx);
    close(fd);
    pm_jsonl_free(&jr);
    pm_arena_destroy(&arena);
    s->persist = true;
    s->fd = open(file_path, O_WRONLY | O_APPEND, 0644);
    return 0;
}

size_t pm_session_project(const pm_session_t *s, pm_message_t **out_msgs) {
    pm_message_t *msgs = (pm_message_t *)calloc(s->count + 4, sizeof(*msgs));
    size_t *chain = (size_t *)malloc((s->count ? s->count : 1) * sizeof(size_t));
    size_t count = 0, chain_len = 0;
    const char *cur = s->leaf_id;
    while (cur && cur[0] && chain_len < s->count) {
        size_t i = s->count;
        while (i > 0 && strcmp(s->entries[i - 1].id, cur) != 0) i--;
        if (i == 0) break;
        chain[chain_len++] = i - 1;
        cur = s->entries[i - 1].parent_id;
    }
    for (size_t i = 0; i < chain_len / 2; i++) {
        size_t tmp = chain[i];
        chain[i] = chain[chain_len - 1 - i];
        chain[chain_len - 1 - i] = tmp;
    }

    int last_compact = -1;
    for (size_t ci = 0; ci < chain_len; ci++) {
        if (strcmp(s->entries[chain[ci]].type, "compaction") == 0) last_compact = (int)ci;
    }
    size_t start_ci = 0;
    if (last_compact >= 0) {
        const pm_session_entry_t *ce = &s->entries[chain[last_compact]];
        msgs[count++] = pm_msg_user(ce->summary ? ce->summary : "");
        start_ci = (size_t)last_compact + 1;
        if (ce->first_kept_id[0]) {
            for (size_t ci = 0; ci < chain_len; ci++) {
                if (strcmp(s->entries[chain[ci]].id, ce->first_kept_id) == 0) { start_ci = ci; break; }
            }
        }
    }

    for (size_t ci = start_ci; ci < chain_len; ci++) {
        const pm_session_entry_t *e = &s->entries[chain[ci]];
        if (!e->has_msg) continue;
        bool omitted = false;
        const char *replaced = NULL;
        for (size_t cj = ci + 1; cj < chain_len; cj++) {
            const pm_session_entry_t *ed = &s->entries[chain[cj]];
            if (strcmp(ed->type, "context_edit") == 0 && strcmp(ed->target_id, e->id) == 0) {
                omitted = ed->omit_target;
                replaced = omitted ? NULL : ed->replacement_text;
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
    free(chain);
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
        if (m->role == PM_ROLE_ASSISTANT && m->stop_reason != PM_STOP_ABORTED && m->stop_reason != PM_STOP_ERROR) {
            uint64_t total = m->usage.total_tokens ? m->usage.total_tokens :
                (m->usage.input + m->usage.output + m->usage.cache_read + m->usage.cache_write);
            if (total > 0) {
                for (size_t j = i; j < count; j++) total += pm_estimate_tokens_msg(&msgs[j]);
                return total;
            }
        }
    }
    uint64_t total = 0;
    for (size_t i = 0; i < count; i++) total += pm_estimate_tokens_msg(&msgs[i]);
    return total;
}
