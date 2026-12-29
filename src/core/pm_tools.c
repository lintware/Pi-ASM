#include "pi_metal.h"
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fnmatch.h>
#include <poll.h>
#include <regex.h>
#include <signal.h>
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
    if (bytes < 1024u) {
        snprintf(out, out_cap, "%zuB", bytes);
    } else if (bytes < 1024u * 1024u) {
        snprintf(out, out_cap, "%.1fKB", (double)bytes / 1024.0);
    } else {
        snprintf(out, out_cap, "%.1fMB", (double)bytes / (1024.0 * 1024.0));
    }
}

typedef struct {
    const char *ptr;
    size_t len;
} line_view_t;

static line_view_t *split_lines_for_counting(const char *content, size_t len, size_t *out_count) {
    if (len == 0) {
        *out_count = 0;
        return NULL;
    }
    size_t nl = pm_neon_count_byte((const uint8_t *)content, len, '\n');
    size_t max_lines = nl + 1;
    line_view_t *arr = (line_view_t *)malloc(max_lines * sizeof(line_view_t));
    size_t n = 0;
    size_t pos = 0;
    while (pos <= len) {
        const uint8_t *hit = pm_neon_memchr((const uint8_t *)(content + pos), len - pos, '\n');
        if (!hit) {
            arr[n].ptr = content + pos;
            arr[n].len = len - pos;
            n++;
            break;
        }
        size_t idx = (size_t)(hit - (const uint8_t *)content);
        arr[n].ptr = content + pos;
        arr[n].len = idx - pos;
        n++;
        pos = idx + 1;
        if (pos == len) break;
    }
    *out_count = n;
    return arr;
}

static bool is_blank_line(const char *p, size_t len) {
    for (size_t i = 0; i < len; i++) {
        if (!isspace((unsigned char)p[i])) return false;
    }
    return true;
}

pm_trunc_result_t pm_truncate_head(const char *content, size_t len, size_t max_lines, size_t max_bytes) {
    pm_trunc_result_t r;
    memset(&r, 0, sizeof(r));
    r.max_lines = max_lines;
    r.max_bytes = max_bytes;
    r.total_bytes = len;

    size_t total_lines = 0;
    line_view_t *lines = split_lines_for_counting(content, len, &total_lines);
    r.total_lines = total_lines;

    if (total_lines <= max_lines && len <= max_bytes) {
        r.content = strndup(content, len);
        r.content_len = len;
        r.truncated = false;
        r.truncated_by = PM_TRUNC_NONE;
        r.output_lines = total_lines;
        r.output_bytes = len;
        free(lines);
        return r;
    }

    if (total_lines > 0 && lines[0].len > max_bytes) {
        r.content = strdup("");
        r.content_len = 0;
        r.truncated = true;
        r.truncated_by = PM_TRUNC_BYTES;
        r.first_line_exceeds_limit = true;
        free(lines);
        return r;
    }

    pm_buf_t out;
    pm_buf_init(&out, len < max_bytes ? len + 1 : max_bytes + 1);
    size_t out_lines = 0;
    size_t out_bytes = 0;
    pm_trunc_by_t by = PM_TRUNC_LINES;

    for (size_t i = 0; i < total_lines && i < max_lines; i++) {
        size_t need = lines[i].len + (i > 0 ? 1u : 0u);
        if (out_bytes + need > max_bytes) {
            by = PM_TRUNC_BYTES;
            break;
        }
        if (i > 0) pm_buf_append_char(&out, '\n');
        pm_buf_append(&out, lines[i].ptr, lines[i].len);
        out_bytes += need;
        out_lines++;
    }
    if (out_lines >= max_lines && out_bytes <= max_bytes) {
        by = PM_TRUNC_LINES;
    }

    free(lines);
    r.content = out.data;
    r.content_len = out.len;
    r.truncated = true;
    r.truncated_by = by;
    r.output_lines = out_lines;
    r.output_bytes = out.len;
    return r;
}

pm_trunc_result_t pm_truncate_tail(const char *content, size_t len, size_t max_lines, size_t max_bytes) {
    pm_trunc_result_t r;
    memset(&r, 0, sizeof(r));
    r.max_lines = max_lines;
    r.max_bytes = max_bytes;
    r.total_bytes = len;

    size_t total_lines = 0;
    line_view_t *lines = split_lines_for_counting(content, len, &total_lines);
    r.total_lines = total_lines;

    if (total_lines <= max_lines && len <= max_bytes) {
        r.content = strndup(content, len);
        r.content_len = len;
        r.truncated = false;
        r.truncated_by = PM_TRUNC_NONE;
        r.output_lines = total_lines;
        r.output_bytes = len;
        free(lines);
        return r;
    }

    size_t out_bytes = 0;
    size_t taken = 0;
    pm_trunc_by_t by = PM_TRUNC_LINES;
    bool last_partial = false;
    size_t partial_start = 0;
    size_t partial_len = 0;
    size_t first_idx = total_lines;

    for (size_t idx = total_lines; idx > 0 && taken < max_lines; idx--) {
        size_t i = idx - 1;
        size_t need = lines[i].len + (taken > 0 ? 1u : 0u);
        if (out_bytes + need > max_bytes) {
            by = PM_TRUNC_BYTES;
            size_t overhead = taken > 0 ? 1u : 0u;
            size_t rem = max_bytes > out_bytes + overhead ? (max_bytes - out_bytes - overhead) : 0u;
            bool all_blank = true;
            for (size_t k = first_idx; k < total_lines; k++) {
                if (!is_blank_line(lines[k].ptr, lines[k].len)) {
                    all_blank = false;
                    break;
                }
            }
            if ((taken == 0 || (!is_blank_line(lines[i].ptr, lines[i].len) && all_blank)) && rem > 0) {
                size_t start = lines[i].len > rem ? (lines[i].len - rem) : 0u;
                while (start < lines[i].len && (((unsigned char)lines[i].ptr[start]) & 0xC0u) == 0x80u) {
                    start++;
                }
                partial_start = start;
                partial_len = lines[i].len - start;
                first_idx = i;
                taken++;
                last_partial = true;
            }
            break;
        }
        out_bytes += need;
        first_idx = i;
        taken++;
    }

    if (taken >= max_lines && out_bytes <= max_bytes) {
        by = PM_TRUNC_LINES;
    }

    pm_buf_t out;
    pm_buf_init(&out, max_bytes + 16);
    for (size_t k = 0; k < taken; k++) {
        if (k > 0) pm_buf_append_char(&out, '\n');
        size_t li = first_idx + k;
        if (k == 0 && last_partial) {
            pm_buf_append(&out, lines[li].ptr + partial_start, partial_len);
        } else {
            pm_buf_append(&out, lines[li].ptr, lines[li].len);
        }
    }

    free(lines);
    r.content = out.data;
    r.content_len = out.len;
    r.truncated = true;
    r.truncated_by = by;
    r.output_lines = taken;
    r.output_bytes = out.len;
    r.last_line_partial = last_partial;
    return r;
}

char *pm_truncate_line(const char *line, size_t len, size_t max_chars, bool *was_truncated) {
    if (len <= max_chars) {
        if (was_truncated) *was_truncated = false;
        return strndup(line, len);
    }
    size_t cut = max_chars;
    while (cut > 0 && (((unsigned char)line[cut]) & 0xC0u) == 0x80u) cut--;
    pm_buf_t b;
    pm_buf_init(&b, cut + 20);
    pm_buf_append(&b, line, cut);
    pm_buf_append_cstr(&b, "... [truncated]");
    if (was_truncated) *was_truncated = true;
    return b.data;
}

void pm_tool_result_free(pm_tool_result_t *r) {
    free(r->text);
    free(r->details_json);
    free(r->diff);
    free(r->patch);
    memset(r, 0, sizeof(*r));
}

pm_tool_result_t pm_tool_result_ok(const char *text, size_t len) {
    pm_tool_result_t r;
    memset(&r, 0, sizeof(r));
    r.text = strndup(text ? text : "", len);
    r.text_len = len;
    r.is_error = false;
    return r;
}

pm_tool_result_t pm_tool_result_err(const char *msg) {
    pm_tool_result_t r;
    memset(&r, 0, sizeof(r));
    const char *m = msg ? msg : "Tool error";
    r.text = strdup(m);
    r.text_len = strlen(m);
    r.is_error = true;
    return r;
}

static void resolve_path(const char *cwd, const char *path, char *out, size_t out_cap) {
    if (!path || !path[0] || strcmp(path, ".") == 0) {
        snprintf(out, out_cap, "%s", (cwd && cwd[0]) ? cwd : ".");
        return;
    }
    if (path[0] == '@') path++;
    if (path[0] == '/') {
        snprintf(out, out_cap, "%s", path);
        return;
    }
    if (path[0] == '~' && (path[1] == '/' || path[1] == '\0')) {
        const char *home = getenv("HOME");
        if (home) {
            snprintf(out, out_cap, "%s%s", home, path + 1);
            return;
        }
    }
    if (cwd && cwd[0]) {
        snprintf(out, out_cap, "%s/%s", cwd, path);
    } else {
        snprintf(out, out_cap, "%s", path);
    }
}

