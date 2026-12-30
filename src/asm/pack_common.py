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
