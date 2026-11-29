/*
 * ============================================================================
 *  Title:    Audio In -- SDL2 capture backend (input devices), plus the
 *            "system" source: audin_mac.m (macOS), audin_win.c (Windows),
 *            or a PulseAudio/PipeWire "Monitor of" source (Linux)
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 */
#include "config.h"
#include "sdl_jzintv.h"
#include "periph/periph.h"
#include "audin/audin.h"

#if defined(USE_SDL2)

#ifdef AUDIN_MACTAP
LOCAL void audin_mac_cb(void *ud, const float *lr, int frames)
{
    audin_feed((audin_t *)ud, lr, frames);
}

LOCAL int audin_mac_open(audin_t *a)
{
    int rate = 48000;
    if (audin_mac_prepare(&rate)) return -1;
    audin_set_rate(a, rate);
    if (audin_mac_go(audin_mac_cb, a)) { audin_mac_stop(); return -1; }
    jzp_printf("audio-in: listening to this Mac's sound (%d Hz)\n", rate);
    return 0;
}
#endif

#ifdef AUDIN_WINLOOP
LOCAL void audin_win_cb(void *ud, const float *lr, int frames)
{
    audin_feed((audin_t *)ud, lr, frames);
}

LOCAL int audin_win_open(audin_t *a)
{
    int rate = 48000;
    if (audin_win_prepare(&rate)) return -1;
    audin_set_rate(a, rate);
    if (audin_win_go(audin_win_cb, a)) { audin_win_stop(); return -1; }
    jzp_printf("audio-in: listening to this PC's sound (%d Hz)\n", rate);
    return 0;
}
#endif

typedef struct { SDL_AudioDeviceID dev; } audin_sdl_t;

/* SDL calls this on its own thread with float stereo samples */
LOCAL void audin_sdl_cb(void *ud, Uint8 *stream, int len)
{
    audin_t *const a = (audin_t *)ud;
    audin_feed(a, (const float *)stream, len / (int)(2 * sizeof(float)));
}

LOCAL int audin_sdl_ready(void)
{
    if (!(SDL_WasInit(SDL_INIT_AUDIO) & SDL_INIT_AUDIO) &&
        SDL_InitSubSystem(SDL_INIT_AUDIO) < 0)
    {
        fprintf(stderr, "audio-in: SDL audio failed: %s\n", SDL_GetError());
        return 0;
    }
    return 1;
}

/* the capture device whose number or name matches spec; NULL = default */
LOCAL const char *audin_sdl_pick(const char *spec, int *found)
{
    int i, n = SDL_GetNumAudioDevices(1);
    char *end;
    long idx;

    *found = 1;
    if (!strcmp(spec, "default") || !*spec)
        return NULL;
    idx = strtol(spec, &end, 10);
    if (!*end && idx >= 1 && idx <= n)
        return SDL_GetAudioDeviceName((int)idx - 1, 1);
    for (i = 0; i < n; i++)                         /* exact name, then part */
    {
        const char *nm = SDL_GetAudioDeviceName(i, 1);
        if (nm && !strcmp(nm, spec)) return nm;
    }
    for (i = 0; i < n; i++)
    {
        const char *nm = SDL_GetAudioDeviceName(i, 1);
        const char *p, *q;
        if (!nm) continue;
        for (p = nm; *p; p++)                       /* case-blind search */
        {
            for (q = spec; *q && p[q - spec] &&
                 tolower((unsigned char)p[q - spec]) == tolower((unsigned char)*q); q++)
                ;
            if (!*q) return nm;
        }
    }
    *found = 0;
    return NULL;
}