static const char *detect_image_mime(const uint8_t *buf, size_t len) {
    if (len >= 8 && buf[0] == 0x89 && buf[1] == 0x50 && buf[2] == 0x4E && buf[3] == 0x47) return "image/png";
    if (len >= 3 && buf[0] == 0xFF && buf[1] == 0xD8 && buf[2] == 0xFF) return "image/jpeg";
    if (len >= 6 && (memcmp(buf, "GIF87a", 6) == 0 || memcmp(buf, "GIF89a", 6) == 0)) return "image/gif";
    if (len >= 12 && memcmp(buf, "RIFF", 4) == 0 && memcmp(buf + 8, "WEBP", 4) == 0) return "image/webp";
    if (len >= 2 && buf[0] == 'B' && buf[1] == 'M') return "image/bmp";
    return NULL;
}

static char *read_whole_file(const char *path, size_t *out_len, int *out_errno) {
    int fd = open(path, O_RDONLY);
    if (fd < 0) {
        if (out_errno) *out_errno = errno;
        return NULL;
    }
    struct stat st;
    if (fstat(fd, &st) != 0) {
        if (out_errno) *out_errno = errno;
        close(fd);
        return NULL;
    }
    size_t cap = st.st_size > 0 ? (size_t)st.st_size : 4096u;
    char *buf = (char *)malloc(cap + 1);
    if (!buf) {
        if (out_errno) *out_errno = ENOMEM;
        close(fd);
        return NULL;
    }
    size_t total = 0;
    for (;;) {
        if (total == cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap + 1);
            if (!nb) {
                free(buf);
                close(fd);
                if (out_errno) *out_errno = ENOMEM;
                return NULL;
            }
            buf = nb;
        }
        ssize_t n = read(fd, buf + total, cap - total);
        if (n < 0) {
            if (errno == EINTR) continue;
            if (out_errno) *out_errno = errno;
            free(buf);
            close(fd);
            return NULL;
        }
        if (n == 0) break;
        total += (size_t)n;
    }
    close(fd);
    buf[total] = '\0';
    *out_len = total;
    if (out_errno) *out_errno = 0;
    return buf;
}

pm_tool_result_t pm_exec_read(const char *cwd, const char *path, int64_t offset, int64_t limit, bool has_offset, bool has_limit, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[1024];
    resolve_path(cwd, path, full, sizeof(full));
    size_t raw_len = 0;
    int err = 0;
    char *raw = read_whole_file(full, &raw_len, &err);
    if (!raw) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "ENOENT: no such file or directory, open '%s' (%s)", full, strerror(err));
        return pm_tool_result_err(msg);
    }
    if (pm_is_aborted(signal)) {
        free(raw);
        return pm_tool_result_err("Operation aborted");
    }

    const char *mime = detect_image_mime((const uint8_t *)raw, raw_len);
    if (mime) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Read image file %s [%s]", path, mime);
        free(raw);
        pm_tool_result_t res = pm_tool_result_ok(msg, strlen(msg));
        res.is_image = true;
        strncpy(res.image_mime, mime, sizeof(res.image_mime) - 1);
        return res;
    }

    size_t total_nl = pm_neon_count_byte((const uint8_t *)raw, raw_len, '\n');
    size_t total_file_lines = total_nl + 1;
    int64_t start_line = (has_offset && offset > 0) ? (offset - 1) : 0;
    if ((size_t)start_line >= total_file_lines) {
        char msg[256];
        snprintf(msg, sizeof(msg), "Offset %lld is beyond end of file (%zu lines total)", (long long)offset, total_file_lines);
        free(raw);
        return pm_tool_result_err(msg);
    }

    size_t start_off = 0;
    int64_t cur_line = 0;
    while (cur_line < start_line && start_off < raw_len) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(raw + start_off), raw_len - start_off, '\n');
        if (!nl) {
            start_off = raw_len;
            break;
        }
        start_off = (size_t)(nl - (const uint8_t *)raw) + 1;
        cur_line++;
    }

    size_t end_off = raw_len;
    size_t selected_lines = total_file_lines - (size_t)start_line;
    if (has_limit && limit >= 0) {
        size_t end_line = (size_t)start_line + (size_t)limit;
        if (end_line < total_file_lines) {
            selected_lines = (size_t)limit;
            size_t scan = start_off;
            int64_t cnt = 0;
            while (cnt < limit && scan < raw_len) {
                const uint8_t *nl = pm_neon_memchr((const uint8_t *)(raw + scan), raw_len - scan, '\n');
                if (!nl) {
                    scan = raw_len;
                    break;
                }
                cnt++;
                if (cnt == limit) {
                    end_off = (size_t)(nl - (const uint8_t *)raw);
                    break;
                }
                scan = (size_t)(nl - (const uint8_t *)raw) + 1;
            }
        }
    }

    pm_trunc_result_t tr = pm_truncate_head(raw + start_off, end_off - start_off, PM_DEFAULT_MAX_LINES, PM_DEFAULT_MAX_BYTES);
    size_t first_line_bytes = 0;
    if (tr.first_line_exceeds_limit) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(raw + start_off), end_off - start_off, '\n');
        first_line_bytes = nl ? (size_t)(nl - (const uint8_t *)(raw + start_off)) : (end_off - start_off);
    }
    free(raw);

    size_t start_disp = (size_t)start_line + 1;
    pm_buf_t out;
    pm_buf_init(&out, tr.content_len + 256);
    if (tr.first_line_exceeds_limit) {
        char sz1[32], sz2[32];
        pm_format_size(first_line_bytes, sz1, sizeof(sz1));
        pm_format_size(PM_DEFAULT_MAX_BYTES, sz2, sizeof(sz2));
        char note[512];
        snprintf(note, sizeof(note), "[Line %zu is %s, exceeds %s limit. Use bash: sed -n '%zup' %s | head -c %d]",
            start_disp, sz1, sz2, start_disp, path, PM_DEFAULT_MAX_BYTES);
        pm_buf_append_cstr(&out, note);
    } else if (tr.truncated) {
        size_t end_disp = start_disp + tr.output_lines - 1;
        size_t next_off = end_disp + 1;
        pm_buf_append(&out, tr.content, tr.content_len);
        char note[256];
        if (tr.truncated_by == PM_TRUNC_LINES) {
            snprintf(note, sizeof(note), "\n\n[Showing lines %zu-%zu of %zu. Use offset=%zu to continue.]",
                start_disp, end_disp, total_file_lines, next_off);
        } else {
            char sz[32];
            pm_format_size(PM_DEFAULT_MAX_BYTES, sz, sizeof(sz));
            snprintf(note, sizeof(note), "\n\n[Showing lines %zu-%zu of %zu (%s limit). Use offset=%zu to continue.]",
                start_disp, end_disp, total_file_lines, sz, next_off);
        }
        pm_buf_append_cstr(&out, note);
    } else if (has_limit && (size_t)start_line + selected_lines < total_file_lines) {
        size_t remaining = total_file_lines - ((size_t)start_line + selected_lines);
        size_t next_off = (size_t)start_line + selected_lines + 1;
        pm_buf_append(&out, tr.content, tr.content_len);
        char note[256];
        snprintf(note, sizeof(note), "\n\n[%zu more lines in file. Use offset=%zu to continue.]", remaining, next_off);
        pm_buf_append_cstr(&out, note);
    } else {
        pm_buf_append(&out, tr.content, tr.content_len);
    }

    pm_tool_result_t res = pm_tool_result_ok(out.data, out.len);
    if (tr.truncated) {
        char det[256];
        snprintf(det, sizeof(det), "{\"truncated\":true,\"truncatedBy\":\"%s\",\"totalLines\":%zu,\"outputLines\":%zu}",
            tr.truncated_by == PM_TRUNC_LINES ? "lines" : "bytes", total_file_lines, tr.output_lines);
        res.details_json = strdup(det);
    }
    pm_buf_free(&out);
    pm_trunc_free(&tr);
    return res;
}

static int mkdir_p(const char *dir) {
    char tmp[1024];
    size_t len = strlen(dir);
    if (len == 0 || len >= sizeof(tmp)) return -1;
    memcpy(tmp, dir, len + 1);
    for (char *p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = '\0';
            if (mkdir(tmp, 0755) != 0 && errno != EEXIST) return -1;
            *p = '/';
        }
    }
    if (mkdir(tmp, 0755) != 0 && errno != EEXIST) return -1;
    return 0;
}

pm_tool_result_t pm_exec_write(const char *cwd, const char *path, const char *content, size_t content_len, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[1024];
    resolve_path(cwd, path, full, sizeof(full));
    const char *slash = strrchr(full, '/');
    if (slash && slash > full) {
        char dir[1024];
        size_t dlen = (size_t)(slash - full);
        memcpy(dir, full, dlen);
        dir[dlen] = '\0';
        if (mkdir_p(dir) != 0) {
            char msg[1200];
            snprintf(msg, sizeof(msg), "Failed to create directory %s: %s", dir, strerror(errno));
            return pm_tool_result_err(msg);
        }
    }
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    int fd = open(full, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Failed to write %s: %s", full, strerror(errno));
        return pm_tool_result_err(msg);
    }
    size_t written = 0;
    while (written < content_len) {
        ssize_t n = write(fd, content + written, content_len - written);
        if (n < 0) {
            if (errno == EINTR) continue;
            int e = errno;
            close(fd);
            char msg[1200];
            snprintf(msg, sizeof(msg), "Failed to write %s: %s", full, strerror(e));
            return pm_tool_result_err(msg);
        }
        written += (size_t)n;
    }
    close(fd);
    char ok[1200];
    snprintf(ok, sizeof(ok), "Successfully wrote to %s", path);
    return pm_tool_result_ok(ok, strlen(ok));
}

