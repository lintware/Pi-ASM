#!/usr/bin/env python3
import struct
import sys
import zlib

RAW = bytearray()
OFFS = {}
CSTR_CACHE = {}

OP_END = 0
OP_LIT = 1
OP_CH = 2
OP_JSTR = 3
OP_JSTRN = 4
OP_U64 = 5
OP_RAW = 6
OP_CSTR = 7
OP_LIT_SLOT = 8
OP_JSTR_LIT_SLOT = 9
OP_KV = 100
OP_KVN = 101
OP_KV_U64 = 102
OP_KV_LIT_SLOT = 103


def add_bytes(name, data):
    OFFS[name] = len(RAW) + 8
    RAW.extend(data)


def add_cstr(name, s):
    b = s.encode("utf-8") + b"\x00"
    if b in CSTR_CACHE:
        OFFS[name] = CSTR_CACHE[b]
        return
    off = len(RAW) + 8
    CSTR_CACHE[b] = off
    OFFS[name] = off
    RAW.extend(b)


def add_cstr_list(name, items):
    buf = bytearray()
    for s in items:
        buf.extend(s.encode("utf-8") + b"\x00")
    buf.append(0)
    add_bytes(name, bytes(buf))


def add_script(name, ops):
    buf = bytearray()
    for op in ops:
        code = op[0]
        if code == OP_LIT:
            buf.append(OP_LIT)
            buf.extend(struct.pack("<H", OFFS[op[1]]))
        elif code == OP_CH:
            buf.append(OP_CH)
            buf.append(op[1] if isinstance(op[1], int) else ord(op[1]))
        elif code == OP_KV:
            buf.append(OP_LIT)
            buf.extend(struct.pack("<H", OFFS[op[1]]))
            buf.extend((OP_JSTR, op[2]))
        elif code == OP_KVN:
            buf.append(OP_LIT)
            buf.extend(struct.pack("<H", OFFS[op[1]]))
            buf.extend((OP_JSTRN, op[2]))
        elif code == OP_KV_U64:
            buf.append(OP_LIT)
            buf.extend(struct.pack("<H", OFFS[op[1]]))
            buf.extend((OP_U64, op[2]))
        elif code == OP_KV_LIT_SLOT:
            buf.append(OP_LIT)
            buf.extend(struct.pack("<H", OFFS[op[1]]))
            buf.extend((OP_JSTR_LIT_SLOT, op[2]))
        else:
            buf.extend((code, op[1]))
    buf.append(OP_END)
    add_bytes(name, bytes(buf))


def compress_best(data):
    try:
        import zopfli.zlib as zz
        best = zz.compress(data)
    except Exception:
        best = None
    for strat in (
        zlib.Z_DEFAULT_STRATEGY,
        zlib.Z_FILTERED,
        zlib.Z_HUFFMAN_ONLY,
        zlib.Z_RLE,
        zlib.Z_FIXED,
    ):
        co = zlib.compressobj(9, zlib.DEFLATED, 15, 9, strat)
        c = co.compress(data) + co.flush()
        if best is None or len(c) < len(best):
            best = c
    return best


add_cstr("CS_EMPTY", "")
add_cstr("RS_EMPTY", "")
add_cstr("RS_COMMA", ",")
add_cstr("RS_EOBJ", "{}")
add_cstr("RS_NL2", "\n\n")
add_cstr("RS_COLSP", ": ")
add_cstr("RS_HTTP", "HTTP ")
add_cstr("RS_DONE", "[DONE]")
add_cstr("RS_TRUE", "true")
add_cstr("RS_FALSE", "false")
add_cstr("RS_V1", "v1")
add_cstr("RS_SCHEME", "://")
add_cstr("RS_DEF_SYS", "You are a helpful assistant.")
add_cstr("RS_NO_TOUT", "(no tool output)")

add_cstr("RS_CODEX_PROV", "openai-codex")
add_cstr("RS_CODEX_HOST", "chatgpt.com")
add_cstr("RS_CODEX_SFX_FULL", "/codex/responses")
add_cstr("RS_CODEX_SFX_PART", "/codex")
add_cstr("RS_CODEX_DEF_URL", "https://chatgpt.com/backend-api")
add_cstr("RS_CODEX_DEF_MOD", "gpt-6.1-sol")

add_cstr("RS_OAI_PROV", "openai")
add_cstr("RS_OAI_HOST", "https://api.openai.com")
add_cstr("RS_OAI_DEF_URL", "https://api.openai.com/v1")
add_cstr("RS_OAI_DEF_MOD", "gpt-4o")
add_cstr("RS_OAI_ENV_URL", "OPENAI_BASE_URL")
add_cstr("RS_OAI_ENV_KEY", "OPENAI_API_KEY")
add_cstr("RS_SK_PFX", "sk-")

add_cstr("RS_AZ_PROV", "azure")
add_cstr("RS_AZ_DEF_MOD", "gpt-5.4")
add_cstr("RS_AZ_ENV_URL", "AZURE_OPENAI_BASE_URL")
add_cstr("RS_AZ_ENV_RES", "AZURE_OPENAI_RESOURCE_NAME")
add_cstr("RS_AZ_ENV_VER", "AZURE_OPENAI_API_VERSION")
add_cstr("RS_AZ_ENV_MAP", "AZURE_OPENAI_DEPLOYMENT_NAME_MAP")
add_cstr("RS_AZ_ENV_KEY", "AZURE_OPENAI_API_KEY")
add_cstr("RS_AZ_HTTPS", "https://")
add_cstr("RS_AZ_DOMAIN", ".openai.azure.com/openai/v1")
add_cstr("RS_AZ_OPENAI_P", "/openai")
add_cstr("RS_AZ_OAI_V1", "/openai/v1")
add_cstr("RS_AZ_OAI_V1R", "/openai/v1/responses")
add_cstr("RS_AZ_APIVER_Q", "api-version=")
add_cstr("RS_AZ_Q_VER", "?api-version=")
add_cstr("RS_AZ_A_VER", "&api-version=")

add_cstr("RS_RAD_PROV", "radius")
add_cstr("RS_RAD_DEF_URL", "https://radius.pi.dev/v1")
add_cstr("RS_RAD_DEF_MOD", "balanced")
add_cstr("RS_RAD_ENV_KEY", "RADIUS_API_KEY")
add_cstr("RS_P_MSGS", "/messages")

add_cstr("RS_ENV_MOD", "PI_MODEL")
add_cstr("RS_P_RESP", "/responses")