int audin_plat_open(audin_t *a, const char *spec)
{
    SDL_AudioSpec want, have;
    const char *name;
    int found;
    audin_sdl_t *s;

#ifdef AUDIN_MACTAP
    if (a->kind == AUDIN_SYS)
        return audin_mac_open(a);
#endif
#ifdef AUDIN_WINLOOP
    if (a->kind == AUDIN_SYS)
        return audin_win_open(a);
#endif
#ifdef __EMSCRIPTEN__
    if (a->kind == AUDIN_SYS)
        return audin_web_open(a);
#endif
    if (!audin_sdl_ready()) return -1;
    if (a->kind == AUDIN_SYS)
    {
#ifdef __linux__
        /* PulseAudio / PipeWire: the computer's own sound is a "Monitor of"
           source (plat_sdl.c asks SDL to list them) */
        name = audin_sdl_pick("Monitor of", &found);
        if (!found)
#endif
        {
            fprintf(stderr, "audio-in: 'system' (this computer's own sound) "
                            "isn't available here. Pick an input device:\n");
            audin_list();
            return -1;
        }
    } else
        name = audin_sdl_pick(spec, &found);
    if (!found)
    {
        fprintf(stderr, "audio-in: no input device matches '%s'.\n", spec);
        audin_list();
        return -1;
    }

    memset(&want, 0, sizeof(want));
    want.freq     = 48000;
    want.format   = AUDIO_F32SYS;
    want.channels = 2;
    want.samples  = 512;
    want.callback = audin_sdl_cb;
    want.userdata = a;

    if (!(s = CALLOC(audin_sdl_t, 1))) return -1;
    /* allow any rate, but insist on float stereo so the callback is simple */
    s->dev = SDL_OpenAudioDevice(name, 1, &want, &have,
                                 SDL_AUDIO_ALLOW_FREQUENCY_CHANGE);
    if (!s->dev)
    {
        fprintf(stderr, "audio-in: SDL could not open '%s': %s\n",
                name ? name : "the default input", SDL_GetError());
        free(s);
        return -1;
    }
    audin_set_rate(a, have.freq);
    a->plat = s;
    SDL_PauseAudioDevice(s->dev, 0);
    jzp_printf("audio-in: listening to '%s' (%d Hz)\n",
               name ? name : "the default input device", have.freq);
    return 0;
}

void audin_plat_close(audin_t *a)
{
#ifdef AUDIN_MACTAP
    if (a->kind == AUDIN_SYS) { audin_mac_stop(); return; }
#endif
#ifdef AUDIN_WINLOOP
    if (a->kind == AUDIN_SYS) { audin_win_stop(); return; }
#endif
#ifdef __EMSCRIPTEN__
    if (a->kind == AUDIN_SYS) { audin_web_stop(); return; }
#endif
    if (a->plat)
    {
        audin_sdl_t *s = (audin_sdl_t *)a->plat;
        SDL_CloseAudioDevice(s->dev);
        free(s);
        a->plat = NULL;
    }
}

void audin_plat_list(void)
{
    int i, n;
#ifdef AUDIN_MACTAP
    jzp_printf("  system           this Mac's own sound (everything playing; "
               "macOS 14.2 or later)\n");
#endif
#ifdef AUDIN_WINLOOP
    jzp_printf("  system           this PC's own sound (everything playing, "
               "jzintv included)\n");
#endif
    if (!audin_sdl_ready()) return;
    n = SDL_GetNumAudioDevices(1);
#if defined(__linux__) && !defined(AUDIN_MACTAP) && !defined(AUDIN_WINLOOP)
    {
        int f = 0;
        audin_sdl_pick("Monitor of", &f);
        if (f)
            jzp_printf("  system           this computer's own sound (the first "
                       "\"Monitor of\" source)\n");
    }
#endif
    jzp_printf("  default          the default input device\n");
    for (i = 0; i < n; i++)
        jzp_printf("  %-3d              %s\n", i + 1, SDL_GetAudioDeviceName(i, 1));
    if (n <= 0)
        jzp_printf("  (no input devices found)\n");
}

#else  /* not SDL2: only WAV files */

int  audin_plat_open(audin_t *a, const char *spec)
{
    UNUSED(a);
    fprintf(stderr, "audio-in: '%s': this build can only read WAV files "
                    "(file:<path.wav>).\n", spec);
    return -1;
}
void audin_plat_close(audin_t *a) { UNUSED(a); }
void audin_plat_list(void) { }

#endif