static char *normalize_to_lf(const char *s, size_t len, size_t *out_len) {
    char *dst = (char *)malloc(len + 1);
    size_t d = 0;
    for (size_t i = 0; i < len; i++) {
        if (s[i] == '\r') {
            if (i + 1 < len && s[i + 1] == '\n') i++;
            dst[d++] = '\n';
        } else {
            dst[d++] = s[i];
        }
    }
    dst[d] = '\0';
    *out_len = d;
    return dst;
}

static char *normalize_fuzzy(const char *s, size_t len, size_t *out_len) {
    pm_buf_t b;
    pm_buf_init(&b, len + 16);
    size_t pos = 0;
    while (pos <= len) {
        const uint8_t *nl = pm_neon_memchr((const uint8_t *)(s + pos), len - pos, '\n');
        size_t end = nl ? (size_t)(nl - (const uint8_t *)s) : len;
        size_t line_end = end;
        while (line_end > pos && (s[line_end - 1] == ' ' || s[line_end - 1] == '\t' || s[line_end - 1] == '\r')) {
            line_end--;
        }
        for (size_t i = pos; i < line_end; i++) {
            unsigned char c = (unsigned char)s[i];
            if (c == 0xC2 && i + 1 < line_end && (unsigned char)s[i + 1] == 0xA0) {
                pm_buf_append_char(&b, ' ');
                i++;
            } else if (c == 0xE2 && i + 2 < line_end) {
                unsigned char b1 = (unsigned char)s[i + 1];
                unsigned char b2 = (unsigned char)s[i + 2];
                if (b1 == 0x80 && (b2 == 0x98 || b2 == 0x99 || b2 == 0x9A || b2 == 0x9B)) {
                    pm_buf_append_char(&b, '\'');
                    i += 2;
                } else if (b1 == 0x80 && (b2 == 0x9C || b2 == 0x9D || b2 == 0x9E || b2 == 0x9F)) {
                    pm_buf_append_char(&b, '"');
                    i += 2;
                } else if (b1 == 0x80 && b2 >= 0x90 && b2 <= 0x95) {
                    pm_buf_append_char(&b, '-');
                    i += 2;
                } else if (b1 == 0x88 && b2 == 0x92) {
                    pm_buf_append_char(&b, '-');
                    i += 2;
                } else if (b1 == 0x80 && ((b2 >= 0x82 && b2 <= 0x8A) || b2 == 0xAF)) {
                    pm_buf_append_char(&b, ' ');
                    i += 2;
                } else if (b1 == 0x81 && b2 == 0x9F) {
                    pm_buf_append_char(&b, ' ');
                    i += 2;
                } else {
                    pm_buf_append_char(&b, (char)c);
                }
            } else if (c == 0xE3 && i + 2 < line_end && (unsigned char)s[i + 1] == 0x80 && (unsigned char)s[i + 2] == 0x80) {
                pm_buf_append_char(&b, ' ');
                i += 2;
            } else {
                pm_buf_append_char(&b, (char)c);
            }
        }
        if (!nl) break;
        pm_buf_append_char(&b, '\n');
        pos = end + 1;
    }
    *out_len = b.len;
    return b.data;
}

typedef struct {
    size_t edit_idx;
    size_t match_pos;
    size_t match_len;
    char *new_text;
    size_t new_len;
} matched_edit_t;

static int cmp_matched_edit(const void *a, const void *b) {
    const matched_edit_t *ea = (const matched_edit_t *)a;
    const matched_edit_t *eb = (const matched_edit_t *)b;
    if (ea->match_pos < eb->match_pos) return -1;
    if (ea->match_pos > eb->match_pos) return 1;
    return 0;
}

static size_t count_occurrences_substr(const char *hay, size_t hlen, const char *needle, size_t nlen) {
    if (nlen == 0 || nlen > hlen) return 0;
    size_t count = 0;
    size_t pos = 0;
    while (pos + nlen <= hlen) {
        int64_t rel = pm_neon_find_substr((const uint8_t *)(hay + pos), hlen - pos, (const uint8_t *)needle, nlen);
        if (rel < 0) break;
        count++;
        pos += (size_t)rel + nlen;
    }
    return count;
}

