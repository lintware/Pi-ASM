#!/usr/bin/env python3
import json
import statistics
import sys


def esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def fmt_val(v, unit):
    if v >= 100:
        return f"{v:.1f} {unit}"
    if v >= 10:
        return f"{v:.2f} {unit}"
    if v >= 1:
        return f"{v:.3f} {unit}"
    return f"{v:.4f} {unit}"


def med_metal_multi(samples_pi, samples_pm):
    pi_v = statistics.median(s["multi_grep_8pat_64m"]["js_ms"] for s in samples_pi)
    pm_v = statistics.median(s["multi_grep_8pat_64m"]["metal_ms"] for s in samples_pm)
    return pi_v, pm_v, round(pi_v / pm_v, 1) if pm_v > 0 else 0.0


def med_metal_hash64k(samples_pi, samples_pm):
    pi_v = statistics.median(s["batch_hash"][-1]["js_ms"] for s in samples_pi)
    pm_v = statistics.median(s["batch_hash"][-1]["metal_ms"] for s in samples_pm)
    return pi_v, pm_v, round(pi_v / pm_v, 1) if pm_v > 0 else 0.0


def med_micro(samples, name):
    vals = []
    for s in samples:
        for r in s["results"]:
            if r["name"] == name:
                vals.append(r["ns_per_op"])
    return statistics.median(vals)


