#include "pi_metal.h"
#include <arpa/inet.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>

static int g_tests_run = 0;
static int g_tests_failed = 0;

#define PM_ASSERT(cond, msg) do { \
    if (!(cond)) { \
        fprintf(stderr, "  FAIL [%s:%d]: %s\n", __func__, __LINE__, msg); \
        return 1; \
    } \
} while (0)

#define RUN_TEST(fn) do { \
    g_tests_run++; \
    if (fn() != 0) { \
        g_tests_failed++; \
        fprintf(stderr, "FAILED: %s\n", #fn); \
    } \
} while (0)

static void rm_rf_dir(const char *path) {
    char cmd[1200];
    snprintf(cmd, sizeof(cmd), "rm -rf '%s'", path);
    (void)system(cmd);
}

static void write_file_raw(const char *path, const void *data, size_t len) {
    FILE *f = fopen(path, "wb");
    if (f) {
        fwrite(data, 1, len, f);
        fclose(f);
    }
}

static void b64url_encode(const uint8_t *in, size_t len, char *out) {
    static const char tbl[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    size_t i = 0, j = 0;
    while (i + 3 <= len) {
        uint32_t v = ((uint32_t)in[i] << 16) | ((uint32_t)in[i + 1] << 8) | in[i + 2];
        out[j++] = tbl[(v >> 18) & 63];
        out[j++] = tbl[(v >> 12) & 63];
        out[j++] = tbl[(v >> 6) & 63];
        out[j++] = tbl[v & 63];
        i += 3;
    }
    if (i < len) {
        uint32_t v = (uint32_t)in[i] << 16;
        if (i + 1 < len) v |= (uint32_t)in[i + 1] << 8;
        out[j++] = tbl[(v >> 18) & 63];
        out[j++] = tbl[(v >> 12) & 63];
        if (i + 1 < len) out[j++] = tbl[(v >> 6) & 63];
    }
    out[j] = '\0';
}

static void make_codex_jwt(char *out, size_t out_cap, const char *acct_id, size_t pad_len) {
    const char *hdr = "{\"alg\":\"RS256\",\"typ\":\"JWT\"}";
    char *pay = (char *)malloc(pad_len + 256);
    size_t n = (size_t)snprintf(pay, pad_len + 256,
        "{\"https://api.openai.com/auth\":{\"chatgpt_account_id\":\"%s\"},\"pad\":\"", acct_id);
    memset(pay + n, 'A', pad_len);
    n += pad_len;
    memcpy(pay + n, "\"}", 3);
    n += 2;
    char hdr_b64[64];
    b64url_encode((const uint8_t *)hdr, strlen(hdr), hdr_b64);
    char *pay_b64 = (char *)malloc(n * 2 + 16);
    b64url_encode((const uint8_t *)pay, n, pay_b64);
    snprintf(out, out_cap, "%s.%s.sig_test_placeholder", hdr_b64, pay_b64);
    free(pay_b64);
    free(pay);
}

#define MAX_MOCK_REQS 16

typedef struct {
    int listen_fd;
    int port;
    int max_reqs;
    int req_count;
    char req_paths[MAX_MOCK_REQS][256];
    char req_headers[MAX_MOCK_REQS][8192];
    char req_bodies[MAX_MOCK_REQS][16384];
    const char *responses[MAX_MOCK_REQS];
    int hold_idx;
    _Atomic(bool) hold_abort;
} mock_srv_t;

static int mock_srv_start(mock_srv_t *s, int max_reqs) {
    memset(s, 0, sizeof(*s));
    s->max_reqs = max_reqs;
    s->hold_idx = -1;
    s->listen_fd = socket(AF_INET, SOCK_STREAM, 0);
    if (s->listen_fd < 0) return -1;
    int yes = 1;
    setsockopt(s->listen_fd, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof(yes));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = 0;
    if (bind(s->listen_fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) return -1;
    if (listen(s->listen_fd, 8) != 0) return -1;
    socklen_t alen = sizeof(addr);
    if (getsockname(s->listen_fd, (struct sockaddr *)&addr, &alen) != 0) return -1;
    s->port = ntohs(addr.sin_port);
    return 0;
}

static void *mock_srv_thread(void *arg) {
    mock_srv_t *s = (mock_srv_t *)arg;
    for (int i = 0; i < s->max_reqs; i++) {
        int cfd = accept(s->listen_fd, NULL, NULL);
        if (cfd < 0) break;
        char buf[32768];
        size_t tot = 0;
        size_t total_read = 0;
        size_t hdr_end = 0;
        size_t content_len = 0;
        while (1) {
            char sink[4096];
            char *dst = (tot < sizeof(buf) - 1) ? (buf + tot) : sink;
            size_t want = (tot < sizeof(buf) - 1) ? (sizeof(buf) - 1 - tot) : sizeof(sink);
            ssize_t r = read(cfd, dst, want);
            if (r <= 0) break;
            total_read += (size_t)r;
            if (dst != sink) {
                tot += (size_t)r;
                buf[tot] = '\0';
                if (!hdr_end) {
                    char *e = strstr(buf, "\r\n\r\n");
                    if (e) {
                        hdr_end = (size_t)(e - buf) + 4;
                        char *cl = strcasestr(buf, "Content-Length:");
                        if (cl && cl < e) content_len = (size_t)strtoull(cl + 15, NULL, 10);
                    }
                }
            }
            if (hdr_end && total_read >= hdr_end + content_len) break;
        }
        char *sp1 = strchr(buf, ' ');
        if (sp1) {
            char *sp2 = strchr(sp1 + 1, ' ');
            size_t plen = sp2 ? (size_t)(sp2 - (sp1 + 1)) : 0;
            if (plen >= sizeof(s->req_paths[i])) plen = sizeof(s->req_paths[i]) - 1;
            memcpy(s->req_paths[i], sp1 + 1, plen);
            s->req_paths[i][plen] = '\0';
        }
        size_t hcopy = hdr_end < sizeof(s->req_headers[i]) - 1 ? hdr_end : sizeof(s->req_headers[i]) - 1;
        memcpy(s->req_headers[i], buf, hcopy);
        s->req_headers[i][hcopy] = '\0';
        size_t bcopy = (tot > hdr_end) ? (tot - hdr_end) : 0;
        if (bcopy >= sizeof(s->req_bodies[i])) bcopy = sizeof(s->req_bodies[i]) - 1;
        if (bcopy > 0) memcpy(s->req_bodies[i], buf + hdr_end, bcopy);
        s->req_bodies[i][bcopy] = '\0';
        s->req_count = i + 1;

        const char *resp = s->responses[i];
        if (resp) {
            (void)pm_write_all(cfd, resp, strlen(resp));
        }
        if (i == s->hold_idx) {
            while (atomic_load(&s->hold_abort)) {
                usleep(5000);
            }
        }
        close(cfd);
    }
    return NULL;
}

static void on_abort_after_delta(const char *d, size_t len, void *ctx) {
    (void)d; (void)len;
    pm_abort_signal_t *sig = (pm_abort_signal_t *)ctx;
    pm_abort_trigger(sig);
}

static int test_codex_responses_multiturn_and_long_jwt(void) {
    char dir[] = "/tmp/pm-test-codex-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp codex");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/codex.txt", dir);
    write_file_raw(fpath, "CODEX_PURE_ARM64_OK\n", 20);

    char jwt[4096];
    make_codex_jwt(jwt, sizeof(jwt), "acct_codex_98765", 1800);
    PM_ASSERT(strlen(jwt) > 2400, "jwt longer than 2400 chars");

    char turn1[2048];
    snprintf(turn1, sizeof(turn1),
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_item.added\",\"output_index\":1,\"item\":{\"type\":\"function_call\",\"id\":\"fc_codex_1\",\"call_id\":\"call_codex_1\",\"name\":\"read\",\"arguments\":\"\"}}\n\n"
        "data: {\"type\":\"response.function_call_arguments.delta\",\"output_index\":1,\"delta\":\"{\\\"path\\\":\\\"\"}\n\n"
        "data: {\"type\":\"response.function_call_arguments.delta\",\"output_index\":1,\"delta\":\"%s\\\"}\"}\n\n"
        "data: {\"type\":\"response.function_call_arguments.done\",\"output_index\":1,\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}\n\n"
        "data: {\"type\":\"response.output_item.done\",\"output_index\":1,\"item\":{\"type\":\"function_call\",\"id\":\"fc_codex_1\",\"call_id\":\"call_codex_1\",\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":100,\"output_tokens\":20,\"total_tokens\":120,\"input_tokens_details\":{\"cached_tokens\":30,\"cache_write_tokens\":10}}}}\n\n",
        fpath, fpath, fpath);

    const char *turn2 =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"Codex \"}\n\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"verified!\"}\n\n"
        "data: {\"type\":\"response.output_item.done\",\"output_index\":0,\"item\":{\"type\":\"message\",\"id\":\"msg_1\",\"content\":[{\"type\":\"output_text\",\"text\":\"Codex verified!\"}]}}\n\n"
        "data: {\"type\":\"response.done\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":250,\"output_tokens\":15,\"total_tokens\":265,\"input_tokens_details\":{\"cached_tokens\":100,\"cache_write_tokens\":20}}}}\n\n";

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 2) == 0, "start codex mock");
    srv.responses[0] = turn1;
    srv.responses[1] = turn2;
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    setenv("PM_TEST_CODEX_JWT", jwt, 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/backend-api", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai-codex";
    pcfg.base_url = url;
    pcfg.model = "gpt-6.1-sol";
    pcfg.api_key_env = "PM_TEST_CODEX_JWT";
    pcfg.system_prompt = "Codex system test";
    pcfg.max_tokens = 512;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_responses_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read codex.txt") == 0, "codex prompt ok");
    PM_ASSERT(ag.error_message == NULL, "no codex error");
    PM_ASSERT(ag.msg_count >= 4, "codex 2-turn messages");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(fin->text && strcmp(fin->text, "Codex verified!") == 0, "codex streamed text");
    PM_ASSERT(fin->usage.input == 130 && fin->usage.output == 15 &&
              fin->usage.cache_read == 100 && fin->usage.cache_write == 20 &&
              fin->usage.total_tokens == 265, "codex usage cached subtraction");
    PM_ASSERT(strcmp(srv.req_paths[0], "/backend-api/codex/responses") == 0, "codex path");
    PM_ASSERT(strcasestr(srv.req_headers[0], "chatgpt-account-id: acct_codex_98765") != NULL, "chatgpt-account-id hdr");
    PM_ASSERT(strcasestr(srv.req_headers[0], "OpenAI-Beta: responses=experimental") != NULL, "openai-beta hdr");
    PM_ASSERT(strcasestr(srv.req_headers[0], "originator: pi-asm") != NULL, "honest originator pi-asm");
    PM_ASSERT(strstr(srv.req_headers[0], jwt) != NULL, "full 2400+ char JWT sent intact");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"instructions\":\"Codex system test\"") != NULL, "codex instructions field");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"store\":false,\"stream\":true") != NULL, "codex store false stream true");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"max_output_tokens\"") == NULL, "codex omits max_output_tokens");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"strict\":null") != NULL, "codex tool strict null");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"type\":\"function_call\",\"call_id\":\"call_codex_1\"") != NULL, "codex fc replay");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"id\":\"fc_codex_1\"") == NULL, "codex omits unpaired fc id");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"type\":\"function_call_output\",\"call_id\":\"call_codex_1\"") != NULL, "codex fc output");
    PM_ASSERT(strstr(srv.req_bodies[1], "CODEX_PURE_ARM64_OK") != NULL, "codex real tool output");

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_CODEX_JWT");
    rm_rf_dir(dir);
    return 0;
}

