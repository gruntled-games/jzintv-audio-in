/*
 * ============================================================================
 *  Title:    Audio In -- the web browser source (Emscripten builds only)
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 *  In the browser, --audio-in=system means "whatever the page is listening
 *  to": the page's JavaScript captures the microphone, a music file or a
 *  browser tab with Web Audio, and hands each block to audin_web_feed() as
 *  interleaved float stereo. audin_web_rate() tells it the sample rate
 *  first. Everything runs on the browser's one thread, so there's no
 *  locking.
 * ============================================================================
 */
#include "config.h"
#include "periph/periph.h"
#include "audin/audin.h"

#ifdef __EMSCRIPTEN__
#include <emscripten.h>

static audin_t *g_web = NULL;
static int      g_rate = 48000;

EMSCRIPTEN_KEEPALIVE void audin_web_rate(int rate)
{
    if (rate > 0) g_rate = rate;
    if (g_web)    audin_set_rate(g_web, g_rate);
}

/* 1 while the page listens to the microphone (gate out the room's noise),
   0 for a music file, a tab or nothing */
static int g_noisy = 0;
EMSCRIPTEN_KEEPALIVE void audin_web_noisy(int on)
{
    g_noisy = on ? 1 : 0;
    if (g_web) { g_web->noisy = g_noisy; g_web->nfloor = 0.0; }
}

EMSCRIPTEN_KEEPALIVE void audin_web_feed(const float *lr, int frames)
{
    if (g_web && lr && frames > 0)
        audin_feed(g_web, lr, frames);
}

int audin_web_open(audin_t *a)
{
    g_web = a;
    a->noisy = g_noisy;
    audin_set_rate(a, g_rate);
    jzp_printf("audio-in: listening to the web page (%d Hz)\n", g_rate);
    return 0;
}

void audin_web_stop(void)
{
    g_web = NULL;
}

#else
typedef int audin_web_not_used;     /* (an empty file isn't valid C) */
#endif
