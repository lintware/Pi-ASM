#include "pi_metal.h"
#include <AvailabilityMacros.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fnmatch.h>
#include <poll.h>
#include <regex.h>
#include <signal.h>
#include <spawn.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

void pm_trunc_free(pm_trunc_result_t *r) {
    free(r->content);
    memset(r, 0, sizeof(*r));
}

void pm_format_size(size_t bytes, char *out, size_t out_cap) {
    if (bytes < 1024u) snprintf(out, out_cap, "%zuB", bytes);
    else {
        bool mb = bytes >= 1048576u;
        snprintf(out, out_cap, "%.1f%s", (double)bytes / (mb ? 1048576.0 : 1024.0), mb ? "MB" : "KB");
    }
}

typedef struct {
    const char *ptr;
    size_t len;
} line_view_t;

static line_view_t *split_lines_for_counting(const char *content, size_t len, size_t *out_count) {
    if (len == 0) { *out_count = 0; return NULL; }
    size_t nl = pm_neon_count_byte((const uint8_t *)content, len, '\n');
    line_view_t *arr = (line_view_t *)malloc((nl + 1) * sizeof(*arr));
    size_t n = 0, pos = 0;
    while (pos <= len) {
        const uint8_t *hit = pm_neon_memchr((const uint8_t *)(content + pos), len - pos, '\n');
        size_t idx = hit ? (size_t)(hit - (const uint8_t *)content) : len;
        arr[n++] = (line_view_t){ content + pos, idx - pos };
        if (!hit || idx + 1 == len) break;
        pos = idx + 1;
    }
    *out_count = n;
    return arr;
}

static size_t count_lines_in(const char *s, size_t len) {
    return len ? pm_neon_count_byte((const uint8_t *)s, len, '\n') + (s[len - 1] != '\n') : 0;
}

pm_trunc_result_t pm_truncate_head(const char *content, size_t len, size_t max_lines, size_t max_bytes) {
    pm_trunc_result_t r;
    memset(&r, 0, sizeof(r));
    r.max_lines = max_lines;
    r.max_bytes = max_bytes;
    r.total_bytes = len;
    r.total_lines = count_lines_in(content, len);
    if (r.total_lines <= max_lines && len <= max_bytes) {
        r.content = strndup(content, len);
        r.content_len = r.output_bytes = len;
        r.output_lines = r.total_lines;
        return r;
    }
    const uint8_t *fnl = pm_neon_memchr((const uint8_t *)content, len, '\n');
    if ((fnl ? (size_t)(fnl - (const uint8_t *)content) : len) > max_bytes) {
        r.content = strdup("");
        r.truncated = r.first_line_exceeds_limit = true;
        r.truncated_by = PM_TRUNC_BYTES;
        return r;
    }
    size_t pos = 0, cut = 0, out_lines = 0;
    pm_trunc_by_t by = PM_TRUNC_LINES;
    while (pos < len && out_lines < max_lines) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(content + pos), len - pos, '\n');
        size_t end = nl ? (size_t)(nl - (const uint8_t *)content) : len;
        if (end > max_bytes) { by = PM_TRUNC_BYTES; break; }
        cut = end;
        out_lines++;
        if (!nl) break;
        pos = end + 1;
    }
    r.content = strndup(content, cut);
    r.content_len = r.output_bytes = cut;
    r.truncated = true;
    r.truncated_by = by;
    r.output_lines = out_lines;
    return r;
}

pm_trunc_result_t pm_truncate_tail(const char *content, size_t len, size_t max_lines, size_t max_bytes) {
    pm_trunc_result_t r;
    memset(&r, 0, sizeof(r));
    r.max_lines = max_lines;
    r.max_bytes = max_bytes;
    r.total_bytes = len;
    r.total_lines = count_lines_in(content, len);
    if (r.total_lines <= max_lines && len <= max_bytes) {
        r.content = strndup(content, len);
        r.content_len = r.output_bytes = len;
        r.output_lines = r.total_lines;
        return r;
    }

    size_t pos = len, start = len, taken = 0;
    pm_trunc_by_t by = PM_TRUNC_LINES;
    bool partial = false;
    if (pos > 0 && content[pos - 1] == '\n') pos--;
    while (taken < max_lines) {
        size_t ls = pos;
        while (ls > 0 && content[ls - 1] != '\n') ls--;
        size_t span = len - ls;
        if (span > max_bytes) {
            by = PM_TRUNC_BYTES;
            if (taken == 0 && max_bytes > 0) {
                size_t p = len > max_bytes ? len - max_bytes : 0;
                while (p < len && (((unsigned char)content[p]) & 0xC0u) == 0x80u) p++;
                start = p;
                taken = 1;
                partial = true;
            }
            break;
        }
        start = ls;
        taken++;
        if (ls == 0) break;
        pos = ls - 1;
    }
    r.content = strndup(content + start, len - start);
    r.content_len = r.output_bytes = len - start;
    r.truncated = true;
    r.truncated_by = by;
    r.output_lines = taken;
    r.last_line_partial = partial;
    return r;
}

char *pm_truncate_line(const char *line, size_t len, size_t max_chars, bool *was_truncated) {
    if (len <= max_chars) { if (was_truncated) *was_truncated = false; return strndup(line, len); }
    size_t cut = max_chars;
    while (cut > 0 && (((unsigned char)line[cut]) & 0xC0u) == 0x80u) cut--;
    pm_buf_t b;
    pm_buf_init(&b, cut + 20);
    pm_buf_append(&b, line, cut);
    pm_buf_append_cstr(&b, "... [truncated]");
    if (was_truncated) *was_truncated = true;
    return b.data;
}

__attribute__((noinline))
void pm_tool_result_free(pm_tool_result_t *r) {
    free(r->text);
    free(r->details_json);
    free(r->diff);
    free(r->patch);
    memset(r, 0, sizeof(*r));
}

__attribute__((noinline))
pm_tool_result_t pm_tool_result_ok(const char *text, size_t len) {
    pm_tool_result_t r;
    memset(&r, 0, sizeof(r));
    r.text = strndup(text ? text : "", len);
    r.text_len = len;
    return r;
}

__attribute__((noinline))
pm_tool_result_t pm_tool_result_err(const char *msg) {
    const char *m = msg ? msg : "Tool error";
    pm_tool_result_t r = pm_tool_result_ok(m, strlen(m));
    r.is_error = true;
    return r;
}

