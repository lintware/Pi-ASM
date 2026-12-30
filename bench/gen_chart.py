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
    def __init__(self, fonts, width, height, theme_name, aria_label):
        self.fonts = fonts
        self.width = width
        self.height = height
        self.theme_name = theme_name
        self.t = THEMES[theme_name]
        self.aria_label = aria_label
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
        self.add_corner_dither()

    def add_corner_dither(self):
        cell = 5
        cw = 235
        ch = 115
        x0 = self.width - cw
        y0 = 0

        def density(c, r, cols, rows):
            nx = 1.0 - (c + 0.5) / cols
            ny = (r + 0.5) / rows
            dist = math.hypot(nx, ny)
            if dist >= 1.0:
                return 0.0
            return 0.56 * ((1.0 - dist) ** 1.55)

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
            return 0.04 + (0.76 - 0.04) * ((1.0 - u) ** 1.30)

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

    def rect(self, x, y, w, h, fill, rx=0, opacity=None, stroke=None, stroke_opacity=None, stroke_width=0):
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
        if stroke:
            attrs.append(f'stroke="{stroke}" stroke-width="{stroke_width}"')
            if stroke_opacity is not None:
                attrs.append(f'stroke-opacity="{stroke_opacity}"')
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

    def footer(self, source_text, y_rule):
        pad = 56
        self.line(pad, y_rule, self.width - pad, y_rule, self.t["rule"], 1.0, opacity=self.t["rule_opacity"])
        self.text(source_text, pad, y_rule + 28, "sans-400", 15, self.t["low"], tracking_em=-0.005)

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


def draw_header(c, eyebrow, headline):
    pad = 56
    w_brand = c.text_spans(
        [
            ("Pi", "sans-700", 18, c.t["high"], -0.03),
            ("-ASM", "sans-400", 18, c.t["high"], -0.02),
        ],
        pad,
        49,
    )
    dot_x = pad + w_brand + 16
    c.circle(dot_x, 43.5, 2.6, c.t["low"])
    c.text(eyebrow, dot_x + 11, 48.5, "mono-500", 14, c.t["low"], tracking_em=0.11)
    c.text(headline, pad, 100, "sans-600", 38, c.t["high"], tracking_em=-0.04)
    c.line(pad, 124, c.width - pad, 124, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])


def draw_series_key(c, items, x_left, baseline_y):
    cur_x = x_left
    for kind, label, font, color in items:
        sw, sh = 18, 10
        sy = baseline_y - 10
        if kind == "dither":
            c.dither_bar(cur_x, sy, sw, sh, cell=3)
        elif kind == "cpu":
            c.rect(cur_x, sy, sw, sh, c.t["cpu_bar"])
        else:
            c.rect(cur_x, sy, sw, sh, c.t["asm_bar"])
        w_txt = c.text(label, cur_x + sw + 8, baseline_y, font, 15, color)
        cur_x += sw + 8 + w_txt + 24


