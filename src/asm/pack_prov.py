#!/usr/bin/env python3
import sys
import zlib

RAW = bytearray()
OFFS = {}


def add_bytes(name, data):
    OFFS[name] = len(RAW) + 8
    RAW.extend(data)


def add_cstr(name, s):
    add_bytes(name, s.encode("utf-8") + b"\x00")


add_cstr("PS_EMPTY", "")
add_cstr("PS_COMMA", ",")
add_cstr("PS_EOBJ", "{}")
add_cstr("PS_NL2", "\n\n")
add_cstr("PS_LIBCURL", "/usr/lib/libcurl.4.dylib")
add_cstr("PS_ANTH", "anthropic")
add_cstr("PS_CLAUDE", "claude")
add_cstr("PS_ENV_AURL", "ANTHROPIC_BASE_URL")
add_cstr("PS_ENV_OURL", "OPENAI_BASE_URL")
add_cstr("PS_ENV_AKEY", "ANTHROPIC_API_KEY")
add_cstr("PS_ENV_OKEY", "OPENAI_API_KEY")
RAW.append(0)
add_cstr("PS_ENV_MOD", "PI_MODEL")
add_cstr("PS_DEF_AURL", "https://api.anthropic.com")
add_cstr("PS_DEF_OURL", "https://api.openai.com/v1")
add_cstr("PS_DEF_AMOD", "claude-sonnet-4-20250514")
add_cstr("PS_DEF_OMOD", "gpt-4o")
add_cstr("PS_P_V1MSG", "/v1/messages")
add_cstr("PS_P_V1", "/v1")
add_cstr("PS_P_V1CHAT", "/v1/chat/completions")
add_cstr("PS_P_V1RESP", "/v1/responses")
add_cstr("PS_P_MSGS", "/messages")
add_cstr("PS_P_COMPAT", "/compat")
add_cstr("PS_P_OPENAI", "/openai")
add_cstr("PS_P_GMOD", "/models/")
add_cstr("PS_P_GSSE", ":streamGenerateContent?alt=sse")
add_cstr("PS_P_BMOD", "/model/")
add_cstr("PS_P_BCON", "/converse-stream")
add_cstr("PS_ERR_AKEY", "Missing ANTHROPIC_API_KEY (or pass --base-url / --mock)")
add_cstr("PS_ERR_OKEY", "Missing OPENAI_API_KEY (or pass --base-url / --mock)")
add_cstr("PS_ERR_CURL", "Failed to load /usr/lib/libcurl.4.dylib")
add_cstr("PS_ERR_CINIT", "curl_easy_init failed")
add_cstr("PS_ERR_KEYLEN", "API key or token exceeds maximum length")
add_cstr("PS_UA", "pi-asm/1.4.0")
add_cstr("PS_CURL_ERR_FMT", "curl error %d")
add_cstr("PS_HDR_CT", "Content-Type: application/json")
add_cstr("PS_HDR_AVER", "anthropic-version: 2023-06-01")
add_cstr("PS_HDR_AKEY", "x-api-key: ")
add_cstr("PS_HDR_AUTH", "Authorization: Bearer ")
add_cstr("PS_HDR_CFAIG", "cf-aig-authorization: Bearer ")
add_cstr("PS_HDR_AZKEY", "api-key: ")
add_cstr("PS_HDR_GOOG", "x-goog-api-key: ")
add_cstr("PS_HDR_AMZD", "x-amz-date: ")
add_cstr("PS_HDR_AMZS", "x-amz-content-sha256: ")
add_cstr("PS_HDR_AMZT", "x-amz-security-token: ")
add_cstr("PS_ENV_AZURL", "AZURE_OPENAI_BASE_URL")
add_cstr("PS_ENV_AZRES", "AZURE_OPENAI_RESOURCE_NAME")
add_cstr("PS_ENV_AZVER", "AZURE_OPENAI_API_VERSION")
add_cstr("PS_ENV_AZMAP", "AZURE_OPENAI_DEPLOYMENT_NAME_MAP")
add_cstr("PS_ENV_VPROJ", "GOOGLE_CLOUD_PROJECT")
add_cstr("PS_ENV_VPROJ2", "GCLOUD_PROJECT")
add_cstr("PS_ENV_VLOC", "GOOGLE_CLOUD_LOCATION")
add_cstr("PS_POST", "POST")
add_cstr("PS_BEDROCK", "bedrock")
add_cstr("PS_AZ_FMT", "https://%s.openai.azure.com/openai/v1")
add_cstr("PS_VX_APIK", "https://aiplatform.googleapis.com/v1/publishers/google/models/")
add_cstr("PS_VX_ADC", "https://%s-aiplatform.googleapis.com")
add_cstr("PS_VX_PATH", "/v1/projects/%s/locations/%s/publishers/google/models/")
add_cstr("PS_BR_FMT", "https://bedrock-runtime.%s.amazonaws.com")
add_cstr("PS_AZ_VERQ", "?api-version=")
add_cstr("PS_ERR_AZ", "Missing Azure OpenAI base URL (set AZURE_OPENAI_BASE_URL or AZURE_OPENAI_RESOURCE_NAME)")
add_cstr("PS_ERR_VX", "Missing Vertex AI credentials (set GOOGLE_CLOUD_API_KEY or ADC + GOOGLE_CLOUD_PROJECT + GOOGLE_CLOUD_LOCATION)")
add_cstr("PS_ERR_BR", "Missing Amazon Bedrock credentials (set AWS_BEARER_TOKEN_BEDROCK, AWS_PROFILE, or AWS_ACCESS_KEY_ID)")
add_cstr("PS_OC_HOST", "opencode.ai")
add_cstr("PS_HDR_OCSID", "x-opencode-session: ses_%012llx%08x%08x")
add_cstr("PS_HTTP", "HTTP ")
add_cstr("PS_COLSP", ": ")
add_cstr("PS_CURL_ERR", "curl error ")
add_cstr("PS_DONE", "[DONE]")
add_cstr("PS_TYPE", "type")
add_cstr("PS_MSG_START", "message_start")
add_cstr("PS_MESSAGE", "message")
add_cstr("PS_USAGE", "usage")
add_cstr("PS_CB_START", "content_block_start")
add_cstr("PS_CBLOCK", "content_block")
add_cstr("PS_TOOL_USE", "tool_use")
add_cstr("PS_ID", "id")
add_cstr("PS_NAME", "name")
add_cstr("PS_CB_DELTA", "content_block_delta")
add_cstr("PS_DELTA", "delta")
add_cstr("PS_TXT_DELTA", "text_delta")
add_cstr("PS_TEXT", "text")
add_cstr("PS_INJ_DELTA", "input_json_delta")
add_cstr("PS_PART_JSON", "partial_json")
add_cstr("PS_CB_STOP", "content_block_stop")
add_cstr("PS_MSG_DELTA", "message_delta")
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
add_cstr("PS_SC_HEAD", '{"type":"object","properties":{')
add_cstr("PS_SC_REQ", ',"required":[')
add_cstr("PS_TY_STR", ':{"type":"string"}')
add_cstr("PS_TY_INT", ':{"type":"integer"}')
add_cstr("PS_TY_BOOL", ':{"type":"boolean"}')
add_cstr("PS_TY_ARR", ':{"type":"array"}')

