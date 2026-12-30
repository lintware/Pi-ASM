#!/usr/bin/env node
import { mkdtempSync, rmSync, statSync } from "node:fs";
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
  createLsTool,
  createFindTool,
  createBashTool,
  SessionManager,
  initTheme,
  getMarkdownTheme,
} = codingAgentMod;
const { Agent } = agentCoreMod;
const { createAssistantMessageEventStream, validateToolArguments, Type } = piAiMod;
const { ScrollView, Text, VStack, HStack, Markdown } = piTuiMod;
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

function makeUser(text) {
  return { role: "user", content: [{ type: "text", text }], timestamp: Date.now() };
}

function makeAssistant(text, extraBlocks = [], stopReason = "stop") {
  const content = [];
  if (text) content.push({ type: "text", text });
  for (const b of extraBlocks) content.push(b);
  return {
    role: "assistant",
    content,
    api: "openai-responses",
    provider: "openai",
    model: "mock",
    usage: makeUsage(),
    stopReason,
    timestamp: Date.now(),
  };
}

function countNonEmptyLines(s) {
  if (!s) return 0;
  let n = 0;
  for (const ln of s.split("\n")) {
    if (ln.length > 0 && !ln.startsWith("[")) n++;
  }
  return n;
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
    exec(args) { return args.path.length; },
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

async function benchDirWalk(workDir) {
  const lsTool = createLsTool(workDir);
  const findTool = createFindTool(workDir);

  const t0 = performance.now();
  const rLs = await lsTool.execute("ls-1", { path: ".", limit: 5000 });
  const tLs = performance.now() - t0;
  const lsCount = countNonEmptyLines(rLs.content[0].text);

  const t1 = performance.now();
  const rTs = await findTool.execute("f-ts", { pattern: "*.ts", path: ".", limit: 5000 });
  const tTs = performance.now() - t1;
  const tsCount = countNonEmptyLines(rTs.content[0].text);

  const t2 = performance.now();
  const rTxt = await findTool.execute("f-txt", { pattern: "**/*.txt", path: ".", limit: 5000 });
  const tTxt = performance.now() - t2;
  const txtCount = countNonEmptyLines(rTxt.content[0].text);

  console.log(JSON.stringify({
    section: "dir_walk",
    ls_ms: Number(tLs.toFixed(3)),
    find_ts_ms: Number(tTs.toFixed(3)),
    find_txt_ms: Number(tTxt.toFixed(3)),
    total_ms: Number((tLs + tTs + tTxt).toFixed(3)),
    ls_count: lsCount,
    ts_count: tsCount,
    txt_count: txtCount,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchMultiEdit(workDir) {
  const editTool = createEditTool(workDir);
  let okOps = 0;
  let diffBytes = 0;
  const t0 = performance.now();
  for (let i = 0; i < 30; i++) {
    const f = join(workDir, `medit_${String(i).padStart(3, "0")}.ts`);
    const e1 = await editTool.execute(`me1-${i}`, {
      path: f,
      edits: [
        { oldText: "const ALPHA = 100;", newText: "const ALPHA = 101;" },
        { oldText: "const BETA = 200;", newText: "const BETA = 202;" },
        { oldText: "const GAMMA = 300;", newText: "const GAMMA = 303;" },
      ],
    });
    okOps++;
    if (e1.details && e1.details.diff) diffBytes += e1.details.diff.length;

    const e2 = await editTool.execute(`me2-${i}`, {
      path: f,
      edits: [
        { oldText: "const ALPHA = 101;", newText: "const ALPHA = 100;" },
        { oldText: "const BETA = 202;", newText: "const BETA = 200;" },
        { oldText: "const GAMMA = 303;", newText: "const GAMMA = 300;" },
      ],
    });
    okOps++;
    if (e2.details && e2.details.diff) diffBytes += e2.details.diff.length;
  }
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "multi_edit",
    files: 30,
    ops: okOps,
    hunks: 180,
    total_ms: Number(dtMs.toFixed(3)),
    ms_per_edit: Number((dtMs / 60).toFixed(3)),
    diff_bytes: diffBytes,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchBashExec(runs) {
  const bashTool = createBashTool("/tmp");
  let ok = 0;
  let bytes = 0;
  const t0 = performance.now();
  for (let i = 0; i < runs; i++) {
    const r = await bashTool.execute(`b-${i}`, { command: `echo ok_${i}`, timeout: 5 });
    const txt = r.content[0].text;
    if (txt.includes("ok_")) {
      ok++;
      bytes += txt.length;
    }
  }
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "bash_exec",
    runs,
    completed: ok,
    total_ms: Number(dtMs.toFixed(3)),
    ms_per_exec: Number((dtMs / runs).toFixed(3)),
    bytes,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchEvents(count) {
  const dir = mkdtempSync(join(tmpdir(), "pi-real-ev-"));
  const sm = SessionManager.create(dir, dir);
  const msg = makeAssistant("streaming event payload for transcript append and jsonl serialization");
  const t0 = performance.now();
  for (let i = 0; i < count; i++) sm.appendMessage(msg);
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

async function benchSessionTree() {
  const dir = mkdtempSync(join(tmpdir(), "pi-real-tree-"));
  const t0 = performance.now();
  const sm = SessionManager.create(dir, dir);
  let id200 = "";
  for (let i = 0; i < 500; i++) {
    const txt = `session tree entry ${i} with transcript content`;
    const id = sm.appendMessage((i & 1) ? makeAssistant(txt) : makeUser(txt));
    if (i === 199) id200 = id;
  }
  const sf = sm.getSessionFile();
  const tWrite = performance.now() - t0;

  const t1 = performance.now();
  const loaded = SessionManager.open(sf, dir);
  const tLoad = performance.now() - t1;

  const t2 = performance.now();
  loaded.branch(id200);
  const bids = [];
  for (let i = 0; i < 50; i++) {
    const txt = `branch entry ${i} after fork`;
    bids.push(loaded.appendMessage((i & 1) ? makeAssistant(txt) : makeUser(txt)));
  }
  for (let i = 15; i < 25; i++) loaded.appendContextEdit(bids[i], null);
  for (let i = 25; i < 35; i++) loaded.appendContextEdit(bids[i], { content: "edited replacement payload" });
  loaded.appendCompaction("Compacted summary of earlier branch turns", bids[10], 12000);
  const ctx = loaded.buildSessionContext();
  const tBranch = performance.now() - t2;

  rmSync(dir, { recursive: true, force: true });
  console.log(JSON.stringify({
    section: "session_tree",
    write_500_ms: Number(tWrite.toFixed(3)),
    reload_ms: Number(tLoad.toFixed(3)),
    branch_compact_ms: Number(tBranch.toFixed(3)),
    total_ms: Number((tWrite + tLoad + tBranch).toFixed(3)),
    projected: ctx.messages.length,
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchMemScaling(count) {
  const rss0 = peakRssKb();
  const sm = SessionManager.inMemory("/tmp");
  const payload = "message body payload for memory scaling benchmark across large transcripts 0123456789";
  const t0 = performance.now();
  for (let i = 0; i < count; i++) {
    sm.appendMessage(makeAssistant(payload));
  }
  const dtMs = performance.now() - t0;
  const rss1 = peakRssKb();
  let chars = 0;
  for (const e of sm.getEntries()) {
    if (e.type === "message" && e.message.content[0]) chars += e.message.content[0].text.length;
  }
  console.log(JSON.stringify({
    section: "mem_scaling",
    count,
    total_ms: Number(dtMs.toFixed(3)),
    rss_before_kb: rss0,
    peak_rss_kb: rss1,
    bytes_per_msg: Number(((rss1 * 1024) / count).toFixed(1)),
    chars,
  }));
}

async function benchMultiTurn(targetTurns) {
  const model = makeModel();
  let turns = 0;
  let toolCalls = 0;
  const noopTool = {
    name: "noop",
    label: "noop",
    description: "noop",
    parameters: Type.Object({ path: Type.String() }),
    async execute() {
      toolCalls++;
      return { content: [{ type: "text", text: "ok" }], details: {} };
    },
  };
  const streamFn = () => {
    const stream = createAssistantMessageEventStream();
    turns++;
    const msg = turns < targetTurns
      ? makeAssistant("", [{ type: "toolCall", id: `tc-${turns}`, name: "noop", arguments: { path: "a.c" } }], "toolUse")
      : makeAssistant("finished", [], "stop");
    queueMicrotask(() => {
      stream.push({ type: "done", reason: msg.stopReason, message: msg });
    });
    return stream;
  };
  const ag = new Agent({
    initialState: { model, tools: [noopTool] },
    streamFn,
  });
  const t0 = performance.now();
  await ag.prompt("start multi turn loop");
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "multi_turn",
    turns,
    tool_calls: toolCalls,
    messages: ag.state.messages.length,
    total_ms: Number(dtMs.toFixed(3)),
    us_per_turn: Number(((dtMs * 1000) / targetTurns).toFixed(2)),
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
    const ag = new Agent({ initialState: { model }, streamFn });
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
    us_per_subagent: Number(((dtMs * 1000) / count).toFixed(2)),
    peak_rss_kb: peakRssKb(),
  }));
}

function fnv1a64Js(buf, len) {
  const FNV_OFFSET = 0xcbf29ce484222325n;
  const FNV_PRIME = 0x100000001b3n;
  const MASK64 = 0xffffffffffffffffn;
  let h = FNV_OFFSET;
  for (let i = 0; i < len; i++) h = ((h ^ BigInt(buf[i])) * FNV_PRIME) & MASK64;
  return h;
}

async function benchSubagentsSkewed() {
  const n = 256;
  const workBuf = Buffer.alloc(160000);
  for (let i = 0; i < 160000; i++) workBuf[i] = (i * 31 + 7) & 0xff;
  let hxor = 0n;
  const model = makeModel();
  const t0 = performance.now();
  const jobs = [];
  for (let i = 0; i < n; i++) {
    const len = (i % 8 === 0) ? 160000 : 16000;
    const streamFn = () => {
      const stream = createAssistantMessageEventStream();
      queueMicrotask(() => {
        hxor ^= fnv1a64Js(workBuf, len);
        stream.push({ type: "done", reason: "stop", message: makeAssistant("ok") });
      });
      return stream;
    };
    const ag = new Agent({ initialState: { model }, streamFn });
    jobs.push(ag.prompt("skewed").then(() => ag.state.messages.length >= 2));
  }
  const done = await Promise.all(jobs);
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "subagents_skewed",
    count: n,
    completed: done.filter(Boolean).length,
    total_ms: Number(dtMs.toFixed(3)),
    hash_xor: hxor.toString(16).padStart(16, "0"),
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchSubagentsCancel() {
  const n = 512;
  const maxC = 8;
  const model = makeModel();
  const ac = new AbortController();
  let started = 0;
  let completed = 0;
  let aborted = 0;
  let nextIdx = 0;

  const t0 = performance.now();
  async function worker() {
    while (nextIdx < n) {
      nextIdx++;
      if (ac.signal.aborted) { aborted++; continue; }
      const ag = new Agent({
        initialState: { model },
        streamFn: () => {
          const stream = createAssistantMessageEventStream();
          started++;
          if (started >= 8) ac.abort();
          queueMicrotask(() => {
            stream.push({ type: "done", reason: "stop", message: makeAssistant("ok") });
          });
          return stream;
        },
      });
      await ag.prompt("cancel");
      completed++;
    }
  }
  await Promise.all(Array.from({ length: maxC }, () => worker()));
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "subagents_cancel",
    count: n,
    completed,
    aborted,
    total_ms: Number(dtMs.toFixed(3)),
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchSubagentsBackpressure() {
  const n = 1024;
  const maxC = 32;
  const model = makeModel();
  let active = 0;
  let peak = 0;
  let completed = 0;
  let nextIdx = 0;

  const t0 = performance.now();
  async function worker() {
    while (nextIdx < n) {
      nextIdx++;
      const ag = new Agent({
        initialState: { model },
        streamFn: () => {
          const stream = createAssistantMessageEventStream();
          active++;
          if (active > peak) peak = active;
          queueMicrotask(() => {
            active--;
            stream.push({ type: "done", reason: "stop", message: makeAssistant("ok") });
          });
          return stream;
        },
      });
      await ag.prompt("bp");
      completed++;
    }
  }
  await Promise.all(Array.from({ length: maxC }, () => worker()));
  const dtMs = performance.now() - t0;
  console.log(JSON.stringify({
    section: "subagents_backpressure",
    count: n,
    max_concurrency: maxC,
    completed,
    peak_active: peak,
    total_ms: Number(dtMs.toFixed(3)),
    peak_rss_kb: peakRssKb(),
  }));
}

class NullTerminal {
  bytesWritten = 0;
  cols = 100;
  rowsCount = 30;
  onResizeCb = null;
  start(_onInput, onResize) { this.onResizeCb = onResize || null; }
  stop() {}
  async drainInput() {}
  write(data) { this.bytesWritten += data.length; }
  setSize(c, r) {
    this.cols = c;
    this.rowsCount = r;
    if (this.onResizeCb) this.onResizeCb();
  }
  get columns() { return this.cols; }
  get rows() { return this.rowsCount; }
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

async function benchTuiExt(sub) {
  const terminal = new NullTerminal();
  const tui = new TuiAltScreen(terminal, false, "/tmp/pi-tui-ext-bench");

  if (sub === "resize") {
    const dims = [[80, 24], [120, 40], [160, 50], [100, 30]];
    const transcript = new Container();
    for (let y = 0; y < 50; y++) transcript.addChild(new Text(`resized row ${y} with transcript body content`, 1, 0));
    const sv = new ScrollView(transcript, { follow: "end", primary: true });
    tui.setLayoutRoot(sv);
    tui.start();
    const wb0 = terminal.bytesWritten;
    const t0 = performance.now();
    for (let i = 0; i < 40; i++) {
      const [c, r] = dims[i & 3];
      terminal.setSize(c, r);
      tui.renderNow();
    }
    const dtMs = performance.now() - t0;
    tui.stop();
    console.log(JSON.stringify({
      section: "tui_resize",
      frames: 40,
      total_ms: Number(dtMs.toFixed(4)),
      ms_per_frame: Number((dtMs / 40).toFixed(6)),
      bytes: terminal.bytesWritten - wb0,
      peak_rss_kb: peakRssKb(),
    }));
  } else if (sub === "scroll") {
    const totalLines = 10000;
    const lines = new Array(totalLines);
    for (let i = 0; i < totalLines; i++) {
      lines[i] = `line ${String(i).padStart(5, "0")}: transcript row with deterministic payload content for scroll test`;
    }
    const transcript = new Container();
    for (let i = 0; i < totalLines; i++) transcript.addChild(new Text(lines[i], 1, 0));
    const sv = new ScrollView(transcript, { follow: "none", primary: true });
    tui.setLayoutRoot(sv);
    tui.start();
    tui.renderNow();
    const steps = 300;
    const wb0 = terminal.bytesWritten;
    const t0 = performance.now();
    for (let st = 0; st < steps; st++) {
      sv.scrollTo((st * 30) % (totalLines - 28));
      tui.renderNow();
    }
    const dtMs = performance.now() - t0;
    tui.stop();
    console.log(JSON.stringify({
      section: "tui_scroll_10k",
      lines: totalLines,
      frames: steps,
      total_ms: Number(dtMs.toFixed(4)),
      ms_per_frame: Number((dtMs / steps).toFixed(6)),
      bytes: terminal.bytesWritten - wb0,
      peak_rss_kb: peakRssKb(),
    }));
  } else if (sub === "stream") {
    const txt = new Text("", 1, 0);
    const sv = new ScrollView(txt, { follow: "end", primary: true });
    tui.setLayoutRoot(sv);
    tui.start();
    let acc = "";
    const frames = 500;
    const wb0 = terminal.bytesWritten;
    const t0 = performance.now();
    for (let f = 0; f < frames; f++) {
      acc += "token ";
      txt.setText(acc);
      tui.renderNow();
    }
    const dtMs = performance.now() - t0;
    tui.stop();
    console.log(JSON.stringify({
      section: "tui_stream",
      frames,
      total_ms: Number(dtMs.toFixed(4)),
      ms_per_frame: Number((dtMs / frames).toFixed(6)),
      bytes: terminal.bytesWritten - wb0,
      peak_rss_kb: peakRssKb(),
    }));
  } else if (sub === "markdown") {
    initTheme();
    const theme = getMarkdownTheme();
    const mdLines = [
      "# Native ARM64 Harness Report",
      "Benchmarks show **zero-copy JSON** and `NEON` cell diffing.",
      "## Hot Path Breakdown",
      "Use `pm_arena_alloc` for **sub-nanosecond** bump allocations.",
      "```c",
      "uint64_t h = pm_fnv1a64(ptr, len);",
      "int32_t idx = pm_tool_dispatch_asm(tbl, h, ptr, len);",
      "```",
      "Results stay **deterministic** under `cntvct_el0` sampling.",
      "## Metal 3 and Metal 4 Crossover",
      "Resident UMA scans saturate **GPU bandwidth** at `64 MB`.",
      "All **17 ported test suites** pass with `0 warnings`.",
    ];
    const md = new Markdown("", 1, 0, theme);
    tui.setLayoutRoot(md);
    tui.start();
    const frames = 200;
    const wb0 = terminal.bytesWritten;
    const t0 = performance.now();
    for (let f = 0; f < frames; f++) {
      const rot = [];
      for (let i = 0; i < 12; i++) rot.push(mdLines[(i + f) % 12]);
      md.setText(rot.join("\n"));
      tui.renderNow();
    }
    const dtMs = performance.now() - t0;
    tui.stop();
    console.log(JSON.stringify({
      section: "tui_markdown",
      frames,
      total_ms: Number(dtMs.toFixed(4)),
      ms_per_frame: Number((dtMs / frames).toFixed(6)),
      bytes: terminal.bytesWritten - wb0,
      peak_rss_kb: peakRssKb(),
    }));
  } else if (sub === "dashboard") {
    const syms = [".", "*", "+", "!", "x"];
    const left = new Text("TRANSCRIPT\nready", 1, 0);
    const right = new Text("", 1, 0);
    const footer = new Text("", 1, 0);
    const top = new HStack([
      { component: left, basis: 62, grow: 0, shrink: 0, minSize: 20 },
      { component: right, basis: 38, grow: 1, shrink: 0, minSize: 20 },
    ]);
    const root = new VStack([
      { component: top, basis: 0, grow: 1, shrink: 1, minSize: 1 },
      { component: footer, basis: 1, grow: 0, shrink: 0, minSize: 1 },
    ]);
    tui.setLayoutRoot(root);
    tui.start();
    const frames = 200;
    const wb0 = terminal.bytesWritten;
    const t0 = performance.now();
    for (let f = 0; f < frames; f++) {
      const rows = [];
      for (let r = 0; r < 8; r++) {
        let row = "";
        for (let c = 0; c < 8; c++) row += `[${syms[(r * 8 + c + f) % 5]}]`;
        rows.push(row);
      }
      right.setText(rows.join("\n"));
      footer.setText(`active=${(f % 16) + 1} completed=${f} frame=${f}`);
      tui.renderNow();
    }
    const dtMs = performance.now() - t0;
    tui.stop();
    console.log(JSON.stringify({
      section: "tui_dashboard_64",
      frames,
      total_ms: Number(dtMs.toFixed(4)),
      ms_per_frame: Number((dtMs / frames).toFixed(6)),
      bytes: terminal.bytesWritten - wb0,
      peak_rss_kb: peakRssKb(),
    }));
  }
}

async function benchMetalComparable() {
  const sizes = [
    4 * 1024, 64 * 1024, 1024 * 1024, 16 * 1024 * 1024,
    64 * 1024 * 1024, 128 * 1024 * 1024, 256 * 1024 * 1024,
  ];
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
      let hits = 0, pos = 0;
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

  const ciRes = [];
  const patLo = Buffer.from("pi_metal_bench_needle");
  for (const sz of [16 * 1024 * 1024, 64 * 1024 * 1024]) {
    const buf = Buffer.alloc(sz, 0x58);
    const stride = Math.floor(sz / 32);
    for (let i = 0; i < 32; i++) {
      const off = i * stride + 13;
      if (off + pat.length < sz) (i & 1 ? pat : patLo).copy(buf, off);
    }
    const scanCi = () => {
      const str = buf.toString("latin1");
      const re = /pi_metal_bench_needle/gi;
      let hits = 0;
      while (re.exec(str) !== null) hits++;
      return hits;
    };
    scanCi();
    const t0 = performance.now();
    const hits = scanCi();
    const ms = performance.now() - t0;
    ciRes.push({ bytes: sz, js_ms: Number(ms.toFixed(4)), hits });
  }

  const msz = 64 * 1024 * 1024;
  const mpats = [
    "ALPHA_TOK_01", "BRAVO_TOK_02", "CHARL_TOK_03", "DELTA_TOK_04",
    "ECHO__TOK_05", "FOXTR_TOK_06", "GOLF__TOK_07", "HOTEL_TOK_08",
  ].map((s) => Buffer.from(s));
  const mbuf = Buffer.alloc(msz, 0x7a);
  for (let i = 0; i < 64; i++) {
    const off = i * (msz / 64) + 37;
    mpats[i & 7].copy(mbuf, off);
  }
  const scanMulti = () => {
    let hits = 0;
    for (const p of mpats) {
      let pos = 0;
      while (true) {
        const idx = mbuf.indexOf(p, pos);
        if (idx === -1) break;
        hits++;
        pos = idx + 1;
      }
    }
    return hits;
  };
  scanMulti();
  const tm0 = performance.now();
  const mHits = scanMulti();
  const mMs = performance.now() - tm0;

  const hashRes = [];
  const q = Buffer.from("context_needle");
  for (const docN of [1024, 16384, 65536]) {
    const docLen = 1024;
    const hbuf = Buffer.alloc(docN * docLen, 0x61);
    for (let i = 0; i < docN; i++) {
      const off = i * docLen;
      hbuf[off] = 0x61 + (i % 26);
      if ((i & 7) === 0) q.copy(hbuf, off + 128);
    }
    const h0 = performance.now();
    let scores = 0, xorH = 0n;
    const FNV_OFFSET = 0xcbf29ce484222325n, FNV_PRIME = 0x100000001b3n, MASK64 = 0xffffffffffffffffn;
    for (let i = 0; i < docN; i++) {
      const off = i * docLen;
      let h = FNV_OFFSET;
      for (let j = 0; j < docLen; j++) h = ((h ^ BigInt(hbuf[off + j])) * FNV_PRIME) & MASK64;
      xorH ^= h;
      const idx = hbuf.indexOf(q, off);
      if (idx >= off && idx < off + docLen) scores++;
    }
    const hMs = performance.now() - h0;
    hashRes.push({ docs: docN, bytes: docN * docLen, js_ms: Number(hMs.toFixed(4)), scores });
  }

  const scnt = 65536;
  const slots = new Array(scnt);
  for (let i = 0; i < scnt; i++) slots[i] = { status: i % 8 === 0 ? 3 : 2, tool_calls: i % 5, tokens: 256 + (i & 1023), latency_ticks: 1000 + i };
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
    grep_ci: ciRes,
    multi_grep_8pat_64m: { bytes: msz, patterns: 8, js_ms: Number(mMs.toFixed(4)), hits: mHits },
    batch_hash: hashRes,
    reduce_65536: { js_ms: Number(rMs.toFixed(4)), completed: r.comp, tokens: r.tok },
    peak_rss_kb: peakRssKb(),
  }));
}

async function benchStreamApi(provider, baseUrl, turns) {
  const isAnthropic = provider === "anthropic";
  const modPath = isAnthropic
    ? "node_modules/@earendil-works/pi-ai/dist/api/anthropic-messages.js"
    : "node_modules/@earendil-works/pi-ai/dist/api/openai-completions.js";
  const mod = await import(pathToFileURL(join(piRoot, modPath)).href);
  const model = {
    id: isAnthropic ? "claude-bench" : "gpt-bench",
    name: isAnthropic ? "claude-bench" : "gpt-bench",
    api: isAnthropic ? "anthropic-messages" : "openai-completions",
    provider: isAnthropic ? "anthropic" : "openai",
    baseUrl,
    reasoning: false,
    input: ["text"],
    cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
    contextWindow: 8192,
    maxTokens: 1024,
  };
  const ctx = { messages: [{ role: "user", content: "read Makefile", timestamp: Date.now() }] };
  let textChars = 0;
  let toolCalls = 0;
  const t0 = performance.now();
  for (let i = 0; i < turns; i++) {
    const s = mod.stream(model, ctx, { apiKey: "bench-local" });
    for await (const ev of s) {
      if (ev.type === "text_delta") textChars += ev.delta.length;
    }
    const r = await s.result();
    for (const b of r.content) {
      if (b.type === "toolCall") toolCalls++;
    }
  }
  const ms = performance.now() - t0;
  console.log(JSON.stringify({
    section: "stream_api",
    provider,
    turns,
    text_chars: textChars,
    tool_calls: toolCalls,
    total_ms: Number(ms.toFixed(4)),
    ms_per_turn: Number((ms / turns).toFixed(4)),
    peak_rss_kb: peakRssKb(),
  }));
}

const mode = process.argv[2] || "tool_dispatch";
const arg = process.argv[3];

if (mode === "tool_dispatch") await benchToolDispatch(Number(arg || 100000));
else if (mode === "file_tools") await benchFileTools(arg || ".");
else if (mode === "dir_walk") await benchDirWalk(arg || ".");
else if (mode === "multi_edit") await benchMultiEdit(arg || ".");
else if (mode === "bash_exec") await benchBashExec(Number(arg || 20));
else if (mode === "events") await benchEvents(Number(arg || 10000));
else if (mode === "session_tree") await benchSessionTree();
else if (mode === "mem_scaling") await benchMemScaling(Number(arg || 10000));
else if (mode === "multi_turn") await benchMultiTurn(Number(arg || 100));
else if (mode === "subagents") await benchSubagents(Number(arg || 256));
else if (mode === "subagents_skewed") await benchSubagentsSkewed();
else if (mode === "subagents_cancel") await benchSubagentsCancel();
else if (mode === "subagents_backpressure") await benchSubagentsBackpressure();
else if (mode === "tui") await benchTui();
else if (mode === "tui_ext") await benchTuiExt(arg || "resize");
else if (mode === "metal_ref") await benchMetalComparable();
else if (mode === "stream_api") await benchStreamApi(arg || "openai", process.argv[4] || "", Number(process.argv[5] || 20));
else {
  console.error("unknown mode", mode);
  process.exit(1);
}