add_cstr("RS_HDR_CT", "Content-Type: application/json")
add_cstr("RS_HDR_ACCEPT", "Accept: text/event-stream")
add_cstr("RS_HDR_AUTH", "Authorization: Bearer ")
add_cstr("RS_HDR_CFAIG", "cf-aig-authorization: Bearer ")
add_cstr("RS_HDR_AZKEY", "api-key: ")
add_cstr("RS_HDR_CGPT_ACCT", "chatgpt-account-id: ")
add_cstr("RS_HDR_OAI_BETA", "OpenAI-Beta: responses=experimental")
add_cstr("RS_HDR_ORIG", "originator: pi-asm")

add_cstr("RS_JWT_CLAIM", "https://api.openai.com/auth")
add_cstr("RS_JWT_ACCT", "chatgpt_account_id")

add_cstr("RS_ERR_KEY", "Missing API key or login for provider")
add_cstr("RS_ERR_KEY_LONG", "API key or access token exceeds maximum length")
add_cstr("RS_ERR_KEY_CTRL", "Invalid control character in API key or token")
add_cstr("RS_ERR_VAL_LONG", "Configuration value exceeds maximum length")
add_cstr("RS_ERR_ACCT", "Failed to extract accountId from token")
add_cstr("RS_ERR_AZ_URL", "Azure OpenAI base URL is required (set AZURE_OPENAI_BASE_URL or AZURE_OPENAI_RESOURCE_NAME)")
add_cstr("RS_ERR_AZ_RES", "Invalid AZURE_OPENAI_RESOURCE_NAME")
add_cstr("RS_ERR_NOTERM", "Response stream ended before a terminal event")
add_cstr("RS_ERR_BAD_JSON", "Invalid JSON in SSE event")
add_cstr("RS_ERR_UNFIN_TC", "Response stream completed with an unfinished tool call")
add_cstr("RS_ERR_FAIL", "Response failed")
add_cstr("RS_ERR_INCOMP", "Response incomplete")
add_cstr("RS_ERR_INCOMP_P", "Response incomplete: ")
add_cstr("RS_ERR_HTTP", "HTTP transport error")
add_cstr("RS_ERR_IMAGE", "PI_IMAGE_PATH: expected a readable regular PNG or JPEG up to 3 MiB")
add_cstr("RS_CALL_DEF", "call")

add_cstr("RS_IMAGE_ENV", "PI_IMAGE_PATH")
add_cstr("RS_BASE64", "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/")
add_cstr("RS_PNG", "png")
add_cstr("RS_JPEG", "jpeg")

add_cstr("RS_K_TYPE", "type")
add_cstr("RS_K_ITEM", "item")
add_cstr("RS_K_OUTIDX", "output_index")
add_cstr("RS_K_DELTA", "delta")
add_cstr("RS_K_ARGS", "arguments")
add_cstr("RS_K_ID", "id")
add_cstr("RS_K_CALL_ID", "call_id")
add_cstr("RS_K_NAME", "name")
add_cstr("RS_K_TEXT", "text")
add_cstr("RS_K_REFUSAL", "refusal")
add_cstr("RS_K_CONTENT", "content")
add_cstr("RS_K_RESP", "response")
add_cstr("RS_K_OUTPUT", "output")
add_cstr("RS_K_USAGE", "usage")
add_cstr("RS_K_STATUS", "status")
add_cstr("RS_K_INCOMP_D", "incomplete_details")
add_cstr("RS_K_REASON", "reason")
add_cstr("RS_K_ERROR", "error")
add_cstr("RS_K_MESSAGE", "message")
add_cstr("RS_K_DETAIL", "detail")
add_cstr("RS_K_CODE", "code")
add_cstr("RS_K_IN_DET", "input_tokens_details")

add_cstr("RS_T_FC", "function_call")
add_cstr("RS_T_MSG", "message")
add_cstr("RS_T_OUT_TXT", "output_text")
add_cstr("RS_ST_MAX_OUT", "max_output_tokens")

add_cstr("RS_PM_K_CIDX", "contentIndex")
add_cstr("RS_PM_K_TNAME", "toolName")
add_cstr("RS_PM_K_TCALL", "toolCall")
add_cstr("RS_PM_K_ERRMSG", "errorMessage")
add_cstr("RS_PM_R_STOP", "stop")
add_cstr("RS_PM_R_TU", "toolUse")

add_cstr("RS_J_MODEL", '{"model":')
add_cstr("RS_J_STORE_F", ',"store":false,"stream":true')
add_cstr("RS_J_INSTR", ',"instructions":')
add_cstr("RS_J_CODEX_EXT", ',"text":{"verbosity":"low"},"include":["reasoning.encrypted_content"],"tool_choice":"auto","parallel_tool_calls":true')
add_cstr("RS_J_MAXOUT", ',"max_output_tokens":')
add_cstr("RS_J_TOOLS", ',"tools":[')
add_cstr("RS_J_RT0", '{"type":"function","name":')
add_cstr("RS_J_PMT0", '{"name":')
add_cstr("RS_J_DESC", ',"description":')
add_cstr("RS_J_PARAMS", ',"parameters":')
add_cstr("RS_J_STRICT_N", ',"strict":null')
add_cstr("RS_J_INPUT", ',"input":[')
add_cstr("RS_J_RSYS", '{"role":"system","content":')
add_cstr("RS_J_RUSER0", '{"role":"user","content":[{"type":"input_text","text":')
add_cstr("RS_J_RUSER_END", '}]}')
add_cstr("RS_J_RIMG", '},{"type":"input_image","detail":"auto","image_url":"data:image/')
add_cstr("RS_J_B64_PFX", ';base64,')
add_cstr("RS_J_RIMG_END", '"}]}')
add_cstr("RS_J_RASST0", '{"type":"message","role":"assistant","content":[{"type":"output_text","text":')
add_cstr("RS_J_RASST1", ',"annotations":[]}],"status":"completed"}')
add_cstr("RS_J_RFC0", '{"type":"function_call"')
add_cstr("RS_J_KCALLID", ',"call_id":')
add_cstr("RS_J_KNAME", ',"name":')
add_cstr("RS_J_KARGS", ',"arguments":')
add_cstr("RS_J_RFCOUT0", '{"type":"function_call_output","call_id":')
add_cstr("RS_J_KOUT", ',"output":')
add_cstr("RS_J_ARR_END", ']}')

