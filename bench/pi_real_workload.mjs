#!/usr/bin/env node
import { mkdtempSync, readFileSync, rmSync, statSync, unlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { performance } from "node:perf_hooks";
import { pathToFileURL } from "node:url";

const piRoot = process.env.PI_PKG_ROOT;
if (!piRoot) {
  console.error("PI_PKG_ROOT env var required");
  process.exit(1);
}

const codingAgentMod = await import(pathToFileURL(join(piRoot, "dist/index.js")).href);
const agentCoreMod = await import(pathToFileURL(join(piRoot, "node_modules/@earendil-works/pi-agent-core/dist/index.js")).href);
const piAiMod = await import(pathToFileURL(join(piRoot, "node_modules/@earendil-works/pi-ai/dist/index.js")).href);
const piTuiMod = await import(pathToFileURL(join(piRoot, "node_modules/@earendil-works/pi-tui/dist/index.js")).href);
const piTuiAltMod = await import(pathToFileURL(join(piRoot, "node_modules/@earendil-works/pi-tui/dist/tui-alt-screen.js")).href);
const piTuiCoreMod = await import(pathToFileURL(join(piRoot, "node_modules/@earendil-works/pi-tui/dist/tui.js")).href);

const {
  createReadTool,
  createEditTool,
  createGrepTool,
  SessionManager,
} = codingAgentMod;
const { Agent } = agentCoreMod;
const { createAssistantMessageEventStream, validateToolArguments, Type } = piAiMod;
const { ScrollView, Text, VStack } = piTuiMod;
const { TuiAltScreen } = piTuiAltMod;
const { Container, CURSOR_MARKER } = piTuiCoreMod;

function peakRssKb() {
  return Math.round(process.resourceUsage().maxRSS);
}

function makeModel() {
  return {
    id: "mock",
    name: "mock",
    api: "openai-responses",
    provider: "openai",
    baseUrl: "https://example.invalid",
    reasoning: false,
    input: ["text"],
    cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
    contextWindow: 8192,
    maxTokens: 2048,
  };
}

function makeUsage() {
  return {
    input: 0,
    output: 0,
    cacheRead: 0,
    cacheWrite: 0,
    totalTokens: 0,
    cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, total: 0 },
  };
}

function makeAssistant(text) {
  return {
    role: "assistant",
    content: [{ type: "text", text }],
    api: "openai-responses",
    provider: "openai",
    model: "mock",
    usage: makeUsage(),
    stopReason: "stop",
    timestamp: Date.now(),
  };
}

