/* pinball.assetDownload: downloads the game's update archives and unpacks them
 * into its asset folder.
 *
 * startDownload([{location,size,sha256}], assetDir, infoFile) runs on a worker
 * thread and answers with status events: "progress" (the game then asks
 * getProgressRatio), and at the end one of "completed" (level: the newest
 * Last-Modified), "error", "ioError" or "timeout".
 *
 * An archive is unpacked only after its size and SHA-256 match. Finished
 * archives are noted in infoFile, so an interrupted update carries on from
 * there; the game deletes that file when the update is complete.
 */
#include <stdlib.h>
#include "../shim_common.h"
#include <winhttp.h>
#include <bcrypt.h>
#include "inflate.h"
#pragma comment(lib, "winhttp.lib")
#pragma comment(lib, "bcrypt.lib")

const Spec g_specs[] = {
    {"startDownload", R_VOID},    /* dynamic */
    {"setTimeout", R_VOID},       /* dynamic */
    {"getProgressRatio", R_VOID}, /* dynamic */
    {"setMessageTexts", R_BOOL, 1},
    {"setDebugOauthKey", R_BOOL, 1},
    {"finishDownload", R_BOOL, 1},
    {NULL, 0}
};

#define TRIES 3
#define PATH_CAP 2048
#define MAX_ENTRY 0x40000000u

typedef struct { char *url; double size; char sha[64]; } Archive;

static struct {
    FREContext ctx;
    HANDLE thread;
    Archive *list;
    uint32_t count;
    wchar_t dir[PATH_CAP], info[PATH_CAP], zip[PATH_CAP];
    char newest[64];
    FILETIME newestTime;
    double total, before; /* bytes in all archives / in the finished ones */
} g;
static volatile LONG g_cancel;
static volatile LONG g_permille; /* progress, 0..1000 */
static int g_idleMs = 30000;
static CRITICAL_SECTION g_lock; /* guards g_request */
static HINTERNET g_request;
static INIT_ONCE g_once = INIT_ONCE_STATIC_INIT;

/* Why the job stopped. FAIL_RETRY is a download that may work on another try. */
enum { OK = 0, FAIL_RETRY, FAIL_TIMEOUT, FAIL_IO, FAIL_DATA, CANCELLED };
static char g_why[512];

static int fail(int code, const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    _vsnprintf_s(g_why, sizeof(g_why), _TRUNCATE, fmt, ap);
    va_end(ap);
    wfNote("assetdl: %s", g_why);
    return code;
}

static BOOL CALLBACK initOnce(PINIT_ONCE o, PVOID p, PVOID *c) {
    (void)o; (void)p; (void)c;
    InitializeCriticalSection(&g_lock);
    return TRUE;
}

static void status(const char *code, const char *level) {
    FREDispatchStatusEventAsync(g.ctx, (const uint8_t *)code, (const uint8_t *)level);
}

static void progress(double bytes) {
    static ULONGLONG last;
    ULONGLONG now = GetTickCount64();
    LONG v = g.total > 0 ? (LONG)((g.before + bytes) * 1000 / g.total) : 0;
    InterlockedExchange(&g_permille, v > 1000 ? 1000 : v);
    if (now - last < 100) return;
    last = now;
    status("progress", "");
}

/* ---- download ---- */

static void setRequest(HINTERNET h) {
    EnterCriticalSection(&g_lock);
    g_request = h;
    LeaveCriticalSection(&g_lock);
}
/* Closed either here or by assetdl_dispose, never twice. */
static void closeRequest(void) {
    EnterCriticalSection(&g_lock);
    if (g_request) WinHttpCloseHandle(g_request);
    g_request = NULL;
    LeaveCriticalSection(&g_lock);
}

static int netFail(const char *what) {
    DWORD e = GetLastError();
    if (g_cancel) return CANCELLED;
    return fail(e == ERROR_WINHTTP_TIMEOUT ? FAIL_TIMEOUT : FAIL_RETRY, "%s failed (%lu)", what, e);
}

