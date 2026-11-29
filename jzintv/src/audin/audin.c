/*
 * ============================================================================
 *  Title:    Audio In -- an audio analyser peripheral for jzintv
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 *  See audin.h for the register map.  This file holds the peripheral, the
 *  analysis, and the WAV file source (which is driven by emulated time, so
 *  it gives the same results on every run: useful for testing).
 * ============================================================================
 */
#include "config.h"
#include "periph/periph.h"
#include "audin/audin.h"
#include <math.h>
#include <sys/time.h>

uint64_t audin_now_us(void)
{
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return (uint64_t)tv.tv_sec * 1000000u + (uint64_t)tv.tv_usec;
}

/* ======================================================================== */
/*  The CPU's view: 16 read-only words.                                     */
/* ======================================================================== */
LOCAL uint32_t audin_read(periph_t *const per, periph_t *const req,
                          const uint32_t addr, const uint32_t data)
{
    audin_t *const a = PERIPH_AS(audin_t, per);
    UNUSED(req);
    UNUSED(data);
    if (addr >= AUDIN_NREG)
        return ~0U;
    if (addr == 3)
    {
        uint32_t st = (a->frames & 0xFF) << 8;
        if (a->kind == AUDIN_FILE)
            st |= 1;
        else if (a->last_us && audin_now_us() - a->last_us < 500000)
            st |= 1;
        return st;
    }
    return a->reg[addr];
}

LOCAL void audin_write(periph_t *const per, periph_t *const req,
                       const uint32_t addr, const uint32_t data)
{
    UNUSED(per); UNUSED(req); UNUSED(addr); UNUSED(data);
}

/* ======================================================================== */
/*  The WAV source moves on 1/60 s of sound per 1/60 s of emulated time.    */
/* ======================================================================== */
LOCAL uint32_t audin_tick(periph_t *const per, uint32_t len)
{
    audin_t *const a = PERIPH_AS(audin_t, per);
    float buf[2 * 2048];
    int todo, i;

    if (a->kind != AUDIN_FILE || !a->file_pcm || a->file_len <= 0)
        return len;

    todo = a->win;
    while (todo > 0)
    {
        int chunk = todo > 2048 ? 2048 : todo;
        for (i = 0; i < chunk; i++)
        {
            const int16_t *s = a->file_pcm + 2 * a->file_pos;
            buf[2 * i]     = s[0] / 32768.0f;
            buf[2 * i + 1] = s[1] / 32768.0f;
            if (++a->file_pos >= a->file_len)
                a->file_pos = 0;                    /* loop */
        }
        audin_feed(a, buf, chunk);
        todo -= chunk;
    }
    return len;
}

LOCAL void audin_dtor(periph_t *const per)
{
    audin_t *const a = PERIPH_AS(audin_t, per);
    if (a->kind == AUDIN_DEVICE || a->kind == AUDIN_SYS)
        audin_plat_close(a);
    CONDFREE(a->file_pcm);
    CONDFREE(a->spec);
}

/* ======================================================================== */
/*  Analysis                                                                */
/* ======================================================================== */
void audin_set_rate(audin_t *a, int rate)
{
    a->rate  = rate > 0 ? rate : 48000;
    a->win   = a->rate / 60;
    a->n     = 0;
    a->a_low = 1.0 - exp(-2.0 * M_PI * 200.0  / a->rate);
    a->a_hi  = 1.0 - exp(-2.0 * M_PI * 2000.0 / a->rate);
}

LOCAL int to_level(double rms, double ref)
{
    double db;
    int v;
    if (rms <= 1e-9) return 0;
    db = 20.0 * log10(rms / ref);
    v = (int)floor(255.0 + db * 16.0 / 3.0 + 0.5);
    return v < 0 ? 0 : v > 255 ? 255 : v;
}

LOCAL int to_note(audin_t *a, int c, int level)
{
    double f;
    int note;
    if (a->per_n[c] < 1 || a->per_sum[c] <= 0 || level < 40) return 0;
    f = a->rate * a->per_n[c] / a->per_sum[c];         /* cycles per second */
    note = (int)floor(69.0 + 12.0 * log2(f / 440.0) + 0.5);
    return note < 1 ? 1 : note > 127 ? 127 : note;
}

