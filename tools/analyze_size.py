#!/usr/bin/env python3
import collections
import glob
import os
import re
import subprocess
import sys

LOCKED = {
    "pm_oauth.S",
    "pm_auth.S",
    "pm_google.S",
    "pm_mistral.S",
    "pm_bedrock.S",
    "pm_json.S",
    "pm_provider.S",
    "pm_catalog.S",
    "pm_stream.S",
}

BRANCH_RE = re.compile(r"^(b(\.\w+)?|cbz|cbnz|tbz|tbnz|bl|blr|br|ret)\b")
LABEL_RE = re.compile(r"^([A-Za-z0-9_.$]+):")
DIR_RE = re.compile(r"^\.")


def parse_asm_functions(path):
    funcs = []
    cur_name = None
    cur_insns = []
    in_text = False
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        for raw in f:
            line = raw.split("//", 1)[0].split(";", 1)[0].strip()
            if not line:
                continue
            if line.startswith(".section"):
                in_text = "__text" in line
                continue
            if line.startswith(".text"):
                in_text = True
                continue
            if line.startswith(".data") or line.startswith(".zerofill"):
                in_text = False
                continue
            if not in_text:
                continue
            m = LABEL_RE.match(line)
            if m:
                lbl = m.group(1)
                if lbl.startswith("_") or lbl.startswith("l_"):
                    if cur_name and cur_insns:
                        funcs.append((cur_name, cur_insns))
                    cur_name = lbl
                    cur_insns = []
                else:
                    cur_insns.append(("LABEL", lbl))
                continue
            if DIR_RE.match(line):
                continue
            norm = re.sub(r"\s+", " ", line)
            cur_insns.append(("INSN", norm))
    if cur_name and cur_insns:
        funcs.append((cur_name, cur_insns))
    return funcs


def analyze_source(src_dir, scope="all"):
    files = sorted(glob.glob(os.path.join(src_dir, "*.S")))
    if scope == "allowed":
        files = [f for f in files if os.path.basename(f) not in LOCKED]
    elif scope == "locked":
        files = [f for f in files if os.path.basename(f) in LOCKED]

    ngram_counts = collections.Counter()
    ngram_files = collections.defaultdict(set)
    tail_counts = collections.Counter()
    adrp_pairs = collections.Counter()
    cmp_zero_branch = collections.Counter()
    raw_prologues = collections.Counter()
    local_helpers = collections.defaultdict(list)
    total_insns = 0

    for path in files:
        bn = os.path.basename(path)
        funcs = parse_asm_functions(path)
        for fname, items in funcs:
            if fname.startswith("l_"):
                local_helpers[fname].append(bn)
            insns = [x[1] for x in items if x[0] == "INSN"]
            total_insns += len(insns)
            if insns and insns[0].startswith("stp ") and "[sp, #" in insns[0]:
                raw_prologues[bn] += 1
            for i in range(len(insns) - 1):
                a, b = insns[i], insns[i + 1]
                if a.startswith("adrp ") and (b.startswith("add ") or b.startswith("ldr ")):
                    adrp_pairs[bn] += 1
                if re.match(r"^cmp [xw]\d+, #0$", a) and re.match(r"^b\.(eq|ne)\b", b):
                    cmp_zero_branch[bn] += 1

            blocks = []
            cur = []
            for kind, val in items:
                if kind == "LABEL":
                    if cur:
                        blocks.append(cur)
                        cur = []
                else:
                    cur.append(val)
                    if BRANCH_RE.match(val):
                        if not val.startswith("bl "):
                            blocks.append(cur)
                            cur = []
            if cur:
                blocks.append(cur)

            for blk in blocks:
                n = len(blk)
                if n >= 2 and (blk[-1] == "ret" or blk[-1].startswith("b _pm_ep_")):
                    for k in range(2, min(9, n + 1)):
                        seq = tuple(blk[n - k :])
                        if any(re.match(r"^(b(\.\w+)?|cbz|cbnz|tbz|tbnz)\b", x) and not x.startswith("b _pm_ep_") for x in seq[:-1]):
                            continue
                        tail_counts[seq] += 1
                for i in range(n):
                    for k in range(3, min(11, n - i + 1)):
                        seq = tuple(blk[i : i + k])
                        if any(BRANCH_RE.match(x) and not x.startswith("bl ") for x in seq):
                            break
                        ngram_counts[seq] += 1
                        ngram_files[seq].add(bn)

    print(f"=== SOURCE ANALYSIS ({scope}, {len(files)} files, {total_insns} insns, ~{total_insns*4} bytes) ===")
    print("\n-- Top repeated straight-line sequences (estimated net byte savings via bl helper) --")
    scored = []
    for seq, cnt in ngram_counts.items():
        if cnt < 3:
            continue
        k = len(seq)
        save = cnt * k * 4 - (cnt * 4 + (k + 1) * 4)
        if save >= 40:
            scored.append((save, cnt, k, seq))
    scored.sort(reverse=True)
    shown = []
    for save, cnt, k, seq in scored:
        s_txt = " ; ".join(seq)
        if any(s_txt in prev for prev in shown):
            continue
        shown.append(s_txt)
        fset = sorted(ngram_files[seq])
        fstr = ",".join(fset[:4]) + ("..." if len(fset) > 4 else "")
        print(f"  save={save:4d}B  cnt={cnt:3d}  len={k:2d}  [{fstr}]  {s_txt}")
        if len(shown) >= 35:
            break

    print("\n-- Top repeated tail sequences (end with ret or b _pm_ep_*) --")
    tscored = []
    for seq, cnt in tail_counts.items():
        if cnt < 3:
            continue
        k = len(seq)
        save = cnt * k * 4 - (cnt * 4 + k * 4)
        if save >= 32:
            tscored.append((save, cnt, k, seq))
    tscored.sort(reverse=True)
    tshown = []
    for save, cnt, k, seq in tscored:
        s_txt = " ; ".join(seq)
        if any(s_txt in prev for prev in tshown):
            continue
        tshown.append(s_txt)
        print(f"  save={save:4d}B  cnt={cnt:3d}  len={k:2d}  {s_txt}")
        if len(tshown) >= 25:
            break

    print("\n-- adrp+(add|ldr) pairs by file --")
    for bn, cnt in adrp_pairs.most_common(15):
        print(f"  {bn:24s} {cnt:4d} pairs ({cnt*8}B)")

    print("\n-- Non-shared raw stp [sp,#-N]! prologues by file --")
    for bn, cnt in raw_prologues.most_common(15):
        print(f"  {bn:24s} {cnt:4d} funcs")

    print("\n-- cmp reg,#0 + b.eq/b.ne (cbz/cbnz candidates) --")
    for bn, cnt in cmp_zero_branch.most_common(15):
        print(f"  {bn:24s} {cnt:4d}")

    print("\n-- Identical l_* helper names across multiple files --")
    for name, flist in sorted(local_helpers.items()):
        if len(flist) > 1:
            print(f"  {name:28s} ({len(flist)}): {', '.join(flist)}")


