#include "pi_metal.h"
#include <arpa/inet.h>
#include <CommonCrypto/CommonDigest.h>
#include <dlfcn.h>
#include <netinet/in.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

const char *pm_oauth_test_override(const char *name) {
    return getenv(name);
}

typedef void CURL;
typedef struct curl_slist curl_slist;
typedef CURL *(*fn_curl_init)(void);
typedef int (*fn_curl_setopt)(CURL *, int, ...);
typedef curl_slist *(*fn_curl_slist_append)(curl_slist *, const char *);
typedef int (*fn_curl_perform)(CURL *);
typedef int (*fn_curl_getinfo)(CURL *, int, ...);
typedef void (*fn_curl_slist_free)(curl_slist *);
typedef void (*fn_curl_cleanup)(CURL *);

typedef struct {
    int (*on_bytes)(const char *, size_t, void *);
    void *ctx;
    pm_abort_signal_t *sig;
} stub_http_ctx_t;

static size_t stub_write_cb(char *ptr, size_t size, size_t nmemb, void *userdata) {
    stub_http_ctx_t *h = (stub_http_ctx_t *)userdata;
    size_t n = size * nmemb;
    if (h->sig && pm_is_aborted(h->sig)) return 0;
    if (h->on_bytes && h->on_bytes(ptr, n, h->ctx) != 0) return 0;
    return n;
}

static int stub_prog_cb(void *userdata, int64_t dlt, int64_t dln, int64_t ult, int64_t uln) {
    (void)dlt;
    (void)dln;
    (void)ult;
    (void)uln;
    stub_http_ctx_t *h = (stub_http_ctx_t *)userdata;
    return (h->sig && pm_is_aborted(h->sig)) ? 1 : 0;
}

__attribute__((weak)) int pm_http_stream(
    const char *url,
    const char *const *headers,
    const char *body,
    size_t body_len,
    pm_abort_signal_t *sig,
    int (*on_bytes)(const char *, size_t, void *),
    void *ctx,
    long *status,
    char *err,
    size_t err_cap) {
    static void *lib = NULL;
    static fn_curl_init c_init = NULL;
    static fn_curl_setopt c_setopt = NULL;
    static fn_curl_slist_append c_slist = NULL;
    static fn_curl_perform c_perf = NULL;
    static fn_curl_getinfo c_info = NULL;
    static fn_curl_slist_free c_sfree = NULL;
    static fn_curl_cleanup c_clean = NULL;
    if (!lib) {
        lib = dlopen("/usr/lib/libcurl.4.dylib", RTLD_LAZY);
        if (!lib) return -1;
        *(void **)&c_init = dlsym(lib, "curl_easy_init");
        *(void **)&c_setopt = dlsym(lib, "curl_easy_setopt");
        *(void **)&c_slist = dlsym(lib, "curl_slist_append");
        *(void **)&c_perf = dlsym(lib, "curl_easy_perform");
        *(void **)&c_info = dlsym(lib, "curl_easy_getinfo");
        *(void **)&c_sfree = dlsym(lib, "curl_slist_free_all");
        *(void **)&c_clean = dlsym(lib, "curl_easy_cleanup");
    }
    if (err && err_cap > 0) err[0] = '\0';
    if (status) *status = 0;
    if (!c_init || !url) return -1;
    CURL *c = c_init();
    if (!c) return -1;
    curl_slist *hdrs = NULL;
    if (headers) {
        for (size_t i = 0; headers[i]; i++) {
            hdrs = c_slist(hdrs, headers[i]);
        }
    }
    stub_http_ctx_t h = {on_bytes, ctx, sig};
    c_setopt(c, 10002, url);
    c_setopt(c, 10018, "pi-asm/test");
    if (hdrs) c_setopt(c, 10023, hdrs);
    if (body) {
        c_setopt(c, 47, 1L);
        c_setopt(c, 10015, body);
        c_setopt(c, 60, (long)body_len);
    }
    c_setopt(c, 20011, (void *)stub_write_cb);
    c_setopt(c, 10001, &h);
    c_setopt(c, 43, 0L);
    c_setopt(c, 20219, (void *)stub_prog_cb);
    c_setopt(c, 10057, &h);
    c_setopt(c, 78, 10L);
    c_setopt(c, 13, 15L);
    c_setopt(c, 99, 1L);
    c_setopt(c, 52, 0L);
    int rc = c_perf(c);
    long code = 0;
    c_info(c, 2097154, &code);
    if (status) *status = code;
    c_clean(c);
    if (hdrs) c_sfree(hdrs);
    if (rc != 0) {
        if (err && err_cap > 0) snprintf(err, err_cap, "curl %d", rc);
        return -1;
    }
    return 0;
}

static int g_run = 0;
static int g_fail = 0;

#define OA_ASSERT(cond, msg) do { \
    if (!(cond)) { \
        fprintf(stderr, "  FAIL [%s:%d]: %s\n", __func__, __LINE__, msg); \
        return 1; \
    } \
} while (0)

#define RUN_OA(fn) do { \
    g_run++; \
    if (fn() != 0) { \
        g_fail++; \
        fprintf(stderr, "FAILED: %s\n", #fn); \
    } \
} while (0)