LOCAL void audin_publish(audin_t *a)
{
    const int n = a->n;
    double rl = sqrt(a->sumsq[0] / n), rr = sqrt(a->sumsq[1] / n);
    double rm = sqrt((a->sumsq[0] + a->sumsq[1]) / (2.0 * n));
    double rlow = sqrt(a->lowsq / n), rhigh = sqrt(a->highsq / n);
    double e = rm * rm, ref;
    int ll, lr;

    /* automatic gain: follow the recent peak, falling 6 dB in about 4 s */
    a->agc = rm > a->agc ? rm : a->agc * 0.99712;

    /* background noise, for microphones and other input devices (a.noisy):
       the quietest recent level, starting from the first sound heard. It
       rises about 2 dB a second while the sound stays within 10 dB of it
       (noise wobbles that little), and only about 0.2 dB a second otherwise,
       so it learns a noisier room without swallowing music. Anything within
       6 dB of it, or below -54 dBFS, counts as silence, and the gain never
       treats the hiss as full volume. Clean sources (a file, the computer's
       own sound) skip this: there the first sound heard is the music.
       For every source, nothing below -40 dBFS is treated as full volume. */
    if (a->noisy && rm > 0.0)
    {
        if (a->nfloor <= 0.0 || rm < a->nfloor)
            a->nfloor = rm;
        else
            a->nfloor *= rm < a->nfloor * 3.16 ? 1.004 : 1.0004;
    }
    if (a->agc_on)
    {
        ref = a->agc;
        if (ref < 0.01) ref = 0.01;
        if (a->noisy)
        {
            if (ref < a->nfloor * 10.0) ref = a->nfloor * 10.0;
            if (rm < a->nfloor * 2.0 || rm < 0.002)
                rl = rr = rm = rlow = rhigh = 0.0;  /* just the room: silence */
        }
    } else
        ref = 1.0;

    ll = to_level(rl, ref);
    lr = to_level(rr, ref);

    /* beat: a jump well above the slow average */
    a->since_beat++;
    if (e > 1.8 * a->e_avg && rm > ref * 0.25 && a->since_beat > 8)
    {
        a->beats++;
        a->since_beat = 0;
    }
    a->e_avg = 0.95 * a->e_avg + 0.05 * e;

    a->reg[4]  = ll;
    a->reg[5]  = lr;
    a->reg[6]  = to_note(a, 0, ll);
    a->reg[7]  = to_note(a, 1, lr);
    a->reg[8]  = a->zc[0] > 1023 ? 1023 : a->zc[0];
    a->reg[9]  = a->zc[1] > 1023 ? 1023 : a->zc[1];
    a->reg[10] = to_level(rlow, ref);
    a->reg[11] = to_level(rhigh, ref);
    a->reg[12] = a->beats;
    a->reg[13] = to_level(rm, ref);
    a->frames++;
    a->last_us = audin_now_us();

    a->sumsq[0] = a->sumsq[1] = a->lowsq = a->highsq = 0;
    a->zc[0] = a->zc[1] = 0;
    a->per_sum[0] = a->per_sum[1] = 0;
    a->per_n[0] = a->per_n[1] = 0;
    a->n = 0;
}

/* lr: interleaved stereo floats (-1..1); called from any one thread */
void audin_feed(audin_t *a, const float *lr, int frames)
{
    int i, c;
    double th = 0.05 * (a->agc_on ? (a->agc > 0.003 ? a->agc : 0.003) : 0.05);

    for (i = 0; i < frames; i++)
    {
        double m;
        for (c = 0; c < 2; c++)
        {
            double x = lr[2 * i + c];
            a->sumsq[c] += x * x;
            if (x > th && a->sgn[c] <= 0)       /* upward: time the cycle */
            {
                double dt = a->t - a->t_up[c];
                if (a->sgn[c] < 0 && a->t_up[c] > 0 && dt < a->rate / 20.0)
                {                               /* (down to 20 Hz)        */
                    a->per_sum[c] += dt;
                    a->per_n[c]++;
                }
                a->t_up[c] = a->t;
                a->sgn[c] =  1; a->zc[c]++;
            }
            else if (x < -th && a->sgn[c] >= 0) { a->sgn[c] = -1; a->zc[c]++; }
        }
        m = 0.5 * (lr[2 * i] + lr[2 * i + 1]);
        a->lp_low += a->a_low * (m - a->lp_low);
        a->lp_hi  += a->a_hi  * (m - a->lp_hi);
        a->lowsq  += a->lp_low * a->lp_low;
        a->highsq += (m - a->lp_hi) * (m - a->lp_hi);
        a->t += 1.0;
        if (++a->n >= a->win)
            audin_publish(a);
    }
}

/* ======================================================================== */
/*  WAV files: 16-bit PCM or 32-bit float, mono or stereo, any rate.        */
/* ======================================================================== */
LOCAL uint32_t rd32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
LOCAL uint16_t rd16(const uint8_t *p) { return p[0] | p[1] << 8; }

