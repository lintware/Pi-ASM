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


BAYER8 = (
    (0, 32, 8, 40, 2, 34, 10, 42),
    (48, 16, 56, 24, 50, 18, 58, 26),
    (12, 44, 4, 36, 14, 46, 6, 38),
    (60, 28, 52, 20, 62, 30, 54, 22),
    (3, 35, 11, 43, 1, 33, 9, 41),
    (51, 19, 59, 27, 49, 17, 57, 25),
    (15, 47, 7, 39, 13, 45, 5, 37),
    (63, 31, 55, 23, 61, 29, 53, 21),
)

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
        "axis_opacity": "0.34",
        "bar_outline": "#0b0b0a",
        "bar_outline_opacity": "0.22",
        "bar_end": "#0b0b0a",
        "bar_end_opacity": "0.48",
        "ref_line": "#66645d",
        "ref_line_opacity": "0.85",
        "zone": "#0b0b0a",
        "zone_opacity": "0.04",
        "high": "#0b0b0a",
        "mid": "#4a4843",
        "low": "#66645d",
        "pixel": "#0b0b0a",
        "bar_pixel_opacity": "0.33",
        "corner_pixel_opacity": "0.22",
        "cpu_bar": "#8a877f",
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
        "axis": "#5a5f69",
        "axis_opacity": "1",
        "bar_outline": "#3a3e47",
        "bar_outline_opacity": "1",
        "bar_end": "#8b9099",
        "bar_end_opacity": "1",
        "ref_line": "#8b9099",
        "ref_line_opacity": "0.9",
        "zone": "#f2f3f5",
        "zone_opacity": "0.045",
        "high": "#f2f3f5",
        "mid": "#b6bac1",
        "low": "#8b9099",
        "pixel": "#b6bac1",
        "bar_pixel_opacity": "0.44",
        "corner_pixel_opacity": "0.28",
        "cpu_bar": "#8b9099",
        "asm_bar": "#f2f3f5",
    },
}

CANVAS_W = 680
PAD = 36