static void noteModified(HINTERNET req) {
    SYSTEMTIME st;
    FILETIME ft;
    wchar_t text[64];
    DWORD n = sizeof(st);
    if (!WinHttpQueryHeaders(req, WINHTTP_QUERY_LAST_MODIFIED | WINHTTP_QUERY_FLAG_SYSTEMTIME, NULL, &st, &n, NULL)) return;
    if (!SystemTimeToFileTime(&st, &ft) || CompareFileTime(&ft, &g.newestTime) <= 0) return;
    if (!WinHttpTimeFromSystemTime(&st, text)) return;
    g.newestTime = ft;
    WideCharToMultiByte(CP_UTF8, 0, text, -1, g.newest, sizeof(g.newest), NULL, NULL);
}

static int receive(HINTERNET req, const Archive *a, HANDLE file, BCRYPT_HASH_HANDLE hash) {
    static uint8_t buf[65536];
    UCHAR digest[32];
    double got = 0;
    DWORD code = 0, n = sizeof(code), wrote;
    if (!WinHttpSendRequest(req, NULL, 0, NULL, 0, 0, 0)) return netFail("connecting");
    if (!WinHttpReceiveResponse(req, NULL)) return netFail("waiting for the server");
    WinHttpQueryHeaders(req, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, NULL, &code, &n, NULL);
    if (code != 200) return fail(code >= 500 ? FAIL_RETRY : FAIL_DATA, "HTTP %lu for %s", code, a->url);
    noteModified(req);
    for (;;) {
        if (g_cancel) return CANCELLED;
        if (!WinHttpReadData(req, buf, sizeof(buf), &n)) return netFail("downloading");
        if (!n) break;
        got += n;
        if (a->size > 0 && got > a->size) return fail(FAIL_RETRY, "more data than expected for %s", a->url);
        if (!WriteFile(file, buf, n, &wrote, NULL) || wrote != n) return fail(FAIL_IO, "cannot write the download (%lu)", GetLastError());
        BCryptHashData(hash, buf, n, 0);
        progress(got * 0.9);
    }
    if (a->size > 0 && got != a->size) return fail(FAIL_RETRY, "only %.0f of %.0f bytes for %s", got, a->size, a->url);
    if (BCryptFinishHash(hash, digest, sizeof(digest), 0)) return fail(FAIL_IO, "SHA-256 is not available");
    if (a->sha[0]) {
        static const char B64[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        char text[45];
        int i, o = 0;
        for (i = 0; i < 32; i += 3) {
            uint32_t v = digest[i] << 16 | (i + 1 < 32 ? digest[i + 1] << 8 : 0) | (i + 2 < 32 ? digest[i + 2] : 0);
            text[o++] = B64[v >> 18];
            text[o++] = B64[v >> 12 & 63];
            text[o++] = i + 1 < 32 ? B64[v >> 6 & 63] : '=';
            text[o++] = i + 2 < 32 ? B64[v & 63] : '=';
        }
        text[44] = 0;
        if (strcmp(text, a->sha)) return fail(FAIL_RETRY, "checksum does not match for %s", a->url);
    }
    return OK;
}

static int download(const Archive *a) {
    wchar_t url[PATH_CAP], host[256], object[PATH_CAP];
    URL_COMPONENTS u;
    HINTERNET ses = NULL, con = NULL, req;
    HANDLE file = INVALID_HANDLE_VALUE;
    BCRYPT_ALG_HANDLE alg = NULL;
    BCRYPT_HASH_HANDLE hash = NULL;
    int r;
    memset(&u, 0, sizeof(u));
    u.dwStructSize = sizeof(u);
    u.lpszHostName = host; u.dwHostNameLength = 256;
    u.lpszUrlPath = object; u.dwUrlPathLength = PATH_CAP;
    if (!MultiByteToWideChar(CP_UTF8, 0, a->url, -1, url, PATH_CAP) || !WinHttpCrackUrl(url, 0, 0, &u))
        return fail(FAIL_DATA, "bad address %s", a->url);
    ses = WinHttpOpen(L"WorldFlipper", !wcscmp(host, L"127.0.0.1") || !wcscmp(host, L"localhost")
        ? WINHTTP_ACCESS_TYPE_NO_PROXY : WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, NULL, NULL, 0);
    if (ses) {
        WinHttpSetTimeouts(ses, g_idleMs, g_idleMs, g_idleMs, g_idleMs);
        con = WinHttpConnect(ses, host, u.nPort, 0);
    }
    req = con ? WinHttpOpenRequest(con, L"GET", object, NULL, NULL, NULL,
        u.nScheme == INTERNET_SCHEME_HTTPS ? WINHTTP_FLAG_SECURE : 0) : NULL;
    setRequest(req);
    if (!req) r = netFail("starting the download");
    else if (BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, NULL, 0) || BCryptCreateHash(alg, &hash, NULL, 0, NULL, 0, 0))
        r = fail(FAIL_IO, "SHA-256 is not available");
    else if ((file = CreateFileW(g.zip, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL)) == INVALID_HANDLE_VALUE)
        r = fail(FAIL_IO, "cannot create the download file (%lu)", GetLastError());
    else r = receive(req, a, file, hash);
    if (file != INVALID_HANDLE_VALUE) CloseHandle(file);
    if (hash) BCryptDestroyHash(hash);
    if (alg) BCryptCloseAlgorithmProvider(alg, 0);
    closeRequest();
    if (con) WinHttpCloseHandle(con);
    if (ses) WinHttpCloseHandle(ses);
    return r;
}

