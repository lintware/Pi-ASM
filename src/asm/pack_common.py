#!/usr/bin/env python3
import struct
import sys
import zlib

RAW = bytearray()
OFFS = {}
CSTR_SEEN = []
LIST_SEEN = []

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


STATIC_BYTES = {
    "AS_PROV_TBL", "CAT_S_BI_TBL", "RS_SCHEMA_TBL", "TS_BUILTIN_SPECS",
    "CLI_EVNAMES", "CLI_EVKEYS", "PS_CURL_SYMS", "PS_STOP_TBL", "PS_USAGE_KEYS",
}


def add_bytes(name, data):
    if name in STATIC_BYTES:
        LIST_SEEN.append(data)
        pos = RAW.find(data)
        if pos >= 0:
            OFFS[name] = pos + 8
            return
    OFFS[name] = len(RAW) + 8
    RAW.extend(data)


def add_cstr(name, s):
    CSTR_SEEN.append(s)
    b = s.encode("utf-8") + b"\x00"
    pos = RAW.find(b)
    if pos >= 0:
        OFFS[name] = pos + 8
        return
    off = len(RAW) + 8
    OFFS[name] = off
    RAW.extend(b)


def add_cstr_list(name, items):
    buf = bytearray()
    for s in items:
        buf.extend(s.encode("utf-8") + b"\x00")
    buf.append(0)
    b = bytes(buf)
    LIST_SEEN.append(b)
    pos = RAW.find(b)
    if pos >= 0:
        OFFS[name] = pos + 8
        return
    add_bytes(name, b)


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


