#define _DARWIN_C_SOURCE
#include "pi_metal.h"

#include <arpa/inet.h>
#ifdef __APPLE__
#include <CommonCrypto/CommonDigest.h>
#include <CommonCrypto/CommonHMAC.h>
#endif
#include <netinet/in.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#include <zlib.h>

extern int pm_bedrock_parse_std_host(const char *url, char *region_out);

static int g_pass = 0;
static int g_fail = 0;

#define PM_ASSERT(cond, msg) do { \
    if (!(cond)) { \
        fprintf(stderr, "FAIL [%s:%d]: %s\n", __func__, __LINE__, msg); \
        return 1; \
    } \
} while (0)

#define RUN_TEST(fn) do { \
    int _r = fn(); \
    if (_r == 0) { \
        g_pass++; \
        printf("PASS %s\n", #fn); \
    } else { \
        g_fail++; \
        printf("FAIL %s\n", #fn); \
    } \
} while (0)

static void write_file_raw(const char *path, const void *data, size_t len) {
    FILE *f = fopen(path, "wb");
    if (f) {
        fwrite(data, 1, len, f);
        fclose(f);
    }
}

typedef struct {
    int listen_fd;
    int port;
    int max_reqs;
    int req_count;
    char req_paths[16][512];
    char req_headers[16][8192];
    char req_bodies[16][16384];
    void (*respond)(int req_idx, const char *path, const char *headers, const char *body, int cfd, void *uctx);
    void *uctx;
} cloud_srv_t;

static ssize_t read_http_req(int fd, char *buf, size_t cap) {
    size_t total = 0;
    size_t clen = 0;
    size_t hdr_end = 0;
    while (total + 1 < cap) {
        ssize_t n = read(fd, buf + total, cap - 1 - total);
        if (n <= 0) break;
        total += (size_t)n;
        buf[total] = '\0';
        if (!hdr_end) {
            char *p = strstr(buf, "\r\n\r\n");
            if (p) {
                hdr_end = (size_t)(p - buf) + 4;
                const char *cl = strcasestr(buf, "Content-Length:");
                if (cl) clen = (size_t)strtoul(cl + 15, NULL, 10);
            }
        }
        if (hdr_end && total >= hdr_end + clen) break;
    }
    return (ssize_t)total;
}

static void *cloud_srv_thread(void *arg) {
    cloud_srv_t *s = (cloud_srv_t *)arg;
    for (int r = 0; r < s->max_reqs; r++) {
        int cfd = accept(s->listen_fd, NULL, NULL);
        if (cfd < 0) break;
        char *raw = (char *)calloc(1, 32768);
        ssize_t nr = read_http_req(cfd, raw, 32768);
        int idx = s->req_count;
        if (nr > 0 && idx < 16) {
            char *sp1 = strchr(raw, ' ');
            if (sp1) {
                sp1++;
                char *sp2 = strchr(sp1, ' ');
                size_t pl = sp2 ? (size_t)(sp2 - sp1) : 0;
                if (pl >= sizeof(s->req_paths[idx])) pl = sizeof(s->req_paths[idx]) - 1;
                memcpy(s->req_paths[idx], sp1, pl);
                s->req_paths[idx][pl] = '\0';
            }
            char *hend = strstr(raw, "\r\n\r\n");
            if (hend) {
                size_t hl = (size_t)(hend - raw);
                if (hl >= sizeof(s->req_headers[idx])) hl = sizeof(s->req_headers[idx]) - 1;
                memcpy(s->req_headers[idx], raw, hl);
                s->req_headers[idx][hl] = '\0';
                const char *body = hend + 4;
                size_t bl = (size_t)nr - (size_t)(body - raw);
                if (bl >= sizeof(s->req_bodies[idx])) bl = sizeof(s->req_bodies[idx]) - 1;
                memcpy(s->req_bodies[idx], body, bl);
                s->req_bodies[idx][bl] = '\0';
            }
            s->req_count++;
            if (s->respond) {
                s->respond(idx, s->req_paths[idx], s->req_headers[idx], s->req_bodies[idx], cfd, s->uctx);
            }
        }
        free(raw);
        close(cfd);
    }
    return NULL;
}

static int start_cloud_srv(cloud_srv_t *s, int max_reqs,
                           void (*respond)(int, const char *, const char *, const char *, int, void *),
                           void *uctx) {
    memset(s, 0, sizeof(*s));
    s->max_reqs = max_reqs;
    s->respond = respond;
    s->uctx = uctx;
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = 0;
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 8) != 0) {
        close(fd);
        return -1;
    }
    socklen_t alen = sizeof(addr);
    getsockname(fd, (struct sockaddr *)&addr, &alen);
    s->listen_fd = fd;
    s->port = ntohs(addr.sin_port);
    return 0;
}

typedef struct {
    char file_path[256];
    _Atomic(bool) hold_abort;
} google_test_ctx_t;

static void google_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body;
    google_test_ctx_t *g = (google_test_ctx_t *)uctx;
    char resp[4096];
    if (idx == 0) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"thought\":true,\"text\":\"hidden reasoning\"},{\"text\":\"Reading \"}]}}]}\n\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"functionCall\":{\"name\":\"read\",\"args\":{\"path\":\"%s\"}}}]},\"finishReason\":\"STOP\"}],\"usageMetadata\":{\"promptTokenCount\":50,\"candidatesTokenCount\":12,\"thoughtsTokenCount\":4,\"cachedContentTokenCount\":10,\"totalTokenCount\":66}}\n\n",
            g->file_path);
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 1) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"Gemini \"}]}}]}\n\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"verified!\"}]},\"finishReason\":\"STOP\"}],\"usageMetadata\":{\"promptTokenCount\":100,\"candidatesTokenCount\":20,\"thoughtsTokenCount\":5,\"cachedContentTokenCount\":30,\"totalTokenCount\":125}}\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 2) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"saw png\"}]},\"finishReason\":\"MAX_TOKENS\"}]}\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 3) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"blocked\"}]},\"finishReason\":\"SAFETY\"}]}\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 4) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 403 Forbidden\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
            "{\"error\":{\"code\":403,\"message\":\"invalid gemini key\"}}");
        pm_write_all(cfd, resp, strlen(resp));
    } else {
        const char *hdr =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"partial\"}]}}]}\n\n";
        pm_write_all(cfd, hdr, strlen(hdr));
        for (int w = 0; w < 50 && atomic_load(&g->hold_abort); w++) usleep(20000);
    }
}

static void on_abort_after_delta(const char *d, size_t len, void *ctx) {
    (void)d; (void)len;
    pm_abort_signal_t *sig = (pm_abort_signal_t *)ctx;
    pm_abort_trigger(sig);
}

static int test_google_genai_loopback(void) {
    char dir[] = "/tmp/pm-test-goog-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp google");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/sample.txt", dir);
    write_file_raw(fpath, "GEMINI_PURE_ASM_OK\n", 19);

    char png_path[256];
    snprintf(png_path, sizeof(png_path), "%s/tiny.png", dir);
    const unsigned char png_bytes[16] = {
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52
    };
    write_file_raw(png_path, png_bytes, sizeof(png_bytes));

    google_test_ctx_t gctx;
    memset(&gctx, 0, sizeof(gctx));
    snprintf(gctx.file_path, sizeof(gctx.file_path), "%s", fpath);
    atomic_store(&gctx.hold_abort, true);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 6, google_respond, &gctx) == 0, "start google srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    setenv("PM_TEST_GOOG_KEY", "test_gemini_key_12345", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1beta", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_GOOGLE;
    pcfg.base_url = url;
    pcfg.model = "gemini-3.1-pro-preview";
    pcfg.api_key_env = "PM_TEST_GOOG_KEY";
    pcfg.system_prompt = "You are a Google test agent";
    pcfg.max_tokens = 512;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_google_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read sample.txt") == 0, "google 2-turn prompt");
    PM_ASSERT(ag.error_message == NULL, "no error on google 2-turn");
    PM_ASSERT(ag.msg_count >= 4, "user + asst(tool) + toolRes + asst");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(strcmp(fin->text, "Gemini verified!") == 0, "google final text");
    PM_ASSERT(strstr(ag.messages[1].text, "hidden reasoning") == NULL, "thought skipped");
    PM_ASSERT(fin->usage.input == 70, "usage input = prompt - cached (100-30)");
    PM_ASSERT(fin->usage.output == 25, "usage output = cand + thoughts (20+5)");
    PM_ASSERT(fin->usage.cache_read == 30, "usage cache_read = 30");
    PM_ASSERT(fin->usage.total_tokens == 125, "usage total = 125");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1beta/models/gemini-3.1-pro-preview:streamGenerateContent?alt=sse") == 0, "google endpoint path");
    PM_ASSERT(strcasestr(srv.req_headers[0], "x-goog-api-key: test_gemini_key_12345") != NULL, "x-goog-api-key sent");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"systemInstruction\":") != NULL, "systemInstruction present");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"functionDeclarations\":[") != NULL, "tools functionDeclarations present");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"parametersJsonSchema\":") != NULL, "parametersJsonSchema present");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"functionCall\":") != NULL, "functionCall replayed on turn 2");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"functionResponse\":") != NULL, "functionResponse sent on turn 2");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"id\":\"read_") != NULL, "generated tool call id included for gemini-3+");
    PM_ASSERT(strstr(srv.req_bodies[1], "GEMINI_PURE_ASM_OK") != NULL, "tool output sent to model");

    setenv("PI_IMAGE_PATH", png_path, 1);
    pm_message_t img_u = pm_msg_user("describe image");
    pm_message_t img_res = pm_google_stream(&img_u, 1, NULL, NULL, NULL, &pcfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(img_res.stop_reason == PM_STOP_LENGTH, "MAX_TOKENS mapped to PM_STOP_LENGTH");
    PM_ASSERT(strcmp(img_res.text, "saw png") == 0, "image req text");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"inlineData\":{\"mimeType\":\"image/png\",\"data\":\"iVBORw0KGgoAAAAN") != NULL, "inlineData PNG base64 sent");
    pm_msg_free(&img_res);

    setenv("PI_IMAGE_PATH", fpath, 1);
    pm_message_t bad_img = pm_google_stream(&img_u, 1, NULL, NULL, NULL, &pcfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(bad_img.stop_reason == PM_STOP_ERROR, "invalid PI_IMAGE_PATH fails locally");
    PM_ASSERT(bad_img.error_message && strstr(bad_img.error_message, "PI_IMAGE_PATH") != NULL, "PI_IMAGE_PATH error text");
    pm_msg_free(&bad_img);

    pm_message_t saf_res = pm_google_stream(&img_u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(saf_res.stop_reason == PM_STOP_ERROR, "SAFETY finishReason -> error");
    PM_ASSERT(saf_res.error_message && strstr(saf_res.error_message, "SAFETY") != NULL, "SAFETY error text");
    pm_msg_free(&saf_res);

    pm_message_t err_res = pm_google_stream(&img_u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(err_res.stop_reason == PM_STOP_ERROR, "403 -> error");
    PM_ASSERT(err_res.error_message && strstr(err_res.error_message, "403") != NULL &&
              strstr(err_res.error_message, "invalid gemini key") != NULL, "403 error message");
    pm_msg_free(&err_res);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t ab_res = pm_google_stream(&img_u, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    atomic_store(&gctx.hold_abort, false);
    PM_ASSERT(ab_res.stop_reason == PM_STOP_ABORTED, "mid-stream abort");
    pm_msg_free(&ab_res);
    pm_msg_free(&img_u);

    pm_provider_config_t def_cfg;
    memset(&def_cfg, 0, sizeof(def_cfg));
    def_cfg.kind = PM_PROV_GOOGLE;
    def_cfg.api_key_env = "PM_TEST_UNSET_GOOG_KEY_999";
    pm_message_t u0 = pm_msg_user("hi");
    pm_message_t mk_res = pm_google_stream(&u0, 1, NULL, NULL, NULL, &def_cfg);
    PM_ASSERT(mk_res.stop_reason == PM_STOP_ERROR, "missing key on default url");
    PM_ASSERT(mk_res.error_message && strstr(mk_res.error_message, "GEMINI_API_KEY") != NULL, "missing GEMINI_API_KEY msg");
    pm_msg_free(&mk_res);
    pm_msg_free(&u0);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_GOOG_KEY");
    unlink(fpath);
    unlink(png_path);
    rmdir(dir);
    return 0;
}

static void vertex_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)headers; (void)body; (void)uctx;
    char resp[2048];
    if (strstr(path, "/token") != NULL) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
            "{\"access_token\":\"ya29.vertex_test_token_abc\",\"expires_in\":3600,\"token_type\":\"Bearer\"}");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 0) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"Vertex API key ok\"}]},\"finishReason\":\"STOP\"}],\"usageMetadata\":{\"promptTokenCount\":15,\"candidatesTokenCount\":5,\"totalTokenCount\":20}}\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"Vertex ADC ok\"}]},\"finishReason\":\"STOP\"}],\"usageMetadata\":{\"promptTokenCount\":22,\"candidatesTokenCount\":8,\"totalTokenCount\":30}}\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    }
}