static int test_codex_bad_jwt_and_oversized_token(void) {
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai-codex";
    pcfg.base_url = "http://127.0.0.1:1/backend-api";
    pcfg.model = "gpt-6.1-sol";
    pcfg.api_key_env = "PM_TEST_BAD_JWT";

    setenv("PM_TEST_BAD_JWT", "not.a.validjwt", 1);
    pm_message_t u = pm_msg_user("hi");
    pm_message_t r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "accountId") != NULL, "reject invalid jwt");
    pm_msg_free(&r);

    char *huge = (char *)malloc(17000);
    memset(huge, 'x', 16999);
    huge[16999] = '\0';
    setenv("PM_TEST_BAD_JWT", huge, 1);
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "maximum length") != NULL, "reject oversized token without truncation");
    pm_msg_free(&r);
    free(huge);
    unsetenv("PM_TEST_BAD_JWT");
    pm_msg_free(&u);
    return 0;
}

static int test_openai_responses_image_abort_and_errors(void) {
    char dir[] = "/tmp/pm-test-oair-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp oair");

    pm_provider_config_t bad_img_cfg;
    memset(&bad_img_cfg, 0, sizeof(bad_img_cfg));
    bad_img_cfg.kind = PM_PROV_OPENAI_RESPONSES;
    bad_img_cfg.base_url = "http://127.0.0.1:1/v1";
    bad_img_cfg.model = "gpt-5.4";
    bad_img_cfg.api_key_env = "PM_TEST_OAIR_KEY";
    setenv("PM_TEST_OAIR_KEY", "sk-test-key", 1);
    setenv("PI_IMAGE_PATH", "/dev/null", 1);
    pm_message_t um = pm_msg_user("check img");
    pm_message_t ir = pm_responses_stream(&um, 1, NULL, NULL, NULL, &bad_img_cfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(ir.stop_reason == PM_STOP_ERROR && ir.error_message &&
              strstr(ir.error_message, "PI_IMAGE_PATH") != NULL, "reject nonregular image locally");
    pm_msg_free(&ir);

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 6) == 0, "start oair mock");
    srv.responses[0] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"Image ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":50,\"output_tokens\":10,\"total_tokens\":60}}}\n\n";
    srv.responses[1] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"cut\"}\n\n"
        "data: {\"type\":\"response.incomplete\",\"response\":{\"status\":\"incomplete\",\"incomplete_details\":{\"reason\":\"max_output_tokens\"},\"usage\":{\"input_tokens\":10,\"output_tokens\":16,\"total_tokens\":26}}}\n\n";
    srv.responses[2] =
        "HTTP/1.1 401 Unauthorized\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
        "{\"error\":{\"message\":\"Invalid key\"}}";
    srv.responses[3] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"partial\"}\n\n";
    srv.responses[4] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"aborting\"}\n\n";
    srv.responses[5] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"cgpt ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":12,\"output_tokens\":4,\"total_tokens\":16}}}\n\n";
    srv.hold_idx = 4;
    atomic_store(&srv.hold_abort, true);

    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai";
    pcfg.base_url = url;
    pcfg.model = "gpt-5.4";
    pcfg.api_key_env = "PM_TEST_OAIR_KEY";
    pcfg.system_prompt = "Sys prompt";
    pcfg.max_tokens = 8;

    char image[] = "/tmp/pi-resp-img-XXXXXX";
    int fd = mkstemp(image);
    PM_ASSERT(fd >= 0 && write(fd, "\211PNG\r\n\032\n\0ab", 11) == 11, "png fixture");
    close(fd);
    setenv("PI_IMAGE_PATH", image, 1);
    pm_message_t r0 = pm_responses_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    unsetenv("PI_IMAGE_PATH");
    unlink(image);
    PM_ASSERT(r0.stop_reason == PM_STOP_STOP && r0.text && strcmp(r0.text, "Image ok") == 0, "oai resp image ok");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/responses") == 0, "oai resp path /v1/responses");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"max_output_tokens\":16") != NULL, "clamp max_output_tokens to 16");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"type\":\"input_image\",\"detail\":\"auto\",\"image_url\":\"data:image/png;base64,iVBORw0KGgoAYWI=\"") != NULL, "responses input_image wire block");
    pm_msg_free(&r0);

    pm_message_t r1 = pm_responses_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_LENGTH, "incomplete max_output_tokens -> PM_STOP_LENGTH");
    pm_msg_free(&r1);

    pm_message_t r2 = pm_responses_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_ERROR && r2.error_message &&
              strstr(r2.error_message, "401") != NULL && strstr(r2.error_message, "Invalid key") != NULL,
              "http 401 error");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_responses_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR && r3.error_message &&
              strstr(r3.error_message, "terminal event") != NULL, "missing terminal event -> error");
    pm_msg_free(&r3);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t r4 = pm_responses_stream(&um, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    atomic_store(&srv.hold_abort, false);
    PM_ASSERT(r4.stop_reason == PM_STOP_ABORTED, "mid-stream abort -> PM_STOP_ABORTED");
    pm_msg_free(&r4);

    char cgpt_jwt[512];
    make_codex_jwt(cgpt_jwt, sizeof(cgpt_jwt), "acct_cgpt_1", 10);
    setenv("PM_TEST_OAIR_KEY", cgpt_jwt, 1);
    pm_message_t r5 = pm_responses_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r5.stop_reason == PM_STOP_STOP && r5.text && strcmp(r5.text, "cgpt ok") == 0, "chatgpt sign-in responses ok");
    PM_ASSERT(strstr(srv.req_bodies[5], "\"max_output_tokens\"") == NULL, "chatgpt sign-in omits max_output_tokens");
    pm_msg_free(&r5);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    unsetenv("PM_TEST_OAIR_KEY");
    pm_msg_free(&um);
    rm_rf_dir(dir);
    return 0;
}

