#!/usr/bin/env python3
import struct
import sys
import zlib

RAW = bytearray()
OFFS = {}


def add_bytes(name, data):
    OFFS[name] = len(RAW) + 8
    RAW.extend(data)


def add_cstr(name, s):
    add_bytes(name, s.encode("utf-8") + b"\x00")


F_API = 0x01
F_OAUTH = 0x02
F_CF_ACCT = 0x04
F_CF_GW = 0x08
F_CLOUD = 0x10
F_EXTRA_URL = 0x20
F_HONESTY = 0x40
F_UNSUP = 0x80

PROVIDERS = [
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

tbl = bytearray()
for pid, pname, dmod, burl, envk, kind, ctx_k, flags in PROVIDERS:
    tbl.extend(struct.pack("<BBH", kind, flags, ctx_k))
    for s in (pid, pname, dmod, burl, envk):
        tbl.extend(s.encode("utf-8") + b"\x00")
tbl.append(0xFF)
add_bytes("AS_PROV_TBL", bytes(tbl))

z = zlib.compress(bytes(RAW), 9)

with open(sys.argv[1], "w") as out:
    out.write(f".equ PM_AUTH_BLOB_RAW_LEN, {len(RAW)}\n")
    out.write(f".equ PM_AUTH_BLOB_BSS_LEN, {(len(RAW) + 63) & ~7}\n")
    out.write(f".equ PM_AUTH_BLOB_Z_LEN, {len(z)}\n")
    out.write(f".equ PM_AUTH_PROV_COUNT, {len(PROVIDERS)}\n")
    for k, v in OFFS.items():
        out.write(f".equ {k}, {v}\n")
    out.write(".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("Lpm_auth_blob_z:\n")
    for i in range(0, len(z), 24):
        out.write("    .byte " + ",".join(str(b) for b in z[i:i + 24]) + "\n")