__attribute__((noinline))
static pm_tool_result_t errf(const char *fmt, ...) {
    char msg[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(msg, sizeof(msg), fmt, ap);
    va_end(ap);
    return pm_tool_result_err(msg);
}

static char *fmtdup(const char *fmt, ...) {
    char msg[320];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(msg, sizeof(msg), fmt, ap);
    va_end(ap);
    return strdup(msg);
}

static void resolve_path(const char *cwd, const char *path, char *out, size_t out_cap) {
    const char *base = (cwd && cwd[0]) ? cwd : ".";
    if (!path || !path[0] || !strcmp(path, ".")) { snprintf(out, out_cap, "%s", base); return; }
    if (path[0] == '@') path++;
    if (path[0] == '/') { snprintf(out, out_cap, "%s", path); return; }
    if (path[0] == '~' && (path[1] == '/' || !path[1])) {
        const char *h = getenv("HOME");
        if (h) { snprintf(out, out_cap, "%s%s", h, path + 1); return; }
    }
    snprintf(out, out_cap, "%s/%s", base, path);
}

static const char *detect_image_mime(const uint8_t *b, size_t len) {
    static const char sigs[] = "\x89PNG\0\xFF\xD8\xFF\0GIF87a\0GIF89a\0WEBP\0BM";
    static const char mimes[] = "image/png\0image/jpeg\0image/gif\0image/gif\0image/webp\0image/bmp";
    static const uint8_t offs[6] = { 0, 0, 0, 0, 8, 0 };
    const char *sp = sigs, *mp = mimes;
    for (int i = 0; i < 6; i++) {
        size_t sl = strlen(sp);
        if (len >= offs[i] + sl && !memcmp(b + offs[i], sp, sl) && (i != 4 || !memcmp(b, "RIFF", 4))) return mp;
        sp += sl + 1;
        mp += strlen(mp) + 1;
    }
    return NULL;
}

static char *read_whole_file(const char *path, size_t *out_len, int *out_errno) {
    int fd = open(path, O_RDONLY), err = 0;
    char *buf = NULL;
    struct stat st;
    if (fd < 0 || fstat(fd, &st) != 0) { err = errno; goto fail; }
    size_t cap = st.st_size > 0 ? (size_t)st.st_size : 4096u, total = 0;
    if (!(buf = (char *)malloc(cap + 1))) { err = ENOMEM; goto fail; }
    for (;;) {
        if (total == cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap + 1);
            if (!nb) { err = ENOMEM; goto fail; }
            buf = nb;
        }
        ssize_t n = read(fd, buf + total, cap - total);
        if (n < 0) { if (errno == EINTR) continue; err = errno; goto fail; }
        if (!n) break;
        total += (size_t)n;
    }
    close(fd);
    buf[total] = '\0';
    *out_len = total;
    if (out_errno) *out_errno = 0;
    return buf;
fail:
    if (fd >= 0) close(fd);
    free(buf);
    if (out_errno) *out_errno = err;
    return NULL;
}

static int write_whole_file(const char *path, int flags, const void *data, size_t len, int *err_out) {
    int fd = open(path, flags, 0644);
    if (fd < 0) { if (err_out) *err_out = errno; return -1; }
    int err = pm_write_all(fd, data, len);
    close(fd);
    if (err && err_out) *err_out = err;
    return err ? -1 : 0;
}

static size_t find_nth_nl(const char *s, size_t len, size_t start, int64_t n, bool after) {
    size_t pos = start;
    for (int64_t i = 0; i < n && pos < len; i++) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(s + pos), len - pos, '\n');
        if (!nl) return len;
        pos = (size_t)(nl - (const uint8_t *)s);
        if (after || i + 1 < n) pos++;
    }
    return pos;
}

pm_tool_result_t pm_exec_read(const char *cwd, const char *path, int64_t offset, int64_t limit, bool has_offset, bool has_limit, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[512];
    resolve_path(cwd, path, full, sizeof(full));
    size_t raw_len = 0;
    int err = 0;
    char *raw = read_whole_file(full, &raw_len, &err);
    if (!raw) return errf("ENOENT: open '%s' (%s)", full, strerror(err));
    if (pm_is_aborted(signal)) { free(raw); return pm_tool_result_err("Operation aborted"); }

    const char *mime = detect_image_mime((const uint8_t *)raw, raw_len);
    if (mime) {
        free(raw);
        char msg[256];
        int n = snprintf(msg, sizeof(msg), "Read image %s [%s]", path, mime);
        pm_tool_result_t res = pm_tool_result_ok(msg, n > 0 ? (size_t)n : 0);
        res.is_image = true;
        strncpy(res.image_mime, mime, sizeof(res.image_mime) - 1);
        return res;
    }

    size_t total_lines = pm_neon_count_byte((const uint8_t *)raw, raw_len, '\n') + 1;
    int64_t start_line = (has_offset && offset > 0) ? (offset - 1) : 0;
    if ((size_t)start_line >= total_lines) {
        free(raw);
        return errf("Offset %lld is beyond end of file (%zu lines total)", (long long)offset, total_lines);
    }

    size_t start_off = find_nth_nl(raw, raw_len, 0, start_line, true);
    size_t sel_lines = total_lines - (size_t)start_line, end_off = raw_len;
    if (has_limit && limit >= 0 && (size_t)start_line + (size_t)limit < total_lines) {
        sel_lines = (size_t)limit;
        end_off = find_nth_nl(raw, raw_len, start_off, limit, false);
    }

    pm_trunc_result_t tr = pm_truncate_head(raw + start_off, end_off - start_off, PM_DEFAULT_MAX_LINES, PM_DEFAULT_MAX_BYTES);
    size_t fl_bytes = 0;
    if (tr.first_line_exceeds_limit) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(raw + start_off), end_off - start_off, '\n');
        fl_bytes = nl ? (size_t)(nl - (const uint8_t *)(raw + start_off)) : (end_off - start_off);
    }
    free(raw);

    size_t sdisp = (size_t)start_line + 1;
    pm_buf_t out;
    pm_buf_init(&out, tr.content_len + 128);
    char sz2[24];
    pm_format_size(PM_DEFAULT_MAX_BYTES, sz2, sizeof(sz2));
    if (tr.first_line_exceeds_limit) {
        char sz1[24];
        pm_format_size(fl_bytes, sz1, sizeof(sz1));
        pm_buf_append_fmt(&out, "[Line %zu is %s, exceeds %s limit]", sdisp, sz1, sz2);
    } else {
        pm_buf_append(&out, tr.content, tr.content_len);
        if (tr.truncated) {
            size_t edisp = sdisp + tr.output_lines - 1;
            char lim_tag[36] = "";
            if (tr.truncated_by != PM_TRUNC_LINES) snprintf(lim_tag, sizeof(lim_tag), " (%s limit)", sz2);
            pm_buf_append_fmt(&out, "\n\n[Showing lines %zu-%zu of %zu%s. Use offset=%zu to continue.]", sdisp, edisp, total_lines, lim_tag, edisp + 1);
        } else if (has_limit && (size_t)start_line + sel_lines < total_lines) {
            size_t next = (size_t)start_line + sel_lines + 1;
            pm_buf_append_fmt(&out, "\n\n[%zu more lines. Use offset=%zu to continue.]", total_lines - next + 1, next);
        }
    }

    pm_tool_result_t res = pm_tool_result_ok(out.data, out.len);
    if (tr.truncated) {
        res.details_json = fmtdup("{\"truncated\":true,\"truncatedBy\":\"%s\",\"totalLines\":%zu,\"outputLines\":%zu}",
            tr.truncated_by == PM_TRUNC_LINES ? "lines" : "bytes", total_lines, tr.output_lines);
    }
    pm_buf_free(&out);
    pm_trunc_free(&tr);
    return res;
}

static int mkdir_p(char *dir) {
    for (char *p = dir + 1; *p; p++) {
        if (*p == '/') {
            *p = '\0';
            if (mkdir(dir, 0755) != 0 && errno != EEXIST) { *p = '/'; return -1; }
            *p = '/';
        }
    }
    return (mkdir(dir, 0755) == 0 || errno == EEXIST) ? 0 : -1;
}

