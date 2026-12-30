import argparse
import io
import json
import math
import os
from pathlib import Path
from xml.sax.saxutils import escape

import uharfbuzz as hb
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


THEMES = {
    "light": {
        "bg": "#f6f5f1",
        "border": "#0b0b0a",
        "border_opacity": "0.14",
        "rule": "#0b0b0a",
        "rule_opacity": "0.14",
        "rule_subtle": "#0b0b0a",
        "rule_subtle_opacity": "0.09",
        "axis": "#0b0b0a",
        "axis_opacity": "0.28",
        "ref_line": "#0b0b0a",
        "ref_line_opacity": "0.45",
        "zone": "#0b0b0a",
        "zone_opacity": "0.05",
        "high": "#0b0b0a",
        "mid": "#4a4843",
        "low": "#66645d",
        "pi_bar": "#cfccc2",
        "cpu_bar": "#7d7a72",
        "asm_bar": "#0b0b0a",
    },
    "dark": {
        "bg": "#17181a",
        "border": "#292b30",
        "border_opacity": "1",
        "rule": "#292b30",
        "rule_opacity": "1",
        "rule_subtle": "#23252a",
        "rule_subtle_opacity": "1",
        "axis": "#4a4e56",
        "axis_opacity": "1",
        "ref_line": "#b6bac1",
        "ref_line_opacity": "0.75",
        "zone": "#f2f3f5",
        "zone_opacity": "0.05",
        "high": "#f2f3f5",
        "mid": "#b6bac1",
        "low": "#8b9099",
        "pi_bar": "#4a4e56",
        "cpu_bar": "#9aa0aa",
        "asm_bar": "#f2f3f5",
    },
}


class FontFace:
    def __init__(self, ttfont, font_bytes):
        self.ttfont = ttfont
        self.upem = ttfont["head"].unitsPerEm
        self.glyph_set = ttfont.getGlyphSet()
        self.glyph_order = ttfont.getGlyphOrder()
        hb_face = hb.Face(font_bytes)
        self.hb_font = hb.Font(hb_face)
        self.hb_font.scale = (self.upem, self.upem)
        self.path_cache = {}

    def glyph_path(self, gid):
        if gid not in self.path_cache:
            gname = self.glyph_order[gid]
            pen = SVGPathPen(self.glyph_set)
            self.glyph_set[gname].draw(pen)
            self.path_cache[gid] = pen.getCommands()
        return self.path_cache[gid]

    def shape(self, text, mono=False, tracking_em=0.0):
        buf = hb.Buffer()
        buf.add_str(text)
        buf.guess_segment_properties()
        features = {"tnum": True, "liga": False, "calt": False}
        if not mono:
            features["kern"] = True
        hb.shape(self.hb_font, buf, features)
        infos = buf.glyph_infos
        positions = buf.glyph_positions
        tracking_units = tracking_em * self.upem
        glyphs = []
        cursor_x = 0.0
        for idx, (info, pos) in enumerate(zip(infos, positions)):
            gx = cursor_x + pos.x_offset
            gy = pos.y_offset
            glyphs.append((info.codepoint, gx, gy))
            cursor_x += pos.x_advance
            if idx < len(infos) - 1:
                cursor_x += tracking_units
        return glyphs, cursor_x


class FontRegistry:
    def __init__(self, fonts_dir):
        fonts_path = Path(fonts_dir)
        self.faces = {}
        sources = [
            ("sans", fonts_path / "Geist-Variable.woff2"),
            ("mono", fonts_path / "GeistMono-Variable.woff2"),
        ]
        for prefix, fpath in sources:
            if not fpath.exists():
                raise FileNotFoundError(f"Missing required Geist font file: {fpath}")
            raw_woff = fpath.read_bytes()
            for wght in (400, 500, 600, 700):
                base = TTFont(io.BytesIO(raw_woff))
                inst = instantiateVariableFont(base, {"wght": wght}, inplace=False)
                inst.flavor = None
                out = io.BytesIO()
                inst.save(out)
                raw_ttf = out.getvalue()
                self.faces[f"{prefix}-{wght}"] = FontFace(TTFont(io.BytesIO(raw_ttf)), raw_ttf)

    def get(self, key):
        return self.faces[key]