static int test_google_vertex_loopback(void) {
    char dir[] = "/tmp/pm-test-vtx-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp vertex");
    char prev_agent_dir[256] = {0};
    const char *old_ad = getenv("PI_CODING_AGENT_DIR");
    if (old_ad) snprintf(prev_agent_dir, sizeof(prev_agent_dir), "%s", old_ad);
    setenv("PI_CODING_AGENT_DIR", dir, 1);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 3, vertex_respond, NULL) == 0, "start vertex srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);

    setenv("GOOGLE_CLOUD_PROJECT", "my-gcp-proj", 1);
    setenv("GOOGLE_CLOUD_LOCATION", "us-central1", 1);
    setenv("GOOGLE_CLOUD_API_KEY", "vtx_api_key_777", 1);

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_VERTEX;
    pcfg.base_url = url;
    pcfg.model = "gemini-2.5-pro";
    pcfg.provider_name = "google-vertex";
    pcfg.api_key_env = "GOOGLE_CLOUD_API_KEY";
    pcfg.max_tokens = 256;

    pm_message_t u = pm_msg_user("hello vertex");
    pm_message_t r1 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_STOP, "vertex api key stop");
    PM_ASSERT(strcmp(r1.text, "Vertex API key ok") == 0, "vertex api key text");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/projects/my-gcp-proj/locations/us-central1/publishers/google/models/gemini-2.5-pro:streamGenerateContent?alt=sse") == 0, "vertex path");
    PM_ASSERT(strcasestr(srv.req_headers[0], "x-goog-api-key: vtx_api_key_777") != NULL, "vertex api key header");
    pm_msg_free(&r1);

    unsetenv("GOOGLE_CLOUD_API_KEY");
    char adc_path[256];
    snprintf(adc_path, sizeof(adc_path), "%s/adc.json", dir);
    char adc_json[512];
    snprintf(adc_json, sizeof(adc_json),
        "{\"type\":\"authorized_user\",\"client_id\":\"cid_1\",\"client_secret\":\"csec_1\",\"refresh_token\":\"rtok_1\",\"quota_project_id\":\"qproj_9\",\"token_uri\":\"http://127.0.0.1:%d/token\"}",
        srv.port);
    write_file_raw(adc_path, adc_json, strlen(adc_json));
    setenv("GOOGLE_APPLICATION_CREDENTIALS", adc_path, 1);

    pm_message_t r2 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_STOP, "vertex adc stop");
    PM_ASSERT(strcmp(r2.text, "Vertex ADC ok") == 0, "vertex adc text");
    PM_ASSERT(strcmp(srv.req_paths[1], "/token") == 0, "vertex adc token exchange path");
    PM_ASSERT(strstr(srv.req_bodies[1], "grant_type=refresh_token&client_id=cid_1&client_secret=csec_1&refresh_token=rtok_1") != NULL, "vertex adc form body");
    PM_ASSERT(strcasestr(srv.req_headers[2], "Authorization: Bearer ya29.vertex_test_token_abc") != NULL, "vertex adc bearer header");
    PM_ASSERT(strcasestr(srv.req_headers[2], "x-goog-user-project: qproj_9") != NULL, "vertex quota project header");
    pm_msg_free(&r2);

    char sa_path[256];
    snprintf(sa_path, sizeof(sa_path), "%s/sa.json", dir);
    const char *sa_json = "{\"type\":\"service_account\",\"client_email\":\"a@b.iam.gserviceaccount.com\"}";
    write_file_raw(sa_path, sa_json, strlen(sa_json));
    setenv("GOOGLE_APPLICATION_CREDENTIALS", sa_path, 1);

    pm_message_t r3 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR, "service_account returns clear error");
    PM_ASSERT(r3.error_message && strstr(r3.error_message, "service account") != NULL, "service account error text");
    pm_msg_free(&r3);
    pm_msg_free(&u);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    unsetenv("GOOGLE_APPLICATION_CREDENTIALS");
    unsetenv("GOOGLE_CLOUD_PROJECT");
    unsetenv("GOOGLE_CLOUD_LOCATION");
    if (prev_agent_dir[0]) setenv("PI_CODING_AGENT_DIR", prev_agent_dir, 1);
    else unsetenv("PI_CODING_AGENT_DIR");
    unlink(adc_path);
    unlink(sa_path);
    rmdir(dir);
    return 0;
}

static void mistral_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body;
    google_test_ctx_t *m = (google_test_ctx_t *)uctx;
    char resp[4096];
    if (idx == 0) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"cmpl_1\",\"choices\":[{\"index\":0,\"delta\":{\"content\":[{\"type\":\"thinking\",\"thinking\":[{\"type\":\"text\",\"text\":\"secret thought\"}]},{\"type\":\"text\",\"text\":\"Checking \"}]},\"finish_reason\":null}]}\n\n"
            "data: {\"id\":\"cmpl_1\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"id\":\"call_long_unnormalized_99\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"\"}}]},\"finish_reason\":null}]}\n\n"
            "data: {\"id\":\"cmpl_1\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"function\":{\"arguments\":\"%s\\\"}\"}}]},\"finish_reason\":\"tool_calls\"}]}\n\n"
            "data: [DONE]\n\n",
            m->file_path);
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 1) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"cmpl_2\",\"choices\":[{\"index\":0,\"delta\":{\"content\":\"Mistral \"},\"finish_reason\":null}]}\n\n"
            "data: {\"id\":\"cmpl_2\",\"choices\":[{\"index\":0,\"delta\":{\"content\":\"verified!\"},\"finish_reason\":\"stop\"}],\"usage\":{\"prompt_tokens\":80,\"completion_tokens\":14,\"total_tokens\":94,\"prompt_tokens_details\":{\"cached_tokens\":20}}}\n\n"
            "data: [DONE]\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 2) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"cmpl_3\",\"choices\":[{\"index\":0,\"delta\":{\"content\":\"jpeg ok\"},\"finish_reason\":\"model_length\"}]}\n\n"
            "data: [DONE]\n\n");
        pm_write_all(cfd, resp, strlen(resp));
    } else if (idx == 3) {
        snprintf(resp, sizeof(resp),
            "HTTP/1.1 401 Unauthorized\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
            "{\"message\":\"invalid mistral api key\"}");
        pm_write_all(cfd, resp, strlen(resp));
    } else {
        const char *hdr =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"cmpl_4\",\"choices\":[{\"index\":0,\"delta\":{\"content\":\"part\"},\"finish_reason\":null}]}\n\n";
        pm_write_all(cfd, hdr, strlen(hdr));
        for (int w = 0; w < 50 && atomic_load(&m->hold_abort); w++) usleep(20000);
    }
}