pm_tool_result_t pm_exec_write(const char *cwd, const char *path, const char *content, size_t content_len, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[512];
    resolve_path(cwd, path, full, sizeof(full));
    char *slash = strrchr(full, '/');
    if (slash && slash > full) {
        *slash = '\0';
        int rc = mkdir_p(full);
        if (rc != 0) return errf("mkdir %s: %s", full, strerror(errno));
        *slash = '/';
    }
    int err = 0;
    if (write_whole_file(full, O_WRONLY | O_CREAT | O_TRUNC, content, content_len, &err) != 0) {
        return errf("write %s: %s", full, strerror(err));
    }
    char ok[512];
    int n = snprintf(ok, sizeof(ok), "Successfully wrote to %s", path);
    return pm_tool_result_ok(ok, n > 0 ? (size_t)n : 0);
}

static char *normalize_to_lf(const char *s, size_t len, size_t *out_len) {
    char *dst = (char *)malloc(len + 1);
    size_t d = 0;
    for (size_t i = 0; i < len; i++) {
        if (s[i] == '\r') { if (i + 1 < len && s[i + 1] == '\n') i++; dst[d++] = '\n'; }
        else dst[d++] = s[i];
    }
    dst[d] = '\0';
    *out_len = d;
    return dst;
}

static char *normalize_fuzzy(const char *s, size_t len, size_t *out_len) {
    static const uint8_t tbl[7][4] = {
        { 0x80, 0x98, 0x9B, '\'' }, { 0x80, 0x9C, 0x9F, '"' },
        { 0x80, 0x90, 0x95, '-' }, { 0x88, 0x92, 0x92, '-' },
        { 0x80, 0x82, 0x8A, ' ' }, { 0x80, 0xAF, 0xAF, ' ' },
        { 0x81, 0x9F, 0x9F, ' ' }
    };
    pm_buf_t b;
    pm_buf_init(&b, len + 16);
    for (size_t i = 0; i <= len; i++) {
        if (i == len || s[i] == '\n') {
            while (b.len > 0 && (b.data[b.len - 1] == ' ' || b.data[b.len - 1] == '\t' || b.data[b.len - 1] == '\r')) b.len--;
            if (i < len) pm_buf_append_char(&b, '\n');
            continue;
        }
        unsigned char c = (unsigned char)s[i];
        if (c == 0xC2 && i + 1 < len && (unsigned char)s[i + 1] == 0xA0) { c = ' '; i++; }
        else if (c == 0xE3 && i + 2 < len && (unsigned char)s[i + 1] == 0x80 && (unsigned char)s[i + 2] == 0x80) { c = ' '; i += 2; }
        else if (c == 0xE2 && i + 2 < len) {
            uint8_t b1 = (uint8_t)s[i + 1], b2 = (uint8_t)s[i + 2];
            for (int k = 0; k < 7; k++) if (b1 == tbl[k][0] && b2 >= tbl[k][1] && b2 <= tbl[k][2]) { c = tbl[k][3]; i += 2; break; }
        }
        pm_buf_append_char(&b, (char)c);
    }
    b.data[b.len] = '\0';
    *out_len = b.len;
    return b.data;
}

typedef struct {
    size_t match_pos, match_len, old_len, new_len;
    char *old_text, *new_text;
} matched_edit_t;

static int cmp_matched_edit(const void *a, const void *b) {
    size_t pa = ((const matched_edit_t *)a)->match_pos, pb = ((const matched_edit_t *)b)->match_pos;
    return (pa > pb) - (pa < pb);
}

static size_t emit_seg_lines(pm_buf_t *diff_b, pm_buf_t *patch_b, char sign, size_t base_no, const char *s, size_t len) {
    size_t cnt = 0;
    for (size_t pos = 0; pos < len;) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(s + pos), len - pos, '\n');
        size_t end = nl ? (size_t)(nl - (const uint8_t *)s) : len;
        pm_buf_append_fmt(diff_b, "%c%zu ", sign, base_no + cnt);
        pm_buf_append(diff_b, s + pos, end - pos);
        pm_buf_append_char(diff_b, '\n');
        pm_buf_append_char(patch_b, sign);
        pm_buf_append(patch_b, s + pos, end - pos);
        pm_buf_append_char(patch_b, '\n');
        cnt++;
        if (!nl || end + 1 == len) break;
        pos = end + 1;
    }
    return cnt;
}

static void generate_edit_diff_and_patch(const char *path_label, const char *base, size_t base_len, const matched_edit_t *edits, size_t edit_count, char **out_diff, char **out_patch, int *out_first_line) {
    pm_buf_t diff_b, patch_b;
    pm_buf_init(&diff_b, 512);
    pm_buf_init(&patch_b, 512);
    pm_buf_append_fmt(&patch_b, "--- %s\n+++ %s\n", path_label, path_label);

    int first_line = 0;
    int64_t line_delta = 0;
    for (size_t i = 0; i < edit_count; i++) {
        size_t pos = edits[i].match_pos, mlen = edits[i].match_len, lstart = pos, lend = pos + mlen;
        while (lstart > 0 && base[lstart - 1] != '\n') lstart--;
        while (lend < base_len && base[lend] != '\n') lend++;
        size_t old_ln = pm_neon_count_byte((const uint8_t *)base, lstart, '\n') + 1;
        size_t new_ln = (size_t)((int64_t)old_ln + line_delta);
        if (!first_line) first_line = (int)new_ln;

        pm_buf_t new_s;
        pm_buf_init(&new_s, (lend - lstart) + edits[i].new_len + 16);
        pm_buf_append(&new_s, base + lstart, pos - lstart);
        pm_buf_append(&new_s, edits[i].new_text, edits[i].new_len);
        pm_buf_append(&new_s, base + pos + mlen, lend - (pos + mlen));

        size_t oc = count_lines_in(base + lstart, lend - lstart);
        size_t nc = count_lines_in(new_s.data, new_s.len);
        if (i) pm_buf_append_cstr(&diff_b, "  ...\n");
        pm_buf_append_fmt(&patch_b, "@@ -%zu,%zu +%zu,%zu @@\n", old_ln, oc, new_ln, nc);
        emit_seg_lines(&diff_b, &patch_b, '-', old_ln, base + lstart, lend - lstart);
        emit_seg_lines(&diff_b, &patch_b, '+', new_ln, new_s.data, new_s.len);
        line_delta += (int64_t)nc - (int64_t)oc;
        pm_buf_free(&new_s);
    }
    if (diff_b.len > 0 && diff_b.data[diff_b.len - 1] == '\n') diff_b.data[--diff_b.len] = '\0';
    *out_diff = diff_b.data;
    *out_patch = patch_b.data;
    *out_first_line = first_line;
}

void pm_edit_apply_result_free(pm_edit_apply_result_t *r) {
    free(r->new_content);
    free(r->diff);
    free(r->patch);
    free(r->error);
    memset(r, 0, sizeof(*r));
}