add_cstr("RS_PM_J_CTX0", ',"context":{"messages":[')
add_cstr("RS_PM_J_SYS0", '{"role":"system","content":')
add_cstr("RS_PM_J_TADD", ',"toolsAdded":[')
add_cstr("RS_PM_J_TS", ',"timestamp":')
add_cstr("RS_PM_J_USR0", '{"role":"user","content":')
add_cstr("RS_PM_J_USRI0", '{"role":"user","content":[{"type":"text","text":')
add_cstr("RS_PM_J_USRI1", '},{"type":"image","data":"')
add_cstr("RS_PM_J_USRI2", '","mimeType":"image/')
add_cstr("RS_PM_J_USRI3", '"}]')
add_cstr("RS_PM_J_AST0", '{"role":"assistant","content":[')
add_cstr("RS_PM_J_BTXT", '{"type":"text","text":')
add_cstr("RS_PM_J_BTC0", '{"type":"toolCall","id":')
add_cstr("RS_PM_J_BARG", ',"arguments":')
add_cstr("RS_PM_J_AST1", '],"api":"pi-messages","provider":')
add_cstr("RS_PM_J_AST2", ',"model":')
add_cstr("RS_PM_J_AST3", ',"usage":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"totalTokens":0,"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"total":0}},"stopReason":')
add_cstr("RS_PM_J_TR0", '{"role":"toolResult","toolCallId":')
add_cstr("RS_PM_J_TR1", ',"toolName":')
add_cstr("RS_PM_J_TR2", ',"content":[{"type":"text","text":')
add_cstr("RS_PM_J_TR3", '}],"isError":')
add_cstr("RS_PM_J_OPTS", ']},"options":{"maxTokens":')
add_cstr("RS_PM_J_END", '}}')

add_cstr("RS_SC_HEAD", '{"type":"object","properties":{')
add_cstr("RS_SC_REQ", ',"required":[')
add_cstr("RS_TY_STR", ':{"type":"string"}')
add_cstr("RS_TY_INT", ':{"type":"integer"}')
add_cstr("RS_TY_BOOL", ':{"type":"boolean"}')
add_cstr("RS_TY_ARR", ':{"type":"array"}')

add_cstr_list("RS_AZ_HOSTS_TBL", [
    ".openai.azure.com",
    ".cognitiveservices.azure.com",
    ".ai.azure.com",
])
add_cstr_list("RS_RESP_USG_KEYS", [
    "input_tokens",
    "output_tokens",
    "total_tokens",
])
add_cstr_list("RS_RESP_DET_KEYS", [
    "cached_tokens",
    "cache_write_tokens",
])
add_cstr_list("RS_PM_USG_KEYS", [
    "input",
    "output",
    "cacheRead",
    "cacheWrite",
    "totalTokens",
])
add_cstr_list("RS_STATUS_TBL", [
    "completed",
    "incomplete",
    "failed",
    "cancelled",
])
add_cstr_list("RS_RESP_EV_TBL", [
    "response.output_text.delta",
    "response.refusal.delta",
    "response.function_call_arguments.delta",
    "response.function_call_arguments.done",
    "response.output_item.added",
    "response.output_item.done",
    "response.completed",
    "response.done",
    "response.incomplete",
    "response.failed",
    "error",
])
add_cstr_list("RS_PM_EV_TBL", [
    "text_delta",
    "text_end",
    "toolcall_start",
    "toolcall_delta",
    "toolcall_end",
    "done",
    "error",
])
add_cstr_list("RS_PM_REASON_TBL", [
    "toolUse",
    "length",
])

add_script("RS_SCR_RUSER_IMG", [
    (OP_LIT, "RS_J_RIMG"),
    (OP_LIT_SLOT, 0),
    (OP_LIT, "RS_J_B64_PFX"),
    (OP_RAW, 1),
    (OP_LIT, "RS_J_RIMG_END"),
])
add_script("RS_SCR_RASST", [
    (OP_KVN, "RS_J_RASST0", 0),
    (OP_LIT, "RS_J_RASST1"),
])
add_script("RS_SCR_RFC", [
    (OP_LIT, "RS_J_RFC0"),
    (OP_KVN, "RS_J_KCALLID", 0),
    (OP_KV, "RS_J_KNAME", 2),
    (OP_LIT, "RS_J_KARGS"),
])
add_script("RS_SCR_RFCOUT", [
    (OP_KVN, "RS_J_RFCOUT0", 0),
    (OP_KVN, "RS_J_KOUT", 2),
    (OP_CH, "}"),
])
add_script("RS_SCR_PM_USRI", [
    (OP_KVN, "RS_PM_J_USRI0", 0),
    (OP_LIT, "RS_PM_J_USRI1"),
    (OP_RAW, 2),
    (OP_LIT, "RS_PM_J_USRI2"),
    (OP_LIT_SLOT, 4),
    (OP_LIT, "RS_PM_J_USRI3"),
])
add_script("RS_SCR_PM_BTC", [
    (OP_KV, "RS_PM_J_BTC0", 0),
    (OP_KV, "RS_J_KNAME", 1),
    (OP_LIT, "RS_PM_J_BARG"),
])
add_script("RS_SCR_PM_ATAIL", [
    (OP_KV, "RS_PM_J_AST1", 0),
    (OP_KV, "RS_PM_J_AST2", 1),
    (OP_KV_LIT_SLOT, "RS_PM_J_AST3", 2),
])
add_script("RS_SCR_PM_TR", [
    (OP_KV, "RS_PM_J_TR0", 0),
    (OP_KV, "RS_PM_J_TR1", 1),
    (OP_KVN, "RS_PM_J_TR2", 2),
    (OP_LIT, "RS_PM_J_TR3"),
    (OP_LIT_SLOT, 4),
])
add_script("RS_SCR_PM_END", [
    (OP_LIT, "RS_PM_J_OPTS"),
    (OP_U64, 0),
    (OP_LIT, "RS_PM_J_END"),
])
add_script("RS_SCR_HTTP_ERR", [
    (OP_LIT, "RS_HTTP"),
    (OP_U64, 0),
    (OP_LIT, "RS_COLSP"),
])

add_bytes(
    "RS_SCHEMA_TBL",
    (
        b"read\0*path\0#offset\0#limit\0\0"
        b"write\0*path\0*content\0\0"
        b"edit\0*path\0oldText\0newText\0[edits\0\0"
        b"ls\0path\0#limit\0\0"
        b"find\0*pattern\0path\0#limit\0\0"
        b"grep\0*pattern\0path\0glob\0?ignoreCase\0?literal\0#context\0#limit\0\0"
        b"bash\0*command\0#timeout\0\0"
        b"subagent\0task\0[tasks\0#max_concurrency\0model\0system\0\0\0"
    ),
)

