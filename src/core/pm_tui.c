#include "pi_metal.h"
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/event.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>

#define PM_BG_CANVAS 0x0017181Au
#define PM_BG_CARD   0x001E2023u
#define PM_FG_BORDER 0x0030333Au
#define PM_FG_HIGH   0x00F2F3F5u
#define PM_FG_MID    0x00B6BAC1u
#define PM_FG_LOW    0x008B9099u
#define PM_FG_ACCENT 0x00FF8A3Du
#define PM_FG_OK     0x0022C55Eu
#define PM_FG_WARN   0x00F59E0Bu
#define PM_FG_ERR    0x00EF4444u

static volatile sig_atomic_t g_winch = 0;

static void on_sigwinch(int sig) {
    (void)sig;
    g_winch = 1;
}

static size_t decode_utf8_cp(const char *s, size_t len, uint32_t *cp) {
    if (len == 0) return 0;
    unsigned char c0 = (unsigned char)s[0];
    if (c0 < 0x80u) {
        *cp = c0;
        return 1;
    }
    if ((c0 & 0xE0u) == 0xC0u && len >= 2) {
        *cp = ((uint32_t)(c0 & 0x1Fu) << 6) | ((uint32_t)((unsigned char)s[1] & 0x3Fu));
        return 2;
    }
    if ((c0 & 0xF0u) == 0xE0u && len >= 3) {
        *cp = ((uint32_t)(c0 & 0x0Fu) << 12) | ((uint32_t)((unsigned char)s[1] & 0x3Fu) << 6) | ((uint32_t)((unsigned char)s[2] & 0x3Fu));
        return 3;
    }
    if ((c0 & 0xF8u) == 0xF0u && len >= 4) {
        *cp = ((uint32_t)(c0 & 0x07u) << 18) | ((uint32_t)((unsigned char)s[1] & 0x3Fu) << 12) | ((uint32_t)((unsigned char)s[2] & 0x3Fu) << 6) | ((uint32_t)((unsigned char)s[3] & 0x3Fu));
        return 4;
    }
    *cp = c0;
    return 1;
}

static void append_utf8_cp(pm_buf_t *b, uint32_t cp) {
    char tmp[4];
    if (cp < 0x80u) {
        pm_buf_append_char(b, (char)cp);
    } else if (cp < 0x800u) {
        tmp[0] = (char)(0xC0u | (cp >> 6));
        tmp[1] = (char)(0x80u | (cp & 0x3Fu));
        pm_buf_append(b, tmp, 2);
    } else if (cp < 0x10000u) {
        tmp[0] = (char)(0xE0u | (cp >> 12));
        tmp[1] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
        tmp[2] = (char)(0x80u | (cp & 0x3Fu));
        pm_buf_append(b, tmp, 3);
    } else {
        tmp[0] = (char)(0xF0u | (cp >> 18));
        tmp[1] = (char)(0x80u | ((cp >> 12) & 0x3Fu));
        tmp[2] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
        tmp[3] = (char)(0x80u | (cp & 0x3Fu));
        pm_buf_append(b, tmp, 4);
    }
}

static void append_u32_fast(pm_buf_t *b, uint32_t v) {
    char tmp[16];
    size_t n = pm_u32_to_ascii_asm(tmp, v);
    pm_buf_append(b, tmp, n);
}

int pm_tui_screen_init(pm_tui_screen_t *s, uint32_t cols, uint32_t rows) {
    memset(s, 0, sizeof(*s));
    if (cols < 10) cols = 80;
    if (rows < 5) rows = 24;
    s->cols = cols;
    s->rows = rows;
    size_t n = (size_t)cols * (size_t)rows;
    void *fmem = NULL, *bmem = NULL;
    if (posix_memalign(&fmem, 64, n * sizeof(pm_cell_t)) != 0) return -1;
    if (posix_memalign(&bmem, 64, n * sizeof(pm_cell_t)) != 0) {
        free(fmem);
        return -1;
    }
    s->front = (pm_cell_t *)fmem;
    s->back = (pm_cell_t *)bmem;
    s->dirty_idx = (uint32_t *)malloc(n * sizeof(uint32_t));
    pm_buf_init(&s->out_buf, n * 8);
    memset(s->front, 0xFF, n * sizeof(pm_cell_t));
    pm_tui_clear(s, PM_BG_CANVAS);
    s->first_frame = true;
    return 0;
}