pm_edit_apply_result_t pm_apply_edits_text(const char *raw_content, size_t raw_len, const pm_edit_op_t *edits, size_t edit_count, const char *path_label) {
    pm_edit_apply_result_t res;
    memset(&res, 0, sizeof(res));
    if (edit_count == 0) { res.error = strdup("edits empty"); return res; }

    bool has_bom = (raw_len >= 3 && (unsigned char)raw_content[0] == 0xEF && (unsigned char)raw_content[1] == 0xBB && (unsigned char)raw_content[2] == 0xBF);
    const char *body = raw_content + (has_bom ? 3 : 0);
    size_t body_len = raw_len - (has_bom ? 3 : 0);
    bool has_crlf = pm_neon_find_substr((const uint8_t *)body, body_len, (const uint8_t *)"\r\n", 2) >= 0;

    size_t norm_len = 0;
    char *norm = normalize_to_lf(body, body_len, &norm_len);
    matched_edit_t *m = (matched_edit_t *)calloc(edit_count, sizeof(*m));
    char *fuzzy_norm = NULL;
    bool used_fuzzy = false;

    for (size_t i = 0; i < edit_count; i++) {
        m[i].old_text = normalize_to_lf(edits[i].old_text.ptr ? edits[i].old_text.ptr : "", edits[i].old_text.len, &m[i].old_len);
        m[i].new_text = normalize_to_lf(edits[i].new_text.ptr ? edits[i].new_text.ptr : "", edits[i].new_text.len, &m[i].new_len);
        if (m[i].old_len == 0) { res.error = fmtdup("oldText empty in %s", path_label); goto cleanup; }
        if (pm_neon_find_substr((const uint8_t *)norm, norm_len, (const uint8_t *)m[i].old_text, m[i].old_len) < 0) used_fuzzy = true;
    }

    size_t base_len = norm_len;
    char *base = norm;
    if (used_fuzzy) { fuzzy_norm = normalize_fuzzy(norm, norm_len, &base_len); base = fuzzy_norm; }

    for (size_t i = 0; i < edit_count; i++) {
        size_t nlen = m[i].old_len;
        char *fneedle = used_fuzzy ? normalize_fuzzy(m[i].old_text, nlen, &nlen) : NULL;
        char *needle = fneedle ? fneedle : m[i].old_text;
        int64_t pos = pm_neon_find_substr((const uint8_t *)base, base_len, (const uint8_t *)needle, nlen);
        if (pos < 0) { free(fneedle); res.error = fmtdup("Could not find edits[%zu] in %s", i, path_label); goto cleanup; }
        size_t occ = 1, cur = (size_t)pos + nlen;
        for (int64_t r; cur + nlen <= base_len && (r = pm_neon_find_substr((const uint8_t *)(base + cur), base_len - cur, (const uint8_t *)needle, nlen)) >= 0; cur += (size_t)r + nlen) occ++;
        free(fneedle);
        if (occ > 1) { res.error = fmtdup("Found %zu occurrences in %s", occ, path_label); goto cleanup; }
        m[i].match_pos = (size_t)pos;
        m[i].match_len = nlen;
    }

    qsort(m, edit_count, sizeof(*m), cmp_matched_edit);
    for (size_t i = 1; i < edit_count; i++) {
        if (m[i - 1].match_pos + m[i - 1].match_len > m[i].match_pos) {
            res.error = fmtdup("edits overlap in %s", path_label);
            goto cleanup;
        }
    }

    pm_buf_t out_lf;
    pm_buf_init(&out_lf, base_len + 256);
    size_t cursor = 0;
    for (size_t i = 0; i < edit_count; i++) {
        pm_buf_append(&out_lf, base + cursor, m[i].match_pos - cursor);
        pm_buf_append(&out_lf, m[i].new_text, m[i].new_len);
        cursor = m[i].match_pos + m[i].match_len;
    }
    pm_buf_append(&out_lf, base + cursor, base_len - cursor);

    if (out_lf.len == base_len && pm_neon_memeq(out_lf.data, base, base_len)) {
        res.error = fmtdup("No changes in %s", path_label);
        pm_buf_free(&out_lf);
        goto cleanup;
    }

    generate_edit_diff_and_patch(path_label, base, base_len, m, edit_count, &res.diff, &res.patch, &res.first_changed_line);
    if (!has_bom && !has_crlf) {
        res.new_content = out_lf.data;
        res.new_len = out_lf.len;
    } else {
        pm_buf_t final_b;
        pm_buf_init(&final_b, out_lf.len + 64);
        if (has_bom) pm_buf_append(&final_b, "\xEF\xBB\xBF", 3);
        for (size_t i = 0; i < out_lf.len; i++) {
            if (has_crlf && out_lf.data[i] == '\n') pm_buf_append_char(&final_b, '\r');
            pm_buf_append_char(&final_b, out_lf.data[i]);
        }
        res.new_content = final_b.data;
        res.new_len = final_b.len;
        pm_buf_free(&out_lf);
    }

cleanup:
    for (size_t i = 0; i < edit_count; i++) { free(m[i].old_text); free(m[i].new_text); }
    free(m);
    free(fuzzy_norm);
    free(norm);
    return res;
}

static pm_tool_result_t edit_err_code(const char *path, int err) {
    return errf("Could not edit file: %s. Error code: %s.", path, err == ENOENT ? "ENOENT" : (err == EACCES ? "EACCES" : strerror(err)));
}

pm_tool_result_t pm_exec_edit(const char *cwd, const char *path, const pm_edit_op_t *edits, size_t edit_count, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    if (edit_count == 0) return pm_tool_result_err("edits empty");
    char full[512];
    resolve_path(cwd, path, full, sizeof(full));
    int err = 0;
    if (access(full, R_OK | W_OK) != 0) return edit_err_code(path, errno);
    size_t raw_len = 0;
    char *raw = read_whole_file(full, &raw_len, &err);
    if (!raw) return edit_err_code(path, err);
    pm_edit_apply_result_t ap = pm_apply_edits_text(raw, raw_len, edits, edit_count, path);
    free(raw);
    if (ap.error || pm_is_aborted(signal)) {
        pm_tool_result_t r = pm_tool_result_err(ap.error ? ap.error : "Operation aborted");
        pm_edit_apply_result_free(&ap);
        return r;
    }
    if (write_whole_file(full, O_WRONLY | O_TRUNC, ap.new_content, ap.new_len, &err) != 0) {
        pm_edit_apply_result_free(&ap);
        return edit_err_code(path, err);
    }
    char msg[256];
    int n = snprintf(msg, sizeof(msg), "Successfully replaced %zu block(s) in %s.", edit_count, path);
    pm_tool_result_t r = pm_tool_result_ok(msg, n > 0 ? (size_t)n : 0);
    r.diff = ap.diff;
    r.patch = ap.patch;
    r.first_changed_line = ap.first_changed_line;
    ap.diff = ap.patch = NULL;
    pm_edit_apply_result_free(&ap);
    return r;
}

static pm_tool_result_t finalize_truncated_list(pm_buf_t *raw_out, bool limit_hit, size_t limit_val, const char *kind, bool lines_trunc) {
    pm_trunc_result_t tr = pm_truncate_head(raw_out->data, raw_out->len, SIZE_MAX, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(raw_out);
    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 160);
    pm_buf_append(&fin, tr.content, tr.content_len);
    if (limit_hit || tr.truncated || lines_trunc) {
        pm_buf_append_cstr(&fin, "\n\n[");
        bool sep = false;
        if (limit_hit) { pm_buf_append_fmt(&fin, "%zu %s limit reached", limit_val, kind); sep = true; }
        if (tr.truncated) {
            char sz[24];
            pm_format_size(PM_DEFAULT_MAX_BYTES, sz, sizeof(sz));
            pm_buf_append_fmt(&fin, "%s%s limit reached", sep ? ". " : "", sz);
            sep = true;
        }
        if (lines_trunc) pm_buf_append_fmt(&fin, "%sSome lines truncated to %d chars", sep ? ". " : "", PM_GREP_MAX_LINE_CHARS);
        pm_buf_append_char(&fin, ']');
    }
    pm_trunc_free(&tr);
    pm_tool_result_t res = pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return res;
}