add_cstr("TA_HOME", "HOME")
add_cstr("TA_TILDE_S", "~%s")
add_cstr("TA_GITHEAD", "%s/.git/HEAD")
add_cstr("TA_REFHEAD", "ref: refs/heads/")
add_cstr("TA_BRFMT", " (%s)")
add_cstr("TA_MOCK", "mock")
add_cstr("TA_ANTH", "anthropic")
add_cstr("TA_OAI", "openai")
add_cstr("TA_ENV_PIMOD", "PI_MODEL")
add_cstr("TA_DEF_AMOD", "claude-sonnet-4-20250514")
add_cstr("TA_DEF_OMOD", "gpt-4o")
add_cstr("TA_MK_TOP", "\u256d\u2500\u2500\u2500\u256e")
add_cstr("TA_MK_SIDE", "\u2502   \u2502")
add_cstr("TA_MK_CORE", "\u25c6")
add_cstr("TA_MK_BOT", "\u2570\u2500\u2500\u2500\u256f")
add_cstr("TA_MK_PI", "Pi")
add_cstr("TA_MK_ASM", "-ASM")
add_cstr("TA_MK_SUB", "ARM64 \u00b7 NEON \u00b7 Metal")
add_cstr("TA_VER", "v1.4.0")
add_cstr("TA_HDR_HINTS", "escape interrupt \u00b7 ctrl+c/d exit \u00b7 / commands \u00b7 ! bash \u00b7 ctrl+o more")
add_cstr("TA_HDR_MORE", "Press ctrl+o to show full startup help and loaded resources.")
add_cstr("TA_HDR_ONB", "Type a prompt to start, /model to switch models, or /help for commands.")
add_cstr("TA_EXP1", "esc interrupt \u00b7 ctrl+c clear / 2x exit \u00b7 ctrl+d exit \u00b7 ctrl+o collapse \u00b7 PgUp/PgDn scroll")
add_cstr("TA_EXP2", "/help  /login [provider]  /logout  /model <id>  /provider <name>  /compact  /clear  /settings  /subagents [N]  /quit")
add_cstr("TA_EXP3", "!cmd run bash  \u00b7  Tools: read, write, edit, bash, grep, find, ls, subagent")
add_cstr("TA_ERRFMT", "Error: %s")
add_cstr("TA_TOOL_DEF", "tool")
add_cstr("TA_OK", "ok")
add_cstr("TA_ERR", "error")
add_cstr("TA_THDR", "%s  %s")
add_cstr("TA_MOREL", "... (+%u more lines, ctrl+o to expand)")
add_cstr("TA_TRUN", "running %s...")
add_bytes(
    "TA_SPIN",
    b"\xe2\xa0\x8b\x00\xe2\xa0\x99\x00\xe2\xa0\xb9\x00\xe2\xa0\xb8\x00"
    b"\xe2\xa0\xbc\x00\xe2\xa0\xb4\x00\xe2\xa0\xa6\x00\xe2\xa0\xa7\x00",
)
add_cstr("TA_WORK", " %s Working... (esc to interrupt) ")
add_cstr("TA_SCROLLED", " \u2191 scrolled (PgDn/Down) ")
add_cstr("TA_SLHINT", " /help \u00b7 /login \u00b7 /logout \u00b7 /model \u00b7 /provider \u00b7 /compact \u00b7 /clear \u00b7 /settings \u00b7 /subagents \u00b7 /quit ")
add_cstr("TA_CC2", "Press Ctrl+C again to exit")
add_cstr("TA_ST_IO", "\u2191%llu \u2193%llu %llu.%llu%%/%s (auto)")
add_cstr("TA_ST_0", "%llu.%llu%%/%s (auto)")
add_cstr("TA_CTX_K", "%uk")
add_cstr("TA_CTX_M", "%u.%uM")
add_cstr("TA_SWFMT", "Switched to %s/%s (%s)")
add_cstr("TA_PK_ALL", "(type to filter)")
add_cstr("TA_PK_HDR", "Select Model  filter: %s  (%u matches \u00b7 \u2191/\u2193 \u00b7 enter \u00b7 esc)")
add_cstr("TA_PK_ARW", "\u25b8 ")
add_cstr("TA_PK_SP", "  ")
add_cstr("TA_PK_ROW", "%s%s/%s  %s  [%s]")
add_cstr("TA_PMFMT", "(%s) %s")
add_cstr("TA_LOADED", "Native commands registered.")
add_cstr("TA_LOAD_FAILED", "Extension failed. Use /trust-extension /absolute/path.dylib (trusted native code only).")
add_cstr("TA_UNKCMD", "Unknown command. Try /help, /login [provider], /logout, /model <id>, /provider <name>, /compact, /clear, /settings, /subagents [N], /quit")
add_cstr("TA_HELPTXT", "Commands: /help  /login [provider]  /logout  /model <id>  /provider <name>  /compact  /clear  /settings  /subagents [N]  /quit\n/trust-extension /absolute/path.dylib runs unsandboxed native code\nKeys: esc interrupt, ctrl+c clear (2x exit), ctrl+d exit, ctrl+o expand, !cmd bash, PgUp/PgDn scroll")
add_cstr("TA_LG_HDR", "Select Provider to Login  filter: %s  (%u matches \u00b7 \u2191/\u2193 \u00b7 enter \u00b7 esc)")
add_cstr("TA_LO_HDR", "Select Provider to Logout  filter: %s  (%u stored \u00b7 \u2191/\u2193 \u00b7 enter \u00b7 esc)")
add_cstr("TA_LG_ROW", "%s%-24s (%s)  [%s]")
add_cstr("TA_LO_ROW", "%s%-28s [%s]")
add_cstr("TA_ST_API", "api key")
add_cstr("TA_ST_OA", "oauth")
add_cstr("TA_ST_ENV", "env")
add_cstr("TA_ST_STO", "stored")
add_cstr("TA_ST_DIS", "disabled")
add_cstr("TA_ST_UNS", "unsupported")
add_cstr("TA_LO_NONE", "No stored credentials to remove. Use /login first.")
add_cstr("TA_LO_DONE", "Removed stored credentials for %s.")
add_cstr("TA_LG_HON", "%s is disabled: Pi's sign-in uses another app's client ID or headers.")
add_cstr("TA_LG_UNSUP", "%s protocol is not supported yet; login refused.")
add_cstr("TA_LG_CLS", "%s has no chat models (classifier-only, out of scope).")
add_cstr("TA_LG_P_KEY", " Login to %s \u00b7 Enter API key (masked \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_URL", " Login to %s \u00b7 Enter server URL (blank for default \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_OPTK", " Login to %s \u00b7 Enter API key (optional, masked \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_CFAC", " Login to %s \u00b7 Enter Cloudflare account ID (enter \u00b7 esc) ")
add_cstr("TA_LG_P_CFGW", " Login to %s \u00b7 Enter Cloudflare AI Gateway ID (enter \u00b7 esc) ")
add_cstr("TA_ENV_CFAC", "CLOUDFLARE_ACCOUNT_ID")
add_cstr("TA_ENV_CFGW", "CLOUDFLARE_GATEWAY_ID")
add_cstr("TA_ENV_LLURL", "LLAMA_BASE_URL")
add_cstr("TA_LL_DEFURL", "http://127.0.0.1:8080/v1")
add_cstr("TA_LL_DEFK", "local")
add_cstr("TA_LG_SAVED", "Saved credentials for %s. Models ready in /model.")
add_cstr("TA_LG_BROK", "Cannot save: auth.json is malformed and was not overwritten.")
add_cstr("TA_LG_FAIL", "Failed to save credentials to auth.json.")
add_cstr("TA_LG_EMPTY", "Input cannot be empty. Login cancelled.")
add_cstr("TA_LG_CANC", "Login cancelled.")
add_cstr("TA_MT_HDR", "Select method for %s (\u2191/\u2193 \u00b7 enter \u00b7 esc)")
add_cstr("TA_MT_ROW", "%s%s")
add_cstr("TA_MT_BR0", "Bearer token")
add_cstr("TA_MT_BR1", "AWS profile")
add_cstr("TA_MT_BR2", "Existing AWS credential chain (IAM / env)")
add_cstr("TA_MT_VX0", "Google Cloud API key")
add_cstr("TA_MT_VX1", "Application Default Credentials (gcloud ADC)")
add_cstr("TA_MT_VX2", "Service account / credentials JSON file")
add_cstr("TA_MT_OA0", "Sign in with account (OAuth)")
add_cstr("TA_MT_OA1", "API key")
add_cstr("TA_MT_OA_BR", "Sign in with browser (OAuth)")
add_cstr("TA_MT_OA_DEV", "Sign in with device code (headless)")
add_cstr("TA_ID_CODEX_DEV", "openai-codex-device")
add_cstr("TA_ID_RAD_DEV", "radius-device")
add_cstr("TA_OA_PROMPT", " Sign in to %s \u00b7 Paste redirect URL or code + enter \u00b7 esc to cancel ")
add_cstr("TA_OA_START", "Starting account sign-in for %s...")
add_cstr("TA_OA_URL", "Open %s (paste redirect URL + enter, or esc)")
add_cstr("TA_OA_DEV", "Open %s and enter code: %s")
add_cstr("TA_OA_FAIL", "Account sign-in failed.")
add_cstr("TA_LG_P_AZURL", " Login to Azure \u00b7 Enter base URL or resource name (optional \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_BRTOK", " Login to %s \u00b7 Enter Bedrock bearer token (masked \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_BRPF", " Login to %s \u00b7 Enter AWS profile name (enter \u00b7 esc) ")
add_cstr("TA_LG_P_BRREG", " Login to Amazon Bedrock \u00b7 Enter AWS region (blank for us-east-1 \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_BRCH", " Login to %s \u00b7 Ambient AWS chain (AWS_PROFILE / IAM) \u00b7 press enter to save ")
add_cstr("TA_LG_P_VPROJ", " Login to %s \u00b7 Enter Google Cloud project ID (enter \u00b7 esc) ")
add_cstr("TA_LG_P_VLOC", " Login to Google Vertex AI \u00b7 Enter location (e.g. us-central1 \u00b7 enter \u00b7 esc) ")
add_cstr("TA_LG_P_GAC", " Login to Google Vertex AI \u00b7 Enter credentials JSON path (enter \u00b7 esc) ")
add_cstr("TA_HTTP_PFX", "http")
add_cstr("TA_ENV_AZURL", "AZURE_OPENAI_BASE_URL")
add_cstr("TA_ENV_AZRES", "AZURE_OPENAI_RESOURCE_NAME")
add_cstr("TA_ENV_AWSPF", "AWS_PROFILE")
add_cstr("TA_ENV_AWSREG", "AWS_REGION")
add_cstr("TA_ENV_VPROJ", "GOOGLE_CLOUD_PROJECT")
add_cstr("TA_ENV_VLOC", "GOOGLE_CLOUD_LOCATION")
add_cstr("TA_ENV_GAC", "GOOGLE_APPLICATION_CREDENTIALS")
add_cstr("TA_DEF", "default")
add_cstr("TA_SETFMT", "Provider: %s  \u00b7  Model: %s  \u00b7  Base URL: %s")
add_cstr("TA_COMPFMT", "Session context: %zu messages, ~%llu estimated tokens / 200k")
add_cstr("TA_MODSET", "Active model set to %s")
add_cstr("TA_PROVSET", "Active provider set to %s")
add_cstr("TA_SUBW", "w")
add_cstr("TA_SUBFMT", "subagents  %u/%zu completed \u00b7 %.2fms")
add_cstr("TA_DOT", ".")
add_bytes("TA_ALT_ON", b"\033[?1049h\033[?25l\033[2J")
add_bytes("TA_ALT_OFF", b"\033[?25h\033[?1049l")

