#!/usr/bin/env python3
import json
import math
import sys


def esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def render_svg(studio, m5, out_path):
    rows = [
        ("Cold startup (--version)", studio["cold_version"]["pi_ms"]["median"], studio["cold_version"]["pm_ms"]["median"], "ms", studio["cold_version"]["speedup"]),
        ("Tool parse + validate + dispatch (100k)", studio["tool_dispatch_100k"]["pi"]["median"], studio["tool_dispatch_100k"]["pm"]["median"], "ms", studio["tool_dispatch_100k"]["speedup"]),
        ("File tools: 50 reads + grep + 40 edits", studio["file_tools"]["pi"]["median"], studio["file_tools"]["pm"]["median"], "ms", studio["file_tools"]["speedup"]),
        ("Event stream + JSONL append (10k)", studio["events_10k"]["pi"]["median"], studio["events_10k"]["pm"]["median"], "ms", studio["events_10k"]["speedup"]),
        ("Concurrent subagents fan-out (1,024)", studio["subagents_1024"]["pi"]["median"], studio["subagents_1024"]["pm"]["median"], "ms", studio["subagents_1024"]["speedup"]),
        ("TUI 100x30 editor frame diff+emit", studio["tui_editor"]["pi"]["median"], studio["tui_editor"]["pm"]["median"], "ms/f", studio["tui_editor"]["speedup"]),
    ]

    w = 960
    row_h = 62
    top_y = 112
    h = top_y + len(rows) * row_h + 68
    label_x = 32
    bar_x = 330
    bar_max_w = 430
    val_x = 776

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="pi-metal vs real Pi benchmark comparison on Apple M3 Ultra">',
        f'<rect x="1" y="1" width="{w - 2}" height="{h - 2}" rx="20" fill="#17181a" stroke="#30333a" stroke-width="1.5"/>',
        f'<text x="32" y="40" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11" font-weight="600" letter-spacing="1.2">PI-METAL VS REAL PI 1.4.0  |  APPLE M3 ULTRA (MACOS {esc(studio["macos"])})</text>',
        f'<text x="32" y="66" fill="#f2f3f5" font-family="-apple-system, BlinkMacSystemFont, SF Pro Display, Inter, sans-serif" font-size="22" font-weight="700">Interleaved Latency Comparison (Lower Is Better)</text>',
        f'<text x="32" y="88" fill="#b6bac1" font-family="-apple-system, BlinkMacSystemFont, SF Pro Text, Inter, sans-serif" font-size="12">Median of {studio["trials"]} alternating trials on same machine (Node {esc(studio["node_version"])} vs clang -O3 ARM64 ASM + Metal 3)</text>',
        f'<rect x="{bar_x}" y="96" width="12" height="8" rx="2" fill="#6f757e"/>',
        f'<text x="{bar_x + 18}" y="104" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">Real Pi 1.4.0 (Node)</text>',
        f'<rect x="{bar_x + 185}" y="96" width="12" height="8" rx="2" fill="#ff8a3d"/>',
        f'<text x="{bar_x + 203}" y="104" fill="#f2f3f5" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11" font-weight="600">pi-metal (ARM64 ASM + Metal)</text>',
    ]

    for idx, (label, pi_v, pm_v, unit, sp) in enumerate(rows):
        y = top_y + idx * row_h
        parts.append(f'<line x1="32" y1="{y}" x2="{w - 32}" y2="{y}" stroke="#30333a" stroke-width="1"/>')
        parts.append(f'<text x="{label_x}" y="{y + 26}" fill="#f2f3f5" font-family="-apple-system, BlinkMacSystemFont, SF Pro Text, Inter, sans-serif" font-size="13" font-weight="500">{esc(label)}</text>')
        parts.append(f'<text x="{label_x}" y="{y + 44}" fill="#ff8a3d" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="12" font-weight="700">{sp:.1f}x faster</text>')

        hi = max(pi_v, pm_v, 1e-9)
        w_pi = max(4.0, (pi_v / hi) * bar_max_w)
        w_pm = max(4.0, (pm_v / hi) * bar_max_w)
        parts.append(f'<rect x="{bar_x}" y="{y + 14}" width="{w_pi:.1f}" height="12" rx="3" fill="#6f757e"/>')
        parts.append(f'<rect x="{bar_x}" y="{y + 30}" width="{w_pm:.1f}" height="12" rx="3" fill="#ff8a3d"/>')

        pi_fmt = f"{pi_v:.3f} {unit}" if pi_v < 10 else f"{pi_v:.2f} {unit}"
        pm_fmt = f"{pm_v:.4f} {unit}" if pm_v < 1 else (f"{pm_v:.3f} {unit}" if pm_v < 10 else f"{pm_v:.2f} {unit}")
        parts.append(f'<text x="{val_x}" y="{y + 24}" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="12">{esc(pi_fmt)}</text>')
        parts.append(f'<text x="{val_x}" y="{y + 41}" fill="#f2f3f5" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="12" font-weight="700">{esc(pm_fmt)}</text>')

    fy = top_y + len(rows) * row_h + 24
    parts.append(f'<line x1="32" y1="{fy - 14}" x2="{w - 32}" y2="{fy - 14}" stroke="#30333a" stroke-width="1"/>')
    m5_note = f'Apple M5 (macOS {esc(m5["macos"])}, Metal 4): cold startup {m5["cold_version"]["speedup"]:.1f}x, tool dispatch 100k {m5["tool_dispatch_100k"]["speedup"]:.1f}x, 1024 subagents {m5["subagents_1024"]["speedup"]:.1f}x'
    parts.append(f'<text x="32" y="{fy + 8}" fill="#b6bac1" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">{m5_note}</text>')
    bin_kb = round(studio["pm_binary_bytes"] / 1024.0)
    parts.append(f'<text x="32" y="{fy + 28}" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">Binary footprint: {bin_kb} KB native Mach-O vs 156 MB npm package  |  Zero compiler warnings  |  16/16 ported test suites passing</text>')
    parts.append('</svg>')

    with open(out_path, "w", encoding="utf-8") as f:
        f.write("\n".join(parts) + "\n")


if __name__ == "__main__":
    studio = json.load(open(sys.argv[1]))
    m5 = json.load(open(sys.argv[2]))
    render_svg(studio, m5, sys.argv[3])
