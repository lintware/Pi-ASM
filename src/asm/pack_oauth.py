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


add_cstr("OS_EMPTY", "")
add_cstr("OS_B64URL", "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
add_cstr("OS_HEX_LO", "0123456789abcdef")
add_cstr("OS_HEX_HI", "0123456789ABCDEF")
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

add_cstr("OS_PID_CODEX", "openai-codex")
add_cstr("OS_PID_CODEX_DEV", "openai-codex-device")
add_cstr("OS_PID_OPENAI", "openai")
add_cstr("OS_PID_CHATGPT", "openai-chatgpt")
add_cstr("OS_PID_XAI", "xai")
add_cstr("OS_PID_KIMI", "kimi-coding")
add_cstr("OS_PID_META", "meta")
add_cstr("OS_PID_OPENROUTER", "openrouter")
add_cstr("OS_PID_RADIUS", "radius")
add_cstr("OS_PID_RADIUS_DEV", "radius-device")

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
add_cstr("OS_CODEX_JWT_CLAIM", "https://api.openai.com/auth")
add_cstr("OS_CODEX_JWT_ACCT", "chatgpt_account_id")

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
add_cstr("OS_P_ERR_DESC", "error_description")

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

add_cstr("OS_ERR_PEND", "authorization_pending")
add_cstr("OS_ERR_CODEX_PEND", "deviceauth_authorization_pending")
add_cstr("OS_ERR_SLOW", "slow_down")
add_cstr("OS_ERR_DENIED", "access_denied")
add_cstr("OS_ERR_ADENIED", "authorization_denied")
add_cstr("OS_ERR_EXPIRED", "expired_token")
add_cstr("OS_ERR_INV_GRANT", "invalid_grant")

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
add_cstr("OS_TMP_FMT", "%s.tmp.%d.%u")
add_cstr("OS_J_OPEN", "{\n")
add_cstr("OS_J_CLOSE", "\n}\n")
add_cstr("OS_J_SEP", ",\n")
add_cstr("OS_J_IND2", "  ")
add_cstr("OS_J_COL", ": ")
add_cstr("OS_J_DEVID_K", '  "deviceId": ')

z = zlib.compress(bytes(RAW), 9)
bss_len = (len(RAW) + 8 + 15) & ~15

with open(sys.argv[1], "w") as out:
    out.write(f".equ PM_OAUTH_BLOB_RAW_LEN, {len(RAW)}\n")
    out.write(f".equ PM_OAUTH_BLOB_Z_LEN, {len(z)}\n")
    out.write(f".equ PM_OAUTH_BLOB_BSS_LEN, {bss_len}\n")
    for k, v in OFFS.items():
        out.write(f".equ {k}, {v}\n")
    out.write(".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("Lpm_oauth_blob_z:\n")
    for i in range(0, len(z), 24):
        out.write("    .byte " + ",".join(str(b) for b in z[i:i + 24]) + "\n")