add_cstr_list("TA_CMD_EXACT", [
    "/quit",
    "/exit",
    "/clear",
    "/help",
    "/settings",
    "/compact",
    "/model",
    "/login",
    "/logout",
])
add_cstr_list("TA_CMD_PFX", [
    "/model ",
    "/provider ",
    "/subagents",
    "/login ",
    "/trust-extension ",
])

add_cstr("TS_EMPTY", "")
add_cstr("TS_TRUNC_SFX", "... [truncated]")
add_cstr("TS_TOOL_ERR", "Tool error")
add_cstr("TS_DOT", ".")
add_cstr("TS_DOTDOT", "..")
add_cstr("TS_DOTGIT", ".git")
add_cstr("TS_NODE_MODS", "node_modules")
add_cstr("TS_HOME", "HOME")
add_cstr("TS_PCT_S", "%s")
add_cstr("TS_PCT_SS", "%s%s")
add_cstr("TS_PCT_S_SL_S", "%s/%s")
add_cstr("TS_PCT_SSS", "%s%s%s")
add_cstr("TS_PCT_ZUB", "%zuB")
add_cstr("TS_PCT_1FS", "%.1f%s")
add_cstr("TS_KB", "KB")
add_cstr("TS_MB", "MB")
add_bytes("TS_UTF8_BOM", b"\xef\xbb\xbf")
add_cstr("TS_SLASH", "/")
add_cstr("TS_NL", "\n")
add_cstr("TS_CRLF", "\r\n")
add_cstr("TS_RIFF", "RIFF")
add_cstr("TS_OP_ABORTED", "Operation aborted")
add_cstr("TS_ENOENT_OPEN", "ENOENT: open '%s' (%s)")
add_cstr("TS_READ_IMG", "Read image %s [%s]")
add_cstr("TS_OFF_OOB", "Offset %lld is beyond end of file (%zu lines total)")
add_cstr("TS_LINE_EXC", "[Line %zu is %s, exceeds %s limit]")
add_cstr("TS_LIM_TAG", " (%s limit)")
add_cstr("TS_SHOWING", "\n\n[Showing lines %zu-%zu of %zu%s. Use offset=%zu to continue.]")
add_cstr("TS_MORE_LINES", "\n\n[%zu more lines. Use offset=%zu to continue.]")
add_cstr("TS_LINES", "lines")
add_cstr("TS_BYTES", "bytes")
add_cstr("TS_DETAILS_JSON", '{"truncated":true,"truncatedBy":"%s","totalLines":%zu,"outputLines":%zu}')
add_cstr("TS_MKDIR_ERR", "mkdir %s: %s")
add_cstr("TS_WRITE_ERR", "write %s: %s")
add_cstr("TS_WROTE_OK", "Successfully wrote to %s")
add_cstr("TS_DIFF_LN", "%c%zu ")
add_cstr("TS_PATCH_HDR", "--- %s\n+++ %s\n")
add_cstr("TS_DIFF_GAP", "  ...\n")
add_cstr("TS_HUNK_HDR", "@@ -%zu,%zu +%zu,%zu @@\n")
add_cstr("TS_EDITS_EMPTY", "edits empty")
add_cstr("TS_OLDTEXT_EMPTY", "oldText empty in %s")
add_cstr("TS_NOT_FOUND_EDIT", "Could not find edits[%zu] in %s")
add_cstr("TS_FOUND_OCC", "Found %zu occurrences in %s")
add_cstr("TS_EDITS_OVERLAP", "edits overlap in %s")
add_cstr("TS_NO_CHANGES", "No changes in %s")
add_cstr("TS_ENOENT", "ENOENT")
add_cstr("TS_EACCES", "EACCES")
add_cstr("TS_COULD_NOT_EDIT", "Could not edit file: %s. Error code: %s.")
add_cstr("TS_EDIT_OK", "Successfully replaced %zu block(s) in %s.")
add_cstr("TS_NL_NL_LB", "\n\n[")
add_cstr("TS_LIM_REACHED", "%zu %s limit reached")
add_cstr("TS_DOT_SP", ". ")
add_cstr("TS_SZ_LIM", "%s limit reached")
add_cstr("TS_SOME_TRUNC", "Some lines truncated to %d chars")
add_cstr("TS_PATH_NOT_FOUND", "Path not found: %s")
add_cstr("TS_NOT_A_DIR", "Not a directory: %s")
add_cstr("TS_CANT_READ_DIR", "Cannot read directory: %s")
add_cstr("TS_EMPTY_DIR", "(empty directory)")
add_cstr("TS_ENTRIES", "entries")
add_cstr("TS_MID_GLOB", "/**/")
add_cstr("TS_STAR", "*")
add_cstr("TS_NO_FILES", "No files found matching pattern")
add_cstr("TS_RESULTS", "results")
add_cstr("TS_GREP_PFX", "%s%s%c%zu%c ")
add_cstr("TS_REGEX_META", ".^$*+?()[]{}|\\")
add_cstr("TS_INV_REGEX", "Invalid regex pattern")
add_cstr("TS_NO_MATCHES", "No matches found")
add_cstr("TS_MATCHES", "matches")
add_cstr("TS_CMD_ABORTED", "Command aborted")
add_cstr("TS_BAD_CWD", "Working directory does not exist: %s")
add_cstr("TS_BIN_BASH", "/bin/bash")
add_cstr("TS_NO_SHELL", "ENOENT: shell not found: %s")
add_cstr("TS_EXEC_FAIL", "exec failed")
add_cstr("TS_DEV_NULL", "/dev/null")
add_cstr("TS_DASH_C", "-c")
add_cstr("TS_NO_OUTPUT", "(no output)")
add_cstr("TS_CMD_TIMEOUT", "\n\nCommand timed out after %.2fs")
add_cstr("TS_CMD_AB_NL", "\n\nCommand aborted")
add_cstr("TS_CMD_EXIT", "\n\nCommand exited with code %d")
add_cstr("TS_PATH", "path")
add_cstr("TS_MISSING_PATH", "Missing path")
add_cstr("TS_OFFSET", "offset")
add_cstr("TS_LIMIT", "limit")
add_cstr("TS_CONTENT", "content")
add_cstr("TS_MISSING_PARAM", "Missing parameter")
add_cstr("TS_OLDTEXT", "oldText")
add_cstr("TS_NEWTEXT", "newText")
add_cstr("TS_EDITS", "edits")
add_cstr("TS_INV_EDIT", "Invalid edit input")
add_cstr("TS_EDIT_MISS_TXT", "Edit item missing text")
add_cstr("TS_PATTERN", "pattern")
add_cstr("TS_MISSING_PAT", "Missing pattern")
add_cstr("TS_GLOB", "glob")
add_cstr("TS_IGNORECASE", "ignoreCase")
add_cstr("TS_LITERAL", "literal")
add_cstr("TS_CONTEXT", "context")
add_cstr("TS_COMMAND", "command")
add_cstr("TS_MISSING_CMD", "Missing command")
add_cstr("TS_TIMEOUT", "timeout")
add_cstr_list("TS_SKIP_DIRS", [".", "..", ".git", "node_modules"])
add_bytes("TS_IMG_SIGS", b"\x89PNG\x00\xff\xd8\xff\x00GIF87a\x00GIF89a\x00WEBP\x00BM\x00")
add_bytes("TS_IMG_MIMES", b"image/png\x00image/jpeg\x00image/gif\x00image/gif\x00image/webp\x00image/bmp\x00")
add_bytes("TS_IMG_OFFS", b"\x00\x00\x00\x00\x08\x00")
add_bytes("TS_FUZZY_TBL", bytes([
    0xE3, 0x80, 0x80, 0x80, 0x20,
    0xE2, 0x80, 0x98, 0x9B, 0x27,
    0xE2, 0x80, 0x9C, 0x9F, 0x22,
    0xE2, 0x80, 0x90, 0x95, 0x2D,
    0xE2, 0x88, 0x92, 0x92, 0x2D,
    0xE2, 0x80, 0x82, 0x8A, 0x20,
    0xE2, 0x80, 0xAF, 0xAF, 0x20,
    0xE2, 0x81, 0x9F, 0x9F, 0x20,
]))
add_bytes("TS_BUILTIN_SPECS", b"read\x00path\x00\x00write\x00path\x00content\x00edit\x00path\x00edits\x00ls\x00\x00\x00find\x00pattern\x00\x00grep\x00pattern\x00\x00bash\x00command\x00\x00subagent\x00\x00\x00")
add_bytes("TS_BUILTIN_MODES", bytes([2, 1, 1, 2, 2, 2, 1, 2]))