add_bytes(
    "PS_CURL_SYMS",
    b"curl_easy_init\0curl_easy_setopt\0curl_slist_append\0curl_easy_perform\0curl_easy_getinfo\0curl_slist_free_all\0curl_easy_cleanup\0",
)
add_bytes(
    "PS_SCHEMA_TBL",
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
add_bytes("PS_STOP_TBL", b"tool_use\0max_tokens\0end_turn\0tool_calls\0length\0stop\0\0")
add_bytes("PS_STOP_VALS", bytes([1, 2, 0, 1, 2, 0]))
add_bytes(
    "PS_USAGE_KEYS",
    b"input_tokens\0output_tokens\0cache_read_input_tokens\0cache_creation_input_tokens\0prompt_tokens\0completion_tokens\0total_tokens\0\0",
)
add_bytes("PS_USAGE_OFFS", bytes([0, 8, 16, 24, 0, 8, 32]))

z = zlib.compress(bytes(RAW), 9)

with open(sys.argv[1], "w") as out:
    out.write(f".equ PM_PROV_BLOB_RAW_LEN, {len(RAW)}\n")
    out.write(f".equ PM_PROV_BLOB_BSS_LEN, {(len(RAW) + 63) & ~7}\n")
    out.write(f".equ PM_PROV_BLOB_Z_LEN, {len(z)}\n")
    for k, v in OFFS.items():
        out.write(f".equ {k}, {v}\n")
    out.write(".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("Lpm_prov_blob_z:\n")
    for i in range(0, len(z), 24):
        out.write("    .byte " + ",".join(str(b) for b in z[i:i + 24]) + "\n")
