/* pinball.ane.googleId: the 1.8.1 game code carries the class but never calls it. */
#include "../shim_common.h"

const Spec g_specs[] = {
    {"isSupported", R_BOOL, 0},
    {"version", R_STR, 0, 0, 0, "1.0.0-win"},
    {"implementation", R_STR, 0, 0, 0, "windows-stub"},
    {NULL, 0}
};

SHIM_CUSTOM_NONE()
