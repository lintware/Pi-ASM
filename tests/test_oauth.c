#include "pi_metal.h"
#include <arpa/inet.h>
#ifdef __APPLE__
#include <CommonCrypto/CommonDigest.h>
#endif
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <unistd.h>
#ifndef __APPLE__
#define CC_SHA256_DIGEST_LENGTH 32
static void pm_oauth_test_sha256(const void *data, size_t len, uint8_t out[32]) {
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
        out[i * 4 + 0] = (uint8_t)(h[i] >> 24);
        out[i * 4 + 1] = (uint8_t)(h[i] >> 16);
        out[i * 4 + 2] = (uint8_t)(h[i] >> 8);
        out[i * 4 + 3] = (uint8_t)(h[i]);
    }
}
#endif

extern int pm_auth_write_locked(const char *provider_id, const pm_auth_cred_t *cred);
extern int pm_oauth_refresh_sig(const char *provider_id, pm_auth_cred_t *cred, pm_abort_signal_t *sig);

const char *pm_oauth_test_override(const char *name) {
    return getenv(name);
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

static void rm_rf_tmp(const char *path) {
    char cmd[1200];
    snprintf(cmd, sizeof(cmd), "rm -rf '%s'", path);
    (void)system(cmd);
}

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
#ifdef SO_NOSIGPIPE
        int one = 1;
        setsockopt(cfd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof(one));
#endif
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
        char *rbody = (char *)calloc(1, 16384);
        s->handle(method, path, buf, body, &status, rbody, 16384, s->ctx);
        if (status > 0) {
            char *resp = (char *)malloc(17408);
            int rn = snprintf(resp, 17408,
                "HTTP/1.1 %d OK\r\nContent-Type: application/json\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n%s",
                status, strlen(rbody), rbody);
#ifdef MSG_NOSIGNAL
            (void)send(cfd, resp, (size_t)rn, MSG_NOSIGNAL);
#else
            (void)write(cfd, resp, (size_t)rn);
#endif
            free(resp);
        } else {
            for (int i = 0; i < 40 && !atomic_load(&s->stop); i++) {
                usleep(50000);
            }
        }
        free(rbody);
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
    unsetenv("RADIUS_GATEWAY_URL");
    unsetenv("PI_CODING_AGENT_DIR");
}

typedef struct {
    pthread_mutex_t mu;
    char url[2048];
    char user_code[128];
    char last_status[256];
    int shown;
    char paste_str[9000];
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
    char last_body[4096];
    char last_ua[128];
    int poll_count;
    int slow_down_once;
    int large_jwt;
    int oversized_token;
    int omit_id_token;
    int bad_scope;
    int long_scope;
    int hang_token;
    int ctrl_user_code;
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
    if (st->hang_token && (strcmp(path, "/oauth/token") == 0 || strcmp(path, "/api/accounts/oauth/token") == 0)) {
        *status_out = 0;
        return;
    }
    if (strcmp(path, "/oauth/token") == 0) {
        char *jwt = (char *)malloc(12000);
        if (strstr(body, "grant_type=refresh_token")) {
            make_codex_jwt("acct_refreshed_99", 0, jwt, 12000);
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"%s\",\"refresh_token\":\"rt_new_codex\",\"expires_in\":3600}",
                jwt);
        } else {
            size_t pad = st->oversized_token ? 7000 : (st->large_jwt ? 1900 : 0);
            make_codex_jwt("acct_codex_42", pad, jwt, 12000);
            snprintf(resp_body, resp_cap,
                "{\"access_token\":\"%s\",\"refresh_token\":\"rt_codex_1\",\"expires_in\":3600}",
                jwt);
        }
        free(jwt);
        *status_out = 200;
        return;
    }
    if (strcmp(path, "/api/accounts/deviceauth/usercode") == 0) {
        if (st->ctrl_user_code) {
            snprintf(resp_body, resp_cap,
                "{\"device_auth_id\":\"dai_77\",\"user_code\":\"BAD\\u001b[31mCODE\",\"interval\":\"1\"}");
        } else {
            snprintf(resp_body, resp_cap,
                "{\"device_auth_id\":\"dai_77\",\"user_code\":\"ABCD-1234\",\"interval\":\"1\"}");
        }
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
            : (st->long_scope
                ? "openid profile email offline_access resource.invoke chatgpt.tokens.use.direct extra.scope.one.long extra.scope.two.long extra.scope.three.long"
                : "openid profile offline_access chatgpt.tokens.use.direct");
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
    mst.large_jwt = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.pasted = ui_pasted_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "auth url shown");

    OA_ASSERT(strstr(uis->url, "originator=pi-asm") != NULL, "honest originator=pi-asm");
    OA_ASSERT(strstr(uis->url, "originator=pi&") == NULL, "not posing as pi");
    OA_ASSERT(strstr(uis->url, "client_id=app_EMoamEEZ73f0CkXaXp7hrann") != NULL, "codex client_id");
    OA_ASSERT(strstr(uis->url, "code_challenge_method=S256") != NULL, "PKCE S256");

    char state[128] = {0}, challenge[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "state present");
    OA_ASSERT(strlen(state) == 32, "codex state is 32 hex chars");
    OA_ASSERT(parse_query_val(uis->url, "code_challenge", challenge, sizeof(challenge)), "challenge present");
    OA_ASSERT(strlen(challenge) == 43, "PKCE S256 challenge is 43 chars");
    OA_ASSERT(parse_query_val(uis->url, "redirect_uri", redir, sizeof(redir)), "redirect_uri present");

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
    OA_ASSERT(job->rc == 0, "codex browser login ok");
    OA_ASSERT(job->cred.type == PM_AUTH_CRED_OAUTH, "oauth cred type");
    OA_ASSERT(strlen(job->cred.key) > 2500, "large 2500+ byte JWT preserved");
    OA_ASSERT(strcmp(job->cred.refresh, "rt_codex_1") == 0, "codex refresh token");
    OA_ASSERT(strcmp(job->cred.extra_id, "acct_codex_42") == 0, "codex JWT accountId extracted");
    OA_ASSERT(job->cred.expires > (int64_t)pm_now_ms(), "codex expiry in future");

    char verifier[128] = {0};
    OA_ASSERT(parse_query_val(mst.last_body, "code_verifier", verifier, sizeof(verifier)), "verifier sent in token body");
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
#ifdef __APPLE__
    CC_SHA256(verifier, (CC_LONG)strlen(verifier), digest);