static void generate_edit_diff_and_patch(
    const char *path_label,
    const char *base,
    size_t base_len,
    const matched_edit_t *edits,
    size_t edit_count,
    char **out_diff,
    char **out_patch,
    int *out_first_line)
{
    pm_buf_t diff_b, patch_b;
    pm_buf_init(&diff_b, 512);
    pm_buf_init(&patch_b, 512);
    pm_buf_append_cstr(&patch_b, "--- ");
    pm_buf_append_cstr(&patch_b, path_label);
    pm_buf_append_cstr(&patch_b, "\n+++ ");
    pm_buf_append_cstr(&patch_b, path_label);
    pm_buf_append_char(&patch_b, '\n');

    size_t total_lines = pm_neon_count_byte((const uint8_t *)base, base_len, '\n') + 1;
    int width = 1;
    for (size_t v = total_lines; v >= 10; v /= 10) width++;

    int first_line = 0;
    int64_t line_delta = 0;

    for (size_t i = 0; i < edit_count; i++) {
        size_t pos = edits[i].match_pos;
        size_t mlen = edits[i].match_len;
        size_t lstart = pos;
        while (lstart > 0 && base[lstart - 1] != '\n') lstart--;
        size_t lend = pos + mlen;
        while (lend < base_len && base[lend] != '\n') lend++;

        size_t old_line_no = pm_neon_count_byte((const uint8_t *)base, lstart, '\n') + 1;
        size_t new_line_no = (size_t)((int64_t)old_line_no + line_delta);
        if (first_line == 0) first_line = (int)new_line_no;

        pm_buf_t old_seg, new_seg;
        pm_buf_init(&old_seg, lend - lstart + 16);
        pm_buf_init(&new_seg, (lend - lstart) + edits[i].new_len + 16);
        pm_buf_append(&old_seg, base + lstart, lend - lstart);
        pm_buf_append(&new_seg, base + lstart, pos - lstart);
        pm_buf_append(&new_seg, edits[i].new_text, edits[i].new_len);
        pm_buf_append(&new_seg, base + pos + mlen, lend - (pos + mlen));

        size_t old_cnt = 0, new_cnt = 0;
        line_view_t *ol = split_lines_for_counting(old_seg.data, old_seg.len, &old_cnt);
        line_view_t *nl = split_lines_for_counting(new_seg.data, new_seg.len, &new_cnt);
        if (old_cnt == 0 && old_seg.len == 0) old_cnt = 0;
        if (new_cnt == 0 && new_seg.len == 0) new_cnt = 0;

        if (i > 0) {
            char skip[64];
            snprintf(skip, sizeof(skip), " %*s ...\n", width, "");
            pm_buf_append_cstr(&diff_b, skip);
        }

        char hdr[128];
        snprintf(hdr, sizeof(hdr), "@@ -%zu,%zu +%zu,%zu @@\n", old_line_no, old_cnt, new_line_no, new_cnt);
        pm_buf_append_cstr(&patch_b, hdr);

        for (size_t k = 0; k < old_cnt; k++) {
            char pfx[32];
            snprintf(pfx, sizeof(pfx), "-%*zu ", width, old_line_no + k);
            pm_buf_append_cstr(&diff_b, pfx);
            pm_buf_append(&diff_b, ol[k].ptr, ol[k].len);
            pm_buf_append_char(&diff_b, '\n');

            pm_buf_append_char(&patch_b, '-');
            pm_buf_append(&patch_b, ol[k].ptr, ol[k].len);
            pm_buf_append_char(&patch_b, '\n');
        }
        for (size_t k = 0; k < new_cnt; k++) {
            char pfx[32];
            snprintf(pfx, sizeof(pfx), "+%*zu ", width, new_line_no + k);
            pm_buf_append_cstr(&diff_b, pfx);
            pm_buf_append(&diff_b, nl[k].ptr, nl[k].len);
            pm_buf_append_char(&diff_b, '\n');

            pm_buf_append_char(&patch_b, '+');
            pm_buf_append(&patch_b, nl[k].ptr, nl[k].len);
            pm_buf_append_char(&patch_b, '\n');
        }

        line_delta += (int64_t)new_cnt - (int64_t)old_cnt;
        free(ol);
        free(nl);
        pm_buf_free(&old_seg);
        pm_buf_free(&new_seg);
    }

    if (diff_b.len > 0 && diff_b.data[diff_b.len - 1] == '\n') {
        diff_b.data[--diff_b.len] = '\0';
    }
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

    if (edit_count == 0) {
        res.error = strdup("Edit tool input is invalid. edits must contain at least one replacement.");
        return res;
    }

    bool has_bom = (raw_len >= 3 && (unsigned char)raw_content[0] == 0xEF && (unsigned char)raw_content[1] == 0xBB && (unsigned char)raw_content[2] == 0xBF);
    const char *body = has_bom ? raw_content + 3 : raw_content;
    size_t body_len = has_bom ? raw_len - 3 : raw_len;
    bool has_crlf = pm_neon_find_substr((const uint8_t *)body, body_len, (const uint8_t *)"\r\n", 2) >= 0;

    size_t norm_len = 0;
    char *norm = normalize_to_lf(body, body_len, &norm_len);

    char **old_lf = (char **)calloc(edit_count, sizeof(char *));
    size_t *old_lf_len = (size_t *)calloc(edit_count, sizeof(size_t));
    char **new_lf = (char **)calloc(edit_count, sizeof(char *));
    size_t *new_lf_len = (size_t *)calloc(edit_count, sizeof(size_t));
    char *fuzzy_norm = NULL;
    bool used_fuzzy = false;

    for (size_t i = 0; i < edit_count; i++) {
        old_lf[i] = normalize_to_lf(edits[i].old_text.ptr ? edits[i].old_text.ptr : "", edits[i].old_text.len, &old_lf_len[i]);
        new_lf[i] = normalize_to_lf(edits[i].new_text.ptr ? edits[i].new_text.ptr : "", edits[i].new_text.len, &new_lf_len[i]);
        if (old_lf_len[i] == 0) {
            char msg[512];
            if (edit_count == 1) snprintf(msg, sizeof(msg), "oldText must not be empty in %s.", path_label);
            else snprintf(msg, sizeof(msg), "edits[%zu].oldText must not be empty in %s.", i, path_label);
            res.error = strdup(msg);
            goto cleanup;
        }
        if (pm_neon_find_substr((const uint8_t *)norm, norm_len, (const uint8_t *)old_lf[i], old_lf_len[i]) < 0) {
            used_fuzzy = true;
        }
    }

    size_t base_len = norm_len;
    char *base = norm;
    if (used_fuzzy) {
        fuzzy_norm = normalize_fuzzy(norm, norm_len, &base_len);
        base = fuzzy_norm;
    }

    matched_edit_t *matched = (matched_edit_t *)calloc(edit_count, sizeof(matched_edit_t));
    for (size_t i = 0; i < edit_count; i++) {
        char *needle = old_lf[i];
        size_t nlen = old_lf_len[i];
        char *fneedle = NULL;
        if (used_fuzzy) {
            fneedle = normalize_fuzzy(old_lf[i], old_lf_len[i], &nlen);
            needle = fneedle;
        }
        int64_t pos = pm_neon_find_substr((const uint8_t *)base, base_len, (const uint8_t *)needle, nlen);
        if (pos < 0) {
            free(fneedle);
            free(matched);
            char msg[512];
            if (edit_count == 1) {
                snprintf(msg, sizeof(msg), "Could not find the exact text in %s. The old text must match exactly including all whitespace and newlines.", path_label);
            } else {
                snprintf(msg, sizeof(msg), "Could not find edits[%zu] in %s. The oldText must match exactly including all whitespace and newlines.", i, path_label);
            }
            res.error = strdup(msg);
            goto cleanup;
        }
        size_t occ = count_occurrences_substr(base, base_len, needle, nlen);
        free(fneedle);
        if (occ > 1) {
            free(matched);
            char msg[512];
            if (edit_count == 1) {
                snprintf(msg, sizeof(msg), "Found %zu occurrences of the text in %s. The text must be unique. Please provide more context to make it unique.", occ, path_label);
            } else {
                snprintf(msg, sizeof(msg), "Found %zu occurrences of edits[%zu] in %s. Each oldText must be unique. Please provide more context to make it unique.", occ, i, path_label);
            }
            res.error = strdup(msg);
            goto cleanup;
        }
        matched[i].edit_idx = i;
        matched[i].match_pos = (size_t)pos;
        matched[i].match_len = nlen;
        matched[i].new_text = new_lf[i];
        matched[i].new_len = new_lf_len[i];
    }

    qsort(matched, edit_count, sizeof(matched_edit_t), cmp_matched_edit);
    for (size_t i = 1; i < edit_count; i++) {
        if (matched[i - 1].match_pos + matched[i - 1].match_len > matched[i].match_pos) {
            char msg[512];
            snprintf(msg, sizeof(msg), "edits[%zu] and edits[%zu] overlap in %s. Merge them into one edit or target disjoint regions.",
                matched[i - 1].edit_idx, matched[i].edit_idx, path_label);
            res.error = strdup(msg);
            free(matched);
            goto cleanup;
        }
    }

    pm_buf_t out_lf;
    pm_buf_init(&out_lf, base_len + 256);
    size_t cursor = 0;
    for (size_t i = 0; i < edit_count; i++) {
        pm_buf_append(&out_lf, base + cursor, matched[i].match_pos - cursor);
        pm_buf_append(&out_lf, matched[i].new_text, matched[i].new_len);
        cursor = matched[i].match_pos + matched[i].match_len;
    }
    pm_buf_append(&out_lf, base + cursor, base_len - cursor);

    if (out_lf.len == base_len && pm_neon_memeq(out_lf.data, base, base_len)) {
        char msg[512];
        if (edit_count == 1) {
            snprintf(msg, sizeof(msg), "No changes made to %s. The replacement produced identical content.", path_label);
        } else {
            snprintf(msg, sizeof(msg), "No changes made to %s. The replacements produced identical content.", path_label);
        }
        res.error = strdup(msg);
        pm_buf_free(&out_lf);
        free(matched);
        goto cleanup;
    }

    generate_edit_diff_and_patch(path_label, base, base_len, matched, edit_count, &res.diff, &res.patch, &res.first_changed_line);

    pm_buf_t final_b;
    pm_buf_init(&final_b, out_lf.len + (has_bom ? 3 : 0) + (has_crlf ? 64 : 0));
    if (has_bom) pm_buf_append(&final_b, "\xEF\xBB\xBF", 3);
    if (has_crlf) {
        for (size_t i = 0; i < out_lf.len; i++) {
            if (out_lf.data[i] == '\n') pm_buf_append(&final_b, "\r\n", 2);
            else pm_buf_append_char(&final_b, out_lf.data[i]);
        }
    } else {
        pm_buf_append(&final_b, out_lf.data, out_lf.len);
    }

    res.new_content = final_b.data;
    res.new_len = final_b.len;
    pm_buf_free(&out_lf);
    free(matched);

cleanup:
    free(fuzzy_norm);
    free(norm);
    for (size_t i = 0; i < edit_count; i++) {
        free(old_lf[i]);
        free(new_lf[i]);
    }
    free(old_lf);
    free(old_lf_len);
    free(new_lf);
    free(new_lf_len);
    return res;
}

pm_tool_result_t pm_exec_edit(const char *cwd, const char *path, const pm_edit_op_t *edits, size_t edit_count, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    if (edit_count == 0) return pm_tool_result_err("Edit tool input is invalid. edits must contain at least one replacement.");
    char full[1024];
    resolve_path(cwd, path, full, sizeof(full));
    if (access(full, R_OK | W_OK) != 0) {
        const char *code = (errno == ENOENT) ? "ENOENT" : (errno == EACCES ? "EACCES" : strerror(errno));
        char msg[1200];
        snprintf(msg, sizeof(msg), "Could not edit file: %s. Error code: %s.", path, code);
        return pm_tool_result_err(msg);
    }
    size_t raw_len = 0;
    int err = 0;
    char *raw = read_whole_file(full, &raw_len, &err);
    if (!raw) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Could not edit file: %s. Error code: %s.", path, strerror(err));
        return pm_tool_result_err(msg);
    }
    pm_edit_apply_result_t applied = pm_apply_edits_text(raw, raw_len, edits, edit_count, path);
    free(raw);
    if (applied.error) {
        pm_tool_result_t r = pm_tool_result_err(applied.error);
        pm_edit_apply_result_free(&applied);
        return r;
    }
    if (pm_is_aborted(signal)) {
        pm_edit_apply_result_free(&applied);
        return pm_tool_result_err("Operation aborted");
    }
    int fd = open(full, O_WRONLY | O_TRUNC);
    if (fd < 0) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Could not edit file: %s. Error code: %s.", path, strerror(errno));
        pm_edit_apply_result_free(&applied);
        return pm_tool_result_err(msg);
    }
    size_t written = 0;
    while (written < applied.new_len) {
        ssize_t n = write(fd, applied.new_content + written, applied.new_len - written);
        if (n < 0) {
            if (errno == EINTR) continue;
            close(fd);
            pm_edit_apply_result_free(&applied);
            return pm_tool_result_err("Write failed during edit");
        }
        written += (size_t)n;
    }
    close(fd);

    char msg[1200];
    snprintf(msg, sizeof(msg), "Successfully replaced %zu block(s) in %s.", edit_count, path);
    pm_tool_result_t r = pm_tool_result_ok(msg, strlen(msg));
    r.diff = applied.diff;
    r.patch = applied.patch;
    r.first_changed_line = applied.first_changed_line;
    applied.diff = NULL;
    applied.patch = NULL;
    pm_edit_apply_result_free(&applied);
    return r;
}