/* ---- unpack ---- */

static uint32_t rd16(const uint8_t *p) { return p[0] | p[1] << 8; }
static uint32_t rd32(const uint8_t *p) { return rd16(p) | rd16(p + 2) << 16; }

static uint32_t crc32(const uint8_t *p, size_t n) {
    static uint32_t t[256];
    uint32_t c, i, k;
    if (!t[1]) for (i = 0; i < 256; i++) { for (c = i, k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ c >> 1 : c >> 1; t[i] = c; }
    for (c = ~0u; n--; p++) c = t[(c ^ *p) & 255] ^ c >> 8;
    return ~c;
}

/* Entry name to a path below g.dir; refuses anything that could leave it. */
static int entryPath(const uint8_t *name, uint32_t len, wchar_t *out) {
    char s[1024];
    uint32_t i, start = 0;
    size_t base = wcslen(g.dir);
    if (!len || len >= sizeof(s)) return 0;
    memcpy(s, name, len);
    s[len] = 0;
    for (i = 0; i <= len; i++) {
        if (i < len && (s[i] == '\\' || s[i] == ':' || (unsigned char)s[i] < 32)) return 0;
        if (i < len && s[i] != '/') continue;
        if (i == start || (i - start <= 2 && s[start] == '.' && (i - start == 1 || s[start + 1] == '.'))) return 0;
        start = i + 1;
        if (i < len) s[i] = '\\';
    }
    memcpy(out, g.dir, base * sizeof(wchar_t));
    out[base] = L'\\';
    return MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s, -1, out + base + 1, (int)(PATH_CAP - 8 - base)) > 0;
}

/* Create the folders of a path below g.dir. */
static void makeParents(wchar_t *path) {
    wchar_t *p = path + wcslen(g.dir);
    for (; (p = wcschr(p, L'\\')) != NULL; p++) {
        *p = 0;
        CreateDirectoryW(path, NULL);
        *p = L'\\';
    }
}

static int writeFileAt(wchar_t *path, const uint8_t *data, uint32_t size) {
    wchar_t tmp[PATH_CAP];
    DWORD wrote = 0;
    HANDLE f;
    BOOL ok;
    _snwprintf_s(tmp, PATH_CAP, _TRUNCATE, L"%s.part", path);
    f = CreateFileW(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) { makeParents(path); f = CreateFileW(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL); }
    if (f == INVALID_HANDLE_VALUE) return 0;
    ok = WriteFile(f, data, size, &wrote, NULL) && wrote == size;
    CloseHandle(f);
    if (ok) ok = MoveFileExW(tmp, path, MOVEFILE_REPLACE_EXISTING);
    if (!ok) { DWORD e = GetLastError(); DeleteFileW(tmp); SetLastError(e); }
    return ok;
}