#else
    pm_oauth_test_sha256(verifier, strlen(verifier), digest);
#endif
    char expected_chal[64];
    b64url_enc_c(digest, CC_SHA256_DIGEST_LENGTH, expected_chal);
    OA_ASSERT(strcmp(expected_chal, challenge) == 0, "PKCE SHA-256(verifier) == challenge");

    OA_ASSERT(pm_oauth_refresh("openai-codex", &job->cred) == 0, "codex refresh ok");
    OA_ASSERT(strcmp(job->cred.refresh, "rt_new_codex") == 0, "codex rotated refresh token");
    OA_ASSERT(strcmp(job->cred.extra_id, "acct_refreshed_99") == 0, "codex refreshed accountId");
    OA_ASSERT(strstr(mst.last_body, "grant_type=refresh_token") != NULL, "refresh grant type");

    pm_auth_zero_cred(&job->cred);
    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(uis);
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

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.pasted = ui_pasted_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "codex falls back to paste when port busy");

    char state[128] = {0};
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "state present");
    pthread_mutex_lock(&uis->mu);
    snprintf(uis->paste_str, sizeof(uis->paste_str), "http://localhost:%u/auth/callback?code=pasted_code&state=%s", busy_port, state);
    uis->paste_ready = 1;
    pthread_mutex_unlock(&uis->mu);

    pthread_join(th, NULL);
    OA_ASSERT(job->rc == 0, "codex manual paste succeeded");
    OA_ASSERT(strcmp(job->cred.extra_id, "acct_codex_42") == 0, "codex paste accountId");
    OA_ASSERT(strstr(mst.last_body, "code=pasted_code") != NULL, "pasted code exchanged");

    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    memset(job, 0, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.pasted = ui_pasted_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "shown for state mismatch");
    pthread_mutex_lock(&uis->mu);
    snprintf(uis->paste_str, sizeof(uis->paste_str), "bad_code#wrong_state_value");
    uis->paste_ready = 1;
    pthread_mutex_unlock(&uis->mu);
    pthread_join(th, NULL);
    OA_ASSERT(job->rc != 0, "manual paste wrong state rejected");
    OA_ASSERT(job->cred.key[0] == '\0', "cred zeroed on wrong state");

    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    memset(job, 0, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.pasted = ui_pasted_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "shown for paste overflow");
    pthread_mutex_lock(&uis->mu);
    memset(uis->paste_str, 'x', 8191);
    uis->paste_str[8191] = '\0';
    uis->paste_ready = 1;
    pthread_mutex_unlock(&uis->mu);
    pthread_join(th, NULL);
    OA_ASSERT(job->rc != 0, "full paste buffer treated as error");
    OA_ASSERT(strstr(uis->last_status, "too long") != NULL, "paste too long status");

    close(blocker);
    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(uis);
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

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));
    int rc = pm_oauth_login("openai-codex-device", &ui, &sig, cred);
    OA_ASSERT(rc == 0, "codex device login ok");
    OA_ASSERT(strcmp(uis->user_code, "ABCD-1234") == 0, "device user_code shown");
    OA_ASSERT(strstr(uis->url, "/codex/device") != NULL, "device verification URI shown");
    OA_ASSERT(mst.poll_count == 3, "polled pending + slow_down + complete");
    OA_ASSERT(strcmp(cred->extra_id, "acct_codex_42") == 0, "device flow accountId");

    mst.poll_count = 0;
    mst.slow_down_once = 0;
    mst.oversized_token = 1;
    rc = pm_oauth_login("openai-codex-device", &ui, &sig, cred);
    OA_ASSERT(rc != 0, "oversized >8192 token rejected instead of silent truncation");
    OA_ASSERT(cred->key[0] == '\0', "cred zeroed on oversized token");

    mst.oversized_token = 0;
    mst.ctrl_user_code = 1;
    uis->shown = 0;
    rc = pm_oauth_login("openai-codex-device", &ui, &sig, cred);
    OA_ASSERT(rc != 0 && uis->shown == 0, "control chars in user_code rejected before show");

    pthread_mutex_destroy(&uis->mu);
    free(cred);
    free(uis);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_chatgpt_browser_and_refresh_and_guards(void) {
    clear_test_env();
    char tmpdir[] = "/tmp/pi-oauth-cgpt-XXXXXX";
    OA_ASSERT(mkdtemp(tmpdir) != NULL, "mkdtemp");
    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);

    char set_path[512];
    snprintf(set_path, sizeof(set_path), "%s/settings.json", tmpdir);
    FILE *sf = fopen(set_path, "wb");
    OA_ASSERT(sf != NULL, "create settings.json");
    fprintf(sf, "{\n  \"theme\": \"dark\"\n}\n");
    fclose(sf);

    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mst.long_scope = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "mock srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "openai";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.pasted = ui_pasted_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "chatgpt auth url shown");
    OA_ASSERT(strstr(uis->url, "client_id=dynamic_agent_client") != NULL, "dynamic_agent_client");
    OA_ASSERT(strstr(uis->url, "agent_name_hint=pi-asm") != NULL, "honest agent_name_hint=pi-asm");
    OA_ASSERT(strstr(uis->url, "ext_agent_host_id=urn%3Auuid%3A") != NULL, "ext_agent_host_id urn:uuid");
    OA_ASSERT(strstr(uis->url, "chatgpt.tokens.use.direct") != NULL, "direct token scope");

    char host_id1[128] = {0}, state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis->url, "ext_agent_host_id", host_id1, sizeof(host_id1)), "host_id1");
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "chatgpt state");
    OA_ASSERT(parse_query_val(uis->url, "redirect_uri", redir, sizeof(redir)), "chatgpt redirect_uri");
    uint16_t cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    char resp[1024], path[512];
    snprintf(path, sizeof(path), "/auth/callback?code=cgpt_c1&state=%s", state);
    OA_ASSERT(send_http_get_loopback(cb_port, path, resp, sizeof(resp)) == 0, "missing client_id probe");
    OA_ASSERT(strstr(resp, "400") != NULL, "missing client_id rejected with 400");

    snprintf(path, sizeof(path), "/auth/callback?code=cgpt_c1&state=%s&client_id=issued_cid_77", state);
    OA_ASSERT(send_http_get_loopback(cb_port, path, resp, sizeof(resp)) == 0, "valid chatgpt callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "valid chatgpt callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job->rc == 0, "chatgpt login ok with 139+ byte scope (finding 8)");
    OA_ASSERT(strlen(job->cred.extra_scope) > 130, "long scope preserved");
    OA_ASSERT(strcmp(job->cred.key, "cgpt_access_1") == 0, "chatgpt access");
    OA_ASSERT(strcmp(job->cred.refresh, "cgpt_rt_1") == 0, "chatgpt refresh");
    OA_ASSERT(strcmp(job->cred.extra_id, "issued_cid_77") == 0, "chatgpt issued clientId saved");
    OA_ASSERT(strstr(job->cred.extra_scope, "chatgpt.tokens.use.direct") != NULL, "chatgpt scope saved");
    OA_ASSERT(strstr(mst.last_body, "client_id=issued_cid_77") != NULL, "exchanged with issued clientId");

    OA_ASSERT(pm_auth_write("openai", &job->cred) == 0, "write chatgpt oauth to auth.json");
    char apath[512];
    OA_ASSERT(pm_auth_path(apath, sizeof(apath)) > 0, "auth path");
    FILE *af = fopen(apath, "rb");
    OA_ASSERT(af != NULL, "open auth.json");
    char afbuf[4096];
    size_t afn = fread(afbuf, 1, sizeof(afbuf) - 1, af);
    afbuf[afn] = '\0';
    fclose(af);
    OA_ASSERT(strstr(afbuf, "\"scopes\": [") != NULL, "chatgpt writes scopes as JSON array");
    OA_ASSERT(strstr(afbuf, "\"chatgpt.tokens.use.direct\"") != NULL, "scopes array contains direct token scope");

    pm_auth_cred_t *rd = (pm_auth_cred_t *)calloc(1, sizeof(*rd));
    OA_ASSERT(pm_auth_read("openai", rd) == 1, "read back chatgpt oauth with scopes array");
    OA_ASSERT(strcmp(rd->extra_scope, job->cred.extra_scope) == 0, "scopes array roundtrips cleanly");
    free(rd);

    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    memset(job, 0, sizeof(*job));
    job->provider = "openai";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "second chatgpt login shown");
    char host_id2[128] = {0};
    OA_ASSERT(parse_query_val(uis->url, "ext_agent_host_id", host_id2, sizeof(host_id2)), "host_id2");
    OA_ASSERT(strcmp(host_id1, host_id2) == 0, "ext_agent_host_id stable across sign-ins (finding 16)");
    pm_abort_trigger(&job->sig);
    pthread_join(th, NULL);

    sf = fopen(set_path, "rb");
    OA_ASSERT(sf != NULL, "reopen settings.json");
    char sbuf[2048];
    size_t sn = fread(sbuf, 1, sizeof(sbuf) - 1, sf);
    sbuf[sn] = '\0';
    fclose(sf);
    OA_ASSERT(strstr(sbuf, "\"theme\":\"dark\"") != NULL || strstr(sbuf, "\"theme\": \"dark\"") != NULL, "settings.json preserved existing key");
    OA_ASSERT(strstr(sbuf, "\"deviceId\"") != NULL, "settings.json stores deviceId");

    pm_auth_cred_t *refc = (pm_auth_cred_t *)calloc(1, sizeof(*refc));
    OA_ASSERT(pm_auth_read("openai", refc) == 1, "read for refresh");
    OA_ASSERT(pm_oauth_refresh("openai", refc) == 0, "chatgpt refresh ok");
    OA_ASSERT(strcmp(refc->key, "cgpt_access_ref") == 0, "chatgpt refreshed access");
    OA_ASSERT(strcmp(refc->refresh, "cgpt_rt_ref") == 0, "chatgpt refreshed rt");
    OA_ASSERT(strcmp(refc->extra_id, "issued_cid_77") == 0, "chatgpt clientId preserved");

    mst.bad_scope = 1;
    OA_ASSERT(pm_oauth_refresh("openai", refc) != 0, "missing direct scope fails refresh");
    OA_ASSERT(strcmp(refc->key, "cgpt_access_ref") == 0, "cred untouched on refresh error");
    free(refc);

    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(uis);
    mock_srv_stop(&srv);
    rm_rf_tmp(tmpdir);
    clear_test_env();
    return 0;
}