def render_svg(studio, m5, out_path):
    m8_pi, m8_pm, m8_sp = med_metal_multi(studio["metal_pi"], studio["metal_pm"])
    h64_pi, h64_pm, h64_sp = med_metal_hash64k(studio["metal_pi"], studio["metal_pm"])
    m5_h64_pi, m5_h64_pm, m5_h64_sp = med_metal_hash64k(m5["metal_pi"], m5["metal_pm"])
    studio_lk = med_micro(studio["pm_micro"], "tool_table_lookup_asm")
    m5_lk = med_micro(m5["pm_micro"], "tool_table_lookup_asm")

    rows = [
        ("Cold CLI startup (--version)", studio["cold_version"]["pi_ms"]["median"], studio["cold_version"]["pm_ms"]["median"], "ms", studio["cold_version"]["speedup"]),
        ("Tool parse + validate + dispatch (100k)", studio["tool_dispatch_100k"]["pi"]["median"], studio["tool_dispatch_100k"]["pm"]["median"], "ms", studio["tool_dispatch_100k"]["speedup"]),
        ("Directory walk ls + find (2,000 files)", studio["dir_walk_large"]["pi"]["median"], studio["dir_walk_large"]["pm"]["median"], "ms", studio["dir_walk_large"]["speedup"]),
        ("Multi-file edit + diff + revert (180 hunks)", studio["multi_edit"]["pi"]["median"], studio["multi_edit"]["pm"]["median"], "ms", studio["multi_edit"]["speedup"]),
        ("Subprocess bash round-trip (20 execs)", studio["bash_exec"]["pi"]["median"], studio["bash_exec"]["pm"]["median"], "ms", studio["bash_exec"]["speedup"]),
        ("Live RPC JSONL pipe round-trip (50 msgs)", studio["rpc_roundtrip"]["pi"]["median"], studio["rpc_roundtrip"]["pm"]["median"], "ms", studio["rpc_roundtrip"]["speedup"]),
        ("Live OpenAI SSE stream + tool_call (20)", studio["stream_api_openai"]["pi"]["median"], studio["stream_api_openai"]["pm"]["median"], "ms", studio["stream_api_openai"]["speedup"]),
        ("Live Anthropic SSE stream + tool_use (20)", studio["stream_api_anthropic"]["pi"]["median"], studio["stream_api_anthropic"]["pm"]["median"], "ms", studio["stream_api_anthropic"]["speedup"]),
        ("Session reload + branch + compact (500)", studio["session_tree"]["pi"]["median"], studio["session_tree"]["pm"]["median"], "ms", studio["session_tree"]["speedup"]),
        ("Sustained agent loop (1,000 turns)", studio["multi_turn_1000"]["pi"]["median"], studio["multi_turn_1000"]["pm"]["median"], "ms", studio["multi_turn_1000"]["speedup"]),
        ("Concurrent subagents fan-out (4,096)", studio["subagents_4096"]["pi"]["median"], studio["subagents_4096"]["pm"]["median"], "ms", studio["subagents_4096"]["speedup"]),
        ("TUI 10k-line scroll (300 frames, 100x30)", studio["tui_scroll"]["pi"]["median"], studio["tui_scroll"]["pm"]["median"], "ms/f", studio["tui_scroll"]["speedup"]),
        ("Metal 3 GPU 8-pattern grep (64 MB UMA)", m8_pi, m8_pm, "ms", m8_sp),
        ("Metal 3 GPU batch FNV-1a + score (64k docs)", h64_pi, h64_pm, "ms", h64_sp),
    ]

    w = 960
    row_h = 54
    top_y = 114
    h = top_y + len(rows) * row_h + 76
    label_x = 32
    bar_x = 356
    bar_max_w = 396
    val_x = 768

    bin_kb = studio["pm_binary_bytes"] / 1024.0
    gz_kb = studio["pm_binary_gzip9_bytes"] / 1024.0

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="Pi-ASM vs real Pi 1.4.0 interleaved benchmark comparison on Apple M3 Ultra and M5">',
        f'<rect x="1" y="1" width="{w - 2}" height="{h - 2}" rx="20" fill="#17181a" stroke="#30333a" stroke-width="1.5"/>',
        f'<text x="32" y="38" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11" font-weight="600" letter-spacing="1.2">PI-ASM VS REAL PI 1.4.0  |  APPLE M3 ULTRA (MACOS {esc(studio["macos"])}, METAL 3)</text>',
        f'<text x="32" y="64" fill="#f2f3f5" font-family="-apple-system, BlinkMacSystemFont, SF Pro Display, Inter, sans-serif" font-size="22" font-weight="700">Expanded Interleaved Latency Suite (Lower Is Better)</text>',
        f'<text x="32" y="85" fill="#b6bac1" font-family="-apple-system, BlinkMacSystemFont, SF Pro Text, Inter, sans-serif" font-size="12">Median of {studio["trials"]} strictly alternating trials ({studio.get("warmup", 1)} warmup) on same machine (Node {esc(studio["node_version"])} vs {bin_kb:.1f} KB pure ARM64 ASM)</text>',
        f'<rect x="{bar_x}" y="95" width="12" height="8" rx="2" fill="#6f757e"/>',
        f'<text x="{bar_x + 18}" y="103" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">Real Pi 1.4.0 (Node)</text>',
        f'<rect x="{bar_x + 190}" y="95" width="12" height="8" rx="2" fill="#ff8a3d"/>',
        f'<text x="{bar_x + 208}" y="103" fill="#f2f3f5" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11" font-weight="600">Pi-ASM (Pure ARM64 ASM + Metal)</text>',
    ]

    for idx, (label, pi_v, pm_v, unit, sp) in enumerate(rows):
        y = top_y + idx * row_h
        parts.append(f'<line x1="32" y1="{y}" x2="{w - 32}" y2="{y}" stroke="#30333a" stroke-width="1"/>')
        parts.append(f'<text x="{label_x}" y="{y + 23}" fill="#f2f3f5" font-family="-apple-system, BlinkMacSystemFont, SF Pro Text, Inter, sans-serif" font-size="12.5" font-weight="500">{esc(label)}</text>')
        sp_txt = f"{sp:.1f}x faster" if sp >= 1.0 else f"{sp:.2f}x"
        parts.append(f'<text x="{label_x}" y="{y + 40}" fill="#ff8a3d" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11.5" font-weight="700">{esc(sp_txt)}</text>')

        hi = max(pi_v, pm_v, 1e-9)
        w_pi = max(4.0, (pi_v / hi) * bar_max_w)
        w_pm = max(4.0, (pm_v / hi) * bar_max_w)
        parts.append(f'<rect x="{bar_x}" y="{y + 12}" width="{w_pi:.1f}" height="11" rx="3" fill="#6f757e"/>')
        parts.append(f'<rect x="{bar_x}" y="{y + 27}" width="{w_pm:.1f}" height="11" rx="3" fill="#ff8a3d"/>')

        parts.append(f'<text x="{val_x}" y="{y + 22}" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11.5">{esc(fmt_val(pi_v, unit))}</text>')
        parts.append(f'<text x="{val_x}" y="{y + 37}" fill="#f2f3f5" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11.5" font-weight="700">{esc(fmt_val(pm_v, unit))}</text>')

    fy = top_y + len(rows) * row_h + 24
    parts.append(f'<line x1="32" y1="{fy - 14}" x2="{w - 32}" y2="{fy - 14}" stroke="#30333a" stroke-width="1"/>')
    m5_note = (
        f'Apple M5 (macOS {esc(m5["macos"])}, Metal 4): cold {m5["cold_version"]["speedup"]:.1f}x, '
        f'SSE API {m5["stream_api_openai"]["speedup"]:.1f}x, 4,096 subagents {m5["subagents_4096"]["speedup"]:.1f}x, '
        f'lookup {m5_lk:.2f} ns, 64k hash {m5_h64_sp:.0f}x'
    )
    parts.append(f'<text x="32" y="{fy + 8}" fill="#b6bac1" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">{m5_note}</text>')
    parts.append(
        f'<text x="32" y="{fy + 29}" fill="#8b9099" font-family="ui-monospace, SF Mono, Menlo, monospace" font-size="11">'
        f'Binary: {bin_kb:.1f} KB Mach-O ({gz_kb:.1f} KB gzip-9) vs 156 MB npm  |  0 C/ObjC in src/  |  M3U lookup {studio_lk:.2f} ns  |  21/21 tests</text>'
    )
    parts.append('</svg>')

    with open(out_path, "w", encoding="utf-8") as f:
        f.write("\n".join(parts) + "\n")


if __name__ == "__main__":
    studio = json.load(open(sys.argv[1]))
    m5 = json.load(open(sys.argv[2]))
    render_svg(studio, m5, sys.argv[3])