static int cmp_str_ci(const void *a, const void *b) {
    const char *sa = *(const char *const *)a;
    const char *sb = *(const char *const *)b;
    int r = strcasecmp(sa, sb);
    return r != 0 ? r : strcmp(sa, sb);
}

pm_tool_result_t pm_exec_ls(const char *cwd, const char *path, size_t limit, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[1024];
    resolve_path(cwd, (path && path[0]) ? path : ".", full, sizeof(full));
    struct stat st;
    if (stat(full, &st) != 0) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Path not found: %s", full);
        return pm_tool_result_err(msg);
    }
    if (!S_ISDIR(st.st_mode)) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Not a directory: %s", full);
        return pm_tool_result_err(msg);
    }
    DIR *d = opendir(full);
    if (!d) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Cannot read directory: %s", strerror(errno));
        return pm_tool_result_err(msg);
    }
    size_t eff_limit = limit == 0 ? PM_LS_DEFAULT_LIMIT : limit;
    size_t cap = 64, cnt = 0;
    char **names = (char **)malloc(cap * sizeof(char *));
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (strcmp(de->d_name, ".") == 0 || strcmp(de->d_name, "..") == 0) continue;
        if (cnt == cap) {
            cap *= 2;
            names = (char **)realloc(names, cap * sizeof(char *));
        }
        names[cnt++] = strdup(de->d_name);
    }
    closedir(d);

    qsort(names, cnt, sizeof(char *), cmp_str_ci);
    pm_buf_t out;
    pm_buf_init(&out, 1024);
    size_t emitted = 0;
    bool limit_hit = false;
    for (size_t i = 0; i < cnt; i++) {
        if (emitted >= eff_limit) {
            limit_hit = true;
            break;
        }
        char entry_path[1280];
        snprintf(entry_path, sizeof(entry_path), "%s/%s", full, names[i]);
        struct stat est;
        if (stat(entry_path, &est) != 0) continue;
        if (emitted > 0) pm_buf_append_char(&out, '\n');
        pm_buf_append_cstr(&out, names[i]);
        if (S_ISDIR(est.st_mode)) pm_buf_append_char(&out, '/');
        emitted++;
    }
    for (size_t i = 0; i < cnt; i++) free(names[i]);
    free(names);

    if (emitted == 0) {
        pm_buf_free(&out);
        return pm_tool_result_ok("(empty directory)", 17);
    }

    pm_trunc_result_t tr = pm_truncate_head(out.data, out.len, SIZE_MAX, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(&out);
    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 256);
    pm_buf_append(&fin, tr.content, tr.content_len);
    if (limit_hit || tr.truncated) {
        pm_buf_append_cstr(&fin, "\n\n[");
        if (limit_hit) {
            char note[128];
            snprintf(note, sizeof(note), "%zu entries limit reached. Use limit=%zu for more", eff_limit, eff_limit * 2);
            pm_buf_append_cstr(&fin, note);
        }
        if (tr.truncated) {
            if (limit_hit) pm_buf_append_cstr(&fin, ". ");
            char sz[32];
            pm_format_size(PM_DEFAULT_MAX_BYTES, sz, sizeof(sz));
            pm_buf_append_cstr(&fin, sz);
            pm_buf_append_cstr(&fin, " limit reached");
        }
        pm_buf_append_char(&fin, ']');
    }
    pm_trunc_free(&tr);
    pm_tool_result_t res = pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return res;
}

static bool glob_match(const char *pattern, const char *str, bool ci) {
    int flags = ci ? FNM_CASEFOLD : 0;
    if (strncmp(pattern, "**/", 3) == 0) {
        if (glob_match(pattern + 3, str, ci)) return true;
        const char *slash = strchr(str, '/');
        while (slash) {
            if (glob_match(pattern + 3, slash + 1, ci)) return true;
            slash = strchr(slash + 1, '/');
        }
        return false;
    }
    const char *ds = strstr(pattern, "/**/");
    if (ds) {
        size_t plen = (size_t)(ds - pattern);
        char prefix[256];
        if (plen < sizeof(prefix)) {
            memcpy(prefix, pattern, plen);
            prefix[plen] = '\0';
            const char *rest = ds + 4;
            const char *p = str;
            while ((p = strchr(p, '/')) != NULL) {
                size_t slen = (size_t)(p - str);
                char head[512];
                if (slen < sizeof(head)) {
                    memcpy(head, str, slen);
                    head[slen] = '\0';
                    if (fnmatch(prefix, head, flags) == 0) {
                        if (glob_match(rest, p + 1, ci)) return true;
                        const char *sub = strchr(p + 1, '/');
                        while (sub) {
                            if (glob_match(rest, sub + 1, ci)) return true;
                            sub = strchr(sub + 1, '/');
                        }
                    }
                }
                p++;
            }
        }
    }
    return fnmatch(pattern, str, flags) == 0;
}

typedef struct {
    const char *root;
    const char *pattern;
    bool has_slash;
    bool ignore_case;
    size_t limit;
    size_t count;
    bool limit_hit;
    pm_buf_t out;
    pm_abort_signal_t *signal;
} find_ctx_t;

static void walk_find(find_ctx_t *ctx, const char *rel_dir) {
    if (pm_is_aborted(ctx->signal) || ctx->limit_hit) return;
    char dir_path[1280];
    if (rel_dir[0]) snprintf(dir_path, sizeof(dir_path), "%s/%s", ctx->root, rel_dir);
    else snprintf(dir_path, sizeof(dir_path), "%s", ctx->root);
    DIR *d = opendir(dir_path);
    if (!d) return;
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (pm_is_aborted(ctx->signal) || ctx->limit_hit) break;
        if (strcmp(de->d_name, ".") == 0 || strcmp(de->d_name, "..") == 0) continue;
        if (strcmp(de->d_name, ".git") == 0 || strcmp(de->d_name, "node_modules") == 0) continue;
        char rel[1024];
        if (rel_dir[0]) snprintf(rel, sizeof(rel), "%s/%s", rel_dir, de->d_name);
        else snprintf(rel, sizeof(rel), "%s", de->d_name);
        char full[1280];
        snprintf(full, sizeof(full), "%s/%s", ctx->root, rel);
        struct stat st;
        if (lstat(full, &st) != 0) continue;
        bool is_dir = S_ISDIR(st.st_mode);
        const char *target = ctx->has_slash ? rel : de->d_name;
        if (glob_match(ctx->pattern, target, ctx->ignore_case)) {
            if (ctx->count >= ctx->limit) {
                ctx->limit_hit = true;
                break;
            }
            if (ctx->count > 0) pm_buf_append_char(&ctx->out, '\n');
            pm_buf_append_cstr(&ctx->out, rel);
            if (is_dir) pm_buf_append_char(&ctx->out, '/');
            ctx->count++;
        }
        if (is_dir) walk_find(ctx, rel);
    }
    closedir(d);
}

pm_tool_result_t pm_exec_find(const char *cwd, const char *pattern, const char *path, size_t limit, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[1024];
    resolve_path(cwd, (path && path[0]) ? path : ".", full, sizeof(full));
    struct stat st;
    if (stat(full, &st) != 0) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Path not found: %s", full);
        return pm_tool_result_err(msg);
    }
    const char *pat = pattern ? pattern : "*";
    while (strncmp(pat, "./", 2) == 0) pat += 2;
    bool all_lower = true;
    for (const char *p = pat; *p; p++) {
        if (*p >= 'A' && *p <= 'Z') {
            all_lower = false;
            break;
        }
    }
    find_ctx_t ctx;
    memset(&ctx, 0, sizeof(ctx));
    ctx.root = full;
    ctx.pattern = pat;
    ctx.has_slash = strchr(pat, '/') != NULL;
    ctx.ignore_case = all_lower;
    ctx.limit = limit == 0 ? PM_FIND_DEFAULT_LIMIT : limit;
    ctx.signal = signal;
    pm_buf_init(&ctx.out, 2048);

    walk_find(&ctx, "");
    if (pm_is_aborted(signal)) {
        pm_buf_free(&ctx.out);
        return pm_tool_result_err("Operation aborted");
    }
    if (ctx.count == 0) {
        pm_buf_free(&ctx.out);
        return pm_tool_result_ok("No files found matching pattern", 31);
    }
    pm_trunc_result_t tr = pm_truncate_head(ctx.out.data, ctx.out.len, SIZE_MAX, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(&ctx.out);
    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 256);
    pm_buf_append(&fin, tr.content, tr.content_len);
    if (ctx.limit_hit || tr.truncated) {
        pm_buf_append_cstr(&fin, "\n\n[");
        if (ctx.limit_hit) {
            char note[160];
            snprintf(note, sizeof(note), "%zu results limit reached. Use limit=%zu for more, or refine pattern", ctx.limit, ctx.limit * 2);
            pm_buf_append_cstr(&fin, note);
        }
        if (tr.truncated) {
            if (ctx.limit_hit) pm_buf_append_cstr(&fin, ". ");
            char sz[32];
            pm_format_size(PM_DEFAULT_MAX_BYTES, sz, sizeof(sz));
            pm_buf_append_cstr(&fin, sz);
            pm_buf_append_cstr(&fin, " limit reached");
        }
        pm_buf_append_char(&fin, ']');
    }
    pm_trunc_free(&tr);
    pm_tool_result_t res = pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return res;
}