static void b64url_enc_c(const uint8_t *in, size_t n, char *out) {
    static const char T[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    size_t j = 0;
    for (size_t i = 0; i < n; i += 3) {
        uint32_t v = ((uint32_t)in[i]) << 16;
        if (i + 1 < n) v |= ((uint32_t)in[i + 1]) << 8;
        if (i + 2 < n) v |= (uint32_t)in[i + 2];
        out[j++] = T[(v >> 18) & 63];
        out[j++] = T[(v >> 12) & 63];
        if (i + 1 < n) out[j++] = T[(v >> 6) & 63];
        if (i + 2 < n) out[j++] = T[v & 63];
    }
    out[j] = '\0';
}

static void make_codex_jwt(const char *acct_id, size_t pad_len, char *out, size_t cap) {
    const char *hdr = "{\"alg\":\"RS256\",\"typ\":\"JWT\"}";
    char *pay = (char *)malloc(pad_len + 256);
    size_t p = (size_t)snprintf(pay, pad_len + 256,
        "{\"https://api.openai.com/auth\":{\"chatgpt_account_id\":\"%s\"}", acct_id);
    if (pad_len > 0) {
        p += (size_t)snprintf(pay + p, pad_len + 256 - p, ",\"pad\":\"");
        for (size_t i = 0; i < pad_len; i++) pay[p++] = 'a';
        pay[p++] = '"';
    }
    pay[p++] = '}';
    pay[p] = '\0';
    char eh[128];
    char *ep = (char *)malloc((p + 4) * 2);
    b64url_enc_c((const uint8_t *)hdr, strlen(hdr), eh);
    b64url_enc_c((const uint8_t *)pay, p, ep);
    snprintf(out, cap, "%s.%s.sig_part", eh, ep);
    free(ep);
    free(pay);
}

static int parse_query_val(const char *url, const char *key, char *out, size_t cap) {
    const char *q = strchr(url, '?');
    if (!q) q = url;
    else q++;
    size_t klen = strlen(key);
    while (*q) {
        const char *amp = strchr(q, '&');
        size_t slen = amp ? (size_t)(amp - q) : strlen(q);
        if (slen > klen && strncmp(q, key, klen) == 0 && q[klen] == '=') {
            const char *v = q + klen + 1;
            size_t vlen = slen - klen - 1;
            size_t j = 0;
            for (size_t i = 0; i < vlen && j + 1 < cap; i++) {
                if (v[i] == '%' && i + 2 < vlen) {
                    char hex[3] = {v[i + 1], v[i + 2], 0};
                    out[j++] = (char)strtol(hex, NULL, 16);
                    i += 2;
                } else if (v[i] == '+') {
                    out[j++] = ' ';
                } else {
                    out[j++] = v[i];
                }
            }
            out[j] = '\0';
            return 1;
        }
        if (!amp) break;
        q = amp + 1;
    }
    return 0;
}

static int send_http_get_loopback(uint16_t port, const char *path_and_query, char *resp_out, size_t resp_cap) {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    sa.sin_port = htons(port);
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    if (connect(fd, (struct sockaddr *)&sa, sizeof(sa)) != 0) {
        close(fd);
        return -1;
    }
    char req[1024];
    int n = snprintf(req, sizeof(req), "GET %s HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n", path_and_query);
    if (write(fd, req, (size_t)n) < 0) {
        close(fd);
        return -1;
    }
    size_t got = 0;
    while (got + 1 < resp_cap) {
        ssize_t r = read(fd, resp_out + got, resp_cap - 1 - got);
        if (r <= 0) break;
        got += (size_t)r;
    }
    resp_out[got] = '\0';
    close(fd);
    return 0;
}

typedef struct {
    int lfd;
    uint16_t port;
    _Atomic(int) stop;
    pthread_t th;
    void (*handle)(const char *method, const char *path, const char *hdrs, const char *body,
                   int *status_out, char *resp_body, size_t resp_cap, void *ctx);
    void *ctx;
} mock_srv_t;

static void *mock_srv_thread(void *arg) {
    mock_srv_t *s = (mock_srv_t *)arg;
    while (!atomic_load(&s->stop)) {
        struct pollfd pfd = {s->lfd, POLLIN, 0};
        if (poll(&pfd, 1, 30) <= 0) continue;
        int cfd = accept(s->lfd, NULL, NULL);
        if (cfd < 0) continue;
        char buf[16384];
        size_t total = 0;
        size_t hdr_end = 0;
        size_t clen = 0;
        while (total + 1 < sizeof(buf)) {
            struct pollfd cp = {cfd, POLLIN, 0};
            if (poll(&cp, 1, 1000) <= 0) break;
            ssize_t r = read(cfd, buf + total, sizeof(buf) - 1 - total);
            if (r <= 0) break;
            total += (size_t)r;
            buf[total] = '\0';
            if (!hdr_end) {
                char *e = strstr(buf, "\r\n\r\n");
                if (e) {
                    hdr_end = (size_t)(e - buf) + 4;
                    char *cl = strstr(buf, "Content-Length:");
                    if (!cl) cl = strstr(buf, "content-length:");
                    if (cl && cl < e) clen = (size_t)strtoul(cl + 15, NULL, 10);
                }
            }
            if (hdr_end && total >= hdr_end + clen) break;
        }
        char method[16] = {0}, path[512] = {0};
        sscanf(buf, "%15s %511s", method, path);
        const char *body = hdr_end ? buf + hdr_end : "";
        int status = 200;
        char rbody[8192];
        rbody[0] = '\0';
        s->handle(method, path, buf, body, &status, rbody, sizeof(rbody), s->ctx);
        char resp[9216];
        int rn = snprintf(resp, sizeof(resp),
            "HTTP/1.1 %d OK\r\nContent-Type: application/json\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n%s",
            status, strlen(rbody), rbody);
        (void)write(cfd, resp, (size_t)rn);
        close(cfd);
    }
    return NULL;
}

static int mock_srv_start(mock_srv_t *s,
    void (*handle)(const char *, const char *, const char *, const char *, int *, char *, size_t, void *),
    void *ctx) {
    memset(s, 0, sizeof(*s));
    s->lfd = socket(AF_INET, SOCK_STREAM, 0);
    if (s->lfd < 0) return -1;
    int one = 1;
    setsockopt(s->lfd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    if (bind(s->lfd, (struct sockaddr *)&sa, sizeof(sa)) != 0) {
        close(s->lfd);
        return -1;
    }
    socklen_t sl = sizeof(sa);
    getsockname(s->lfd, (struct sockaddr *)&sa, &sl);
    s->port = ntohs(sa.sin_port);
    listen(s->lfd, 8);
    s->handle = handle;
    s->ctx = ctx;
    atomic_store(&s->stop, 0);
    pthread_create(&s->th, NULL, mock_srv_thread, s);
    return 0;
}

static void mock_srv_stop(mock_srv_t *s) {
    atomic_store(&s->stop, 1);
    pthread_join(s->th, NULL);
    close(s->lfd);
}

static void clear_test_env(void) {
    unsetenv("PI_OAUTH_TEST_BASE_URL");
    unsetenv("PI_OAUTH_TEST_MINT_URL");
    unsetenv("PI_OAUTH_TEST_CALLBACK_PORT");
    unsetenv("PI_OAUTH_TEST_TIMEOUT_MS");
    unsetenv("PI_OAUTH_TEST_NO_BROWSER");
    unsetenv("PI_OAUTH_TEST_POLL_MIN_MS");
    unsetenv("PI_OAUTH_CALLBACK_HOST");
}

typedef struct {
    pthread_mutex_t mu;
    char url[2048];
    char user_code[128];
    char last_status[256];
    int shown;
    char paste_str[1024];
    int paste_ready;
    int paste_consumed;
} test_ui_state_t;

static void ui_show_cb(const char *url, const char *uc, void *ctx) {
    test_ui_state_t *u = (test_ui_state_t *)ctx;
    pthread_mutex_lock(&u->mu);
    if (url) snprintf(u->url, sizeof(u->url), "%s", url);
    if (uc) snprintf(u->user_code, sizeof(u->user_code), "%s", uc);
    u->shown = 1;
    pthread_mutex_unlock(&u->mu);
}

static void ui_status_cb(const char *text, void *ctx) {
    test_ui_state_t *u = (test_ui_state_t *)ctx;
    pthread_mutex_lock(&u->mu);
    if (text) snprintf(u->last_status, sizeof(u->last_status), "%s", text);
    pthread_mutex_unlock(&u->mu);
}

static int ui_pasted_cb(char *out, size_t cap, void *ctx) {
    test_ui_state_t *u = (test_ui_state_t *)ctx;
    int ret = 0;
    pthread_mutex_lock(&u->mu);
    if (u->paste_ready && !u->paste_consumed) {
        snprintf(out, cap, "%s", u->paste_str);
        u->paste_consumed = 1;
        ret = 1;
    }
    pthread_mutex_unlock(&u->mu);
    return ret;
}

static int wait_ui_shown(test_ui_state_t *u, int max_ms) {
    for (int i = 0; i < max_ms; i += 10) {
        pthread_mutex_lock(&u->mu);
        int s = u->shown;
        pthread_mutex_unlock(&u->mu);
        if (s) return 1;
        usleep(10000);
    }
    return 0;
}

typedef struct {
    char last_path[256];
    char last_body[2048];
    char last_ua[128];
    int poll_count;
    int slow_down_once;
    int oversized_token;
    int omit_id_token;
    int bad_scope;
} mock_codex_state_t;

static void handle_openai_mock(
    const char *method,
    const char *path,
    const char *hdrs,
    const char *body,
    int *status_out,
    char *resp_body,
    size_t resp_cap,
    void *ctx) {
    (void)method;
    mock_codex_state_t *st = (mock_codex_state_t *)ctx;
    snprintf(st->last_path, sizeof(st->last_path), "%s", path);
    snprintf(st->last_body, sizeof(st->last_body), "%s", body);
    const char *ua = strstr(hdrs, "User-Agent:");
    if (!ua) ua = strstr(hdrs, "user-agent:");
    if (ua) {
        ua += 11;
        while (*ua == ' ') ua++;
        size_t i = 0;
        while (ua[i] && ua[i] != '\r' && ua[i] != '\n' && i + 1 < sizeof(st->last_ua)) {
            st->last_ua[i] = ua[i];
            i++;
        }
        st->last_ua[i] = '\0';
    }
    if (strcmp(path, "/oauth/token") == 0) {
        char jwt[2048];
        if (strstr(body, "grant_type=refresh_token")) {
            make_codex_jwt("acct_refreshed_99", 0, jwt, sizeof(jwt));
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"%s\",\"refresh_token\":\"rt_new_codex\",\"expires_in\":3600}",
                jwt);
        } else {
            make_codex_jwt("acct_codex_42", st->oversized_token ? 900 : 0, jwt, sizeof(jwt));
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"%s\",\"refresh_token\":\"rt_codex_1\",\"expires_in\":3600}",
                jwt);
        }
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/api/accounts/deviceauth/usercode") == 0) {
        snprintf(resp_body, resp_cap,
            "{\"device_auth_id\":\"dai_77\",\"user_code\":\"ABCD-1234\",\"interval\":\"1\"}");
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/api/accounts/deviceauth/token") == 0) {
        st->poll_count++;
        if (st->poll_count == 1) {
            *status_out = 403;
            snprintf(resp_body, resp_cap, "{\"error\":\"deviceauth_authorization_pending\"}");
            return;
        }
        if (st->slow_down_once && st->poll_count == 2) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":{\"code\":\"slow_down\"}}");
            return;
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap,
            "{\"authorization_code\":\"dev_code_99\",\"code_verifier\":\"dev_verif_88\"}");
        return;
    }
    if (strcmp(path, "/api/accounts/oauth/token") == 0) {
        const char *sc = st->bad_scope
            ? "openid profile"
            : "openid profile offline_access chatgpt.tokens.use.direct";
        if (strstr(body, "grant_type=refresh_token")) {
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"cgpt_access_ref\",\"refresh_token\":\"cgpt_rt_ref\",\"scope\":\"%s\",\"expires_in\":7200}",
                sc);
        } else if (st->omit_id_token) {
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"cgpt_access_1\",\"refresh_token\":\"cgpt_rt_1\",\"scope\":\"%s\",\"expires_in\":3600}",
                sc);
        } else {
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"cgpt_access_1\",\"refresh_token\":\"cgpt_rt_1\",\"id_token\":\"idt_ok\",\"scope\":\"%s\",\"expires_in\":3600}",
                sc);
        }
        *status_out = 200;
        return;
    }
    *status_out = 404;
    snprintf(resp_body, resp_cap, "{\"error\":\"not_found\"}");
}