static bool prep_path_stat(const char *cwd, const char *path, pm_abort_signal_t *sig, char full[512], struct stat *st, pm_tool_result_t *err_out) {
    if (pm_is_aborted(sig)) { *err_out = pm_tool_result_err("Operation aborted"); return false; }
    resolve_path(cwd, (path && path[0]) ? path : ".", full, 512);
    if (stat(full, st) != 0) { *err_out = errf("Path not found: %s", full); return false; }
    return true;
}

static int cmp_str_ci(const void *a, const void *b) {
    const char *sa = *(const char *const *)a, *sb = *(const char *const *)b;
    int r = strcasecmp(sa, sb);
    return r ? r : strcmp(sa, sb);
}

pm_tool_result_t pm_exec_ls(const char *cwd, const char *path, size_t limit, pm_abort_signal_t *signal) {
    char full[512];
    struct stat st;
    pm_tool_result_t er;
    if (!prep_path_stat(cwd, path, signal, full, &st, &er)) return er;
    if (!S_ISDIR(st.st_mode)) return errf("Not a directory: %s", full);
    DIR *d = opendir(full);
    if (!d) return errf("Cannot read directory: %s", strerror(errno));
    size_t eff = limit ? limit : PM_LS_DEFAULT_LIMIT, cap = 64, cnt = 0;
    char **names = (char **)malloc(cap * sizeof(char *));
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        const char *nm = de->d_name;
        if (nm[0] == '.' && (!nm[1] || (nm[1] == '.' && !nm[2]))) continue;
        if (cnt == cap) names = (char **)realloc(names, (cap *= 2) * sizeof(char *));
        bool is_d = (de->d_type == DT_DIR);
        if (de->d_type != DT_DIR && de->d_type != DT_REG) {
            char ep[768];
            snprintf(ep, sizeof(ep), "%s/%s", full, nm);
            if (stat(ep, &st) == 0) is_d = S_ISDIR(st.st_mode);
        }
        size_t nl = strlen(nm);
        char *s = (char *)malloc(nl + 2);
        memcpy(s, nm, nl);
        s[nl] = is_d ? '/' : '\0';
        s[nl + 1] = '\0';
        names[cnt++] = s;
    }
    closedir(d);
    qsort(names, cnt, sizeof(char *), cmp_str_ci);
    pm_buf_t out;
    pm_buf_init(&out, 1024);
    for (size_t i = 0; i < cnt; i++) {
        if (i < eff) { if (i) pm_buf_append_char(&out, '\n'); pm_buf_append_cstr(&out, names[i]); }
        free(names[i]);
    }
    free(names);
    if (!cnt) { pm_buf_free(&out); return pm_tool_result_ok("(empty directory)", 17); }
    return finalize_truncated_list(&out, cnt > eff, eff, "entries", false);
}

static bool glob_match(const char *pattern, const char *str, bool ci) {
    int flags = ci ? FNM_CASEFOLD : 0;
    if (!strncmp(pattern, "**/", 3)) {
        for (const char *s = str; s; s = strchr(s, '/'), s = s ? s + 1 : NULL) {
            if (glob_match(pattern + 3, s, ci)) return true;
        }
        return false;
    }
    const char *ds = strstr(pattern, "/**/");
    if (ds) {
        size_t pl = (size_t)(ds - pattern);
        char pre[256], hd[512];
        if (pl < sizeof(pre)) {
            memcpy(pre, pattern, pl);
            pre[pl] = '\0';
            for (const char *p = strchr(str, '/'); p; p = strchr(p + 1, '/')) {
                size_t sl = (size_t)(p - str);
                if (sl < sizeof(hd)) { memcpy(hd, str, sl); hd[sl] = '\0'; if (!fnmatch(pre, hd, flags) && glob_match(ds + 1, p + 1, ci)) return true; }
            }
        }
    }
    return fnmatch(pattern, str, flags) == 0;
}

typedef void (*dir_entry_cb)(const char *full, const char *rel, const char *name, bool is_dir, void *ctx);

static void walk_tree(const char *root, const char *rel_dir, pm_abort_signal_t *sig, const bool *stop, dir_entry_cb cb, void *ctx) {
    if (pm_is_aborted(sig) || *stop) return;
    char dp[768];
    snprintf(dp, sizeof(dp), "%s%s%s", root, rel_dir[0] ? "/" : "", rel_dir);
    DIR *d = opendir(dp);
    if (!d) return;
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (pm_is_aborted(sig) || *stop) break;
        const char *nm = de->d_name;
        if (!strcmp(nm, ".") || !strcmp(nm, "..") || !strcmp(nm, ".git") || !strcmp(nm, "node_modules")) continue;
        char rel[512], full[768];
        snprintf(rel, sizeof(rel), "%s%s%s", rel_dir, rel_dir[0] ? "/" : "", nm);
        snprintf(full, sizeof(full), "%s/%s", root, rel);
        bool is_dir = (de->d_type == DT_DIR);
        if (de->d_type != DT_DIR && de->d_type != DT_REG) {
            struct stat st;
            if (lstat(full, &st) != 0) continue;
            is_dir = S_ISDIR(st.st_mode);
        }
        cb(full, rel, nm, is_dir, ctx);
        if (is_dir) walk_tree(root, rel, sig, stop, cb, ctx);
    }
    closedir(d);
}

typedef struct {
    const char *pattern;
    bool has_slash, ignore_case, limit_hit;
    size_t limit, count;
    pm_buf_t out;
} find_ctx_t;

static void on_find_entry(const char *full, const char *rel, const char *name, bool is_dir, void *vctx) {
    (void)full;
    find_ctx_t *ctx = (find_ctx_t *)vctx;
    if (!glob_match(ctx->pattern, ctx->has_slash ? rel : name, ctx->ignore_case)) return;
    if (ctx->count >= ctx->limit) { ctx->limit_hit = true; return; }
    if (ctx->count++) pm_buf_append_char(&ctx->out, '\n');
    pm_buf_append_cstr(&ctx->out, rel);
    if (is_dir) pm_buf_append_char(&ctx->out, '/');
}

pm_tool_result_t pm_exec_find(const char *cwd, const char *pattern, const char *path, size_t limit, pm_abort_signal_t *signal) {
    char full[512];
    struct stat st;
    pm_tool_result_t er;
    if (!prep_path_stat(cwd, path, signal, full, &st, &er)) return er;
    const char *pat = pattern ? pattern : "*";
    while (!strncmp(pat, "./", 2)) pat += 2;
    bool all_lower = true;
    for (const char *p = pat; *p; p++) if (*p >= 'A' && *p <= 'Z') { all_lower = false; break; }
    find_ctx_t ctx = { pat, strchr(pat, '/') != NULL, all_lower, false, limit ? limit : PM_FIND_DEFAULT_LIMIT, 0, {0} };
    pm_buf_init(&ctx.out, 2048);
    walk_tree(full, "", signal, &ctx.limit_hit, on_find_entry, &ctx);
    if (pm_is_aborted(signal)) { pm_buf_free(&ctx.out); return pm_tool_result_err("Operation aborted"); }
    if (ctx.count == 0) { pm_buf_free(&ctx.out); return pm_tool_result_ok("No files found matching pattern", 31); }
    return finalize_truncated_list(&ctx.out, ctx.limit_hit, ctx.limit, "results", false);
}