void pm_tui_screen_resize(pm_tui_screen_t *s, uint32_t cols, uint32_t rows) {
    if (cols == s->cols && rows == s->rows) return;
    pm_tui_screen_destroy(s);
    pm_tui_screen_init(s, cols, rows);
}

void pm_tui_screen_destroy(pm_tui_screen_t *s) {
    free(s->front);
    free(s->back);
    free(s->dirty_idx);
    pm_buf_free(&s->out_buf);
    memset(s, 0, sizeof(*s));
}

void pm_tui_clear(pm_tui_screen_t *s, uint32_t bg) {
    size_t n = (size_t)s->cols * (size_t)s->rows;
    pm_cell_t blank = { ' ', PM_FG_HIGH, bg, 0, 1 };
    for (size_t i = 0; i < n; i++) s->back[i] = blank;
}

void pm_tui_put_cell(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t ch, uint32_t fg, uint32_t bg, uint16_t attrs) {
    if (x >= s->cols || y >= s->rows) return;
    pm_cell_t *c = &s->back[(size_t)y * s->cols + x];
    c->ch = ch;
    c->fg = fg;
    c->bg = bg;
    c->attrs = attrs;
    c->width = 1;
}

void pm_tui_draw_text(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t max_w, const char *utf8, size_t len, uint32_t fg, uint32_t bg, uint16_t attrs) {
    if (y >= s->rows || x >= s->cols || !utf8) return;
    uint32_t cx = x;
    uint32_t limit = x + max_w;
    if (limit > s->cols) limit = s->cols;
    size_t pos = 0;
    while (pos < len && cx < limit) {
        uint32_t cp = 0;
        size_t adv = decode_utf8_cp(utf8 + pos, len - pos, &cp);
        if (adv == 0) break;
        pos += adv;
        if (cp == '\n' || cp == '\r') break;
        if (cp == '\t') cp = ' ';
        pm_tui_put_cell(s, cx++, y, cp, fg, bg, attrs);
    }
}

void pm_tui_draw_box(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t h, uint32_t border_fg, uint32_t bg, const char *title) {
    if (w < 2 || h < 2) return;
    for (uint32_t row = y; row < y + h && row < s->rows; row++) {
        for (uint32_t col = x; col < x + w && col < s->cols; col++) {
            uint32_t ch = ' ';
            uint32_t fg = PM_FG_HIGH;
            if (row == y && col == x) { ch = 0x250Cu; fg = border_fg; }
            else if (row == y && col == x + w - 1) { ch = 0x2510u; fg = border_fg; }
            else if (row == y + h - 1 && col == x) { ch = 0x2514u; fg = border_fg; }
            else if (row == y + h - 1 && col == x + w - 1) { ch = 0x2518u; fg = border_fg; }
            else if (row == y || row == y + h - 1) { ch = 0x2500u; fg = border_fg; }
            else if (col == x || col == x + w - 1) { ch = 0x2502u; fg = border_fg; }
            pm_tui_put_cell(s, col, row, ch, fg, bg, 0);
        }
    }
    if (title && title[0] && w > 4) {
        pm_tui_put_cell(s, x + 2, y, ' ', PM_FG_LOW, bg, 0);
        size_t tlen = strlen(title);
        if (tlen > w - 6) tlen = w - 6;
        pm_tui_draw_text(s, x + 3, y, (uint32_t)tlen, title, tlen, PM_FG_LOW, bg, PM_ATTR_BOLD);
        pm_tui_put_cell(s, x + 3 + (uint32_t)tlen, y, ' ', PM_FG_LOW, bg, 0);
    }
}