class SvgCanvas:
    def __init__(self, fonts, width, height, theme_name, aria_label):
        self.fonts = fonts
        self.width = width
        self.height = height
        self.theme_name = theme_name
        self.t = THEMES[theme_name]
        self.aria_label = aria_label
        self.defs = []
        self.glyph_ids = {}
        self.body = []
        self.body.append(
            f'<rect x="0.75" y="0.75" width="{width - 1.5}" height="{height - 1.5}" '
            f'rx="12" fill="{self.t["bg"]}" stroke="{self.t["border"]}" '
            f'stroke-opacity="{self.t["border_opacity"]}" stroke-width="1.25"/>'
        )

    def add_raw(self, el):
        self.body.append(el)

    def rect(self, x, y, w, h, fill, rx=0, opacity=None):
        attrs = [
            f'x="{x:.2f}"',
            f'y="{y:.2f}"',
            f'width="{w:.2f}"',
            f'height="{h:.2f}"',
            f'fill="{fill}"',
        ]
        if rx > 0:
            attrs.append(f'rx="{rx:.2f}"')
        if opacity is not None:
            attrs.append(f'fill-opacity="{opacity}"')
        self.body.append(f'<rect {" ".join(attrs)}/>')

    def circle(self, cx, cy, r, fill, opacity=None):
        op = f' fill-opacity="{opacity}"' if opacity is not None else ""
        self.body.append(f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{r:.2f}" fill="{fill}"{op}/>')

    def right_rounded_bar(self, x, y, w, h, r, fill):
        if w <= 0:
            return
        r = min(r, w * 0.5, h * 0.5)
        x2 = x + w
        y2 = y + h
        d = (
            f"M {x:.2f} {y:.2f} "
            f"H {x2 - r:.2f} "
            f"Q {x2:.2f} {y:.2f} {x2:.2f} {y + r:.2f} "
            f"V {y2 - r:.2f} "
            f"Q {x2:.2f} {y2:.2f} {x2 - r:.2f} {y2:.2f} "
            f"H {x:.2f} Z"
        )
        self.body.append(f'<path d="{d}" fill="{fill}"/>')

    def line(self, x1, y1, x2, y2, stroke, width=1.0, opacity=None, dash=None):
        extra = ""
        if opacity is not None:
            extra += f' stroke-opacity="{opacity}"'
        if dash:
            extra += f' stroke-dasharray="{dash}"'
        self.body.append(
            f'<line x1="{x1:.2f}" y1="{y1:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" '
            f'stroke="{stroke}" stroke-width="{width}"{extra}/>'
        )

    def measure(self, text, font_key, size, tracking_em=0.0):
        face = self.fonts.get(font_key)
        mono = font_key.startswith("mono")
        _, advance = face.shape(text, mono=mono, tracking_em=tracking_em)
        return advance * (size / face.upem)

    def text(self, text, x, y, font_key, size, fill, align="left", tracking_em=0.0):
        if not text:
            return 0.0
        face = self.fonts.get(font_key)
        mono = font_key.startswith("mono")
        glyphs, advance = face.shape(text, mono=mono, tracking_em=tracking_em)
        scale = size / face.upem
        width_px = advance * scale
        draw_x = x
        if align == "right":
            draw_x = x - width_px
        elif align == "center":
            draw_x = x - width_px / 2.0

        uses = []
        for gid, gx, gy in glyphs:
            d = face.glyph_path(gid)
            if not d:
                continue
            cache_key = (font_key, gid)
            if cache_key not in self.glyph_ids:
                sym_id = f"g{len(self.glyph_ids)}"
                self.glyph_ids[cache_key] = sym_id
                self.defs.append(f'<path id="{sym_id}" d="{d}"/>')
            sym_id = self.glyph_ids[cache_key]
            y_attr = f' y="{gy:.1f}"' if abs(gy) > 0.05 else ""
            uses.append(f'<use href="#{sym_id}" x="{gx:.1f}"{y_attr}/>')

        if uses:
            self.body.append(
                f'<g fill="{fill}" transform="translate({draw_x:.2f},{y:.2f}) scale({scale:.6f},{-scale:.6f})">'
                + "".join(uses)
                + "</g>"
            )
        return width_px

    def text_spans(self, spans, x, y, align="left"):
        measured = []
        total = 0.0
        for txt, font_key, size, fill, tracking in spans:
            w = self.measure(txt, font_key, size, tracking)
            measured.append((txt, font_key, size, fill, tracking, w))
            total += w
        cur_x = x
        if align == "right":
            cur_x = x - total
        elif align == "center":
            cur_x = x - total / 2.0
        for txt, font_key, size, fill, tracking, w in measured:
            self.text(txt, cur_x, y, font_key, size, fill, align="left", tracking_em=tracking)
            cur_x += w
        return total

    def footer(self, left_text, right_text, y_rule):
        pad = 56
        self.line(pad, y_rule, self.width - pad, y_rule, self.t["rule"], 1.0, opacity=self.t["rule_opacity"])
        y_text = y_rule + 28
        self.text(left_text, pad, y_text, "mono-400", 15, self.t["low"])
        self.text(right_text, self.width - pad, y_text, "mono-500", 15, self.t["low"], align="right", tracking_em=0.05)

    def render(self):
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" '
            f'viewBox="0 0 {self.width} {self.height}" '
            f'width="{self.width}" height="{self.height}" '
            f'role="img" aria-label="{escape(self.aria_label)}">\n'
            f'<title>{escape(self.aria_label)}</title>\n'
            f'<defs>{"".join(self.defs)}</defs>\n'
            + "\n".join(self.body)
            + "\n</svg>\n"
        )