static int test_cancel_timeout_and_unsupported(void) {
    clear_test_env();
    setenv("PI_OAUTH_TEST_BASE_URL", "http://127.0.0.1:1", 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "200", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));

    OA_ASSERT(pm_oauth_login("anthropic", &ui, &sig, cred) != 0, "anthropic oauth blocked");
    OA_ASSERT(pm_oauth_login("github-copilot", &ui, &sig, cred) != 0, "copilot oauth blocked");

    int rc = pm_oauth_login("openai-codex", &ui, &sig, cred);
    OA_ASSERT(rc != 0, "codex timeout fails");
    OA_ASSERT(strstr(uis->last_status, "timed out") != NULL, "timeout status");

    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 2000), "cancel test shown");
    pm_abort_trigger(&job->sig);
    pthread_join(th, NULL);
    OA_ASSERT(job->rc == -2, "cancel returns -2");
    OA_ASSERT(strstr(uis->last_status, "cancelled") != NULL, "cancel status");

    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(cred);
    free(uis);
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
    int ctrl_char_code;
    int deny_device;
    int pending_as_200;
    int radius_query_ep;
    int hit_count;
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
    st->hit_count++;
    snprintf(st->last_path, sizeof(st->last_path), "%s", path);
    snprintf(st->last_body, sizeof(st->last_body), "%s", body);
    capture_hdr(hdrs, "Authorization", st->last_auth, sizeof(st->last_auth));

    if (strcmp(path, "/oauth2/device/code") == 0) {
        const char *vuri = st->untrusted_uri ? "javascript:alert(1)" : "https://auth.x.ai/activate";
        const char *ucode = st->ctrl_char_code ? "XAI-\\u001b[31m" : "XAI-9999";
        snprintf(resp_body, resp_cap,
            "{\"device_code\":\"xai_dc_1\",\"user_code\":\"%s\",\"verification_uri\":\"%s\",\"verification_uri_complete\":\"%s?c=1\",\"expires_in\":300,\"interval\":1}",
            ucode, vuri, vuri);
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
        if (st->poll_count == 1 && st->pending_as_200) {
            *status_out = 200;
            snprintf(resp_body, resp_cap, "{\"error\":\"authorization_pending\"}");
            return;
        }
        if (st->poll_count == 2 || (st->poll_count == 1 && !st->pending_as_200)) {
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
            *status_out = st->pending_as_200 ? 200 : 400;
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
        if (st->radius_query_ep) {
            snprintf(resp_body, resp_cap, "{\"authorizationEndpoint\":\"%s/authorize?tenant=a#frag\"}", st->base_url);
        } else {
            snprintf(resp_body, resp_cap, "{\"authorizationEndpoint\":\"%s/authorize\"}", st->base_url);
        }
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

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));

    mst.untrusted_uri = 1;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, cred) != 0, "xai rejects untrusted verification URI");
    OA_ASSERT(strstr(mst.last_body, "referrer=pi-asm") != NULL, "xai honest referrer=pi-asm");

    mst.untrusted_uri = 0;
    mst.ctrl_char_code = 1;
    uis->shown = 0;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, cred) != 0, "xai rejects control char in user_code (finding 24)");
    OA_ASSERT(uis->shown == 0, "control char user_code never reached ui->show");
    mst.ctrl_char_code = 0;
    mst.deny_device = 1;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, cred) != 0, "xai access_denied fails");
    OA_ASSERT(strstr(uis->last_status, "denied") != NULL, "xai denied status");

    mst.deny_device = 0;
    mst.poll_count = 0;
    OA_ASSERT(pm_oauth_login("xai", &ui, &sig, cred) == 0, "xai device login ok");
    OA_ASSERT(strcmp(uis->user_code, "XAI-9999") == 0, "xai user_code");
    OA_ASSERT(strcmp(cred->key, "xai_acc_1") == 0, "xai access");
    OA_ASSERT(strcmp(cred->refresh, "xai_rt_1") == 0, "xai refresh");

    OA_ASSERT(pm_oauth_refresh("xai", cred) == 0, "xai refresh ok");
    OA_ASSERT(strcmp(cred->key, "xai_acc_ref") == 0, "xai refreshed access");
    OA_ASSERT(strcmp(cred->refresh, "xai_rt_1") == 0, "xai keeps previous refresh token when omitted");

    pthread_mutex_destroy(&uis->mu);
    free(cred);
    free(uis);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_kimi_device_200_pending_and_retry_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mst.pending_as_200 = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "kimi srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));

    OA_ASSERT(pm_oauth_login("kimi-coding", &ui, &sig, cred) == 0, "kimi handles 200 authorization_pending (finding 5)");
    OA_ASSERT(mst.poll_count == 3, "kimi polled 200 pending + slow_down + ok");
    OA_ASSERT(strcmp(uis->user_code, "KIMI-42") == 0, "kimi user_code");
    OA_ASSERT(strcmp(cred->key, "kimi_acc_1") == 0, "kimi access");
    OA_ASSERT(strcmp(cred->refresh, "kimi_rt_1") == 0, "kimi refresh");

    OA_ASSERT(pm_oauth_refresh("kimi-coding", cred) == 0, "kimi refresh retries 503 and succeeds");
    OA_ASSERT(mst.refresh_attempts == 2, "kimi retried once on 503");
    OA_ASSERT(strcmp(cred->key, "kimi_acc_ref") == 0, "kimi refreshed access");
    OA_ASSERT(strcmp(cred->refresh, "kimi_rt_ref") == 0, "kimi refreshed rt");

    pthread_mutex_destroy(&uis->mu);
    free(cred);
    free(uis);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_meta_device_200_pending_mint_and_refresh(void) {
    clear_test_env();
    mock_other_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mst.pending_as_200 = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "meta srv start");
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_MINT_URL", mst.base_url, 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));

    OA_ASSERT(pm_oauth_login("meta", &ui, &sig, cred) == 0, "meta handles 200 authorization_pending (finding 5)");
    OA_ASSERT(mst.poll_count == 2, "meta polled 200 pending + ok");
    OA_ASSERT(strcmp(uis->user_code, "META-88") == 0, "meta user_code");
    OA_ASSERT(strcmp(cred->key, "meta_minted_key_1") == 0, "meta minted key stored as access");
    OA_ASSERT(strcmp(cred->refresh, "meta_id_tok_secret") == 0, "meta identity token stored as refresh");

    OA_ASSERT(pm_oauth_refresh("meta", cred) == 0, "meta refresh re-mints key");
    OA_ASSERT(strcmp(cred->key, "meta_minted_key_2") == 0, "meta newly minted key");
    OA_ASSERT(strcmp(cred->refresh, "meta_id_tok_secret") == 0, "meta identity token preserved");

    pthread_mutex_destroy(&uis->mu);
    free(cred);
    free(uis);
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

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "openrouter";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "openrouter auth url shown");

    char cb_url[256] = {0};
    OA_ASSERT(parse_query_val(uis->url, "callback_url", cb_url, sizeof(cb_url)), "callback_url param");
    OA_ASSERT(strstr(cb_url, "/oauth/callback/") != NULL, "random uuid callback path");
    const char *pstart = strstr(cb_url, "/oauth/callback/");
    const char *colon = strrchr(cb_url, ':');
    uint16_t cb_port = (uint16_t)atoi(colon + 1);

    char resp[1024], req_path[512];
    snprintf(req_path, sizeof(req_path), "%s?code=or_code_77", pstart);
    OA_ASSERT(send_http_get_loopback(cb_port, req_path, resp, sizeof(resp)) == 0, "openrouter callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "openrouter callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job->rc == 0, "openrouter login ok");
    OA_ASSERT(strcmp(job->cred.key, "sk-or-v1-permanent-key") == 0, "openrouter permanent key");
    OA_ASSERT(job->cred.refresh[0] == '\0', "openrouter empty refresh");
    OA_ASSERT(job->cred.expires == 9007199254740991LL, "openrouter MAX_SAFE_INTEGER expiry");
    OA_ASSERT(pm_oauth_refresh("openrouter", &job->cred) == 0, "openrouter refresh is noop");
    OA_ASSERT(strcmp(job->cred.key, "sk-or-v1-permanent-key") == 0, "openrouter key unchanged");

    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(uis);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static int test_radius_query_replace_foreign_host_and_device(void) {
    clear_test_env();
    mock_other_state_t mst, foreign_st;
    memset(&mst, 0, sizeof(mst));
    memset(&foreign_st, 0, sizeof(foreign_st));
    mst.radius_query_ep = 1;
    mock_srv_t srv, foreign_srv;
    OA_ASSERT(mock_srv_start(&srv, handle_other_mock, &mst) == 0, "radius srv start");
    OA_ASSERT(mock_srv_start(&foreign_srv, handle_other_mock, &foreign_st) == 0, "foreign srv start");

    char base_with_path[160], foreign_url[160];
    snprintf(mst.base_url, sizeof(mst.base_url), "http://127.0.0.1:%u", srv.port);
    snprintf(base_with_path, sizeof(base_with_path), "http://127.0.0.1:%u/ignored/base", srv.port);
    snprintf(foreign_url, sizeof(foreign_url), "http://127.0.0.1:%u/steal", foreign_srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base_with_path, 1);
    setenv("RADIUS_GATEWAY_URL", foreign_url, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_POLL_MIN_MS", "20", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "radius";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "radius auth url shown");
    OA_ASSERT(strstr(uis->url, "/authorize?response_type=code") != NULL, "radius replaces existing query cleanly (finding 10)");
    OA_ASSERT(strstr(uis->url, "tenant=a") == NULL, "old query stripped");
    const char *first_q = strchr(uis->url, '?');
    OA_ASSERT(first_q != NULL && strchr(first_q + 1, '?') == NULL, "only one question mark in authorize URL");
    OA_ASSERT(strstr(uis->url, "client_id=pi-gateway") != NULL, "radius client_id");
    OA_ASSERT(strstr(uis->url, "handoff=url") != NULL, "radius handoff=url");

    char state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "radius state");
    OA_ASSERT(parse_query_val(uis->url, "redirect_uri", redir, sizeof(redir)), "radius redirect_uri");
    uint16_t cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    char resp[1024], req_path[512];
    snprintf(req_path, sizeof(req_path), "/oauth/callback?code=rad_code_1&state=%s", state);
    OA_ASSERT(send_http_get_loopback(cb_port, req_path, resp, sizeof(resp)) == 0, "radius callback");
    OA_ASSERT(strstr(resp, "200 OK") != NULL, "radius callback 200");

    pthread_join(th, NULL);
    OA_ASSERT(job->rc == 0, "radius browser login ok");
    OA_ASSERT(strcmp(mst.last_path, "/v1/oauth/token") == 0, "radius drops path in gateway URL (finding 14)");
    OA_ASSERT(strcmp(job->cred.key, "rad_acc_1") == 0, "radius access");
    OA_ASSERT(strcmp(job->cred.refresh, "rad_rt_1") == 0, "radius refresh");
    OA_ASSERT(strcmp(job->cred.extra_scope, "gateway offline_access") == 0, "radius scope");

    OA_ASSERT(pm_oauth_refresh("radius", &job->cred) == 0, "radius refresh ok");
    OA_ASSERT(strcmp(job->cred.key, "rad_acc_ref") == 0, "radius refreshed access");
    OA_ASSERT(strcmp(job->cred.refresh, "rad_rt_ref") == 0, "radius refreshed rt");
    OA_ASSERT(foreign_st.hit_count == 0, "RADIUS_GATEWAY_URL foreign host received zero requests (finding 14)");

    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    pm_oauth_ui_t ui = {ui_show_cb, ui_status_cb, NULL, uis};
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_auth_cred_t *dcred = (pm_auth_cred_t *)calloc(1, sizeof(*dcred));
    OA_ASSERT(pm_oauth_login("radius-device", &ui, &sig, dcred) == 0, "radius device login ok");
    OA_ASSERT(strcmp(uis->user_code, "RAD-55") == 0, "radius device user_code");
    OA_ASSERT(strcmp(dcred->key, "rad_acc_1") == 0, "radius device access");
    OA_ASSERT(foreign_st.hit_count == 0, "foreign host still zero requests");

    pthread_mutex_destroy(&uis->mu);
    free(dcred);
    free(job);
    free(uis);
    mock_srv_stop(&srv);
    mock_srv_stop(&foreign_srv);
    clear_test_env();
    return 0;
}

