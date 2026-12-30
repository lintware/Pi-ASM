#!/usr/bin/env python3
import gzip
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time

WARMUP = int(os.environ.get("PM_WARMUP", "1"))
TRIALS = int(os.environ.get("PM_TRIALS", "7"))
PM_BIN = os.path.abspath(sys.argv[1])
PM_BENCH = os.path.abspath(sys.argv[2])
PI_ROOT = os.path.abspath(sys.argv[3])
PI_WORKLOAD = os.path.abspath(sys.argv[4])
NODE_BIN = os.environ.get("NODE_BIN", "/opt/homebrew/bin/node")
PI_CLI = os.path.join(PI_ROOT, "dist/bundle/cli.js")
ENV = dict(os.environ)
ENV["PI_PKG_ROOT"] = PI_ROOT
ENV["PATH"] = os.path.expanduser("~/.pi/agent/bin") + ":/opt/homebrew/bin:/usr/local/bin:" + ENV.get("PATH", "")


def build_sse_payloads():
    oa = []
    for i in range(32):
        oa.append(
            f'data: {{"id":"c1","object":"chat.completion.chunk","created":1,"model":"m","choices":[{{"index":0,"delta":{{"content":"tok_{i:02d} "}},"finish_reason":null}}]}}\n\n'
        )
    oa.append(
        'data: {"id":"c1","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"tool_calls":[{"index":0,"id":"call_1","type":"function","function":{"name":"read","arguments":"{\\"path\\":\\"Makefile\\","}}]},"finish_reason":null}]}\n\n'
    )
    oa.append(
        'data: {"id":"c1","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"tool_calls":[{"index":0,"function":{"arguments":"\\"limit\\":2}"}}]},"finish_reason":"tool_calls"}]}\n\n'
    )
    oa.append("data: [DONE]\n\n")

    an = [
        'event: message_start\ndata: {"type":"message_start","message":{"id":"m1","type":"message","role":"assistant","content":[],"model":"m","stop_reason":null,"usage":{"input_tokens":10,"output_tokens":1}}}\n\n',
        'event: content_block_start\ndata: {"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}\n\n',
    ]
    for i in range(32):
        an.append(
            f'event: content_block_delta\ndata: {{"type":"content_block_delta","index":0,"delta":{{"type":"text_delta","text":"tok_{i:02d} "}}}}\n\n'
        )
    an.extend([
        'event: content_block_stop\ndata: {"type":"content_block_stop","index":0}\n\n',
        'event: content_block_start\ndata: {"type":"content_block_start","index":1,"content_block":{"type":"tool_use","id":"toolu_1","name":"read","input":{}}}\n\n',
        'event: content_block_delta\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"{\\"path\\":\\"Makefile\\","}}\n\n',
        'event: content_block_delta\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"\\"limit\\":2}"}}\n\n',
        'event: content_block_stop\ndata: {"type":"content_block_stop","index":1}\n\n',
        'event: message_delta\ndata: {"type":"message_delta","delta":{"stop_reason":"tool_use"},"usage":{"output_tokens":42}}\n\n',
        'event: message_stop\ndata: {"type":"message_stop"}\n\n',
    ])
    return "".join(oa).encode("utf-8"), "".join(an).encode("utf-8")


def start_sse_loopback():
    oa_bytes, an_bytes = build_sse_payloads()

    class SseHandler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"
        disable_nagle_algorithm = True

        def log_message(self, format, *args):
            pass

        def do_POST(self):
            clen = int(self.headers.get("Content-Length", "0"))
            if clen > 0:
                self.rfile.read(clen)
            body = an_bytes if "messages" in self.path else oa_bytes
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Cache-Control", "no-cache")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(body)
            self.wfile.flush()

    class FastServer(ThreadingHTTPServer):
        allow_reuse_address = True
        daemon_threads = True

    srv = FastServer(("127.0.0.1", 0), SseHandler)
    th = threading.Thread(target=srv.serve_forever, daemon=True)
    th.start()
    return srv, srv.server_address[1]