typedef struct {
    const char *provider;
    pm_oauth_ui_t ui;
    pm_abort_signal_t sig;
    pm_auth_cred_t cred;
    int rc;
} login_job_t;

static void *login_worker(void *arg) {
    login_job_t *j = (login_job_t *)arg;
    j->rc = pm_oauth_login(j->provider, &j->ui, &j->sig, &j->cred);
    return NULL;
}

static int test_codex_browser_pkce_and_wrong_state_and_refresh(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "openai-codex";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "auth url shown");

    OA_ASSERT(strstr(uis.url, "originator=pi-asm") != NULL, "honest originator=pi-asm");
    OA_ASSERT(strstr(uis.url, "originator=pi&") == NULL, "not posing as pi");
    OA_ASSERT(strstr(uis.url, "client_id=app_EMoamEEZ73f0CkXaXp7hrann") != NULL, "codex client_id");
    OA_ASSERT(strstr(uis.url, "code_challenge_method=S256") != NULL, "PKCE S256");

    char state[128] = {0}, challenge[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "state present");
    OA_ASSERT(strlen(state) == 32, "codex state is 32 hex chars");
    OA_ASSERT(parse_query_val(uis.url, "code_challenge", challenge, sizeof(challenge)), "challenge present");
    OA_ASSERT(strlen(challenge) == 43, "PKCE S256 challenge is 43 chars");
    OA_ASSERT(parse_query_val(uis.url, "redirect_uri", redir, sizeof(redir)), "redirect_uri present");

    const char *colon = strrchr(redir, ':');
    OA_ASSERT(colon != NULL, "port in redirect_uri");
    uint16_t cb_port = (uint16_t)atoi(colon + 1);
    OA_ASSERT(cb_port > 0, "valid ephemeral callback port");

    char resp[1024];
    OA_ASSERT(send_http_get_loopback(cb_port, "/wrong/path", resp, sizeof(resp)) == 0, "404 probe");
    OA_ASSERT(strstr(resp, "404") != NULL, "wrong path gets 404");

    OA_ASSERT(send_http_get_loopback(cb_port, "/auth/callback?code=c1&state=wrongstate", resp, sizeof(resp)) == 0, "wrong state probe");
    OA_ASSERT(strstr(resp, "400") != NULL && strstr(resp, "State mismatch") != NULL, "wrong state gets 400");

    char ok_path[512];
    snprintf(ok_path, sizeof(ok_path), "/auth/callback?code=codex_code_123&state=%s", state);
    OA_ASSERT(send_http_get_loopback(cb_port, ok_path, resp, sizeof(resp)) == 0, "good callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "good callback gets 200");

    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "codex browser login ok");
    OA_ASSERT(job.cred.type == PM_AUTH_CRED_OAUTH, "oauth cred type");
    OA_ASSERT(strcmp(job.cred.refresh, "rt_codex_1") == 0, "codex refresh token");
    OA_ASSERT(strcmp(job.cred.extra_id, "acct_codex_42") == 0, "codex JWT accountId extracted");
    OA_ASSERT(job.cred.expires > (int64_t)pm_now_ms(), "codex expiry in future");

    char verifier[128] = {0};
    OA_ASSERT(parse_query_val(mst.last_body, "code_verifier", verifier, sizeof(verifier)), "verifier sent in token body");
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(verifier, (CC_LONG)strlen(verifier), digest);
    char expected_chal[64];
    b64url_enc_c(digest, CC_SHA256_DIGEST_LENGTH, expected_chal);
    OA_ASSERT(strcmp(expected_chal, challenge) == 0, "PKCE SHA-256(verifier) == challenge");

    OA_ASSERT(pm_oauth_refresh("openai-codex", &job.cred) == 0, "codex refresh ok");
    OA_ASSERT(strcmp(job.cred.refresh, "rt_new_codex") == 0, "codex rotated refresh token");
    OA_ASSERT(strcmp(job.cred.extra_id, "acct_refreshed_99") == 0, "codex refreshed accountId");
    OA_ASSERT(strstr(mst.last_body, "grant_type=refresh_token") != NULL, "refresh grant type");

    pm_auth_zero_cred(&job.cred);
    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_codex_manual_paste_and_busy_port_and_state_mismatch(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    int blocker = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    OA_ASSERT(bind(blocker, (struct sockaddr *)&sa, sizeof(sa)) == 0, "blocker bind");
    socklen_t sl = sizeof(sa);
    getsockname(blocker, (struct sockaddr *)&sa, &sl);
    uint16_t busy_port = ntohs(sa.sin_port);
    listen(blocker, 1);

    char base[128], port_s[16];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    snprintf(port_s, sizeof(port_s), "%u", busy_port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", port_s, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "openai-codex";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "codex falls back to paste when port busy");

    char state[128] = {0};
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "state present");
    pthread_mutex_lock(&uis.mu);
    snprintf(uis.paste_str, sizeof(uis.paste_str), "http://localhost:%u/auth/callback?code=pasted_code&state=%s", busy_port, state);
    uis.paste_ready = 1;
    pthread_mutex_unlock(&uis.mu);

    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "codex manual paste succeeded");
    OA_ASSERT(strcmp(job.cred.extra_id, "acct_codex_42") == 0, "codex paste accountId");
    OA_ASSERT(strstr(mst.last_body, "code=pasted_code") != NULL, "pasted code exchanged");

    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    memset(&job, 0, sizeof(job));
    job.provider = "openai-codex";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "shown for state mismatch");
    pthread_mutex_lock(&uis.mu);
    snprintf(uis.paste_str, sizeof(uis.paste_str), "bad_code#wrong_state_value");
    uis.paste_ready = 1;
    pthread_mutex_unlock(&uis.mu);
    pthread_join(th, NULL);
    OA_ASSERT(job.rc != 0, "manual paste wrong state rejected");
    OA_ASSERT(job.cred.key[0] == '\0', "cred zeroed on wrong state");

    close(blocker);
    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_codex_device_code_and_oversized_token(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mst.slow_down_once = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;
    int rc = pm_oauth_login("openai-codex-device", &ui, &sig, &cred);
    OA_ASSERT(rc == 0, "codex device login ok");
    OA_ASSERT(strcmp(uis.user_code, "ABCD-1234") == 0, "device user_code shown");
    OA_ASSERT(strstr(uis.url, "/codex/device") != NULL, "device verification URI shown");
    OA_ASSERT(mst.poll_count == 3, "polled pending + slow_down + complete");
    OA_ASSERT(strcmp(cred.extra_id, "acct_codex_42") == 0, "device flow accountId");

    mst.poll_count = 0;
    mst.slow_down_once = 0;
    mst.oversized_token = 1;
    rc = pm_oauth_login("openai-codex-device", &ui, &sig, &cred);
    OA_ASSERT(rc != 0, "oversized token rejected instead of silent truncation");
    OA_ASSERT(cred.key[0] == '\0', "cred zeroed on oversized token");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_chatgpt_browser_and_refresh_and_guards(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "openai";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "chatgpt auth url shown");
    OA_ASSERT(strstr(uis.url, "client_id=dynamic_agent_client") != NULL, "dynamic_agent_client");
    OA_ASSERT(strstr(uis.url, "agent_name_hint=pi-asm") != NULL, "honest agent_name_hint=pi-asm");
    OA_ASSERT(strstr(uis.url, "ext_agent_host_id=urn%3Auuid%3A") != NULL, "ext_agent_host_id urn:uuid");
    OA_ASSERT(strstr(uis.url, "chatgpt.tokens.use.direct") != NULL, "direct token scope");

    char state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "chatgpt state");
    OA_ASSERT(parse_query_val(uis.url, "redirect_uri", redir, sizeof(redir)), "chatgpt redirect_uri");
    uint16_t cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    char resp[1024], path[512];
    snprintf(path, sizeof(path), "/auth/callback?code=cgpt_c1&state=%s", state);
    OA_ASSERT(send_http_get_loopback(cb_port, path, resp, sizeof(resp)) == 0, "missing client_id probe");
    OA_ASSERT(strstr(resp, "400") != NULL, "missing client_id rejected with 400");

    snprintf(path, sizeof(path), "/auth/callback?code=cgpt_c1&state=%s&client_id=issued_cid_77", state);
    OA_ASSERT(send_http_get_loopback(cb_port, path, resp, sizeof(resp)) == 0, "valid chatgpt callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "valid chatgpt callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "chatgpt login ok");
    OA_ASSERT(strcmp(job.cred.key, "cgpt_access_1") == 0, "chatgpt access");
    OA_ASSERT(strcmp(job.cred.refresh, "cgpt_rt_1") == 0, "chatgpt refresh");
    OA_ASSERT(strcmp(job.cred.extra_id, "issued_cid_77") == 0, "chatgpt issued clientId saved");
    OA_ASSERT(strstr(job.cred.extra_scope, "chatgpt.tokens.use.direct") != NULL, "chatgpt scope saved");
    OA_ASSERT(strstr(mst.last_body, "client_id=issued_cid_77") != NULL, "exchanged with issued clientId");

    OA_ASSERT(pm_oauth_refresh("openai", &job.cred) == 0, "chatgpt refresh ok");
    OA_ASSERT(strcmp(job.cred.key, "cgpt_access_ref") == 0, "chatgpt refreshed access");
    OA_ASSERT(strcmp(job.cred.refresh, "cgpt_rt_ref") == 0, "chatgpt refreshed rt");
    OA_ASSERT(strcmp(job.cred.extra_id, "issued_cid_77") == 0, "chatgpt clientId preserved");

    mst.bad_scope = 1;
    OA_ASSERT(pm_oauth_refresh("openai", &job.cred) != 0, "missing direct scope fails refresh");
    OA_ASSERT(strcmp(job.cred.key, "cgpt_access_ref") == 0, "cred untouched on refresh error");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_cancel_timeout_and_unsupported(void) {
    clear_test_env();
    setenv("PI_OAUTH_TEST_BASE_URL", "http://127.0.0.1:1", 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "200", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;

    OA_ASSERT(pm_oauth_login("anthropic", &ui, &sig, &cred) != 0, "anthropic oauth blocked");
    OA_ASSERT(pm_oauth_login("github-copilot", &ui, &sig, &cred) != 0, "copilot oauth blocked");

    int rc = pm_oauth_login("openai-codex", &ui, &sig, &cred);
    OA_ASSERT(rc != 0, "codex timeout fails");
    OA_ASSERT(strstr(uis.last_status, "timed out") != NULL, "timeout status");

    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    job.provider = "openai-codex";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 2000), "cancel test shown");
    pm_abort_trigger(&job.sig);
    pthread_join(th, NULL);
    OA_ASSERT(job.rc == -2, "cancel returns -2");
    OA_ASSERT(strstr(uis.last_status, "cancelled") != NULL, "cancel status");

    pthread_mutex_destroy(&uis.mu);
    clear_test_env();
    return 0;
}