add_cstr(
    "CLI_HELP",
    "Pi-ASM 1.4.0\n"
    "pi-metal [-v|-h|-p|--mode text|json|rpc|--tui|--list-models|--subagents N|--session F|--no-session|--provider P|--model M|--base-url URL|--api-key-env VAR|--max-tokens N|--system PROMPT|--mock] [prompt]\n"
    "TUI commands: /login [provider], /logout, /model, /provider, /help, /quit\n",
)
add_cstr("CLI_VER", "1.4.0\n")
add_cstr_list(
    "CLI_FLAGS",
    [
        "-v",
        "-h",
        "-p",
        "--mode",
        "--tui",
        "--subagents",
        "--session",
        "--no-session",
        "--provider",
        "--model",
        "--base-url",
        "--api-key-env",
        "--max-tokens",
        "--system",
        "--mock",
        "--version",
        "--help",
        "--print",
        "--list-models",
    ],
)
add_cstr_list("CLI_MODE", ["text", "json", "rpc"])
add_cstr_list("CLI_RPC", ["prompt", "get_state", "abort"])
add_bytes(
    "CLI_EVNAMES",
    b"agent_start\0agent_end\0turn_start\0turn_end\0message_start\0message_update\0message_end\0tool_execution_start\0tool_execution_update\0tool_execution_end\0",
)
add_bytes("CLI_EVKEYS", b'{"type":\0,"toolCallId":\0,"toolName":\0,"text":\0}\n\0')
add_cstr("CLI_RPCOK", '{"type":"response","command":"%s","success":true}\n')
add_cstr("CLI_GSFULL", '{"type":"response","command":"get_state","success":true,"data":{"messageCount":%zu,"isStreaming":%s}}\n')
add_cstr("CLI_ERRINV", '{"type":"response","success":false,"error":"invalid request"}\n')
add_cstr("CLI_ERRUNK", '{"type":"response","success":false,"error":"unknown command"}\n')
add_cstr("CLI_TYPE", "type")
add_cstr("CLI_MESSAGE", "message")
add_cstr("CLI_TRUE", "true")
add_cstr("CLI_FALSE", "false")
add_cstr("CLI_SUBFMT", "subagents=%d completed=%zu elapsed_ms=%.3f\n")
add_cstr("CLI_TASK", "task")
add_cstr("CLI_SNL", "%s\n")
add_cstr_list(
    "CLI_ENVS",
    [
        "ANTHROPIC_API_KEY",
        "OPENAI_API_KEY",
        "OPENCODE_API_KEY",
        "ANTHROPIC_BASE_URL",
        "OPENAI_BASE_URL",
    ],
)
add_bytes("CLI_FOPS", b"\x00\x01=\xb4<zV>NDBFjH?\x00\x01=\x02")
add_cstr("CLI_SKILL_FLAG", "--skill")
add_cstr("CLI_SKILL_ERR", "Expected --skill PATH with a readable skill and a one-shot prompt\n")
add_cstr("CLI_MOCK_FMT", "ok: %.*s")