typedef struct {
    const char *root;
    const char *pattern;
    size_t pat_len;
    const char *glob;
    bool ignore_case;
    bool literal;
    bool has_regex;
    regex_t preg;
    char *pat_lower;
    size_t context_lines;
    size_t limit;
    size_t match_count;
    bool limit_hit;
    bool lines_truncated;
    bool allow_metal;
    pm_buf_t out;
    pm_abort_signal_t *signal;
} grep_ctx_t;

static bool line_matches_grep(grep_ctx_t *ctx, const char *line, size_t len) {
    if (ctx->literal) {
        if (!ctx->ignore_case) {
            return pm_neon_find_substr((const uint8_t *)line, len, (const uint8_t *)ctx->pattern, ctx->pat_len) >= 0;
        }
        char stack_buf[1024];
        char *tmp = len <= sizeof(stack_buf) ? stack_buf : (char *)malloc(len);
        pm_neon_to_lower((uint8_t *)tmp, (const uint8_t *)line, len);
        bool hit = pm_neon_find_substr((const uint8_t *)tmp, len, (const uint8_t *)ctx->pat_lower, ctx->pat_len) >= 0;
        if (tmp != stack_buf) free(tmp);
        return hit;
    }
    char stack_buf[1024];
    char *tmp = len < sizeof(stack_buf) ? stack_buf : (char *)malloc(len + 1);
    memcpy(tmp, line, len);
    tmp[len] = '\0';
    bool hit = regexec(&ctx->preg, tmp, 0, NULL, 0) == 0;
    if (tmp != stack_buf) free(tmp);
    return hit;
}

static void grep_file(grep_ctx_t *ctx, const char *full_path, const char *rel_path) {
    if (pm_is_aborted(ctx->signal) || ctx->limit_hit) return;
    size_t len = 0;
    int err = 0;
    char *data = read_whole_file(full_path, &len, &err);
    if (!data || len == 0) {
        free(data);
        return;
    }
    if (pm_neon_memchr((const uint8_t *)data, len < 4096 ? len : 4096, 0) != NULL) {
        free(data);
        return;
    }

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

    size_t line_count = 0;
    line_view_t *lines = split_lines_for_counting(data, len, &line_count);
    uint8_t *matched = (uint8_t *)calloc(line_count, 1);
    for (size_t i = 0; i < line_count; i++) {
        size_t llen = lines[i].len;
        if (llen > 0 && lines[i].ptr[llen - 1] == '\r') llen--;
        if (line_matches_grep(ctx, lines[i].ptr, llen)) {
            matched[i] = 1;
        }
    }

    uint8_t *emitted = (uint8_t *)calloc(line_count, 1);
    for (size_t i = 0; i < line_count; i++) {
        if (!matched[i]) continue;
        if (ctx->match_count >= ctx->limit) {
            ctx->limit_hit = true;
            break;
        }
        ctx->match_count++;
        size_t cstart = i > ctx->context_lines ? i - ctx->context_lines : 0;
        size_t cend = i + ctx->context_lines < line_count ? i + ctx->context_lines : line_count - 1;
        for (size_t k = cstart; k <= cend; k++) {
            if (emitted[k]) continue;
            emitted[k] = 1;
            size_t llen = lines[k].len;
            if (llen > 0 && lines[k].ptr[llen - 1] == '\r') llen--;
            bool was_tr = false;
            char *tline = pm_truncate_line(lines[k].ptr, llen, PM_GREP_MAX_LINE_CHARS, &was_tr);
            if (was_tr) ctx->lines_truncated = true;
            if (ctx->out.len > 0) pm_buf_append_char(&ctx->out, '\n');
            pm_buf_append_cstr(&ctx->out, rel_path);
            char sep = matched[k] ? ':' : '-';
            pm_buf_append_char(&ctx->out, sep);
            pm_buf_append_u64(&ctx->out, k + 1);
            pm_buf_append_char(&ctx->out, sep);
            pm_buf_append_char(&ctx->out, ' ');
            pm_buf_append_cstr(&ctx->out, tline);
            free(tline);
        }
    }

    free(emitted);
    free(matched);
    free(lines);
    free(data);
}

static void walk_grep(grep_ctx_t *ctx, const char *rel_dir) {
    if (pm_is_aborted(ctx->signal) || ctx->limit_hit) return;
    char dir_path[1280];
    if (rel_dir[0]) snprintf(dir_path, sizeof(dir_path), "%s/%s", ctx->root, rel_dir);
    else snprintf(dir_path, sizeof(dir_path), "%s", ctx->root);
    DIR *d = opendir(dir_path);
    if (!d) return;
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (pm_is_aborted(ctx->signal) || ctx->limit_hit) break;
        if (strcmp(de->d_name, ".") == 0 || strcmp(de->d_name, "..") == 0) continue;
        if (strcmp(de->d_name, ".git") == 0 || strcmp(de->d_name, "node_modules") == 0) continue;
        char rel[1024];
        if (rel_dir[0]) snprintf(rel, sizeof(rel), "%s/%s", rel_dir, de->d_name);
        else snprintf(rel, sizeof(rel), "%s", de->d_name);
        char full[1280];
        snprintf(full, sizeof(full), "%s/%s", ctx->root, rel);
        struct stat st;
        if (lstat(full, &st) != 0) continue;
        if (S_ISDIR(st.st_mode)) {
            walk_grep(ctx, rel);
        } else if (S_ISREG(st.st_mode)) {
            if (ctx->glob && ctx->glob[0]) {
                const char *target = strchr(ctx->glob, '/') ? rel : de->d_name;
                if (!glob_match(ctx->glob, target, false)) continue;
            }
            grep_file(ctx, full, rel);
        }
    }
    closedir(d);
}

static bool is_literal_pattern(const char *p) {
    for (; *p; p++) {
        if (strchr(".^$*+?()[]{}|\\", *p)) return false;
    }
    return true;
}

pm_tool_result_t pm_exec_grep(const char *cwd, const char *pattern, const char *path, const char *glob, bool ignore_case, bool literal, size_t context_lines, size_t limit, bool allow_metal, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Operation aborted");
    char full[1024];
    resolve_path(cwd, (path && path[0]) ? path : ".", full, sizeof(full));
    struct stat st;
    if (stat(full, &st) != 0) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "Path not found: %s", full);
        return pm_tool_result_err(msg);
    }

    grep_ctx_t ctx;
    memset(&ctx, 0, sizeof(ctx));
    ctx.root = full;
    ctx.pattern = pattern ? pattern : "";
    ctx.pat_len = strlen(ctx.pattern);
    ctx.glob = glob;
    ctx.ignore_case = ignore_case;
    ctx.literal = literal || is_literal_pattern(ctx.pattern);
    ctx.context_lines = context_lines;
    ctx.limit = limit == 0 ? PM_GREP_DEFAULT_LIMIT : limit;
    ctx.allow_metal = allow_metal;
    ctx.signal = signal;
    pm_buf_init(&ctx.out, 4096);

    if (ctx.literal) {
        if (ctx.ignore_case) {
            ctx.pat_lower = (char *)malloc(ctx.pat_len + 1);
            pm_neon_to_lower((uint8_t *)ctx.pat_lower, (const uint8_t *)ctx.pattern, ctx.pat_len);
            ctx.pat_lower[ctx.pat_len] = '\0';
        }
    } else {
        int rflags = REG_EXTENDED | REG_NOSUB | (ignore_case ? REG_ICASE : 0);
        if (regcomp(&ctx.preg, ctx.pattern, rflags) != 0) {
            pm_buf_free(&ctx.out);
            return pm_tool_result_err("Invalid regex pattern");
        }
        ctx.has_regex = true;
    }

    if (S_ISDIR(st.st_mode)) {
        walk_grep(&ctx, "");
    } else {
        const char *base = strrchr(full, '/');
        grep_file(&ctx, full, base ? base + 1 : full);
    }

    if (ctx.has_regex) regfree(&ctx.preg);
    free(ctx.pat_lower);

    if (pm_is_aborted(signal)) {
        pm_buf_free(&ctx.out);
        return pm_tool_result_err("Operation aborted");
    }
    if (ctx.match_count == 0) {
        pm_buf_free(&ctx.out);
        return pm_tool_result_ok("No matches found", 16);
    }

    pm_trunc_result_t tr = pm_truncate_head(ctx.out.data, ctx.out.len, SIZE_MAX, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(&ctx.out);
    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 256);
    pm_buf_append(&fin, tr.content, tr.content_len);
    if (ctx.limit_hit || tr.truncated || ctx.lines_truncated) {
        pm_buf_append_cstr(&fin, "\n\n[");
        bool sep = false;
        if (ctx.limit_hit) {
            char note[160];
            snprintf(note, sizeof(note), "%zu matches limit reached. Use limit=%zu for more, or refine pattern", ctx.limit, ctx.limit * 2);
            pm_buf_append_cstr(&fin, note);
            sep = true;
        }
        if (tr.truncated) {
            if (sep) pm_buf_append_cstr(&fin, ". ");
            char sz[32];
            pm_format_size(PM_DEFAULT_MAX_BYTES, sz, sizeof(sz));
            pm_buf_append_cstr(&fin, sz);
            pm_buf_append_cstr(&fin, " limit reached");
            sep = true;
        }
        if (ctx.lines_truncated) {
            if (sep) pm_buf_append_cstr(&fin, ". ");
            char note[128];
            snprintf(note, sizeof(note), "Some lines truncated to %d chars. Use read tool to see full lines", PM_GREP_MAX_LINE_CHARS);
            pm_buf_append_cstr(&fin, note);
        }
        pm_buf_append_char(&fin, ']');
    }
    pm_trunc_free(&tr);
    pm_tool_result_t res = pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return res;
}