static int test_mistral_loopback(void) {
    char dir[] = "/tmp/pm-test-mis-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp mistral");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/m.txt", dir);
    write_file_raw(fpath, "MISTRAL_ASM_CONTENT\n", 20);

    char jpg_path[256];
    snprintf(jpg_path, sizeof(jpg_path), "%s/tiny.jpg", dir);
    const unsigned char jpg_bytes[12] = { 0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01 };
    write_file_raw(jpg_path, jpg_bytes, sizeof(jpg_bytes));

    google_test_ctx_t mctx;
    memset(&mctx, 0, sizeof(mctx));
    snprintf(mctx.file_path, sizeof(mctx.file_path), "%s", fpath);
    atomic_store(&mctx.hold_abort, true);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 5, mistral_respond, &mctx) == 0, "start mistral srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    setenv("PM_TEST_MIS_KEY", "test_mistral_key_555", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_MISTRAL;
    pcfg.base_url = url;
    pcfg.model = "devstral-medium-latest";
    pcfg.api_key_env = "PM_TEST_MIS_KEY";
    pcfg.system_prompt = "Mistral sys prompt";
    pcfg.max_tokens = 512;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_mistral_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read m.txt") == 0, "mistral 2-turn prompt");
    PM_ASSERT(ag.error_message == NULL, "no error on mistral 2-turn");
    PM_ASSERT(ag.msg_count >= 4, "mistral 4 messages");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(strcmp(fin->text, "Mistral verified!") == 0, "mistral final text");
    PM_ASSERT(strstr(ag.messages[1].text, "secret thought") == NULL, "mistral thinking chunk skipped");
    PM_ASSERT(fin->usage.input == 60 && fin->usage.output == 14 && fin->usage.cache_read == 20 && fin->usage.total_tokens == 94, "mistral usage");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/chat/completions") == 0, "mistral endpoint path");
    PM_ASSERT(strcasestr(srv.req_headers[0], "Authorization: Bearer test_mistral_key_555") != NULL, "mistral bearer header");
    PM_ASSERT(strcasestr(srv.req_headers[0], "Accept: text/event-stream") != NULL, "mistral accept sse header");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"strict\":false") != NULL, "mistral tools strict:false");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"prefix\":false") != NULL, "mistral assistant prefix:false");
    PM_ASSERT(strstr(srv.req_bodies[1], "MISTRAL_ASM_CONTENT") != NULL, "mistral tool result content sent");

    const char *asst_id = strstr(srv.req_bodies[1], "\"tool_calls\":[{\"id\":\"");
    const char *tool_id = strstr(srv.req_bodies[1], "\"tool_call_id\":\"");
    PM_ASSERT(asst_id != NULL && tool_id != NULL, "normalized tool call ids present");
    asst_id += 21;
    tool_id += 16;
    PM_ASSERT(asst_id[9] == '"' && tool_id[9] == '"', "mistral normalized tool call id is 9 chars");
    PM_ASSERT(memcmp(asst_id, tool_id, 9) == 0, "assistant and tool_result normalized IDs match");

    setenv("PI_IMAGE_PATH", jpg_path, 1);
    pm_message_t u = pm_msg_user("describe jpeg");
    pm_message_t r_img = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(r_img.stop_reason == PM_STOP_LENGTH, "model_length mapped to PM_STOP_LENGTH");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"image_url\":\"data:image/jpeg;base64,/9j/4AAQSkZJRgAB\"") != NULL, "mistral flat image_url jpeg base64");
    pm_msg_free(&r_img);

    pm_message_t r_err = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_err.stop_reason == PM_STOP_ERROR, "mistral 401 -> error");
    PM_ASSERT(r_err.error_message && strstr(r_err.error_message, "401") != NULL, "mistral 401 msg");
    pm_msg_free(&r_err);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t r_ab = pm_mistral_stream(&u, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    atomic_store(&mctx.hold_abort, false);
    PM_ASSERT(r_ab.stop_reason == PM_STOP_ABORTED, "mistral mid-stream abort");
    pm_msg_free(&r_ab);
    pm_msg_free(&u);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_MIS_KEY");
    unlink(fpath);
    unlink(jpg_path);
    rmdir(dir);
    return 0;
}

static void put_be32(unsigned char *p, uint32_t v) {
    p[0] = (unsigned char)((v >> 24) & 0xFF);
    p[1] = (unsigned char)((v >> 16) & 0xFF);
    p[2] = (unsigned char)((v >> 8) & 0xFF);
    p[3] = (unsigned char)(v & 0xFF);
}

static size_t build_eventstream_frame(unsigned char *out, const char *msg_type,
                                      const char *ev_hdr_name, const char *ev_hdr_val,
                                      const char *payload_json) {
    unsigned char hdrs[256];
    size_t hlen = 0;
    size_t n1 = strlen(":message-type");
    size_t v1 = strlen(msg_type);
    hdrs[hlen++] = (unsigned char)n1;
    memcpy(hdrs + hlen, ":message-type", n1); hlen += n1;
    hdrs[hlen++] = 7;
    hdrs[hlen++] = (unsigned char)((v1 >> 8) & 0xFF);
    hdrs[hlen++] = (unsigned char)(v1 & 0xFF);
    memcpy(hdrs + hlen, msg_type, v1); hlen += v1;

    size_t n2 = strlen(ev_hdr_name);
    size_t v2 = strlen(ev_hdr_val);
    hdrs[hlen++] = (unsigned char)n2;
    memcpy(hdrs + hlen, ev_hdr_name, n2); hlen += n2;
    hdrs[hlen++] = 7;
    hdrs[hlen++] = (unsigned char)((v2 >> 8) & 0xFF);
    hdrs[hlen++] = (unsigned char)(v2 & 0xFF);
    memcpy(hdrs + hlen, ev_hdr_val, v2); hlen += v2;

    size_t plen = strlen(payload_json);
    uint32_t total = (uint32_t)(12 + hlen + plen + 4);
    put_be32(out + 0, total);
    put_be32(out + 4, (uint32_t)hlen);
    uint32_t pcrc = (uint32_t)crc32(0L, out, 8);
    put_be32(out + 8, pcrc);
    memcpy(out + 12, hdrs, hlen);
    memcpy(out + 12 + hlen, payload_json, plen);
    uint32_t mcrc = (uint32_t)crc32(0L, out, total - 4);
    put_be32(out + total - 4, mcrc);
    return total;
}

#ifndef __APPLE__
static void pm_test_sha256(const void *data, size_t len, unsigned char out[32]) {
    static const uint32_t k[64] = {
        0x428a2f98u,0x71374491u,0xb5c0fbcfu,0xe9b5dba5u,0x3956c25bu,0x59f111f1u,0x923f82a4u,0xab1c5ed5u,
        0xd807aa98u,0x12835b01u,0x243185beu,0x550c7dc3u,0x72be5d74u,0x80deb1feu,0x9bdc06a7u,0xc19bf174u,
        0xe49b69c1u,0xefbe4786u,0x0fc19dc6u,0x240ca1ccu,0x2de92c6fu,0x4a7484aau,0x5cb0a9dcu,0x76f988dau,
        0x983e5152u,0xa831c66du,0xb00327c8u,0xbf597fc7u,0xc6e00bf3u,0xd5a79147u,0x06ca6351u,0x14292967u,
        0x27b70a85u,0x2e1b2138u,0x4d2c6dfcu,0x53380d13u,0x650a7354u,0x766a0abbu,0x81c2c92eu,0x92722c85u,
        0xa2bfe8a1u,0xa81a664bu,0xc24b8b70u,0xc76c51a3u,0xd192e819u,0xd6990624u,0xf40e3585u,0x106aa070u,
        0x19a4c116u,0x1e376c08u,0x2748774cu,0x34b0bcb5u,0x391c0cb3u,0x4ed8aa4au,0x5b9cca4fu,0x682e6ff3u,
        0x748f82eeu,0x78a5636fu,0x84c87814u,0x8cc70208u,0x90befffau,0xa4506cebu,0xbef9a3f7u,0xc67178f2u
    };
    uint32_t h[8] = {
        0x6a09e667u,0xbb67ae85u,0x3c6ef372u,0xa54ff53au,
        0x510e527fu,0x9b05688cu,0x1f83d9abu,0x5be0cd19u
    };
    const uint8_t *p = (const uint8_t *)data;
    size_t total = ((len + 9 + 63) / 64) * 64;
    uint8_t *buf = (uint8_t *)calloc(1, total);
    memcpy(buf, p, len);
    buf[len] = 0x80u;
    uint64_t bits = (uint64_t)len * 8u;
    for (int i = 0; i < 8; i++) buf[total - 1 - i] = (uint8_t)(bits >> (i * 8));
    for (size_t off = 0; off < total; off += 64) {
        uint32_t w[64];
        for (int i = 0; i < 16; i++) {
            size_t j = off + (size_t)i * 4;
            w[i] = ((uint32_t)buf[j] << 24) | ((uint32_t)buf[j + 1] << 16) | ((uint32_t)buf[j + 2] << 8) | buf[j + 3];
        }
        for (int i = 16; i < 64; i++) {
            uint32_t s0 = ((w[i - 15] >> 7) | (w[i - 15] << 25)) ^ ((w[i - 15] >> 18) | (w[i - 15] << 14)) ^ (w[i - 15] >> 3);
            uint32_t s1 = ((w[i - 2] >> 17) | (w[i - 2] << 15)) ^ ((w[i - 2] >> 19) | (w[i - 2] << 13)) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16] + s0 + w[i - 7] + s1;
        }
        uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
        for (int i = 0; i < 64; i++) {
            uint32_t S1 = ((e >> 6) | (e << 26)) ^ ((e >> 11) | (e << 21)) ^ ((e >> 25) | (e << 7));
            uint32_t ch = (e & f) ^ ((~e) & g);
            uint32_t t1 = hh + S1 + ch + k[i] + w[i];
            uint32_t S0 = ((a >> 2) | (a << 30)) ^ ((a >> 13) | (a << 19)) ^ ((a >> 22) | (a << 10));
            uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
            uint32_t t2 = S0 + maj;
            hh = g; g = f; f = e; e = d + t1;
            d = c; c = b; b = a; a = t1 + t2;
        }
        h[0] += a; h[1] += b; h[2] += c; h[3] += d;
        h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
    }
    free(buf);
    for (int i = 0; i < 8; i++) {
        out[i * 4 + 0] = (unsigned char)(h[i] >> 24);
        out[i * 4 + 1] = (unsigned char)(h[i] >> 16);
        out[i * 4 + 2] = (unsigned char)(h[i] >> 8);
        out[i * 4 + 3] = (unsigned char)(h[i]);
    }
}
#endif