typedef struct {
    char last_path[256];
    char last_body[2048];
    char last_auth[512];
    char base_url[128];
    int poll_count;
    int refresh_attempts;
    int untrusted_uri;
    int deny_device;
} mock_other_state_t;

static void capture_hdr(const char *hdrs, const char *name, char *out, size_t cap) {
    out[0] = '\0';
    size_t nlen = strlen(name);
    const char *p = hdrs;
    while (*p) {
        if (strncasecmp(p, name, nlen) == 0 && p[nlen] == ':') {
            p += nlen + 1;
            while (*p == ' ') p++;
            size_t i = 0;
            while (p[i] && p[i] != '\r' && p[i] != '\n' && i + 1 < cap) {
                out[i] = p[i];
                i++;
            }
            out[i] = '\0';
            return;
        }
        p = strstr(p, "\r\n");
        if (!p) break;
        p += 2;
    }
}

static void handle_other_mock(
    const char *method,
    const char *path,
    const char *hdrs,
    const char *body,
    int *status_out,
    char *resp_body,
    size_t resp_cap,
    void *ctx) {
    (void)method;
    mock_other_state_t *st = (mock_other_state_t *)ctx;
    snprintf(st->last_path, sizeof(st->last_path), "%s", path);
    snprintf(st->last_body, sizeof(st->last_body), "%s", body);
    capture_hdr(hdrs, "Authorization", st->last_auth, sizeof(st->last_auth));

    if (strcmp(path, "/oauth2/device/code") == 0) {
        const char *vuri = st->untrusted_uri ? "javascript:alert(1)" : "https://auth.x.ai/activate";
        snprintf(resp_body, resp_cap,
            "{\"device_code\":\"xai_dc_1\",\"user_code\":\"XAI-9999\",\"verification_uri\":\"%s\",\"verification_uri_complete\":\"%s?c=1\",\"expires_in\":300,\"interval\":1}",
            vuri, vuri);
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/oauth2/token") == 0) {
        if (strstr(body, "grant_type=refresh_token")) {
            snprintf(resp_body, resp_cap, "{\"access_token\":\"xai_acc_ref\",\"expires_in\":3600}");
            *status_out = 200;
            return;
        }
        st->poll_count++;
        if (st->deny_device) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":\"access_denied\"}");
            return;
        }
        if (st->poll_count == 1) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":\"authorization_pending\"}");
            return;
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap,
            "{\"access_token\":\"xai_acc_1\",\"refresh_token\":\"xai_rt_1\",\"expires_in\":3600}");
        return;
    }
    if (strcmp(path, "/api/oauth/device_authorization") == 0) {
        snprintf(resp_body, resp_cap,
            "{\"device_code\":\"kimi_dc_1\",\"user_code\":\"KIMI-42\",\"verification_uri\":\"https://auth.kimi.com/dev\",\"verification_uri_complete\":\"https://auth.kimi.com/dev?c=KIMI-42\",\"interval\":1,\"expires_in\":300}");
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/api/oauth/token") == 0) {
        if (strstr(body, "grant_type=refresh_token")) {
            st->refresh_attempts++;
            if (st->refresh_attempts == 1) {
                *status_out = 503;
                snprintf(resp_body, resp_cap, "{\"error\":\"unavailable\"}");
                return;
            }
            *status_out = 200;
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"kimi_acc_ref\",\"refresh_token\":\"kimi_rt_ref\",\"expires_in\":3600}");
            return;
        }
        st->poll_count++;
        if (st->poll_count == 1) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":\"slow_down\",\"interval\":1}");
            return;
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap,
            "{\"access_token\":\"kimi_acc_1\",\"refresh_token\":\"kimi_rt_1\",\"expires_in\":3600}");
        return;
    }
    if (strcmp(path, "/oidc/device/authorization/") == 0) {
        snprintf(resp_body, resp_cap,
            "{\"device_code\":\"meta_dc_1\",\"user_code\":\"META-88\",\"verification_uri\":\"https://auth.meta.com/device\",\"interval\":1,\"expires_in\":300}");
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/oidc/device/token/") == 0) {
        st->poll_count++;
        if (st->poll_count == 1) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":\"authorization_pending\"}");
            return;
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap, "{\"access_token\":\"meta_id_tok_secret\"}");
        return;
    }
    if (strcmp(path, "/muse-code/key") == 0) {
        if (strcmp(st->last_auth, "Bearer meta_id_tok_secret") != 0) {
            *status_out = 401;
            snprintf(resp_body, resp_cap, "{\"error\":\"unauthorized\"}");
            return;
        }
        st->refresh_attempts++;
        snprintf(resp_body, resp_cap, "{\"api_key\":\"meta_minted_key_%d\"}", st->refresh_attempts);
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/api/v1/auth/keys") == 0) {
        if (!strstr(body, "\"code_challenge_method\":\"S256\"") || !strstr(body, "\"code\":\"or_code_77\"")) {
            *status_out = 400;
            snprintf(resp_body, resp_cap, "{\"error\":\"bad_request\"}");
            return;
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap, "{\"key\":\"sk-or-v1-permanent-key\"}");
        return;
    }
    if (strcmp(path, "/v1/oauth") == 0) {
        snprintf(resp_body, resp_cap, "{\"authorizationEndpoint\":\"%s/authorize\"}", st->base_url);
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/v1/oauth/device") == 0) {
        snprintf(resp_body, resp_cap,
            "{\"device_code\":\"rad_dc_1\",\"user_code\":\"RAD-55\",\"verification_uri\":\"https://radius.pi.dev/dev\",\"expires_in\":300,\"interval\":1}");
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/v1/oauth/token") == 0) {
        if (strstr(body, "grant_type=refresh_token")) {
            *status_out = 200;
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"rad_acc_ref\",\"refresh_token\":\"rad_rt_ref\",\"expires_in\":3600,\"scope\":\"gateway offline_access\"}");
            return;
        }
        if (strstr(body, "grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code")) {
            st->poll_count++;
            if (st->poll_count == 1) {
                *status_out = 400;
                snprintf(resp_body, resp_cap, "{\"error\":\"authorization_pending\"}");
                return;
            }
        }
        *status_out = 200;
        snprintf(resp_body, resp_cap,
            "{\"access_token\":\"rad_acc_1\",\"refresh_token\":\"rad_rt_1\",\"expires_in\":3600,\"scope\":\"gateway offline_access\"}");
        return;
    }
    *status_out = 404;
    snprintf(resp_body, resp_cap, "{\"error\":\"not_found\"}");
}