def run_timed_cmd(cmd):
    t0 = time.perf_counter()
    p = subprocess.run(["/usr/bin/time", "-l"] + cmd, capture_output=True, text=True, env=ENV)
    dt_ms = (time.perf_counter() - t0) * 1000.0
    if p.returncode != 0:
        raise RuntimeError(f"Command failed ({p.returncode}): {cmd}\nSTDERR:\n{p.stderr}\nSTDOUT:\n{p.stdout}")
    rss_bytes = 0
    for line in p.stderr.splitlines():
        if "maximum resident set size" in line:
            parts = line.strip().split()
            if parts and parts[0].isdigit():
                rss_bytes = int(parts[0])
                break
    return dt_ms, rss_bytes, p.stdout.strip()


def stats(vals):
    return {
        "median": round(statistics.median(vals), 4),
        "min": round(min(vals), 4),
        "max": round(max(vals), 4),
        "samples": [round(v, 4) for v in vals],
    }


def interleave_cli(name, pi_cmd, pm_cmd):
    for _ in range(WARMUP):
        _, _, o_pi = run_timed_cmd(pi_cmd)
        _, _, o_pm = run_timed_cmd(pm_cmd)
        assert o_pi and o_pm, f"empty warmup output in {name}"
    pi_ms, pm_ms, pi_rss, pm_rss = [], [], [], []
    for _ in range(TRIALS):
        t_pi, r_pi, o_pi = run_timed_cmd(pi_cmd)
        t_pm, r_pm, o_pm = run_timed_cmd(pm_cmd)
        assert o_pi and o_pm, f"empty output in {name}"
        pi_ms.append(t_pi)
        pm_ms.append(t_pm)
        pi_rss.append(r_pi / 1024.0)
        pm_rss.append(r_pm / 1024.0)
    med_pi = statistics.median(pi_ms)
    med_pm = statistics.median(pm_ms)
    return {
        "name": name,
        "pi_ms": stats(pi_ms),
        "pm_ms": stats(pm_ms),
        "speedup": round(med_pi / med_pm, 2) if med_pm > 0 else 0.0,
        "pi_rss_kb": stats(pi_rss),
        "pm_rss_kb": stats(pm_rss),
    }


def run_rpc_session(cmd, msgs):
    t_spawn0 = time.perf_counter()
    p = subprocess.Popen(
        cmd,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        bufsize=1,
        env=ENV,
    )
    p.stdin.write('{"type":"get_state"}\n')
    p.stdin.flush()
    warm = p.stdout.readline()
    assert warm and '"success":true' in warm, f"warmup failed for {cmd}: {warm!r}"
    t_warm = (time.perf_counter() - t_spawn0) * 1000.0

    t0 = time.perf_counter()
    ok_n = 0
    err_n = 0
    for msg in msgs:
        p.stdin.write(msg + "\n")
        p.stdin.flush()
        line = p.stdout.readline()
        obj = json.loads(line)
        if obj.get("success") is True:
            ok_n += 1
        else:
            err_n += 1
    dt_ms = (time.perf_counter() - t0) * 1000.0
    p.stdin.close()
    p.wait(timeout=10)
    return t_warm, dt_ms, ok_n, err_n


def interleave_rpc():
    msgs = (
        ['{"type":"get_state"}'] * 20
        + ['{"type":"abort"}'] * 10
        + ["not-json"] * 10
        + ['{"type":"no_such_cmd"}'] * 10
    )
    for _ in range(WARMUP):
        run_rpc_session([NODE_BIN, PI_CLI, "--mode", "rpc", "--no-session"], msgs)
        run_rpc_session([PM_BIN, "--mode", "rpc", "--no-session"], msgs)
    pi_rt, pm_rt, pi_boot, pm_boot = [], [], [], []
    for _ in range(TRIALS):
        b_pi, r_pi, ok_pi, er_pi = run_rpc_session([NODE_BIN, PI_CLI, "--mode", "rpc", "--no-session"], msgs)
        b_pm, r_pm, ok_pm, er_pm = run_rpc_session([PM_BIN, "--mode", "rpc", "--no-session"], msgs)
        assert ok_pi == 30 and er_pi == 20, f"pi rpc counts {ok_pi}/{er_pi}"
        assert ok_pm == 30 and er_pm == 20, f"pm rpc counts {ok_pm}/{er_pm}"
        pi_boot.append(b_pi)
        pm_boot.append(b_pm)
        pi_rt.append(r_pi)
        pm_rt.append(r_pm)
    med_pi = statistics.median(pi_rt)
    med_pm = statistics.median(pm_rt)
    return {
        "name": "rpc_roundtrip_50",
        "messages": len(msgs),
        "pi_boot_ms": stats(pi_boot),
        "pm_boot_ms": stats(pm_boot),
        "pi": stats(pi_rt),
        "pm": stats(pm_rt),
        "speedup": round(med_pi / med_pm, 2) if med_pm > 0 else 0.0,
        "boot_speedup": round(statistics.median(pi_boot) / statistics.median(pm_boot), 2),
    }