static void sha256_hex_ref(const void *data, size_t len, char out[65]) {
    unsigned char d[32];
#ifdef __APPLE__
    CC_SHA256(data, (CC_LONG)len, d);
#else
    pm_test_sha256(data, len, d);
#endif
    static const char hx[] = "0123456789abcdef";
    for (int i = 0; i < 32; i++) {
        out[i * 2] = hx[(d[i] >> 4) & 15];
        out[i * 2 + 1] = hx[d[i] & 15];
    }
    out[64] = '\0';
}

static void hmac_sha256_ref(const void *k, size_t kl, const void *d, size_t dl, unsigned char out[32]) {
#ifdef __APPLE__
    CCHmac(kCCHmacAlgSHA256, k, kl, d, dl, out);
#else
    unsigned char kb[64];
    memset(kb, 0, sizeof(kb));
    if (kl > 64) pm_test_sha256(k, kl, kb);
    else memcpy(kb, k, kl);
    unsigned char *ibuf = (unsigned char *)malloc(64 + dl);
    unsigned char obuf[96];
    for (int i = 0; i < 64; i++) {
        ibuf[i] = kb[i] ^ 0x36u;
        obuf[i] = kb[i] ^ 0x5cu;
    }
    if (dl > 0) memcpy(ibuf + 64, d, dl);
    pm_test_sha256(ibuf, 64 + dl, obuf + 64);
    free(ibuf);
    pm_test_sha256(obuf, 96, out);
#endif
}

static void compute_expected_sigv4(const char *host, const char *canon_uri, const char *body,
                                   const char *amz_date, const char *region,
                                   const char *secret_key, const char *session_tok,
                                   char sig_hex[65]) {
    char phex[65];
    sha256_hex_ref(body, strlen(body), phex);
    char creq[16384];
    if (session_tok && session_tok[0]) {
        snprintf(creq, sizeof(creq),
            "POST\n%s\n\ncontent-type:application/json\nhost:%s\nx-amz-content-sha256:%s\nx-amz-date:%s\nx-amz-security-token:%s\n\ncontent-type;host;x-amz-content-sha256;x-amz-date;x-amz-security-token\n%s",
            canon_uri, host, phex, amz_date, session_tok, phex);
    } else {
        snprintf(creq, sizeof(creq),
            "POST\n%s\n\ncontent-type:application/json\nhost:%s\nx-amz-content-sha256:%s\nx-amz-date:%s\n\ncontent-type;host;x-amz-content-sha256;x-amz-date\n%s",
            canon_uri, host, phex, amz_date, phex);
    }
    char creq_hex[65];
    sha256_hex_ref(creq, strlen(creq), creq_hex);
    char d8[9];
    memcpy(d8, amz_date, 8);
    d8[8] = '\0';
    char sts[512];
    snprintf(sts, sizeof(sts), "AWS4-HMAC-SHA256\n%s\n%s/%s/bedrock/aws4_request\n%s", amz_date, d8, region, creq_hex);
    char k0[256];
    snprintf(k0, sizeof(k0), "AWS4%s", secret_key);
    unsigned char kd[32], kr[32], ks[32], ksig[32], sig[32];
    hmac_sha256_ref(k0, strlen(k0), d8, 8, kd);
    hmac_sha256_ref(kd, 32, region, strlen(region), kr);
    hmac_sha256_ref(kr, 32, "bedrock", 7, ks);
    hmac_sha256_ref(ks, 32, "aws4_request", 12, ksig);
    hmac_sha256_ref(ksig, 32, sts, strlen(sts), sig);
    static const char hx[] = "0123456789abcdef";
    for (int i = 0; i < 32; i++) {
        sig_hex[i * 2] = hx[(sig[i] >> 4) & 15];
        sig_hex[i * 2 + 1] = hx[sig[i] & 15];
    }
    sig_hex[64] = '\0';
}

static void bedrock_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body;
    google_test_ctx_t *b = (google_test_ctx_t *)uctx;
    unsigned char buf[8192];
    size_t pos = 0;
    const char *http_hdr = "HTTP/1.1 200 OK\r\nContent-Type: application/vnd.amazon.eventstream\r\nConnection: close\r\n\r\n";
    if (idx == 0) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStart", "{\"role\":\"assistant\"}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"Reading \"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockStart", "{\"contentBlockIndex\":1,\"start\":{\"toolUse\":{\"toolUseId\":\"tu_b_1\",\"name\":\"read\"}}}");
        char p1[512];
        snprintf(p1, sizeof(p1), "{\"contentBlockIndex\":1,\"delta\":{\"toolUse\":{\"input\":\"{\\\"path\\\":\\\"\"}}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", p1);
        snprintf(p1, sizeof(p1), "{\"contentBlockIndex\":1,\"delta\":{\"toolUse\":{\"input\":\"%s\\\"}\"}}}", b->file_path);
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", p1);
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockStop", "{\"contentBlockIndex\":1}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"tool_use\"}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "metadata", "{\"usage\":{\"inputTokens\":44,\"outputTokens\":11,\"totalTokens\":55}}");
        for (size_t off = 0; off < pos; off += 19) {
            size_t chunk = (pos - off > 19) ? 19 : (pos - off);
            pm_write_all(cfd, buf + off, chunk);
        }
    } else if (idx == 1) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStart", "{\"role\":\"assistant\"}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"Bedrock \"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"verified!\"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"end_turn\"}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "metadata", "{\"usage\":{\"inputTokens\":90,\"outputTokens\":16,\"cacheReadInputTokens\":12,\"cacheWriteInputTokens\":5,\"totalTokens\":123}}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 2) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"profile+img ok\"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"max_tokens\"}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 3) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"bearer ok\"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"end_turn\"}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 4) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "exception", ":exception-type", "throttlingException", "{\"message\":\"Rate exceeded\"}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 5) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"bad crc\"}}");
        buf[pos - 1] ^= 0xFF;
        pm_write_all(cfd, buf, pos);
    } else if (idx == 6) {
        const char *err = "HTTP/1.1 403 Forbidden\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n{\"message\":\"InvalidSignatureException\"}";
        pm_write_all(cfd, err, strlen(err));
    } else {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"part\"}}");
        pm_write_all(cfd, buf, pos);
        for (int w = 0; w < 50 && atomic_load(&b->hold_abort); w++) usleep(20000);
    }
}

static int extract_hdr_val(const char *headers, const char *name, char *out, size_t cap) {
    const char *p = strcasestr(headers, name);
    if (!p) return 0;
    p += strlen(name);
    while (*p == ' ' || *p == '\t') p++;
    const char *e = strstr(p, "\r\n");
    size_t len = e ? (size_t)(e - p) : strlen(p);
    if (len >= cap) len = cap - 1;
    memcpy(out, p, len);
    out[len] = '\0';
    return 1;
}