static int test_azure_responses_and_config(void) {
    char dir[] = "/tmp/pm-test-az-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp az");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/az.txt", dir);
    write_file_raw(fpath, "AZURE_RESPONSES_OK\n", 19);

    pm_provider_config_t miss_cfg;
    memset(&miss_cfg, 0, sizeof(miss_cfg));
    miss_cfg.kind = PM_PROV_AZURE_RESPONSES;
    miss_cfg.provider_name = "azure";
    miss_cfg.model = "gpt-5.4";
    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_RESOURCE_NAME");
    unsetenv("AZURE_OPENAI_API_VERSION");
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    setenv("AZURE_OPENAI_API_KEY", "az_key_missing_url", 1);
    pm_message_t um = pm_msg_user("check az");
    pm_message_t mr = pm_responses_stream(&um, 1, NULL, NULL, NULL, &miss_cfg);
    PM_ASSERT(mr.stop_reason == PM_STOP_ERROR && mr.error_message &&
              strstr(mr.error_message, "AZURE_OPENAI_BASE_URL") != NULL, "azure missing url error");
    pm_msg_free(&mr);

    char turn1[2048];
    snprintf(turn1, sizeof(turn1),
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_item.added\",\"output_index\":0,\"item\":{\"type\":\"function_call\",\"id\":\"fc_az_1\",\"call_id\":\"call_az_1\",\"name\":\"read\",\"arguments\":\"\"}}\n\n"
        "data: {\"type\":\"response.function_call_arguments.delta\",\"output_index\":0,\"delta\":\"{\\\"path\\\":\\\"%s\\\"}\"}\n\n"
        "data: {\"type\":\"response.output_item.done\",\"output_index\":0,\"item\":{\"type\":\"function_call\",\"id\":\"fc_az_1\",\"call_id\":\"call_az_1\",\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":40,\"output_tokens\":10,\"total_tokens\":50}}}\n\n",
        fpath, fpath);
    const char *turn2 =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"Azure done!\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":90,\"output_tokens\":12,\"total_tokens\":102}}}\n\n";

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 2) == 0, "start az mock");
    srv.responses[0] = turn1;
    srv.responses[1] = turn2;
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char az_url[128];
    snprintf(az_url, sizeof(az_url), "http://127.0.0.1:%d/openai/v1", srv.port);
    setenv("AZURE_OPENAI_BASE_URL", az_url, 1);
    setenv("AZURE_OPENAI_API_VERSION", "2025-03-01-preview", 1);
    setenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP", "gpt-5.4=my-gpt54-deploy, other=foo", 1);
    setenv("AZURE_OPENAI_API_KEY", "test_azure_key_123", 1);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_AZURE_RESPONSES;
    pcfg.provider_name = "azure";
    pcfg.model = "gpt-5.4";
    pcfg.api_key_env = "AZURE_OPENAI_API_KEY";
    pcfg.max_tokens = 256;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_responses_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read az.txt") == 0, "azure prompt ok");
    PM_ASSERT(ag.error_message == NULL, "no azure error");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(fin->text && strcmp(fin->text, "Azure done!") == 0, "azure streamed text");
    PM_ASSERT(strcmp(srv.req_paths[0], "/openai/v1/responses?api-version=2025-03-01-preview") == 0, "azure path + api-version");
    PM_ASSERT(strcasestr(srv.req_headers[0], "api-key: test_azure_key_123") != NULL, "azure api-key header");
    PM_ASSERT(strcasestr(srv.req_headers[0], "Authorization:") == NULL, "azure omits bearer header");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"model\":\"my-gpt54-deploy\"") != NULL, "azure deployment mapping");
    PM_ASSERT(strstr(srv.req_bodies[1], "AZURE_RESPONSES_OK") != NULL, "azure tool output");

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_API_VERSION");
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    unsetenv("AZURE_OPENAI_API_KEY");
    pm_msg_free(&um);
    rm_rf_dir(dir);
    return 0;
}

