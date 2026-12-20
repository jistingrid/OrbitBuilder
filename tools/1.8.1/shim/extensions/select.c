/* Selects exactly one extension translation unit for this DLL. */
#if defined(EXT_GOOGLEID)
#include "googleid.c"
#elif defined(EXT_GPLAY)
#include "gplay.c"
#elif defined(EXT_FREKOTLIN)
#include "frekotlin.c"
#elif defined(EXT_LEITING)
#include "leiting.c"
#elif defined(EXT_GBITSTOOLS)
#include "gbitstools.c"
#elif defined(EXT_ASSETDL)
#include "assetdl.c"
#else
#error "Define exactly one EXT_* before compiling extensions/select.c."
#endif
