#include "pi_metal.h"
#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    pm_arena_t *arena;
    const char *src;
    size_t len;
    size_t pos;
    bool streaming;
    const char *err;
} pm_jp_t;

static void jp_skip_ws(pm_jp_t *p) {
    while (p->pos < p->len) {
        unsigned char c = (unsigned char)p->src[p->pos];
        if (c == ' ' || c == '\t' || c == '\n' || c == '\r') p->pos++;
        else break;
    }
}

static pm_json_val_t *jp_alloc_val(pm_jp_t *p, pm_json_type_t type) {
    pm_json_val_t *v = (pm_json_val_t *)pm_arena_alloc(p->arena, sizeof(pm_json_val_t), 8);
    if (!v) {
        p->err = "arena exhausted";
        return NULL;
    }
    memset(v, 0, sizeof(*v));
    v->type = type;
    return v;
}

static int hex_val(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static size_t encode_utf8(uint32_t cp, char *out) {
    if (cp <= 0x7Fu) {
        out[0] = (char)cp;
        return 1;
    } else if (cp <= 0x7FFu) {
        out[0] = (char)(0xC0u | (cp >> 6));
        out[1] = (char)(0x80u | (cp & 0x3Fu));
        return 2;
    } else if (cp <= 0xFFFFu) {
        out[0] = (char)(0xE0u | (cp >> 12));
        out[1] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
        out[2] = (char)(0x80u | (cp & 0x3Fu));
        return 3;
    }
    out[0] = (char)(0xF0u | (cp >> 18));
    out[1] = (char)(0x80u | ((cp >> 12) & 0x3Fu));
    out[2] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
    out[3] = (char)(0x80u | (cp & 0x3Fu));
    return 4;
}

static bool jp_parse_string_raw(pm_jp_t *p, pm_str_t *out) {
    if (p->pos >= p->len || p->src[p->pos] != '"') {
        p->err = "expected string";
        return false;
    }
    p->pos++;
    size_t start = p->pos;
    const uint8_t *q = pm_neon_memchr((const uint8_t *)(p->src + start), p->len - start, '"');
    const uint8_t *bs = pm_neon_memchr((const uint8_t *)(p->src + start), q ? (size_t)(q - (const uint8_t *)(p->src + start)) : (p->len - start), '\\');
    if (q && !bs) {
        size_t slen = (size_t)(q - (const uint8_t *)(p->src + start));
        out->ptr = p->src + start;
        out->len = slen;
        p->pos = start + slen + 1;
        return true;
    }
    if (!q && !bs && p->streaming) {
        out->ptr = p->src + start;
        out->len = p->len - start;
        p->pos = p->len;
        return true;
    }

    size_t max_len = p->len - start + 4;
    char *dst = (char *)pm_arena_alloc(p->arena, max_len, 1);
    if (!dst) {
        p->err = "arena exhausted";
        return false;
    }
    size_t dlen = 0;
    while (p->pos < p->len) {
        char c = p->src[p->pos++];
        if (c == '"') {
            dst[dlen] = '\0';
            out->ptr = dst;
            out->len = dlen;
            return true;
        }
        if (c == '\\') {
            if (p->pos >= p->len) {
                if (p->streaming) break;
                p->err = "unterminated escape";
                return false;
            }
            char e = p->src[p->pos++];
            switch (e) {
                case '"': dst[dlen++] = '"'; break;
                case '\\': dst[dlen++] = '\\'; break;
                case '/': dst[dlen++] = '/'; break;
                case 'b': dst[dlen++] = '\b'; break;
                case 'f': dst[dlen++] = '\f'; break;
                case 'n': dst[dlen++] = '\n'; break;
                case 'r': dst[dlen++] = '\r'; break;
                case 't': dst[dlen++] = '\t'; break;
                case 'u': {
                    if (p->pos + 4 > p->len) {
                        if (p->streaming) {
                            p->pos = p->len;
                            dst[dlen] = '\0';
                            out->ptr = dst;
                            out->len = dlen;
                            return true;
                        }
                        p->err = "short unicode escape";
                        return false;
                    }
                    int h0 = hex_val(p->src[p->pos]);
                    int h1 = hex_val(p->src[p->pos + 1]);
                    int h2 = hex_val(p->src[p->pos + 2]);
                    int h3 = hex_val(p->src[p->pos + 3]);
                    if (h0 < 0 || h1 < 0 || h2 < 0 || h3 < 0) {
                        if (p->streaming) {
                            dst[dlen++] = '\\';
                            dst[dlen++] = 'u';
                            break;
                        }
                        p->err = "invalid unicode escape";
                        return false;
                    }
                    p->pos += 4;
                    uint32_t cp = (uint32_t)((h0 << 12) | (h1 << 8) | (h2 << 4) | h3);
                    if (cp >= 0xD800u && cp <= 0xDBFFu && p->pos + 6 <= p->len &&
                        p->src[p->pos] == '\\' && p->src[p->pos + 1] == 'u') {
                        int l0 = hex_val(p->src[p->pos + 2]);
                        int l1 = hex_val(p->src[p->pos + 3]);
                        int l2 = hex_val(p->src[p->pos + 4]);
                        int l3 = hex_val(p->src[p->pos + 5]);
                        if (l0 >= 0 && l1 >= 0 && l2 >= 0 && l3 >= 0) {
                            uint32_t lo = (uint32_t)((l0 << 12) | (l1 << 8) | (l2 << 4) | l3);
                            if (lo >= 0xDC00u && lo <= 0xDFFFu) {
                                p->pos += 6;
                                cp = 0x10000u + (((cp - 0xD800u) << 10) | (lo - 0xDC00u));
                            }
                        }
                    }
                    dlen += encode_utf8(cp, dst + dlen);
                    break;
                }
                default:
                    if (p->streaming) {
                        dst[dlen++] = '\\';
                        dst[dlen++] = e;
                    } else {
                        p->err = "invalid escape";
                        return false;
                    }
                    break;
            }
        } else {
            if (!p->streaming && (unsigned char)c < 0x20) {
                p->err = "control char in string";
                return false;
            }
            dst[dlen++] = c;
        }
    }
    if (p->streaming) {
        dst[dlen] = '\0';
        out->ptr = dst;
        out->len = dlen;
        return true;
    }
    p->err = "unterminated string";
    return false;
}

static pm_json_val_t *jp_parse_value(pm_jp_t *p, int depth);

static pm_json_val_t *jp_parse_array(pm_jp_t *p, int depth) {
    pm_json_val_t *arr = jp_alloc_val(p, PM_JSON_ARRAY);
    if (!arr) return NULL;
    p->pos++;
    jp_skip_ws(p);
    if (p->pos < p->len && p->src[p->pos] == ']') {
        p->pos++;
        return arr;
    }
    size_t cap = 8;
    pm_json_val_t **items = (pm_json_val_t **)pm_arena_alloc(p->arena, cap * sizeof(pm_json_val_t *), 8);
    if (!items) {
        p->err = "arena exhausted";
        return NULL;
    }
    size_t count = 0;
    while (p->pos < p->len) {
        jp_skip_ws(p);
        if (p->pos >= p->len) break;
        if (p->src[p->pos] == ']') {
            p->pos++;
            arr->v.arr.items = items;
            arr->v.arr.count = count;
            arr->v.arr.cap = cap;
            return arr;
        }
        pm_json_val_t *elem = jp_parse_value(p, depth + 1);
        if (!elem) {
            if (p->streaming) break;
            return NULL;
        }
        if (count == cap) {
            size_t ncap = cap * 2;
            pm_json_val_t **nitems = (pm_json_val_t **)pm_arena_alloc(p->arena, ncap * sizeof(pm_json_val_t *), 8);
            if (!nitems) {
                p->err = "arena exhausted";
                return NULL;
            }
            memcpy(nitems, items, count * sizeof(pm_json_val_t *));
            items = nitems;
            cap = ncap;
        }
        items[count++] = elem;
        jp_skip_ws(p);
        if (p->pos < p->len && p->src[p->pos] == ',') {
            p->pos++;
        } else if (p->pos < p->len && p->src[p->pos] == ']') {
            p->pos++;
            arr->v.arr.items = items;
            arr->v.arr.count = count;
            arr->v.arr.cap = cap;
            return arr;
        } else if (!p->streaming) {
            p->err = "expected comma or closing bracket";
            return NULL;
        }
    }
    if (p->streaming) {
        arr->v.arr.items = items;
        arr->v.arr.count = count;
        arr->v.arr.cap = cap;
        return arr;
    }
    p->err = "unterminated array";
    return NULL;
}

static pm_json_val_t *jp_parse_object(pm_jp_t *p, int depth) {
    pm_json_val_t *obj = jp_alloc_val(p, PM_JSON_OBJECT);
    if (!obj) return NULL;
    p->pos++;
    jp_skip_ws(p);
    if (p->pos < p->len && p->src[p->pos] == '}') {
        p->pos++;
        return obj;
    }
    size_t cap = 8;
    pm_json_kv_t *entries = (pm_json_kv_t *)pm_arena_alloc(p->arena, cap * sizeof(pm_json_kv_t), 8);
    if (!entries) {
        p->err = "arena exhausted";
        return NULL;
    }
    size_t count = 0;
    while (p->pos < p->len) {
        jp_skip_ws(p);
        if (p->pos >= p->len) break;
        if (p->src[p->pos] == '}') {
            p->pos++;
            obj->v.obj.entries = entries;
            obj->v.obj.count = count;
            obj->v.obj.cap = cap;
            return obj;
        }
        pm_str_t key = { NULL, 0 };
        if (!jp_parse_string_raw(p, &key)) {
            if (p->streaming) break;
            return NULL;
        }
        jp_skip_ws(p);
        if (p->pos >= p->len) {
            if (p->streaming) break;
            p->err = "expected colon";
            return NULL;
        }
        if (p->src[p->pos] == ':') {
            p->pos++;
        } else if (!p->streaming) {
            p->err = "expected colon";
            return NULL;
        }
        jp_skip_ws(p);
        if (p->pos >= p->len) {
            if (p->streaming) break;
            p->err = "expected value";
            return NULL;
        }
        pm_json_val_t *val = jp_parse_value(p, depth + 1);
        if (!val) {
            if (p->streaming) break;
            return NULL;
        }
        if (count == cap) {
            size_t ncap = cap * 2;
            pm_json_kv_t *nentries = (pm_json_kv_t *)pm_arena_alloc(p->arena, ncap * sizeof(pm_json_kv_t), 8);
            if (!nentries) {
                p->err = "arena exhausted";
                return NULL;
            }
            memcpy(nentries, entries, count * sizeof(pm_json_kv_t));
            entries = nentries;
            cap = ncap;
        }
        entries[count].key = key;
        entries[count].val = val;
        count++;
        jp_skip_ws(p);
        if (p->pos < p->len && p->src[p->pos] == ',') {
            p->pos++;
        } else if (p->pos < p->len && p->src[p->pos] == '}') {
            p->pos++;
            obj->v.obj.entries = entries;
            obj->v.obj.count = count;
            obj->v.obj.cap = cap;
            return obj;
        } else if (!p->streaming) {
            p->err = "expected comma or closing brace";
            return NULL;
        }
    }
    if (p->streaming) {
        obj->v.obj.entries = entries;
        obj->v.obj.count = count;
        obj->v.obj.cap = cap;
        return obj;
    }
    p->err = "unterminated object";
    return NULL;
}

static pm_json_val_t *jp_parse_number(pm_jp_t *p) {
    size_t start = p->pos;
    if (p->pos < p->len && p->src[p->pos] == '-') p->pos++;
    if (p->pos >= p->len || !isdigit((unsigned char)p->src[p->pos])) {
        p->err = "invalid number";
        return NULL;
    }
    while (p->pos < p->len && isdigit((unsigned char)p->src[p->pos])) p->pos++;
    if (p->pos < p->len && p->src[p->pos] == '.') {
        p->pos++;
        size_t fstart = p->pos;
        while (p->pos < p->len && isdigit((unsigned char)p->src[p->pos])) p->pos++;
        if (p->pos == fstart && !p->streaming) {
            p->err = "invalid fractional number";
            return NULL;
        }
    }
    if (p->pos < p->len && (p->src[p->pos] == 'e' || p->src[p->pos] == 'E')) {
        size_t exp_pos = p->pos;
        p->pos++;
        if (p->pos < p->len && (p->src[p->pos] == '+' || p->src[p->pos] == '-')) p->pos++;
        size_t dstart = p->pos;
        while (p->pos < p->len && isdigit((unsigned char)p->src[p->pos])) p->pos++;
        if (p->pos == dstart) {
            if (p->streaming) {
                p->pos = exp_pos;
            } else {
                p->err = "invalid exponent";
                return NULL;
            }
        }
    }
    char tmp[128];
    size_t nlen = p->pos - start;
    if (nlen >= sizeof(tmp)) {
        p->err = "number too long";
        return NULL;
    }
    memcpy(tmp, p->src + start, nlen);
    tmp[nlen] = '\0';
    pm_json_val_t *v = jp_alloc_val(p, PM_JSON_NUMBER);
    if (!v) return NULL;
    v->v.num = strtod(tmp, NULL);
    return v;
}

static bool match_lit_or_prefix(pm_jp_t *p, const char *lit, size_t lit_len) {
    size_t rem = p->len - p->pos;
    if (rem >= lit_len && memcmp(p->src + p->pos, lit, lit_len) == 0) {
        p->pos += lit_len;
        return true;
    }
    if (p->streaming && rem > 0 && rem < lit_len && memcmp(p->src + p->pos, lit, rem) == 0) {
        p->pos = p->len;
        return true;
    }
    return false;
}

static pm_json_val_t *jp_parse_value(pm_jp_t *p, int depth) {
    if (depth > 128) {
        p->err = "nesting depth exceeded";
        return NULL;
    }
    jp_skip_ws(p);
    if (p->pos >= p->len) {
        p->err = "unexpected end of json";
        return NULL;
    }
    char c = p->src[p->pos];
    if (c == '{') return jp_parse_object(p, depth);
    if (c == '[') return jp_parse_array(p, depth);
    if (c == '"') {
        pm_json_val_t *v = jp_alloc_val(p, PM_JSON_STRING);
        if (!v) return NULL;
        if (!jp_parse_string_raw(p, &v->v.str)) return NULL;
        return v;
    }
    if (c == 't' && match_lit_or_prefix(p, "true", 4)) {
        pm_json_val_t *v = jp_alloc_val(p, PM_JSON_BOOL);
        if (v) v->v.b = true;
        return v;
    }
    if (c == 'f' && match_lit_or_prefix(p, "false", 5)) {
        pm_json_val_t *v = jp_alloc_val(p, PM_JSON_BOOL);
        if (v) v->v.b = false;
        return v;
    }
    if (c == 'n' && match_lit_or_prefix(p, "null", 4)) {
        return jp_alloc_val(p, PM_JSON_NULL);
    }
    if (c == '-' || isdigit((unsigned char)c)) {
        return jp_parse_number(p);
    }
    p->err = "unexpected token";
    return NULL;
}

pm_json_val_t *pm_json_parse(pm_arena_t *arena, const char *src, size_t len, const char **err_out) {
    pm_jp_t p = { arena, src, len, 0, false, NULL };
    pm_json_val_t *v = jp_parse_value(&p, 0);
    if (v) {
        jp_skip_ws(&p);
        if (p.pos != p.len) {
            p.err = "trailing data";
            v = NULL;
        }
    }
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
        if (obj->v.obj.entries[i].key.len == klen &&
            pm_neon_memeq(obj->v.obj.entries[i].key.ptr, key, klen)) {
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

void pm_json_stringify(const pm_json_val_t *val, pm_buf_t *out) {
    if (!val || val->type == PM_JSON_NULL) {
        pm_buf_append(out, "null", 4);
        return;
    }
    switch (val->type) {
        case PM_JSON_BOOL:
            if (val->v.b) pm_buf_append(out, "true", 4);
            else pm_buf_append(out, "false", 5);
            break;
        case PM_JSON_NUMBER: {
            double d = val->v.num;
            if (isfinite(d) && d == (double)(int64_t)d && fabs(d) < 9e15) {
                pm_buf_append_i64(out, (int64_t)d);
            } else {
                char tmp[64];
                int n = snprintf(tmp, sizeof(tmp), "%.17g", d);
                if (n > 0) pm_buf_append(out, tmp, (size_t)n);
            }
            break;
        }
        case PM_JSON_STRING:
            pm_buf_append_json_str(out, val->v.str.ptr, val->v.str.len);
            break;
        case PM_JSON_ARRAY:
            pm_buf_append_char(out, '[');
            for (size_t i = 0; i < val->v.arr.count; i++) {
                if (i > 0) pm_buf_append_char(out, ',');
                pm_json_stringify(val->v.arr.items[i], out);
            }
            pm_buf_append_char(out, ']');
            break;
        case PM_JSON_OBJECT:
            pm_buf_append_char(out, '{');
            for (size_t i = 0; i < val->v.obj.count; i++) {
                if (i > 0) pm_buf_append_char(out, ',');
                pm_buf_append_json_str(out, val->v.obj.entries[i].key.ptr, val->v.obj.entries[i].key.len);
                pm_buf_append_char(out, ':');
                pm_json_stringify(val->v.obj.entries[i].val, out);
            }
            pm_buf_append_char(out, '}');
            break;
        default:
            break;
    }
}

void pm_sse_init(pm_sse_decoder_t *dec) {
    memset(dec, 0, sizeof(*dec));
    pm_buf_init(&dec->pending, 256);
    pm_buf_init(&dec->event_name, 64);
    pm_buf_init(&dec->data_buf, 512);
}

void pm_sse_free(pm_sse_decoder_t *dec) {
    pm_buf_free(&dec->pending);
    pm_buf_free(&dec->event_name);
    pm_buf_free(&dec->data_buf);
}

void pm_sse_event_free(pm_sse_event_t *ev) {
    free(ev->event);
    free(ev->data);
    ev->event = NULL;
    ev->data = NULL;
    ev->data_len = 0;
}

static bool sse_flush(pm_sse_decoder_t *dec, pm_sse_event_t *out) {
    if (!dec->has_event && !dec->has_data) {
        pm_buf_clear(&dec->event_name);
        return false;
    }
    out->event = dec->has_event ? strndup(dec->event_name.data, dec->event_name.len) : NULL;
    out->data = strndup(dec->data_buf.data, dec->data_buf.len);
    out->data_len = dec->data_buf.len;
    dec->has_event = false;
    dec->has_data = false;
    pm_buf_clear(&dec->event_name);
    pm_buf_clear(&dec->data_buf);
    return true;
}

static bool sse_process_line(pm_sse_decoder_t *dec, const char *line, size_t len, pm_sse_event_t *out) {
    if (len == 0) return sse_flush(dec, out);
    if (line[0] == ':') return false;
    const uint8_t *colon = pm_neon_memchr((const uint8_t *)line, len, ':');
    const char *field = line;
    size_t flen = colon ? (size_t)(colon - (const uint8_t *)line) : len;
    const char *val = colon ? (const char *)(colon + 1) : "";
    size_t vlen = colon ? (len - flen - 1) : 0;
    if (vlen > 0 && val[0] == ' ') {
        val++;
        vlen--;
    }
    if (flen == 5 && memcmp(field, "event", 5) == 0) {
        pm_buf_clear(&dec->event_name);
        pm_buf_append(&dec->event_name, val, vlen);
        dec->has_event = true;
    } else if (flen == 4 && memcmp(field, "data", 4) == 0) {
        if (dec->has_data) pm_buf_append_char(&dec->data_buf, '\n');
        pm_buf_append(&dec->data_buf, val, vlen);
        dec->has_data = true;
    }
    return false;
}

size_t pm_sse_push(pm_sse_decoder_t *dec, const char *chunk, size_t len, pm_sse_event_t *out, size_t max_out) {
    size_t produced = 0;
    size_t start = 0;
    if (dec->skip_leading_lf && len > 0 && chunk[0] == '\n') {
        start = 1;
    }
    if (len > 0) dec->skip_leading_lf = false;

    while (start < len) {
        int64_t rel = pm_neon_sse_scan_line((const uint8_t *)(chunk + start), len - start);
        if (rel < 0) {
            pm_buf_append(&dec->pending, chunk + start, len - start);
            break;
        }
        size_t pos = start + (size_t)rel;
        const char *line_ptr = chunk + start;
        size_t line_len = pos - start;
        if (dec->pending.len > 0) {
            pm_buf_append(&dec->pending, line_ptr, line_len);
            line_ptr = dec->pending.data;
            line_len = dec->pending.len;
        }
        if (produced < max_out && sse_process_line(dec, line_ptr, line_len, &out[produced])) {
            produced++;
        } else if (produced >= max_out) {
            pm_sse_event_t drop = {0};
            if (sse_process_line(dec, line_ptr, line_len, &drop)) pm_sse_event_free(&drop);
        }
        pm_buf_clear(&dec->pending);
        if (chunk[pos] == '\r') {
            if (pos + 1 == len) {
                dec->skip_leading_lf = true;
            } else if (chunk[pos + 1] == '\n') {
                pos++;
            }
        }
        start = pos + 1;
    }
    return produced;
}

size_t pm_sse_end(pm_sse_decoder_t *dec, pm_sse_event_t *out, size_t max_out) {
    size_t produced = 0;
    if (dec->pending.len > 0) {
        if (produced < max_out && sse_process_line(dec, dec->pending.data, dec->pending.len, &out[produced])) {
            produced++;
        }
        pm_buf_clear(&dec->pending);
    }
    dec->skip_leading_lf = false;
    if (produced < max_out && sse_flush(dec, &out[produced])) {
        produced++;
    }
    return produced;
}

void pm_jsonl_init(pm_jsonl_reader_t *r) {
    pm_buf_init(&r->pending, 512);
}

void pm_jsonl_free(pm_jsonl_reader_t *r) {
    pm_buf_free(&r->pending);
}

void pm_jsonl_push(pm_jsonl_reader_t *r, const char *chunk, size_t len, pm_jsonl_line_cb cb, void *ctx) {
    size_t start = 0;
    while (start < len) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(chunk + start), len - start, '\n');
        if (!nl) {
            pm_buf_append(&r->pending, chunk + start, len - start);
            break;
        }
        size_t pos = (size_t)(nl - (const uint8_t *)chunk);
        const char *lptr = chunk + start;
        size_t llen = pos - start;
        if (r->pending.len > 0) {
            pm_buf_append(&r->pending, lptr, llen);
            lptr = r->pending.data;
            llen = r->pending.len;
        }
        if (llen > 0 && lptr[llen - 1] == '\r') llen--;
        cb(lptr, llen, ctx);
        pm_buf_clear(&r->pending);
        start = pos + 1;
    }
}

void pm_jsonl_end(pm_jsonl_reader_t *r, pm_jsonl_line_cb cb, void *ctx) {
    if (r->pending.len > 0) {
        size_t llen = r->pending.len;
        if (llen > 0 && r->pending.data[llen - 1] == '\r') llen--;
        cb(r->pending.data, llen, ctx);
        pm_buf_clear(&r->pending);
    }
}