async function benchToolDispatch(batchN) {
  const schema = Type.Object({
    path: Type.String(),
    offset: Type.Optional(Type.Number()),
    limit: Type.Optional(Type.Number()),
  });
  const tools = new Map();
  tools.set("read", {
    name: "read",
    description: "read",
    parameters: schema,
    exec(args) {
      return args.path.length;
    },
  });
  const payload = '{"name":"read","arguments":{"path":"src/core/pm_agent.c","offset":1,"limit":100}}';
  let sink = 0;

  for (let w = 0; w < 200; w++) {
    const parsed = JSON.parse(payload);
    const t = tools.get(parsed.name);
    const valid = validateToolArguments(t, { type: "toolCall", id: "w", name: parsed.name, arguments: parsed.arguments });
    sink += t.exec(valid);
  }
  sink = 0;

  const t0 = performance.now();
  for (let i = 0; i < batchN; i++) {
    const parsed = JSON.parse(payload);
    const t = tools.get(parsed.name);
    const valid = validateToolArguments(t, { type: "toolCall", id: "c1", name: parsed.name, arguments: parsed.arguments });
    sink += t.exec(valid);
  }
  const dtMs = performance.now() - t0;
  const nsOp = (dtMs * 1e6) / batchN;
  console.log(JSON.stringify({
    section: "tool_dispatch",
    ops: batchN,
    total_ms: Number(dtMs.toFixed(4)),
    ns_per_op: Number(nsOp.toFixed(2)),
    checksum: sink,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchFileTools(workDir) {
  const readTool = createReadTool(workDir);
  const editTool = createEditTool(workDir);
  const grepTool = createGrepTool(workDir);
  let sink = 0;

  const t0 = performance.now();
  for (let i = 0; i < 50; i++) {
    const f = join(workDir, `file_${String(i).padStart(3, "0")}.txt`);
    const r = await readTool.execute(`r-${i}`, { path: f, offset: 1, limit: 200 });
    sink += r.content[0].text.length;
  }
  const tRead = performance.now() - t0;

  const g0 = performance.now();
  const gr = await grepTool.execute("g-1", { pattern: "NEEDLE_TOKEN_42", path: ".", literal: true, limit: 200 });
  sink += gr.content[0].text.length;
  const tGrep = performance.now() - g0;

  const e0 = performance.now();
  for (let i = 0; i < 20; i++) {
    const f = join(workDir, `edit_${String(i).padStart(3, "0")}.txt`);
    const e1 = await editTool.execute(`e1-${i}`, { path: f, edits: [{ oldText: "MARKER_OLD_VAL", newText: "MARKER_NEW_VAL" }] });
    sink += e1.content[0].text.length;
    const e2 = await editTool.execute(`e2-${i}`, { path: f, edits: [{ oldText: "MARKER_NEW_VAL", newText: "MARKER_OLD_VAL" }] });
    sink += e2.content[0].text.length;
  }
  const tEdit = performance.now() - e0;

  console.log(JSON.stringify({
    section: "file_tools",
    read_50_ms: Number(tRead.toFixed(3)),
    grep_ms: Number(tGrep.toFixed(3)),
    edit_40_ms: Number(tEdit.toFixed(3)),
    total_ms: Number((tRead + tGrep + tEdit).toFixed(3)),
    checksum: sink,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchEvents(count) {
  const dir = mkdtempSync(join(tmpdir(), "pi-real-ev-"));
  const sm = SessionManager.create(dir, dir);
  const msg = makeAssistant("streaming event payload for transcript append and jsonl serialization");
  const t0 = performance.now();
  for (let i = 0; i < count; i++) {
    sm.appendMessage(msg);
  }
  const dtMs = performance.now() - t0;
  const sf = sm.getSessionFile();
  const fbytes = sf ? statSync(sf).size : 0;
  rmSync(dir, { recursive: true, force: true });
  console.log(JSON.stringify({
    section: "events",
    count,
    total_ms: Number(dtMs.toFixed(3)),
    ns_per_event: Number(((dtMs * 1e6) / count).toFixed(1)),
    bytes: fbytes,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchSubagents(count) {
  const model = makeModel();
  const streamFn = () => {
    const stream = createAssistantMessageEventStream();
    queueMicrotask(() => {
      stream.push({ type: "done", reason: "stop", message: makeAssistant("done") });
    });
    return stream;
  };

  const t0 = performance.now();
  const jobs = [];
  for (let i = 0; i < count; i++) {
    const ag = new Agent({
      initialState: { model },
      streamFn,
    });
    jobs.push(ag.prompt("subagent orchestration benchmark task").then(() => ag.state.messages.length));
  }
  const counts = await Promise.all(jobs);
  const dtMs = performance.now() - t0;
  const completed = counts.filter((n) => n >= 2).length;
  console.log(JSON.stringify({
    section: "subagents",
    count,
    completed,
    total_ms: Number(dtMs.toFixed(3)),
    us_per_subagent: Number(((dtMs * 1000.0) / count).toFixed(2)),
    peak_rss_kb: peakRssKb(),
  }));
}

class NullTerminal {
  bytesWritten = 0;
  start() {}
  stop() {}
  async drainInput() {}
  write(data) {
    this.bytesWritten += data.length;
  }
  get columns() { return 100; }
  get rows() { return 30; }
  get kittyProtocolActive() { return false; }
  moveBy() {}
  hideCursor() {}
  showCursor() {}
  clearLine() {}
  clearFromCursor() {}
  clearScreen() {}
  setTitle() {}
  setProgress() {}
  setProgramStatus() {}
}

class EditorSim {
  text = "";
  cachedText;
  cachedWidth;
  cachedLines;
  append(ch) { this.text += ch; }
  invalidate() { this.cachedText = undefined; }
  render(width) {
    if (this.cachedLines && this.cachedText === this.text && this.cachedWidth === width) return this.cachedLines;
    const border = `\x1b[90m${"-".repeat(Math.max(1, width - 2))}\x1b[39m`;
    const lines = [border, ` > ${this.text}${CURSOR_MARKER}`, border];
    this.cachedText = this.text;
    this.cachedWidth = width;
    this.cachedLines = lines;
    return lines;
  }
}

async function benchTui() {
  const frames = 300;
  const terminal = new NullTerminal();
  const tui = new TuiAltScreen(terminal, false, "/tmp/pi-tui-bench");
  const transcript = new Container();
  for (let i = 0; i < 150; i++) {
    const styled = i % 3 === 0
      ? `\x1b[1m\x1b[36muser ${i}\x1b[39m\x1b[22m message with some \x1b[33mstyled\x1b[39m content padding padding`
      : `assistant ${i} plain response line with enough text to be representative of a transcript row`;
    transcript.addChild(new Text(styled, 1, 0));
  }
  const editor = new EditorSim();
  const scrollView = new ScrollView(transcript, { follow: "end", primary: true, overscroll: "chain", scrollbar: "auto" });
  const status = new Text("\x1b[2mstatus: idle\x1b[22m", 1, 0);
  const footer = new Text("\x1b[2m~/workspaces/pi  main  100k tokens\x1b[22m", 1, 0);
  const dock = new VStack([
    { component: status, shrink: 1, minSize: 0 },
    { component: editor, shrink: 1, minSize: 3 },
    { component: footer, shrink: 1, minSize: 1 },
  ]);
  const root = new VStack([
    { component: scrollView, basis: 0, grow: 1, shrink: 1, minSize: 1 },
    { component: dock, basis: "auto", grow: 0, shrink: 1, minSize: 1 },
  ]);
  tui.setLayoutRoot(root);
  tui.start();
  for (let w = 0; w < 20; w++) tui.renderNow();

  const wb0 = terminal.bytesWritten;
  const t0 = performance.now();
  for (let i = 0; i < frames; i++) tui.renderNow();
  const staticMs = (performance.now() - t0) / frames;
  const staticBytes = (terminal.bytesWritten - wb0) / frames;

  const wb1 = terminal.bytesWritten;
  const t1 = performance.now();
  for (let i = 0; i < frames; i++) {
    editor.append(String.fromCharCode(97 + (i % 26)));
    tui.renderNow();
  }
  const editorMs = (performance.now() - t1) / frames;
  const editorBytes = (terminal.bytesWritten - wb1) / frames;

  tui.stop();
  console.log(JSON.stringify({
    section: "tui",
    viewport: "100x30",
    frames,
    static_ms_per_frame: Number(staticMs.toFixed(6)),
    static_ns_per_frame: Number((staticMs * 1e6).toFixed(1)),
    static_bytes_per_frame: Number(staticBytes.toFixed(1)),
    editor_ms_per_frame: Number(editorMs.toFixed(6)),
    editor_ns_per_frame: Number((editorMs * 1e6).toFixed(1)),
    editor_bytes_per_frame: Number(editorBytes.toFixed(1)),
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchMetalComparable() {
  const sizes = [64 * 1024, 1024 * 1024, 16 * 1024 * 1024, 64 * 1024 * 1024, 128 * 1024 * 1024];
  const pat = Buffer.from("PI_METAL_BENCH_NEEDLE");
  const grepRes = [];
  for (const sz of sizes) {
    const buf = Buffer.alloc(sz, 0x78);
    const stride = Math.floor(sz / 32);
    for (let i = 0; i < 32; i++) {
      const off = i * stride + 13;
      if (off + pat.length < sz) pat.copy(buf, off);
    }
    const scan = () => {
      let hits = 0;
      let pos = 0;
      while (true) {
        const idx = buf.indexOf(pat, pos);
        if (idx === -1) break;
        hits++;
        pos = idx + 1;
      }
      return hits;
    };
    scan();
    const t0 = performance.now();
    const hits = scan();
    const ms = performance.now() - t0;
    grepRes.push({ bytes: sz, js_ms: Number(ms.toFixed(4)), hits, js_gbps: Number(((sz / 1e9) / (ms / 1000)).toFixed(2)) });
  }

  const docN = 16384;
  const docLen = 1024;
  const hbuf = Buffer.alloc(docN * docLen, 0x61);
  const q = Buffer.from("context_needle");
  for (let i = 0; i < docN; i++) {
    const off = i * docLen;
    hbuf[off] = 0x61 + (i % 26);
    if ((i & 7) === 0) q.copy(hbuf, off + 128);
  }
  const hashDocs = () => {
    let scores = 0;
    let xorH = 0n;
    const FNV_OFFSET = 0xcbf29ce484222325n;
    const FNV_PRIME = 0x100000001b3n;
    const MASK64 = 0xffffffffffffffffn;
    for (let i = 0; i < docN; i++) {
      const off = i * docLen;
      let h = FNV_OFFSET;
      for (let j = 0; j < docLen; j++) {
        h = ((h ^ BigInt(hbuf[off + j])) * FNV_PRIME) & MASK64;
      }
      xorH ^= h;
      if (hbuf.indexOf(q, off) >= off && hbuf.indexOf(q, off) < off + docLen) scores++;
    }
    return { scores, xorH: xorH.toString(16) };
  };
  const h0 = performance.now();
  const hRes = hashDocs();
  const hMs = performance.now() - h0;

  const scnt = 65536;
  const slots = new Array(scnt);
  for (let i = 0; i < scnt; i++) {
    slots[i] = { status: i % 8 === 0 ? 3 : 2, tool_calls: i % 5, tokens: 256 + (i & 1023), latency_ticks: 1000 + i };
  }
  const reduce = () => {
    let comp = 0, tok = 0, maxLat = 0;
    for (let i = 0; i < scnt; i++) {
      const s = slots[i];
      if (s.status === 2) comp++;
      tok += s.tokens;
      if (s.latency_ticks > maxLat) maxLat = s.latency_ticks;
    }
    return { comp, tok, maxLat };
  };
  reduce();
  const r0 = performance.now();
  const r = reduce();
  const rMs = performance.now() - r0;

  console.log(JSON.stringify({
    section: "metal_js_ref",
    grep: grepRes,
    batch_hash_16k: { docs: docN, bytes: docN * docLen, js_ms: Number(hMs.toFixed(4)), scores: hRes.scores },
    reduce_65536: { js_ms: Number(rMs.toFixed(4)), completed: r.comp, tokens: r.tok },
    peak_rss_kb: peakRssKb(),
  }));
}

const mode = process.argv[2] || "tool_dispatch";
const arg = process.argv[3];

if (mode === "tool_dispatch") await benchToolDispatch(Number(arg || 100000));
else if (mode === "file_tools") await benchFileTools(arg || ".");
else if (mode === "events") await benchEvents(Number(arg || 10000));
else if (mode === "subagents") await benchSubagents(Number(arg || 256));
else if (mode === "tui") await benchTui();
else if (mode === "metal_ref") await benchMetalComparable();
else {
  console.error("unknown mode", mode);
  process.exit(1);
}