static void emit_sgr_delta(pm_buf_t *b, uint32_t fg, uint32_t bg, uint16_t attrs, uint32_t *cur_fg, uint32_t *cur_bg, uint16_t *cur_attrs) {
    if (fg == *cur_fg && bg == *cur_bg && attrs == *cur_attrs) return;
    if (attrs != *cur_attrs) {
        pm_buf_append(b, "\x1b[0", 3);
        if (attrs & PM_ATTR_BOLD) pm_buf_append(b, ";1", 2);
        if (attrs & PM_ATTR_DIM) pm_buf_append(b, ";2", 2);
        if (attrs & PM_ATTR_ITALIC) pm_buf_append(b, ";3", 2);
        if (attrs & PM_ATTR_UNDERLINE) pm_buf_append(b, ";4", 2);
        if (attrs & PM_ATTR_REVERSE) pm_buf_append(b, ";7", 2);
        pm_buf_append_char(b, 'm');
        *cur_fg = 0xFEFFFFFFu;
        *cur_bg = 0xFEFFFFFFu;
        *cur_attrs = attrs;
    }
    if (fg != *cur_fg) {
        if (fg == PM_COLOR_DEFAULT) {
            pm_buf_append(b, "\x1b[39m", 5);
        } else {
            pm_buf_append(b, "\x1b[38;2;", 7);
            append_u32_fast(b, (fg >> 16) & 0xFFu);
            pm_buf_append_char(b, ';');
            append_u32_fast(b, (fg >> 8) & 0xFFu);
            pm_buf_append_char(b, ';');
            append_u32_fast(b, fg & 0xFFu);
            pm_buf_append_char(b, 'm');
        }
        *cur_fg = fg;
    }
    if (bg != *cur_bg) {
        if (bg == PM_COLOR_DEFAULT) {
            pm_buf_append(b, "\x1b[49m", 5);
        } else {
            pm_buf_append(b, "\x1b[48;2;", 7);
            append_u32_fast(b, (bg >> 16) & 0xFFu);
            pm_buf_append_char(b, ';');
            append_u32_fast(b, (bg >> 8) & 0xFFu);
            pm_buf_append_char(b, ';');
            append_u32_fast(b, bg & 0xFFu);
            pm_buf_append_char(b, 'm');
        }
        *cur_bg = bg;
    }
}

size_t pm_tui_diff_and_emit(pm_tui_screen_t *s) {
    size_t total = (size_t)s->cols * (size_t)s->rows;
    uint64_t t0 = pm_cntvct();
    size_t dirty = pm_neon_cell_diff(s->front, s->back, total, s->dirty_idx, total);
    uint64_t t1 = pm_cntvct();
    s->last_diff_ticks = t1 - t0;
    s->last_dirty_cells = dirty;

    pm_buf_clear(&s->out_buf);
    if (dirty == 0 && !s->first_frame) {
        s->last_emit_ticks = 0;
        s->last_bytes_written = 0;
        s->frames_rendered++;
        return 0;
    }

    uint64_t e0 = pm_cntvct();
    pm_buf_append(&s->out_buf, "\x1b[?2026h", 8);
    if (s->first_frame) {
        pm_buf_append(&s->out_buf, "\x1b[H", 3);
        s->first_frame = false;
    }

    uint32_t cur_fg = 0xFEFFFFFFu;
    uint32_t cur_bg = 0xFEFFFFFFu;
    uint16_t cur_attrs = 0xFFFFu;
    uint32_t cursor_x = UINT32_MAX;
    uint32_t cursor_y = UINT32_MAX;

    for (size_t i = 0; i < dirty; i++) {
        uint32_t idx = s->dirty_idx[i];
        uint32_t y = idx / s->cols;
        uint32_t x = idx % s->cols;
        pm_cell_t c = s->back[idx];
        s->front[idx] = c;

        if (y != cursor_y || x != cursor_x) {
            pm_buf_append(&s->out_buf, "\x1b[", 2);
            append_u32_fast(&s->out_buf, y + 1);
            pm_buf_append_char(&s->out_buf, ';');
            append_u32_fast(&s->out_buf, x + 1);
            pm_buf_append_char(&s->out_buf, 'H');
            cursor_x = x;
            cursor_y = y;
        }
        emit_sgr_delta(&s->out_buf, c.fg, c.bg, c.attrs, &cur_fg, &cur_bg, &cur_attrs);
        append_utf8_cp(&s->out_buf, c.ch ? c.ch : ' ');
        cursor_x++;
    }

    pm_buf_append(&s->out_buf, "\x1b[0m\x1b[?2026l", 12);
    uint64_t e1 = pm_cntvct();
    s->last_emit_ticks = e1 - e0;
    s->last_bytes_written = s->out_buf.len;
    s->frames_rendered++;
    return s->out_buf.len;
}

