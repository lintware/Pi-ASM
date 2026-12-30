#include "pi_metal.h"
#include <stdlib.h>
#include <string.h>

static inline bool is_dig(char c) { return (unsigned)(c - '0') <= 9u; }

typedef struct {
    pm_arena_t *arena;
    const char *src;
    size_t len;
    size_t pos;
    bool streaming;
    const char *err;
} pm_jp_t;

static inline __attribute__((always_inline)) void jp_skip_ws(pm_jp_t *p) {
    while (p->pos < p->len) {
        unsigned char c = (unsigned char)p->src[p->pos];
        if (c == ' ' || c == '\t' || c == '\n' || c == '\r') p->pos++;
        else break;
    }
}

static inline __attribute__((always_inline)) pm_json_val_t *jp_alloc_val(pm_jp_t *p, pm_json_type_t type) {
    pm_json_val_t *v = (pm_json_val_t *)pm_arena_alloc(p->arena, sizeof(*v), 8);
    if (!v) { p->err = "oom"; return NULL; }
    memset(v, 0, sizeof(*v));
    v->type = type;
    return v;
}

static int hex4(const char *s) {
    int v = 0;
    for (int i = 0; i < 4; i++) {
        char c = s[i];
        int d = (c >= '0' && c <= '9') ? (c - '0') : ((c >= 'a' && c <= 'f') ? (c - 'a' + 10) : ((c >= 'A' && c <= 'F') ? (c - 'A' + 10) : -1));
        if (d < 0) return -1;
        v = (v << 4) | d;
    }
    return v;
}

__attribute__((noinline))
static bool jp_parse_string_escaped(pm_jp_t *p, size_t start, pm_str_t *out) {
    char *dst = (char *)pm_arena_alloc(p->arena, p->len - start + 4, 1);
    if (!dst) { p->err = "oom"; return false; }
    size_t dlen = 0;
    static const char esc_in[] = "\"\\/bfnrt", esc_out[] = "\"\\/\b\f\n\r\t";
    while (p->pos < p->len) {
        char c = p->src[p->pos++];
        if (c == '"') { dst[dlen] = '\0'; out->ptr = dst; out->len = dlen; return true; }
        if (c == '\\') {
            if (p->pos >= p->len) break;
            char e = p->src[p->pos++];
            const char *hit = strchr(esc_in, e);
            if (hit) { dst[dlen++] = esc_out[hit - esc_in]; continue; }
            if (e == 'u') {
                int h = (p->pos + 4 <= p->len) ? hex4(p->src + p->pos) : -1;
                if (h < 0) {
                    if (p->streaming) { if (p->pos + 4 > p->len) { p->pos = p->len; break; } dst[dlen++] = '\\'; dst[dlen++] = 'u'; continue; }
                    p->err = "bad unicode";
                    return false;
                }
                p->pos += 4;
                uint32_t cp = (uint32_t)h;
                if (cp >= 0xD800u && cp <= 0xDBFFu && p->pos + 6 <= p->len && p->src[p->pos] == '\\' && p->src[p->pos + 1] == 'u') {
                    int lo = hex4(p->src + p->pos + 2);
                    if (lo >= 0xDC00 && lo <= 0xDFFF) { p->pos += 6; cp = 0x10000u + (((cp - 0xD800u) << 10) | ((uint32_t)lo - 0xDC00u)); }
                }
                dlen += pm_utf8_encode(cp, dst + dlen);
                continue;
            }
            if (!p->streaming) { p->err = "bad escape"; return false; }
            dst[dlen++] = '\\';
            dst[dlen++] = e;
        } else {
            if (!p->streaming && (unsigned char)c < 0x20) { p->err = "ctrl char"; return false; }
            dst[dlen++] = c;
        }
    }
    if (p->streaming) { dst[dlen] = '\0'; out->ptr = dst; out->len = dlen; return true; }
    p->err = "unterminated string";
    return false;
}

static bool jp_parse_string_raw(pm_jp_t *p, pm_str_t *out) {
    if (p->pos >= p->len || p->src[p->pos] != '"') { p->err = "expected string"; return false; }
    size_t start = ++p->pos;
    int64_t hit = pm_neon_json_str_end((const uint8_t *)(p->src + start), p->len - start);
    if (hit >= 0 && p->src[start + (size_t)hit] == '"') {
        out->ptr = p->src + start;
        out->len = (size_t)hit;
        p->pos = start + (size_t)hit + 1;
        return true;
    }
    if (hit < 0 && p->streaming) {
        out->ptr = p->src + start;
        out->len = p->len - start;
        p->pos = p->len;
        return true;
    }
    return jp_parse_string_escaped(p, start, out);
}

