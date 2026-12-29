#!/usr/bin/env python3
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time

TRIALS = int(os.environ.get("PM_TRIALS", "7"))
PM_BIN = os.path.abspath(sys.argv[1])
PI_ROOT = os.path.abspath(sys.argv[2])
PI_WORKLOAD = os.path.abspath(sys.argv[3])
NODE_BIN = os.environ.get("NODE_BIN", "/opt/homebrew/bin/node")
PI_CLI = os.path.join(PI_ROOT, "dist/bundle/cli.js")
ENV = dict(os.environ)
ENV["PI_PKG_ROOT"] = PI_ROOT
ENV["PATH"] = os.path.expanduser("~/.pi/agent/bin") + ":/opt/homebrew/bin:/usr/local/bin:" + ENV.get("PATH", "")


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
    pi_ms, pm_ms = [], []
    pi_rss, pm_rss = [], []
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


def interleave_json(name, pi_args, pm_args, metric_key, verify_keys=()):
    pi_vals, pm_vals = [], []
    pi_rss, pm_rss = [], []
    last_pi, last_pm = None, None
    for _ in range(TRIALS):
        _, r_pi, o_pi = run_timed_cmd([NODE_BIN, PI_WORKLOAD] + pi_args)
        _, r_pm, o_pm = run_timed_cmd([PM_BIN, "--bench"] + pm_args)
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


def main():
    report = {
        "trials": TRIALS,
        "pm_binary_bytes": os.path.getsize(PM_BIN),
        "host": subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip(),
        "ncpu": int(subprocess.check_output(["sysctl", "-n", "hw.ncpu"], text=True).strip()),
        "macos": subprocess.check_output(["sw_vers", "-productVersion"], text=True).strip(),
        "uptime": subprocess.check_output(["uptime"], text=True).strip(),
        "node_version": subprocess.check_output([NODE_BIN, "-v"], text=True).strip(),
    }

    report["cold_version"] = interleave_cli(
        "cold_startup_version",
        [NODE_BIN, PI_CLI, "--version"],
        [PM_BIN, "--version"],
    )
    report["cold_help"] = interleave_cli(
        "cold_startup_help",
        [NODE_BIN, PI_CLI, "--help"],
        [PM_BIN, "--help"],
    )

    report["tool_dispatch_1"] = interleave_json(
        "tool_dispatch_1", ["tool_dispatch", "1"], ["tool_dispatch", "1"], "ns_per_op", ("checksum",)
    )
    report["tool_dispatch_1k"] = interleave_json(
        "tool_dispatch_1k", ["tool_dispatch", "1000"], ["tool_dispatch", "1000"], "total_ms", ("checksum",)
    )
    report["tool_dispatch_10k"] = interleave_json(
        "tool_dispatch_10k", ["tool_dispatch", "10000"], ["tool_dispatch", "10000"], "total_ms", ("checksum",)
    )
    report["tool_dispatch_100k"] = interleave_json(
        "tool_dispatch_100k", ["tool_dispatch", "100000"], ["tool_dispatch", "100000"], "total_ms", ("checksum",)
    )

    ws = make_file_workspace()
    try:
        report["file_tools"] = interleave_json(
            "file_tools", ["file_tools", ws], ["file_tools", ws], "total_ms"
        )
    finally:
        shutil.rmtree(ws, ignore_errors=True)

    report["events_10k"] = interleave_json(
        "events_10k", ["events", "10000"], ["events", "10000"], "total_ms"
    )

    for n in ("16", "64", "256", "1024"):
        report[f"subagents_{n}"] = interleave_json(
            f"subagents_{n}", ["subagents", n], ["subagents", n], "total_ms", ("completed",)
        )

    report["tui_static"] = interleave_json(
        "tui_static_300f", ["tui"], ["tui"], "static_ms_per_frame"
    )
    report["tui_editor"] = interleave_json(
        "tui_editor_300f", ["tui"], ["tui"], "editor_ms_per_frame"
    )

    micro_samples = []
    for _ in range(TRIALS):
        _, _, o = run_timed_cmd([PM_BIN, "--bench", "micro"])
        micro_samples.append(json.loads(o.splitlines()[-1]))
    report["pm_micro"] = micro_samples

    metal_pm_samples, metal_pi_samples = [], []
    for _ in range(TRIALS):
        _, _, o_pi = run_timed_cmd([NODE_BIN, PI_WORKLOAD, "metal_ref"])
        _, _, o_pm = run_timed_cmd([PM_BIN, "--bench", "metal"])
        metal_pi_samples.append(json.loads(o_pi.splitlines()[-1]))
        metal_pm_samples.append(json.loads(o_pm.splitlines()[-1]))
    report["metal_pi"] = metal_pi_samples
    report["metal_pm"] = metal_pm_samples

    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
