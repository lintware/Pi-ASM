#include "pi_metal.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void pm_json_stringify(const pm_json_val_t *val, pm_buf_t *out) {
    if (!val || val->type == PM_JSON_NULL) { pm_buf_append(out, "null", 4); return; }
    if (val->type == PM_JSON_BOOL) { pm_buf_append(out, val->v.b ? "true" : "false", val->v.b ? 4 : 5); return; }
    if (val->type == PM_JSON_NUMBER) {
        double d = val->v.num;
        if (isfinite(d) && d == (double)(int64_t)d && fabs(d) < 9e15) pm_buf_append_i64(out, (int64_t)d);
        else { char tmp[64]; int n = snprintf(tmp, sizeof(tmp), "%.17g", d); if (n > 0) pm_buf_append(out, tmp, (size_t)n); }
        return;
    }
    if (val->type == PM_JSON_STRING) { pm_buf_append_json_str(out, val->v.str.ptr, val->v.str.len); return; }
    if (val->type == PM_JSON_ARRAY) {
        pm_buf_append_char(out, '[');
        for (size_t i = 0; i < val->v.arr.count; i++) {
            if (i) pm_buf_append_char(out, ',');
            pm_json_stringify(val->v.arr.items[i], out);
        }
        pm_buf_append_char(out, ']');
        return;
    }
    pm_buf_append_char(out, '{');
    for (size_t i = 0; i < val->v.obj.count; i++) {
        if (i) pm_buf_append_char(out, ',');
        pm_buf_append_json_str(out, val->v.obj.entries[i].key.ptr, val->v.obj.entries[i].key.len);
        pm_buf_append_char(out, ':');
        pm_json_stringify(val->v.obj.entries[i].val, out);
    }
    pm_buf_append_char(out, '}');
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
    memset(ev, 0, sizeof(*ev));
}

static bool sse_flush(pm_sse_decoder_t *dec, pm_sse_event_t *out) {
    if (!dec->has_event && !dec->has_data) { pm_buf_clear(&dec->event_name); return false; }
    out->event = dec->has_event ? strndup(dec->event_name.data, dec->event_name.len) : NULL;
    out->data = strndup(dec->data_buf.data, dec->data_buf.len);
    out->data_len = dec->data_buf.len;
    dec->has_event = dec->has_data = false;
    pm_buf_clear(&dec->event_name);
    pm_buf_clear(&dec->data_buf);
    return true;
}

static bool sse_process_line(pm_sse_decoder_t *dec, const char *line, size_t len, pm_sse_event_t *out) {
    if (len == 0) return sse_flush(dec, out);
    if (line[0] == ':') return false;
    const uint8_t *colon = pm_neon_memchr((const uint8_t *)line, len, ':');
    size_t flen = colon ? (size_t)(colon - (const uint8_t *)line) : len;
    const char *val = colon ? (const char *)(colon + 1) : "";
    size_t vlen = colon ? (len - flen - 1) : 0;
    if (vlen > 0 && val[0] == ' ') { val++; vlen--; }
    if (flen == 5 && !memcmp(line, "event", 5)) {
        pm_buf_clear(&dec->event_name);
        pm_buf_append(&dec->event_name, val, vlen);
        dec->has_event = true;
    } else if (flen == 4 && !memcmp(line, "data", 4)) {
        if (dec->has_data) pm_buf_append_char(&dec->data_buf, '\n');
        pm_buf_append(&dec->data_buf, val, vlen);
        dec->has_data = true;
    }
    return false;
}

size_t pm_sse_push(pm_sse_decoder_t *dec, const char *chunk, size_t len, pm_sse_event_t *out, size_t max_out) {
    size_t produced = 0, start = (dec->skip_leading_lf && len > 0 && chunk[0] == '\n') ? 1 : 0;
    if (len > 0) dec->skip_leading_lf = false;
    while (start < len) {
        int64_t rel = pm_neon_sse_scan_line((const uint8_t *)(chunk + start), len - start);
        if (rel < 0) { pm_buf_append(&dec->pending, chunk + start, len - start); break; }
        size_t pos = start + (size_t)rel;
        const char *lp = chunk + start;
        size_t ll = pos - start;
        if (dec->pending.len > 0) { pm_buf_append(&dec->pending, lp, ll); lp = dec->pending.data; ll = dec->pending.len; }
        pm_sse_event_t drop = {0};
        pm_sse_event_t *dst = produced < max_out ? &out[produced] : &drop;
        if (sse_process_line(dec, lp, ll, dst)) {
            if (produced < max_out) produced++; else pm_sse_event_free(&drop);
        }
        pm_buf_clear(&dec->pending);
        if (chunk[pos] == '\r') {
            if (pos + 1 == len) dec->skip_leading_lf = true;
            else if (chunk[pos + 1] == '\n') pos++;
        }
        start = pos + 1;
    }
    return produced;
}

size_t pm_sse_end(pm_sse_decoder_t *dec, pm_sse_event_t *out, size_t max_out) {
    size_t produced = 0;
    if (dec->pending.len > 0) {
        if (produced < max_out && sse_process_line(dec, dec->pending.data, dec->pending.len, &out[produced])) produced++;
        pm_buf_clear(&dec->pending);
    }
    dec->skip_leading_lf = false;
    if (produced < max_out && sse_flush(dec, &out[produced])) produced++;
    return produced;
}

void pm_jsonl_init(pm_jsonl_reader_t *r) { pm_buf_init(&r->pending, 512); }
void pm_jsonl_free(pm_jsonl_reader_t *r) { pm_buf_free(&r->pending); }

void pm_jsonl_push(pm_jsonl_reader_t *r, const char *chunk, size_t len, pm_jsonl_line_cb cb, void *ctx) {
    for (size_t start = 0; start < len;) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(chunk + start), len - start, '\n');
        if (!nl) { pm_buf_append(&r->pending, chunk + start, len - start); break; }
        size_t pos = (size_t)(nl - (const uint8_t *)chunk);
        const char *lp = chunk + start;
        size_t ll = pos - start;
        if (r->pending.len > 0) { pm_buf_append(&r->pending, lp, ll); lp = r->pending.data; ll = r->pending.len; }
        if (ll > 0 && lp[ll - 1] == '\r') ll--;
        cb(lp, ll, ctx);
        pm_buf_clear(&r->pending);
        start = pos + 1;
    }
}

void pm_jsonl_end(pm_jsonl_reader_t *r, pm_jsonl_line_cb cb, void *ctx) {
    if (r->pending.len > 0) {
        size_t ll = r->pending.len;
        if (ll > 0 && r->pending.data[ll - 1] == '\r') ll--;
        cb(r->pending.data, ll, ctx);
        pm_buf_clear(&r->pending);
    }
}