static int unpackZip(const uint8_t *z, size_t len, double archiveSize) {
    static wchar_t path[PATH_CAP];
    size_t at, p;
    uint32_t i, n;
    if (len < 22) return fail(FAIL_DATA, "the update archive is not a zip");
    for (at = len - 22; rd32(z + at) != 0x06054b50; at--)
        if (!at || len - at > 22 + 65535) return fail(FAIL_DATA, "the update archive is not a zip");
    n = rd16(z + at + 10);
    p = rd32(z + at + 16);
    if (n == 0xFFFF || p == 0xFFFFFFFF) return fail(FAIL_DATA, "zip64 update archives are not supported");
    for (i = 0; i < n; i++) {
        uint32_t method, crc, csize, size, nameLen, off;
        const uint8_t *data;
        uint8_t *out = NULL;
        size_t start;
        int ok;
        if (g_cancel) return CANCELLED;
        if (p + 46 > at || rd32(z + p) != 0x02014b50) return fail(FAIL_DATA, "the update archive's list is damaged");
        method = rd16(z + p + 10); crc = rd32(z + p + 16);
        csize = rd32(z + p + 20); size = rd32(z + p + 24);
        nameLen = rd16(z + p + 28); off = rd32(z + p + 42);
        if (p + 46 + nameLen > at || off >= at || off + 30u > at || rd32(z + off) != 0x04034b50)
            return fail(FAIL_DATA, "the update archive's list is damaged");
        start = (size_t)off + 30 + rd16(z + off + 26) + rd16(z + off + 28);
        if (start > at || csize > at - start || size > MAX_ENTRY || (method == 0 && csize != size) || (method != 0 && method != 8) || (rd16(z + p + 8) & 1))
            return fail(FAIL_DATA, "the update archive has an entry that cannot be read");
        if (nameLen && z[p + 46 + nameLen - 1] == '/') { p += 46 + nameLen + rd16(z + p + 30) + rd16(z + p + 32); continue; }
        if (!entryPath(z + p + 46, nameLen, path)) return fail(FAIL_DATA, "the update archive has a file name that is not allowed");
        p += 46 + nameLen + rd16(z + p + 30) + rd16(z + p + 32);
        data = z + start;
        if (method == 8) {
            out = (uint8_t *)malloc(size ? size : 1);
            if (!out) return fail(FAIL_IO, "out of memory while unpacking");
            if (!wf_inflate(data, csize, out, size)) { free(out); return fail(FAIL_DATA, "a file in the update is damaged"); }
            data = out;
        }
        if (crc32(data, size) != crc) { free(out); return fail(FAIL_DATA, "a file in the update is damaged"); }
        ok = writeFileAt(path, data, size);
        free(out);
        if (!ok) return fail(FAIL_IO, "cannot write a game file (%lu)", GetLastError());
        progress(archiveSize * (0.9 + 0.1 * (i + 1) / n));
    }
    wfNote("assetdl: unpacked %u files", n);
    return OK;
}

static int unpack(double archiveSize) {
    HANDLE f = CreateFileW(g.zip, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL), m;
    LARGE_INTEGER size;
    const uint8_t *z;
    int r;
    if (f == INVALID_HANDLE_VALUE || !GetFileSizeEx(f, &size)) {
        if (f != INVALID_HANDLE_VALUE) CloseHandle(f);
        return fail(FAIL_IO, "cannot open the downloaded update (%lu)", GetLastError());
    }
    m = size.QuadPart ? CreateFileMappingW(f, NULL, PAGE_READONLY, 0, 0, NULL) : NULL;
    z = m ? (const uint8_t *)MapViewOfFile(m, FILE_MAP_READ, 0, 0, 0) : NULL;
    r = z ? unpackZip(z, (size_t)size.QuadPart, archiveSize) : fail(FAIL_IO, "cannot read the downloaded update (%lu)", GetLastError());
    if (z) UnmapViewOfFile(z);
    if (m) CloseHandle(m);
    CloseHandle(f);
    return r;
}

/* ---- job ---- */

/* How many archives at the start of the list an earlier run already finished. */
static uint32_t finishedBefore(void) {
    FILE *f = NULL;
    char line[128];
    uint32_t n = 0;
    if (_wfopen_s(&f, g.info, L"r") || !f) return 0;
    while (n < g.count && fgets(line, sizeof(line), f)) {
        line[strcspn(line, "\r\n")] = 0;
        if (!g.list[n].sha[0] || strcmp(line, g.list[n].sha)) break;
        n++;
    }
    fclose(f);
    return n;
}