static int test_radius_pi_messages_multiturn_image_errors(void) {
    char dir[] = "/tmp/pm-test-rad-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp rad");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/rad.txt", dir);
    write_file_raw(fpath, "RADIUS_PI_MESSAGES_OK\n", 22);

    char turn1[2048];
    snprintf(turn1, sizeof(turn1),
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"start\"}\n\n"
        "data: {\"type\":\"thinking_start\",\"contentIndex\":0}\n\n"
        "data: {\"type\":\"thinking_delta\",\"contentIndex\":0,\"delta\":\"plan\"}\n\n"
        "data: {\"type\":\"thinking_end\",\"contentIndex\":0,\"content\":\"plan\"}\n\n"
        "data: {\"type\":\"toolcall_start\",\"contentIndex\":1,\"id\":\"tc_rad_1\",\"toolName\":\"read\"}\n\n"
        "data: {\"type\":\"toolcall_delta\",\"contentIndex\":1,\"delta\":\"{\\\"path\\\":\\\"%s\\\"}\"}\n\n"
        "data: {\"type\":\"toolcall_end\",\"contentIndex\":1,\"toolCall\":{\"id\":\"tc_rad_1\",\"name\":\"read\",\"arguments\":{\"path\":\"%s\"}}}\n\n"
        "data: {\"type\":\"done\",\"reason\":\"toolUse\",\"usage\":{\"input\":70,\"output\":18,\"cacheRead\":10,\"cacheWrite\":5,\"totalTokens\":103}}\n\n",
        fpath, fpath);
    const char *turn2 =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"start\"}\n\n"
        "data: {\"type\":\"text_start\",\"contentIndex\":0}\n\n"
        "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"Radius \"}\n\n"
        "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"ok!\"}\n\n"
        "data: {\"type\":\"text_end\",\"contentIndex\":0,\"content\":\"Radius ok!\"}\n\n"
        "data: {\"type\":\"done\",\"reason\":\"stop\",\"usage\":{\"input\":140,\"output\":22,\"cacheRead\":40,\"cacheWrite\":0,\"totalTokens\":202}}\n\n";
    const char *err_ev =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"error\",\"reason\":\"error\",\"errorMessage\":\"Radius quota exceeded\",\"usage\":{\"input\":5,\"output\":0,\"cacheRead\":0,\"cacheWrite\":0,\"totalTokens\":5}}\n\n";
    const char *ab_ev =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"half\"}\n\n";

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 4) == 0, "start rad mock");
    srv.responses[0] = turn1;
    srv.responses[1] = turn2;
    srv.responses[2] = err_ev;
    srv.responses[3] = ab_ev;
    srv.hold_idx = 3;
    atomic_store(&srv.hold_abort, true);
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    setenv("PM_TEST_RAD_KEY", "test_radius_token_99", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_PI_MESSAGES;
    pcfg.provider_name = "radius";
    pcfg.base_url = url;
    pcfg.model = "balanced";
    pcfg.api_key_env = "PM_TEST_RAD_KEY";
    pcfg.system_prompt = "Radius sys";
    pcfg.max_tokens = 1024;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_pi_messages_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    char image[] = "/tmp/pi-rad-img-XXXXXX";
    int fd = mkstemp(image);
    PM_ASSERT(fd >= 0 && write(fd, "\211PNG\r\n\032\n\0ab", 11) == 11, "rad png fixture");
    close(fd);
    setenv("PI_IMAGE_PATH", image, 1);
    PM_ASSERT(pm_agent_prompt_text(&ag, "read rad.txt") == 0, "radius prompt ok");
    unsetenv("PI_IMAGE_PATH");
    unlink(image);

    PM_ASSERT(ag.error_message == NULL, "no radius error");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(fin->text && strcmp(fin->text, "Radius ok!") == 0, "radius streamed text");
    PM_ASSERT(fin->usage.input == 140 && fin->usage.output == 22 &&
              fin->usage.cache_read == 40 && fin->usage.total_tokens == 202, "radius usage");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/messages") == 0, "radius path /v1/messages");
    PM_ASSERT(strcasestr(srv.req_headers[0], "Authorization: Bearer test_radius_token_99") != NULL, "radius bearer");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"context\":{\"messages\":[") != NULL, "pi-messages context wrapper");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"toolsAdded\":[") != NULL, "pi-messages toolsAdded");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"type\":\"image\",\"data\":\"iVBORw0KGgoAYWI=\",\"mimeType\":\"image/png\"") != NULL, "pi-messages image block");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"options\":{\"maxTokens\":1024}") != NULL, "pi-messages options maxTokens");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"type\":\"toolCall\",\"id\":\"tc_rad_1\",\"name\":\"read\"") != NULL, "pi-messages toolCall replay");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"role\":\"toolResult\",\"toolCallId\":\"tc_rad_1\",\"toolName\":\"read\"") != NULL, "pi-messages toolResult replay");
    PM_ASSERT(strstr(srv.req_bodies[1], "RADIUS_PI_MESSAGES_OK") != NULL, "pi-messages tool content");

    pm_message_t u = pm_msg_user("err");
    pm_message_t er = pm_pi_messages_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(er.stop_reason == PM_STOP_ERROR && er.error_message &&
              strstr(er.error_message, "Radius quota exceeded") != NULL, "pi-messages error event");
    pm_msg_free(&er);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t abr = pm_pi_messages_stream(&u, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    atomic_store(&srv.hold_abort, false);
    PM_ASSERT(abr.stop_reason == PM_STOP_ABORTED, "pi-messages mid-stream abort");
    pm_msg_free(&abr);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_RAD_KEY");
    pm_msg_free(&u);
    rm_rf_dir(dir);
    return 0;
}

