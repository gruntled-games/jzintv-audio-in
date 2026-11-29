/*
 * ============================================================================
 *  Title:    Audio In -- an audio analyser peripheral for jzintv
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 *  The host listens to an audio source (an input device, the computer's own
 *  sound on macOS and Windows, or a WAV file), measures it once per 1/60 second, and the
 *  Intellivision program reads the results from 16 read-only words at
 *  $00C0-$00CF.  No real Intellivision hardware has this: programs must test
 *  the two ID words first and carry on without it when they don't match
 *  (an unused address reads $FFFF in jzintv; real hardware reads whatever
 *  is left on the bus).
 *
 *  $00C0  ID      $A0D1
 *  $00C1  ID2     $5F2E (the ID, inverted)
 *  $00C2  VERSION 1
 *  $00C3  STATUS  bit 0 = signal arriving; bits 8-15 = analysis frame count
 *  $00C4  LEVEL_L 0-255 loudness, left  (decibel scale, see below)
 *  $00C5  LEVEL_R 0-255 loudness, right
 *  $00C6  NOTE_L  0-127 MIDI note matching the left channel's average
 *                 time between upward zero crossings (0 = too quiet)
 *  $00C7  NOTE_R  the same, right
 *  $00C8  ZC_L    zero crossings in the last 1/60 s, left (0-1023)
 *  $00C9  ZC_R    the same, right
 *  $00CA  LOW     0-255 loudness below about 200 Hz (both channels)
 *  $00CB  HIGH    0-255 loudness above about 2 kHz (both channels)
 *  $00CC  BEAT    counts up by one on each detected beat (onset)
 *  $00CD  LEVEL   0-255 loudness, both channels together
 *  $00CE-$00CF    0 (reserved)
 *
 *  Loudness: 255 = as loud as the recent peak (automatic gain, the default)
 *  or full scale (--audio-in-agc=0); each step down is 3/16 dB, so 0 is
 *  48 dB below.
 * ============================================================================
 */
#ifndef AUDIN_H_
#define AUDIN_H_

#include "periph/periph.h"

#define AUDIN_BASE   (0x00C0)
#define AUDIN_ID     (0xA0D1)
#define AUDIN_NREG   (16)

typedef struct audin_t
{
    periph_t    periph;             /* a peripheral on the bus               */

    /* published results: written by the analysis, read by the CPU */
    volatile uint16_t reg[AUDIN_NREG];
    volatile uint32_t frames;       /* analysis frames so far                */
    volatile uint64_t last_us;      /* host time of the last analysis frame  */

    /* analysis state (touched only by whichever thread feeds samples) */
    int         rate;               /* sample rate of the source             */
    int         win;                /* samples per analysis frame (rate/60)  */
    int         n;                  /* samples so far in this frame          */
    double      sumsq[2], lowsq, highsq;
    int         zc[2], sgn[2];
    double      t;                  /* samples since the source started      */
    double      t_up[2];            /* time of the last upward crossing      */
    double      per_sum[2];         /* upward-crossing intervals this frame  */
    int         per_n[2];
    double      lp_low, lp_hi;      /* one-pole filter states                */
    double      a_low, a_hi;        /* their coefficients                    */
    double      agc;                /* recent peak RMS                       */
    double      nfloor;             /* background noise RMS (slow minimum)   */
    int         noisy;              /* 1 = a microphone or other input: gate */
                                    /*     out its background noise          */
    int         agc_on;
    double      e_avg;              /* slow energy average (beat detection)  */
    int         since_beat;
    uint16_t    beats;

    /* sources */
    char       *spec;               /* --audio-in= argument                  */
    int         kind;               /* AUDIN_FILE, AUDIN_DEVICE, AUDIN_SYS   */
    int16_t    *file_pcm;           /* WAV source: interleaved stereo        */
    long        file_len, file_pos; /* in sample frames                      */
    void       *plat;               /* backend data                          */
} audin_t;

enum { AUDIN_NONE = 0, AUDIN_FILE, AUDIN_DEVICE, AUDIN_SYS };

/* audin.c */
int  audin_init(audin_t *a, const char *spec, int agc_on);
void audin_list(void);
void audin_feed(audin_t *a, const float *lr, int frames);  /* stereo floats */
void audin_set_rate(audin_t *a, int rate);
uint64_t audin_now_us(void);

/* backend (audin_sdl.c, or audin_none.c in builds without SDL2) */
int  audin_plat_open(audin_t *a, const char *spec);    /* 0 = ok */
void audin_plat_close(audin_t *a);
void audin_plat_list(void);

#ifdef AUDIN_MACTAP
/* audin_mac.m: the Mac's own sound through a Core Audio tap (macOS 14.2+).
   Kept free of jzintv headers: prepare makes the tap and reports its rate,
   go starts it (feed is then called on Core Audio's thread), stop ends it. */
typedef void audin_mac_feed_t(void *ud, const float *lr, int frames);
int  audin_mac_prepare(int *rate);                  /* 0 = ok */
int  audin_mac_go(audin_mac_feed_t *feed, void *ud); /* 0 = ok */
void audin_mac_stop(void);
#endif

#ifdef __EMSCRIPTEN__
/* audin_web.c: the web page's sound (microphone, music file or tab), fed in
   by the page's JavaScript through audin_web_feed() */
int  audin_web_open(audin_t *a);                     /* 0 = ok */
void audin_web_stop(void);
#endif

#ifdef AUDIN_WINLOOP
/* audin_win.c: this PC's own sound through WASAPI loopback (Windows).
   Same shape as the macOS calls: feed is called on a capture thread. */
typedef void audin_win_feed_t(void *ud, const float *lr, int frames);
int  audin_win_prepare(int *rate);                  /* 0 = ok */
int  audin_win_go(audin_win_feed_t *feed, void *ud); /* 0 = ok */
void audin_win_stop(void);
#endif

#endif