def draw_header(c, eyebrow, headline):
    pad = 56
    c.circle(pad + 3.5, 43.5, 3.5, c.t["high"])
    c.text(eyebrow, pad + 16, 48.5, "mono-500", 14.5, c.t["low"], tracking_em=0.11)
    c.text_spans(
        [
            ("Pi", "sans-700", 17, c.t["high"], -0.03),
            ("-ASM", "sans-400", 17, c.t["low"], -0.02),
        ],
        c.width - pad,
        48,
        align="right",
    )
    c.text(headline, pad, 98, "sans-600", 36, c.t["high"], tracking_em=-0.04)
    c.line(pad, 120, c.width - pad, 120, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])


def draw_legend(c, items, right_x, baseline_y):
    gap_item = 24
    swatch_w = 14
    swatch_h = 10
    gap_swatch = 8
    widths = [swatch_w + gap_swatch + c.measure(lbl, font, 15) for lbl, _, font, _ in items]
    total_w = sum(widths) + gap_item * (len(items) - 1)
    cur_x = right_x - total_w
    for (lbl, swatch_color, font, text_color), w in zip(items, widths):
        c.rect(cur_x, baseline_y - 10, swatch_w, swatch_h, swatch_color, rx=2.0)
        c.text(lbl, cur_x + swatch_w + gap_swatch, baseline_y, font, 15, text_color)
        cur_x += w + gap_item


