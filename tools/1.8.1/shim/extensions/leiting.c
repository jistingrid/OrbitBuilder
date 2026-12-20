/* com.gibits.leitingaar: the Leiting publisher SDK (login, payment, reports,
 * push, word filter). GlobalPoint's game file signs in through its own dummy
 * channel, so nothing here signs in or reports a purchase as paid. Calls that
 * return data answer with neutral values; the word filter passes text through.
 */
#include <stdlib.h>
#include "../shim_common.h"

/* The game runs JSON.parse on this and reads these keys. */
#define DEVICE_INFO \
    "{\"imei\":\"\",\"androidId\":\"\",\"oaid\":\"\",\"mac\":\"\"," \
    "\"osVer\":\"Windows\",\"terminInfo\":\"PC\"}"

const Spec g_specs[] = {
    {"init", R_VOID}, /* dynamic: emits INITCALLBACK */
    {"initGetui", R_VOID},
    {"getuiTurnOnPush", R_VOID},
    {"getuiTurnOffPush", R_VOID},
    {"registerPush", R_VOID},
    {"login", R_VOID},
    {"activate", R_VOID},
    {"pay", R_VOID},
    {"accountCenter", R_VOID},
    {"helper", R_VOID},
    {"logout", R_VOID},
    {"quit", R_VOID},
    {"loginReport", R_VOID},
    {"createRoleReport", R_VOID},
    {"levelUpReport", R_VOID},
    {"getPropertiesValue", R_STR, 0, 0, 0, "none"},
    {"getDeviceInfo", R_STR, 0, 0, 0, DEVICE_INFO},
    {"eventReport", R_VOID},
    {"showTips", R_VOID},
    {"logD", R_VOID},
    {"showPrivacy", R_VOID},
    {"showLicense", R_VOID},
    {"start", R_VOID},
    {"tapWake", R_VOID},
    {"tapComment", R_VOID},
    {"channelStore", R_VOID},
    {"showStoreReview", R_VOID},
    {"openMarketReview", R_VOID},
    {"showMicroCommunity", R_VOID},
    {"wordFilter", R_VOID}, /* dynamic: emits wordFilterCallback */
    {"startActivity", R_VOID},
    {"checkPackInfo", R_BOOL, 0},
    {"getOSVersion", R_STR, 0, 0, 0, ""},
    {NULL, 0}
};

/* Request is {"source":"<text>","type":"1|2"}; reply with result == source.
 * The text stays in its escaped form, so it is copied without decoding. */
static void wordFilter(FREContext ctx, FREObject arg) {
    static const char KEY[] = "\"source\":\"";
    uint32_t len = 0;
    const uint8_t *s = NULL;
    const char *p, *e;
    char *out;
    size_t n, cap;
    if (FREGetObjectAsUTF8(arg, &len, &s) != FRE_OK || !s) return;
    p = strstr((const char *)s, KEY);
    if (!p) { wfNote("leiting: wordFilter request without source"); return; }
    p += sizeof(KEY) - 1;
    for (e = p; *e && *e != '"'; e++)
        if (*e == '\\' && e[1]) e++;
    n = (size_t)(e - p);
    cap = n * 2 + 64;
    out = (char *)malloc(cap);
    if (!out) return;
    _snprintf_s(out, cap, _TRUNCATE,
                "{\"code\":\"1\",\"source\":\"%.*s\",\"result\":\"%.*s\"}",
                (int)n, p, (int)n, p);
    FREDispatchStatusEventAsync(ctx, (const uint8_t *)"wordFilterCallback", (const uint8_t *)out);
    free(out);
}

FREObject shim_custom_dispatch(FREContext ctx, const Spec *sp, uint32_t argc, FREObject argv[]) {
    if (strcmp(sp->name, "init") == 0)
        FREDispatchStatusEventAsync(ctx, (const uint8_t *)"INITCALLBACK", (const uint8_t *)"");
    else if (strcmp(sp->name, "wordFilter") == 0 && argc > 0)
        wordFilter(ctx, argv[0]);
    return NULL;
}