static int test_edge_cases_and_auth_json_env(void) {
    char home[] = "/tmp/pm-test-home-XXXXXX";
    PM_ASSERT(mkdtemp(home) != NULL, "mkdtemp home");
    char agent_dir[512];
    snprintf(agent_dir, sizeof(agent_dir), "%s/agent", home);
    setenv("PI_CODING_AGENT_DIR", agent_dir, 1);

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 5) == 0, "start edge mock");
    srv.responses[0] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"from auth env\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":5,\"output_tokens\":3,\"total_tokens\":8}}}\n\n";
    srv.responses[1] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.failed\",\"response\":{\"status\":\"failed\",\"error\":{\"code\":\"server_error\",\"message\":\"Upstream exploded\"}}}\n\n";
    srv.responses[2] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_item.added\",\"output_index\":0,\"item\":{\"type\":\"function_call\",\"id\":\"fc_u\",\"call_id\":\"call_u\",\"name\":\"read\",\"arguments\":\"\"}}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":5,\"output_tokens\":3,\"total_tokens\":8}}}\n\n";
    srv.responses[3] =
        "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
        "{\"status\":\"completed\",\"output\":[{\"type\":\"message\",\"content\":[{\"type\":\"output_text\",\"text\":\"non-sse ok\"}]}],\"usage\":{\"input_tokens\":11,\"output_tokens\":7,\"total_tokens\":18}}";
    srv.responses[4] =
        "HTTP/1.1 403 Forbidden\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
        "{\"error\":{\"message\":\"Radius forbidden\",\"code\":\"forbidden\"}}";
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    pm_auth_cred_t cred;
    memset(&cred, 0, sizeof(cred));
    cred.type = PM_AUTH_CRED_API_KEY;
    snprintf(cred.key, sizeof(cred.key), "az_stored_key_777");
    cred.env_count = 2;
    snprintf(cred.env[0].name, sizeof(cred.env[0].name), "AZURE_OPENAI_BASE_URL");
    snprintf(cred.env[0].value, sizeof(cred.env[0].value), "http://127.0.0.1:%d/openai/v1?foo=1", srv.port);
    snprintf(cred.env[1].name, sizeof(cred.env[1].name), "AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    snprintf(cred.env[1].value, sizeof(cred.env[1].value), "gpt-5.4=stored-deploy");
    PM_ASSERT(pm_auth_write("azure", &cred) == 0, "write azure auth.json");

    unsetenv("AZURE_OPENAI_API_KEY");
    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_RESOURCE_NAME");
    unsetenv("AZURE_OPENAI_API_VERSION");
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    unsetenv("PM_ENV_ONLY");

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_AZURE_RESPONSES;
    pcfg.provider_name = "azure";
    pcfg.model = "gpt-5.4";
    pm_message_t u = pm_msg_user("hello");
    pm_message_t r0 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_STOP && r0.text && strcmp(r0.text, "from auth env") == 0, "azure auth.json env + key ok");
    PM_ASSERT(strcmp(srv.req_paths[0], "/openai/v1/responses?foo=1&api-version=v1") == 0, "azure query merge + default api-version=v1");
    PM_ASSERT(strcasestr(srv.req_headers[0], "api-key: az_stored_key_777") != NULL, "azure auth.json api-key");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"model\":\"stored-deploy\"") != NULL, "azure auth.json deploy map");
    pm_msg_free(&r0);

    pm_message_t r1 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_ERROR && r1.error_message &&
              strstr(r1.error_message, "Upstream exploded") != NULL, "response.failed error");
    pm_msg_free(&r1);

    pm_message_t r2 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_ERROR && r2.error_message &&
              strstr(r2.error_message, "unfinished tool call") != NULL, "unfinished tool call rejected");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_STOP && r3.text && strcmp(r3.text, "non-sse ok") == 0 &&
              r3.usage.input == 11 && r3.usage.output == 7, "non-sse json fallback");
    pm_msg_free(&r3);

    char rurl[128];
    snprintf(rurl, sizeof(rurl), "http://127.0.0.1:%d/v1", srv.port);
    pm_provider_config_t rad_cfg;
    memset(&rad_cfg, 0, sizeof(rad_cfg));
    rad_cfg.kind = PM_PROV_PI_MESSAGES;
    rad_cfg.provider_name = "radius";
    rad_cfg.base_url = rurl;
    rad_cfg.model = "balanced";
    pm_message_t r4 = pm_pi_messages_stream(&u, 1, NULL, NULL, NULL, &rad_cfg);
    PM_ASSERT(r4.stop_reason == PM_STOP_ERROR && r4.error_message &&
              strstr(r4.error_message, "403") != NULL && strstr(r4.error_message, "Radius forbidden") != NULL,
              "pi-messages http 403 error");
    pm_msg_free(&r4);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    unsetenv("PI_CODING_AGENT_DIR");
    pm_msg_free(&u);
    rm_rf_dir(home);
    return 0;
}