def _populate():
    add_cstr("CS_EMPTY", "")
    add_cstr("RS_COMMA", ",")
    add_cstr("RS_RBRACE", "}")
    add_cstr("RS_RBRACK", "]")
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
    add_cstr("RS_J_STRICT_CL", ',"strict":null}')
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

    add_cstr("CS_EOBJ", "{}")
    add_cstr("CS_NL2", "\n\n")
    add_cstr("CS_COLSP", ": ")
    add_cstr("CS_DONE", "[DONE]")
    add_cstr("CS_HDR_CT", "Content-Type: application/json")
    add_cstr("CS_HDR_FORM", "Content-Type: application/x-www-form-urlencoded")
    add_cstr("CS_HDR_ACCEPT_SSE", "Accept: text/event-stream")
    add_cstr("CS_HDR_AUTH", "Authorization: Bearer ")
    add_cstr("CS_HDR_GKEY", "x-goog-api-key: ")
    add_cstr("CS_HDR_GPROJ", "x-goog-user-project: ")
    add_cstr("CS_IMAGE_ENV", "PI_IMAGE_PATH")
    add_cstr("CS_IMAGE_ERR", "PI_IMAGE_PATH: expected a readable regular PNG or JPEG up to 3 MiB")
    add_cstr("CS_HEX_UP", "0123456789ABCDEF")
    add_cstr("CS_PNG", "png")
    add_cstr("CS_JPEG", "jpeg")
    add_cstr("CS_ENV_MOD", "PI_MODEL")
    add_cstr("CS_HOME", "HOME")

    add_cstr("CS_G_DEF_URL", "https://generativelanguage.googleapis.com/v1beta")
    add_cstr("CS_G_DEF_MOD", "gemini-3.1-pro-preview")
    add_cstr("CS_G_ENV_KEY", "GEMINI_API_KEY")
    add_cstr("CS_G_ERR_KEY", "Missing GEMINI_API_KEY")
    add_cstr("CS_G_P_MODELS", "/models/")
    add_cstr("CS_G_P_STREAM", ":streamGenerateContent?alt=sse")
    add_cstr("CS_G_P_SC_CHK", ":streamGenerateContent")
    add_cstr("CS_G_P_MODELS_PFX", "models/")

    add_cstr("CS_V_PROV", "google-vertex")
    add_cstr("CS_V_ENV_KEY", "GOOGLE_CLOUD_API_KEY")
    add_cstr("CS_V_ENV_PROJ", "GOOGLE_CLOUD_PROJECT")
    add_cstr("CS_V_ENV_GPROJ", "GCLOUD_PROJECT")
    add_cstr("CS_V_ENV_LOC", "GOOGLE_CLOUD_LOCATION")
    add_cstr("CS_V_ENV_CREDS", "GOOGLE_APPLICATION_CREDENTIALS")
    add_cstr("CS_V_ADC_REL", "/.config/gcloud/application_default_credentials.json")
    add_cstr("CS_V_MARKER", "gcp-vertex-credentials")
    add_cstr("CS_V_LOC_TPL", "{location}")
    add_cstr("CS_V_GLOBAL", "global")
    add_cstr("CS_V_HTTPS", "https://")
    add_cstr("CS_V_HOST_GLB", "aiplatform.googleapis.com")
    add_cstr("CS_V_HOST_SFX", "-aiplatform.googleapis.com")
    add_cstr("CS_V_P_V1", "/v1")
    add_cstr("CS_V_P_V1B", "/v1beta")
    add_cstr("CS_V_P_PROJS", "/projects/")
    add_cstr("CS_V_P_LOCS", "/locations/")
    add_cstr("CS_V_P_PUBG", "/publishers/google/models/")
    add_cstr("CS_V_TOK_URL", "https://oauth2.googleapis.com/token")
    add_cstr("CS_V_K_TYPE", "type")
    add_cstr("CS_V_K_CID", "client_id")
    add_cstr("CS_V_K_CSEC", "client_secret")
    add_cstr("CS_V_K_REF", "refresh_token")
    add_cstr("CS_V_K_TURI", "token_uri")
    add_cstr("CS_V_K_QPROJ", "quota_project_id")
    add_cstr("CS_V_K_ATOK", "access_token")
    add_cstr("CS_V_FORM_0", "grant_type=refresh_token&client_id=")
    add_cstr("CS_V_FORM_1", "&client_secret=")
    add_cstr("CS_V_FORM_2", "&refresh_token=")
    add_cstr("CS_V_ERR_PL", "Vertex AI requires GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_LOCATION (or GOOGLE_CLOUD_API_KEY)")
    add_cstr("CS_V_ERR_SA", "Vertex AI service account JSON (RS256 JWT) is not supported yet; use GOOGLE_CLOUD_API_KEY or gcloud ADC")
    add_cstr("CS_V_ERR_ADC", "Vertex AI credentials not found; set GOOGLE_CLOUD_API_KEY or run gcloud auth application-default login")
    add_cstr("CS_V_ERR_TOK", "Vertex AI OAuth2 token refresh failed")
    add_cstr("CS_V_ERR_TLONG", "Vertex AI access token exceeds buffer size")
    add_cstr("CS_V_ERR_HTTPS", "Vertex AI token_uri must use https")
    add_cstr("CS_V_HTTP_LB", "http://127.0.0.1:")
    add_cstr("CS_ERR_NOTERM", "Stream ended without finish reason")
    add_cstr("CS_ERR_BADJSON", "Invalid JSON in stream event")
    add_cstr("CS_ERR_BADREG", "Invalid AWS region")
    add_cstr("CS_ERR_BADLOC", "Invalid Google Cloud location")
    add_cstr("CS_ERR_CRLF", "Invalid control character in credential or header")
    add_cstr("CS_ERR_VAL_LONG", "Configuration value exceeds maximum length")

    add_cstr("CS_G_J_SYS", '"systemInstruction":{"parts":[{"text":')
    add_cstr("CS_G_J_SYS_END", '}]},')
    add_cstr("CS_G_J_CONT0", '"contents":[')
    add_cstr("CS_G_J_U0", '{"role":"user","parts":[')
    add_cstr("CS_G_J_M0", '{"role":"model","parts":[')
    add_cstr("CS_G_J_PTXT", '{"text":')
    add_cstr("CS_G_J_PIMG0", '{"inlineData":{"mimeType":"image/')
    add_cstr("CS_G_J_PIMG1", '","data":"')
    add_cstr("CS_G_J_PIMG2", '"}}')
    add_cstr("CS_G_J_PFC0", '{"functionCall":{"name":')
    add_cstr("CS_G_J_PFC_ARGS", ',"args":')
    add_cstr("CS_G_J_PFC_ID", ',"id":')
    add_cstr("CS_G_J_TSIG", ',"thoughtSignature":')
    add_cstr("CS_G_J_PFR0", '{"functionResponse":{"name":')
    add_cstr("CS_G_J_PFR_OUT", ',"response":{"output":')
    add_cstr("CS_G_J_PFR_ERR", ',"response":{"error":')
    add_cstr("CS_G_J_TOOLS0", ',"tools":[{"functionDeclarations":[')
    add_cstr("CS_G_J_TD0", '{"name":')
    add_cstr("CS_G_J_TD_DESC", ',"description":')
    add_cstr("CS_G_J_TD_SCH", ',"parametersJsonSchema":')
    add_cstr("CS_G_J_TOOLS_END", ']}]')
    add_cstr("CS_G_J_GENCFG", ',"generationConfig":{"maxOutputTokens":')
    add_cstr("CS_G_J_CC", '}}')
    add_cstr("CS_G_J_ARR_END", ']}')

    add_cstr("CS_K_ERROR", "error")
    add_cstr("CS_K_MESSAGE", "message")
    add_cstr("CS_K_DETAIL", "detail")
    add_cstr("CS_K_PFEED", "promptFeedback")
    add_cstr("CS_K_BRSN", "blockReason")
    add_cstr("CS_G_ERR_BLK", "Prompt blocked: ")
    add_cstr("CS_K_TSIG", "thoughtSignature")
    add_cstr("CS_K_CANDS", "candidates")
    add_cstr("CS_K_CONTENT", "content")
    add_cstr("CS_K_PARTS", "parts")
    add_cstr("CS_K_TEXT", "text")
    add_cstr("CS_K_THOUGHT", "thought")
    add_cstr("CS_K_FCALL", "functionCall")
    add_cstr("CS_K_ID", "id")
    add_cstr("CS_K_NAME", "name")
    add_cstr("CS_K_ARGS", "args")
    add_cstr("CS_K_FINRSN", "finishReason")
    add_cstr("CS_K_USGMETA", "usageMetadata")
    add_cstr("CS_G_ERR_STOP", "Provider stopped with: ")
    add_cstr("CS_G_TCID_FMT", "%s_%llu_%u")

    add_cstr("CS_M_DEF_URL", "https://api.mistral.ai")
    add_cstr("CS_M_DEF_MOD", "devstral-medium-latest")
    add_cstr("CS_M_ENV_KEY", "MISTRAL_API_KEY")
    add_cstr("CS_M_ERR_KEY", "Missing MISTRAL_API_KEY")
    add_cstr("CS_M_P_V1CHAT", "/v1/chat/completions")
    add_cstr("CS_M_P_CHAT", "/chat/completions")
    add_cstr("CS_M_J_MOD", '{"model":')
    add_cstr("CS_M_J_MAXTOK", ',"max_tokens":')
    add_cstr("CS_M_J_STREAM", ',"stream":true')
    add_cstr("CS_M_J_TOOLS", ',"tools":[')
    add_cstr("CS_M_J_T0", '{"type":"function","function":{"name":')
    add_cstr("CS_M_J_DESC", ',"description":')
    add_cstr("CS_M_J_PARAMS", ',"parameters":')
    add_cstr("CS_M_J_STRICT", ',"strict":false}}')
    add_cstr("CS_M_J_MSGS", ',"messages":[')
    add_cstr("CS_M_J_RSYS", '{"role":"system","content":')
    add_cstr("CS_M_J_RUSER", '{"role":"user","content":')
    add_cstr("CS_M_J_RUARR", '{"role":"user","content":[{"type":"text","text":')
    add_cstr("CS_M_J_UIMG0", '},{"type":"image_url","image_url":"data:image/')
    add_cstr("CS_M_J_UIMG1", ';base64,')
    add_cstr("CS_M_J_UIMG2", '"}]}')
    add_cstr("CS_M_J_RASST", '{"role":"assistant","prefix":false')
    add_cstr("CS_M_J_ACONT", ',"content":[{"type":"text","text":')
    add_cstr("CS_M_J_ACEND", '}]')
    add_cstr("CS_M_J_ATCS", ',"tool_calls":[')
    add_cstr("CS_M_J_TC0", '{"id":')
    add_cstr("CS_M_J_TCFN", ',"type":"function","function":{"name":')
    add_cstr("CS_M_J_TCARG", ',"arguments":')
    add_cstr("CS_M_J_TCEND", '},"index":0}')
    add_cstr("CS_M_J_RTOOL", '{"role":"tool","tool_call_id":')
    add_cstr("CS_M_J_TNAME", ',"name":')
    add_cstr("CS_M_J_TCONT", ',"content":[{"type":"text","text":')
    add_cstr("CS_M_J_TEND", '}]}')
    add_cstr("CS_M_ERR_PFX", "[tool error] ")
    add_cstr("CS_M_NO_OUT", "(no tool output)")
    add_cstr("CS_K_CHOICES", "choices")
    add_cstr("CS_K_DELTA", "delta")
    add_cstr("CS_K_TCALLS", "tool_calls")
    add_cstr("CS_K_INDEX", "index")
    add_cstr("CS_K_FUNC", "function")
    add_cstr("CS_K_ARGUMENTS", "arguments")
    add_cstr("CS_K_FIN_RSN", "finish_reason")
    add_cstr("CS_K_USAGE", "usage")
    add_cstr("CS_K_PTD1", "prompt_tokens_details")
    add_cstr("CS_K_PTD2", "prompt_token_details")
    add_cstr("CS_K_CACHED_T", "cached_tokens")
    add_cstr("CS_K_NCACHED_T", "num_cached_tokens")
    add_cstr("CS_M_NULL", "null")
    add_cstr("CS_M_ERR_SRV", "Provider stopped with: error (server error)")
    add_cstr("CS_M_TC_SEED", "toolcall:%lld")
    add_cstr("CS_ALNUM36", "0123456789abcdefghijklmnopqrstuvwxyz")

    add_cstr("CS_B_PROV", "amazon-bedrock")
    add_cstr("CS_B_DEF_MOD", "us.anthropic.claude-opus-4-6-v1")
    add_cstr("CS_B_DEF_REG", "us-east-1")
    add_cstr("CS_B_ENV_BEARER", "AWS_BEARER_TOKEN_BEDROCK")
    add_cstr("CS_B_ENV_SKIP", "AWS_BEDROCK_SKIP_AUTH")
    add_cstr("CS_B_ENV_REG", "AWS_REGION")
    add_cstr("CS_B_ENV_DREG", "AWS_DEFAULT_REGION")
    add_cstr("CS_B_ENV_PROF", "AWS_PROFILE")
    add_cstr("CS_B_ENV_AK", "AWS_ACCESS_KEY_ID")
    add_cstr("CS_B_ENV_SK", "AWS_SECRET_ACCESS_KEY")
    add_cstr("CS_B_ENV_ST", "AWS_SESSION_TOKEN")
    add_cstr("CS_B_ENV_CFILE", "AWS_SHARED_CREDENTIALS_FILE")
    add_cstr("CS_B_ENV_CFGFILE", "AWS_CONFIG_FILE")
    add_cstr("CS_B_AWS_CREDS", "/.aws/credentials")
    add_cstr("CS_B_AWS_CFG", "/.aws/config")
    add_cstr("CS_B_DEF_PROF", "default")
    add_cstr("CS_B_PROF_PFX", "profile ")
    add_cstr("CS_B_INI_AK", "aws_access_key_id")
    add_cstr("CS_B_INI_SK", "aws_secret_access_key")
    add_cstr("CS_B_INI_ST", "aws_session_token")
    add_cstr("CS_B_INI_REG", "region")
    add_cstr("CS_B_ARN_PFX", "arn:aws")
    add_cstr("CS_B_BEDROCK_SEG", ":bedrock:")
    add_cstr("CS_B_HOST_PFX", "https://bedrock-runtime.")
    add_cstr("CS_B_HOST_SFX", ".amazonaws.com")
    add_cstr("CS_B_HOST_CN", ".amazonaws.com.cn")
    add_cstr("CS_B_HOST_CHK", "bedrock-runtime.")
    add_cstr("CS_B_HOST_FIPS", "bedrock-runtime-fips.")
    add_cstr("CS_B_P_MODEL", "/model/")
    add_cstr("CS_B_P_CSTREAM", "/converse-stream")
    add_cstr("CS_B_ERR_CREDS", "Missing Amazon Bedrock credentials (set AWS_BEARER_TOKEN_BEDROCK, AWS_PROFILE, or AWS_ACCESS_KEY_ID + AWS_SECRET_ACCESS_KEY)")
    add_cstr("CS_B_ERR_CRC", "Bedrock EventStream CRC mismatch")
    add_cstr("CS_B_ERR_TRUNC", "Bedrock EventStream ended mid-frame")
    add_cstr("CS_B_SIG_AWS4", "AWS4")
    add_cstr("CS_B_SIG_SVC", "bedrock")
    add_cstr("CS_B_SIG_REQ", "aws4_request")
    add_cstr("CS_B_SIG_ALG", "AWS4-HMAC-SHA256")
    add_cstr("CS_B_SIG_POST", "POST\n")
    add_cstr("CS_B_SIG_H0", "content-type:application/json\nhost:")
    add_cstr("CS_B_SIG_H1", "\nx-amz-content-sha256:")
    add_cstr("CS_B_SIG_H2", "\nx-amz-date:")
    add_cstr("CS_B_SIG_H3", "\nx-amz-security-token:")
    add_cstr("CS_B_SIG_SH", "content-type;host;x-amz-content-sha256;x-amz-date")
    add_cstr("CS_B_SIG_SH_TOK", "content-type;host;x-amz-content-sha256;x-amz-date;x-amz-security-token")
    add_cstr("CS_B_HDR_DATE", "X-Amz-Date: ")
    add_cstr("CS_B_HDR_SHA", "X-Amz-Content-Sha256: ")
    add_cstr("CS_B_HDR_TOK", "X-Amz-Security-Token: ")
    add_cstr("CS_B_HDR_AUTH0", "Authorization: AWS4-HMAC-SHA256 Credential=")
    add_cstr("CS_B_HDR_AUTH1", ", SignedHeaders=")
    add_cstr("CS_B_HDR_AUTH2", ", Signature=")
    add_cstr("CS_B_AMZDATE_FMT", "%04d%02d%02dT%02d%02d%02dZ")
    add_cstr("CS_B_EMPTY_TXT", "<empty>")

    add_cstr("CS_B_J_SYS0", '"system":[{"text":')
    add_cstr("CS_B_J_SYS1", '}],')
    add_cstr("CS_B_J_MSGS0", '"messages":[')
    add_cstr("CS_B_J_U0", '{"role":"user","content":[')
    add_cstr("CS_B_J_A0", '{"role":"assistant","content":[')
    add_cstr("CS_B_J_TXT", '{"text":')
    add_cstr("CS_B_J_IMG0", '{"image":{"format":"')
    add_cstr("CS_B_J_IMG1", '","source":{"bytes":"')
    add_cstr("CS_B_J_IMG2", '"}}}')
    add_cstr("CS_B_J_TU0", '{"toolUse":{"toolUseId":')
    add_cstr("CS_B_J_TU_NAME", ',"name":')
    add_cstr("CS_B_J_TU_IN", ',"input":')
    add_cstr("CS_B_J_TR0", '{"toolResult":{"toolUseId":')
    add_cstr("CS_B_J_TR_C", ',"content":[{"text":')
    add_cstr("CS_B_J_TR_OK", '}],"status":"success"}}')
    add_cstr("CS_B_J_TR_ER", '}],"status":"error"}}')
    add_cstr("CS_B_J_INF", ',"inferenceConfig":{"maxTokens":')
    add_cstr("CS_B_J_TCFG", ',"toolConfig":{"tools":[')
    add_cstr("CS_B_J_TSPEC", '{"toolSpec":{"name":')
    add_cstr("CS_B_J_TS_IN", ',"inputSchema":{"json":')
    add_cstr("CS_B_J_TS_END", '}}}')

    add_cstr("CS_B_V_EXCEP", "exception")
    add_cstr("CS_B_V_ERROR", "error")
    add_cstr("CS_B_K_MSG_CAP", "Message")
    add_cstr("CS_B_K_CBIDX", "contentBlockIndex")
    add_cstr("CS_B_K_START", "start")
    add_cstr("CS_B_K_TUSE", "toolUse")
    add_cstr("CS_B_K_TUID", "toolUseId")
    add_cstr("CS_B_K_INPUT", "input")
    add_cstr("CS_B_K_SRSN", "stopReason")
    OFFS["CS_SCHEMA_TBL"] = OFFS["RS_SCHEMA_TBL"]

    add_cstr_list("CS_ERR_OBJ_KEYS", ["message", "Message", "detail"])
    add_cstr_list("CS_G_TCID_PFX", ["claude-", "gpt-oss-", "gemini-"])
    add_cstr_list("CS_G_STOP_TBL", ["STOP", "MAX_TOKENS"])
    add_cstr_list("CS_G_USG_KEYS", [
        "promptTokenCount",
        "candidatesTokenCount",
        "thoughtsTokenCount",
        "cachedContentTokenCount",
        "totalTokenCount",
    ])
    add_cstr_list("CS_V_CREDS_TYPES", ["service_account", "authorized_user"])
    add_cstr_list("CS_M_USG_KEYS", ["prompt_tokens", "completion_tokens", "total_tokens"])
    add_cstr_list("CS_M_STOP_TBL", ["stop", "tool_calls", "length", "model_length", "error"])
    add_cstr_list("CS_B_EV_TBL", ["contentBlockStart", "contentBlockDelta", "messageStop", "metadata"])
    add_cstr_list("CS_B_SR_TBL", ["end_turn", "stop_sequence", "tool_use", "max_tokens", "model_context_window_exceeded"])
    add_cstr_list("CS_B_USG_KEYS", [
        "inputTokens",
        "outputTokens",
        "cacheReadInputTokens",
        "cacheWriteInputTokens",
        "totalTokens",
    ])
    add_cstr_list("CS_B_HDR_TBL", [
        ":message-type",
        ":event-type",
        ":exception-type",
        ":error-code",
        ":error-message",
    ])
    add_bytes("CS_B_HTYPE_LEN", bytes([0, 0, 1, 2, 4, 8, 255, 254, 8, 16]))

    add_script("CS_SCR_G_IMG", [
        (OP_CH, ","),
        (OP_LIT, "CS_G_J_PIMG0"),
        (OP_LIT_SLOT, 0),
        (OP_LIT, "CS_G_J_PIMG1"),
        (OP_RAW, 1),
        (OP_LIT, "CS_G_J_PIMG2"),
    ])
    add_script("CS_SCR_G_GEN", [
        (OP_LIT, "CS_G_J_GENCFG"),
        (OP_U64, 0),
        (OP_LIT, "CS_G_J_CC"),
    ])
    add_script("CS_SCR_M_HDR", [
        (OP_KV, "CS_M_J_MOD", 0),
        (OP_KV_U64, "CS_M_J_MAXTOK", 1),
        (OP_LIT, "CS_M_J_STREAM"),
    ])
    add_script("CS_SCR_M_UIMG", [
        (OP_LIT, "CS_M_J_UIMG0"),
        (OP_LIT_SLOT, 0),
        (OP_LIT, "CS_M_J_UIMG1"),
        (OP_RAW, 1),
        (OP_LIT, "CS_M_J_UIMG2"),
    ])
    add_script("CS_SCR_M_TC", [
        (OP_KV, "CS_M_J_TC0", 0),
        (OP_KV, "CS_M_J_TCFN", 1),
        (OP_KVN, "CS_M_J_TCARG", 2),
        (OP_LIT, "CS_M_J_TCEND"),
    ])
    add_script("CS_SCR_B_IMG", [
        (OP_CH, ","),
        (OP_LIT, "CS_B_J_IMG0"),
        (OP_LIT_SLOT, 0),
        (OP_LIT, "CS_B_J_IMG1"),
        (OP_RAW, 1),
        (OP_LIT, "CS_B_J_IMG2"),
    ])
    add_script("CS_SCR_B_TU", [
        (OP_KV, "CS_B_J_TU0", 0),
        (OP_KV, "CS_B_J_TU_NAME", 1),
        (OP_LIT, "CS_B_J_TU_IN"),
    ])
    add_script("CS_SCR_B_CREQ0", [
        (OP_LIT, "CS_B_SIG_POST"),
        (OP_CSTR, 0),
        (OP_LIT, "CS_NL2"),
        (OP_LIT, "CS_B_SIG_H0"),
        (OP_CSTR, 1),
        (OP_LIT, "CS_B_SIG_H1"),
        (OP_CSTR, 2),
        (OP_LIT, "CS_B_SIG_H2"),
        (OP_CSTR, 3),
    ])
    add_script("CS_SCR_B_CREQ1", [
        (OP_LIT, "CS_NL2"),
        (OP_LIT_SLOT, 0),
        (OP_CH, "\n"),
        (OP_CSTR, 1),
    ])
    add_script("CS_SCR_B_SCOPE", [
        (OP_CSTR, 0),
        (OP_CH, "/"),
        (OP_CSTR, 1),
        (OP_CH, "/"),
        (OP_LIT, "CS_B_SIG_SVC"),
        (OP_CH, "/"),
        (OP_LIT, "CS_B_SIG_REQ"),
    ])
    add_script("CS_SCR_B_STS", [
        (OP_LIT, "CS_B_SIG_ALG"),
        (OP_CH, "\n"),
        (OP_CSTR, 0),
        (OP_CH, "\n"),
        (OP_RAW, 1),
        (OP_CH, "\n"),
        (OP_CSTR, 3),
    ])
    add_script("CS_SCR_B_AUTH", [
        (OP_LIT, "CS_B_HDR_AUTH0"),
        (OP_CSTR, 0),
        (OP_CH, "/"),
        (OP_RAW, 1),
        (OP_LIT, "CS_B_HDR_AUTH1"),
        (OP_LIT_SLOT, 3),
        (OP_LIT, "CS_B_HDR_AUTH2"),
        (OP_CSTR, 4),
    ])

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
        "CS_V_ADC_FIELDS",
        struct.pack(
            "<6H",
            OFFS["CS_V_K_CID"], OFFS["CS_V_FORM_0"],
            OFFS["CS_V_K_CSEC"], OFFS["CS_V_FORM_1"],
            OFFS["CS_V_K_REF"], OFFS["CS_V_FORM_2"],
        ),
    )
    add_bytes(
        "CS_B_SIGV4_ENV",
        struct.pack("<3H", OFFS["CS_B_ENV_AK"], OFFS["CS_B_ENV_SK"], OFFS["CS_B_ENV_ST"]),
    )
    add_bytes(
        "CS_B_SIGV4_INI",
        struct.pack("<3H", OFFS["CS_B_INI_AK"], OFFS["CS_B_INI_SK"], OFFS["CS_B_INI_ST"]),
    )
    for _tname, _tkeys in (
        ("TOOL_FMT_OAI", ("RS_J_TOOLS", "RS_J_RT0", "RS_J_DESC", "RS_J_PARAMS", "RS_RBRACE", "RS_RBRACK")),
        ("TOOL_FMT_CODEX", ("RS_J_TOOLS", "RS_J_RT0", "RS_J_DESC", "RS_J_PARAMS", "RS_J_STRICT_CL", "RS_RBRACK")),
        ("TOOL_FMT_RADIUS", ("RS_PM_J_TADD", "RS_J_PMT0", "RS_J_DESC", "RS_J_PARAMS", "RS_RBRACE", "RS_RBRACK")),
        ("TOOL_FMT_GOOGLE", ("CS_G_J_TOOLS0", "CS_G_J_TD0", "CS_G_J_TD_DESC", "CS_G_J_TD_SCH", "RS_RBRACE", "CS_G_J_TOOLS_END")),
        ("TOOL_FMT_MISTRAL", ("CS_M_J_TOOLS", "CS_M_J_T0", "CS_M_J_DESC", "CS_M_J_PARAMS", "CS_M_J_STRICT", "RS_RBRACK")),
        ("TOOL_FMT_BEDROCK", ("CS_B_J_TCFG", "CS_B_J_TSPEC", "CS_M_J_DESC", "CS_B_J_TS_IN", "CS_B_J_TS_END", "CS_G_J_ARR_END")),
    ):
        add_bytes(_tname, struct.pack("<6H", *(OFFS[k] for k in _tkeys)))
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

    add_cstr("OS_B64URL", "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
    add_cstr("OS_HEX_LO", "0123456789abcdef")
    add_cstr("OS_LOCALHOST", "localhost")
    add_cstr("OS_LOOPBACK", "127.0.0.1")
    add_cstr("OS_HTTP_PFX", "http://")
    add_cstr("OS_HTTPS_PFX", "https://")
    add_cstr("OS_HTTP_LOOP", "http://127.0.0.1")
    add_cstr("OS_OPEN_BIN", "/usr/bin/open")
    add_cstr("OS_DEVNULL", "/dev/null")
    add_cstr("OS_ORIGINATOR", "pi-asm")
    add_cstr("OS_ENV_CB_HOST", "PI_OAUTH_CALLBACK_HOST")
    add_cstr("OS_ENV_KIMI_1", "KIMI_CODE_OAUTH_HOST")
    add_cstr("OS_ENV_KIMI_2", "KIMI_OAUTH_HOST")
    add_cstr("OS_TENV_BASE", "PI_OAUTH_TEST_BASE_URL")
    add_cstr("OS_TENV_MINT", "PI_OAUTH_TEST_MINT_URL")
    add_cstr("OS_TENV_PORT", "PI_OAUTH_TEST_CALLBACK_PORT")
    add_cstr("OS_TENV_TIMEOUT", "PI_OAUTH_TEST_TIMEOUT_MS")
    add_cstr("OS_TENV_NOBROWSER", "PI_OAUTH_TEST_NO_BROWSER")
    add_cstr("OS_TENV_POLLMIN", "PI_OAUTH_TEST_POLL_MIN_MS")
    add_cstr_list("OS_PID_TBL", [
        "openai-codex",
        "openai-codex-device",
        "openai",
        "openai-chatgpt",
        "xai",
        "kimi-coding",
        "meta",
        "openrouter",
        "radius",
        "radius-device",
    ])
    add_cstr("OS_HDR_FORM", "Content-Type: application/x-www-form-urlencoded")
    add_cstr("OS_HDR_JSON", "Content-Type: application/json")
    add_cstr("OS_HDR_ACCEPT", "Accept: application/json")
    add_cstr("OS_HDR_AUTH_BR", "Authorization: Bearer ")
    add_cstr("OS_HDR_META_VER", "x-api-version: 1.0.0")
    add_cstr("OS_OAI_BASE", "https://auth.openai.com")
    add_cstr("OS_CODEX_CID", "app_EMoamEEZ73f0CkXaXp7hrann")
    add_cstr("OS_CODEX_AUTH_P", "/oauth/authorize")
    add_cstr("OS_CODEX_TOK_P", "/oauth/token")
    add_cstr("OS_CODEX_DEV_UC_P", "/api/accounts/deviceauth/usercode")
    add_cstr("OS_CODEX_DEV_TK_P", "/api/accounts/deviceauth/token")
    add_cstr("OS_CODEX_DEV_VR_P", "/codex/device")
    add_cstr("OS_CODEX_DEV_RD_P", "/deviceauth/callback")
    add_cstr("OS_CODEX_SCOPE", "openid profile email offline_access")
    add_cstr("OS_CODEX_CB_PATH", "/auth/callback")
    add_cstr("OS_CGPT_CID", "dynamic_agent_client")
    add_cstr("OS_CGPT_AUTH_P", "/api/accounts/authorize")
    add_cstr("OS_CGPT_TOK_P", "/api/accounts/oauth/token")
    add_cstr("OS_CGPT_RES", "https://api.openai.com/v1")
    add_cstr("OS_CGPT_SCOPE", "openid profile email offline_access resource.invoke chatgpt.tokens.use.direct")
    add_cstr("OS_CGPT_DIRECT_SC", "chatgpt.tokens.use.direct")
    add_cstr("OS_URN_UUID", "urn:uuid:")
    add_cstr("OS_XAI_BASE", "https://auth.x.ai")
    add_cstr("OS_XAI_CID", "b1a00492-073a-47ea-816f-4c329264a828")
    add_cstr("OS_XAI_SCOPE", "openid profile email offline_access grok-cli:access api:access")
    add_cstr("OS_XAI_DEV_P", "/oauth2/device/code")
    add_cstr("OS_XAI_TOK_P", "/oauth2/token")
    add_cstr("OS_KIMI_BASE", "https://auth.kimi.com")
    add_cstr("OS_KIMI_CID", "17e5f671-d194-4dfb-9706-5516cb48c098")
    add_cstr("OS_KIMI_DEV_P", "/api/oauth/device_authorization")
    add_cstr("OS_KIMI_TOK_P", "/api/oauth/token")
    add_cstr("OS_META_AUTH_BASE", "https://auth.meta.com")
    add_cstr("OS_META_MINT_BASE", "https://api.meta.ai")
    add_cstr("OS_META_CID", "1031625952748946")
    add_cstr("OS_META_DEV_P", "/oidc/device/authorization/")
    add_cstr("OS_META_TOK_P", "/oidc/device/token/")
    add_cstr("OS_META_MINT_P", "/muse-code/key")
    add_cstr("OS_EOBJ", "{}")
    add_cstr("OS_OR_BASE", "https://openrouter.ai")
    add_cstr("OS_OR_AUTH_P", "/auth")
    add_cstr("OS_OR_TOK_P", "/api/v1/auth/keys")
    add_cstr("OS_OR_CB_PFX", "/oauth/callback/")
    add_cstr("OS_RAD_BASE", "https://radius.pi.dev")
    add_cstr("OS_RAD_CID", "pi-gateway")
    add_cstr("OS_RAD_SCOPE", "gateway offline_access")
    add_cstr("OS_RAD_DISC_P", "/v1/oauth")
    add_cstr("OS_RAD_TOK_P", "/v1/oauth/token")
    add_cstr("OS_RAD_DEV_P", "/v1/oauth/device")
    add_cstr("OS_RAD_CB_PATH", "/oauth/callback")
    add_cstr("OS_P_RESP_TYPE", "response_type")
    add_cstr("OS_P_CODE", "code")
    add_cstr("OS_P_CID", "client_id")
    add_cstr("OS_P_REDIR", "redirect_uri")
    add_cstr("OS_P_SCOPE", "scope")
    add_cstr("OS_P_CHAL", "code_challenge")
    add_cstr("OS_P_CHAL_M", "code_challenge_method")
    add_cstr("OS_P_S256", "S256")
    add_cstr("OS_P_STATE", "state")
    add_cstr("OS_P_ID_ORG", "id_token_add_organizations")
    add_cstr("OS_P_CODEX_SIMP", "codex_cli_simplified_flow")
    add_cstr("OS_P_TRUE", "true")
    add_cstr("OS_P_ORIG", "originator")
    add_cstr("OS_P_GRANT", "grant_type")
    add_cstr("OS_P_GT_CODE", "authorization_code")
    add_cstr("OS_P_GT_REF", "refresh_token")
    add_cstr("OS_P_GT_DEV", "urn:ietf:params:oauth:grant-type:device_code")
    add_cstr("OS_P_VERIF", "code_verifier")
    add_cstr("OS_P_AGENT_HINT", "agent_name_hint")
    add_cstr("OS_P_HOST_ID", "ext_agent_host_id")
    add_cstr("OS_P_RES", "resource")
    add_cstr("OS_P_NONCE", "nonce")
    add_cstr("OS_P_REFERRER", "referrer")
    add_cstr("OS_P_DEV_CODE", "device_code")
    add_cstr("OS_P_CB_URL", "callback_url")
    add_cstr("OS_P_HANDOFF", "handoff")
    add_cstr("OS_P_URL", "url")
    add_cstr("OS_P_ERROR", "error")
    add_cstr("OS_JK_ACCESS", "access_token")
    add_cstr("OS_JK_REFRESH", "refresh_token")
    add_cstr("OS_JK_EXPIRES", "expires_in")
    add_cstr("OS_JK_ID_TOKEN", "id_token")
    add_cstr("OS_JK_SCOPE", "scope")
    add_cstr("OS_JK_DEV_AUTH_ID", "device_auth_id")
    add_cstr("OS_JK_DEV_CODE", "device_code")
    add_cstr("OS_JK_USER_CODE", "user_code")
    add_cstr("OS_JK_INTERVAL", "interval")
    add_cstr("OS_JK_AUTH_CODE", "authorization_code")
    add_cstr("OS_JK_CODE_VERIF", "code_verifier")
    add_cstr("OS_JK_VERIF_URI", "verification_uri")
    add_cstr("OS_JK_VERIF_URIC", "verification_uri_complete")
    add_cstr("OS_JK_ERROR", "error")
    add_cstr("OS_JK_CODE", "code")
    add_cstr("OS_JK_API_KEY", "api_key")
    add_cstr("OS_JK_KEY", "key")
    add_cstr("OS_JK_AUTH_EP", "authorizationEndpoint")
    add_cstr("OS_ERR_CODEX_PEND", "deviceauth_authorization_pending")
    add_cstr("OS_ERR_SLOW", "slow_down")
    add_cstr("OS_ERR_DENIED", "access_denied")
    add_cstr("OS_ERR_ADENIED", "authorization_denied")
    add_cstr_list("OS_DEV_ERR_TBL", [
        "authorization_pending",
        "slow_down",
        "access_denied",
        "authorization_denied",
        "expired_token",
    ])
    add_cstr("OS_J_CID0", '{"client_id":')
    add_cstr("OS_J_DAI0", '{"device_auth_id":')
    add_cstr("OS_J_UC", ',"user_code":')
    add_cstr("OS_J_OR0", '{"code":')
    add_cstr("OS_J_OR1", ',"code_verifier":')
    add_cstr("OS_J_OR2", ',"code_challenge_method":"S256"}')
    add_cstr(
        "OS_HTTP_200",
        "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        "<!doctype html><html><body style=\"font-family:system-ui;background:#09090b;color:#fafafa;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0\">"
        "<div><h1>Authentication successful</h1><p>Signed in to pi-asm. You may close this window.</p></div></body></html>",
    )
    add_cstr(
        "OS_HTTP_400_STATE",
        "HTTP/1.1 400 Bad Request\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        "<!doctype html><html><body><h1>Authentication failed</h1><p>State mismatch.</p></body></html>",
    )
    add_cstr(
        "OS_HTTP_400_BAD",
        "HTTP/1.1 400 Bad Request\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        "<!doctype html><html><body><h1>Authentication failed</h1><p>Invalid callback request.</p></body></html>",
    )
    add_cstr(
        "OS_HTTP_404",
        "HTTP/1.1 404 Not Found\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        "<!doctype html><html><body><h1>Not found</h1><p>Callback route not found.</p></body></html>",
    )
    add_cstr("OS_ST_WAIT", "Waiting for sign-in in browser (or paste redirect URL)...")
    add_cstr("OS_ST_WAIT_DEV", "Waiting for device authorization...")
    add_cstr("OS_ST_EXCH", "Exchanging authorization code for tokens...")
    add_cstr("OS_ST_MINT", "Enabling Meta Model API access...")
    add_cstr("OS_ST_CANCEL", "Login cancelled")
    add_cstr("OS_ST_TIMEOUT", "Sign-in timed out")
    add_cstr("OS_ST_STATE_ERR", "OAuth state mismatch")
    add_cstr("OS_ST_PORT_BUSY", "Callback port is already in use")
    add_cstr("OS_ST_UNSUP", "Account sign-in is not supported for this provider")
    add_cstr("OS_ST_TOKEN_LONG", "OAuth token exceeds credential buffer capacity")
    add_cstr("OS_ST_FAILED", "OAuth sign-in failed")
    add_cstr("OS_ST_DENIED", "Authorization was denied")
    add_cstr("OS_ST_EXPIRED", "Device code expired")
    add_cstr("OS_ST_BAD_URI", "Untrusted verification URI")
    add_cstr("OS_ST_BAD_URL", "Invalid pasted callback URL")
    add_cstr("OS_ST_PASTE_LONG", "Pasted input is too long")
    add_cstr("OS_SET_FILE", "/settings.json")
    add_cstr("OS_K_DEVID", "deviceId")
    add_cstr("OS_J_OPEN", "{\n")
    add_cstr("OS_J_CLOSE", "\n}\n")
    add_cstr("OS_J_SEP", ",\n")
    add_cstr("OS_J_IND2", "  ")
    add_cstr("OS_J_COL", ": ")
    add_cstr("OS_J_DEVID_K", '  "deviceId": ')

    def add_form_script(name, items):
        if len(RAW) & 1:
            RAW.append(0)
        b = bytearray()
        for k, v in items:
            if isinstance(v, int):
                b.extend(struct.pack("<HH", OFFS[k], 0x8000 | v))
            else:
                b.extend(struct.pack("<HH", OFFS[k], OFFS[v]))
        b.extend(b"\x00\x00")
        add_bytes(name, bytes(b))

    add_form_script("OS_F_CODEX_EXCH", [
        ("OS_P_GRANT", "OS_P_GT_CODE"),
        ("OS_P_CID", "OS_CODEX_CID"),
        ("OS_P_CODE", 0),
        ("OS_P_VERIF", 1),
        ("OS_P_REDIR", 2),
    ])
    add_form_script("OS_F_CODEX_AUTH", [
        ("OS_P_RESP_TYPE", "OS_P_CODE"),
        ("OS_P_CID", "OS_CODEX_CID"),
        ("OS_P_REDIR", 0),
        ("OS_P_SCOPE", "OS_CODEX_SCOPE"),
        ("OS_P_CHAL", 1),
        ("OS_P_CHAL_M", "OS_P_S256"),
        ("OS_P_STATE", 2),
        ("OS_P_ID_ORG", "OS_P_TRUE"),
        ("OS_P_CODEX_SIMP", "OS_P_TRUE"),
        ("OS_P_ORIG", "OS_ORIGINATOR"),
    ])
    add_form_script("OS_F_CGPT_AUTH", [
        ("OS_P_CID", "OS_CGPT_CID"),
        ("OS_P_AGENT_HINT", "OS_ORIGINATOR"),
        ("OS_P_HOST_ID", 0),
        ("OS_P_RESP_TYPE", "OS_P_CODE"),
        ("OS_P_REDIR", 1),
        ("OS_P_RES", "OS_CGPT_RES"),
        ("OS_P_SCOPE", "OS_CGPT_SCOPE"),
        ("OS_P_STATE", 2),
        ("OS_P_CHAL", 3),
        ("OS_P_CHAL_M", "OS_P_S256"),
        ("OS_P_NONCE", 4),
    ])
    add_form_script("OS_F_CGPT_EXCH", [
        ("OS_P_GRANT", "OS_P_GT_CODE"),
        ("OS_P_CID", 0),
        ("OS_P_CODE", 1),
        ("OS_P_VERIF", 2),
        ("OS_P_REDIR", 3),
        ("OS_P_RES", "OS_CGPT_RES"),
    ])
    add_form_script("OS_F_STD_POLL", [
        ("OS_P_GRANT", "OS_P_GT_DEV"),
        ("OS_P_CID", 0),
        ("OS_P_DEV_CODE", 1),
    ])
    add_form_script("OS_F_OR_AUTH", [
        ("OS_P_CB_URL", 0),
        ("OS_P_CHAL", 1),
        ("OS_P_CHAL_M", "OS_P_S256"),
    ])
    add_form_script("OS_F_RAD_AUTH", [
        ("OS_P_RESP_TYPE", "OS_P_CODE"),
        ("OS_P_CID", "OS_RAD_CID"),
        ("OS_P_REDIR", 0),
        ("OS_P_SCOPE", "OS_RAD_SCOPE"),
        ("OS_P_CHAL", 1),
        ("OS_P_CHAL_M", "OS_P_S256"),
        ("OS_P_HANDOFF", "OS_P_URL"),
        ("OS_P_STATE", 2),
    ])
    add_form_script("OS_F_RAD_EXCH", [
        ("OS_P_GRANT", "OS_P_GT_CODE"),
        ("OS_P_CID", "OS_RAD_CID"),
        ("OS_P_REDIR", 0),
        ("OS_P_CODE", 1),
        ("OS_P_VERIF", 2),
    ])

    F_API = 0x01
    F_OAUTH = 0x02
    F_CF_ACCT = 0x04
    F_CF_GW = 0x08
    F_CLOUD = 0x10
    F_EXTRA_URL = 0x20
    F_HONESTY = 0x40
    F_UNSUP = 0x80

    global AUTH_PROVIDERS
    AUTH_PROVIDERS = [
        ("amazon-bedrock", "Amazon Bedrock", "us.anthropic.claude-opus-4-6-v1", "https://bedrock-runtime.us-east-1.amazonaws.com", "AWS_BEARER_TOKEN_BEDROCK", 8, 200, F_API | F_CLOUD),
        ("ant-ling", "Ant Ling", "Ring-2.6-1T", "https://api.ant-ling.com/v1", "ANT_LING_API_KEY", 2, 262, F_API),
        ("anthropic", "Anthropic", "claude-sonnet-4-20250514", "https://api.anthropic.com", "ANTHROPIC_API_KEY", 1, 200, F_API),
        ("azure", "Azure", "gpt-5.4", "https://{resource}.openai.azure.com/openai/v1", "AZURE_OPENAI_API_KEY", 4, 1000, F_API | F_EXTRA_URL),
        ("baseten", "Baseten", "zai-org/GLM-5.2", "https://inference.baseten.co/v1", "BASETEN_API_KEY", 2, 1000, F_API),
        ("cerebras", "Cerebras", "gpt-oss-120b", "https://api.cerebras.ai/v1", "CEREBRAS_API_KEY", 2, 131, F_API),
        ("cloudflare-ai-gateway", "Cloudflare AI Gateway", "workers-ai/@cf/moonshotai/kimi-k2.6", "https://gateway.ai.cloudflare.com/v1/{CLOUDFLARE_ACCOUNT_ID}/{CLOUDFLARE_GATEWAY_ID}/compat", "CLOUDFLARE_API_KEY", 2, 262, F_API | F_CF_ACCT | F_CF_GW),
        ("cloudflare-workers-ai", "Cloudflare Workers AI", "@cf/moonshotai/kimi-k2.6", "https://api.cloudflare.com/client/v4/accounts/{CLOUDFLARE_ACCOUNT_ID}/ai/v1", "CLOUDFLARE_API_KEY", 2, 262, F_API | F_CF_ACCT),
        ("deepseek", "DeepSeek", "deepseek-v4-pro", "https://api.deepseek.com", "DEEPSEEK_API_KEY", 2, 1000, F_API),
        ("fireworks", "Fireworks", "accounts/fireworks/models/kimi-k3", "https://api.fireworks.ai/inference/v1", "FIREWORKS_API_KEY", 2, 1000, F_API),
        ("github-copilot", "GitHub Copilot", "gpt-4o", "https://api.individual.githubcopilot.com", "COPILOT_GITHUB_TOKEN", 2, 1000, F_API),
        ("google", "Google", "gemini-3.1-pro-preview", "https://generativelanguage.googleapis.com/v1beta", "GEMINI_API_KEY", 5, 1000, F_API),
        ("google-vertex", "Google Vertex AI", "gemini-3.1-pro-preview", "https://{location}-aiplatform.googleapis.com", "GOOGLE_CLOUD_API_KEY", 6, 1000, F_API | F_CLOUD),
        ("groq", "Groq", "openai/gpt-oss-120b", "https://api.groq.com/openai/v1", "GROQ_API_KEY", 2, 131, F_API),
        ("huggingface", "Hugging Face", "moonshotai/Kimi-K2.6", "https://router.huggingface.co/v1", "HF_TOKEN", 2, 262, F_API),
        ("kimi-coding", "Kimi For Coding", "kimi-for-coding", "https://api.kimi.com/coding/v1", "KIMI_API_KEY", 2, 1000, F_API | F_OAUTH),
        ("llama.cpp", "llama.cpp", "default", "http://127.0.0.1:8080/v1", "LLAMA_API_KEY", 2, 128, F_API | F_EXTRA_URL),
        ("meta", "Meta", "muse-spark-1.3", "https://api.meta.ai/v1", "META_API_KEY", 3, 1000, F_API | F_OAUTH),
        ("minimax", "MiniMax", "MiniMax-M2.7", "https://api.minimax.io/anthropic", "MINIMAX_API_KEY", 1, 204, F_API),
        ("minimax-cn", "MiniMax CN", "MiniMax-M2.7", "https://api.minimaxi.com/anthropic", "MINIMAX_CN_API_KEY", 1, 204, F_API),
        ("mistral", "Mistral", "devstral-medium-latest", "https://api.mistral.ai", "MISTRAL_API_KEY", 7, 262, F_API),
        ("moonshotai", "Moonshot AI", "kimi-k2.6", "https://api.moonshot.ai/v1", "MOONSHOT_API_KEY", 2, 262, F_API),
        ("moonshotai-cn", "Moonshot AI CN", "kimi-k2.6", "https://api.moonshot.cn/v1", "MOONSHOT_API_KEY", 2, 262, F_API),
        ("nvidia", "NVIDIA", "nvidia/nemotron-3.5-super-vl-120b-a12b", "https://integrate.api.nvidia.com/v1", "NVIDIA_API_KEY", 2, 262, F_API),
        ("openai", "OpenAI", "gpt-5.5", "https://api.openai.com/v1", "OPENAI_API_KEY", 3, 1000, F_API | F_OAUTH),
        ("openai-codex", "OpenAI Codex", "gpt-5.4", "https://chatgpt.com/backend-api", "", 3, 272, F_OAUTH),
        ("opencode", "OpenCode Zen", "kimi-k2.6", "https://opencode.ai/inference/v1", "OPENCODE_API_KEY", 2, 1000, F_API),
        ("opencode-go", "OpenCode Go", "kimi-k3", "https://opencode.ai/inference/go/v1", "OPENCODE_API_KEY", 2, 1000, F_API),
        ("openrouter", "OpenRouter", "anthropic/claude-sonnet-4", "https://openrouter.ai/api/v1", "OPENROUTER_API_KEY", 2, 200, F_API | F_OAUTH),
        ("qwen-token-plan", "Qwen Token Plan", "qwen3.7-max", "https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1", "QWEN_TOKEN_PLAN_API_KEY", 2, 1000, F_API),
        ("qwen-token-plan-cn", "Qwen Token Plan CN", "qwen3.7-max", "https://token-plan.cn-beijing.maas.aliyuncs.com/compatible-mode/v1", "QWEN_TOKEN_PLAN_CN_API_KEY", 2, 1000, F_API),
        ("qwen-token-plan-individual", "Qwen Token Plan Individual", "qwen3.8-max", "https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1", "QWEN_TOKEN_PLAN_API_KEY", 2, 1000, F_API),
        ("radius", "Radius", "balanced", "https://radius.pi.dev/v1", "RADIUS_API_KEY", 9, 1000, F_API | F_OAUTH),
        ("together", "Together", "moonshotai/Kimi-K3", "https://api.together.ai/v1", "TOGETHER_API_KEY", 2, 1000, F_API),
        ("typesafe", "TypeSafe", "jev-latest", "https://api.typesafe.ai/v1/", "TYPESAFE_API_KEY", 0, 128, F_UNSUP),
        ("vercel-ai-gateway", "Vercel AI Gateway", "zai/glm-5.1", "https://ai-gateway.vercel.sh", "AI_GATEWAY_API_KEY", 1, 262, F_API),
        ("xai", "xAI", "grok-4.7-responses", "https://api.x.ai/v1", "XAI_API_KEY", 3, 500, F_API | F_OAUTH),
        ("xiaomi", "Xiaomi", "mimo-v2.6-pro", "https://api.xiaomimimo.com/v1", "XIAOMI_API_KEY", 2, 1000, F_API),
        ("xiaomi-token-plan-ams", "Xiaomi Token Plan AMS", "mimo-v2.6-pro", "https://token-plan-ams.xiaomimimo.com/v1", "XIAOMI_TOKEN_PLAN_AMS_API_KEY", 2, 1000, F_API),
        ("xiaomi-token-plan-cn", "Xiaomi Token Plan CN", "mimo-v2.6-pro", "https://token-plan-cn.xiaomimimo.com/v1", "XIAOMI_TOKEN_PLAN_CN_API_KEY", 2, 1000, F_API),
        ("xiaomi-token-plan-sgp", "Xiaomi Token Plan SGP", "mimo-v2.6-pro", "https://token-plan-sgp.xiaomimimo.com/v1", "XIAOMI_TOKEN_PLAN_SGP_API_KEY", 2, 1000, F_API),
        ("zai", "Z.AI", "glm-5.3", "https://api.z.ai/api/coding/paas/v4", "ZAI_API_KEY", 2, 1000, F_API),
        ("zai-coding-cn", "Z.AI Coding CN", "glm-5.3", "https://open.bigmodel.cn/api/coding/paas/v4", "ZAI_CODING_CN_API_KEY", 2, 1000, F_API),
    ]

    add_cstr("AS_HOME", "HOME")
    add_cstr("AS_AGENT_DIR_ENV", "PI_CODING_AGENT_DIR")
    add_cstr("AS_PI_AGENT_REL", "/.pi/agent")
    add_cstr("AS_AUTH_FILE", "/auth.json")
    add_cstr("AS_LOCK_SFX", ".lock")
    add_cstr("AS_TMP_FMT", "%s.tmp.%d.%u")
    add_cstr("AS_K_TYPE", "type")
    add_cstr("AS_V_API_KEY", "api_key")
    add_cstr("AS_V_OAUTH", "oauth")
    add_cstr("AS_K_KEY", "key")
    add_cstr("AS_K_ENV", "env")
    add_cstr("AS_K_ACCESS", "access")
    add_cstr("AS_K_REFRESH", "refresh")
    add_cstr("AS_K_EXPIRES", "expires")
    add_cstr("AS_K_CLIENT_ID", "clientId")
    add_cstr("AS_K_ACCT_ID", "accountId")
    add_cstr("AS_K_SCOPE", "scope")
    add_cstr("AS_K_SCOPES", "scopes")
    add_cstr("AS_J_FSCOPES", ',\n    "scopes": [')
    add_cstr("AS_J_ARR_SEP", ", ")
    add_cstr("AS_OPENAI_ID", "openai")
    add_cstr("AS_CHATGPT_ID", "openai-chatgpt")
    add_cstr("AS_SH_PATH", "/bin/sh")
    add_cstr("AS_SH_C", "-c")
    add_cstr("AS_DEVNULL", "/dev/null")
    add_cstr("AS_J_OPEN", "{\n")
    add_cstr("AS_J_CLOSE", "\n}\n")
    add_cstr("AS_J_EMPTY", "{}\n")
    add_cstr("AS_J_SEP", ",\n")
    add_cstr("AS_J_IND2", "  ")
    add_cstr("AS_J_COL", ": ")
    add_cstr("AS_J_AK0", '{\n    "type": "api_key"')
    add_cstr("AS_J_OA0", '{\n    "type": "oauth"')
    add_cstr("AS_J_FKEY", ',\n    "key": ')
    add_cstr("AS_J_FACC", ',\n    "access": ')
    add_cstr("AS_J_FREF", ',\n    "refresh": ')
    add_cstr("AS_J_FEXP", ',\n    "expires": ')
    add_cstr("AS_J_FCID", ',\n    "clientId": ')
    add_cstr("AS_J_FAID", ',\n    "accountId": ')
    add_cstr("AS_CODEX_ID", "openai-codex")
    add_cstr("AS_J_FSCP", ',\n    "scope": ')
    add_cstr("AS_J_FENV", ',\n    "env": {\n')
    add_cstr("AS_J_IND6", "      ")
    add_cstr("AS_J_ENV_END", "\n    }")
    add_cstr("AS_J_OBJ_END", "\n  }")

    _atbl = bytearray()
    for pid, pname, dmod, burl, envk, kind, ctx_k, flags in AUTH_PROVIDERS:
        _atbl.extend(struct.pack("<BBH", kind, flags, ctx_k))
        for s in (pid, pname, dmod, burl, envk):
            _atbl.extend(s.encode("utf-8") + b"\x00")
    _atbl.append(0xFF)
    add_bytes("AS_PROV_TBL", bytes(_atbl))

    add_cstr("PS_EOBJ", "{}")
    add_cstr("PS_LIBCURL", "/usr/lib/libcurl.4.dylib")
    add_cstr("PS_ANTH", "anthropic")
    add_cstr("PS_CLAUDE", "claude")
    add_cstr("PS_ENV_AURL", "ANTHROPIC_BASE_URL")
    add_cstr("PS_ENV_OURL", "OPENAI_BASE_URL")
    add_cstr("PS_ENV_AKEY", "ANTHROPIC_API_KEY")
    add_cstr("PS_ENV_OKEY", "OPENAI_API_KEY")
    add_cstr_list("PS_ENV_LIST", ["ANTHROPIC_BASE_URL", "OPENAI_BASE_URL", "ANTHROPIC_API_KEY", "OPENAI_API_KEY"])
    add_cstr("PS_DEF_AURL", "https://api.anthropic.com")
    add_cstr("PS_DEF_OURL", "https://api.openai.com/v1")
    add_cstr("PS_DEF_AMOD", "claude-sonnet-4-20250514")
    add_cstr("PS_DEF_OMOD", "gpt-4o")
    add_cstr("PS_P_V1MSG", "/v1/messages")
    add_cstr("PS_P_V1CHAT", "/v1/chat/completions")
    add_cstr("PS_P_COMPAT", "/compat")
    add_cstr("PS_ERR_AKEY", "Missing ANTHROPIC_API_KEY (or pass --base-url / --mock)")
    add_cstr("PS_ERR_OKEY", "Missing OPENAI_API_KEY (or pass --base-url / --mock)")
    add_cstr("PS_ERR_CURL", "Failed to load /usr/lib/libcurl.4.dylib")
    add_cstr("PS_ERR_CINIT", "curl_easy_init failed")
    add_cstr("PS_ERR_KEYLEN", "API key or token exceeds maximum length")
    add_cstr("PS_ERR_HDR_CRLF", "Invalid header value: CR or LF not allowed")
    add_cstr("PS_UA", "pi-asm/1.4.0")
    add_cstr("PS_CURL_ERR_FMT", "curl error %d")
    add_cstr("PS_HDR_CT", "Content-Type: application/json")
    add_cstr("PS_HDR_AVER", "anthropic-version: 2023-06-01")
    add_cstr("PS_HDR_AKEY", "x-api-key: ")
    add_cstr("PS_HDR_AUTH", "Authorization: Bearer ")
    add_cstr("PS_HDR_CFAIG", "cf-aig-authorization: Bearer ")
    add_cstr("PS_OC_HOST", "opencode.ai")
    add_cstr("PS_HDR_OCSID", "x-opencode-session: ses_%012llx%08x%08x")
    add_cstr("PS_COLSP", ": ")
    add_cstr("PS_DONE", "[DONE]")
    add_cstr("PS_TYPE", "type")
    add_cstr("PS_MESSAGE", "message")
    add_cstr("PS_USAGE", "usage")
    add_cstr("PS_CBLOCK", "content_block")
    add_cstr("PS_TOOL_USE", "tool_use")
    add_cstr("PS_ID", "id")
    add_cstr("PS_NAME", "name")
    add_cstr("PS_DELTA", "delta")
    add_cstr("PS_TXT_DELTA", "text_delta")
    add_cstr("PS_TEXT", "text")
    add_cstr("PS_INJ_DELTA", "input_json_delta")
    add_cstr("PS_PART_JSON", "partial_json")
    add_cstr("PS_STOP_RSN", "stop_reason")
    add_cstr("PS_ERROR", "error")
    add_cstr("PS_CHOICES", "choices")
    add_cstr("PS_CONTENT", "content")
    add_cstr("PS_TCALLS", "tool_calls")
    add_cstr("PS_INDEX", "index")
    add_cstr("PS_FUNCTION", "function")
    add_cstr("PS_ARGS", "arguments")
    add_cstr("PS_FIN_RSN", "finish_reason")
    add_cstr("PS_INPUT", "input")
    add_cstr("PS_J_MODEL", '{"model":')
    add_cstr("PS_J_MAXTOK", ',"max_tokens":')
    add_cstr("PS_J_STREAM", ',"stream":true')
    add_cstr("PS_J_SYSTEM", ',"system":')
    add_cstr("PS_J_TOOLS", ',"tools":[')
    add_cstr("PS_J_AN_T0", '{"name":')
    add_cstr("PS_J_OA_T0", '{"type":"function","function":{"name":')
    add_cstr("PS_J_DESC", ',"description":')
    add_cstr("PS_J_INSCH", ',"input_schema":')
    add_cstr("PS_J_PARAMS", ',"parameters":')
    add_cstr("PS_J_CC", '}}')
    add_cstr("PS_J_MSGS", ',"messages":[')
    add_cstr("PS_J_R_SYS", '{"role":"system","content":')
    add_cstr("PS_IMAGE_ERR", "PI_IMAGE_PATH: expected a readable regular PNG or JPEG up to 3 MiB")
    add_cstr("PS_IMAGE_A", '},{"type":"image","source":{"type":"base64","media_type":"image/')
    add_cstr("PS_IMAGE_O", '},{"type":"image_url","image_url":{"url":"data:image/')
    add_cstr("PS_IMAGE_DATA", '","data":"')
    add_cstr("PS_IMAGE_URI", ';base64,')
    add_cstr("PS_IMAGE_END", '"}}]}')
    add_cstr("PS_J_R_USER", '{"role":"user","content":')
    add_cstr("PS_J_R_ASST", '{"role":"assistant","content":')
    add_cstr("PS_J_R_AARR", '{"role":"assistant","content":[')
    add_cstr("PS_J_R_UARR", '{"role":"user","content":[')
    add_cstr("PS_J_R_TOOL", '{"role":"tool","tool_call_id":')
    add_cstr("PS_J_BLK_TXT", '{"type":"text","text":')
    add_cstr("PS_J_BLK_TU", '{"type":"tool_use","id":')
    add_cstr("PS_J_BLK_TR", '{"type":"tool_result","tool_use_id":')
    add_cstr("PS_J_K_NAME", ',"name":')
    add_cstr("PS_J_K_INPUT", ',"input":')
    add_cstr("PS_J_K_CONT", ',"content":')
    add_cstr("PS_J_K_ISERR", ',"is_error":')
    add_cstr("PS_J_K_TCS", ',"tool_calls":[')
    add_cstr("PS_J_OA_TC0", '{"id":')
    add_cstr("PS_J_OA_TCFN", ',"type":"function","function":{"name":')
    add_cstr("PS_J_OA_TCARG", ',"arguments":')
    add_cstr("PS_J_ARR_END", ']}')
    add_cstr("PS_TRUE", "true")
    add_cstr("PS_FALSE", "false")

    add_cstr_list("PS_ANTH_EV_TBL", [
        "message_start",
        "content_block_start",
        "content_block_delta",
        "content_block_stop",
        "message_delta",
        "error",
    ])
    add_script("PS_SCR_IMG_A", [
        (OP_LIT, "PS_IMAGE_A"),
        (OP_LIT_SLOT, 0),
        (OP_LIT, "PS_IMAGE_DATA"),
        (OP_RAW, 1),
        (OP_LIT, "PS_IMAGE_END"),
    ])
    add_script("PS_SCR_IMG_O", [
        (OP_LIT, "PS_IMAGE_O"),
        (OP_LIT_SLOT, 0),
        (OP_LIT, "PS_IMAGE_URI"),
        (OP_RAW, 1),
        (OP_LIT, "PS_IMAGE_END"),
    ])
    add_script("PS_SCR_HDR", [
        (OP_KV, "PS_J_MODEL", 0),
        (OP_KV_U64, "PS_J_MAXTOK", 1),
        (OP_LIT, "PS_J_STREAM"),
    ])
    for _tname, _tkeys in (
        ("TOOL_FMT_ANTH", ("PS_J_TOOLS", "PS_J_AN_T0", "PS_J_DESC", "PS_J_INSCH", "RS_RBRACE", "RS_RBRACK")),
        ("TOOL_FMT_OAI_CHAT", ("PS_J_TOOLS", "PS_J_OA_T0", "PS_J_DESC", "PS_J_PARAMS", "PS_J_CC", "RS_RBRACK")),
    ):
        add_bytes(_tname, struct.pack("<6H", *(OFFS[k] for k in _tkeys)))

    add_bytes(
        "PS_CURL_SYMS",
        b"curl_easy_init\0curl_easy_setopt\0curl_slist_append\0curl_easy_perform\0curl_easy_getinfo\0curl_slist_free_all\0curl_easy_cleanup\0",
    )
    add_bytes("PS_STOP_TBL", b"tool_use\0max_tokens\0end_turn\0tool_calls\0length\0stop\0\0")
    add_bytes("PS_STOP_VALS", bytes([1, 2, 0, 1, 2, 0]))
    add_bytes(
        "PS_USAGE_KEYS",
        b"input_tokens\0output_tokens\0cache_read_input_tokens\0cache_creation_input_tokens\0prompt_tokens\0completion_tokens\0total_tokens\0\0",
    )
    add_bytes("PS_USAGE_OFFS", bytes([0, 8, 16, 24, 0, 8, 32]))

    if len(RAW) & 1:
        RAW.append(0)
    add_bytes(
        "CAT_S_BI_TBL",
        b"\x01\x00\xc8\x00anthropic\x00claude-sonnet-4-20250514\x00https://api.anthropic.com\x00ANTHROPIC_API_KEY\x00\x00"
        b"\x02\x00\x80\x00openai\x00gpt-4o\x00https://api.openai.com/v1\x00OPENAI_API_KEY\x00\x00"
        b"\x02\x01\xe8\x03opencode\x00deepseek-v4.1-flash-ultra-fast\x00https://opencode.ai/inference/openai/v1\x00OPENCODE_API_KEY\x00\x00"
        b"\x02\x01\xe8\x03opencode\x00deepseek-v4.1-flash-fast\x00https://opencode.ai/inference/openai/v1\x00OPENCODE_API_KEY\x00\x00"
        b"\x02\x01\xe8\x03opencode\x00deepseek-v4.1-flash\x00https://opencode.ai/inference/openai/v1\x00OPENCODE_API_KEY\x00"
        b"\x02\x01\xe8\x03opencode-go\x00deepseek-v4.1-flash\x00https://opencode.ai/inference/go/openai/v1\x00OPENCODE_API_KEY\x00"
        b"\x02\x01\xe8\x03opencode-go\x00deepseek-v4.1-flash-fast\x00https://opencode.ai/inference/go/openai/v1\x00OPENCODE_API_KEY\x00\x00"
        b"\x02\x00\xf4\x01xai\x00grok-4.7\x00https://api.x.ai/v1\x00XAI_API_KEY\x00\x00"
        b"\x02\x00\xf4\x01xai\x00grok-4.7-build-fast\x00https://api.x.ai/v1\x00XAI_API_KEY\x00"
        b"\x02\x00\xe8\x03deepseek\x00deepseek-v4-flash\x00https://api.deepseek.com/v1\x00DEEPSEEK_API_KEY\x00"
        b"\x02\x00\xc8\x00openrouter\x00anthropic/claude-sonnet-4\x00https://openrouter.ai/api/v1\x00OPENROUTER_API_KEY\x00\x00\x00",
    )
    for _ck, _cv in (
        ("CAT_S_home", "HOME"),
        ("CAT_S_slash_fmt", "%s/%s"),
        ("CAT_S_src_bi", "builtin"),
        ("CAT_S_src_grok", "grok"),
        ("CAT_S_src_oc", "opencode"),
        ("CAT_S_src_pi", "pi"),
        ("CAT_S_p_xai", "xai"),
        ("CAT_S_p_oc", "opencode"),
        ("CAT_S_p_ocgo", "opencode-go"),
        ("CAT_S_anth", "anthropic"),
        ("CAT_S_oai", "openai"),
        ("CAT_S_goog", "google"),
        ("CAT_S_true", "true"),
        ("CAT_S_grok_toml", ".grok/config.toml"),
        ("CAT_S_oc_cache", ".cache/opencode/models.json"),
        ("CAT_S_oc_auth", ".local/share/opencode/auth.json"),
        ("CAT_S_pi_mods_rel", "/models.json"),
        ("CAT_S_env_cfacct", "CLOUDFLARE_ACCOUNT_ID"),
        ("CAT_S_env_cfgw", "CLOUDFLARE_GATEWAY_ID"),
        ("CAT_S_env_llurl", "LLAMA_BASE_URL"),
        ("CAT_S_env_azurl", "AZURE_OPENAI_BASE_URL"),
        ("CAT_S_env_azres", "AZURE_OPENAI_RESOURCE_NAME"),
        ("CAT_S_az_fmt", "https://%s.openai.azure.com/openai/v1"),
        ("CAT_S_cfw_fmt", "https://api.cloudflare.com/client/v4/accounts/%s/ai/v1"),
        ("CAT_S_cfgw_fmt", "https://gateway.ai.cloudflare.com/v1/%s/%s/compat"),
        ("CAT_S_env_atoken", "ANTHROPIC_AUTH_TOKEN"),
        ("CAT_S_env_aoauth", "ANTHROPIC_OAUTH_TOKEN"),
        ("CAT_S_sl_oc", '"opencode":{'),
        ("CAT_S_sl_ocgo", '"opencode-go":{'),
        ("CAT_S_sec_models", "models"),
        ("CAT_S_sec_mprov", "model_providers."),
        ("CAT_S_sec_aprov", "auth_provider."),
        ("CAT_S_sec_mod", "model."),
        ("CAT_S_k_def", "default"),
        ("CAT_S_k_cmd", "command"),
        ("CAT_S_k_apik", "api_key"),
        ("CAT_S_j_prov", "provider"),
        ("CAT_S_j_provs", "providers"),
        ("CAT_S_j_opts", "options"),
        ("CAT_S_j_bURL", "baseURL"),
        ("CAT_S_j_bUrl", "baseUrl"),
        ("CAT_S_j_api", "api"),
        ("CAT_S_j_npm", "npm"),
        ("CAT_S_j_mods", "models"),
        ("CAT_S_j_lim", "limit"),
        ("CAT_S_j_out", "output"),
        ("CAT_S_j_ctx", "context"),
        ("CAT_S_j_ctxw", "contextWindow"),
        ("CAT_S_j_id", "id"),
        ("CAT_S_j_akey", "apiKey"),
        ("CAT_S_j_key", "key"),
        ("CAT_S_env_oc", "OPENCODE_API_KEY"),
        ("CAT_S_env_anth", "ANTHROPIC_API_KEY"),
        ("CAT_S_env_oai", "OPENAI_API_KEY"),
        ("CAT_S_env_only", "PM_ENV_ONLY"),
        ("CAT_S_ctx_k", "%uk"),
        ("CAT_S_ctx_m", "%u.%uM"),
        ("CAT_S_list_fmt", "%-18s %-38s %5s  [%s]\n"),
    ):
        add_cstr(_ck, _cv)
    add_cstr_list("CAT_S_OC_CFGS", [
        ".config/opencode/opencode.jsonc",
        ".config/opencode/opencode.json",
        "opencode.json",
    ])
    add_cstr_list("CAT_S_P1_KEYS", ["base_url", "env_key", "api_backend"])
    add_cstr_list("CAT_S_P2_KEYS", [
        "hidden",
        "model",
        "model_provider",
        "base_url",
        "env_key",
        "auth_provider",
        "context_window",
        "api_backend",
    ])


_populate()
_pre = bytearray()
for _lb in LIST_SEEN:
    if _pre.find(_lb) < 0:
        if len(_pre) & 1:
            _pre.append(0)
        _pre.extend(_lb)
_uniq = sorted(set(CSTR_SEEN), key=lambda s: (-len(s), s))
_kept = []
for _s in _uniq:
    _b = _s.encode("utf-8") + b"\x00"
    if _pre.find(_b) >= 0:
        continue
    if not any(_k.endswith(_s) for _k in _kept):
        _kept.append(_s)
RAW.clear()
OFFS.clear()
RAW.extend(_pre)
for _s in sorted(_kept):
    RAW.extend(_s.encode("utf-8") + b"\x00")
_populate()

assert len(RAW) + 8 < 65536
z = compress_best(bytes(RAW))
bss_len = ((len(RAW) + 8 + 7) & ~7)

_args = [a for a in sys.argv[1:] if a != "--elf"]
_elf_mode = "--elf" in sys.argv[1:]
defs_path = _args[0]
blob_path = _args[1]

with open(defs_path, "w") as out:
    out.write(f".equ PM_AUTH_PROV_COUNT, {len(AUTH_PROVIDERS)}\n")
    out.write(".equ CLOUD_MAX_TCS, 4096\n")
    out.write(".equ OFF_CTC_ACT, 0\n")
    out.write(".equ OFF_CTC_BIDX, 8\n")
    out.write(".equ OFF_CTC_ID, 16\n")
    out.write(".equ OFF_CTC_NAME, 40\n")
    out.write(".equ OFF_CTC_ARGS, 64\n")
    out.write(".equ SZ_CTC, 88\n")
    out.write(".equ OFF_CS_KIND, 0\n")
    out.write(".equ OFF_CS_STOP, 4\n")
    out.write(".equ OFF_CS_HASERR, 8\n")
    out.write(".equ OFF_CS_EVCNT, 12\n")
    out.write(".equ OFF_CS_SIG, 16\n")
    out.write(".equ OFF_CS_ONDELTA, 24\n")
    out.write(".equ OFF_CS_DCTX, 32\n")
    out.write(".equ OFF_CS_TCCNT, 40\n")
    out.write(".equ OFF_CS_GOTFIN, 44\n")
    out.write(".equ OFF_CS_SSE, 48\n")
    out.write(".equ OFF_CS_ARENA, 128\n")
    out.write(".equ OFF_CS_TEXT, 160\n")
    out.write(".equ OFF_CS_RAW, 184\n")
    out.write(".equ OFF_CS_ERR, 208\n")
    out.write(".equ OFF_CS_USAGE, 232\n")
    out.write(".equ OFF_CS_SLOTS, 272\n")
    out.write(".equ OFF_CS_SCAP, 280\n")
    out.write(".equ SZ_CLOUD_STATE, 288\n")
    out.write(f".equ PM_COMMON_BLOB_RAW_LEN, {len(RAW)}\n")
    out.write(f".equ PM_COMMON_BLOB_Z_LEN, {len(z)}\n")
    out.write(f".equ PM_COMMON_BSS_LEN, {bss_len}\n")
    for k, v in OFFS.items():
        out.write(f".equ {k}, {v}\n")

with open(blob_path, "w") as out:
    out.write(".section .rodata\n" if _elf_mode else ".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("Lpm_common_blob_z:\n")
    for i in range(0, len(z), 24):
        out.write("    .byte " + ",".join(str(b) for b in z[i:i + 24]) + "\n")