__attribute__((noinline))
static void *jp_grow_arr(pm_jp_t *p, void *old, size_t count, size_t elem_sz, size_t *cap) {
    size_t ncap = (*cap) * 2;
    void *n = pm_arena_alloc(p->arena, ncap * elem_sz, 8);
    if (!n) { p->err = "oom"; return NULL; }
    memcpy(n, old, count * elem_sz);
    *cap = ncap;
    return n;
}

static pm_json_val_t *jp_parse_value(pm_jp_t *p, int depth);

static int jp_sep(pm_jp_t *p, char close_ch) {
    jp_skip_ws(p);
    if (p->pos < p->len && p->src[p->pos] == ',') { p->pos++; return 0; }
    if (p->pos < p->len && p->src[p->pos] == close_ch) { p->pos++; return 1; }
    if (!p->streaming) { p->err = "bad sep"; return -1; }
    return p->pos >= p->len ? 1 : 0;
}

static pm_json_val_t *jp_parse_array(pm_jp_t *p, int depth) {
    pm_json_val_t *arr = jp_alloc_val(p, PM_JSON_ARRAY);
    if (!arr) return NULL;
    p->pos++;
    jp_skip_ws(p);
    if (p->pos < p->len && p->src[p->pos] == ']') { p->pos++; return arr; }
    size_t cap = 8, count = 0;
    pm_json_val_t **items = (pm_json_val_t **)pm_arena_alloc(p->arena, cap * sizeof(*items), 8);
    if (!items) { p->err = "oom"; return NULL; }
    while (p->pos < p->len) {
        jp_skip_ws(p);
        if (p->pos >= p->len) break;
        if (p->src[p->pos] == ']') { p->pos++; goto done; }
        pm_json_val_t *elem = jp_parse_value(p, depth + 1);
        if (!elem) { if (p->streaming) break; return NULL; }
        if (count == cap && !(items = (pm_json_val_t **)jp_grow_arr(p, items, count, sizeof(*items), &cap))) return NULL;
        items[count++] = elem;
        int sr = jp_sep(p, ']');
        if (sr < 0) return NULL;
        if (sr > 0) goto done;
    }
    if (!p->streaming) { p->err = "bad array"; return NULL; }
done:
    arr->v.arr.items = items;
    arr->v.arr.count = count;
    arr->v.arr.cap = cap;
    return arr;
}

static pm_json_val_t *jp_parse_object(pm_jp_t *p, int depth) {
    pm_json_val_t *obj = jp_alloc_val(p, PM_JSON_OBJECT);
    if (!obj) return NULL;
    p->pos++;
    jp_skip_ws(p);
    if (p->pos < p->len && p->src[p->pos] == '}') { p->pos++; return obj; }
    size_t cap = 8, count = 0;
    pm_json_kv_t *entries = (pm_json_kv_t *)pm_arena_alloc(p->arena, cap * sizeof(*entries), 8);
    if (!entries) { p->err = "oom"; return NULL; }
    while (p->pos < p->len) {
        jp_skip_ws(p);
        if (p->pos >= p->len) break;
        if (p->src[p->pos] == '}') { p->pos++; goto done; }
        pm_str_t key = {0};
        if (!jp_parse_string_raw(p, &key)) { if (p->streaming) break; return NULL; }
        jp_skip_ws(p);
        if (p->pos >= p->len || p->src[p->pos] != ':') {
            if (p->streaming && p->pos >= p->len) break;
            if (!p->streaming) { p->err = "expected colon"; return NULL; }
        } else p->pos++;
        jp_skip_ws(p);
        if (p->pos >= p->len) { if (p->streaming) break; p->err = "expected val"; return NULL; }
        pm_json_val_t *val = jp_parse_value(p, depth + 1);
        if (!val) { if (p->streaming) break; return NULL; }
        if (count == cap && !(entries = (pm_json_kv_t *)jp_grow_arr(p, entries, count, sizeof(*entries), &cap))) return NULL;
        entries[count++] = (pm_json_kv_t){ key, val };
        int sr = jp_sep(p, '}');
        if (sr < 0) return NULL;
        if (sr > 0) goto done;
    }
    if (!p->streaming) { p->err = "bad object"; return NULL; }
done:
    obj->v.obj.entries = entries;
    obj->v.obj.count = count;
    obj->v.obj.cap = cap;
    return obj;
}