def build_hero(fonts, data, theme):
    w, h = 960, 480
    sz = data["size"]
    aria = (
        f"Pi-ASM disk footprint: Pi 1.4.0 npm install is {sz['pi_display']} {sz['pi_unit']} "
        f"vs Pi-ASM single binary {sz['asm_display']} {sz['asm_unit']} ({sz['headline']})."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "BINARY FOOTPRINT", f"Install size: {sz['headline']}")

    sq_y = 156
    sq_side = 240.0
    c.dither_square(pad, sq_y, sq_side, cell=5)

    rx = pad + sq_side + 60
    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-600", 20, c.t["low"], -0.02),
            ("npm install", "sans-400", 18, c.t["low"], -0.01),
        ],
        rx,
        sq_y + 24,
    )
    c.text_spans(
        [
            (sz["pi_display"], "mono-500", 52, c.t["low"], -0.03),
            (f" {sz['pi_unit']}", "mono-400", 24, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 80,
    )

    c.line(rx, sq_y + 104, w - pad, sq_y + 104, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])

    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 20, c.t["high"], -0.02),
            ("single binary", "sans-400", 18, c.t["low"], -0.01),
        ],
        rx,
        sq_y + 138,
    )
    c.text_spans(
        [
            (sz["asm_display"], "mono-600", 60, c.t["high"], -0.04),
            (f" {sz['asm_unit']}", "mono-400", 26, c.t["low"], 0.0),
        ],
        rx,
        sq_y + 198,
    )

    ratio = (sz["pi_mb"] * 1024.0) / sz["asm_kb"]
    speck = max(6.0, sq_side / math.sqrt(ratio))
    speck_y = sq_y + sq_side - speck
    c.rect(rx, speck_y - 2, speck, speck, c.t["asm_bar"])
    ax1 = rx + speck + 14
    ax2 = ax1 + 44
    ay = speck_y - 2 + speck / 2.0
    c.line(ax1 + 2, ay, ax2, ay, c.t["high"], 1.5)
    c.add_raw(
        f'<polyline points="{ax1 + 7:.2f},{ay - 4.5:.2f} {ax1:.2f},{ay:.2f} {ax1 + 7:.2f},{ay + 4.5:.2f}" '
        f'fill="none" stroke="{c.t["high"]}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    c.text("Pi-ASM at true scale", ax2 + 12, ay + 6, "sans-600", 18, c.t["high"], tracking_em=-0.02)

    c.footer("Pi 1.4.0 npm install vs Pi-ASM binary", h - 52)
    return c.render()


def build_readme_startup(fonts, data, theme):
    w, h = 960, 412
    st = data["readme_startup"]
    aria = (
        f"Cold start (--help): Pi 1.4.0 on Node 25.7 takes {st['pi_display']} vs "
        f"Pi-ASM {st['asm_display']} ({st['speedup']} faster). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "COLD START", f"Cold start (--help): {st['speedup']} faster")

    bar_x = pad
    max_bar_w = 660.0
    scale = max_bar_w / st["pi_ms"]
    bar_h = 35

    y1_head = 180
    c.text_spans(
        [
            ("Pi 1.4.0  ", "sans-600", 20, c.t["low"], -0.02),
            (data["meta"]["node_m3u"], "sans-400", 18, c.t["low"], -0.01),
        ],
        bar_x,
        y1_head,
    )
    y1_bar = 194
    c.line(bar_x, y1_bar - 4, bar_x, y1_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.dither_bar(bar_x, y1_bar, max_bar_w, bar_h, cell=5)
    c.text(st["pi_display"], bar_x + max_bar_w + 18, y1_bar + 25, "mono-400", 23, c.t["low"])

    y2_head = 278
    c.text_spans(
        [
            ("Pi-ASM  ", "sans-600", 20, c.t["high"], -0.02),
            ("ARM64 assembly", "sans-400", 18, c.t["low"], -0.01),
        ],
        bar_x,
        y2_head,
    )
    y2_bar = 292
    asm_w = max(4.0, st["asm_ms"] * scale)
    c.line(bar_x, y2_bar - 4, bar_x, y2_bar + bar_h + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.rect(bar_x, y2_bar, asm_w, bar_h, c.t["asm_bar"])
    c.text(st["asm_display"], bar_x + asm_w + 18, y2_bar + 27, "mono-600", 28, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_readme_memory(fonts, data, theme):
    mem = data["readme_memory"]
    rows = mem["rows"]
    w = 960
    pad = 56
    row_pitch = 96
    top_y = 186
    h = top_y + len(rows) * row_pitch + 66

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']}" for r in rows)
    aria = f"Peak memory (RSS) comparison on Apple M3 Ultra. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, "PEAK MEMORY", "Peak memory: up to 71.0x less RAM")

    draw_series_key(
        c,
        [
            ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
            ("asm", "Pi-ASM", "sans-600", c.t["high"]),
        ],
        pad,
        156,
    )

    bar_x = pad
    max_bar_w = 680.0
    scale = max_bar_w / mem["max_mb"]
    bh = 20

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(pad, ry - 12, w - pad, ry - 12, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 11, "sans-600", 18, c.t["high"], tracking_em=-0.02)
        if r["ratio"]:
            num, word = r["ratio"].split(" ", 1)
            c.text_spans(
                [
                    (num, "mono-600", 19, c.t["high"], -0.02),
                    (f" {word}", "sans-400", 15.5, c.t["low"], -0.01),
                ],
                w - pad,
                ry + 11,
                align="right",
            )
        by1 = ry + 22
        by2 = ry + 48
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(5.0, r["pi_mb"] * scale)
        w_asm = max(4.0, r["asm_mb"] * scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_display"], bar_x + w_pi + 14, by1 + 16, "mono-400", 17.5, c.t["low"])

        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 14, by2 + 16.5, "mono-600", 19, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_readme_subagents(fonts, data, theme):
    w, h = 960, 480
    s = data["readme_subagents"]
    aria = (
        f"4,096 subagents (scripted answers, no model involved): total time {s['time_pi_display']} "
        f"vs {s['time_asm_display']} ({s['time_speedup']}x faster), peak memory {s['mem_pi_display']} "
        f"vs {s['mem_asm_display']} ({s['mem_ratio']}x less). {data['meta']['machine_detail']}."
    )
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "CONCURRENT SUBAGENTS", f"4,096 subagents: {s['time_speedup']}x faster")

    c.text(
        "Started and collected (scripted answers, no model involved)",
        pad,
        158,
        "sans-400",
        18,
        c.t["low"],
        tracking_em=-0.01,
    )

    label_col = 112.0
    bar_x = pad + label_col
    max_bar_w = 570.0
    bh = 25

    panels = [
        (
            204,
            "TIME",
            s["time_pi_ms"],
            s["time_pi_display"],
            s["time_asm_ms"],
            s["time_asm_display"],
        ),
        (
            336,
            "PEAK MEMORY",
            s["mem_pi_mb"],
            s["mem_pi_display"],
            s["mem_asm_mb"],
            s["mem_asm_display"],
        ),
    ]

    for idx, (py, title, pi_v, pi_d, asm_v, asm_d) in enumerate(panels):
        if idx > 0:
            c.line(pad, py - 24, w - pad, py - 24, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
        c.text(title, pad, py, "mono-500", 14.5, c.t["low"], tracking_em=0.10)
        by1 = py + 16
        by2 = py + 52
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        c.text("Pi 1.4.0", pad, by1 + 19, "sans-500", 18, c.t["low"], tracking_em=-0.015)
        c.dither_bar(bar_x, by1, max_bar_w, bh, cell=5)
        c.text(pi_d, bar_x + max_bar_w + 16, by1 + 19, "mono-400", 20, c.t["low"])

        c.text("Pi-ASM", pad, by2 + 19, "sans-600", 18, c.t["high"], tracking_em=-0.015)
        asm_w = max(4.0, (asm_v / pi_v) * max_bar_w)
        c.rect(bar_x, by2, asm_w, bh, c.t["asm_bar"])
        c.text(asm_d, bar_x + asm_w + 16, by2 + 20, "mono-600", 22, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_readme_honest(fonts, data, theme):
    w, h = 960, 456
    ho = data["readme_honest"]
    rows = ho["rows"]
    summary = ", ".join(f"{r['label']} {r['display']}" for r in rows)
    aria = f"Where the speedup is smaller (over Pi 1.4.0, linear scale from 0): {summary}."
    c = SvgCanvas(fonts, w, h, theme, aria)
    pad = 56
    draw_header(c, "SMALLER GAINS", "Where the speedup is smaller")

    plot_x = 368.0
    plot_w = 456.0
    px_per_x = plot_w / ho["max_x"]
    row_h = 54
    top_y = 178
    bottom_y = top_y + len(rows) * row_h

    x1 = plot_x + 1.0 * px_per_x
    c.text("1x (Pi)", x1, top_y - 14, "mono-500", 15, c.t["low"], align="center")
    c.rect(plot_x, top_y - 4, x1 - plot_x, (bottom_y - top_y) + 8, c.t["zone"], opacity=c.t["zone_opacity"])
    c.line(plot_x, top_y - 4, plot_x, bottom_y + 4, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    c.line(x1, top_y - 4, x1, bottom_y + 4, c.t["ref_line"], 1.5, opacity=c.t["ref_line_opacity"], dash="4 4")

    for i, r in enumerate(rows):
        ry = top_y + i * row_h
        if i < len(rows) - 1:
            c.line(pad, ry + row_h, w - pad, ry + row_h, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], pad, ry + 34, "sans-500", 18.5, c.t["high"], tracking_em=-0.02)
        bw = r["val"] * px_per_x
        c.rect(plot_x, ry + 14, bw, 26, c.t["asm_bar"])
        c.text(r["display"], plot_x + bw + 14, ry + 34, "mono-600", 21, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_paired_group(fonts, data, theme, eyebrow, headline, note, max_val, rows):
    w = 960
    pad = 56
    row_pitch = 88
    top_y = 200 if note else 184
    h = top_y + len(rows) * row_pitch + 66

    summary = "; ".join(f"{r['label']}: {r['pi_display']} vs {r['asm_display']} ({r['speedup']})" for r in rows)
    aria = f"{headline}. {summary}. Lower is better."
    c = SvgCanvas(fonts, w, h, theme, aria)
    draw_header(c, eyebrow, headline)

    if note:
        c.text(note, pad, 152, "sans-400", 16.5, c.t["low"], tracking_em=-0.01)
        draw_series_key(
            c,
            [
                ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
                ("asm", "Pi-ASM", "sans-600", c.t["high"]),
            ],
            pad,
            178,
        )
    else:
        draw_series_key(
            c,
            [
                ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
                ("asm", "Pi-ASM", "sans-600", c.t["high"]),
            ],
            pad,
            156,
        )

    bar_x = pad
    max_bar_w = 676.0
    scale = max_bar_w / max_val
    bh = 20

    for i, r in enumerate(rows):
        ry = top_y + i * row_pitch
        if i > 0:
            c.line(pad, ry - 10, w - pad, ry - 10, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 11, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 18.5, c.t["high"], -0.02),
                (" faster", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 11,
            align="right",
        )
        by1 = ry + 21
        by2 = ry + 46
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_pi = max(5.0, r["pi"] * scale)
        w_asm = max(4.0, r["asm"] * scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_display"], bar_x + w_pi + 14, by1 + 15.5, "mono-400", 16.5, c.t["low"])

        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_display"], bar_x + w_asm + 14, by2 + 16, "mono-600", 17.5, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_bench_streaming(fonts, data, theme):
    w, h = 960, 616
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
    draw_header(c, "LOCAL TEST SERVER", "Local test server streaming (20 turns)")

    c.text(
        "Python loopback HTTP SSE server (not a remote model API)",
        pad,
        154,
        "sans-400",
        16.5,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_series_key(
        c,
        [
            ("dither", "Pi 1.4.0", "sans-400", c.t["low"]),
            ("asm", "Pi-ASM", "sans-600", c.t["high"]),
        ],
        pad,
        180,
    )

    bar_x = pad
    max_bar_w = 676.0
    bh = 15

    y = 216
    c.text("TOTAL TIME", bar_x, y, "mono-500", 13.5, c.t["low"], tracking_em=0.10)
    y += 18
    ms_scale = max_bar_w / st["latency_max_ms"]
    for i, r in enumerate(rows):
        ry = y + i * 74
        c.text(r["label"], bar_x, ry + 10, "sans-600", 17, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["speedup"], "mono-600", 18, c.t["high"], -0.02),
                (" faster", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 10,
            align="right",
        )
        by1, by2 = ry + 19, ry + 40
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_ms"] * ms_scale
        w_asm = r["asm_ms"] * ms_scale
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_ms_display"], bar_x + w_pi + 14, by1 + 12.5, "mono-400", 15.5, c.t["low"])
        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_ms_display"], bar_x + w_asm + 14, by2 + 13, "mono-600", 16.5, c.t["high"])

    y_mid = 398
    c.line(pad, y_mid - 16, w - pad, y_mid - 16, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text("PEAK MEMORY RSS", bar_x, y_mid + 4, "mono-500", 13.5, c.t["low"], tracking_em=0.10)
    y2 = y_mid + 22
    mb_scale = max_bar_w / st["memory_max_mb"]
    for i, r in enumerate(rows):
        ry = y2 + i * 74
        c.text(r["label"], bar_x, ry + 10, "sans-600", 17, c.t["high"], tracking_em=-0.02)
        c.text_spans(
            [
                (r["mem_ratio"], "mono-600", 18, c.t["high"], -0.02),
                (" less RAM", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 10,
            align="right",
        )
        by1, by2 = ry + 19, ry + 40
        c.line(bar_x, by1 - 2, bar_x, by2 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
        w_pi = r["pi_mb"] * mb_scale
        w_asm = max(4.0, r["asm_mb"] * mb_scale)
        c.dither_bar(bar_x, by1, w_pi, bh, cell=5)
        c.text(r["pi_mb_display"], bar_x + w_pi + 14, by1 + 12.5, "mono-400", 15.5, c.t["low"])
        c.rect(bar_x, by2, w_asm, bh, c.t["asm_bar"])
        c.text(r["asm_mb_display"], bar_x + w_asm + 14, by2 + 13, "mono-600", 16.5, c.t["high"])

    c.footer(data["meta"]["machine_detail"], h - 52)
    return c.render()


def build_bench_gpu(fonts, data, theme):
    w, h = 960, 706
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
        152,
        "sans-400",
        16.5,
        c.t["low"],
        tracking_em=-0.01,
    )
    draw_series_key(
        c,
        [
            ("dither", "Pi 1.4.0 (JS on CPU)", "sans-400", c.t["low"]),
            ("cpu", "Pi-ASM (CPU NEON)", "sans-500", c.t["mid"]),
            ("asm", "Pi-ASM (Metal 3 GPU)", "sans-600", c.t["high"]),
        ],
        pad,
        180,
    )

    bar_x = pad
    max_bar_w = 676.0
    scan_scale = max_bar_w / gpu["scan_max_ms"]
    bh = 15

    y = 216
    c.text("LARGE BUFFER SCANS (MS)", bar_x, y, "mono-500", 13.5, c.t["low"], tracking_em=0.10)
    y += 18
    for i, r in enumerate(scan_rows):
        ry = y + i * 94
        if i > 0:
            c.line(pad, ry - 10, w - pad, ry - 10, c.t["rule_subtle"], 1.0, opacity=c.t["rule_subtle_opacity"])
        c.text(r["label"], bar_x, ry + 11, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
        sp_num, sp_rest = r["speedup_vs_js"].split(" ", 1)
        c.text_spans(
            [
                (sp_num, "mono-600", 18, c.t["high"], -0.02),
                (f" {sp_rest}", "sans-400", 15, c.t["low"], -0.01),
            ],
            w - pad,
            ry + 11,
            align="right",
        )
        by1, by2, by3 = ry + 20, ry + 39, ry + 58
        c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])

        w_js = max(5.0, r["js_ms"] * scan_scale)
        w_cpu = max(4.0, r["cpu_ms"] * scan_scale)
        w_gpu = max(4.0, r["gpu_ms"] * scan_scale)
        c.dither_bar(bar_x, by1, w_js, bh, cell=5)
        c.text(r["js_display"], bar_x + w_js + 12, by1 + 12.5, "mono-400", 14.5, c.t["low"])
        c.rect(bar_x, by2, w_cpu, bh, c.t["cpu_bar"])
        c.text(r["cpu_display"], bar_x + w_cpu + 12, by2 + 12.5, "mono-400", 14.5, c.t["mid"])
        c.rect(bar_x, by3, w_gpu, bh, c.t["asm_bar"])
        c.text(r["gpu_display"], bar_x + w_gpu + 12, by3 + 12.5, "mono-600", 14.5, c.t["high"])

    y_hash = 530
    c.line(pad, y_hash - 16, w - pad, y_hash - 16, c.t["rule"], 1.0, opacity=c.t["rule_opacity"])
    c.text("BATCH FNV-1A HASH + SCORE (MS)", bar_x, y_hash + 4, "mono-500", 13.5, c.t["low"], tracking_em=0.10)
    ry = y_hash + 22
    c.text(hrow["label"], bar_x, ry + 11, "sans-600", 17.5, c.t["high"], tracking_em=-0.02)
    sp_num, sp_rest = hrow["speedup_vs_js"].split(" ", 1)
    c.text_spans(
        [
            (sp_num, "mono-600", 18, c.t["high"], -0.02),
            (f" {sp_rest}", "sans-400", 15, c.t["low"], -0.01),
        ],
        w - pad,
        ry + 11,
        align="right",
    )
    by1, by2, by3 = ry + 20, ry + 39, ry + 58
    c.line(bar_x, by1 - 2, bar_x, by3 + bh + 2, c.t["axis"], 1.5, opacity=c.t["axis_opacity"])
    hash_scale = max_bar_w / gpu["hash_max_ms"]
    w_js = max(5.0, hrow["js_ms"] * hash_scale)
    w_cpu = max(4.0, hrow["cpu_ms"] * hash_scale)
    w_gpu = max(4.0, hrow["gpu_ms"] * hash_scale)
    c.dither_bar(bar_x, by1, w_js, bh, cell=5)
    c.text(hrow["js_display"], bar_x + w_js + 12, by1 + 12.5, "mono-400", 14.5, c.t["low"])
    c.rect(bar_x, by2, w_cpu, bh, c.t["cpu_bar"])
    c.text(hrow["cpu_display"], bar_x + w_cpu + 12, by2 + 12.5, "mono-400", 14.5, c.t["mid"])
    c.rect(bar_x, by3, w_gpu, bh, c.t["asm_bar"])
    c.text(hrow["gpu_display"], bar_x + w_gpu + 12, by3 + 12.5, "mono-600", 14.5, c.t["high"])

    c.footer("Shared UMA buffers, median of 7 runs. CPU beats GPU on inputs <= 1 MB.", h - 52)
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
            None,
            data["bench_startup"]["max_ms"],
            data["bench_startup"]["rows"],
        ),
        "bench-tools": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "TOOLS, FILES AND SESSIONS",
            "Tools, files, and sessions",
            None,
            data["bench_tools"]["max_ms"],
            data["bench_tools"]["rows"],
        ),
        "bench-subagents": lambda th: build_paired_group(
            fonts,
            data,
            th,
            "AGENT LOOP AND SUBAGENTS",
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