def bayer_path(x0, y0, width, height, cell, density_fn):
    cols = max(1, int(width // cell))
    rows = max(1, int(height // cell))
    parts = []
    for r in range(rows):
        row_b = BAYER8[r & 7]
        py = y0 + r * cell
        for c in range(cols):
            thresh = (row_b[c & 7] + 0.5) / 64.0
            if density_fn(c, r, cols, rows) > thresh:
                px = x0 + c * cell
                parts.append(f"M{px:g} {py:g}h{cell}v{cell}h-{cell}Z")
    return "".join(parts)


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
    def __init__(self, fonts, width, height, theme_name, aria_label, corner_w=175, corner_h=82):
        self.fonts = fonts
        self.width = width
        self.height = height
        self.theme_name = theme_name
        self.t = THEMES[theme_name]
        self.aria_label = aria_label
        self.min_font_size = 999.0
        self.defs = [
            f'<clipPath id="cardClip"><rect x="1" y="1" width="{width - 2}" height="{height - 2}" rx="11.5"/></clipPath>'
        ]
        self.glyph_ids = {}
        self.body = []
        self.bar_dither_parts = []
        self.body.append(
            f'<rect x="0.75" y="0.75" width="{width - 1.5}" height="{height - 1.5}" '
            f'rx="12" fill="{self.t["bg"]}" stroke="{self.t["border"]}" '
            f'stroke-opacity="{self.t["border_opacity"]}" stroke-width="1.25"/>'
        )
        self.add_corner_dither(corner_w, corner_h)

    def add_corner_dither(self, cw, ch):
        cell = 5
        x0 = self.width - cw
        y0 = 0

        def density(c, r, cols, rows):
            nx = 1.0 - (c + 0.5) / cols
            ny = (r + 0.5) / rows
            dist = math.hypot(nx, ny)
            if dist >= 1.0:
                return 0.0
            return 0.58 * ((1.0 - dist) ** 1.50)

        d = bayer_path(x0, y0, cw, ch, cell, density)
        if d:
            self.body.append(
                f'<path d="{d}" fill="{self.t["pixel"]}" '
                f'fill-opacity="{self.t["corner_pixel_opacity"]}" '
                f'shape-rendering="crispEdges" clip-path="url(#cardClip)"/>'
            )

    def dither_bar(self, x, y, w, h, cell=5):
        w_int = max(cell, round(w))
        h_int = max(cell, round(h))
        x_int = round(x)
        y_int = round(y)

        def density(c, r, cols, rows):
            u = c / (cols - 1) if cols > 1 else 0.0
            return 0.04 + (0.78 - 0.04) * ((1.0 - u) ** 1.35)

        d = bayer_path(x_int, y_int, w_int, h_int, cell, density)
        if d:
            self.bar_dither_parts.append(d)
        self.body.append(
            f'<rect x="{x_int + 0.5:.1f}" y="{y_int + 0.5:.1f}" '
            f'width="{max(1.0, w - 1.0):.1f}" height="{max(1.0, h - 1.0):.1f}" '
            f'fill="none" stroke="{self.t["bar_outline"]}" '
            f'stroke-opacity="{self.t["bar_outline_opacity"]}" stroke-width="1"/>'
        )
        end_x = x_int + w
        self.body.append(
            f'<line x1="{end_x:.2f}" y1="{y_int:.1f}" x2="{end_x:.2f}" y2="{y_int + h:.1f}" '
            f'stroke="{self.t["bar_end"]}" stroke-opacity="{self.t["bar_end_opacity"]}" stroke-width="1.5"/>'
        )

    def dither_square(self, x, y, side, cell=5):
        s_int = round(side)
        x_int = round(x)
        y_int = round(y)

        def density(c, r, cols, rows):
            ux = c / (cols - 1) if cols > 1 else 0.0
            uy = r / (rows - 1) if rows > 1 else 0.0
            u = ux * 0.65 + uy * 0.35
            return 0.04 + (0.78 - 0.04) * ((1.0 - u) ** 1.28)

        d = bayer_path(x_int, y_int, s_int, s_int, cell, density)
        if d:
            self.bar_dither_parts.append(d)
        self.body.append(
            f'<rect x="{x_int + 0.5:.1f}" y="{y_int + 0.5:.1f}" '
            f'width="{s_int - 1.0:.1f}" height="{s_int - 1.0:.1f}" '
            f'fill="none" stroke="{self.t["bar_outline"]}" '
            f'stroke-opacity="{self.t["bar_outline_opacity"]}" stroke-width="1"/>'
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
        self.min_font_size = min(self.min_font_size, size)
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

        if draw_x + width_px > self.width - 14:
            raise ValueError(
                f"Text overflow ({draw_x + width_px:.1f} > {self.width - 14}): {text!r} size={size}"
            )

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

    def footer(self, source_text, y_rule):
        self.line(PAD, y_rule, self.width - PAD, y_rule, self.t["rule"], 1.0, opacity=self.t["rule_opacity"])
        self.text(source_text, PAD, y_rule + 31, "sans-400", 21, self.t["low"], tracking_em=-0.01)

    def render(self):
        elements = list(self.body)
        if self.bar_dither_parts:
            dither_el = (
                f'<path d="{"".join(self.bar_dither_parts)}" fill="{self.t["pixel"]}" '
                f'fill-opacity="{self.t["bar_pixel_opacity"]}" shape-rendering="crispEdges"/>'
            )
            elements.insert(2, dither_el)
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" '
            f'viewBox="0 0 {self.width} {self.height}" '
            f'width="{self.width}" height="{self.height}" '
            f'role="img" aria-label="{escape(self.aria_label)}">\n'
            f'<title>{escape(self.aria_label)}</title>\n'
            f'<defs>{"".join(self.defs)}</defs>\n'
            + "\n".join(elements)
            + "\n</svg>\n"
        )


def draw_header(c, eyebrow, headline, show_brand=True, headline_size=34):
    if show_brand:
        w_brand = c.text_spans(
            [
                ("Pi", "sans-700", 21, c.t["high"], -0.03),
                ("-ASM", "sans-400", 21, c.t["high"], -0.02),
            ],
            PAD,
            48,
        )
        dot_x = PAD + w_brand + 14
        c.circle(dot_x, 41.5, 3.0, c.t["low"])
        c.text(eyebrow, dot_x + 12, 48, "mono-500", 21, c.t["low"], tracking_em=0.05)
    else:
        c.circle(PAD + 3.5, 41.5, 3.2, c.t["high"])
        c.text(eyebrow, PAD + 16, 48, "mono-500", 21, c.t["low"], tracking_em=0.06)

    c.text(headline, PAD, 98, "sans-600", headline_size, c.t["high"], tracking_em=-0.04)
    c.line(PAD, 120, c.width - PAD, 120, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])


def draw_series_key(c, items, x_left, baseline_y):
    cur_x = x_left
    for kind, label, font, color in items:
        sw, sh = 20, 12
        sy = baseline_y - 12
        if kind == "dither":
            c.dither_bar(cur_x, sy, sw, sh, cell=3)
        elif kind == "cpu":
            c.rect(cur_x, sy, sw, sh, c.t["cpu_bar"])
        else:
            c.rect(cur_x, sy, sw, sh, c.t["asm_bar"])
        w_txt = c.text(label, cur_x + sw + 8, baseline_y, font, 21, color, tracking_em=-0.015)
        cur_x += sw + 8 + w_txt + 22


def build_hero(fonts, data, theme):
    w, h = CANVAS_W, 456
    sz = data["size"]
    aria = (
        f"Pi-ASM disk footprint: Pi 1.4.0 npm install is {sz['pi_display']} {sz['pi_unit']} "
        f"vs Pi-ASM single binary {sz['asm_display']} {sz['asm_unit']} ({sz['headline']})."
    )
    c = SvgCanvas(fonts, w, h, theme, aria, corner_w=215, corner_h=82)
    draw_header(c, "BINARY FOOTPRINT", f"Install size: {sz['headline']}", show_brand=False, headline_size=34)

    sq_y = 148
    sq_side = 270.0
    c.dither_square(PAD, sq_y, sq_side, cell=5)

    rx = PAD + sq_side + 36
    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-600", 22, c.t["low"], -0.02),
            ("npm install", "sans-400", 21, c.t["low"], -0.015),
        ],
        rx,
        sq_y + 24,
    )
    c.text_spans(
        [
            (sz["pi_display"], "mono-500", 54, c.t["low"], -0.03),
            (f" {sz['pi_unit']}", "mono-400", 24, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 84,
    )

    c.line(rx, sq_y + 112, w - PAD, sq_y + 112, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])

    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 22, c.t["high"], -0.02),
            ("single binary", "sans-400", 21, c.t["low"], -0.015),
        ],
        rx,
        sq_y + 150,
    )
    c.text_spans(
        [
            (sz["asm_display"], "mono-600", 60, c.t["high"], -0.04),
            (f" {sz['asm_unit']}", "mono-400", 26, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 214,
    )

    ratio = (sz["pi_mb"] * 1024.0) / sz["asm_kb"]
    speck = max(6.5, sq_side / math.sqrt(ratio))
    speck_y = sq_y + sq_side - speck
    c.rect(rx, speck_y - 2, speck, speck, c.t["asm_bar"])
    ax1 = rx + speck + 10
    ax2 = ax1 + 32
    ay = speck_y - 2 + speck / 2.0
    c.line(ax1 + 2, ay, ax2, ay, c.t["high"], 1.5)
    c.add_raw(
        f'<polyline points="{ax1 + 7:.2f},{ay - 4.5:.2f} {ax1:.2f},{ay:.2f} {ax1 + 7:.2f},{ay + 4.5:.2f}" '
        f'fill="none" stroke="{c.t["high"]}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    c.text("Pi-ASM at true scale", ax2 + 10, ay + 7, "sans-600", 21, c.t["high"], tracking_em=-0.02)

    return c.render()


def build_readme_startup(fonts, data, theme):
    w, h = CANVAS_W, 424
    st = data["readme_startup"]
    aria = (
        f"Cold start (--help): Pi 1.4.0 on Node 25.7 takes {st['pi_display']} vs "
        f"Pi-ASM {st['asm_display']} ({st['speedup']} faster). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "COLD START", f"Cold start (--help): {st['speedup']} faster")

    bar_x = PAD
    max_bar_w = 452.0
    scale = max_bar_w / st["pi_ms"]
    bar_h = 35

    y1_head = 174
    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-600", 22, c.t["low"], -0.02),
            (data["meta"]["node_m3u"], "sans-400", 21, c.t["low"], -0.015),
        ],
        bar_x,
        y1_head,
    )
    y1_bar = 188
    c.line(bar_x, y1_bar - 4, bar_x, y1_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.dither_bar(bar_x, y1_bar, max_bar_w, bar_h, cell=5)
    c.text(st["pi_display"], bar_x + max_bar_w + 14, y1_bar + 25, "mono-400", 23, c.t["low"])

    y2_head = 278
    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 22, c.t["high"], -0.02),
            ("ARM64 assembly", "sans-400", 21, c.t["low"], -0.015),
        ],
        bar_x,
        y2_head,
    )
    y2_bar = 292
    asm_w = max(5.0, st["asm_ms"] * scale)
    c.line(bar_x, y2_bar - 4, bar_x, y2_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.rect(bar_x, y2_bar, asm_w, bar_h, c.t["asm_bar"])
    c.text(st["asm_display"], bar_x + asm_w + 14, y2_bar + 26, "mono-600", 26, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_readme_memory(fonts, data, theme):
    mem = data["readme_memory"]
    rows = mem["rows"]
    w = CANVAS_W
    row_pitch = 108
    top_y = 192
    h = top_y + len(rows) * row_pitch + 68

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']}" for r in rows)
    aria = f"Peak memory (RSS) comparison on Apple M3 Ultra. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "PEAK MEMORY", "Peak memory (RSS)")

    draw_series_key(
        c,
        [
            ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
            ("asm", "Pi-ASM", "sans-600", c.t["high"]),
        ],
        PAD,
        158,
    )

    bar_x = PAD
    max_bar_w = 468.0
    scale = max_bar_w / mem["max_mb"]
    bh = 20

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(PAD, ry - 14, w - PAD, ry - 14, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 14, "sans-600", 21, c.t["high"], tracking_em=-0.02)
        if r["ratio"]:
            num, word = r["ratio"].split(" ", 1)
            c.text_spans(
                [
                    (num, "mono-600", 22, c.t["high"], -0.02),
                    (f" {word}", "sans-400", 21, c.t["low"], -0.015),
                ],
                w - PAD,
                ry + 14,
                align="right",
            )
        by1 = ry + 26
        by2 = ry + 54
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(5.0, r["pi_mb"] * scale)
        w_asm = max(4.5, r["asm_mb"] * scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_display"], bar_x + w_pi + 12, by1 + 17, "mono-400", 21, c.t["low"])

        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 12, by2 + 17.5, "mono-600", 22, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_readme_subagents(fonts, data, theme):
    w, h = CANVAS_W, 502
    s = data["readme_subagents"]
    aria = (
        f"4,096 subagents (scripted answers, no model involved): total time {s['time_pi_display']} "
        f"vs {s['time_asm_display']} ({s['time_speedup']}x faster), peak memory {s['mem_pi_display']} "
        f"vs {s['mem_asm_display']} ({s['mem_ratio']}x less). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "SUBAGENTS", f"4,096 subagents: {s['time_speedup']}x faster")

    c.text(
        "Started and collected (scripted answers, no model involved)",
        PAD,
        158,
        "sans-400",
        21,
        c.t["low"],
        tracking_em=-0.02,
    )

    label_col = 92.0
    bar_x = PAD + label_col
    max_bar_w = 384.0
    bh = 25

    panels = [
        (
            210,
            "TIME",
            s["time_pi_ms"],
            s["time_pi_display"],
            s["time_asm_ms"],
            s["time_asm_display"],
        ),
        (
            346,
            "PEAK MEMORY",
            s["mem_pi_mb"],
            s["mem_pi_display"],
            s["mem_asm_mb"],
            s["mem_asm_display"],
        ),
    ]

    for idx, (py, title, pi_v, pi_d, asm_v, asm_d) in enumerate(panels):
        if idx > 0:
            c.line(PAD, py - 26, w - PAD, py - 26, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
        c.text(title, PAD, py, "mono-500", 21, c.t["low"], tracking_em=0.04)
        by1 = py + 16
        by2 = py + 52
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        c.text("Pi 1.4.0", PAD, by1 + 20, "sans-500", 21, c.t["low"], tracking_em=-0.02)
        c.dither_bar(bar_x, by1, max_bar_w, bh, cell=5)
        c.text(pi_d, bar_x + max_bar_w + 14, by1 + 20, "mono-400", 21, c.t["low"])

        c.text("Pi-ASM", PAD, by2 + 20, "sans-600", 21, c.t["high"], tracking_em=-0.02)
        asm_w = max(5.0, (asm_v / pi_v) * max_bar_w)
        c.rect(bar_x, by2, asm_w, bh, c.t["asm_bar"])
        c.text(asm_d, bar_x + asm_w + 14, by2 + 21, "mono-600", 22, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_readme_honest(fonts, data, theme):
    w, h = CANVAS_W, 474
    ho = data["readme_honest"]
    rows = ho["rows"]
    summary = ", ".join(f"{r['label']} {r['display']}" for r in rows)
    aria = f"Where the speedup is smaller (over Pi 1.4.0, linear scale from 0): {summary}."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "SMALLER GAINS", "Where the speedup is smaller")

    plot_x = 304.0
    plot_w = 264.0
    px_per_x = plot_w / ho["max_x"]
    row_h = 56
    top_y = 182
    bottom_y = top_y + len(rows) * row_h

    x1 = plot_x + 1.0 * px_per_x
    c.text("1x (Pi)", x1, top_y - 16, "mono-500", 21, c.t["low"], align="center")
    c.rect(plot_x, top_y - 4, x1 - plot_x, (bottom_y - top_y) + 8, c.t["zone"], opacity=c.t["zone_opacity"])
    c.line(plot_x, top_y - 4, plot_x, bottom_y + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.line(x1, top_y - 4, x1, bottom_y + 4, c.t["ref_line"], 1.5, opacity=c.t["ref_line_opacity"], dash="4 4")

    for i, r in enumerate(rows):
        ry = top_y + i * row_h
        if i < len(rows) - 1:
            c.line(PAD, ry + row_h, w - PAD, ry + row_h, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], PAD, ry + 35, "sans-500", 21, c.t["high"], tracking_em=-0.025)
        bw = r["val"] * px_per_x
        c.rect(plot_x, ry + 15, bw, 26, c.t["asm_bar"])
        c.text(r["display"], plot_x + bw + 12, ry + 35, "mono-600", 22, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_paired_group(fonts, data, theme, eyebrow, headline, note, max_val, rows, max_bar_w=448.0):
    w = CANVAS_W
    row_pitch = 102
    top_y = 222 if note else 192
    h = top_y + len(rows) * row_pitch + 68

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']} ({r['speedup']})" for r in rows)
    aria = f"{headline}. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, eyebrow, headline)

    if note:
        c.text(note, PAD, 156, "sans-400", 21, c.t["low"], tracking_em=-0.015)
        draw_series_key(
            c,
            [
                ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
                ("asm", "Pi-ASM", "sans-600", c.t["high"]),
            ],
            PAD,
            190,
        )
    else:
        draw_series_key(
            c,
            [
                ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
                ("asm", "Pi-ASM", "sans-600", c.t["high"]),
            ],
            PAD,
            158,
        )

    bar_x = PAD
    scale = max_bar_w / max_val
    bh = 20

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(PAD, ry - 12, w - PAD, ry - 12, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 13, "sans-600", 21, c.t["high"], tracking_em=-0.025)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 21, c.t["high"], -0.02),
                (" faster", "sans-400", 21, c.t["low"], -0.02),
            ],
            w - PAD,
            ry + 13,
            align="right",
        )
        by1 = ry + 25
        by2 = ry + 52
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(5.0, r["pi"] * scale)
        w_asm = max(4.5, r["asm"] * scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_display"], bar_x + w_pi + 12, by1 + 17, "mono-400", 21, c.t["low"])

        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 12, by2 + 17.5, "mono-600", 21, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_bench_streaming(fonts, data, theme):
    w, h = CANVAS_W, 744
    st = data["bench_streaming"]
    rows = st["rows"]
    summary = "; ".join(
        f"{r['label']}: {r['pi_ms_display']} vs {r['asm_ms_display']} ({r['speedup']}), "
        f"{r['pi_mb_display']} vs {r['asm_mb_display']} ({r['mem_ratio']} less RAM)"
        for r in rows
    )
    aria = f"Local test server streaming (20 turns, Python loopback HTTP server, not a remote model API). {summary}."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "LOCAL SERVER", "Local test server streaming (20 turns)", headline_size=31)

    c.text(
        "Python loopback HTTP server (not a remote model API)",
        PAD,
        156,
        "sans-400",
        21,
        c.t["low"],
        tracking_em=-0.02,
    )
    draw_series_key(
        c,
        [
            ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
            ("asm", "Pi-ASM", "sans-600", c.t["high"]),
        ],
        PAD,
        190,
    )

    bar_x = PAD
    max_bar_w = 452.0
    bh = 20

    y = 232
    c.text("TOTAL TIME", bar_x, y, "mono-500", 21, c.t["low"], tracking_em=0.04)
    y += 22
    ms_scale = max_bar_w / st["latency_max_ms"]
    short_labels = ["OpenAI SSE (20 turns)", "Anthropic SSE (20 turns)"]
    for i, (r, lbl) in enumerate(zip(rows, short_labels)):
        ry = y + i * 96
        c.text(lbl, bar_x, ry + 13, "sans-600", 21, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 21, c.t["high"], -0.02),
                (" faster", "sans-400", 21, c.t["low"], -0.02),
            ],
            w - PAD,
            ry + 13,
            align="right",
        )
        by1, by2 = ry + 24, ry + 50
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_ms"] * ms_scale
        w_asm = r["asm_ms"] * ms_scale
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_ms_display"], bar_x + w_pi + 12, by1 + 17, "mono-400", 21, c.t["low"])
        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_ms_display"], bar_x + w_asm + 12, by2 + 17.5, "mono-600", 21, c.t["high"])

    y_mid = 466
    c.line(PAD, y_mid - 22, w - PAD, y_mid - 22, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text("PEAK MEMORY RSS", bar_x, y_mid + 4, "mono-500", 21, c.t["low"], tracking_em=0.04)
    y2 = y_mid + 26
    mb_scale = max_bar_w / st["memory_max_mb"]
    for i, (r, lbl) in enumerate(zip(rows, short_labels)):
        ry = y2 + i * 96
        c.text(lbl, bar_x, ry + 13, "sans-600", 21, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["mem_ratio"], "mono-600", 21, c.t["high"], -0.02),
                (" less RAM", "sans-400", 21, c.t["low"], -0.02),
            ],
            w - PAD,
            ry + 13,
            align="right",
        )
        by1, by2 = ry + 24, ry + 50
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_mb"] * mb_scale
        w_asm = max(5.0, r["asm_mb"] * mb_scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_mb_display"], bar_x + w_pi + 12, by1 + 17, "mono-400", 21, c.t["low"])
        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_mb_display"], bar_x + w_asm + 12, by2 + 17.5, "mono-600", 21, c.t["high"])

    c.footer("Apple M3 Ultra, median of 7 alternating runs", h - 56)
    return c.render()


def build_bench_gpu(fonts, data, theme):
    w, h = CANVAS_W, 892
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
    draw_header(c, "METAL 3 GPU", "Metal 3 GPU vs CPU (M3 Ultra)", headline_size=33)

    c.text(
        "Metal 3 GPU vs JavaScript on CPU and Pi-ASM CPU NEON",
        PAD,
        156,
        "sans-400",
        21,
        c.t["low"],
        tracking_em=-0.02,
    )
    draw_series_key(
        c,
        [
            ("dither", "JS CPU", "sans-400", c.t["low"]),
            ("cpu", "CPU NEON", "sans-500", c.t["mid"]),
            ("asm", "Metal 3 GPU", "sans-600", c.t["high"]),
        ],
        PAD,
        192,
    )

    bar_x = PAD
    max_bar_w = 440.0
    scan_scale = max_bar_w / gpu["scan_max_ms"]
    bh = 20

    y = 234
    c.text("LARGE BUFFER SCANS", bar_x, y, "mono-500", 21, c.t["low"], tracking_em=0.04)
    y += 22
    for i, r in enumerate(scan_rows):
        ry = y + i * 124
        if i > 0:
            c.line(PAD, ry - 14, w - PAD, ry - 14, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 13, "sans-600", 21, c.t["high"], tracking_em=-0.02)
        sp_num, sp_rest = r["speedup_vs_js"].split(" ", 1)
        c.text_spans(
            [
                (sp_num, "mono-600", 21, c.t["high"], -0.02),
                (f" {sp_rest}", "sans-400", 21, c.t["low"], -0.02),
            ],
            w - PAD,
            ry + 13,
            align="right",
        )
        by1, by2, by3 = ry + 24, ry + 50, ry + 76
        c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_js = max(5.0, r["js_ms"] * scan_scale)
        w_cpu = max(4.5, r["cpu_ms"] * scan_scale)
        w_gpu = max(4.5, r["gpu_ms"] * scan_scale)
        c.dither_bar(bar_x, by1, w_js, bh, cell=5)
        c.text(r["js_display"], bar_x + w_js + 12, by1 + 17, "mono-400", 21, c.t["low"])
        c.rect(bar_x, by2, w_cpu, bh, c.t["cpu_bar"])
        c.text(r["cpu_display"], bar_x + w_cpu + 12, by2 + 17, "mono-400", 21, c.t["mid"])
        c.rect(bar_x, by3, w_gpu, bh, c.t["asm_bar"])
        c.text(r["gpu_display"], bar_x + w_gpu + 12, by3 + 17.5, "mono-600", 21, c.t["high"])

    y_hash = 656
    c.line(PAD, y_hash - 20, w - PAD, y_hash - 20, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text("BATCH FNV-1A HASH + SCORE", bar_x, y_hash + 4, "mono-500", 21, c.t["low"], tracking_em=0.04)
    ry = y_hash + 26
    c.text("65,536 docs (64 MB)", bar_x, ry + 13, "sans-600", 21, c.t["high"], tracking_em=-0.02)
    sp_num, sp_rest = hrow["speedup_vs_js"].split(" ", 1)
    c.text_spans(
        [
            (sp_num, "mono-600", 21, c.t["high"], -0.02),
            (f" {sp_rest}", "sans-400", 21, c.t["low"], -0.02),
        ],
        w - PAD,
        ry + 13,
        align="right",
    )
    by1, by2, by3 = ry + 24, ry + 50, ry + 76
    c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    hash_scale = max_bar_w / gpu["hash_max_ms"]
    w_js = max(5.0, hrow["js_ms"] * hash_scale)
    w_cpu = max(4.5, hrow["cpu_ms"] * hash_scale)
    w_gpu = max(4.5, hrow["gpu_ms"] * hash_scale)
    c.dither_bar(bar_x, by1, w_js, bh, cell=5)
    c.text(hrow["js_display"], bar_x + w_js + 12, by1 + 17, "mono-400", 21, c.t["low"])
    c.rect(bar_x, by2, w_cpu, bh, c.t["cpu_bar"])
    c.text(hrow["cpu_display"], bar_x + w_cpu + 12, by2 + 17, "mono-400", 21, c.t["mid"])
    c.rect(bar_x, by3, w_gpu, bh, c.t["asm_bar"])
    c.text(hrow["gpu_display"], bar_x + w_gpu + 12, by3 + 17.5, "mono-600", 21, c.t["high"])

    c.footer("Shared UMA buffers, 7 runs. CPU wins grep <= 1 MB.", h - 56)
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
            "STARTUP",
            "Startup and RPC boot",
            None,
            data["bench_startup"]["max_ms"],
            data["bench_startup"]["rows"],
        ),
        "bench-tools": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "TOOLS",
            "Tools, files, and sessions",
            None,
            data["bench_tools"]["max_ms"],
            data["bench_tools"]["rows"],
        ),
        "bench-subagents": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "SUBAGENTS",
            "Agent loop and subagents",
            "Scripted answers, no model involved",
            data["bench_subagents"]["max_ms"],
            data["bench_subagents"]["rows"],
        ),
        "bench-tui": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "TERMINAL UI",
            "Terminal UI frame time",
            None,
            data["bench_tui"]["max_ms"],
            data["bench_tui"]["rows"],
            max_bar_w=432.0,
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