static pm_message_t tui_mock_stream(
    const pm_message_t *msgs,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *, size_t, void *),
    void *dctx,
    void *ctx)
{
    (void)sig;
    (void)ctx;
    const char *last = (msg_count > 0 && msgs[msg_count - 1].text) ? msgs[msg_count - 1].text : "";
    char reply[512];
    snprintf(reply, sizeof(reply), "pi-metal processed prompt (%zu chars): %.*s", strlen(last), 120, last);
    if (on_delta) on_delta(reply, strlen(reply), dctx);
    return pm_msg_assistant(reply, PM_STOP_STOP);
}

typedef struct {
    char *lines[512];
    uint32_t colors[512];
    size_t count;
    size_t scroll;
    char input[512];
    size_t input_len;
    uint32_t sub_total;
    uint32_t sub_done;
    double last_batch_ms;
    pm_metal_info_t metal;
} tui_app_state_t;

static void tui_log(tui_app_state_t *st, uint32_t color, const char *line) {
    if (st->count == 512) {
        free(st->lines[0]);
        memmove(&st->lines[0], &st->lines[1], 511 * sizeof(char *));
        memmove(&st->colors[0], &st->colors[1], 511 * sizeof(uint32_t));
        st->count = 511;
    }
    st->lines[st->count] = strdup(line);
    st->colors[st->count] = color;
    st->count++;
}