typedef struct {
    const char *pattern, *glob;
    size_t pat_len, context_lines, limit, match_count;
    bool ignore_case, literal, has_regex, limit_hit, lines_truncated, allow_metal;
    regex_t preg;
    char *pat_lower;
    pm_buf_t out;
    pm_abort_signal_t *signal;
} grep_ctx_t;

static bool line_matches_grep(grep_ctx_t *ctx, const char *line, size_t len) {
    if (ctx->literal && !ctx->ignore_case) {
        return pm_neon_find_substr((const uint8_t *)line, len, (const uint8_t *)ctx->pattern, ctx->pat_len) >= 0;
    }
    char *tmp = (char *)malloc(len + 1);
    bool hit;
    if (ctx->literal) {
        pm_neon_to_lower((uint8_t *)tmp, (const uint8_t *)line, len);
        hit = pm_neon_find_substr((const uint8_t *)tmp, len, (const uint8_t *)ctx->pat_lower, ctx->pat_len) >= 0;
    } else {
        memcpy(tmp, line, len);
        tmp[len] = '\0';
        hit = regexec(&ctx->preg, tmp, 0, NULL, 0) == 0;
    }
    free(tmp);
    return hit;
}

static void grep_file(grep_ctx_t *ctx, const char *full_path, const char *rel_path) {
    if (pm_is_aborted(ctx->signal) || ctx->limit_hit) return;
    size_t len = 0;
    char *data = read_whole_file(full_path, &len, NULL);
    if (!data || len == 0 || pm_neon_memchr((const uint8_t *)data, len < 4096 ? len : 4096, 0)) { free(data); return; }

    if (ctx->literal && !ctx->ignore_case) {
        if (ctx->allow_metal && len >= 4u * 1024u * 1024u && pm_metal_is_available()) {
            pm_gpu_match_t probe[1];
            size_t cnt = 0;
            if (pm_metal_grep_scan((const uint8_t *)data, len, (const uint8_t *)ctx->pattern, ctx->pat_len, false, probe, 1, &cnt) == 0 && cnt == 0) {
                free(data);
                return;
            }
        } else if (pm_neon_find_substr((const uint8_t *)data, len, (const uint8_t *)ctx->pattern, ctx->pat_len) < 0) {
            free(data);
            return;
        }
    }

    size_t lc = 0;
    line_view_t *lines = split_lines_for_counting(data, len, &lc);
    uint8_t *fl = (uint8_t *)calloc(lc, 1);
    for (size_t i = 0; i < lc; i++) {
        size_t ll = lines[i].len - (lines[i].len && lines[i].ptr[lines[i].len - 1] == '\r');
        if (line_matches_grep(ctx, lines[i].ptr, ll)) fl[i] = 1;
    }
    for (size_t i = 0; i < lc; i++) {
        if (!(fl[i] & 1)) continue;
        if (ctx->match_count >= ctx->limit) { ctx->limit_hit = true; break; }
        ctx->match_count++;
        size_t cs = i > ctx->context_lines ? i - ctx->context_lines : 0;
        size_t ce = i + ctx->context_lines < lc ? i + ctx->context_lines : lc - 1;
        for (size_t k = cs; k <= ce; k++) {
            if (fl[k] & 2) continue;
            fl[k] |= 2;
            size_t ll = lines[k].len - (lines[k].len && lines[k].ptr[lines[k].len - 1] == '\r');
            char sep = (fl[k] & 1) ? ':' : '-';
            pm_buf_append_fmt(&ctx->out, "%s%s%c%zu%c ", ctx->out.len ? "\n" : "", rel_path, sep, k + 1, sep);
            if (ll <= PM_GREP_MAX_LINE_CHARS) {
                pm_buf_append(&ctx->out, lines[k].ptr, ll);
            } else {
                size_t cut = PM_GREP_MAX_LINE_CHARS;
                while (cut > 0 && (((unsigned char)lines[k].ptr[cut]) & 0xC0u) == 0x80u) cut--;
                pm_buf_append(&ctx->out, lines[k].ptr, cut);
                pm_buf_append_cstr(&ctx->out, "... [truncated]");
                ctx->lines_truncated = true;
            }
        }
    }
    free(fl);
    free(lines);
    free(data);
}

static void on_grep_entry(const char *full, const char *rel, const char *name, bool is_dir, void *vctx) {
    if (is_dir) return;
    grep_ctx_t *ctx = (grep_ctx_t *)vctx;
    if (ctx->glob && ctx->glob[0] && !glob_match(ctx->glob, strchr(ctx->glob, '/') ? rel : name, false)) return;
    grep_file(ctx, full, rel);
}

pm_tool_result_t pm_exec_grep(const char *cwd, const char *pattern, const char *path, const char *glob, bool ignore_case, bool literal, size_t context_lines, size_t limit, bool allow_metal, pm_abort_signal_t *signal) {
    char full[512];
    struct stat st;
    pm_tool_result_t er;
    if (!prep_path_stat(cwd, path, signal, full, &st, &er)) return er;

    grep_ctx_t ctx;
    memset(&ctx, 0, sizeof(ctx));
    ctx.pattern = pattern ? pattern : "";
    ctx.pat_len = strlen(ctx.pattern);
    ctx.glob = glob;
    ctx.ignore_case = ignore_case;
    bool has_meta = false;
    for (const char *p = ctx.pattern; *p; p++) if (strchr(".^$*+?()[]{}|\\", *p)) { has_meta = true; break; }
    ctx.literal = literal || !has_meta;
    ctx.context_lines = context_lines;
    ctx.limit = limit ? limit : PM_GREP_DEFAULT_LIMIT;
    ctx.allow_metal = allow_metal;
    ctx.signal = signal;
    pm_buf_init(&ctx.out, 4096);

    if (ctx.literal) {
        if (ignore_case) {
            ctx.pat_lower = (char *)malloc(ctx.pat_len + 1);
            pm_neon_to_lower((uint8_t *)ctx.pat_lower, (const uint8_t *)ctx.pattern, ctx.pat_len);
            ctx.pat_lower[ctx.pat_len] = '\0';
        }
    } else {
        if (regcomp(&ctx.preg, ctx.pattern, REG_EXTENDED | REG_NOSUB | (ignore_case ? REG_ICASE : 0)) != 0) {
            pm_buf_free(&ctx.out);
            return pm_tool_result_err("Invalid regex pattern");
        }
        ctx.has_regex = true;
    }

    if (S_ISDIR(st.st_mode)) walk_tree(full, "", signal, &ctx.limit_hit, on_grep_entry, &ctx);
    else { const char *base = strrchr(full, '/'); grep_file(&ctx, full, base ? base + 1 : full); }

    if (ctx.has_regex) regfree(&ctx.preg);
    free(ctx.pat_lower);
    if (pm_is_aborted(signal)) { pm_buf_free(&ctx.out); return pm_tool_result_err("Operation aborted"); }
    if (ctx.match_count == 0) { pm_buf_free(&ctx.out); return pm_tool_result_ok("No matches found", 16); }
    return finalize_truncated_list(&ctx.out, ctx.limit_hit, ctx.limit, "matches", ctx.lines_truncated);
}