add_cstr("EXT_SUFFIX", ".dylib")
add_cstr("EXT_ENTRY", "pm_extension_init_v1")
add_cstr_list(
    "EXT_RESERVED",
    [
        "quit",
        "exit",
        "clear",
        "help",
        "settings",
        "compact",
        "model",
        "provider",
        "subagents",
        "login",
        "logout",
        "trust-extension",
    ],
)

add_cstr("AG_MOCK", "mock response")
add_cstr("AG_INV_JSON", "Invalid tool arguments JSON")
add_cstr("AG_BLOCKED", "Tool blocked")
add_cstr("AG_FMT_SKIP", 'Tool "%s" skipped: output token limit')
add_cstr("AG_FMT_NF", "Tool %s not found")
add_cstr("AG_FMT_MARG", "Missing required argument: %s")

add_cstr("SUB_MISSING", "Missing task or tasks")
add_cstr("SUB_TASKS", "tasks")
add_cstr("SUB_PROMPT", "prompt")
add_cstr("SUB_MODEL", "model")
add_cstr("SUB_SYSTEM", "system")
add_cstr("SUB_POOL_ERR", "Failed to create subagent pool")
add_cstr("SUB_FAIL", "subagent failed")
add_cstr("SUB_SUB", "subagent")
add_cstr("SUB_MC", "max_concurrency")
add_cstr("SUB_J1", '{"id":%u,"status":"%s","output":')
add_cstr("SUB_JE", ',"error":')
add_cstr("SUB_J2", ',"turns":%u,"toolCalls":%u}')
add_bytes(
    "SUB_ST_OFFS",
    b"\x05\x0d\x15\x1f\x26pending\x00running\x00completed\x00failed\x00aborted\x00",
)

add_cstr("SS_CMQ", ',"')
add_cstr("SS_QC", '":')
add_cstr("SS_OB", "{")
add_cstr("SS_END2", "}}\n")
add_cstr("SS_NULL", "null")
add_cstr("SS_SESS_HDR", '{"type":"session","version":3')
add_cstr_list("SS_TYPES", ["session", "message", "compaction", "context_edit"])
add_cstr("SS_MESSAGE", "message")
add_cstr("SS_COMP", "compaction")
add_cstr("SS_CEDIT", "context_edit")
add_bytes(
    "SS_ROFFS",
    b"\x05\x0c\x11\x1b\x26system\x00user\x00assistant\x00toolResult\x00custom\x00\x00",
)
add_cstr("SS_PID", "parentId")
add_cstr("SS_TS", "timestamp")
add_cstr("SS_CWD", "cwd")
add_cstr("SS_ROLE", "role")
add_cstr("SS_TCID", "toolCallId")
add_cstr("SS_ISERR", "isError")
add_cstr("SS_SUM", "summary")
add_cstr("SS_FKEPT", "firstKeptEntryId")
add_cstr("SS_TOKB", "tokensBefore")
add_cstr("SS_TID", "targetId")
add_cstr("SS_REP", "replacement")
add_cstr("SS_LABEL", "label")
add_cstr("SS_FMT_UUID", "%08llx-%04llx-7000-8000-%012llx")
add_cstr("SS_FMT_ISO", "%Y-%m-%dT%H:%M:%SZ")