LOCAL int audin_load_wav(audin_t *a, const char *path)
{
    FILE *f = fopen(path, "rb");
    uint8_t *buf, *p, *end;
    long size;
    int fmt = 0, ch = 0, bits = 0, rate = 0;
    const uint8_t *data = NULL;
    uint32_t dlen = 0;
    long i, frames;

    if (!f) { fprintf(stderr, "audio-in: can't open '%s'\n", path); return -1; }
    fseek(f, 0, SEEK_END); size = ftell(f); fseek(f, 0, SEEK_SET);
    buf = (uint8_t *)malloc(size > 0 ? size : 1);
    if (!buf || fread(buf, 1, size, f) != (size_t)size)
    { fclose(f); CONDFREE(buf); fprintf(stderr, "audio-in: can't read '%s'\n", path); return -1; }
    fclose(f);

    if (size < 12 || memcmp(buf, "RIFF", 4) || memcmp(buf + 8, "WAVE", 4))
    { free(buf); fprintf(stderr, "audio-in: '%s' is not a WAV file\n", path); return -1; }

    p = buf + 12; end = buf + size;
    while (p + 8 <= end)
    {
        uint32_t clen = rd32(p + 4);
        const uint8_t *body = p + 8;
        if (body + clen > end) clen = (uint32_t)(end - body);
        if (!memcmp(p, "fmt ", 4) && clen >= 16)
        {
            fmt  = rd16(body);
            ch   = rd16(body + 2);
            rate = (int)rd32(body + 4);
            bits = rd16(body + 14);
            if (fmt == 0xFFFE && clen >= 26) fmt = rd16(body + 24);  /* extensible */
        } else if (!memcmp(p, "data", 4))
        {
            data = body; dlen = clen;
        }
        p = (uint8_t *)body + clen + (clen & 1);
    }
    if (!data || (ch != 1 && ch != 2) ||
        !((fmt == 1 && bits == 16) || (fmt == 3 && bits == 32)))
    {
        free(buf);
        fprintf(stderr, "audio-in: '%s' must be 16-bit PCM or 32-bit float, "
                        "mono or stereo\n", path);
        return -1;
    }
    frames = dlen / (ch * bits / 8);
    a->file_pcm = (int16_t *)malloc(sizeof(int16_t) * 2 * (frames ? frames : 1));
    if (!a->file_pcm) { free(buf); return -1; }
    for (i = 0; i < frames; i++)
    {
        int c;
        for (c = 0; c < 2; c++)
        {
            int cc = ch == 2 ? c : 0;
            const uint8_t *s = data + (i * ch + cc) * (bits / 8);
            int16_t v;
            if (fmt == 1) v = (int16_t)rd16(s);
            else
            {
                union { uint32_t u; float f; } u;
                u.u = rd32(s);
                v = (int16_t)(u.f > 1.0f ? 32767 : u.f < -1.0f ? -32768 : u.f * 32767.0f);
            }
            a->file_pcm[2 * i + c] = v;
        }
    }
    free(buf);
    a->file_len = frames;
    a->file_pos = 0;
    audin_set_rate(a, rate);
    jzp_printf("audio-in: playing '%s' into the analyser (%ld frames, %d Hz, "
               "%d channel%s, looped)\n", path, frames, rate, ch, ch > 1 ? "s" : "");
    return 0;
}

/* ======================================================================== */
/*  AUDIN_INIT -- spec is "file:<path.wav>", "system", "default", a device  */
/*  number from --audio-in-list, or part of a device's name.                */
/* ======================================================================== */
int audin_init(audin_t *a, const char *spec, int agc_on)
{
    memset((void *)a, 0, sizeof(*a));
    a->spec   = strdup(spec);
    a->agc_on = agc_on;
    a->reg[0] = AUDIN_ID;
    a->reg[1] = (uint16_t)(~AUDIN_ID & 0xFFFF);
    a->reg[2] = 1;
    audin_set_rate(a, 48000);

    a->periph.read      = audin_read;
    a->periph.write     = audin_write;
    a->periph.peek      = audin_read;
    a->periph.poke      = audin_write;
    a->periph.tick      = audin_tick;
    a->periph.min_tick  = PERIPH_HZ(60);
    a->periph.max_tick  = PERIPH_HZ(60);
    a->periph.addr_base = AUDIN_BASE;
    a->periph.addr_mask = 0x000F;
    a->periph.dtor      = audin_dtor;

    if (!strncmp(spec, "file:", 5))
    {
        a->kind = AUDIN_FILE;
        return audin_load_wav(a, spec + 5);
    }
    a->kind = strcmp(spec, "system") ? AUDIN_DEVICE : AUDIN_SYS;
    a->noisy = a->kind == AUDIN_DEVICE;     /* input devices hear the room too */
    if (audin_plat_open(a, spec))
    {
        a->kind = AUDIN_NONE;           /* keep the registers: no signal     */
        fprintf(stderr, "audio-in: could not open '%s'. The program will see "
                        "the analyser, but no signal.\n", spec);
    }
    return 0;
}

void audin_list(void)
{
    jzp_init(0, stdout, NULL, NULL);    /* may run before cfg_init sets it */
    jzp_printf("Audio sources for --audio-in:\n");
    audin_plat_list();
    jzp_printf("  file:<path.wav>  a WAV file, looped (16-bit PCM or 32-bit float)\n");
}