static int test_bedrock_sigv4_and_eventstream(void) {
    char dir[] = "/tmp/pm-test-bdr-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp bedrock");
    char prev_agent_dir[256] = {0};
    const char *old_ad = getenv("PI_CODING_AGENT_DIR");
    if (old_ad) snprintf(prev_agent_dir, sizeof(prev_agent_dir), "%s", old_ad);
    setenv("PI_CODING_AGENT_DIR", dir, 1);

    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/b.txt", dir);
    write_file_raw(fpath, "BEDROCK_SIGV4_ASM_OK\n", 21);

    char png_path[256];
    snprintf(png_path, sizeof(png_path), "%s/tiny.png", dir);
    const unsigned char png_bytes[16] = {
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52
    };
    write_file_raw(png_path, png_bytes, sizeof(png_bytes));

    google_test_ctx_t bctx;
    memset(&bctx, 0, sizeof(bctx));
    snprintf(bctx.file_path, sizeof(bctx.file_path), "%s", fpath);
    atomic_store(&bctx.hold_abort, true);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 8, bedrock_respond, &bctx) == 0, "start bedrock srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    unsetenv("AWS_BEARER_TOKEN_BEDROCK");
    unsetenv("AWS_PROFILE");
    unsetenv("AWS_BEDROCK_SKIP_AUTH");
    setenv("AWS_REGION", "us-west-2", 1);
    setenv("AWS_ACCESS_KEY_ID", "AKIAIOSFODNN7EXAMPLE", 1);
    setenv("AWS_SECRET_ACCESS_KEY", "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY", 1);
    setenv("AWS_SESSION_TOKEN", "FwoGZXIvYXdzTESTSESSION", 1);

    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_BEDROCK;
    pcfg.base_url = url;
    pcfg.model = "arn:aws:bedrock:eu-central-1:123456789012:inference-profile/us.anthropic.claude-opus-4-6-v1";
    pcfg.provider_name = "amazon-bedrock";
    pcfg.system_prompt = "Bedrock sys prompt";
    pcfg.max_tokens = 512;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_bedrock_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read b.txt") == 0, "bedrock 2-turn prompt");
    PM_ASSERT(ag.error_message == NULL, "no error on bedrock 2-turn");
    PM_ASSERT(ag.msg_count >= 4, "bedrock 4 messages");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(strcmp(fin->text, "Bedrock verified!") == 0, "bedrock final text");
    PM_ASSERT(fin->usage.input == 90 && fin->usage.output == 16 && fin->usage.cache_read == 12 &&
              fin->usage.cache_write == 5 && fin->usage.total_tokens == 123, "bedrock usage");
    PM_ASSERT(strcmp(srv.req_paths[0],
        "/model/arn%3Aaws%3Abedrock%3Aeu-central-1%3A123456789012%3Ainference-profile%2Fus.anthropic.claude-opus-4-6-v1/converse-stream") == 0,
        "bedrock percent-encoded ARN model path");

    char amz_date[64] = {0}, auth_hdr[512] = {0}, host_str[64] = {0};
    PM_ASSERT(extract_hdr_val(srv.req_headers[0], "X-Amz-Date:", amz_date, sizeof(amz_date)), "X-Amz-Date present");
    PM_ASSERT(extract_hdr_val(srv.req_headers[0], "Authorization:", auth_hdr, sizeof(auth_hdr)), "Authorization present");
    PM_ASSERT(strstr(auth_hdr, "/eu-central-1/bedrock/aws4_request") != NULL, "ARN region overrides AWS_REGION in SigV4 scope");
    PM_ASSERT(strcasestr(srv.req_headers[0], "X-Amz-Security-Token: FwoGZXIvYXdzTESTSESSION") != NULL, "session token header sent");

    snprintf(host_str, sizeof(host_str), "127.0.0.1:%d", srv.port);
    char expected_sig[65];
    compute_expected_sigv4(
        host_str,
        "/model/arn%253Aaws%253Abedrock%253Aeu-central-1%253A123456789012%253Ainference-profile%252Fus.anthropic.claude-opus-4-6-v1/converse-stream",
        srv.req_bodies[0],
        amz_date,
        "eu-central-1",
        "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
        "FwoGZXIvYXdzTESTSESSION",
        expected_sig);
    char sig_needle[128];
    snprintf(sig_needle, sizeof(sig_needle), "Signature=%s", expected_sig);
    PM_ASSERT(strstr(auth_hdr, sig_needle) != NULL, "SigV4 cryptographic signature matches reference HMAC-SHA256");

    PM_ASSERT(strstr(srv.req_bodies[0], "\"toolConfig\":{\"tools\":[") != NULL, "bedrock toolConfig sent");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"toolUse\":{\"toolUseId\":\"tu_b_1\"") != NULL, "bedrock toolUse replayed");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"toolResult\":{\"toolUseId\":\"tu_b_1\"") != NULL, "bedrock toolResult sent");
    PM_ASSERT(strstr(srv.req_bodies[1], "BEDROCK_SIGV4_ASM_OK") != NULL, "bedrock tool output sent");

    char creds_path[256], cfg_path[256];
    snprintf(creds_path, sizeof(creds_path), "%s/aws_creds", dir);
    snprintf(cfg_path, sizeof(cfg_path), "%s/aws_cfg", dir);
    const char *creds_ini = "[work]\naws_access_key_id = AKIAWORKPROFILEKEY\naws_secret_access_key = WORKPROFILESECRETKEY123\n";
    const char *cfg_ini = "[profile work]\nregion = ap-northeast-1\n";
    write_file_raw(creds_path, creds_ini, strlen(creds_ini));
    write_file_raw(cfg_path, cfg_ini, strlen(cfg_ini));
    unsetenv("AWS_REGION");
    unsetenv("AWS_ACCESS_KEY_ID");
    unsetenv("AWS_SECRET_ACCESS_KEY");
    unsetenv("AWS_SESSION_TOKEN");
    setenv("AWS_SHARED_CREDENTIALS_FILE", creds_path, 1);
    setenv("AWS_CONFIG_FILE", cfg_path, 1);
    setenv("AWS_PROFILE", "work", 1);

    pcfg.model = "us.anthropic.claude-opus-4-6-v1";
    setenv("PI_IMAGE_PATH", png_path, 1);
    pm_message_t u = pm_msg_user("describe image");
    pm_message_t r_prof = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    unsetenv("PI_IMAGE_PATH");
    PM_ASSERT(r_prof.stop_reason == PM_STOP_LENGTH, "max_tokens -> PM_STOP_LENGTH");
    PM_ASSERT(strcmp(r_prof.text, "profile+img ok") == 0, "profile text");
    PM_ASSERT(strstr(srv.req_bodies[2], "\"image\":{\"format\":\"png\",\"source\":{\"bytes\":\"iVBORw0KGgoAAAAN") != NULL, "bedrock PNG image.source.bytes");
    PM_ASSERT(extract_hdr_val(srv.req_headers[2], "X-Amz-Date:", amz_date, sizeof(amz_date)), "profile X-Amz-Date");
    PM_ASSERT(extract_hdr_val(srv.req_headers[2], "Authorization:", auth_hdr, sizeof(auth_hdr)), "profile Authorization");
    PM_ASSERT(strstr(auth_hdr, "Credential=AKIAWORKPROFILEKEY/") != NULL && strstr(auth_hdr, "/ap-northeast-1/bedrock/aws4_request") != NULL, "AWS_PROFILE credentials + config region used");
    compute_expected_sigv4(host_str, "/model/us.anthropic.claude-opus-4-6-v1/converse-stream", srv.req_bodies[2],
                           amz_date, "ap-northeast-1", "WORKPROFILESECRETKEY123", NULL, expected_sig);
    snprintf(sig_needle, sizeof(sig_needle), "Signature=%s", expected_sig);
    PM_ASSERT(strstr(auth_hdr, sig_needle) != NULL, "profile SigV4 signature matches reference");
    pm_msg_free(&r_prof);

    unsetenv("AWS_PROFILE");
    setenv("AWS_BEARER_TOKEN_BEDROCK", "bedrock_bearer_tok_888", 1);
    pm_message_t r_br = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_br.stop_reason == PM_STOP_STOP, "bearer stop");
    PM_ASSERT(strcmp(r_br.text, "bearer ok") == 0, "bearer text");
    PM_ASSERT(strcasestr(srv.req_headers[3], "Authorization: Bearer bedrock_bearer_tok_888") != NULL, "bedrock bearer header");
    pm_msg_free(&r_br);

    pm_message_t r_ex = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_ex.stop_reason == PM_STOP_ERROR, "eventstream exception -> error");
    PM_ASSERT(r_ex.error_message && strstr(r_ex.error_message, "throttlingException") != NULL &&
              strstr(r_ex.error_message, "Rate exceeded") != NULL, "exception details");
    pm_msg_free(&r_ex);

    pm_message_t r_crc = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_crc.stop_reason == PM_STOP_ERROR, "bad CRC -> error");
    PM_ASSERT(r_crc.error_message && strstr(r_crc.error_message, "CRC") != NULL, "CRC error text");
    pm_msg_free(&r_crc);

    pm_message_t r_403 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_403.stop_reason == PM_STOP_ERROR, "bedrock 403 -> error");
    PM_ASSERT(r_403.error_message && strstr(r_403.error_message, "403") != NULL &&
              strstr(r_403.error_message, "InvalidSignatureException") != NULL, "403 JSON error extracted");
    pm_msg_free(&r_403);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t r_ab = pm_bedrock_stream(&u, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    atomic_store(&bctx.hold_abort, false);
    PM_ASSERT(r_ab.stop_reason == PM_STOP_ABORTED, "bedrock mid-stream abort");
    pm_msg_free(&r_ab);

    unsetenv("AWS_BEARER_TOKEN_BEDROCK");
    setenv("AWS_SHARED_CREDENTIALS_FILE", "/tmp/pm-nonexistent-aws-creds-99999", 1);
    pm_message_t r_noc = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_noc.stop_reason == PM_STOP_ERROR, "missing bedrock creds -> error");
    PM_ASSERT(r_noc.error_message && strstr(r_noc.error_message, "Amazon Bedrock credentials") != NULL, "missing bedrock creds text");
    pm_msg_free(&r_noc);
    pm_msg_free(&u);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("AWS_BEARER_TOKEN_BEDROCK");
    unsetenv("AWS_SHARED_CREDENTIALS_FILE");
    unsetenv("AWS_CONFIG_FILE");
    if (prev_agent_dir[0]) setenv("PI_CODING_AGENT_DIR", prev_agent_dir, 1);
    else unsetenv("PI_CODING_AGENT_DIR");
    unlink(fpath);
    unlink(png_path);
    unlink(creds_path);
    unlink(cfg_path);
    rmdir(dir);
    return 0;
}

static void review_google_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body; (void)uctx;
    if (idx == 0) {
        pm_buf_t b;
        pm_buf_init(&b, 32768);
        pm_buf_append_cstr(&b,
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"functionCall\":{\"id\":\"fc_big_edit\",\"name\":\"edit\",\"args\":{\"path\":\"a.txt\",\"edits\":[");
        for (int i = 0; i < 30; i++) {
            if (i) pm_buf_append_char(&b, ',');
            pm_buf_append_cstr(&b, "{\"oldText\":\"");
            for (int l = 0; l < 20; l++) pm_buf_append_cstr(&b, "line_old_content_here\\n");
            pm_buf_append_cstr(&b, "\",\"newText\":\"");
            for (int l = 0; l < 20; l++) pm_buf_append_cstr(&b, "line_new_content_here\\n");
            pm_buf_append_cstr(&b, "\"}");
        }
        pm_buf_append_cstr(&b, "]}},\"thoughtSignature\":\"U2lnVGVzdDEyMzQ1Ng==\"}]},\"finishReason\":\"STOP\"}]}\n\n");
        pm_write_all(cfd, b.data, b.len);
        pm_buf_free(&b);
    } else if (idx == 1) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"turn2 ok\"}]},\"finishReason\":\"STOP\"}]}\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 2) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"cut off\"}]}}]}\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 3) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {not valid json\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 4) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n"
            "<html><body>oops</body></html>";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 5) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 6) {
        const char *r =
            "HTTP/1.1 302 Found\r\nLocation: https://elsewhere.example/\r\nConnection: close\r\n\r\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 7) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
            "{\"detail\":\"gateway overloaded\"}";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 8) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"promptFeedback\":{\"blockReason\":\"SAFETY\"}}\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 9) {
        pm_buf_t b;
        pm_buf_init(&b, 8192);
        pm_buf_append_cstr(&b,
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[");
        for (int i = 0; i < 36; i++) {
            char part[128];
            snprintf(part, sizeof(part), "%s{\"functionCall\":{\"id\":\"gc_%d\",\"name\":\"read\",\"args\":{\"n\":%d}}}", i ? "," : "", i, i);
            pm_buf_append_cstr(&b, part);
        }
        pm_buf_append_cstr(&b, "]},\"finishReason\":\"STOP\"}]}\n\n");
        pm_write_all(cfd, b.data, b.len);
        pm_buf_free(&b);
    } else {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"ok\"}]},\"finishReason\":\"STOP\"}]}\n\n";
        pm_write_all(cfd, r, strlen(r));
    }
}