static pm_json_val_t *jp_parse_number(pm_jp_t *p) {
    char tmp[128];
    size_t start = p->pos, nlen = 0;
    if (p->pos < p->len && p->src[p->pos] == '-') tmp[nlen++] = p->src[p->pos++];
    if (p->pos >= p->len || !is_dig(p->src[p->pos])) { p->err = "bad num"; return NULL; }
    while (p->pos < p->len && nlen < 127) {
        char c = p->src[p->pos];
        if (is_dig(c) || c == '.' || c == 'e' || c == 'E' || c == '+' || c == '-') tmp[nlen++] = p->src[p->pos++];
        else break;
    }
    tmp[nlen] = '\0';
    char *end = NULL;
    double d = strtod(tmp, &end);
    if (end == tmp || (!p->streaming && (size_t)(end - tmp) != nlen)) { p->err = "bad num"; return NULL; }
    p->pos = start + (size_t)(end - tmp);
    pm_json_val_t *v = jp_alloc_val(p, PM_JSON_NUMBER);
    if (v) v->v.num = d;
    return v;
}

static bool match_lit(pm_jp_t *p, const char *lit, size_t ll) {
    size_t rem = p->len - p->pos;
    if (rem >= ll && memcmp(p->src + p->pos, lit, ll) == 0) { p->pos += ll; return true; }
    if (p->streaming && rem > 0 && rem < ll && memcmp(p->src + p->pos, lit, rem) == 0) { p->pos = p->len; return true; }
    return false;
}

static pm_json_val_t *jp_parse_value(pm_jp_t *p, int depth) {
    if (depth > 128) { p->err = "depth"; return NULL; }
    jp_skip_ws(p);
    if (p->pos >= p->len) { p->err = "eof"; return NULL; }
    char c = p->src[p->pos];
    if (c == '{') return jp_parse_object(p, depth);
    if (c == '[') return jp_parse_array(p, depth);
    if (c == '"') {
        pm_json_val_t *v = jp_alloc_val(p, PM_JSON_STRING);
        return (v && jp_parse_string_raw(p, &v->v.str)) ? v : NULL;
    }
    if (c == 't' && match_lit(p, "true", 4)) { pm_json_val_t *v = jp_alloc_val(p, PM_JSON_BOOL); if (v) v->v.b = true; return v; }
    if (c == 'f' && match_lit(p, "false", 5)) { return jp_alloc_val(p, PM_JSON_BOOL); }
    if (c == 'n' && match_lit(p, "null", 4)) return jp_alloc_val(p, PM_JSON_NULL);
    if (c == '-' || is_dig(c)) return jp_parse_number(p);
    p->err = "bad token";
    return NULL;
}

pm_json_val_t *pm_json_parse(pm_arena_t *arena, const char *src, size_t len, const char **err_out) {
    pm_jp_t p = { arena, src, len, 0, false, NULL };
    pm_json_val_t *v = jp_parse_value(&p, 0);
    if (v) { jp_skip_ws(&p); if (p.pos != p.len) { p.err = "trailing"; v = NULL; } }
    if (err_out) *err_out = p.err;
    return v;
}

pm_json_val_t *pm_json_parse_streaming(pm_arena_t *arena, const char *src, size_t len) {
    pm_jp_t p = { arena, src, len, 0, true, NULL };
    return jp_parse_value(&p, 0);
}

pm_json_val_t *pm_json_obj_get(const pm_json_val_t *obj, const char *key) {
    if (!obj || obj->type != PM_JSON_OBJECT || !key) return NULL;
    size_t klen = strlen(key);
    for (size_t i = 0; i < obj->v.obj.count; i++) {
        if (obj->v.obj.entries[i].key.len == klen && pm_neon_memeq(obj->v.obj.entries[i].key.ptr, key, klen)) {
            return obj->v.obj.entries[i].val;
        }
    }
    return NULL;
}

bool pm_json_get_str(const pm_json_val_t *obj, const char *key, pm_str_t *out) {
    pm_json_val_t *v = pm_json_obj_get(obj, key);
    if (!v || v->type != PM_JSON_STRING) return false;
    if (out) *out = v->v.str;
    return true;
}

bool pm_json_get_num(const pm_json_val_t *obj, const char *key, double *out) {
    pm_json_val_t *v = pm_json_obj_get(obj, key);
    if (!v || v->type != PM_JSON_NUMBER) return false;
    if (out) *out = v->v.num;
    return true;
}

bool pm_json_get_bool(const pm_json_val_t *obj, const char *key, bool *out) {
    pm_json_val_t *v = pm_json_obj_get(obj, key);
    if (!v || v->type != PM_JSON_BOOL) return false;
    if (out) *out = v->v.b;
    return true;
}