static int test_callback_sigpipe_large_cookie_cloexec_and_denial(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_CALLBACK_PORT", "0", 1);
    setenv("PI_OAUTH_TEST_NO_BROWSER", "1", 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "5000", 1);

    test_ui_state_t *uis = (test_ui_state_t *)calloc(1, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    login_job_t *job = (login_job_t *)calloc(1, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);

    pthread_t th;
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "codex shown for RST + 8KB cookie test");

    char state[128] = {0}, redir[256] = {0};
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "state");
    OA_ASSERT(parse_query_val(uis->url, "redirect_uri", redir, sizeof(redir)), "redir");
    uint16_t cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    for (int i = 0; i < 8; i++) {
        int fd = socket(AF_INET, SOCK_STREAM, 0);
        OA_ASSERT(fd >= 0, "rst sock");
        struct linger lg = {1, 0};
        setsockopt(fd, SOL_SOCKET, SO_LINGER, &lg, sizeof(lg));
        struct sockaddr_in sa;
        memset(&sa, 0, sizeof(sa));
        sa.sin_family = AF_INET;
        sa.sin_port = htons(cb_port);
        inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
        if (connect(fd, (struct sockaddr *)&sa, sizeof(sa)) == 0) {
            (void)write(fd, "GET / HTTP/1.1\n", 15);
        }
        close(fd);
    }

    int cfd = socket(AF_INET, SOCK_STREAM, 0);
    OA_ASSERT(cfd >= 0, "cookie sock");
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    sa.sin_port = htons(cb_port);
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    OA_ASSERT(connect(cfd, (struct sockaddr *)&sa, sizeof(sa)) == 0, "connect cookie sock");
    char *big_req = (char *)malloc(12000);
    size_t pos = (size_t)snprintf(big_req, 12000,
        "GET /auth/callback?code=cookie_ok&state=%s HTTP/1.1\r\nHost: localhost\r\nCookie: ", state);
    memset(big_req + pos, 'k', 8192);
    pos += 8192;
    pos += (size_t)snprintf(big_req + pos, 12000 - pos, "\r\nConnection: close\r\n\r\n");
    OA_ASSERT(write(cfd, big_req, pos) == (ssize_t)pos, "write 8KB cookie req");
    free(big_req);
    char resp[1024];
    size_t rgot = 0;
    int got_rst = 0;
    while (rgot + 1 < sizeof(resp)) {
        ssize_t r = read(cfd, resp + rgot, sizeof(resp) - 1 - rgot);
        if (r == 0) break;
        if (r < 0) {
            if (errno == ECONNRESET) got_rst = 1;
            break;
        }
        rgot += (size_t)r;
    }
    resp[rgot] = '\0';
    close(cfd);
    OA_ASSERT(strstr(resp, "200 OK") != NULL && !got_rst, "8KB cookie gets clean 200 without RST (finding 18)");

    pthread_join(th, NULL);
    OA_ASSERT(job->rc == 0, "codex survived RSTs (finding 3) and 8KB cookie");

    memset(uis, 0, sizeof(*uis));
    pthread_mutex_init(&uis->mu, NULL);
    memset(job, 0, sizeof(*job));
    job->provider = "openai-codex";
    job->ui.show = ui_show_cb;
    job->ui.status = ui_status_cb;
    job->ui.ctx = uis;
    pm_abort_init(&job->sig);
    pthread_create(&th, NULL, login_worker, job);
    OA_ASSERT(wait_ui_shown(uis, 3000), "codex shown for denial + cloexec");
    OA_ASSERT(parse_query_val(uis->url, "state", state, sizeof(state)), "state2");
    OA_ASSERT(parse_query_val(uis->url, "redirect_uri", redir, sizeof(redir)), "redir2");
    cb_port = (uint16_t)atoi(strrchr(redir, ':') + 1);

    pid_t child = fork();
    if (child == 0) {
        execl("/bin/sleep", "sleep", "5", (char *)NULL);
        _exit(127);
    }
    OA_ASSERT(child > 0, "spawn child during active login");
    usleep(50000);

    char den_path[512];
    snprintf(den_path, sizeof(den_path), "/auth/callback?state=%s&error=access_denied&error_description=RAW_SECRET_DESC", state);
    OA_ASSERT(send_http_get_loopback(cb_port, den_path, resp, sizeof(resp)) == 0, "denial callback");
    pthread_join(th, NULL);
    OA_ASSERT(job->rc != 0, "access_denied fails login");
    OA_ASSERT(strstr(uis->last_status, "denied") != NULL, "denial reports status (finding 23)");
    OA_ASSERT(strstr(uis->last_status, "RAW_SECRET_DESC") == NULL, "error_description not shown raw");

    int rebind_fd = socket(AF_INET, SOCK_STREAM, 0);
    int one = 1;
    setsockopt(rebind_fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    sa.sin_port = htons(cb_port);
    inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
    int brc = bind(rebind_fd, (struct sockaddr *)&sa, sizeof(sa));
    close(rebind_fd);
    kill(child, SIGKILL);
    waitpid(child, NULL, 0);
    OA_ASSERT(brc == 0, "callback port free immediately while child alive (FD_CLOEXEC finding 15)");

    pthread_mutex_destroy(&uis->mu);
    free(job);
    free(uis);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

typedef struct {
    const char *provider;
    pm_auth_cred_t cred;
    pm_abort_signal_t sig;
    int rc;
} refresh_job_t;

static void *refresh_worker(void *arg) {
    refresh_job_t *j = (refresh_job_t *)arg;
    j->rc = pm_oauth_refresh_sig(j->provider, &j->cred, &j->sig);
    return NULL;
}

static int test_refresh_timeout_and_abort_signal(void) {
    clear_test_env();
    mock_codex_state_t mst;
    memset(&mst, 0, sizeof(mst));
    mst.hang_token = 1;
    mock_srv_t srv;
    OA_ASSERT(mock_srv_start(&srv, handle_openai_mock, &mst) == 0, "hang srv start");

    char base[128];
    snprintf(base, sizeof(base), "http://127.0.0.1:%u", srv.port);
    setenv("PI_OAUTH_TEST_BASE_URL", base, 1);
    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "250", 1);

    pm_auth_cred_t *cred = (pm_auth_cred_t *)calloc(1, sizeof(*cred));
    cred->type = PM_AUTH_CRED_OAUTH;
    snprintf(cred->refresh, sizeof(cred->refresh), "rt_hang_test");

    uint64_t t0 = pm_now_ms();
    int rc = pm_oauth_refresh("openai-codex", cred);
    uint64_t dt = pm_now_ms() - t0;
    OA_ASSERT(rc != 0, "hanging refresh fails on timeout (finding 19)");
    OA_ASSERT(dt < 3000, "hanging refresh bounded promptly by timeout");

    setenv("PI_OAUTH_TEST_TIMEOUT_MS", "10000", 1);
    refresh_job_t *rj = (refresh_job_t *)calloc(1, sizeof(*rj));
    rj->provider = "openai-codex";
    rj->cred.type = PM_AUTH_CRED_OAUTH;
    snprintf(rj->cred.refresh, sizeof(rj->cred.refresh), "rt_abort_test");
    pm_abort_init(&rj->sig);
    pthread_t th;
    t0 = pm_now_ms();
    pthread_create(&th, NULL, refresh_worker, rj);
    usleep(120000);
    pm_abort_trigger(&rj->sig);
    pthread_join(th, NULL);
    dt = pm_now_ms() - t0;
    OA_ASSERT(rj->rc == -2, "refresh_sig returns -2 on abort (finding 19)");
    OA_ASSERT(dt < 3000, "refresh_sig aborted promptly");

    free(rj);
    free(cred);
    mock_srv_stop(&srv);
    clear_test_env();
    return 0;
}