extern char **environ;

pm_tool_result_t pm_exec_bash(const char *cwd, const char *command, double timeout_sec, const pm_bash_opts_t *opts, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Command aborted");
    const char *work_dir = (cwd && cwd[0]) ? cwd : ".";
    struct stat st;
    if (stat(work_dir, &st) != 0 || !S_ISDIR(st.st_mode)) return errf("Working directory does not exist: %s", work_dir);
    const char *shell = (opts && opts->shell_path && opts->shell_path[0]) ? opts->shell_path : "/bin/bash";
    if (access(shell, X_OK) != 0) return errf("ENOENT: shell not found: %s", shell);

    const char *run_cmd = command;
    pm_buf_t full_cmd = {0};
    if (opts && opts->command_prefix && opts->command_prefix[0]) {
        pm_buf_init(&full_cmd, strlen(command) + 64);
        pm_buf_append_cstr(&full_cmd, opts->command_prefix);
        pm_buf_append_char(&full_cmd, '\n');
        pm_buf_append_cstr(&full_cmd, command);
        run_cmd = full_cmd.data;
    }

    int pipefd[2];
    if (pipe(pipefd) != 0) { pm_buf_free(&full_cmd); return pm_tool_result_err("exec failed"); }
    fcntl(pipefd[0], F_SETFD, FD_CLOEXEC);
    fcntl(pipefd[1], F_SETFD, FD_CLOEXEC);
    posix_spawn_file_actions_t fa;
    posix_spawnattr_t attr;
    posix_spawn_file_actions_init(&fa);
#if defined(__MAC_OS_X_VERSION_MIN_REQUIRED) && __MAC_OS_X_VERSION_MIN_REQUIRED >= 260000
    posix_spawn_file_actions_addchdir(&fa, work_dir);
#else
    posix_spawn_file_actions_addchdir_np(&fa, work_dir);
#endif
    posix_spawn_file_actions_addopen(&fa, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&fa, pipefd[1], 1);
    posix_spawn_file_actions_adddup2(&fa, pipefd[1], 2);
    posix_spawnattr_init(&attr);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
    char *argv[4] = { (char *)shell, (char *)"-c", (char *)run_cmd, NULL };
    pid_t pid = 0;
    int sp = posix_spawn(&pid, shell, &fa, &attr, argv, environ);
    posix_spawn_file_actions_destroy(&fa);
    posix_spawnattr_destroy(&attr);
    close(pipefd[1]);
    pm_buf_free(&full_cmd);
    if (sp != 0) { close(pipefd[0]); return pm_tool_result_err("exec failed"); }
    fcntl(pipefd[0], F_SETFL, O_NONBLOCK);

    pm_buf_t out;
    pm_buf_init(&out, 4096);
    uint64_t t0 = pm_cntvct();
    bool timed_out = false, aborted = false;
    char chunk[2048];
    for (;;) {
        if (pm_is_aborted(signal)) { aborted = true; break; }
        if (timeout_sec > 0.0 && pm_ticks_to_ms(pm_cntvct() - t0) / 1000.0 >= timeout_sec) { timed_out = true; break; }
        struct pollfd pfd = { pipefd[0], POLLIN | POLLHUP, 0 };
        if (poll(&pfd, 1, 20) > 0) {
            ssize_t n = read(pipefd[0], chunk, sizeof(chunk));
            if (n > 0) pm_buf_append(&out, chunk, (size_t)n);
            else if (n == 0 || (errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR)) break;
        }
    }
    if (aborted || timed_out) { kill(-pid, SIGTERM); poll(NULL, 0, 20); kill(-pid, SIGKILL); }
    close(pipefd[0]);
    int status = 0;
    waitpid(pid, &status, 0);
    int code = WIFEXITED(status) ? WEXITSTATUS(status) : (WIFSIGNALED(status) ? 128 + WTERMSIG(status) : 0);

    pm_trunc_result_t tr = pm_truncate_tail(out.data, out.len, PM_DEFAULT_MAX_LINES, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(&out);
    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 96);
    bool is_err = timed_out || aborted || code != 0;
    if (tr.content_len) pm_buf_append(&fin, tr.content, tr.content_len);
    else if (!is_err) pm_buf_append_cstr(&fin, "(no output)");
    pm_trunc_free(&tr);
    if (timed_out) pm_buf_append_fmt(&fin, "\n\nCommand timed out after %.2fs", timeout_sec);
    else if (aborted) pm_buf_append_cstr(&fin, "\n\nCommand aborted");
    else if (code) pm_buf_append_fmt(&fin, "\n\nCommand exited with code %d", code);
    pm_tool_result_t r = is_err ? pm_tool_result_err(fin.data) : pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return r;
}

static bool jstr_copy(const pm_json_val_t *args, const char *key, const char *def, char *buf, size_t cap) {
    pm_str_t s = {0};
    if (pm_json_get_str(args, key, &s)) {
        size_t n = s.len < cap - 1 ? s.len : cap - 1;
        memcpy(buf, s.ptr, n);
        buf[n] = '\0';
        return true;
    }
    if (!def) return false;
    snprintf(buf, cap, "%s", def);
    return true;
}

static pm_tool_result_t tool_read_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    char p[512];
    if (!jstr_copy(args, "path", NULL, p, sizeof(p))) return pm_tool_result_err("Missing path");
    double off = 0, lim = 0;
    bool ho = pm_json_get_num(args, "offset", &off), hl = pm_json_get_num(args, "limit", &lim);
    return pm_exec_read(cwd, p, (int64_t)off, (int64_t)lim, ho, hl, sig);
}

static pm_tool_result_t tool_write_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    pm_str_t content = {0};
    char p[512];
    if (!jstr_copy(args, "path", NULL, p, sizeof(p)) || !pm_json_get_str(args, "content", &content)) return pm_tool_result_err("Missing parameter");
    return pm_exec_write(cwd, p, content.ptr, content.len, sig);
}

static pm_json_val_t *tool_edit_prepare_args(pm_arena_t *a, pm_json_val_t *args) {
    pm_json_val_t *ov = pm_json_obj_get(args, "oldText"), *nv = pm_json_obj_get(args, "newText");
    if (!ov || !nv || ov->type != PM_JSON_STRING || nv->type != PM_JSON_STRING) return args;
    pm_json_val_t *ev = pm_json_obj_get(args, "edits");
    size_t ex = (ev && ev->type == PM_JSON_ARRAY) ? ev->v.arr.count : 0, c = 0;
    size_t need = 3 * sizeof(pm_json_val_t) + (args->v.obj.count + 3) * sizeof(pm_json_kv_t) + (ex + 1) * sizeof(pm_json_val_t *);
    uint8_t *blk = (uint8_t *)pm_arena_alloc(a, need, 8);
    memset(blk, 0, need);
    pm_json_val_t *vs = (pm_json_val_t *)blk;
    pm_json_kv_t *kvs = (pm_json_kv_t *)(vs + 3);
    pm_json_val_t **items = (pm_json_val_t **)(kvs + args->v.obj.count + 3);
    kvs[0] = (pm_json_kv_t){ { "oldText", 7 }, ov };
    kvs[1] = (pm_json_kv_t){ { "newText", 7 }, nv };
    vs[0].type = PM_JSON_OBJECT; vs[0].v.obj.entries = kvs; vs[0].v.obj.count = vs[0].v.obj.cap = 2;
    if (ex) memcpy(items, ev->v.arr.items, ex * sizeof(*items));
    items[ex] = &vs[0];
    vs[1].type = PM_JSON_ARRAY; vs[1].v.arr.items = items; vs[1].v.arr.count = vs[1].v.arr.cap = ex + 1;
    pm_json_kv_t *okv = kvs + 2;
    for (size_t i = 0; i < args->v.obj.count; i++) {
        pm_str_t k = args->v.obj.entries[i].key;
        if (!((k.len == 7 && (!memcmp(k.ptr, "oldText", 7) || !memcmp(k.ptr, "newText", 7))) || (k.len == 5 && !memcmp(k.ptr, "edits", 5)))) okv[c++] = args->v.obj.entries[i];
    }
    okv[c++] = (pm_json_kv_t){ { "edits", 5 }, &vs[1] };
    vs[2].type = PM_JSON_OBJECT; vs[2].v.obj.entries = okv; vs[2].v.obj.count = vs[2].v.obj.cap = c;
    return &vs[2];
}