def build_hero(fonts, data, theme):
    w, h = 960, 472
    sz = data["size"]
    aria = (
        f"Pi-ASM disk footprint: Pi 1.4.0 npm install is {sz['pi_display']} {sz['pi_unit']} "
        f"vs Pi-ASM single binary {sz['asm_display']} {sz['asm_unit']} ({sz['headline']})."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "DISK FOOTPRINT", f"Install size: {sz['headline']}")

    sq_y = 152
    sq_side = 236.0
    c.rect(pad, sq_y, sq_side, sq_side, c.t["pi_bar"])

    rx = pad + sq_side + 56

    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-500", 19, c.t["mid"], -0.02),
            ("npm install", "mono-400", 15, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 24,
    )
    c.text_spans(
        [
            (sz["pi_display"], "mono-500", 50, c.t["mid"], -0.03),
            (f" {sz['pi_unit']}", "mono-400", 24, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 78,
    )

    c.line(rx, sq_y + 102, w - pad, sq_y + 102, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])

    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 19, c.t["high"], -0.02),
            ("single binary", "mono-400", 15, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 136,
    )
    c.text_spans(
        [
            (sz["asm_display"], "mono-600", 58, c.t["high"], -0.04),
            (f" {sz['asm_unit']}", "mono-400", 26, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 194,
    )

    ratio = (sz["pi_mb"] * 1024.0) / sz["asm_kb"]
    speck = max(6.0, sq_side / math.sqrt(ratio))
    speck_y = sq_y + sq_side - speck
    c.rect(rx, speck_y - 2, speck, speck, c.t["asm_bar"])
    ax1 = rx + speck + 14
    ax2 = ax1 + 48
    ay = speck_y - 2 + speck / 2.0
    c.line(ax1 + 2, ay, ax2, ay, c.t["high"], 1.5)
    c.add_raw(
        f'<polyline points="{ax1 + 7:.2f},{ay - 4.5:.2f} {ax1:.2f},{ay:.2f} {ax1 + 7:.2f},{ay + 4.5:.2f}" '
        f'fill="none" stroke="{c.t["high"]}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    c.text("Pi-ASM at true scale", ax2 + 12, ay + 6, "sans-500", 17, c.t["high"], tracking_em=-0.02)

    c.footer("Pi 1.4.0 npm install vs Pi-ASM single binary", "AREA PROPORTIONAL TO DISK SIZE", h - 52)
    return c.render()


def build_readme_startup(fonts, data, theme):
    w, h = 960, 444
    st = data["readme_startup"]
    aria = (
        f"Cold start (--help): Pi 1.4.0 on Node 25.7 takes {st['pi_display']} vs "
        f"Pi-ASM {st['asm_display']} ({st['speedup']} faster). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "COLD START", f"Cold start (--help): {st['speedup']} faster")

    c.text(
        "Wall time to print --help and exit (linear scale from 0 ms)",
        pad,
        154,
        "sans-400",
        17,
        c.t["low"],
        tracking_em=-0.01,
    )

    bar_x = pad
    max_bar_w = 640.0
    scale = max_bar_w / st["pi_ms"]

    y1_head = 196
    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-500", 19, c.t["mid"], -0.02),
            (data["meta"]["node_m3u"], "mono-400", 15, c.t["low"], 0.0),
        ],
        bar_x,
        y1_head,
    )
    y1_bar = 208
    bar_h = 34
    c.line(bar_x, y1_bar - 4, bar_x, y1_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.right_rounded_bar(bar_x, y1_bar, max_bar_w, bar_h, 3.0, c.t["pi_bar"])
    c.text(st["pi_display"], bar_x + max_bar_w + 18, y1_bar + 24, "mono-400", 22, c.t["low"])

    y2_head = 282
    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 19, c.t["high"], -0.02),
            ("ARM64 assembly", "mono-400", 15, c.t["low"], 0.0),
        ],
        bar_x,
        y2_head,
    )
    y2_bar = 294
    asm_w = max(3.0, st["asm_ms"] * scale)
    c.line(bar_x, y2_bar - 4, bar_x, y2_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.right_rounded_bar(bar_x, y2_bar, asm_w, bar_h, 2.5, c.t["asm_bar"])
    c.text(st["asm_display"], bar_x + asm_w + 18, y2_bar + 25, "mono-600", 26, c.t["high"])

    c.text_spans(
        [
            (st["speedup"], "mono-600", 54, c.t["high"], -0.04),
            (" faster", "sans-400", 19, c.t["low"], -0.01),
        ],
        w - pad,
        y2_bar + 28,
        align="right",
    )

    y_axis = 354
    c.line(bar_x, y_axis, bar_x + max_bar_w, y_axis, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    for tick_ms, align in ((0, "left"), (100, "center"), (200, "center")):
        tx = bar_x + tick_ms * scale
        c.line(tx, y_axis, tx, y_axis + 6, c.t["axis"], 1.0, opacity=c.t["axis_opacity"])
        c.text(f"{tick_ms} ms", tx, y_axis + 25, "mono-400", 15.5, c.t["low"], align=align)

    c.footer(data["meta"]["machine_detail"], "LOWER IS BETTER", h - 52)
    return c.render()


def build_readme_memory(fonts, data, theme):
    mem = data["readme_memory"]
    rows = mem["rows"]
    w = 960
    row_pitch = 102
    top_y = 182
    axis_y = top_y + len(rows) * row_pitch + 2
    h = axis_y + 92

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']}" for r in rows)
    aria = f"Peak memory (RSS) comparison on Apple M3 Ultra. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "PEAK MEMORY", "Peak memory (RSS): up to 71.0x less RAM")

    c.text(
        "Peak resident memory (linear scale from 0 MB)",
        pad,
        154,
        "sans-400",
        17,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_legend(
        c,
        [
            ("Pi 1.4.0", c.t["pi_bar"], "sans-500", c.t["low"]),
            ("Pi-ASM", c.t["asm_bar"], "sans-600", c.t["high"]),
        ],
        w - pad,
        154,
    )

    bar_x = pad
    max_bar_w = 668.0
    scale = max_bar_w / mem["max_mb"]

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(pad, ry - 12, w - pad, ry - 12, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 12, "sans-600", 18, c.t["high"], tracking_em=-0.02)
        if r["ratio"]:
            num, word = r["ratio"].split(" ", 1)
            c.text_spans(
                [
                    (num, "mono-600", 20, c.t["high"], -0.02),
                    (f" {word}", "sans-400", 16, c.t["low"], -0.01),
                ],
                w - pad,
                ry + 12,
                align="right",
            )
        by1 = ry + 24
        by2 = ry + 50
        bh = 20
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(3.0, r["pi_mb"] * scale)
        w_asm = max(3.5, r["asm_mb"] * scale)
        c.right_rounded_bar(bar_x, by1, w_pi, bh, 2.5, c.t["pi_bar"])
        c.text(r["pi_display"], bar_x + w_pi + 14, by1 + 15.5, "mono-400", 17, c.t["low"])

        c.right_rounded_bar(bar_x, by2, w_asm, bh, 2.5, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 14, by2 + 16, "mono-600", 19, c.t["high"])

    c.line(bar_x, axis_y, bar_x + max_bar_w, axis_y, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    for tick in mem["ticks_mb"]:
        tx = bar_x + tick * scale
        c.line(tx, axis_y, tx, axis_y + 6, c.t["axis"], 1.0, opacity=c.t["axis_opacity"])
        align = "left" if tick == 0 else "center"
        c.text(f"{tick} MB", tx, axis_y + 25, "mono-400", 15.5, c.t["low"], align=align)

    c.footer(data["meta"]["machine_detail"], "LOWER IS BETTER", h - 52)
    return c.render()


def build_readme_subagents(fonts, data, theme):
    w, h = 960, 488
    s = data["readme_subagents"]
    aria = (
        f"4,096 subagents (scripted answers, no model involved): total time {s['time_pi_display']} "
        f"vs {s['time_asm_display']} ({s['time_speedup']}x faster), peak memory {s['mem_pi_display']} "
        f"vs {s['mem_asm_display']} ({s['mem_ratio']}x less). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "4,096 SUBAGENTS", f"4,096 subagents: {s['time_speedup']}x faster")

    c.text(
        "Started and collected (scripted answers, no model involved)",
        pad,
        154,
        "sans-400",
        17,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_legend(
        c,
        [
            ("Pi 1.4.0", c.t["pi_bar"], "sans-500", c.t["low"]),
            ("Pi-ASM", c.t["asm_bar"], "sans-600", c.t["high"]),
        ],
        w - pad,
        154,
    )

    bar_x = pad
    max_bar_w = 640.0

    panels = [
        (
            198,
            "TOTAL TIME",
            f"{s['time_speedup']}x",
            "faster",
            s["time_pi_ms"],
            s["time_pi_display"],
            s["time_asm_ms"],
            s["time_asm_display"],
        ),
        (
            330,
            "PEAK MEMORY",
            f"{s['mem_ratio']}x",
            "less",
            s["mem_pi_mb"],
            s["mem_pi_display"],
            s["mem_asm_mb"],
            s["mem_asm_display"],
        ),
    ]

    for idx, (py, title, ratio_txt, ratio_word, pi_v, pi_d, asm_v, asm_d) in enumerate(panels):
        if idx > 0:
            c.line(pad, py - 24, w - pad, py - 24, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
        c.text(title, bar_x, py, "mono-500", 14, c.t["low"], tracking_em=0.10)
        c.text_spans(
            [
                (ratio_txt, "mono-600", 26, c.t["high"], -0.03),
                (f" {ratio_word}", "sans-400", 17, c.t["low"], -0.01),
            ],
            w - pad,
            py,
            align="right",
        )
        by1 = py + 16
        by2 = py + 50
        bh = 26
        c.line(bar_x, by1 - 3, bar_x, by2 + bh + 3, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        c.right_rounded_bar(bar_x, by1, max_bar_w, bh, 3.0, c.t["pi_bar"])
        c.text(pi_d, bar_x + max_bar_w + 18, by1 + 19.5, "mono-400", 20, c.t["low"])

        asm_w = max(3.5, (asm_v / pi_v) * max_bar_w)
        c.right_rounded_bar(bar_x, by2, asm_w, bh, 2.5, c.t["asm_bar"])
        c.text(asm_d, bar_x + asm_w + 18, by2 + 20.5, "mono-600", 22, c.t["high"])

    c.footer(data["meta"]["machine_detail"], "LOWER IS BETTER", h - 52)
    return c.render()


def build_readme_honest(fonts, data, theme):
    w, h = 960, 498
    ho = data["readme_honest"]
    rows = ho["rows"]
    summary = ", ".join(f"{r['label']} {r['display']}" for r in rows)
    aria = f"Where the speedup is smaller (over Pi 1.4.0, linear scale from 0): {summary}."
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "WHERE THE GAIN IS SMALL", "Where the speedup is smaller")

    c.text(
        "Speedup over Pi 1.4.0 (linear scale from 0)",
        pad,
        154,
        "sans-400",
        17,
        c.t["low"],
        tracking_em=-0.01,
    )
    key_txt = "1x = same speed as Pi"
    key_w = c.measure(key_txt, "mono-400", 14.5)
    key_x = w - pad - key_w
    c.line(key_x - 14, 139, key_x - 14, 156, c.t["ref_line"], 1.5, opacity=c.t["ref_line_opacity"], dash="4 3")
    c.text(key_txt, key_x, 153, "mono-400", 14.5, c.t["low"])

    plot_x = 368.0
    plot_w = 452.0
    px_per_x = plot_w / ho["max_x"]
    row_h = 54
    top_y = 182
    bottom_y = top_y + len(rows) * row_h

    x1 = plot_x + 1.0 * px_per_x
    c.rect(plot_x, top_y - 4, x1 - plot_x, (bottom_y - top_y) + 8, c.t["zone"], opacity=c.t["zone_opacity"])
    c.line(plot_x, top_y - 4, plot_x, bottom_y + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.line(x1, top_y - 4, x1, bottom_y + 4, c.t["ref_line"], 1.5, opacity=c.t["ref_line_opacity"], dash="5 4")

    for i, r in enumerate(rows):
        ry = top_y + i * row_h
        if i < len(rows) - 1:
            c.line(pad, ry + row_h, w - pad, ry + row_h, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], pad, ry + 34, "sans-500", 18, c.t["high"], tracking_em=-0.02)
        bw = r["val"] * px_per_x
        c.right_rounded_bar(plot_x, ry + 14, bw, 26, 2.5, c.t["asm_bar"])
        c.text(r["display"], plot_x + bw + 14, ry + 34, "mono-600", 20, c.t["high"])

    tick_y = bottom_y + 26
    for tick in ho["ticks_x"]:
        tx = plot_x + tick * px_per_x
        label = "0" if tick == 0 else f"{tick}x"
        is_ref = tick == 1
        c.text(
            label,
            tx,
            tick_y,
            "mono-600" if is_ref else "mono-400",
            15.5,
            c.t["high"] if is_ref else c.t["low"],
            align="center",
        )

    c.footer(data["meta"]["machine_detail"], "HIGHER IS FASTER", h - 52)
    return c.render()


def build_paired_group(fonts, data, theme, eyebrow, headline, subtitle, unit, max_val, ticks, rows):
    w = 960
    pad = 56
    row_pitch = 88
    top_y = 178
    axis_y = top_y + len(rows) * row_pitch + 2
    h = axis_y + 92

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']} ({r['speedup']})" for r in rows)
    aria = f"{headline}. {subtitle}. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, eyebrow, headline)

    c.text(subtitle, pad, 152, "sans-400", 16.5, c.t["low"], tracking_em=-0.01)
    draw_legend(
        c,
        [
            ("Pi 1.4.0", c.t["pi_bar"], "sans-500", c.t["low"]),
            ("Pi-ASM", c.t["asm_bar"], "sans-600", c.t["high"]),
        ],
        w - pad,
        152,
    )

    bar_x = pad
    max_bar_w = 668.0
    scale = max_bar_w / max_val

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(pad, ry - 10, w - pad, ry - 10, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 12, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 19, c.t["high"], -0.02),
                (" faster", "sans-400", 15.5, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 12,
            align="right",
        )
        by1 = ry + 22
        by2 = ry + 45
        bh = 18
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(3.0, r["pi"] * scale)
        w_asm = max(3.0, r["asm"] * scale)
        c.right_rounded_bar(bar_x, by1, w_pi, bh, 2.5, c.t["pi_bar"])
        c.text(r["pi_display"], bar_x + w_pi + 14, by1 + 14.5, "mono-400", 16, c.t["low"])

        c.right_rounded_bar(bar_x, by2, w_asm, bh, 2.5, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 14, by2 + 14.5, "mono-600", 17, c.t["high"])

    c.line(bar_x, axis_y, bar_x + max_bar_w, axis_y, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    for tick in ticks:
        tx = bar_x + tick * scale
        c.line(tx, axis_y, tx, axis_y + 6, c.t["axis"], 1.0, opacity=c.t["axis_opacity"])
        align = "left" if tick == 0 else "center"
        if isinstance(tick, float) and tick != int(tick):
            lbl = f"{tick:.1f} {unit}"
        else:
            lbl = f"{int(tick)} {unit}"
        c.text(lbl, tx, axis_y + 25, "mono-400", 15.5, c.t["low"], align=align)

    c.footer(data["meta"]["machine_detail"], "LOWER IS BETTER", h - 52)
    return c.render()


def build_bench_streaming(fonts, data, theme):
    w, h = 960, 598
    st = data["bench_streaming"]
    rows = st["rows"]
    summary = "; ".join(
        f"{r['label']}: {r['pi_ms_display']} vs {r['asm_ms_display']} ({r['speedup']}), "
        f"{r['pi_mb_display']} vs {r['asm_mb_display']} ({r['mem_ratio']} less RAM)"
        for r in rows
    )
    aria = f"Local test server streaming (20 turns, Python loopback HTTP server, not a remote model API). {summary}."
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "LOCAL TEST SERVER STREAMING", "Local test server streaming (20 turns)")

    c.text(
        "Python loopback HTTP SSE server (not a remote model API)",
        pad,
        152,
        "sans-400",
        16.5,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_legend(
        c,
        [
            ("Pi 1.4.0", c.t["pi_bar"], "sans-500", c.t["low"]),
            ("Pi-ASM", c.t["asm_bar"], "sans-600", c.t["high"]),
        ],
        w - pad,
        152,
    )

    bar_x = pad
    max_bar_w = 668.0

    y = 190
    c.text("TOTAL TIME (LINEAR SCALE 0 TO 50 MS)", bar_x, y, "mono-500", 13.5, c.t["low"], tracking_em=0.08)
    y += 18
    ms_scale = max_bar_w / st["latency_max_ms"]
    for i, r in enumerate(rows):
        ry = y + i * 74
        c.text(r["label"], bar_x, ry + 10, "sans-600", 17, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 18.5, c.t["high"], -0.02),
                (" faster", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 10,
            align="right",
        )
        by1, by2, bh = ry + 19, ry + 41, 16.5
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_ms"] * ms_scale
        w_asm = r["asm_ms"] * ms_scale
        c.right_rounded_bar(bar_x, by1, w_pi, bh, 2.5, c.t["pi_bar"])
        c.text(r["pi_ms_display"], bar_x + w_pi + 14, by1 + 13.5, "mono-400", 15.5, c.t["low"])
        c.right_rounded_bar(bar_x, by2, w_asm, bh, 2.5, c.t["asm_bar"])
        c.text(r["asm_ms_display"], bar_x + w_asm + 14, by2 + 13.5, "mono-600", 16.5, c.t["high"])

    y_mid = 368
    c.line(pad, y_mid - 16, w - pad, y_mid - 16, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text("PEAK MEMORY RSS (LINEAR SCALE 0 TO 180 MB)", bar_x, y_mid + 4, "mono-500", 13.5, c.t["low"], tracking_em=0.08)
    y2 = y_mid + 22
    mb_scale = max_bar_w / st["memory_max_mb"]
    for i, r in enumerate(rows):
        ry = y2 + i * 74
        c.text(r["label"], bar_x, ry + 10, "sans-600", 17, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["mem_ratio"], "mono-600", 18.5, c.t["high"], -0.02),
                (" less RAM", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 10,
            align="right",
        )
        by1, by2, bh = ry + 19, ry + 41, 16.5
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_mb"] * mb_scale
        w_asm = max(3.5, r["asm_mb"] * mb_scale)
        c.right_rounded_bar(bar_x, by1, w_pi, bh, 2.5, c.t["pi_bar"])
        c.text(r["pi_mb_display"], bar_x + w_pi + 14, by1 + 13.5, "mono-400", 15.5, c.t["low"])
        c.right_rounded_bar(bar_x, by2, w_asm, bh, 2.5, c.t["asm_bar"])
        c.text(r["asm_mb_display"], bar_x + w_asm + 14, by2 + 13.5, "mono-600", 16.5, c.t["high"])

    c.footer(data["meta"]["machine_detail"], "LOWER IS BETTER", h - 52)
    return c.render()


def build_bench_gpu(fonts, data, theme):
    w, h = 960, 696
    gpu = data["bench_gpu"]
    scan_rows = gpu["scan_rows"]
    hrow = gpu["hash_row"]
    summary = "; ".join(
        f"{r['label']}: JS CPU {r['js_display']}, ASM CPU {r['cpu_display']}, Metal 3 GPU {r['gpu_display']}"
        for r in scan_rows
    )
    aria = (
        f"Metal 3 GPU vs JavaScript on CPU and Pi-ASM CPU NEON on Apple M3 Ultra. {summary}. "
        f"{hrow['label']}: JS CPU {hrow['js_display']}, ASM CPU {hrow['cpu_display']}, "
        f"Metal 3 GPU {hrow['gpu_display']} ({hrow['speedup_vs_js']})."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "METAL 3 GPU VS CPU", "Metal 3 GPU vs CPU (Apple M3 Ultra)")

    c.text(
        "Compares Metal 3 GPU against JavaScript on CPU and Pi-ASM CPU NEON",
        pad,
        150,
        "sans-400",
        16.5,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_legend(
        c,
        [
            ("Pi 1.4.0 (JS on CPU)", c.t["pi_bar"], "sans-400", c.t["low"]),
            ("Pi-ASM (CPU NEON)", c.t["cpu_bar"], "sans-500", c.t["mid"]),
            ("Pi-ASM (Metal 3 GPU)", c.t["asm_bar"], "sans-600", c.t["high"]),
        ],
        w - pad,
        178,
    )

    bar_x = pad
    max_bar_w = 668.0
    scan_scale = max_bar_w / gpu["scan_max_ms"]

    y = 212
    c.text("LARGE BUFFER SCANS (LINEAR SCALE 0 TO 9.5 MS)", bar_x, y, "mono-500", 13.5, c.t["low"], tracking_em=0.08)
    y += 18
    for i, r in enumerate(scan_rows):
        ry = y + i * 92
        if i > 0:
            c.line(pad, ry - 10, w - pad, ry - 10, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 11, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
        sp_num, sp_rest = r["speedup_vs_js"].split(" ", 1)
        c.text_spans(
            [
                (sp_num, "mono-600", 18.5, c.t["high"], -0.02),
                (f" {sp_rest}", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 11,
            align="right",
        )
        bh = 14.5
        by1, by2, by3 = ry + 20, ry + 39, ry + 58
        c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        for by, val, disp, color, font, tcol in (
            (by1, r["js_ms"], r["js_display"], c.t["pi_bar"], "mono-400", c.t["low"]),
            (by2, r["cpu_ms"], r["cpu_display"], c.t["cpu_bar"], "mono-400", c.t["mid"]),
            (by3, r["gpu_ms"], r["gpu_display"], c.t["asm_bar"], "mono-600", c.t["high"]),
        ):
            bw = max(3.0, val * scan_scale)
            c.right_rounded_bar(bar_x, by, bw, bh, 2.0, color)
            c.text(disp, bar_x + bw + 12, by + 12.5, font, 14.5, tcol)

    y_hash = 520
    c.line(pad, y_hash - 16, w - pad, y_hash - 16, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text(
        "BATCH FNV-1A HASH + SCORE (LINEAR SCALE 0 TO 1,200 MS)",
        bar_x,
        y_hash + 4,
        "mono-500",
        13.5,
        c.t["low"],
        tracking_em=0.08,
    )
    ry = y_hash + 22
    c.text(hrow["label"], bar_x, ry + 11, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
    sp_num, sp_rest = hrow["speedup_vs_js"].split(" ", 1)
    c.text_spans(
        [
            (sp_num, "mono-600", 18.5, c.t["high"], -0.02),
            (f" {sp_rest}", "sans-400", 15, c.t["low"], -0.01),
        ],
        w - pad,
        ry + 11,
        align="right",
    )
    bh = 14.5
    by1, by2, by3 = ry + 20, ry + 39, ry + 58
    c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    hash_scale = max_bar_w / gpu["hash_max_ms"]
    for by, val, disp, color, font, tcol in (
        (by1, hrow["js_ms"], hrow["js_display"], c.t["pi_bar"], "mono-400", c.t["low"]),
        (by2, hrow["cpu_ms"], hrow["cpu_display"], c.t["cpu_bar"], "mono-400", c.t["mid"]),
        (by3, hrow["gpu_ms"], hrow["gpu_display"], c.t["asm_bar"], "mono-600", c.t["high"]),
    ):
        bw = max(3.0, val * hash_scale)
        c.right_rounded_bar(bar_x, by, bw, bh, 2.0, color)
        c.text(disp, bar_x + bw + 12, by + 12.5, font, 14.5, tcol)

    c.footer(
        "Shared UMA buffers, median of 7 runs. CPU beats GPU on inputs <= 1 MB.",
        "LOWER IS BETTER",
        h - 52,
    )
    return c.render()


def generate_all(results_path, out_dir, fonts_dir):
    data = json.loads(Path(results_path).read_text(encoding="utf-8"))
    fonts = FontRegistry(fonts_dir)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    builders = {
        "hero": lambda th: build_hero(fonts, data, th),
        "readme-startup": lambda th: build_readme_startup(fonts, data, th),
        "readme-memory": lambda th: build_readme_memory(fonts, data, th),
        "readme-subagents": lambda th: build_readme_subagents(fonts, data, th),
        "readme-honest": lambda th: build_readme_honest(fonts, data, th),
        "bench-startup": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "STARTUP AND RPC",
            "Startup and RPC boot",
            "Wall time to exit or become ready (linear scale from 0 ms)",
            "ms",
            data["bench_startup"]["max_ms"],
            data["bench_startup"]["ticks_ms"],
            data["bench_startup"]["rows"],
        ),
        "bench-tools": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "TOOLS, FILES AND SESSIONS",
            "Tools, files, and sessions",
            "Total wall time across tool and file workloads (linear scale from 0 ms)",
            "ms",
            data["bench_tools"]["max_ms"],
            data["bench_tools"]["ticks_ms"],
            data["bench_tools"]["rows"],
        ),
        "bench-subagents": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "AGENT LOOP AND SUBAGENTS",
            "Agent loop and subagents",
            "Scripted answers without a model (linear scale from 0 ms)",
            "ms",
            data["bench_subagents"]["max_ms"],
            data["bench_subagents"]["ticks_ms"],
            data["bench_subagents"]["rows"],
        ),
        "bench-tui": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "TERMINAL UI",
            "Terminal UI frame time",
            "Median milliseconds per frame at 100x30 (linear scale from 0 ms/f)",
            "ms/f",
            data["bench_tui"]["max_ms"],
            data["bench_tui"]["ticks_ms"],
            data["bench_tui"]["rows"],
        ),
        "bench-streaming": lambda th: build_bench_streaming(fonts, data, th),
        "bench-gpu": lambda th: build_bench_gpu(fonts, data, th),
    }

    written = []
    for name, fn in builders.items():
        for theme in ("light", "dark"):
            svg = fn(theme)
            dest = out / f"{name}-{theme}.svg"
            dest.write_text(svg, encoding="utf-8")
            written.append((dest.name, len(svg)))

    return written


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", default=str(Path(__file__).parent / "results.json"))
    parser.add_argument("--out", default=str(Path(__file__).parent / "charts"))
    parser.add_argument(
        "--fonts",
        default=os.environ.get(
            "PI_ASM_FONTS_DIR",
            "/home/vasanth/projects/lintlabs/justcallme/public/fonts",
        ),
    )
    args = parser.parse_args()
    written = generate_all(args.data, args.out, args.fonts)
    for name, size in written:
        print(f"{name}: {size} bytes")


if __name__ == "__main__":
    main()