static int test_review_google_vertex_and_json_fixes(void) {
    pm_arena_t ar;
    PM_ASSERT(pm_arena_init(&ar, 256 * 1024) == 0, "init 256k arena");
    pm_buf_t big;
    pm_buf_init(&big, 32768);
    pm_buf_append_cstr(&big, "{\"tools\":[");
    for (int i = 0; i < 40; i++) {
        if (i) pm_buf_append_char(&big, ',');
        pm_buf_append_cstr(&big, "{\"name\":\"t\",\"description\":\"");
        for (int k = 0; k < 20; k++) pm_buf_append_cstr(&big, "0123456789abcdefghij\\n");
        pm_buf_append_cstr(&big, "\"}");
    }
    pm_buf_append_cstr(&big, "]}");
    pm_json_val_t *jv = pm_json_parse(&ar, big.data, big.len, NULL);
    PM_ASSERT(jv != NULL && jv->type == PM_JSON_OBJECT, "finding 4: 40 escaped tool descriptions fit in 256KB arena");
    pm_buf_free(&big);
    pm_arena_destroy(&ar);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 11, review_google_respond, NULL) == 0, "start review google srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    setenv("PM_TEST_RG_KEY", "test_g_key", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1beta", srv.port);

    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_tool_def_t ext_tool;
    memset(&ext_tool, 0, sizeof(ext_tool));
    ext_tool.name = "deploy";
    ext_tool.description = "Deploy app";
    ext_tool.required_fields[0] = "target";
    ext_tool.required_fields[1] = "env";
    ext_tool.required_count = 2;
    pm_tool_registry_add(&reg, ext_tool);

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_GOOGLE;
    pcfg.base_url = url;
    pcfg.model = "gemini-3.1-pro-preview";
    pcfg.api_key_env = "PM_TEST_RG_KEY";
    pcfg.tools = &reg;
    pcfg.max_tokens = 256;

    pm_message_t u = pm_msg_user("edit big");
    pm_message_t r0 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_TOOL_USE && r0.tool_call_count == 1, "finding 3: 30-edit escaped functionCall parsed");
    PM_ASSERT(strcmp(r0.tool_calls[0].id, "fc_big_edit") == 0, "finding 3: edit id ok");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"target\":{\"type\":\"string\"}") != NULL &&
              strstr(srv.req_bodies[0], "\"required\":[\"target\",\"env\"]") != NULL, "finding 20: google extension tool params");

    pm_message_t hist[4];
    hist[0] = pm_msg_user("run");
    hist[1] = pm_msg_assistant("", PM_STOP_TOOL_USE);
    pm_msg_add_tool_call(&hist[1], "fc_big_edit", "edit", "{\"path\":\"a");
    pm_msg_add_tool_call(&hist[1], "call_1|fc_2", "read", "{\"path\":\"b.txt\"}");
    memset(&hist[2], 0, sizeof(hist[2]));
    hist[2].role = PM_ROLE_TOOL_RESULT;
    hist[2].tool_call_id = strdup("call_1|fc_2");
    hist[2].tool_name = strdup("read");
    hist[2].text = strdup("ok");
    hist[2].text_len = 2;
    pm_message_t r1 = pm_google_stream(hist, 3, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_STOP, "turn 2 succeeded");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"thoughtSignature\":\"U2lnVGVzdDEyMzQ1Ng==\"") != NULL, "finding 8: thoughtSignature replayed");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"args\":{},\"id\":\"fc_big_edit\"") != NULL, "finding 10: truncated args replaced with {}");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"id\":\"call_1_fc_2\"") != NULL &&
              strstr(srv.req_bodies[1], "call_1|fc_2") == NULL, "finding 26: foreign tool call id normalized");
    pm_msg_free(&r0);
    pm_msg_free(&r1);
    for (int i = 0; i < 3; i++) pm_msg_free(&hist[i]);

    pm_message_t r2 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_ERROR && r2.error_message &&
              strstr(r2.error_message, "finish reason") != NULL, "finding 5: google cut-off stream -> error");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR && r3.error_message &&
              strstr(r3.error_message, "Invalid JSON") != NULL, "finding 3: unparseable SSE event -> error");
    pm_msg_free(&r3);

    pm_message_t r4 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r4.stop_reason == PM_STOP_ERROR, "finding 7: 200 HTML -> error");
    pm_msg_free(&r4);

    pm_message_t r5 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r5.stop_reason == PM_STOP_ERROR, "finding 7: 200 empty -> error");
    pm_msg_free(&r5);

    pm_message_t r6 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r6.stop_reason == PM_STOP_ERROR && r6.error_message &&
              strstr(r6.error_message, "302") != NULL, "finding 7: 302 redirect -> error");
    pm_msg_free(&r6);

    pm_message_t r7 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r7.stop_reason == PM_STOP_ERROR && r7.error_message &&
              strstr(r7.error_message, "gateway overloaded") != NULL, "finding 7: detail json -> error");
    pm_msg_free(&r7);

    pm_message_t r8 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r8.stop_reason == PM_STOP_ERROR && r8.error_message &&
              strstr(r8.error_message, "SAFETY") != NULL, "finding 7: promptFeedback blockReason -> error");
    pm_msg_free(&r8);

    pm_message_t r9 = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r9.stop_reason == PM_STOP_TOOL_USE && r9.tool_call_count == 36, "finding 16: google 36 tool calls preserved");
    PM_ASSERT(strcmp(r9.tool_calls[35].id, "gc_35") == 0, "finding 16: google 36th call id intact");
    pm_msg_free(&r9);

    char *big_key = (char *)malloc(9001);
    memset(big_key, 'K', 9000);
    big_key[9000] = '\0';
    setenv("PM_TEST_RG_KEY", big_key, 1);
    pm_message_t r_long = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_long.stop_reason == PM_STOP_ERROR, "finding 23: 9000-char google key rejected instead of truncated");
    pm_msg_free(&r_long);
    free(big_key);

    setenv("PM_TEST_RG_KEY", "bad\r\nX-Evil: 1", 1);
    pm_message_t r_crlf = pm_google_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_crlf.stop_reason == PM_STOP_ERROR, "finding 12: CR/LF in google key rejected");
    pm_msg_free(&r_crlf);

    pm_provider_config_t vcfg;
    memset(&vcfg, 0, sizeof(vcfg));
    vcfg.kind = PM_PROV_VERTEX;
    vcfg.provider_name = "google-vertex";
    vcfg.model = "gemini-2.5-pro";
    setenv("GOOGLE_CLOUD_API_KEY", "vtx_k", 1);
    setenv("GOOGLE_CLOUD_PROJECT", "proj/a?b", 1);
    setenv("GOOGLE_CLOUD_LOCATION", "evil.example/", 1);
    pm_message_t r_vloc = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_vloc.stop_reason == PM_STOP_ERROR && r_vloc.error_message &&
              strstr(r_vloc.error_message, "location") != NULL, "finding 11: invalid vertex location rejected");
    pm_msg_free(&r_vloc);

    char vurl[128];
    snprintf(vurl, sizeof(vurl), "http://127.0.0.1:%d", srv.port);
    vcfg.base_url = vurl;
    setenv("GOOGLE_CLOUD_LOCATION", "us-central1", 1);
    pm_message_t r_vproj = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_vproj.stop_reason == PM_STOP_STOP, "finding 11: vertex encoded project request ok");
    PM_ASSERT(strstr(srv.req_paths[10], "/projects/proj%2Fa%3Fb/locations/us-central1/") != NULL, "finding 11: vertex project percent-encoded");
    pm_msg_free(&r_vproj);

    char dir[] = "/tmp/pm-test-v28-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp v28");
    char adc_http[256];
    snprintf(adc_http, sizeof(adc_http), "%s/http_adc.json", dir);
    const char *bad_adc = "{\"type\":\"authorized_user\",\"client_id\":\"c\",\"client_secret\":\"s\",\"refresh_token\":\"r\",\"token_uri\":\"http://evil.example/token\"}";
    write_file_raw(adc_http, bad_adc, strlen(bad_adc));
    unsetenv("GOOGLE_CLOUD_API_KEY");
    setenv("GOOGLE_APPLICATION_CREDENTIALS", adc_http, 1);
    pm_message_t r_v28 = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_v28.stop_reason == PM_STOP_ERROR && r_v28.error_message &&
              strstr(r_v28.error_message, "https") != NULL, "finding 28: http token_uri rejected");
    pm_msg_free(&r_v28);

    const char *bad_adc_userinfo = "{\"type\":\"authorized_user\",\"client_id\":\"c\",\"client_secret\":\"s\",\"refresh_token\":\"r\",\"token_uri\":\"http://127.0.0.1:80@evil.example/token\"}";
    write_file_raw(adc_http, bad_adc_userinfo, strlen(bad_adc_userinfo));
    pm_message_t r_v28u = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_v28u.stop_reason == PM_STOP_ERROR && r_v28u.error_message &&
              strstr(r_v28u.error_message, "https") != NULL, "finding 28: userinfo http token_uri rejected");
    pm_msg_free(&r_v28u);

    const char *lb_adc = "{\"type\":\"authorized_user\",\"client_id\":\"c\",\"client_secret\":\"s\",\"refresh_token\":\"r\",\"token_uri\":\"http://127.0.0.1:9999/token\"}";
    write_file_raw(adc_http, lb_adc, strlen(lb_adc));
    vcfg.base_url = NULL;
    pm_message_t r_v28p = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_v28p.stop_reason == PM_STOP_ERROR && r_v28p.error_message &&
              strstr(r_v28p.error_message, "https") != NULL, "finding 28: loopback http token_uri rejected on https vertex");
    pm_msg_free(&r_v28p);
    vcfg.base_url = vurl;

    char long_proj[200];
    memset(long_proj, 'p', 199);
    long_proj[199] = '\0';
    setenv("GOOGLE_CLOUD_PROJECT", long_proj, 1);
    pm_message_t r_v23 = pm_google_stream(&u, 1, NULL, NULL, NULL, &vcfg);
    PM_ASSERT(r_v23.stop_reason == PM_STOP_ERROR, "finding 23: oversized vertex project rejected");
    pm_msg_free(&r_v23);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_tool_registry_destroy(&reg);
    pm_msg_free(&u);
    unsetenv("PM_TEST_RG_KEY");
    unsetenv("GOOGLE_CLOUD_API_KEY");
    unsetenv("GOOGLE_CLOUD_PROJECT");
    unsetenv("GOOGLE_CLOUD_LOCATION");
    unsetenv("GOOGLE_APPLICATION_CREDENTIALS");
    unlink(adc_http);
    rmdir(dir);
    return 0;
}