static void noop_sigwinch(int s) {
    (void)s;
}

static int test_auth_storage_review_findings(void) {
    clear_test_env();
    char tmpdir[] = "/tmp/pi-oauth-authrev-XXXXXX";
    OA_ASSERT(mkdtemp(tmpdir) != NULL, "mkdtemp authrev");
    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);
    pm_auth_reset_cmd_cache();

    char apath[512];
    OA_ASSERT(pm_auth_path(apath, sizeof(apath)) > 0, "auth path");

    pm_auth_cred_t *c1 = (pm_auth_cred_t *)calloc(1, sizeof(*c1));
    pm_auth_cred_t *c2 = (pm_auth_cred_t *)calloc(1, sizeof(*c2));
    c1->type = PM_AUTH_CRED_API_KEY;
    snprintf(c1->key, sizeof(c1->key), "sk-anth-keep");
    c2->type = PM_AUTH_CRED_API_KEY;
    snprintf(c2->key, sizeof(c2->key), "sk-deep-keep");
    OA_ASSERT(pm_auth_write("anthropic", c1) == 0, "write anthropic");
    OA_ASSERT(pm_auth_write("deepseek", c2) == 0, "write deepseek");

    OA_ASSERT(chmod(apath, 0000) == 0, "chmod 0000");
    pm_auth_cred_t *cg = (pm_auth_cred_t *)calloc(1, sizeof(*cg));
    cg->type = PM_AUTH_CRED_API_KEY;
    snprintf(cg->key, sizeof(cg->key), "sk-groq-new");
    OA_ASSERT(pm_auth_write("groq", cg) == -1, "unreadable auth.json fails instead of wiping (finding 1)");
    OA_ASSERT(pm_auth_read("anthropic", c1) == -1, "unreadable auth.json read returns -1");
    OA_ASSERT(chmod(apath, 0600) == 0, "restore chmod 0600");
    OA_ASSERT(pm_auth_read("anthropic", c1) == 1 && strcmp(c1->key, "sk-anth-keep") == 0, "anthropic preserved");
    OA_ASSERT(pm_auth_read("deepseek", c2) == 1 && strcmp(c2->key, "sk-deep-keep") == 0, "deepseek preserved");
    OA_ASSERT(pm_auth_read("groq", c1) == 0, "groq not written");

    char big_path[512];
    snprintf(big_path, sizeof(big_path), "%s/bigdir", tmpdir);
    mkdir(big_path, 0700);
    setenv("PI_CODING_AGENT_DIR", big_path, 1);
    char big_auth[512];
    OA_ASSERT(pm_auth_path(big_auth, sizeof(big_auth)) > 0, "big auth path");
    FILE *bf = fopen(big_auth, "wb");
    OA_ASSERT(bf != NULL, "create 5MiB auth.json");
    fprintf(bf, "{\"keep\":\"");
    char zeros[4096];
    memset(zeros, 'a', sizeof(zeros));
    for (int i = 0; i < 1280; i++) fwrite(zeros, 1, sizeof(zeros), bf);
    fprintf(bf, "\"}");
    fclose(bf);
    OA_ASSERT(pm_auth_write("groq", cg) == -1, ">4MiB auth.json refused without overwrite (finding 1)");
    struct stat bst;
    OA_ASSERT(stat(big_auth, &bst) == 0 && bst.st_size > 4 * 1024 * 1024, ">4MiB file intact");

    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);
    char lock_path[576];
    uint64_t t0 = pm_now_ms();
    OA_ASSERT(pm_auth_lock(apath, lock_path, sizeof(lock_path), 2000) == 0, "acquire lock for write_locked");
    OA_ASSERT(pm_auth_write_locked("groq", cg) == 0, "pm_auth_write_locked succeeds under lock (finding 2)");
    uint64_t dt = pm_now_ms() - t0;
    OA_ASSERT(dt < 2000, "write_locked did not deadlock 30s");
    pm_auth_unlock(lock_path);
    OA_ASSERT(pm_auth_read("groq", c1) == 1 && strcmp(c1->key, "sk-groq-new") == 0, "write_locked persisted");

    OA_ASSERT(pm_auth_lock(apath, lock_path, sizeof(lock_path), 2000) == 0, "lock A acquired");
    struct timeval tv_old[2];
    gettimeofday(&tv_old[0], NULL);
    tv_old[0].tv_sec -= 20;
    tv_old[1] = tv_old[0];
    OA_ASSERT(utimes(lock_path, tv_old) == 0, "backdate lock A mtime");
    struct stat st_a0;
    OA_ASSERT(lstat(lock_path, &st_a0) == 0, "stat A before renew");
    usleep(5300000);
    struct stat st_a1;
    OA_ASSERT(lstat(lock_path, &st_a1) == 0 && st_a1.st_mtime > st_a0.st_mtime, "lock A mtime renewed by background thread (finding 6)");
    char moved_a[640];
    snprintf(moved_a, sizeof(moved_a), "%s.old", lock_path);
    OA_ASSERT(rename(lock_path, moved_a) == 0, "simulate takeover: move A aside");
    OA_ASSERT(mkdir(lock_path, 0700) == 0, "simulate takeover: create B with new inode");
    struct stat st_b;
    OA_ASSERT(lstat(lock_path, &st_b) == 0 && st_b.st_ino != st_a1.st_ino, "stat B has distinct inode");
    pm_auth_unlock(lock_path);
    struct stat st_b2;
    OA_ASSERT(lstat(lock_path, &st_b2) == 0 && st_b2.st_ino == st_b.st_ino, "unlock A did not delete B's lock (finding 6)");
    rmdir(moved_a);

    char blocker_file[640];
    snprintf(blocker_file, sizeof(blocker_file), "%s/hold", lock_path);
    FILE *hf = fopen(blocker_file, "wb");
    OA_ASSERT(hf != NULL, "put file inside lock dir");
    fclose(hf);
    struct timeval tv[2];
    gettimeofday(&tv[0], NULL);
    tv[0].tv_sec -= 60;
    tv[1] = tv[0];
    utimes(lock_path, tv);
    t0 = pm_now_ms();
    OA_ASSERT(pm_auth_lock(apath, lock_path, sizeof(lock_path), 200) == -1, "unremovable stale lock times out (finding 4)");
    dt = pm_now_ms() - t0;
    OA_ASSERT(dt >= 150 && dt < 2000, "stale lock respected timeout without spinning forever");
    unlink(blocker_file);
    rmdir(lock_path);

    char sym_dir[512], dot_dir[512], dot_target[544], sym_auth[544];
    snprintf(sym_dir, sizeof(sym_dir), "%s/symagent", tmpdir);
    snprintf(dot_dir, sizeof(dot_dir), "%s/dotfiles", tmpdir);
    mkdir(sym_dir, 0700);
    mkdir(dot_dir, 0700);
    snprintf(dot_target, sizeof(dot_target), "%s/auth.json", dot_dir);
    snprintf(sym_auth, sizeof(sym_auth), "%s/auth.json", sym_dir);
    FILE *df = fopen(dot_target, "wb");
    fprintf(df, "{}\n");
    fclose(df);
    OA_ASSERT(symlink(dot_target, sym_auth) == 0, "create symlink auth.json");
    setenv("PI_CODING_AGENT_DIR", sym_dir, 1);
    OA_ASSERT(pm_auth_write("groq", cg) == 0, "write through symlink");
    struct stat lst;
    OA_ASSERT(lstat(sym_auth, &lst) == 0 && S_ISLNK(lst.st_mode), "auth.json remains symlink (finding 9)");
    df = fopen(dot_target, "rb");
    char tbuf[1024];
    size_t tn = fread(tbuf, 1, sizeof(tbuf) - 1, df);
    tbuf[tn] = '\0';
    fclose(df);
    OA_ASSERT(strstr(tbuf, "sk-groq-new") != NULL, "dotfiles target updated through symlink");

    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);
    char long_tok[901];
    memset(long_tok, 'T', 900);
    long_tok[900] = '\0';
    FILE *ef = fopen(apath, "wb");
    fprintf(ef, "{\"aws\":{\"type\":\"api_key\",\"key\":\"k\",\"env\":{\"AWS_SESSION_TOKEN\":\"%s\"}}}\n", long_tok);
    fclose(ef);
    OA_ASSERT(pm_auth_read("aws", c1) == 1 && strlen(c1->env[0].value) == 900, "900B env value preserved (finding 7)");

    ef = fopen(apath, "wb");
    fprintf(ef, "{\"aws7\":{\"type\":\"api_key\",\"key\":\"k\",\"env\":{\"A\":\"1\",\"B\":\"2\",\"C\":\"3\",\"D\":\"4\",\"E\":\"5\",\"F\":\"6\",\"G\":\"7\"}}}\n");
    fclose(ef);
    OA_ASSERT(pm_auth_read("aws7", c1) == -1, "7th env entry returns error instead of silent drop (finding 7)");

    char too_long_env[2101];
    memset(too_long_env, 'V', 2100);
    too_long_env[2100] = '\0';
    ef = fopen(apath, "wb");
    fprintf(ef, "{\"aws_big\":{\"type\":\"api_key\",\"key\":\"k\",\"env\":{\"BIG\":\"%s\"}}}\n", too_long_env);
    fclose(ef);
    OA_ASSERT(pm_auth_read("aws_big", c1) == -1, "2100B env value returns error instead of silent cut (finding 7)");

    char long_dir[510];
    long_dir[0] = '/';
    memset(long_dir + 1, 'd', 504);
    long_dir[505] = '\0';
    setenv("PI_CODING_AGENT_DIR", long_dir, 1);
    char small_p[512];
    OA_ASSERT(pm_auth_path(small_p, sizeof(small_p)) == 0, "overlong PI_CODING_AGENT_DIR returns 0 (finding 17)");

    setenv("PI_CODING_AGENT_DIR", tmpdir, 1);
    pm_auth_reset_cmd_cache();
    char cmd_out[1024];
    const char *long_cmd = "!python3 -c 'print(\"K\"*700)'";
    OA_ASSERT(pm_auth_resolve_value(long_cmd, NULL, cmd_out, sizeof(cmd_out)) == 700, "700B !command first call (finding 12)");
    OA_ASSERT(pm_auth_resolve_value(long_cmd, NULL, cmd_out, sizeof(cmd_out)) == 700, "700B !command cached call (finding 12)");

    pm_auth_reset_cmd_cache();
    struct sigaction sa_new, sa_old;
    memset(&sa_new, 0, sizeof(sa_new));
    sa_new.sa_handler = noop_sigwinch;
    sigemptyset(&sa_new.sa_mask);
    sa_new.sa_flags = 0;
    sigaction(SIGWINCH, &sa_new, &sa_old);
    pid_t me = getpid();
    pid_t sig_child = fork();
    if (sig_child == 0) {
        usleep(60000);
        kill(me, SIGWINCH);
        _exit(0);
    }
    int rlen = pm_auth_resolve_value("!sh -c 'sleep 0.15; echo winch_ok'", NULL, cmd_out, sizeof(cmd_out));
    waitpid(sig_child, NULL, 0);
    sigaction(SIGWINCH, &sa_old, NULL);
    OA_ASSERT(rlen == 8 && strcmp(cmd_out, "winch_ok") == 0, "!command survives SIGWINCH EINTR (finding 11)");

    free(cg);
    free(c2);
    free(c1);
    rm_rf_tmp(tmpdir);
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
    RUN_OA(test_kimi_device_200_pending_and_retry_refresh);
    RUN_OA(test_meta_device_200_pending_mint_and_refresh);
    RUN_OA(test_openrouter_pkce_and_noop_refresh);
    RUN_OA(test_radius_query_replace_foreign_host_and_device);
    RUN_OA(test_callback_sigpipe_large_cookie_cloexec_and_denial);
    RUN_OA(test_refresh_timeout_and_abort_signal);
    RUN_OA(test_auth_storage_review_findings);
    printf("OAuth tests: %d run, %d failed\n", g_run, g_fail);
    return g_fail ? 1 : 0;
}

#ifdef PM_OAUTH_STANDALONE_MAIN
int main(void) {
    return pm_run_oauth_tests();
}
#endif