pm_tool_result_t pm_exec_bash(const char *cwd, const char *command, double timeout_sec, const pm_bash_opts_t *opts, pm_abort_signal_t *signal) {
    if (pm_is_aborted(signal)) return pm_tool_result_err("Command aborted");
    const char *work_dir = (cwd && cwd[0]) ? cwd : ".";
    struct stat st;
    if (stat(work_dir, &st) != 0 || !S_ISDIR(st.st_mode)) {
        char msg[1024];
        snprintf(msg, sizeof(msg), "Working directory does not exist: %s", work_dir);
        return pm_tool_result_err(msg);
    }

    const char *shell = (opts && opts->shell_path && opts->shell_path[0]) ? opts->shell_path : "/bin/sh";
    if (access(shell, X_OK) != 0) {
        char msg[512];
        snprintf(msg, sizeof(msg), "ENOENT: shell not found: %s", shell);
        return pm_tool_result_err(msg);
    }

    pm_buf_t full_cmd;
    pm_buf_init(&full_cmd, strlen(command) + 128);
    if (opts && opts->command_prefix && opts->command_prefix[0]) {
        pm_buf_append_cstr(&full_cmd, opts->command_prefix);
        pm_buf_append_char(&full_cmd, '\n');
    }
    pm_buf_append_cstr(&full_cmd, command);

    int pipefd[2];
    if (pipe(pipefd) != 0) {
        pm_buf_free(&full_cmd);
        return pm_tool_result_err("Failed to create pipe");
    }

    pid_t pid = fork();
    if (pid < 0) {
        close(pipefd[0]);
        close(pipefd[1]);
        pm_buf_free(&full_cmd);
        return pm_tool_result_err("fork failed");
    }
    if (pid == 0) {
        setpgid(0, 0);
        if (chdir(work_dir) != 0) _exit(127);
        dup2(pipefd[1], STDOUT_FILENO);
        dup2(pipefd[1], STDERR_FILENO);
        close(pipefd[0]);
        close(pipefd[1]);
        int devnull = open("/dev/null", O_RDONLY);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            close(devnull);
        }
        execl(shell, shell, "-c", full_cmd.data, (char *)NULL);
        _exit(127);
    }

    close(pipefd[1]);
    pm_buf_free(&full_cmd);
    fcntl(pipefd[0], F_SETFL, O_NONBLOCK);

    pm_buf_t out;
    pm_buf_init(&out, 4096);
    uint64_t start_ticks = pm_cntvct();
    bool timed_out = false;
    bool aborted = false;

    char chunk[4096];
    for (;;) {
        if (pm_is_aborted(signal)) {
            aborted = true;
            kill(-pid, SIGTERM);
            usleep(20000);
            kill(-pid, SIGKILL);
            break;
        }
        if (timeout_sec > 0.0) {
            double elapsed = pm_ticks_to_ms(pm_cntvct() - start_ticks) / 1000.0;
            if (elapsed >= timeout_sec) {
                timed_out = true;
                kill(-pid, SIGTERM);
                usleep(20000);
                kill(-pid, SIGKILL);
                break;
            }
        }
        struct pollfd pfd = { pipefd[0], POLLIN | POLLHUP, 0 };
        int pr = poll(&pfd, 1, 20);
        if (pr > 0) {
            ssize_t n = read(pipefd[0], chunk, sizeof(chunk));
            if (n > 0) {
                pm_buf_append(&out, chunk, (size_t)n);
            } else if (n == 0) {
                break;
            } else if (errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR) {
                break;
            }
        }
    }
    close(pipefd[0]);

    int status = 0;
    waitpid(pid, &status, 0);
    int exit_code = 0;
    if (WIFEXITED(status)) exit_code = WEXITSTATUS(status);
    else if (WIFSIGNALED(status)) exit_code = 128 + WTERMSIG(status);

    pm_trunc_result_t tr = pm_truncate_tail(out.data, out.len, PM_DEFAULT_MAX_LINES, PM_DEFAULT_MAX_BYTES);
    pm_buf_free(&out);

    pm_buf_t fin;
    pm_buf_init(&fin, tr.content_len + 256);
    if (tr.content_len > 0) {
        pm_buf_append(&fin, tr.content, tr.content_len);
    } else if (!timed_out && !aborted && exit_code == 0) {
        pm_buf_append_cstr(&fin, "(no output)");
    }

    if (timed_out) {
        char note[128];
        snprintf(note, sizeof(note), "\n\nCommand timed out after %.2f seconds", timeout_sec);
        pm_buf_append_cstr(&fin, note);
        pm_trunc_free(&tr);
        pm_tool_result_t r = pm_tool_result_err(fin.data);
        pm_buf_free(&fin);
        return r;
    }
    if (aborted) {
        pm_buf_append_cstr(&fin, "\n\nCommand aborted");
        pm_trunc_free(&tr);
        pm_tool_result_t r = pm_tool_result_err(fin.data);
        pm_buf_free(&fin);
        return r;
    }
    if (exit_code != 0) {
        char note[128];
        snprintf(note, sizeof(note), "\n\nCommand exited with code %d", exit_code);
        pm_buf_append_cstr(&fin, note);
        pm_trunc_free(&tr);
        pm_tool_result_t r = pm_tool_result_err(fin.data);
        pm_buf_free(&fin);
        return r;
    }

    pm_trunc_free(&tr);
    pm_tool_result_t r = pm_tool_result_ok(fin.data, fin.len);
    pm_buf_free(&fin);
    return r;
}

static pm_tool_result_t tool_read_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t path = {0};
    if (!pm_json_get_str(args, "path", &path)) return pm_tool_result_err("Missing required parameter: path");
    char *pstr = strndup(path.ptr, path.len);
    double off = 0, lim = 0;
    bool has_off = pm_json_get_num(args, "offset", &off);
    bool has_lim = pm_json_get_num(args, "limit", &lim);
    pm_tool_result_t r = pm_exec_read(cwd, pstr, (int64_t)off, (int64_t)lim, has_off, has_lim, sig);
    free(pstr);
    return r;
}

static pm_tool_result_t tool_write_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t path = {0}, content = {0};
    if (!pm_json_get_str(args, "path", &path)) return pm_tool_result_err("Missing required parameter: path");
    if (!pm_json_get_str(args, "content", &content)) return pm_tool_result_err("Missing required parameter: content");
    char *pstr = strndup(path.ptr, path.len);
    pm_tool_result_t r = pm_exec_write(cwd, pstr, content.ptr, content.len, sig);
    free(pstr);
    return r;
}

static pm_json_val_t *tool_edit_prepare_args(pm_arena_t *arena, pm_json_val_t *args) {
    if (!args || args->type != PM_JSON_OBJECT) return args;
    pm_json_val_t *old_v = pm_json_obj_get(args, "oldText");
    pm_json_val_t *new_v = pm_json_obj_get(args, "newText");
    if (!old_v || !new_v || old_v->type != PM_JSON_STRING || new_v->type != PM_JSON_STRING) return args;

    pm_json_val_t *edits_v = pm_json_obj_get(args, "edits");
    size_t existing = (edits_v && edits_v->type == PM_JSON_ARRAY) ? edits_v->v.arr.count : 0;

    pm_json_val_t *item = (pm_json_val_t *)pm_arena_alloc(arena, sizeof(pm_json_val_t), 8);
    memset(item, 0, sizeof(*item));
    item->type = PM_JSON_OBJECT;
    item->v.obj.entries = (pm_json_kv_t *)pm_arena_alloc(arena, 2 * sizeof(pm_json_kv_t), 8);
    item->v.obj.count = 2;
    item->v.obj.cap = 2;
    item->v.obj.entries[0].key = (pm_str_t){ "oldText", 7 };
    item->v.obj.entries[0].val = old_v;
    item->v.obj.entries[1].key = (pm_str_t){ "newText", 7 };
    item->v.obj.entries[1].val = new_v;

    pm_json_val_t *new_arr = (pm_json_val_t *)pm_arena_alloc(arena, sizeof(pm_json_val_t), 8);
    memset(new_arr, 0, sizeof(*new_arr));
    new_arr->type = PM_JSON_ARRAY;
    new_arr->v.arr.items = (pm_json_val_t **)pm_arena_alloc(arena, (existing + 1) * sizeof(pm_json_val_t *), 8);
    for (size_t i = 0; i < existing; i++) new_arr->v.arr.items[i] = edits_v->v.arr.items[i];
    new_arr->v.arr.items[existing] = item;
    new_arr->v.arr.count = existing + 1;
    new_arr->v.arr.cap = existing + 1;

    pm_json_val_t *out = (pm_json_val_t *)pm_arena_alloc(arena, sizeof(pm_json_val_t), 8);
    memset(out, 0, sizeof(*out));
    out->type = PM_JSON_OBJECT;
    out->v.obj.entries = (pm_json_kv_t *)pm_arena_alloc(arena, (args->v.obj.count + 1) * sizeof(pm_json_kv_t), 8);
    size_t c = 0;
    bool set_edits = false;
    for (size_t i = 0; i < args->v.obj.count; i++) {
        pm_str_t k = args->v.obj.entries[i].key;
        if ((k.len == 7 && memcmp(k.ptr, "oldText", 7) == 0) || (k.len == 7 && memcmp(k.ptr, "newText", 7) == 0)) continue;
        if (k.len == 5 && memcmp(k.ptr, "edits", 5) == 0) {
            out->v.obj.entries[c].key = k;
            out->v.obj.entries[c].val = new_arr;
            set_edits = true;
        } else {
            out->v.obj.entries[c] = args->v.obj.entries[i];
        }
        c++;
    }
    if (!set_edits) {
        out->v.obj.entries[c].key = (pm_str_t){ "edits", 5 };
        out->v.obj.entries[c].val = new_arr;
        c++;
    }
    out->v.obj.count = c;
    out->v.obj.cap = args->v.obj.count + 1;
    return out;
}