def interleave_json(name, pi_args, pm_args, metric_key, verify_keys=(), trials=None):
    n_tr = trials or TRIALS
    for _ in range(WARMUP):
        _, _, o_pi = run_timed_cmd([NODE_BIN, PI_WORKLOAD] + pi_args)
        _, _, o_pm = run_timed_cmd([PM_BENCH] + pm_args)
        j_pi = json.loads(o_pi.splitlines()[-1])
        j_pm = json.loads(o_pm.splitlines()[-1])
        for k in verify_keys:
            if j_pi.get(k) != j_pm.get(k):
                raise AssertionError(f"{name} warmup mismatch on {k}: pi={j_pi.get(k)} pm={j_pm.get(k)}")
    pi_vals, pm_vals, pi_rss, pm_rss = [], [], [], []
    last_pi, last_pm = None, None
    for _ in range(n_tr):
        _, r_pi, o_pi = run_timed_cmd([NODE_BIN, PI_WORKLOAD] + pi_args)
        _, r_pm, o_pm = run_timed_cmd([PM_BENCH] + pm_args)
        j_pi = json.loads(o_pi.splitlines()[-1])
        j_pm = json.loads(o_pm.splitlines()[-1])
        for k in verify_keys:
            if j_pi.get(k) != j_pm.get(k):
                raise AssertionError(f"{name} mismatch on {k}: pi={j_pi.get(k)} pm={j_pm.get(k)}")
        pi_vals.append(float(j_pi[metric_key]))
        pm_vals.append(float(j_pm[metric_key]))
        pi_rss.append(r_pi / 1024.0)
        pm_rss.append(r_pm / 1024.0)
        last_pi, last_pm = j_pi, j_pm
    med_pi = statistics.median(pi_vals)
    med_pm = statistics.median(pm_vals)
    return {
        "name": name,
        "metric": metric_key,
        "pi": stats(pi_vals),
        "pm": stats(pm_vals),
        "speedup": round(med_pi / med_pm, 2) if med_pm > 0 else 0.0,
        "pi_rss_kb": stats(pi_rss),
        "pm_rss_kb": stats(pm_rss),
        "sample_pi": last_pi,
        "sample_pm": last_pm,
    }


def make_file_workspace():
    d = tempfile.mkdtemp(prefix="pm-bench-ws-")
    for i in range(50):
        lines = []
        for l in range(250):
            if i % 5 == 0 and l == 120:
                lines.append(f"file {i} line {l}: NEEDLE_TOKEN_42 payload match")
            else:
                lines.append(f"file {i} line {l}: standard source code content for benchmark harness")
        with open(os.path.join(d, f"file_{i:03d}.txt"), "w") as f:
            f.write("\n".join(lines) + "\n")
    for i in range(20):
        lines = [f"header line {k}" for k in range(80)]
        lines[40] = "const value = MARKER_OLD_VAL;"
        with open(os.path.join(d, f"edit_{i:03d}.txt"), "w") as f:
            f.write("\n".join(lines) + "\n")
    return d


