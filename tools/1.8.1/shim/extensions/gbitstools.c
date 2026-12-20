/* com.gbitstools: TEMPORARY placeholder so a build can be packaged. readfile
 * does not read anything yet; the real version must emit a GBITSTOOLS_READFILE
 * status event with {"name":path,"text":"<hex bytes>"}.
 */
#include "../shim_common.h"

const Spec g_specs[] = {
    {"init", R_VOID},
    {"destroy", R_VOID},
    {"setlocalstore", R_VOID},
    {"readfile", R_VOID}, /* dynamic: logs the gap */
    {NULL, 0}
};

FREObject shim_custom_dispatch(FREContext ctx, const Spec *sp, uint32_t argc, FREObject argv[]) {
    char path[MAX_PATH * 2];
    (void)ctx;
    if (strcmp(sp->name, "readfile") == 0 && argc > 0 && getArgStr(argv[0], path, sizeof(path)))
        wfNote("gbitstools: readfile NOT IMPLEMENTED: %s", path);
    return NULL;
}