static int test_review_crashes_13_14_25(void) {
    char dir[] = "/tmp/pm-test-crash-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp crash");
    char empty_path[256];
    snprintf(empty_path, sizeof(empty_path), "%s/empty.txt", dir);
    write_file_raw(empty_path, "", 0);

    char jwt[512];
    make_codex_jwt(jwt, sizeof(jwt), "acct_crash_1", 16);
    setenv("PM_TEST_CRASH_KEY", jwt, 1);

    char turn1[1024];
    snprintf(turn1, sizeof(turn1),
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_item.added\",\"output_index\":0,\"item\":{\"type\":\"function_call\",\"id\":\"fc_e1\",\"call_id\":\"call_e1\",\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}\n\n"
        "data: {\"type\":\"response.output_item.done\",\"output_index\":0,\"item\":{\"type\":\"function_call\",\"id\":\"fc_e1\",\"call_id\":\"call_e1\",\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":10,\"output_tokens\":5,\"total_tokens\":15}}}\n\n",
        empty_path, empty_path);
    const char *ok_resp =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":10,\"output_tokens\":2,\"total_tokens\":12}}}\n\n";

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 3) == 0, "start crash mock");
    srv.responses[0] = turn1;
    srv.responses[1] = ok_resp;
    srv.responses[2] = ok_resp;
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/backend-api", srv.port);
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai-codex";
    pcfg.base_url = url;
    pcfg.model = "gpt-6.1-sol";
    pcfg.api_key_env = "PM_TEST_CRASH_KEY";
    pcfg.system_prompt = NULL;

    pm_agent_t ag;
    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_responses_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read empty") == 0, "codex no-sysprompt + empty read ok");
    PM_ASSERT(ag.error_message == NULL, "no error on findings 13 and 14");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"instructions\":\"You are a helpful assistant.\"") != NULL, "finding 14 default instructions");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"output\":\"(no tool output)\"") != NULL, "finding 13 empty tool output fallback");
    pm_agent_destroy(&ag);

    char png_path[256];
    snprintf(png_path, sizeof(png_path), "%s/exact48970.png", dir);
    uint8_t *png = (uint8_t *)calloc(1, 48970);
    memcpy(png, "\211PNG\r\n\032\n", 8);
    write_file_raw(png_path, png, 48970);
    free(png);

    pm_provider_config_t ocfg;
    memset(&ocfg, 0, sizeof(ocfg));
    ocfg.kind = PM_PROV_OPENAI_RESPONSES;
    ocfg.provider_name = "openai";
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);
    ocfg.base_url = url;
    ocfg.model = "gpt-5.4";
    ocfg.api_key_env = "PM_TEST_CRASH_KEY";

    pm_message_t msgs[2];
    msgs[0] = pm_msg_user("12345678901234567");
    msgs[1] = pm_msg_assistant("assistant reply after picture", PM_STOP_STOP);
    setenv("PI_IMAGE_PATH", png_path, 1);
    pm_message_t r2 = pm_responses_stream(msgs, 2, NULL, NULL, NULL, &ocfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(r2.stop_reason == PM_STOP_STOP && r2.text && strcmp(r2.text, "ok") == 0, "finding 25 exact 48970B png + assistant text no crash");
    pm_msg_free(&r2);
    pm_msg_free(&msgs[0]);
    pm_msg_free(&msgs[1]);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    unsetenv("PM_TEST_CRASH_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int test_review_large_sse_and_non_answers_4_5_7(void) {
    size_t cap1 = 64 * 1024;
    char *ev40 = (char *)malloc(cap1);
    size_t off = (size_t)snprintf(ev40, cap1,
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"big40 ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"tools\":[");
    char desc[420];
    memset(desc, 'a', 200);
    desc[200] = '\\';
    desc[201] = 'n';
    memset(desc + 202, 'b', 198);
    desc[400] = '\0';
    for (int i = 0; i < 40; i++) {
        off += (size_t)snprintf(ev40 + off, cap1 - off,
            "%s{\"type\":\"function\",\"name\":\"t%d\",\"description\":\"%s\"}",
            i ? "," : "", i, desc);
    }
    off += (size_t)snprintf(ev40 + off, cap1 - off,
        "],\"usage\":{\"input_tokens\":500,\"output_tokens\":25,\"total_tokens\":525}}}\n\n");

    size_t cap2 = 200 * 1024;
    char *ev6w = (char *)malloc(cap2);
    char *chunk20k = (char *)malloc(20010);
    memset(chunk20k, 'z', 19996);
    chunk20k[10000] = '\\';
    chunk20k[10001] = 'n';
    chunk20k[19996] = '\0';
    size_t off2 = (size_t)snprintf(ev6w, cap2,
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"big6w ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"output\":[");
    for (int i = 0; i < 6; i++) {
        off2 += (size_t)snprintf(ev6w + off2, cap2 - off2,
            "%s{\"type\":\"function_call\",\"call_id\":\"cw_%d\",\"name\":\"write\",\"arguments\":\"%s\"}",
            i ? "," : "", i, chunk20k);
    }
    off2 += (size_t)snprintf(ev6w + off2, cap2 - off2,
        "],\"usage\":{\"input_tokens\":900,\"output_tokens\":40,\"total_tokens\":940}}}\n\n");
    free(chunk20k);

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 8) == 0, "start large/nonans mock");
    srv.responses[0] = ev40;
    srv.responses[1] = ev6w;
    srv.responses[2] = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\ndata: {bad json\n\n";
    srv.responses[3] = "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n<html><body>gateway</body></html>";
    srv.responses[4] = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n";
    srv.responses[5] = "HTTP/1.1 302 Found\r\nLocation: https://other.example/\r\nConnection: close\r\n\r\n";
    srv.responses[6] = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n{\"detail\":\"Temporarily unavailable\"}";
    srv.responses[7] = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n{\"ok\":true}";
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);
    setenv("PM_TEST_BIG_KEY", "sk-big-test", 1);
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai";
    pcfg.base_url = url;
    pcfg.model = "gpt-5.4";
    pcfg.api_key_env = "PM_TEST_BIG_KEY";

    pm_message_t u = pm_msg_user("go");
    pm_message_t r0 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_STOP && r0.text && strcmp(r0.text, "big40 ok") == 0 && r0.usage.total_tokens == 525, "finding 4: 40 tools in response.completed");
    pm_msg_free(&r0);

    pm_message_t r1 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_STOP && r1.text && strcmp(r1.text, "big6w ok") == 0 && r1.usage.total_tokens == 940, "finding 4: 6x20KB writes in response.completed");
    pm_msg_free(&r1);

    pm_message_t r2 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_ERROR && r2.error_message && strstr(r2.error_message, "JSON") != NULL, "finding 4: unparseable SSE event is error");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR, "finding 7: 200 html is error");
    pm_msg_free(&r3);

    pm_message_t r4 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r4.stop_reason == PM_STOP_ERROR, "finding 7: 200 empty body is error");
    pm_msg_free(&r4);

    pm_message_t r5 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r5.stop_reason == PM_STOP_ERROR && r5.error_message && strstr(r5.error_message, "302") != NULL, "finding 7: 302 redirect is error");
    pm_msg_free(&r5);

    pm_message_t r6 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r6.stop_reason == PM_STOP_ERROR && r6.error_message && strstr(r6.error_message, "Temporarily unavailable") != NULL, "finding 7: detail json is error");
    pm_msg_free(&r6);

    pcfg.kind = PM_PROV_PI_MESSAGES;
    pcfg.provider_name = "radius";
    pm_message_t r7 = pm_pi_messages_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r7.stop_reason == PM_STOP_ERROR, "finding 7: radius non-sse json is error");
    pm_msg_free(&r7);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    unsetenv("PM_TEST_BIG_KEY");
    pm_msg_free(&u);
    free(ev40);
    free(ev6w);
    return 0;
}