if (len(RAW) + 8) & 1:
    RAW.append(0)

add_bytes(
    "RS_ERR_KEYS",
    struct.pack("<6H", 0, OFFS["RS_PM_K_ERRMSG"], 0, OFFS["RS_K_MESSAGE"], OFFS["RS_K_DETAIL"], OFFS["RS_K_CODE"]),
)
add_bytes(
    "RS_RTY_TBL",
    bytes([0x2A, 0x23, 0x3F, 0x5B])
    + struct.pack("<4H", OFFS["RS_TY_STR"], OFFS["RS_TY_INT"], OFFS["RS_TY_BOOL"], OFFS["RS_TY_ARR"]),
)
add_bytes(
    "RS_MOD_DEFS",
    struct.pack("<4H", OFFS["RS_OAI_DEF_MOD"], OFFS["RS_CODEX_DEF_MOD"], OFFS["RS_AZ_DEF_MOD"], OFFS["RS_RAD_DEF_MOD"]),
)
add_bytes(
    "TA_PK_HDRS",
    struct.pack("<4H", OFFS["TA_PK_HDR"], OFFS["TA_LG_HDR"], OFFS["TA_LO_HDR"], OFFS["TA_MT_HDR"]),
)
add_bytes(
    "TA_METH_TBL",
    struct.pack(
        "<12H",
        OFFS["TA_MT_OA_BR"], OFFS["TA_MT_OA_DEV"], OFFS["TA_MT_OA1"],
        OFFS["TA_MT_OA0"], OFFS["TA_MT_OA1"], OFFS["TA_MT_OA1"],
        OFFS["TA_MT_BR0"], OFFS["TA_MT_BR1"], OFFS["TA_MT_BR2"],
        OFFS["TA_MT_VX0"], OFFS["TA_MT_VX1"], OFFS["TA_MT_VX2"],
    ),
)
add_bytes(
    "TA_MARK_TBL",
    b"".join(
        struct.pack("<6BH", r, c, w, fg, at, 0, OFFS[sid])
        for r, c, w, fg, at, sid in (
            (0, 1, 5, 14, 0, "TA_MK_TOP"),
            (0, 8, 0x80 | 9, 16, 1, "TA_MK_PI"),
            (0, 10, 0x80 | 11, 15, 1, "TA_MK_ASM"),
            (0, 16, 0x80 | 17, 3, 0, "TA_VER"),
            (1, 1, 5, 14, 0, "TA_MK_SIDE"),
            (1, 3, 1, 15, 1, "TA_MK_CORE"),
            (1, 8, 0x80 | 9, 3, 0, "TA_MK_SUB"),
            (2, 1, 5, 14, 0, "TA_MK_BOT"),
            (2, 8, 0x80 | 9, 2, 0, "TA_HDR_HINTS"),
        )
    ),
)


def lstep(empty, is_key, use_cnt, az_http, slot, nmask, nstep, env, dflt, nprompt):
    fl = (
        empty
        | (is_key << 2)
        | (use_cnt << 3)
        | (az_http << 4)
        | (slot << 5)
        | (nmask << 7)
        | (nstep << 8)
    )
    return struct.pack(
        "<4H",
        fl,
        OFFS[env] if env else 0,
        OFFS[dflt] if dflt else 0,
        OFFS[nprompt] if nprompt else 0,
    )


add_bytes(
    "TA_LOGIN_STEPS",
    b"".join([
        lstep(0, 1, 0, 0, 0, 0, 0, None, None, None),
        lstep(0, 1, 0, 0, 0, 0, 1, None, None, "TA_LG_P_CFAC"),
        lstep(0, 0, 0, 0, 0, 0, 0, "TA_ENV_CFAC", None, None),
        lstep(0, 0, 0, 0, 0, 0, 2, "TA_ENV_CFAC", None, "TA_LG_P_CFGW"),
        lstep(0, 0, 0, 0, 1, 0, 0, "TA_ENV_CFGW", None, None),
        lstep(2, 0, 0, 0, 0, 1, 1, "TA_ENV_LLURL", "TA_LL_DEFURL", "TA_LG_P_OPTK"),
        lstep(2, 1, 0, 0, 0, 0, 0, None, "TA_LL_DEFK", None),
        lstep(0, 1, 0, 0, 0, 0, 1, None, None, "TA_LG_P_AZURL"),
        lstep(1, 0, 0, 1, 0, 0, 0, None, None, None),
        lstep(0, 0, 0, 0, 0, 0, 1, "TA_ENV_VPROJ", None, "TA_LG_P_VLOC"),
        lstep(0, 0, 0, 0, 1, 0, 0, "TA_ENV_VLOC", None, None),
        lstep(0, 0, 0, 0, 1, 0, 2, "TA_ENV_VLOC", None, "TA_LG_P_GAC"),
        lstep(0, 0, 0, 0, 2, 0, 0, "TA_ENV_GAC", None, None),
        lstep(0, 1, 0, 0, 0, 0, 1, None, None, "TA_LG_P_BRREG"),
        lstep(0, 0, 0, 0, 0, 0, 1, "TA_ENV_AWSPF", None, "TA_LG_P_BRREG"),
        lstep(1, 0, 1, 0, 0, 0, 0, "TA_ENV_AWSREG", None, None),
    ]),
)

z = compress_best(bytes(RAW))
bss_len = ((len(RAW) + 8 + 7) & ~7)

defs_path = sys.argv[1]
blob_path = sys.argv[2]

with open(defs_path, "w") as out:
    out.write(f".equ PM_COMMON_BLOB_RAW_LEN, {len(RAW)}\n")
    out.write(f".equ PM_COMMON_BLOB_Z_LEN, {len(z)}\n")
    out.write(f".equ PM_COMMON_BSS_LEN, {bss_len}\n")
    for k, v in OFFS.items():
        out.write(f".equ {k}, {v}\n")

with open(blob_path, "w") as out:
    out.write(".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("Lpm_common_blob_z:\n")
    for i in range(0, len(z), 24):
        out.write("    .byte " + ",".join(str(b) for b in z[i:i + 24]) + "\n")
