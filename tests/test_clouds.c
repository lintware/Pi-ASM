#define _DARWIN_C_SOURCE
#include "pi_metal.h"

#include <arpa/inet.h>
#include <dlfcn.h>
#include <netinet/in.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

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

typedef void CURL;
typedef struct curl_slist curl_slist;
typedef CURL *(*fn_curl_easy_init)(void);
typedef int (*fn_curl_easy_setopt)(CURL *, int, ...);
typedef curl_slist *(*fn_curl_slist_append)(curl_slist *, const char *);
typedef int (*fn_curl_easy_perform)(CURL *);
typedef int (*fn_curl_easy_getinfo)(CURL *, int, ...);
typedef void (*fn_curl_slist_free_all)(curl_slist *);
typedef void (*fn_curl_easy_cleanup)(CURL *);
typedef const char *(*fn_curl_easy_strerror)(int);

static struct {
    int loaded;
    fn_curl_easy_init init;
    fn_curl_easy_setopt setopt;
    fn_curl_slist_append slist_append;
    fn_curl_easy_perform perform;
    fn_curl_easy_getinfo getinfo;
    fn_curl_slist_free_all slist_free;
    fn_curl_easy_cleanup cleanup;
    fn_curl_easy_strerror strerror_fn;
} g_curl;

static int load_curl(void) {
    if (g_curl.loaded == 1) return 1;
    if (g_curl.loaded == -1) return 0;
    void *h = dlopen("/usr/lib/libcurl.4.dylib", RTLD_LAZY);
    if (!h) { g_curl.loaded = -1; return 0; }
    *(void **)&g_curl.init = dlsym(h, "curl_easy_init");
    *(void **)&g_curl.setopt = dlsym(h, "curl_easy_setopt");
    *(void **)&g_curl.slist_append = dlsym(h, "curl_slist_append");
    *(void **)&g_curl.perform = dlsym(h, "curl_easy_perform");
    *(void **)&g_curl.getinfo = dlsym(h, "curl_easy_getinfo");
    *(void **)&g_curl.slist_free = dlsym(h, "curl_slist_free_all");
    *(void **)&g_curl.cleanup = dlsym(h, "curl_easy_cleanup");
    *(void **)&g_curl.strerror_fn = dlsym(h, "curl_easy_strerror");
    if (!g_curl.init || !g_curl.setopt || !g_curl.slist_append ||
        !g_curl.perform || !g_curl.getinfo || !g_curl.slist_free || !g_curl.cleanup) {
        g_curl.loaded = -1;
        return 0;
    }
    g_curl.loaded = 1;
    return 1;
}

typedef struct {
    pm_abort_signal_t *sig;
    int (*on_bytes)(const char *, size_t, void *);
    void *ctx;
} http_cb_ctx_t;

static size_t standin_write_cb(char *ptr, size_t size, size_t nmemb, void *userdata) {
    http_cb_ctx_t *c = (http_cb_ctx_t *)userdata;
    size_t n = size * nmemb;
    if (c->sig && pm_is_aborted(c->sig)) return 0;
    if (c->on_bytes && c->on_bytes(ptr, n, c->ctx) != 0) return 0;
    return n;
}

static int standin_prog_cb(void *clientp, long long dlt, long long dln, long long ult, long long uln) {
    (void)dlt; (void)dln; (void)ult; (void)uln;
    http_cb_ctx_t *c = (http_cb_ctx_t *)clientp;
    return (c->sig && pm_is_aborted(c->sig)) ? 1 : 0;
}

int pm_http_stream(const char *url, const char *const *headers, const char *body, size_t body_len,
                   pm_abort_signal_t *sig, int (*on_bytes)(const char *, size_t, void *), void *ctx,
                   long *status, char *err, size_t err_cap) {
    if (status) *status = 0;
    if (err && err_cap) err[0] = '\0';
    if (!load_curl()) {
        if (err && err_cap) snprintf(err, err_cap, "Failed to load libcurl");
        return -1;
    }
    CURL *eh = g_curl.init();
    if (!eh) {
        if (err && err_cap) snprintf(err, err_cap, "curl_easy_init failed");
        return -1;
    }
    curl_slist *hdrs = NULL;
    if (headers) {
        for (size_t i = 0; headers[i]; i++) {
            hdrs = g_curl.slist_append(hdrs, headers[i]);
        }
    }
    http_cb_ctx_t cb = { sig, on_bytes, ctx };
    g_curl.setopt(eh, 10002, url);
    g_curl.setopt(eh, 10018, "pi-asm/test");
    g_curl.setopt(eh, 52, 0L);
    g_curl.setopt(eh, 64, 1L);
    g_curl.setopt(eh, 81, 2L);
    if (hdrs) g_curl.setopt(eh, 10023, hdrs);
    if (body) {
        g_curl.setopt(eh, 47, 1L);
        g_curl.setopt(eh, 10015, body);
        g_curl.setopt(eh, 60, (long)body_len);
    }
    g_curl.setopt(eh, 20011, standin_write_cb);
    g_curl.setopt(eh, 10001, &cb);
    g_curl.setopt(eh, 43, 0L);
    g_curl.setopt(eh, 20219, standin_prog_cb);
    g_curl.setopt(eh, 10057, &cb);
    g_curl.setopt(eh, 78, 10L);
    g_curl.setopt(eh, 13, 30L);
    g_curl.setopt(eh, 99, 1L);
    int rc = g_curl.perform(eh);
    long code = 0;
    g_curl.getinfo(eh, 2097154, &code);
    if (status) *status = code;
    if (rc != 0 && err && err_cap) {
        const char *msg = g_curl.strerror_fn ? g_curl.strerror_fn(rc) : "curl error";
        snprintf(err, err_cap, "curl error %d: %s", rc, msg);
    }
    g_curl.cleanup(eh);
    if (hdrs) g_curl.slist_free(hdrs);
    return rc;
}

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
    char req_paths[8][512];
    char req_headers[8][4096];
    char req_bodies[8][16384];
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
        if (nr > 0 && idx < 8) {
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
            "data: {\"id\":\"cmpl_1\",\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"id\":\"call_long_unnormalized_99\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}]},\"finish_reason\":\"tool_calls\"}]}\n\n"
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

int main(void) {
    RUN_TEST(test_google_genai_loopback);
    RUN_TEST(test_google_vertex_loopback);
    RUN_TEST(test_mistral_loopback);
    printf("clouds tests: %d passed, %d failed\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