static int test_review_9_10_16_20_21_24_26(void) {
    size_t cap35 = 32 * 1024;
    char *ev35 = (char *)malloc(cap35);
    size_t off = (size_t)snprintf(ev35, cap35,
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n");
    for (int i = 0; i < 35; i++) {
        off += (size_t)snprintf(ev35 + off, cap35 - off,
            "data: {\"type\":\"response.output_item.added\",\"output_index\":%d,\"item\":{\"type\":\"function_call\",\"id\":\"fc_%d\",\"call_id\":\"call_%d\",\"name\":\"ls\",\"arguments\":\"{\\\"path\\\":\\\"d%d\\\"}\"}}\n\n"
            "data: {\"type\":\"response.output_item.done\",\"output_index\":%d,\"item\":{\"type\":\"function_call\",\"id\":\"fc_%d\",\"call_id\":\"call_%d\",\"name\":\"ls\",\"arguments\":\"{\\\"path\\\":\\\"d%d\\\"}\"}}\n\n",
            i, i, i, i, i, i, i, i);
    }
    off += (size_t)snprintf(ev35 + off, cap35 - off,
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":100,\"output_tokens\":50,\"total_tokens\":150}}}\n\n");

    const char *ev_len =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"Keep this text\"}\n\n"
        "data: {\"type\":\"response.output_item.added\",\"output_index\":1,\"item\":{\"type\":\"function_call\",\"id\":\"fc_cut\",\"call_id\":\"call_cut\",\"name\":\"write\",\"arguments\":\"{\\\"path\\\":\\\"a\"}}\n\n"
        "data: {\"type\":\"response.incomplete\",\"response\":{\"status\":\"incomplete\",\"incomplete_details\":{\"reason\":\"max_output_tokens\"},\"usage\":{\"input_tokens\":20,\"output_tokens\":16,\"total_tokens\":36}}}\n\n";

    const char *ev_ok =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":5,\"output_tokens\":2,\"total_tokens\":7}}}\n\n";

    const char *ev_rad_ok =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"rad ok\"}\n\n"
        "data: {\"type\":\"done\",\"reason\":\"stop\",\"usage\":{\"input\":5,\"output\":2,\"cacheRead\":0,\"cacheWrite\":0,\"totalTokens\":7}}\n\n";

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 4) == 0, "start medium mock");
    srv.responses[0] = ev35;
    srv.responses[1] = ev_len;
    srv.responses[2] = ev_ok;
    srv.responses[3] = ev_rad_ok;
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/openai", srv.port);
    setenv("PM_TEST_MED_KEY", "sk-med-test", 1);

    pm_tool_registry_t treg;
    pm_tool_registry_init(&treg);
    pm_tool_def_t ext_tool;
    memset(&ext_tool, 0, sizeof(ext_tool));
    ext_tool.name = "deploy";
    ext_tool.description = "Deploy service";
    ext_tool.required_fields[0] = "target";
    ext_tool.required_count = 1;
    pm_tool_registry_add(&treg, ext_tool);

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.provider_name = "openai";
    pcfg.base_url = url;
    pcfg.model = "gpt-5.4";
    pcfg.api_key_env = "PM_TEST_MED_KEY";
    pcfg.tools = &treg;

    pm_message_t u = pm_msg_user("run");
    pm_message_t r0 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_TOOL_USE && r0.tool_call_count == 35, "finding 16: 35 tool calls preserved");
    PM_ASSERT(strcmp(r0.tool_calls[31].id, "call_31") == 0 && strcmp(r0.tool_calls[34].id, "call_34") == 0, "finding 16 and 26: distinct clean ids");
    PM_ASSERT(strstr(r0.tool_calls[31].args_json, "d31") != NULL && strstr(r0.tool_calls[34].args_json, "d34") != NULL, "finding 16: distinct args");
    PM_ASSERT(strcmp(srv.req_paths[0], "/openai/responses") == 0, "finding 24: custom path without /v1 appends only /responses");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"properties\":{\"target\":{\"type\":\"string\"}},\"required\":[\"target\"]") != NULL, "finding 20: extension tool schema in Responses");
    pm_msg_free(&r0);

    pm_message_t r1 = pm_responses_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_LENGTH && r1.text && strcmp(r1.text, "Keep this text") == 0 && r1.tool_call_count == 0,
              "finding 21: keep text and drop unfinished call at length limit");
    pm_msg_free(&r1);

    pm_message_t hist[3];
    hist[0] = pm_msg_user("turn 1");
    hist[1] = pm_msg_assistant("", PM_STOP_TOOL_USE);
    pm_msg_add_tool_call(&hist[1], "tool:a/b.c|fc_99", "write", "{\"path\":\"a");
    memset(&hist[2], 0, sizeof(hist[2]));
    hist[2].role = PM_ROLE_TOOL_RESULT;
    hist[2].tool_call_id = strdup("tool:a/b.c|fc_99");
    hist[2].tool_name = strdup("write");
    hist[2].text = strdup("err");
    hist[2].text_len = 3;

    pm_message_t r2 = pm_responses_stream(hist, 3, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_STOP, "finding 9/10/26 responses replay ok");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"id\":\"fc_99\"") == NULL, "finding 9: omit fc_99 id");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"call_id\":\"tool_a_b_c\"") != NULL, "finding 26: normalized foreign call_id");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"arguments\":\"{}\"") != NULL, "finding 10: cut args replaced with {} in Responses");
    pm_arena_t va;
    PM_ASSERT(pm_arena_init(&va, 65536) == 0, "arena init");
    PM_ASSERT(pm_json_parse(&va, srv.req_bodies[2], strlen(srv.req_bodies[2]), NULL) != NULL, "finding 10: responses body is valid JSON");
    pm_arena_reset(&va);
    pm_msg_free(&r2);

    pcfg.kind = PM_PROV_PI_MESSAGES;
    pcfg.provider_name = "radius";
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);
    pcfg.base_url = url;
    pm_message_t r3 = pm_pi_messages_stream(hist, 3, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_STOP, "finding 10 radius replay ok");
    PM_ASSERT(strstr(srv.req_bodies[3], "\"arguments\":{}") != NULL, "finding 10: cut args replaced with {} in Radius");
    PM_ASSERT(strstr(srv.req_bodies[3], "\"properties\":{\"target\":{\"type\":\"string\"}},\"required\":[\"target\"]") != NULL, "finding 20: extension tool schema in Radius");
    PM_ASSERT(pm_json_parse(&va, srv.req_bodies[3], strlen(srv.req_bodies[3]), NULL) != NULL, "finding 10: radius body is valid JSON");
    pm_arena_destroy(&va);
    pm_msg_free(&r3);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_tool_registry_destroy(&treg);
    for (int i = 0; i < 3; i++) pm_msg_free(&hist[i]);
    pm_msg_free(&u);
    unsetenv("PM_TEST_MED_KEY");
    free(ev35);
    return 0;
}

