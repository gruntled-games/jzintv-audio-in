/* Audio In backend for builds without SDL2 (jzintv_batch, SDL1): WAV files only. */
#undef USE_SDL2
#include "config.h"
#include "periph/periph.h"
#include "audin/audin.h"

int  audin_plat_open(audin_t *a, const char *spec)
{
    UNUSED(a);
    fprintf(stderr, "audio-in: '%s': this build can only read WAV files "
                    "(file:<path.wav>).\n", spec);
    return -1;
}
void audin_plat_close(audin_t *a) { UNUSED(a); }
void audin_plat_list(void) { }