static void render_tui_layout(pm_tui_screen_t *scr, const tui_app_state_t *st) {
    pm_tui_clear(scr, PM_BG_CANVAS);
    uint32_t w = scr->cols;
    uint32_t h = scr->rows;

    for (uint32_t x = 0; x < w; x++) pm_tui_put_cell(scr, x, 0, ' ', PM_FG_HIGH, PM_BG_CARD, 0);
    const char *brand = " PI-METAL ";
    pm_tui_draw_text(scr, 1, 0, 12, brand, strlen(brand), PM_BG_CANVAS, PM_FG_ACCENT, PM_ATTR_BOLD);
    char hdr[256];
    snprintf(hdr, sizeof(hdr), " ARM64 ASM + %s (%s)  |  DIFF: %.1fus  |  FRAMES: %llu",
        st->metal.metal4_active ? "METAL 4" : (st->metal.available ? "METAL 3" : "CPU"),
        st->metal.available ? st->metal.device_name : "NEON",
        pm_ticks_to_ns(scr->last_diff_ticks) / 1000.0,
        (unsigned long long)scr->frames_rendered);
    pm_tui_draw_text(scr, 13, 0, w > 14 ? w - 14 : 0, hdr, strlen(hdr), PM_FG_MID, PM_BG_CARD, 0);

    uint32_t body_h = h > 6 ? h - 5 : 2;
    uint32_t side_w = w >= 90 ? 30 : 0;
    uint32_t main_w = side_w > 0 ? (w - side_w - 1) : w;

    pm_tui_draw_box(scr, 0, 1, main_w, body_h, PM_FG_BORDER, PM_BG_CARD, "TRANSCRIPT");
    uint32_t inner_h = body_h > 2 ? body_h - 2 : 0;
    uint32_t inner_w = main_w > 4 ? main_w - 4 : 0;
    size_t start_i = 0;
    if (st->count > inner_h) {
        size_t max_start = st->count - inner_h;
        start_i = st->scroll < max_start ? (max_start - st->scroll) : 0;
    }
    for (uint32_t r = 0; r < inner_h && (start_i + r) < st->count; r++) {
        const char *ln = st->lines[start_i + r];
        pm_tui_draw_text(scr, 2, 2 + r, inner_w, ln, strlen(ln), st->colors[start_i + r], PM_BG_CARD, 0);
    }

    if (side_w > 0) {
        pm_tui_draw_box(scr, main_w + 1, 1, side_w, body_h, PM_FG_BORDER, PM_BG_CARD, "SUBAGENTS");
        char sb[128];
        snprintf(sb, sizeof(sb), "Completed: %u / %u", st->sub_done, st->sub_total);
        pm_tui_draw_text(scr, main_w + 3, 3, side_w - 4, sb, strlen(sb), PM_FG_OK, PM_BG_CARD, PM_ATTR_BOLD);
        snprintf(sb, sizeof(sb), "Last batch: %.2f ms", st->last_batch_ms);
        pm_tui_draw_text(scr, main_w + 3, 5, side_w - 4, sb, strlen(sb), PM_FG_MID, PM_BG_CARD, 0);
        pm_tui_draw_text(scr, main_w + 3, 7, side_w - 4, "Commands:", 9, PM_FG_LOW, PM_BG_CARD, PM_ATTR_BOLD);
        pm_tui_draw_text(scr, main_w + 3, 8, side_w - 4, " /subagents 64", 14, PM_FG_MID, PM_BG_CARD, 0);
        pm_tui_draw_text(scr, main_w + 3, 9, side_w - 4, " /ls  /read <f>", 15, PM_FG_MID, PM_BG_CARD, 0);
        pm_tui_draw_text(scr, main_w + 3, 10, side_w - 4, " /grep <pat>", 12, PM_FG_MID, PM_BG_CARD, 0);
        pm_tui_draw_text(scr, main_w + 3, 11, side_w - 4, " /quit or Ctrl-C", 16, PM_FG_LOW, PM_BG_CARD, 0);
    }

    uint32_t inp_y = 1 + body_h;
    pm_tui_draw_box(scr, 0, inp_y, w, 3, PM_FG_ACCENT, PM_BG_CARD, "PROMPT");
    pm_tui_draw_text(scr, 2, inp_y + 1, 2, "> ", 2, PM_FG_ACCENT, PM_BG_CARD, PM_ATTR_BOLD);
    pm_tui_draw_text(scr, 4, inp_y + 1, w > 6 ? w - 6 : 0, st->input, st->input_len, PM_FG_HIGH, PM_BG_CARD, 0);

    uint32_t foot_y = h - 1;
    for (uint32_t x = 0; x < w; x++) pm_tui_put_cell(scr, x, foot_y, ' ', PM_FG_LOW, PM_BG_CANVAS, 0);
    char foot[256];
    snprintf(foot, sizeof(foot), " Enter: send | /subagents N: fan-out | Esc/Ctrl-C: exit | Dirty: %zu cells (%zu B)",
        scr->last_dirty_cells, scr->last_bytes_written);
    pm_tui_draw_text(scr, 0, foot_y, w, foot, strlen(foot), PM_FG_LOW, PM_BG_CANVAS, 0);
}

static void write_all_fd(int fd, const char *buf, size_t len) {
    size_t off = 0;
    while (off < len) {
        ssize_t n = write(fd, buf + off, len - off);
        if (n < 0) {
            if (errno == EINTR) continue;
            break;
        }
        if (n == 0) break;
        off += (size_t)n;
    }
}

