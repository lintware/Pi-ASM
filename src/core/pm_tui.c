#include "pi_metal.h"
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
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

static volatile sig_atomic_t g_winch;

static void on_sigwinch(int sig) { (void)sig; g_winch = 1; }

static void append_u32_fast(pm_buf_t *b, uint32_t v) {
    char tmp[16];
    pm_buf_append(b, tmp, pm_u32_to_ascii_asm(tmp, v));
}

int pm_tui_screen_init(pm_tui_screen_t *s, uint32_t cols, uint32_t rows) {
    memset(s, 0, sizeof(*s));
    s->cols = cols < 10 ? 80 : cols;
    s->rows = rows < 5 ? 24 : rows;
    size_t n = (size_t)s->cols * (size_t)s->rows;
    s->front = (pm_cell_t *)malloc(n * sizeof(pm_cell_t));
    s->back = (pm_cell_t *)malloc(n * sizeof(pm_cell_t));
    s->dirty_idx = (uint32_t *)malloc(n * sizeof(uint32_t));
    if (!s->front || !s->back || !s->dirty_idx) { pm_tui_screen_destroy(s); return -1; }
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

__attribute__((noinline))
void pm_tui_put_cell(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t ch, uint32_t fg, uint32_t bg, uint16_t attrs) {
    if (x >= s->cols || y >= s->rows) return;
    s->back[(size_t)y * s->cols + x] = (pm_cell_t){ ch, fg, bg, attrs, 1 };
}

__attribute__((noinline))
void pm_tui_draw_text(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t max_w, const char *utf8, size_t len, uint32_t fg, uint32_t bg, uint16_t attrs) {
    if (y >= s->rows || x >= s->cols || !utf8) return;
    uint32_t cx = x, lim = x + max_w;
    if (lim > s->cols) lim = s->cols;
    for (size_t pos = 0; pos < len && cx < lim;) {
        uint32_t cp = 0;
        size_t adv = pm_utf8_decode(utf8 + pos, len - pos, &cp);
        if (adv == 0 || cp == '\n' || cp == '\r') break;
        pos += adv;
        pm_tui_put_cell(s, cx++, y, cp == '\t' ? ' ' : cp, fg, bg, attrs);
    }
}

__attribute__((noinline))
void pm_tui_draw_box(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t h, uint32_t border_fg, uint32_t bg, const char *title) {
    if (w < 2 || h < 2) return;
    static const uint16_t bch[9] = { 0x250C, 0x2500, 0x2510, 0x2502, ' ', 0x2502, 0x2514, 0x2500, 0x2518 };
    for (uint32_t r = 0; r < h && y + r < s->rows; r++) {
        uint32_t ri = (r == 0) ? 0u : (r + 1 == h ? 6u : 3u);
        for (uint32_t c = 0; c < w && x + c < s->cols; c++) {
            uint32_t ch = bch[ri + ((c == 0) ? 0u : (c + 1 == w ? 2u : 1u))];
            pm_tui_put_cell(s, x + c, y + r, ch, ch == ' ' ? PM_FG_HIGH : border_fg, bg, 0);
        }
    }
    if (title && title[0] && w > 4) {
        size_t tl = strlen(title);
        pm_tui_draw_text(s, x + 2, y, tl > w - 6 ? w - 6 : (uint32_t)tl, title, tl, PM_FG_LOW, bg, PM_ATTR_BOLD);
    }
}

void pm_tui_draw_markdown_line(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t max_w, const char *line, size_t len, bool in_code_block, uint32_t bg) {
    if (y >= s->rows || x >= s->cols || !line) return;
    if (in_code_block || (len >= 3 && !memcmp(line, "```", 3))) { pm_tui_draw_text(s, x, y, max_w, line, len, PM_FG_ACCENT, PM_BG_CANVAS, 0); return; }
    if (len >= 2 && line[0] == '#') { pm_tui_draw_text(s, x, y, max_w, line, len, PM_FG_HIGH, bg, PM_ATTR_BOLD); return; }
    uint32_t cx = x, lim = x + max_w;
    if (lim > s->cols) lim = s->cols;
    bool bold = false, code = false;
    for (size_t pos = 0; pos < len && cx < lim;) {
        if (!code && pos + 1 < len && line[pos] == '*' && line[pos + 1] == '*') { bold = !bold; pos += 2; continue; }
        if (line[pos] == '`') { code = !code; pos++; continue; }
        uint32_t cp = 0;
        size_t adv = pm_utf8_decode(line + pos, len - pos, &cp);
        if (!adv) break;
        pos += adv;
        pm_tui_put_cell(s, cx++, y, cp, code ? PM_FG_ACCENT : (bold ? PM_FG_HIGH : PM_FG_MID), code ? PM_BG_CANVAS : bg, bold ? PM_ATTR_BOLD : 0);
    }
}

void pm_tui_draw_subagent_grid(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t h, const uint8_t *states, size_t count) {
    static const uint32_t fgs[5] = { PM_FG_LOW, PM_FG_ACCENT, PM_FG_OK, PM_FG_ERR, PM_FG_WARN };
    static const char syms[5] = { '.', '*', '+', '!', 'x' };
    pm_tui_draw_box(s, x, y, w, h, PM_FG_BORDER, PM_BG_CARD, "SUBAGENTS");
    if (w < 6 || h < 4) return;
    uint32_t cols = (w - 4) / 3, rows = h - 3;
    if (!cols) cols = 1;
    for (size_t i = 0; i < count; i++) {
        uint32_t r = (uint32_t)(i / cols), c = (uint32_t)(i % cols);
        if (r >= rows) break;
        uint8_t st = states[i] < 5 ? states[i] : 0;
        pm_tui_put_cell(s, x + 2 + c * 3, y + 2 + r, '[', PM_FG_BORDER, PM_BG_CARD, 0);
        pm_tui_put_cell(s, x + 3 + c * 3, y + 2 + r, (uint32_t)syms[st], fgs[st], PM_BG_CARD, PM_ATTR_BOLD);
        pm_tui_put_cell(s, x + 4 + c * 3, y + 2 + r, ']', PM_FG_BORDER, PM_BG_CARD, 0);
    }
}

static void emit_rgb(pm_buf_t *b, bool is_bg, uint32_t col) {
    if (col == PM_COLOR_DEFAULT) { pm_buf_append(b, is_bg ? "\x1b[49m" : "\x1b[39m", 5); return; }
    pm_buf_append(b, is_bg ? "\x1b[48;2;" : "\x1b[38;2;", 7);
    for (int sh = 16; sh >= 0; sh -= 8) {
        append_u32_fast(b, (col >> sh) & 0xFFu);
        pm_buf_append_char(b, sh ? ';' : 'm');
    }
}

size_t pm_tui_diff_and_emit(pm_tui_screen_t *s) {
    size_t total = (size_t)s->cols * (size_t)s->rows;
    uint64_t t0 = pm_cntvct();
    size_t dirty = pm_neon_cell_diff(s->front, s->back, total, s->dirty_idx, total);
    s->last_diff_ticks = pm_cntvct() - t0;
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
    if (s->first_frame) { pm_buf_append(&s->out_buf, "\x1b[H", 3); s->first_frame = false; }
    uint32_t cfg = 0xFEFFFFFFu, cbg = 0xFEFFFFFFu, cx = UINT32_MAX, cy = UINT32_MAX;
    uint16_t cattr = 0xFFFFu;
    for (size_t i = 0; i < dirty; i++) {
        uint32_t idx = s->dirty_idx[i], y = idx / s->cols, x = idx % s->cols;
        pm_cell_t c = s->back[idx];
        s->front[idx] = c;
        if (y != cy || x != cx) {
            pm_buf_append(&s->out_buf, "\x1b[", 2);
            append_u32_fast(&s->out_buf, y + 1);
            pm_buf_append_char(&s->out_buf, ';');
            append_u32_fast(&s->out_buf, x + 1);
            pm_buf_append_char(&s->out_buf, 'H');
            cx = x;
            cy = y;
        }
        if (c.attrs != cattr) {
            static const char ac[5] = { '1', '2', '3', '4', '7' };
            pm_buf_append(&s->out_buf, "\x1b[0", 3);
            for (int k = 0; k < 5; k++) if (c.attrs & (1u << k)) { pm_buf_append_char(&s->out_buf, ';'); pm_buf_append_char(&s->out_buf, ac[k]); }
            pm_buf_append_char(&s->out_buf, 'm');
            cfg = cbg = 0xFEFFFFFFu;
            cattr = c.attrs;
        }
        if (c.fg != cfg) { emit_rgb(&s->out_buf, false, c.fg); cfg = c.fg; }
        if (c.bg != cbg) { emit_rgb(&s->out_buf, true, c.bg); cbg = c.bg; }
        char u8[4];
        pm_buf_append(&s->out_buf, u8, pm_utf8_encode(c.ch ? c.ch : ' ', u8));
        cx++;
    }
    pm_buf_append(&s->out_buf, "\x1b[0m\x1b[?2026l", 12);
    s->last_emit_ticks = pm_cntvct() - e0;
    s->last_bytes_written = s->out_buf.len;
    s->frames_rendered++;
    return s->out_buf.len;
}

static void draw_fmt(pm_tui_screen_t *s, uint32_t x, uint32_t y, uint32_t w, uint32_t fg, uint32_t bg, uint16_t attrs, const char *fmt, ...) {
    char line[128];
    va_list ap;
    va_start(ap, fmt);
    int ln = vsnprintf(line, sizeof(line), fmt, ap);
    va_end(ap);
    if (ln > 0) pm_tui_draw_text(s, x, y, w, line, (size_t)ln, fg, bg, attrs);
}

int pm_tui_run_interactive(const char *cwd, bool demo_subagents) {
    struct termios orig, raw;
    if (!isatty(0) || !isatty(1) || tcgetattr(0, &orig) != 0) return 1;
    raw = orig;
    raw.c_lflag &= (tcflag_t)~(ECHO | ICANON | ISIG | IEXTEN);
    raw.c_iflag &= (tcflag_t)~(IXON | ICRNL);
    raw.c_cc[VMIN] = raw.c_cc[VTIME] = 0;
    tcsetattr(0, TCSAFLUSH, &raw);
    signal(SIGWINCH, on_sigwinch);

    pm_tui_screen_t scr;
    pm_tui_screen_init(&scr, 100, 30);
    g_winch = 1;
    pm_metal_info_t metal;
    memset(&metal, 0, sizeof(metal));
    pm_metal_init(&metal);

    pm_agent_config_t acfg = { .cwd = cwd, .stream_fn = pm_default_mock_stream };
    pm_agent_t ag;
    pm_agent_init(&ag, &acfg);
    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    uint32_t sub_done = 0;
    double batch_ms = 0;
    size_t pending_sub = demo_subagents ? 32 : 0;

    char input[256] = "";
    size_t ilen = 0;
    pm_write_all(1, "\x1b[?1049h\x1b[?25l\x1b[2J", 18);

    for (bool running = true; running;) {
        if (pending_sub) {
            sub_done = (uint32_t)pm_subagent_run_demo(pool, cwd, "w", pending_sub, pm_default_mock_stream, &batch_ms);
            pending_sub = 0;
        }
        if (g_winch) {
            struct winsize ws;
            g_winch = 0;
            if (ioctl(1, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0) pm_tui_screen_resize(&scr, ws.ws_col, ws.ws_row);
        }
        pm_tui_clear(&scr, PM_BG_CANVAS);
        uint32_t w = scr.cols, h = scr.rows, bh = h > 6 ? h - 5 : 2, sw = w >= 90 ? 28 : 0, mw = sw ? w - sw - 1 : w;
        draw_fmt(&scr, 0, 0, w, PM_FG_ACCENT, PM_BG_CARD, PM_ATTR_BOLD, " PI-ASM %s %.1fus F:%llu",
            metal.available ? metal.device_name : "NEON",
            pm_ticks_to_ns(scr.last_diff_ticks) / 1000.0, (unsigned long long)scr.frames_rendered);
        pm_tui_draw_box(&scr, 0, 1, mw, bh, PM_FG_BORDER, PM_BG_CARD, "TRANSCRIPT");
        uint32_t ih = bh > 2 ? bh - 2 : 0;
        size_t si = ag.msg_count > ih ? ag.msg_count - ih : 0;
        for (uint32_t r = 0; r < ih && si + r < ag.msg_count; r++) {
            const pm_message_t *m = &ag.messages[si + r];
            pm_tui_draw_text(&scr, 2, 2 + r, mw > 4 ? mw - 4 : 0, m->text, m->text_len, m->role == PM_ROLE_USER ? PM_FG_HIGH : PM_FG_OK, PM_BG_CARD, 0);
        }
        if (sw) {
            pm_tui_draw_box(&scr, mw + 1, 1, sw, bh, PM_FG_BORDER, PM_BG_CARD, "SUBAGENTS");
            draw_fmt(&scr, mw + 3, 3, sw - 4, PM_FG_OK, PM_BG_CARD, PM_ATTR_BOLD, "%u ok %.2fms", sub_done, batch_ms);
        }
        pm_tui_draw_box(&scr, 0, 1 + bh, w, 3, PM_FG_ACCENT, PM_BG_CARD, "PROMPT");
        pm_tui_draw_text(&scr, 2, 2 + bh, 2, "> ", 2, PM_FG_ACCENT, PM_BG_CARD, PM_ATTR_BOLD);
        if (w > 6) pm_tui_draw_text(&scr, 4, 2 + bh, w - 6, input, ilen, PM_FG_HIGH, PM_BG_CARD, 0);
        draw_fmt(&scr, 0, h - 1, w, PM_FG_LOW, PM_BG_CANVAS, 0, " Esc:quit D:%zu %zuB", scr.last_dirty_cells, scr.last_bytes_written);

        size_t nb = pm_tui_diff_and_emit(&scr);
        if (nb > 0) pm_write_all(1, scr.out_buf.data, nb);

        struct pollfd pfd = { 0, POLLIN, 0 };
        if (poll(&pfd, 1, 50) <= 0) continue;
        char buf[64];
        ssize_t nr = read(0, buf, sizeof(buf));
        for (ssize_t i = 0; i < nr; i++) {
            unsigned char c = (unsigned char)buf[i];
            if (c == 3 || c == 27) { running = false; break; }
            if (c == 127 || c == 8) { if (ilen) ilen--; continue; }
            if (c == '\r' || c == '\n') {
                input[ilen] = '\0';
                if (!strcmp(input, "/quit")) running = false;
                else if (!strncmp(input, "/subagents ", 11)) {
                    size_t n = 0;
                    for (const char *p = input + 11; *p >= '0' && *p <= '9'; p++) n = n * 10 + (size_t)(*p - '0');
                    pending_sub = n < 1 ? 1 : (n > 2048 ? 2048 : n);
                } else if (ilen > 0) pm_agent_prompt_text(&ag, input);
                ilen = 0;
            } else if (c >= 32 && c < 127 && ilen + 1 < sizeof(input)) {
                input[ilen++] = (char)c;
            }
        }
    }

    pm_write_all(1, "\x1b[?25h\x1b[?1049l", 14);
    tcsetattr(0, TCSAFLUSH, &orig);
    pm_agent_destroy(&ag);
    pm_subagent_pool_destroy(pool);
    pm_tui_screen_destroy(&scr);
    return 0;
}