def make_dir_tree(n_dirs, files_per_dir):
    d = tempfile.mkdtemp(prefix="pm-bench-tree-")
    for di in range(n_dirs):
        sub = os.path.join(d, f"pkg_{di:02d}", f"sub_{di % 4}")
        os.makedirs(sub, exist_ok=True)
        for fi in range(files_per_dir):
            ext = "ts" if (fi % 2 == 0) else "txt"
            with open(os.path.join(sub, f"mod_{fi:03d}.{ext}"), "w") as f:
                f.write("export const x = 1;\n")
    return d


def make_multi_edit_workspace():
    d = tempfile.mkdtemp(prefix="pm-bench-medit-")
    for i in range(30):
        lines = [f"export const LINE_{k} = {k};" for k in range(200)]
        lines[20] = "const ALPHA = 100;"
        lines[100] = "const BETA = 200;"
        lines[180] = "const GAMMA = 300;"
        with open(os.path.join(d, f"medit_{i:03d}.ts"), "w") as f:
            f.write("\n".join(lines) + "\n")
    return d


def main():
    bin_bytes = open(PM_BIN, "rb").read()
    report = {
        "warmup": WARMUP,
        "trials": TRIALS,
        "pm_binary_bytes": len(bin_bytes),
        "pm_binary_gzip9_bytes": len(gzip.compress(bin_bytes, compresslevel=9)),
        "host": subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip(),
        "ncpu": int(subprocess.check_output(["sysctl", "-n", "hw.ncpu"], text=True).strip()),
        "macos": subprocess.check_output(["sw_vers", "-productVersion"], text=True).strip(),
        "uptime": subprocess.check_output(["uptime"], text=True).strip(),
        "node_version": subprocess.check_output([NODE_BIN, "-v"], text=True).strip(),
    }

    report["cold_version"] = interleave_cli("cold_startup_version", [NODE_BIN, PI_CLI, "--version"], [PM_BIN, "--version"])
    report["cold_help"] = interleave_cli("cold_startup_help", [NODE_BIN, PI_CLI, "--help"], [PM_BIN, "--help"])

    report["tool_dispatch_1"] = interleave_json("tool_dispatch_1", ["tool_dispatch", "1"], ["tool_dispatch", "1"], "ns_per_op", ("checksum",))
    report["tool_dispatch_1k"] = interleave_json("tool_dispatch_1k", ["tool_dispatch", "1000"], ["tool_dispatch", "1000"], "total_ms", ("checksum",))
    report["tool_dispatch_10k"] = interleave_json("tool_dispatch_10k", ["tool_dispatch", "10000"], ["tool_dispatch", "10000"], "total_ms", ("checksum",))
    report["tool_dispatch_100k"] = interleave_json("tool_dispatch_100k", ["tool_dispatch", "100000"], ["tool_dispatch", "100000"], "total_ms", ("checksum",))

    ws = make_file_workspace()
    try:
        report["file_tools"] = interleave_json("file_tools", ["file_tools", ws], ["file_tools", ws], "total_ms")
    finally:
        shutil.rmtree(ws, ignore_errors=True)

    tsm = make_dir_tree(5, 10)
    tlg = make_dir_tree(40, 50)
    try:
        report["dir_walk_small"] = interleave_json("dir_walk_50", ["dir_walk", tsm], ["dir_walk", tsm], "total_ms", ("ts_count", "txt_count"))
        report["dir_walk_large"] = interleave_json("dir_walk_2000", ["dir_walk", tlg], ["dir_walk", tlg], "total_ms", ("ts_count", "txt_count"))
    finally:
        shutil.rmtree(tsm, ignore_errors=True)
        shutil.rmtree(tlg, ignore_errors=True)

    mws = make_multi_edit_workspace()
    try:
        report["multi_edit"] = interleave_json("multi_edit_30f_180h", ["multi_edit", mws], ["multi_edit", mws], "total_ms", ("ops",))
    finally:
        shutil.rmtree(mws, ignore_errors=True)

    report["bash_exec"] = interleave_json("bash_exec_20", ["bash_exec", "20"], ["bash_exec", "20"], "total_ms", ("completed",))
    report["rpc_roundtrip"] = interleave_rpc()

    srv, port = start_sse_loopback()
    try:
        oa_url = f"http://127.0.0.1:{port}/v1"
        an_url = f"http://127.0.0.1:{port}"
        report["stream_api_openai"] = interleave_json(
            "stream_api_openai_20",
            ["stream_api", "openai", oa_url, "20"],
            ["stream_api", "openai", oa_url, "20"],
            "total_ms",
            ("turns", "text_chars", "tool_calls"),
        )
        assert report["stream_api_openai"]["sample_pm"]["text_chars"] == 4480
        assert report["stream_api_openai"]["sample_pm"]["tool_calls"] == 20
        report["stream_api_anthropic"] = interleave_json(
            "stream_api_anthropic_20",
            ["stream_api", "anthropic", an_url, "20"],
            ["stream_api", "anthropic", an_url, "20"],
            "total_ms",
            ("turns", "text_chars", "tool_calls"),
        )
        assert report["stream_api_anthropic"]["sample_pm"]["text_chars"] == 4480
        assert report["stream_api_anthropic"]["sample_pm"]["tool_calls"] == 20
    finally:
        srv.shutdown()
        srv.server_close()

    report["events_10k"] = interleave_json("events_10k", ["events", "10000"], ["events", "10000"], "total_ms")
    report["session_tree"] = interleave_json("session_tree_500", ["session_tree"], ["session_tree"], "total_ms", ("projected",))

    for n in ("1000", "10000", "100000"):
        report[f"mem_scale_{n}"] = interleave_json(f"mem_scale_{n}", ["mem_scaling", n], ["mem_scaling", n], "total_ms", ("chars",))

    for n in ("100", "1000"):
        report[f"multi_turn_{n}"] = interleave_json(f"multi_turn_{n}", ["multi_turn", n], ["multi_turn", n], "total_ms", ("turns", "tool_calls"))

    for n in ("16", "64", "256", "1024", "4096"):
        report[f"subagents_{n}"] = interleave_json(f"subagents_{n}", ["subagents", n], ["subagents", n], "total_ms", ("completed",))

    report["subagents_skewed"] = interleave_json("subagents_skewed_256", ["subagents_skewed"], ["subagents_skewed"], "total_ms", ("completed", "hash_xor"))
    report["subagents_cancel"] = interleave_json("subagents_cancel_512", ["subagents_cancel"], ["subagents_cancel"], "total_ms")
    report["subagents_backpressure"] = interleave_json("subagents_bp_1024", ["subagents_backpressure"], ["subagents_backpressure"], "total_ms", ("completed",))

    report["tui_static"] = interleave_json("tui_static_300f", ["tui"], ["tui"], "static_ms_per_frame")
    report["tui_editor"] = interleave_json("tui_editor_300f", ["tui"], ["tui"], "editor_ms_per_frame")
    for sub in ("resize", "scroll", "stream", "markdown", "dashboard"):
        report[f"tui_{sub}"] = interleave_json(f"tui_{sub}", ["tui_ext", sub], ["tui_ext", sub], "ms_per_frame")

    for _ in range(WARMUP):
        run_timed_cmd([PM_BENCH, "micro"])
    micro_samples = []
    for _ in range(TRIALS):
        _, _, o = run_timed_cmd([PM_BENCH, "micro"])
        micro_samples.append(json.loads(o.splitlines()[-1]))
    report["pm_micro"] = micro_samples

    for _ in range(WARMUP):
        run_timed_cmd([NODE_BIN, PI_WORKLOAD, "metal_ref"])
        run_timed_cmd([PM_BENCH, "metal"])
    metal_pm_samples, metal_pi_samples = [], []
    for _ in range(TRIALS):
        _, _, o_pi = run_timed_cmd([NODE_BIN, PI_WORKLOAD, "metal_ref"])
        _, _, o_pm = run_timed_cmd([PM_BENCH, "metal"])
        metal_pi_samples.append(json.loads(o_pi.splitlines()[-1]))
        metal_pm_samples.append(json.loads(o_pm.splitlines()[-1]))
    report["metal_pi"] = metal_pi_samples
    report["metal_pm"] = metal_pm_samples

    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