static void review_mistral_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body; (void)uctx;
    if (idx == 0) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"m1\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"id\":\"aaaaaaaaa\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"a\\\":1}\"}},{\"id\":\"bbbbbbbbb\",\"type\":\"function\",\"function\":{\"name\":\"ls\",\"arguments\":\"{\\\"b\\\":2}\"}}]},\"finish_reason\":\"tool_calls\"}]}\n\n"
            "data: [DONE]\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 1) {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"m2\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"id\":\"null\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"a\\\":1}\"}}]},\"finish_reason\":null}]}\n\n"
            "data: {\"id\":\"m2\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":1,\"id\":\"null\",\"type\":\"function\",\"function\":{\"name\":\"ls\",\"arguments\":\"{\\\"b\\\":2}\"}}]},\"finish_reason\":\"tool_calls\"}]}\n\n"
            "data: [DONE]\n\n";
        pm_write_all(cfd, r, strlen(r));
    } else if (idx == 2) {
        pm_buf_t b;
        pm_buf_init(&b, 8192);
        pm_buf_append_cstr(&b, "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n");
        for (int i = 0; i < 36; i++) {
            char line[256];
            snprintf(line, sizeof(line),
                "data: {\"id\":\"m3\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":%d,\"id\":\"mcall%04d\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"n\\\":%d}\"}}]},\"finish_reason\":%s}]}\n\n",
                i, i, i, (i == 35) ? "\"tool_calls\"" : "null");
            pm_buf_append_cstr(&b, line);
        }
        pm_buf_append_cstr(&b, "data: [DONE]\n\n");
        pm_write_all(cfd, b.data, b.len);
        pm_buf_free(&b);
    } else {
        const char *r =
            "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
            "data: {\"id\":\"m4\",\"choices\":[{\"index\":0,\"delta\":{\"content\":\"truncated\"},\"finish_reason\":null}]}\n\n";
        pm_write_all(cfd, r, strlen(r));
    }
}

static int test_review_mistral_fixes(void) {
    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 4, review_mistral_respond, NULL) == 0, "start review mistral srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    setenv("PM_TEST_RM_KEY", "test_m_key", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);

    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_tool_def_t ext_tool;
    memset(&ext_tool, 0, sizeof(ext_tool));
    ext_tool.name = "deploy";
    ext_tool.description = "Deploy";
    ext_tool.required_fields[0] = "target";
    ext_tool.required_count = 1;
    pm_tool_registry_add(&reg, ext_tool);

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_MISTRAL;
    pcfg.base_url = url;
    pcfg.model = "devstral-medium-latest";
    pcfg.api_key_env = "PM_TEST_RM_KEY";
    pcfg.tools = &reg;
    pcfg.max_tokens = 256;

    pm_message_t u = pm_msg_user("test mistral");
    pm_message_t r0 = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_TOOL_USE && r0.tool_call_count == 2, "finding 17a: 2 calls without index stay separate");
    PM_ASSERT(strcmp(r0.tool_calls[0].id, "aaaaaaaaa") == 0 && strcmp(r0.tool_calls[0].args_json, "{\"a\":1}") == 0, "finding 17a: call 0 intact");
    PM_ASSERT(strcmp(r0.tool_calls[1].id, "bbbbbbbbb") == 0 && strcmp(r0.tool_calls[1].args_json, "{\"b\":2}") == 0, "finding 17a: call 1 intact");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"target\":{\"type\":\"string\"}") != NULL, "finding 20: mistral extension tool params");
    pm_msg_free(&r0);

    pm_message_t r1 = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_TOOL_USE && r1.tool_call_count == 2, "finding 17b: 2 null-id indexed calls in separate chunks");
    PM_ASSERT(strcmp(r1.tool_calls[0].id, r1.tool_calls[1].id) != 0, "finding 17b: null-id calls get distinct ids from index");
    pm_msg_free(&r1);

    pm_message_t r2 = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_TOOL_USE && r2.tool_call_count == 36, "finding 16: mistral 36 tool calls preserved");
    PM_ASSERT(strcmp(r2.tool_calls[35].id, "mcall0035") == 0 && strcmp(r2.tool_calls[35].args_json, "{\"n\":35}") == 0, "finding 16: mistral 36th call intact");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_mistral_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR, "finding 5: mistral cut-off stream -> error");
    pm_msg_free(&r3);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_tool_registry_destroy(&reg);
    pm_msg_free(&u);
    unsetenv("PM_TEST_RM_KEY");
    return 0;
}

static size_t build_damaged_fixed_hdr_frame(unsigned char *out) {
    unsigned char hdrs[16];
    size_t hlen = 0;
    hdrs[hlen++] = 1;
    hdrs[hlen++] = 'x';
    hdrs[hlen++] = 5;
    hdrs[hlen++] = 0;
    hdrs[hlen++] = 0;
    const char *payload = "{}";
    size_t plen = 2;
    uint32_t total = (uint32_t)(12 + hlen + plen + 4);
    put_be32(out + 0, total);
    put_be32(out + 4, (uint32_t)hlen);
    uint32_t pcrc = (uint32_t)crc32(0L, out, 8);
    put_be32(out + 8, pcrc);
    memcpy(out + 12, hdrs, hlen);
    memcpy(out + 12 + hlen, payload, plen);
    uint32_t mcrc = (uint32_t)crc32(0L, out, total - 4);
    put_be32(out + total - 4, mcrc);
    return total;
}

static void review_bedrock_respond(int idx, const char *path, const char *headers, const char *body, int cfd, void *uctx) {
    (void)path; (void)headers; (void)body; (void)uctx;
    unsigned char buf[16384];
    size_t pos = 0;
    const char *http_hdr = "HTTP/1.1 200 OK\r\nContent-Type: application/vnd.amazon.eventstream\r\nConnection: close\r\n\r\n";
    if (idx == 0 || idx == 1 || idx == 2) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"ok\"}}");
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"end_turn\"}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 3) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "error", ":error-code", "InternalFailure", "");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 4) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "exception", ":exception-type", "throttlingException", "");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 5) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", "{\"contentBlockIndex\":0,\"delta\":{\"text\":\"no stop\"}}");
        pm_write_all(cfd, buf, pos);
    } else if (idx == 6) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"end_turn\"}");
        unsigned char extra[128];
        size_t elen = build_eventstream_frame(extra, "event", ":event-type", "metadata", "{\"usage\":{\"inputTokens\":1}}");
        memcpy(buf + pos, extra, elen / 2);
        pos += elen / 2;
        pm_write_all(cfd, buf, pos);
    } else if (idx == 7) {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        pos += build_damaged_fixed_hdr_frame(buf + pos);
        pm_write_all(cfd, buf, pos);
    } else {
        pm_write_all(cfd, http_hdr, strlen(http_hdr));
        for (int i = 0; i < 36; i++) {
            char s1[128], s2[128];
            snprintf(s1, sizeof(s1), "{\"contentBlockIndex\":%d,\"start\":{\"toolUse\":{\"toolUseId\":\"bt_%d\",\"name\":\"read\"}}}", i, i);
            snprintf(s2, sizeof(s2), "{\"contentBlockIndex\":%d,\"delta\":{\"toolUse\":{\"input\":\"{\\\"n\\\":%d}\"}}}", i, i);
            pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockStart", s1);
            pos += build_eventstream_frame(buf + pos, "event", ":event-type", "contentBlockDelta", s2);
        }
        pos += build_eventstream_frame(buf + pos, "event", ":event-type", "messageStop", "{\"stopReason\":\"tool_use\"}");
        pm_write_all(cfd, buf, pos);
    }
}