int pm_tui_run_interactive(const char *cwd, bool demo_subagents) {
    if (!isatty(STDIN_FILENO) || !isatty(STDOUT_FILENO)) {
        fprintf(stderr, "pi-metal tui requires an interactive TTY\n");
        return 1;
    }

    struct termios orig_term;
    if (tcgetattr(STDIN_FILENO, &orig_term) != 0) return 1;
    struct termios raw = orig_term;
    raw.c_lflag &= (tcflag_t)~(ECHO | ICANON | ISIG | IEXTEN);
    raw.c_iflag &= (tcflag_t)~(IXON | ICRNL);
    raw.c_cc[VMIN] = 0;
    raw.c_cc[VTIME] = 0;
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw);

    signal(SIGWINCH, on_sigwinch);

    struct winsize ws;
    uint32_t cols = 100, rows = 30;
    if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0) {
        cols = ws.ws_col;
        rows = ws.ws_row;
    }

    pm_tui_screen_t scr;
    pm_tui_screen_init(&scr, cols, rows);

    tui_app_state_t st;
    memset(&st, 0, sizeof(st));
    pm_metal_init(&st.metal);
    tui_log(&st, PM_FG_ACCENT, "Welcome to pi-metal native macOS ARM64 ASM + Metal TUI.");
    tui_log(&st, PM_FG_MID, "Type a prompt or /subagents 64, /ls, /grep <pat>, /read <path>, /quit.");

    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    if (demo_subagents && pool) {
        size_t n = 32;
        pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(pm_subagent_spec_t));
        pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(pm_subagent_result_t));
        for (size_t i = 0; i < n; i++) {
            specs[i].id = (uint32_t)i;
            specs[i].prompt = "demo subagent check";
            specs[i].cwd = cwd;
            specs[i].stream_fn = tui_mock_stream;
        }
        uint64_t t0 = pm_cntvct();
        pm_subagent_run_batch(pool, specs, n, n, NULL, res);
        uint64_t t1 = pm_cntvct();
        st.sub_total = (uint32_t)n;
        st.sub_done = (uint32_t)n;
        st.last_batch_ms = pm_ticks_to_ms(t1 - t0);
        char msg[160];
        snprintf(msg, sizeof(msg), "[subagents] %zu concurrent subagents finished in %.2f ms", n, st.last_batch_ms);
        tui_log(&st, PM_FG_OK, msg);
        pm_subagent_results_free(res, n);
        free(specs);
        free(res);
    }

    const char *enter_seq = "\x1b[?1049h\x1b[?25l\x1b[2J";
    write_all_fd(STDOUT_FILENO, enter_seq, strlen(enter_seq));

    int kq = kqueue();
    bool use_kq = false;
    if (kq >= 0) {
        struct kevent ev_set;
        EV_SET(&ev_set, STDIN_FILENO, EVFILT_READ, EV_ADD, 0, 0, NULL);
        if (kevent(kq, &ev_set, 1, NULL, 0, NULL) == 0) {
            use_kq = true;
        } else {
            close(kq);
            kq = -1;
        }
    }

    bool running = true;
    while (running) {
        if (g_winch) {
            g_winch = 0;
            if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0) {
                pm_tui_screen_resize(&scr, ws.ws_col, ws.ws_row);
            }
        }

        render_tui_layout(&scr, &st);
        size_t nbytes = pm_tui_diff_and_emit(&scr);
        if (nbytes > 0) {
            write_all_fd(STDOUT_FILENO, scr.out_buf.data, nbytes);
        }

        int nev = 0;
        if (use_kq) {
            struct kevent ev_out;
            struct timespec ts = { 0, 50000000 };
            nev = kevent(kq, NULL, 0, &ev_out, 1, &ts);
            if (nev < 0 || (nev > 0 && (ev_out.flags & EV_ERROR))) {
                use_kq = false;
                close(kq);
                kq = -1;
                nev = 0;
            }
        }
        if (!use_kq) {
            struct pollfd pfd = { STDIN_FILENO, POLLIN, 0 };
            nev = poll(&pfd, 1, 50);
        }
        if (nev > 0) {
            char buf[64];
            ssize_t nr = read(STDIN_FILENO, buf, sizeof(buf));
            for (ssize_t i = 0; i < nr; i++) {
                unsigned char c = (unsigned char)buf[i];
                if (c == 3 || c == 27) {
                    running = false;
                    break;
                } else if (c == 127 || c == 8) {
                    if (st.input_len > 0) st.input[--st.input_len] = '\0';
                } else if (c == '\r' || c == '\n') {
                    st.input[st.input_len] = '\0';
                    if (strcmp(st.input, "/quit") == 0 || strcmp(st.input, "/exit") == 0) {
                        running = false;
                    } else if (strncmp(st.input, "/subagents ", 11) == 0) {
                        size_t n = (size_t)atoi(st.input + 11);
                        if (n < 1) n = 1;
                        if (n > 2048) n = 2048;
                        pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(pm_subagent_spec_t));
                        pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(pm_subagent_result_t));
                        for (size_t k = 0; k < n; k++) {
                            specs[k].id = (uint32_t)k;
                            specs[k].prompt = "worker task";
                            specs[k].cwd = cwd;
                            specs[k].stream_fn = tui_mock_stream;
                        }
                        uint64_t t0 = pm_cntvct();
                        pm_subagent_run_batch(pool, specs, n, n, NULL, res);
                        uint64_t t1 = pm_cntvct();
                        st.sub_total = (uint32_t)n;
                        st.sub_done = (uint32_t)n;
                        st.last_batch_ms = pm_ticks_to_ms(t1 - t0);
                        char msg[160];
                        snprintf(msg, sizeof(msg), "[subagents] %zu completed in %.2f ms", n, st.last_batch_ms);
                        tui_log(&st, PM_FG_OK, msg);
                        pm_subagent_results_free(res, n);
                        free(specs);
                        free(res);
                    } else if (strcmp(st.input, "/ls") == 0) {
                        pm_tool_result_t r = pm_exec_ls(cwd, ".", 20, NULL);
                        tui_log(&st, r.is_error ? PM_FG_ERR : PM_FG_MID, r.text ? r.text : "");
                        pm_tool_result_free(&r);
                    } else if (strncmp(st.input, "/read ", 6) == 0) {
                        pm_tool_result_t r = pm_exec_read(cwd, st.input + 6, 1, 10, true, true, NULL);
                        tui_log(&st, r.is_error ? PM_FG_ERR : PM_FG_MID, r.text ? r.text : "");
                        pm_tool_result_free(&r);
                    } else if (strncmp(st.input, "/grep ", 6) == 0) {
                        pm_tool_result_t r = pm_exec_grep(cwd, st.input + 6, ".", NULL, false, true, 0, 10, true, NULL);
                        tui_log(&st, r.is_error ? PM_FG_ERR : PM_FG_MID, r.text ? r.text : "");
                        pm_tool_result_free(&r);
                    } else if (st.input_len > 0) {
                        char uline[600];
                        snprintf(uline, sizeof(uline), "user: %s", st.input);
                        tui_log(&st, PM_FG_HIGH, uline);
                        pm_agent_config_t acfg;
                        memset(&acfg, 0, sizeof(acfg));
                        acfg.cwd = cwd;
                        acfg.stream_fn = tui_mock_stream;
                        pm_agent_t ag;
                        pm_agent_init(&ag, &acfg);
                        pm_agent_prompt_text(&ag, st.input);
                        if (ag.msg_count > 0 && ag.messages[ag.msg_count - 1].text) {
                            char aline[600];
                            snprintf(aline, sizeof(aline), "assistant: %s", ag.messages[ag.msg_count - 1].text);
                            tui_log(&st, PM_FG_OK, aline);
                        }
                        pm_agent_destroy(&ag);
                    }
                    st.input_len = 0;
                    st.input[0] = '\0';
                } else if (c >= 32 && c < 127 && st.input_len + 1 < sizeof(st.input)) {
                    st.input[st.input_len++] = (char)c;
                    st.input[st.input_len] = '\0';
                }
            }
        }
    }

    if (kq >= 0) close(kq);
    const char *exit_seq = "\x1b[?25h\x1b[?1049l";
    write_all_fd(STDOUT_FILENO, exit_seq, strlen(exit_seq));
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &orig_term);

    for (size_t i = 0; i < st.count; i++) free(st.lines[i]);
    pm_subagent_pool_destroy(pool);
    pm_tui_screen_destroy(&scr);
    return 0;
}