static DWORD WINAPI job(LPVOID x) {
    uint32_t i, done = finishedBefore();
    FILE *info = NULL;
    int r = OK;
    (void)x;
    if (done) wfNote("assetdl: carrying on after %u finished archive(s)", done);
    _wfopen_s(&info, g.info, L"w");
    for (i = 0; i < g.count && r == OK; i++) {
        Archive *a = &g.list[i];
        if (i >= done) {
            int tries;
            for (tries = 1; ; tries++) {
                r = download(a);
                if ((r != FAIL_RETRY && r != FAIL_TIMEOUT) || tries == TRIES) break;
                Sleep(500 * tries);
            }
            if (r == OK) r = unpack(a->size);
            DeleteFileW(g.zip);
        }
        if (r != OK) break;
        g.before += a->size;
        if (info) { fprintf(info, "%s\n", a->sha); fflush(info); }
    }
    if (info) fclose(info);
    for (i = 0; i < g.count; i++) free(g.list[i].url);
    free(g.list);
    g.list = NULL;
    if (r == CANCELLED || g_cancel) return 0;
    if (r == OK) {
        InterlockedExchange(&g_permille, 1000);
        status("progress", "");
        status("completed", g.newest);
        wfNote("assetdl: completed %u archive(s), %s", g.count, g.newest);
    } else status(r == FAIL_TIMEOUT ? "timeout" : r == FAIL_IO ? "ioError" : "error", g_why);
    return 0;
}

/* Stop the worker; it must not outlive its context. */
void assetdl_dispose(void) {
    if (!g.thread) return;
    InterlockedExchange(&g_cancel, 1);
    closeRequest();
    WaitForSingleObject(g.thread, INFINITE);
    CloseHandle(g.thread);
    g.thread = NULL;
}

static int argPath(FREObject arg, wchar_t *out) {
    char s[PATH_CAP];
    if (!getArgStr(arg, s, sizeof(s)) || !s[0]) return 0;
    wcscpy_s(out, PATH_CAP, L"\\\\?\\");
    return MultiByteToWideChar(CP_UTF8, 0, s, -1, out + 4, PATH_CAP - 600) > 0;
}

static void start(FREContext ctx, FREObject argv[]) {
    uint32_t i, n = 0;
    assetdl_dispose();
    memset(&g, 0, sizeof(g));
    g.ctx = ctx;
    InterlockedExchange(&g_cancel, 0);
    InterlockedExchange(&g_permille, 0);
    if (FREGetArrayLength(argv[0], &n) != FRE_OK || !argPath(argv[1], g.dir) || !argPath(argv[2], g.info)) {
        status("error", "bad download request");
        return;
    }
    _snwprintf_s(g.zip, PATH_CAP, _TRUNCATE, L"%s.zip", g.info);
    CreateDirectoryW(g.dir, NULL);
    g.list = (Archive *)calloc(n ? n : 1, sizeof(Archive));
    for (i = 0; g.list && i < n; i++) {
        FREObject item = NULL, v = NULL;
        char url[PATH_CAP];
        Archive *a = &g.list[i];
        if (FREGetArrayElementAt(argv[0], i, &item) != FRE_OK ||
            FREGetObjectProperty(item, (const uint8_t *)"location", &v, NULL) != FRE_OK || !getArgStr(v, url, sizeof(url))) break;
        a->url = _strdup(url);
        if (FREGetObjectProperty(item, (const uint8_t *)"size", &v, NULL) == FRE_OK) FREGetObjectAsDouble(v, &a->size);
        if (FREGetObjectProperty(item, (const uint8_t *)"sha256", &v, NULL) == FRE_OK) getArgStr(v, a->sha, sizeof(a->sha));
        g.total += a->size;
        g.count++;
    }
    wfNote("assetdl: %u archive(s), %.0f bytes", g.count, g.total);
    if (g.count == n && g.list) g.thread = CreateThread(NULL, 0, job, NULL, 0, NULL);
    if (!g.thread) status("error", "bad download request");
}

FREObject shim_custom_dispatch(FREContext ctx, const Spec *sp, uint32_t argc, FREObject argv[]) {
    InitOnceExecuteOnce(&g_once, initOnce, NULL, NULL);
    if (strcmp(sp->name, "startDownload") == 0 && argc >= 3) start(ctx, argv);
    else if (strcmp(sp->name, "setTimeout") == 0 && argc >= 1) {
        int32_t ms = 0;
        if (FREGetObjectAsInt32(argv[0], &ms) == FRE_OK && ms > 0) g_idleMs = ms;
    } else if (strcmp(sp->name, "getProgressRatio") == 0) return retDouble(g_permille / 1000.0);
    return NULL;
}