static int test_review_security_and_limits_11_12_22_23(void) {
    pm_message_t u = pm_msg_user("hi");

    pm_provider_config_t az;
    memset(&az, 0, sizeof(az));
    az.kind = PM_PROV_AZURE_RESPONSES;
    az.provider_name = "azure";
    az.model = "gpt-5.4";
    az.base_url = "https://{resource}.openai.azure.com/openai/v1";
    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_RESOURCE_NAME");
    unsetenv("AZURE_OPENAI_API_VERSION");
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    setenv("AZURE_OPENAI_API_KEY", "az-test-key", 1);

    pm_message_t r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &az);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "AZURE_OPENAI_BASE_URL") != NULL, "finding 22: placeholder {resource} treated as missing");
    pm_msg_free(&r);

    setenv("AZURE_OPENAI_RESOURCE_NAME", "evil.example/", 1);
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &az);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "AZURE_OPENAI_RESOURCE_NAME") != NULL, "finding 11: reject invalid azure resource name");
    pm_msg_free(&r);
    unsetenv("AZURE_OPENAI_RESOURCE_NAME");

    char bad_jwt[512];
    make_codex_jwt(bad_jwt, sizeof(bad_jwt), "acct_1\\r\\nX-Evil: 1", 8);
    pm_provider_config_t cx;
    memset(&cx, 0, sizeof(cx));
    cx.kind = PM_PROV_OPENAI_RESPONSES;
    cx.provider_name = "openai-codex";
    cx.base_url = "http://127.0.0.1:1/backend-api";
    cx.model = "gpt-6.1-sol";
    cx.api_key_env = "PM_TEST_SEC_KEY";
    setenv("PM_TEST_SEC_KEY", bad_jwt, 1);
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &cx);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "accountId") != NULL, "finding 12: reject CR/LF in chatgpt_account_id");
    pm_msg_free(&r);

    setenv("PM_TEST_SEC_KEY", "sk-test\r\nX-Evil: 1", 1);
    cx.provider_name = "openai";
    cx.base_url = "http://127.0.0.1:1/v1";
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &cx);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "control character") != NULL, "finding 12: reject CR/LF in API key");
    pm_msg_free(&r);
    unsetenv("PM_TEST_SEC_KEY");

    mock_srv_t srv;
    PM_ASSERT(mock_srv_start(&srv, 1) == 0, "start az800 mock");
    srv.responses[0] =
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
        "data: {\"type\":\"response.output_text.delta\",\"output_index\":0,\"delta\":\"az800 ok\"}\n\n"
        "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":5,\"output_tokens\":2,\"total_tokens\":7}}}\n\n";
    pthread_t th;
    pthread_create(&th, NULL, mock_srv_thread, &srv);

    char az_url[128];
    snprintf(az_url, sizeof(az_url), "http://127.0.0.1:%d/openai/v1", srv.port);
    setenv("AZURE_OPENAI_BASE_URL", az_url, 1);
    char big_map[1024];
    size_t moff = 0;
    for (int i = 0; i < 32; i++) {
        moff += (size_t)snprintf(big_map + moff, sizeof(big_map) - moff, "other-model-%02d=deploy-entry-%02d,", i, i);
    }
    snprintf(big_map + moff, sizeof(big_map) - moff, "gpt-5.4=late-deploy-800");
    PM_ASSERT(strlen(big_map) > 767, "map longer than 767 bytes");
    setenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP", big_map, 1);
    az.base_url = NULL;
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &az);
    PM_ASSERT(r.stop_reason == PM_STOP_STOP && r.text && strcmp(r.text, "az800 ok") == 0, "finding 23: >767B deploy map works");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"model\":\"late-deploy-800\"") != NULL, "finding 23: late deployment mapped");
    pm_msg_free(&r);
    pthread_join(th, NULL);
    close(srv.listen_fd);

    char *huge_map = (char *)malloc(5000);
    memset(huge_map, 'a', 4990);
    memcpy(huge_map + 4990, "=b", 3);
    setenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP", huge_map, 1);
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &az);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "maximum length") != NULL, "finding 23: reject oversized deploy map");
    pm_msg_free(&r);
    free(huge_map);
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");

    char *huge_url = (char *)malloc(2500);
    memcpy(huge_url, "http://127.0.0.1:1/", 19);
    memset(huge_url + 19, 'a', 2400);
    huge_url[2419] = '\0';
    setenv("AZURE_OPENAI_BASE_URL", huge_url, 1);
    r = pm_responses_stream(&u, 1, NULL, NULL, NULL, &az);
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "maximum length") != NULL, "finding 23: reject oversized azure url");
    pm_msg_free(&r);
    free(huge_url);

    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_API_KEY");
    pm_msg_free(&u);
    return 0;
}

int main(void) {
    RUN_TEST(test_codex_responses_multiturn_and_long_jwt);
    RUN_TEST(test_codex_bad_jwt_and_oversized_token);
    RUN_TEST(test_openai_responses_image_abort_and_errors);
    RUN_TEST(test_azure_responses_and_config);
    RUN_TEST(test_radius_pi_messages_multiturn_image_errors);
    RUN_TEST(test_edge_cases_and_auth_json_env);
    RUN_TEST(test_review_crashes_13_14_25);
    RUN_TEST(test_review_large_sse_and_non_answers_4_5_7);
    RUN_TEST(test_review_9_10_16_20_21_24_26);
    RUN_TEST(test_review_security_and_limits_11_12_22_23);
    printf("responses tests: %d run, %d failed\n", g_tests_run, g_tests_failed);
    return g_tests_failed ? 1 : 0;
}