static pm_tool_result_t tool_edit_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t path = {0};
    if (!pm_json_get_str(args, "path", &path)) return pm_tool_result_err("Missing required parameter: path");
    pm_json_val_t *edits_v = pm_json_obj_get(args, "edits");
    if (!edits_v || edits_v->type != PM_JSON_ARRAY || edits_v->v.arr.count == 0) {
        return pm_tool_result_err("Edit tool input is invalid. edits must contain at least one replacement.");
    }
    size_t n = edits_v->v.arr.count;
    pm_edit_op_t *ops = (pm_edit_op_t *)calloc(n, sizeof(pm_edit_op_t));
    for (size_t i = 0; i < n; i++) {
        pm_json_val_t *it = edits_v->v.arr.items[i];
        if (!pm_json_get_str(it, "oldText", &ops[i].old_text) || !pm_json_get_str(it, "newText", &ops[i].new_text)) {
            free(ops);
            return pm_tool_result_err("Edit item missing oldText or newText");
        }
    }
    char *pstr = strndup(path.ptr, path.len);
    pm_tool_result_t r = pm_exec_edit(cwd, pstr, ops, n, sig);
    free(pstr);
    free(ops);
    return r;
}

static pm_tool_result_t tool_ls_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t path = { ".", 1 };
    pm_json_get_str(args, "path", &path);
    double lim = PM_LS_DEFAULT_LIMIT;
    pm_json_get_num(args, "limit", &lim);
    char *pstr = strndup(path.ptr, path.len);
    pm_tool_result_t r = pm_exec_ls(cwd, pstr, lim > 0 ? (size_t)lim : 1u, sig);
    free(pstr);
    return r;
}

static pm_tool_result_t tool_find_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t pat = {0};
    if (!pm_json_get_str(args, "pattern", &pat)) return pm_tool_result_err("Missing required parameter: pattern");
    pm_str_t path = { ".", 1 };
    pm_json_get_str(args, "path", &path);
    double lim = PM_FIND_DEFAULT_LIMIT;
    pm_json_get_num(args, "limit", &lim);
    char *pat_s = strndup(pat.ptr, pat.len);
    char *path_s = strndup(path.ptr, path.len);
    pm_tool_result_t r = pm_exec_find(cwd, pat_s, path_s, lim > 0 ? (size_t)lim : 1u, sig);
    free(pat_s);
    free(path_s);
    return r;
}

static pm_tool_result_t tool_grep_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t pat = {0};
    if (!pm_json_get_str(args, "pattern", &pat)) return pm_tool_result_err("Missing required parameter: pattern");
    pm_str_t path = { ".", 1 };
    pm_json_get_str(args, "path", &path);
    pm_str_t glob = { NULL, 0 };
    pm_json_get_str(args, "glob", &glob);
    bool ci = false, lit = false;
    pm_json_get_bool(args, "ignoreCase", &ci);
    pm_json_get_bool(args, "literal", &lit);
    double ctx_l = 0, lim = PM_GREP_DEFAULT_LIMIT;
    pm_json_get_num(args, "context", &ctx_l);
    pm_json_get_num(args, "limit", &lim);
    char *pat_s = strndup(pat.ptr, pat.len);
    char *path_s = strndup(path.ptr, path.len);
    char *glob_s = glob.ptr ? strndup(glob.ptr, glob.len) : NULL;
    pm_tool_result_t r = pm_exec_grep(cwd, pat_s, path_s, glob_s, ci, lit, ctx_l > 0 ? (size_t)ctx_l : 0u, lim > 0 ? (size_t)lim : 1u, true, sig);
    free(pat_s);
    free(path_s);
    free(glob_s);
    return r;
}

static pm_tool_result_t tool_bash_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)on_upd; (void)uctx;
    pm_str_t cmd = {0};
    if (!pm_json_get_str(args, "command", &cmd)) return pm_tool_result_err("Missing required parameter: command");
    double timeout = 0.0;
    pm_json_get_num(args, "timeout", &timeout);
    char *cmd_s = strndup(cmd.ptr, cmd.len);
    pm_tool_result_t r = pm_exec_bash(cwd, cmd_s, timeout, (const pm_bash_opts_t *)ud, sig);
    free(cmd_s);
    return r;
}

void pm_tool_registry_init(pm_tool_registry_t *reg) {
    memset(reg, 0, sizeof(*reg));
    size_t cap = 128;
    reg->table.slots = (pm_tool_slot_t *)calloc(cap, sizeof(pm_tool_slot_t));
    reg->table.mask = cap - 1;
    reg->table.count = 0;
}

void pm_tool_registry_destroy(pm_tool_registry_t *reg) {
    free(reg->table.slots);
    memset(reg, 0, sizeof(*reg));
}

int pm_tool_registry_add(pm_tool_registry_t *reg, pm_tool_def_t def) {
    if (reg->count >= PM_MAX_TOOLS) return -1;
    uint32_t tidx = (uint32_t)reg->count;
    reg->tools[tidx] = def;
    reg->count++;

    size_t nlen = strlen(def.name);
    uint64_t h = pm_fnv1a64(def.name, nlen);
    if (h == 0) h = 1;
    uint64_t idx = h & reg->table.mask;
    for (;;) {
        pm_tool_slot_t *s = &reg->table.slots[idx];
        if (s->hash == 0) {
            s->hash = h;
            s->name = def.name;
            s->name_len = (uint32_t)nlen;
            s->tool_index = tidx;
            reg->table.count++;
            break;
        }
        idx = (idx + 1) & reg->table.mask;
    }
    return (int)tidx;
}

const pm_tool_def_t *pm_tool_registry_find(const pm_tool_registry_t *reg, const char *name, size_t len) {
    uint64_t h = pm_fnv1a64(name, len);
    int32_t idx = pm_tool_dispatch_asm(&reg->table, h, name, (uint32_t)len);
    if (idx < 0 || (size_t)idx >= reg->count) return NULL;
    return &reg->tools[idx];
}

void pm_register_builtin_tools(pm_tool_registry_t *reg) {
    pm_tool_def_t t_read = { "read", "read", "Read file contents", PM_TOOL_EXEC_PARALLEL, { "path" }, 1, NULL, tool_read_exec, NULL };
    pm_tool_def_t t_write = { "write", "write", "Create or overwrite files", PM_TOOL_EXEC_SEQUENTIAL, { "path", "content" }, 2, NULL, tool_write_exec, NULL };
    pm_tool_def_t t_edit = { "edit", "edit", "Make precise file edits", PM_TOOL_EXEC_SEQUENTIAL, { "path", "edits" }, 2, tool_edit_prepare_args, tool_edit_exec, NULL };
    pm_tool_def_t t_ls = { "ls", "ls", "List directory contents", PM_TOOL_EXEC_PARALLEL, {0}, 0, NULL, tool_ls_exec, NULL };
    pm_tool_def_t t_find = { "find", "find", "Find files by glob pattern", PM_TOOL_EXEC_PARALLEL, { "pattern" }, 1, NULL, tool_find_exec, NULL };
    pm_tool_def_t t_grep = { "grep", "grep", "Search file contents for patterns", PM_TOOL_EXEC_PARALLEL, { "pattern" }, 1, NULL, tool_grep_exec, NULL };
    pm_tool_def_t t_bash = { "bash", "bash", "Execute shell command", PM_TOOL_EXEC_SEQUENTIAL, { "command" }, 1, NULL, tool_bash_exec, NULL };
    pm_tool_registry_add(reg, t_read);
    pm_tool_registry_add(reg, t_write);
    pm_tool_registry_add(reg, t_edit);
    pm_tool_registry_add(reg, t_ls);
    pm_tool_registry_add(reg, t_find);
    pm_tool_registry_add(reg, t_grep);
    pm_tool_registry_add(reg, t_bash);
}