def analyze_build(build_dir):
    if not os.path.isdir(build_dir):
        return
    objs = sorted(glob.glob(os.path.join(build_dir, "asm_*.o")))
    if not objs:
        return
    print("\n=== OBJECT SECTION SIZES ===")
    tot_t = tot_c = tot_s = tot_b = 0
    rows = []
    for o in objs:
        out = subprocess.check_output(["size", "-m", o], text=True)
        secs = {}
        for m in re.finditer(r"Section (?:\([^,]+,\s*)?(__\w+)\)?:\s*(\d+)", out):
            secs[m.group(1)] = int(m.group(2))
        t = secs.get("__text", 0)
        c = secs.get("__const", 0)
        s = secs.get("__cstring", 0)
        b = secs.get("__bss", 0)
        tot_t += t
        tot_c += c
        tot_s += s
        tot_b += b
        bn = os.path.basename(o).replace("asm_", "").replace(".o", ".S")
        tag = "LOCKED" if bn in LOCKED else "OPEN  "
        rows.append((t + c + s, tag, bn, t, c, s, b))
    for tot, tag, bn, t, c, s, b in sorted(rows, reverse=True):
        print(f"  [{tag}] {bn:22s} tot={tot:6d}  text={t:6d}  const={c:5d}  cstr={s:4d}  bss={b:6d}")
    print(f"  TOTAL                     tot={tot_t+tot_c+tot_s:6d}  text={tot_t:6d}  const={tot_c:5d}  cstr={tot_s:4d}  bss={tot_b:6d}")


def main():
    src_dir = sys.argv[1] if len(sys.argv) > 1 else "src/asm"
    scope = sys.argv[2] if len(sys.argv) > 2 else "all"
    build_dir = sys.argv[3] if len(sys.argv) > 3 else ""
    analyze_source(src_dir, scope)
    if build_dir:
        analyze_build(build_dir)


if __name__ == "__main__":
    main()