static pm_tool_result_t tool_edit_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    char p[512];
    pm_json_val_t *ev = pm_json_obj_get(args, "edits");
    if (!jstr_copy(args, "path", NULL, p, sizeof(p)) || !ev || ev->type != PM_JSON_ARRAY || !ev->v.arr.count) return pm_tool_result_err("Invalid edit input");
    size_t n = ev->v.arr.count;
    pm_edit_op_t *ops = (pm_edit_op_t *)calloc(n, sizeof(*ops));
    for (size_t i = 0; i < n; i++) {
        pm_json_val_t *it = ev->v.arr.items[i];
        if (!pm_json_get_str(it, "oldText", &ops[i].old_text) || !pm_json_get_str(it, "newText", &ops[i].new_text)) {
            free(ops);
            return pm_tool_result_err("Edit item missing text");
        }
    }
    pm_tool_result_t r = pm_exec_edit(cwd, p, ops, n, sig);
    free(ops);
    return r;
}

static size_t get_jlim(const pm_json_val_t *args, const char *key, size_t def) {
    double v = (double)def;
    pm_json_get_num(args, key, &v);
    return v > 0 ? (size_t)v : 1u;
}

static pm_tool_result_t tool_ls_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    char p[512];
    jstr_copy(args, "path", ".", p, sizeof(p));
    return pm_exec_ls(cwd, p, get_jlim(args, "limit", PM_LS_DEFAULT_LIMIT), sig);
}

static pm_tool_result_t tool_find_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    char pat[256], p[512];
    if (!jstr_copy(args, "pattern", NULL, pat, sizeof(pat))) return pm_tool_result_err("Missing pattern");
    jstr_copy(args, "path", ".", p, sizeof(p));
    return pm_exec_find(cwd, pat, p, get_jlim(args, "limit", PM_FIND_DEFAULT_LIMIT), sig);
}

static pm_tool_result_t tool_grep_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc; (void)ud;
    char pat[256], p[512], g[256];
    if (!jstr_copy(args, "pattern", NULL, pat, sizeof(pat))) return pm_tool_result_err("Missing pattern");
    jstr_copy(args, "path", ".", p, sizeof(p));
    bool hg = jstr_copy(args, "glob", NULL, g, sizeof(g));
    bool ci = false, lit = false;
    double cl = 0;
    pm_json_get_bool(args, "ignoreCase", &ci);
    pm_json_get_bool(args, "literal", &lit);
    pm_json_get_num(args, "context", &cl);
    return pm_exec_grep(cwd, pat, p, hg ? g : NULL, ci, lit, cl > 0 ? (size_t)cl : 0u, get_jlim(args, "limit", PM_GREP_DEFAULT_LIMIT), true, sig);
}

static pm_tool_result_t tool_bash_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb u, void *uc, void *ud) {
    (void)tcid; (void)u; (void)uc;
    pm_str_t cs = {0};
    if (!pm_json_get_str(args, "command", &cs)) return pm_tool_result_err("Missing command");
    char *cmd = strndup(cs.ptr, cs.len);
    double to = 0.0;
    pm_json_get_num(args, "timeout", &to);
    pm_tool_result_t r = pm_exec_bash(cwd, cmd, to, (const pm_bash_opts_t *)ud, sig);
    free(cmd);
    return r;
}

void pm_tool_registry_init(pm_tool_registry_t *reg) {
    memset(reg, 0, sizeof(*reg));
    reg->table.slots = (pm_tool_slot_t *)calloc(128, sizeof(pm_tool_slot_t));
    reg->table.mask = 127;
}

void pm_tool_registry_destroy(pm_tool_registry_t *reg) {
    free(reg->table.slots);
    memset(reg, 0, sizeof(*reg));
}

int pm_tool_registry_add(pm_tool_registry_t *reg, pm_tool_def_t def) {
    if (reg->count >= PM_MAX_TOOLS) return -1;
    uint32_t tidx = (uint32_t)reg->count;
    reg->tools[reg->count++] = def;
    size_t nlen = strlen(def.name);
    uint64_t h = pm_fnv1a64(def.name, nlen);
    if (h == 0) h = 1;
    uint64_t idx = h & reg->table.mask;
    while (reg->table.slots[idx].hash != 0) idx = (idx + 1) & reg->table.mask;
    reg->table.slots[idx] = (pm_tool_slot_t){ h, def.name, (uint32_t)nlen, tidx, 0 };
    reg->table.count++;
    return (int)tidx;
}

const pm_tool_def_t *pm_tool_registry_find(const pm_tool_registry_t *reg, const char *name, size_t len) {
    uint64_t h = pm_fnv1a64(name, len);
    int32_t idx = pm_tool_dispatch_asm(&reg->table, h, name, (uint32_t)len);
    return (idx >= 0 && (size_t)idx < reg->count) ? &reg->tools[idx] : NULL;
}

void pm_register_builtin_tools(pm_tool_registry_t *reg) {
    static const char specs[] =
        "read\0path\0\0"
        "write\0path\0content\0"
        "edit\0path\0edits\0"
        "ls\0\0\0"
        "find\0pattern\0\0"
        "grep\0pattern\0\0"
        "bash\0command\0\0";
    static const uint8_t modes[7] = { 2, 1, 1, 2, 2, 2, 1 };
    static pm_tool_result_t (*const fns[7])(const char *, const pm_json_val_t *, const char *, pm_abort_signal_t *, pm_tool_update_cb, void *, void *) = {
        tool_read_exec, tool_write_exec, tool_edit_exec, tool_ls_exec, tool_find_exec, tool_grep_exec, tool_bash_exec
    };
    const char *p = specs;
    for (int i = 0; i < 7; i++) {
        pm_tool_def_t d;
        memset(&d, 0, sizeof(d));
        d.name = d.label = d.description = p;
        p += strlen(p) + 1;
        for (int k = 0; k < 2; k++) {
            if (*p) d.required_fields[d.required_count++] = p;
            p += strlen(p) + 1;
        }
        d.exec_mode = (pm_tool_exec_mode_t)modes[i];
        d.prepare_args = (i == 2) ? tool_edit_prepare_args : NULL;
        d.execute = fns[i];
        pm_tool_registry_add(reg, d);
    }
}