static int test_xai_device_and_refresh_and_guards(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "xai srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;

    mst.untrusted_uri = 1;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, &cred) != 0, "xai rejects untrusted verification URI");
    OA_ASSERT(strstr(mst.last_body, "referrer=pi-asm") != NULL, "xai honest referrer=pi-asm");

    mst.untrusted_uri = 0;
    mst.deny_device = 1;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, &cred) != 0, "xai access_denied fails");
    OA_ASSERT(strstr(uis.last_status, "denied") != NULL, "xai denied status");

    mst.deny_device = 0;
    mst.poll_count = 0;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, &cred) == 0, "xai device login ok");
    OA_ASSERT(strcmp(uis.user_code, "XAI-9999") == 0, "xai user_code");
    OA_ASSERT(strcmp(cred.key, "xai_acc_1") == 0, "xai access");
    OA_ASSERT(strcmp(cred.refresh, "xai_rt_1") == 0, "xai refresh");

    OA_ASSERT(pm_oauth_refresh("xai", &cred) == 0, "xai refresh ok");
    OA_ASSERT(strcmp(cred.key, "xai_acc_ref") == 0, "xai refreshed access");
    OA_ASSERT(strcmp(cred.refresh, "xai_rt_1") == 0, "xai keeps previous refresh token when omitted");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_kimi_device_and_retry_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "kimi srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;

    OA_ASSERT(pm_oauth_login("kimi-coding", &ui, &sig, &cred) == 0, "kimi device login ok");
    OA_ASSERT(strcmp(uis.user_code, "KIMI-42") == 0, "kimi user_code");
    OA_ASSERT(strcmp(cred.key, "kimi_acc_1") == 0, "kimi access");
    OA_ASSERT(strcmp(cred.refresh, "kimi_rt_1") == 0, "kimi refresh");

    OA_ASSERT(pm_oauth_refresh("kimi-coding", &cred) == 0, "kimi refresh retries 503 and succeeds");
    OA_ASSERT(mst.refresh_attempts == 2, "kimi retried once on 503");
    OA_ASSERT(strcmp(cred.key, "kimi_acc_ref") == 0, "kimi refreshed access");
    OA_ASSERT(strcmp(cred.refresh, "kimi_rt_ref") == 0, "kimi refreshed rt");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_meta_device_mint_and_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "meta srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_MINT_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;

    OA_ASSERT(pm_oauth_login("meta", &ui, &sig, &cred) == 0, "meta device + mint ok");
    OA_ASSERT(strcmp(uis.user_code, "META-88") == 0, "meta user_code");
    OA_ASSERT(strcmp(cred.key, "meta_minted_key_1") == 0, "meta minted key stored as access");
    OA_ASSERT(strcmp(cred.refresh, "meta_id_tok_secret") == 0, "meta identity token stored as refresh");

    OA_ASSERT(pm_oauth_refresh("meta", &cred) == 0, "meta refresh re-mints key");
    OA_ASSERT(strcmp(cred.key, "meta_minted_key_2") == 0, "meta newly minted key");
    OA_ASSERT(strcmp(cred.refresh, "meta_id_tok_secret") == 0, "meta identity token preserved");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_openrouter_pkce_and_noop_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "openrouter srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "openrouter";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "openrouter auth url shown");

    char cb_url[256] = {0};
    OA_ASSERT(parse_query_val(uis.url, "callback_url", cb_url, sizeof(cb_url)), "callback_url param");
    OA_ASSERT(strstr(cb_url, "/oauth/callback/") != NULL, "random uuid callback path");
    const char *pstart = strstr(cb_url, "/oauth/callback/");
    const char *colon = strrchr(cb_url, ':');
    uint16_t cb_port = (uint16_t)atoi(colon + 1);

    char resp[1024], req_path[512];
    snprintf(req_path, sizeof(req_path), "%s?code=or_code_77", pstart);
    OA_ASSERT(send_http_get_loopback(cb_port, req_path, resp, sizeof(resp)) == 0, "openrouter callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "openrouter callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "openrouter login ok");
    OA_ASSERT(strcmp(job.cred.key, "sk-or-v1-permanent-key") == 0, "openrouter permanent key");
    OA_ASSERT(job.cred.refresh[0] == '\0', "openrouter empty refresh");
    OA_ASSERT(job.cred.expires == 9007199254740991LL, "openrouter MAX_SAFE_INTEGER expiry");
    OA_ASSERT(pm_oauth_refresh("openrouter", &job.cred) == 0, "openrouter refresh is noop");
    OA_ASSERT(strcmp(job.cred.key, "sk-or-v1-permanent-key") == 0, "openrouter key unchanged");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_radius_browser_device_and_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "radius srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "radius";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "radius auth url shown");
    OA_ASSERT(strstr(uis.url, "/authorize?") != NULL, "radius discovered auth endpoint");
    OA_ASSERT(strstr(uis.url, "client_id=pi-gateway") != NULL, "radius client_id");
    OA_ASSERT(strstr(uis.url, "handoff=url") != NULL, "radius handoff=url");

    char state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "radius state");
    OA_ASSERT(parse_query_val(uis.url, "redirect_uri", redir, sizeof(redir)), "radius redirect_uri");
    uint16_t cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    char resp[1024], req_path[512];
    snprintf(req_path, sizeof(req_path), "/oauth/callback?code=rad_code_1&state=%s", state);
    OA_ASSERT(send_http_get_loopback(cb_port, req_path, resp, sizeof(resp)) == 0, "radius callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "radius callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "radius browser login ok");
    OA_ASSERT(strcmp(job.cred.key, "rad_acc_1") == 0, "radius access");
    OA_ASSERT(strcmp(job.cred.refresh, "rad_rt_1") == 0, "radius refresh");
    OA_ASSERT(strcmp(job.cred.extra_scope, "gateway offline_access") == 0, "radius scope");

    OA_ASSERT(pm_oauth_refresh("radius", &job.cred) == 0, "radius refresh ok");
    OA_ASSERT(strcmp(job.cred.key, "rad_acc_ref") == 0, "radius refreshed access");
    OA_ASSERT(strcmp(job.cred.refresh, "rad_rt_ref") == 0, "radius refreshed rt");

    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t dcred;
    OA_ASSERT(pm_oauth_login("radius-device", &ui, &sig, &dcred) == 0, "radius device login ok");
    OA_ASSERT(strcmp(uis.user_code, "RAD-55") == 0, "radius device user_code");
    OA_ASSERT(strcmp(dcred.key, "rad_acc_1") == 0, "radius device access");

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_chatgpt_strict_guards_and_auth_json_roundtrip(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    int blocker = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    OA_ASSERT(bind(blocker, (struct sockaddr *)&sa, sizeof(sa)) == 0, "blocker bind");
    socklen_t sl = sizeof(sa);
    getsockname(blocker, (struct sockaddr *)&sa, &sl);
    uint16_t busy_port = ntohs(sa.sin_port);
    listen(blocker, 1);

    char port_s[16];
    snprintf(port_s, sizeof(port_s), "%u", busy_port);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", port_s, 1);

    test_ui_state_t uis;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, &uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t cred;
    OA_ASSERT(pm_oauth_login("openai", &ui, &sig, &cred) != 0, "chatgpt fails when callback port busy");
    OA_ASSERT(strstr(uis.last_status, "in use") != NULL, "port busy status reported");
    close(blocker);

    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    mst.omit_id_token = 1;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    login_job_t job;
    memset(&job, 0, sizeof(job));
    job.provider = "openai";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "chatgpt shown for manual paste");
    char state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "state");
    OA_ASSERT(parse_query_val(uis.url, "redirect_uri", redir, sizeof(redir)), "redir");
    pthread_mutex_lock(&uis.mu);
    snprintf(uis.paste_str, sizeof(uis.paste_str), "%s?code=c_paste&state=%s&client_id=cid_paste", redir, state);
    uis.paste_ready = 1;
    pthread_mutex_unlock(&uis.mu);
    pthread_join(th, NULL);
    OA_ASSERT(job.rc != 0, "chatgpt rejects token response missing id_token");

    mst.omit_id_token = 0;
    memset(&uis, 0, sizeof(uis));
    pthread_mutex_init(&uis.mu, NULL);
    memset(&job, 0, sizeof(job));
    job.provider = "openai";
    job.ui.show = ui_show_cb;
    job.ui.status = ui_status_cb;
    job.ui.pasted = ui_pasted_cb;
    job.ui.ctx = &uis;
    pm_abort_init(&job.sig);

    pthread_create(&th, NULL, login_worker, &job);
    OA_ASSERT(wait_ui_shown(&uis, 3000), "chatgpt shown for valid paste");
    OA_ASSERT(parse_query_val(uis.url, "state", state, sizeof(state)), "state2");
    OA_ASSERT(parse_query_val(uis.url, "redirect_uri", redir, sizeof(redir)), "redir2");
    pthread_mutex_lock(&uis.mu);
    snprintf(uis.paste_str, sizeof(uis.paste_str), "%s?code=c_paste2&state=%s&client_id=cid_paste2", redir, state);
    uis.paste_ready = 1;
    pthread_mutex_unlock(&uis.mu);
    pthread_join(th, NULL);
    OA_ASSERT(job.rc == 0, "chatgpt manual paste ok");

    char tmpdir[] = "/tmp/pi-oauth-authjson-XXXXXX";
    OA_ASSERT(mkdtemp(tmpdir) != NULL, "mkdtemp");
    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);
    OA_ASSERT(pm_auth_write("openai", &job.cred) == 0, "pm_auth_write openai oauth");
    pm_auth_cred_t loaded;
    OA_ASSERT(pm_auth_read("openai", &loaded) == 1, "pm_auth_read openai oauth");
    OA_ASSERT(loaded.type == PM_AUTH_CRED_OAUTH, "loaded oauth type");
    OA_ASSERT(strcmp(loaded.key, "cgpt_access_1") == 0, "loaded access matches");
    OA_ASSERT(strcmp(loaded.refresh, "cgpt_rt_1") == 0, "loaded refresh matches");
    OA_ASSERT(strcmp(loaded.extra_id, "cid_paste2") == 0, "loaded clientId matches");
    OA_ASSERT(strstr(loaded.extra_scope, "chatgpt.tokens.use.direct") != NULL, "loaded scope matches");
    pm_auth_zero_cred(&loaded);
    pm_auth_zero_cred(&job.cred);
    unsetenv("PI_CODING_AGENT_DIR");
    char rm_cmd[256];
    snprintf(rm_cmd, sizeof(rm_cmd), "rm -rf '%s'", tmpdir);
    (void)system(rm_cmd);

    pthread_mutex_destroy(&uis.mu);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

int pm_run_oauth_tests(void) {
    (void)pm_neon_sse_scan_line((const uint8_t *)"\n", 1);
    g_run = 0;
    g_fail = 0;
    RUN_OA(test_codex_browser_pkce_and_wrong_state_and_refresh);
    RUN_OA(test_codex_manual_paste_and_busy_port_and_state_mismatch);
    RUN_OA(test_codex_device_code_and_oversized_token);
    RUN_OA(test_chatgpt_browser_and_refresh_and_guards);
    RUN_OA(test_cancel_timeout_and_unsupported);
    RUN_OA(test_xai_device_and_refresh_and_guards);
    RUN_OA(test_kimi_device_and_retry_refresh);
    RUN_OA(test_meta_device_mint_and_refresh);
    RUN_OA(test_openrouter_pkce_and_noop_refresh);
    RUN_OA(test_radius_browser_device_and_refresh);
    RUN_OA(test_chatgpt_strict_guards_and_auth_json_roundtrip);
    printf("OAuth tests: %d run, %d failed\n", g_run, g_fail);
    return g_fail ? 1 : 0;
}

#ifdef PM_OAUTH_STANDALONE_MAIN
int main(void) {
    return pm_run_oauth_tests();
}
#endif