static int test_review_bedrock_fixes(void) {
    char reg_out[128];
    PM_ASSERT(pm_bedrock_parse_std_host("https://vpce-0abc.bedrock-runtime.eu-west-1.vpce.amazonaws.com", reg_out) == 0,
              "finding 18: VPC endpoint is not treated as standard public host");
    PM_ASSERT(pm_bedrock_parse_std_host("https://bedrock-runtime-fips.us-west-2.amazonaws.com", reg_out) == 1 &&
              strcmp(reg_out, "us-west-2") == 0, "finding 18: FIPS host region extracted");
    PM_ASSERT(pm_bedrock_parse_std_host("https://bedrock-runtime.cn-north-1.amazonaws.com.cn", reg_out) == 1 &&
              strcmp(reg_out, "cn-north-1") == 0, "finding 18: .cn host region extracted");

    char dir[] = "/tmp/pm-test-rbdr-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp rbdr");
    char prev_ad[256] = {0};
    const char *old_ad = getenv("PI_CODING_AGENT_DIR");
    if (old_ad) snprintf(prev_ad, sizeof(prev_ad), "%s", old_ad);
    setenv("PI_CODING_AGENT_DIR", dir, 1);

    cloud_srv_t srv;
    PM_ASSERT(start_cloud_srv(&srv, 9, review_bedrock_respond, NULL) == 0, "start review bedrock srv");
    pthread_t th;
    pthread_create(&th, NULL, cloud_srv_thread, &srv);

    char tok1500[1501];
    memset(tok1500, 'T', 1500);
    tok1500[1500] = '\0';

    unsetenv("AWS_BEARER_TOKEN_BEDROCK");
    unsetenv("AWS_PROFILE");
    unsetenv("AWS_BEDROCK_SKIP_AUTH");
    setenv("AWS_REGION", "us-east-1", 1);
    setenv("AWS_ACCESS_KEY_ID", "AKIAENVTEST123", 1);
    setenv("AWS_SECRET_ACCESS_KEY", "SECRETENVTEST123", 1);
    setenv("AWS_SESSION_TOKEN", tok1500, 1);

    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_tool_def_t ext_tool;
    memset(&ext_tool, 0, sizeof(ext_tool));
    ext_tool.name = "deploy";
    ext_tool.description = "Deploy";
    ext_tool.required_fields[0] = "target";
    ext_tool.required_count = 1;
    pm_tool_registry_add(&reg, ext_tool);

    char url[256];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/bedrock-runtime.eu-west-1.amazonaws.com", srv.port);
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_BEDROCK;
    pcfg.base_url = url;
    pcfg.model = "us.anthropic.claude-opus-4-6-v1";
    pcfg.provider_name = "amazon-bedrock";
    pcfg.tools = &reg;
    pcfg.max_tokens = 256;

    pm_message_t msgs[4];
    msgs[0] = pm_msg_user("   ");
    msgs[1] = pm_msg_assistant("\n\t ", PM_STOP_STOP);
    msgs[2] = pm_msg_assistant("\n", PM_STOP_TOOL_USE);
    pm_msg_add_tool_call(&msgs[2], "tu_cut", "read", "{\"path\":\"a");
    memset(&msgs[3], 0, sizeof(msgs[3]));
    msgs[3].role = PM_ROLE_TOOL_RESULT;
    msgs[3].tool_call_id = strdup("tu_cut");
    msgs[3].tool_name = strdup("read");
    msgs[3].text = strdup(" \r\n");
    msgs[3].text_len = 3;

    pm_message_t r0 = pm_bedrock_stream(msgs, 4, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r0.stop_reason == PM_STOP_STOP, "finding 1/10/18/19/20: bedrock env 1500-char token ok");
    char amz_date[64] = {0}, auth_hdr[512] = {0}, host_str[64] = {0}, expected_sig[65], sig_needle[128];
    PM_ASSERT(strstr(srv.req_headers[0], tok1500) != NULL, "finding 1: full 1500-char env session token sent");
    PM_ASSERT(extract_hdr_val(srv.req_headers[0], "X-Amz-Date:", amz_date, sizeof(amz_date)), "date hdr");
    PM_ASSERT(extract_hdr_val(srv.req_headers[0], "Authorization:", auth_hdr, sizeof(auth_hdr)), "auth hdr");
    snprintf(host_str, sizeof(host_str), "127.0.0.1:%d", srv.port);
    compute_expected_sigv4(host_str, "/bedrock-runtime.eu-west-1.amazonaws.com/model/us.anthropic.claude-opus-4-6-v1/converse-stream",
                           srv.req_bodies[0], amz_date, "us-east-1", "SECRETENVTEST123", tok1500, expected_sig);
    snprintf(sig_needle, sizeof(sig_needle), "Signature=%s", expected_sig);
    PM_ASSERT(strstr(auth_hdr, sig_needle) != NULL, "finding 1: 1500-char env token SigV4 verified");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"text\":\"<empty>\"") != NULL, "finding 19: blank user/toolResult text -> <empty>");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"text\":\"\\n\"") == NULL &&
              strstr(srv.req_bodies[0], "\"text\":\"\\n\\t \"") == NULL, "finding 19: blank assistant text omitted");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"input\":{}") != NULL, "finding 10: truncated toolUse input replaced with {}");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"target\":{\"type\":\"string\"}") != NULL, "finding 20: bedrock extension tool params");
    pm_msg_free(&r0);
    for (int i = 0; i < 4; i++) pm_msg_free(&msgs[i]);

    char creds_path[256];
    snprintf(creds_path, sizeof(creds_path), "%s/creds_long", dir);
    char ini_buf[2048];
    snprintf(ini_buf, sizeof(ini_buf),
        "[longprof]\naws_access_key_id = AKIAPROFLONG\naws_secret_access_key = SECRETPROFLONG\naws_session_token = %s\n",
        tok1500);
    write_file_raw(creds_path, ini_buf, strlen(ini_buf));
    unsetenv("AWS_ACCESS_KEY_ID");
    unsetenv("AWS_SECRET_ACCESS_KEY");
    unsetenv("AWS_SESSION_TOKEN");
    setenv("AWS_SHARED_CREDENTIALS_FILE", creds_path, 1);
    setenv("AWS_PROFILE", "longprof", 1);

    pm_message_t u = pm_msg_user("hello");
    pm_message_t r1 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r1.stop_reason == PM_STOP_STOP, "finding 1: 1500-char profile token ok");
    PM_ASSERT(strstr(srv.req_headers[1], tok1500) != NULL, "finding 1: full 1500-char profile session token sent");
    PM_ASSERT(extract_hdr_val(srv.req_headers[1], "X-Amz-Date:", amz_date, sizeof(amz_date)), "prof date hdr");
    PM_ASSERT(extract_hdr_val(srv.req_headers[1], "Authorization:", auth_hdr, sizeof(auth_hdr)), "prof auth hdr");
    compute_expected_sigv4(host_str, "/bedrock-runtime.eu-west-1.amazonaws.com/model/us.anthropic.claude-opus-4-6-v1/converse-stream",
                           srv.req_bodies[1], amz_date, "us-east-1", "SECRETPROFLONG", tok1500, expected_sig);
    snprintf(sig_needle, sizeof(sig_needle), "Signature=%s", expected_sig);
    PM_ASSERT(strstr(auth_hdr, sig_needle) != NULL, "finding 1: 1500-char profile token SigV4 verified");
    pm_msg_free(&r1);

    unsetenv("AWS_PROFILE");
    setenv("AWS_ACCESS_KEY_ID", "AKIAX", 1);
    setenv("AWS_SECRET_ACCESS_KEY", "SECRETX", 1);
    char *tok9000 = (char *)malloc(9001);
    memset(tok9000, 'S', 9000);
    tok9000[9000] = '\0';
    setenv("AWS_SESSION_TOKEN", tok9000, 1);
    pm_message_t r_tokov = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_tokov.stop_reason == PM_STOP_ERROR, "finding 1: oversized session token rejected");
    pm_msg_free(&r_tokov);
    free(tok9000);
    unsetenv("AWS_SESSION_TOKEN");

    setenv("AWS_REGION", "x.evil.example/", 1);
    pm_message_t r_badreg = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r_badreg.stop_reason == PM_STOP_ERROR && r_badreg.error_message &&
              strstr(r_badreg.error_message, "region") != NULL, "finding 11: invalid AWS_REGION rejected");
    pm_msg_free(&r_badreg);
    setenv("AWS_REGION", "us-east-1", 1);

    pm_message_t r2 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r2.stop_reason == PM_STOP_STOP, "baseline ok");
    pm_msg_free(&r2);

    pm_message_t r3 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r3.stop_reason == PM_STOP_ERROR && r3.error_message &&
              strstr(r3.error_message, "InternalFailure") != NULL, "finding 6: :message-type error caught");
    pm_msg_free(&r3);

    pm_message_t r4 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r4.stop_reason == PM_STOP_ERROR && r4.error_message &&
              strstr(r4.error_message, "throttlingException") != NULL, "finding 6: empty-body exception caught");
    pm_msg_free(&r4);

    pm_message_t r5 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r5.stop_reason == PM_STOP_ERROR, "finding 5: bedrock stream without messageStop -> error");
    pm_msg_free(&r5);

    pm_message_t r6 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r6.stop_reason == PM_STOP_ERROR && r6.error_message &&
              strstr(r6.error_message, "mid-frame") != NULL, "finding 5: bedrock trailing half-frame -> error");
    pm_msg_free(&r6);

    pm_message_t r7 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r7.stop_reason == PM_STOP_ERROR && r7.error_message &&
              strstr(r7.error_message, "CRC") != NULL, "finding 2: truncated fixed-size header -> damaged frame error");
    pm_msg_free(&r7);

    pm_message_t r8 = pm_bedrock_stream(&u, 1, NULL, NULL, NULL, &pcfg);
    PM_ASSERT(r8.stop_reason == PM_STOP_TOOL_USE && r8.tool_call_count == 36, "finding 16: bedrock 36 tool calls preserved");
    PM_ASSERT(strcmp(r8.tool_calls[35].id, "bt_35") == 0 && strcmp(r8.tool_calls[35].args_json, "{\"n\":35}") == 0, "finding 16: bedrock 36th call intact");
    pm_msg_free(&r8);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_tool_registry_destroy(&reg);
    pm_msg_free(&u);
    unsetenv("AWS_REGION");
    unsetenv("AWS_ACCESS_KEY_ID");
    unsetenv("AWS_SECRET_ACCESS_KEY");
    unsetenv("AWS_SHARED_CREDENTIALS_FILE");
    if (prev_ad[0]) setenv("PI_CODING_AGENT_DIR", prev_ad, 1);
    else unsetenv("PI_CODING_AGENT_DIR");
    unlink(creds_path);
    rmdir(dir);
    return 0;
}

int main(void) {
    RUN_TEST(test_google_genai_loopback);
    RUN_TEST(test_google_vertex_loopback);
    RUN_TEST(test_mistral_loopback);
    RUN_TEST(test_bedrock_sigv4_and_eventstream);
    RUN_TEST(test_review_google_vertex_and_json_fixes);
    RUN_TEST(test_review_mistral_fixes);
    RUN_TEST(test_review_bedrock_fixes);
    printf("clouds tests: %d passed, %d failed\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
