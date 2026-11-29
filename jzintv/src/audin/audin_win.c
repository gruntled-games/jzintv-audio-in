/*
 * ============================================================================
 *  Title:    Audio In -- this PC's own sound on Windows, through WASAPI
 *            loopback capture of the default output device.  Built into
 *            Windows (Vista and later): no extra driver or utility needed.
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 *  A capture thread opens the default render endpoint in shared mode with
 *  AUDCLNT_STREAMFLAGS_LOOPBACK, polls it every few milliseconds and hands
 *  the first two channels, as float stereo, to the analyser.
 *
 *  Loopback delivers no packets at all while nothing is playing, so the
 *  thread feeds silence for any gap longer than 20 ms; otherwise the
 *  registers would hold their last values when the music stops.
 *
 *  Unlike the macOS tap, this hears jzintv's own sound too.
 *
 *  COM is called through the vtables directly (p->lpVtbl->Method(p, ...)),
 *  and the GUIDs are defined here, so only ole32 is needed at link time.
 * ============================================================================
 */
#include <windows.h>
#include <objbase.h>
#include <mmreg.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <string.h>

typedef void audin_win_feed_t(void *ud, const float *lr, int frames);
int  audin_win_prepare(int *rate);
int  audin_win_go(audin_win_feed_t *feed, void *ud);
void audin_win_stop(void);

static const GUID AW_CLSID_MMDeviceEnumerator =
    { 0xBCDE0395, 0xE52F, 0x467C, { 0x8E,0x3D,0xC4,0x57,0x92,0x91,0x69,0x2E } };
static const GUID AW_IID_IMMDeviceEnumerator =
    { 0xA95664D2, 0x9614, 0x4F35, { 0xA7,0x46,0xDE,0x8D,0xB6,0x36,0x17,0xE6 } };
static const GUID AW_IID_IAudioClient =
    { 0x1CB9AD4C, 0xDBFA, 0x4C32, { 0xB1,0x78,0xC2,0xF5,0x68,0xA7,0x03,0xB2 } };
static const GUID AW_IID_IAudioCaptureClient =
    { 0xC8ADBD64, 0xE71E, 0x48A0, { 0xA4,0xDE,0x18,0x5C,0x39,0x5C,0xD3,0x17 } };
static const GUID AW_SUBTYPE_FLOAT =
    { 0x00000003, 0x0000, 0x0010, { 0x80,0x00,0x00,0xAA,0x00,0x38,0x9B,0x71 } };
static const GUID AW_SUBTYPE_PCM =
    { 0x00000001, 0x0000, 0x0010, { 0x80,0x00,0x00,0xAA,0x00,0x38,0x9B,0x71 } };

#define AW_LOOPBACK   0x00020000    /* AUDCLNT_STREAMFLAGS_LOOPBACK          */
#define AW_SILENT     0x2           /* AUDCLNT_BUFFERFLAGS_SILENT            */
#define AW_CHUNK      1024          /* frames converted at a time            */

enum { AW_F32, AW_S16, AW_S24, AW_S32 };

static HANDLE            g_thread = NULL;
static HANDLE            g_ready  = NULL;   /* thread -> prepare: set up     */
static HANDLE            g_go     = NULL;   /* go -> thread: start feeding   */
static volatile LONG     g_quit   = 0;
static volatile int      g_ok     = 0;      /* set-up result                 */
static int               g_rate   = 48000;
static audin_win_feed_t *g_feed   = NULL;
static void             *g_ud     = NULL;

static void release(IUnknown *p)
{
    if (p) p->lpVtbl->Release(p);
}

static int same_guid(const GUID *a, const GUID *b)
{
    return memcmp(a, b, sizeof(GUID)) == 0;
}

/* the sample format of the mix, or -1 when it isn't one we convert */
static int sample_kind(const WAVEFORMATEX *wf)
{
    WORD tag = wf->wFormatTag;
    if (tag == WAVE_FORMAT_EXTENSIBLE && wf->cbSize >= 22)
    {
        const WAVEFORMATEXTENSIBLE *x = (const WAVEFORMATEXTENSIBLE *)(const void *)wf;
        if (same_guid(&x->SubFormat, &AW_SUBTYPE_FLOAT)) tag = 3;   /* IEEE float */
        else if (same_guid(&x->SubFormat, &AW_SUBTYPE_PCM)) tag = WAVE_FORMAT_PCM;
        else return -1;
    }
    if (tag == 3 && wf->wBitsPerSample == 32) return AW_F32;
    if (tag == WAVE_FORMAT_PCM)
    {
        if (wf->wBitsPerSample == 16) return AW_S16;
        if (wf->wBitsPerSample == 24) return AW_S24;
        if (wf->wBitsPerSample == 32) return AW_S32;
    }
    return -1;
}

/* one sample, channel ch of frame f, as a float in -1..1 */
static float sample_at(const BYTE *data, int kind, int align, int bps,
                       UINT32 f, int ch)
{
    const BYTE *p = data + (size_t)f * (size_t)align + (size_t)ch * (size_t)bps;
    switch (kind)
    {
        case AW_F32: { float v; memcpy(&v, p, 4); return v; }
        case AW_S16: { short v; memcpy(&v, p, 2); return (float)v / 32768.0f; }
        case AW_S24:
        {
            long v = (long)p[0] | ((long)p[1] << 8) | ((long)p[2] << 16);
            if (v & 0x800000L) v -= 0x1000000L;
            return (float)v / 8388608.0f;
        }
        case AW_S32: { long v; memcpy(&v, p, 4); return (float)v / 2147483648.0f; }
        default: return 0.0f;
    }
}

static void feed_silence(UINT32 frames)
{
    static float zero[2 * AW_CHUNK];
    while (frames > 0)
    {
        UINT32 n = frames > AW_CHUNK ? AW_CHUNK : frames;
        g_feed(g_ud, zero, (int)n);
        frames -= n;
    }
}

static DWORD WINAPI capture_thread(LPVOID unused)
{
    IMMDeviceEnumerator *en  = NULL;
    IMMDevice           *dev = NULL;
    IAudioClient        *ac  = NULL;
    IAudioCaptureClient *cc  = NULL;
    WAVEFORMATEX        *wf  = NULL;
    HRESULT hr;
    int kind = -1, nch = 0, align = 0, bps = 0, started = 0;
    LARGE_INTEGER freq, last, now;
    static float buf[2 * AW_CHUNK];

    (void)unused;
    hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { SetEvent(g_ready); return 1; }

    hr = CoCreateInstance(&AW_CLSID_MMDeviceEnumerator, NULL, CLSCTX_ALL,
                          &AW_IID_IMMDeviceEnumerator, (void **)&en);
    if (SUCCEEDED(hr))
        hr = en->lpVtbl->GetDefaultAudioEndpoint(en, eRender, eConsole, &dev);
    if (SUCCEEDED(hr))
        hr = dev->lpVtbl->Activate(dev, &AW_IID_IAudioClient, CLSCTX_ALL,
                                   NULL, (void **)&ac);
    if (SUCCEEDED(hr))
        hr = ac->lpVtbl->GetMixFormat(ac, &wf);
    if (SUCCEEDED(hr))
    {
        kind  = sample_kind(wf);
        nch   = wf->nChannels;
        align = wf->nBlockAlign;
        bps   = nch > 0 ? align / nch : 0;
        if (kind < 0 || nch < 1) hr = E_FAIL;
    }
    if (SUCCEEDED(hr))      /* shared mode, 100 ms buffer (in 100 ns units) */
        hr = ac->lpVtbl->Initialize(ac, AUDCLNT_SHAREMODE_SHARED, AW_LOOPBACK,
                                    1000000, 0, wf, NULL);
    if (SUCCEEDED(hr))
        hr = ac->lpVtbl->GetService(ac, &AW_IID_IAudioCaptureClient, (void **)&cc);

    if (SUCCEEDED(hr))
    {
        g_rate = (int)wf->nSamplesPerSec;
        g_ok   = 1;
    }
    SetEvent(g_ready);

    if (g_ok)
    {
        HANDLE w[1];
        w[0] = g_go;
        while (!g_quit && WaitForMultipleObjects(1, w, FALSE, 50) == WAIT_TIMEOUT)
            ;
        if (!g_quit && SUCCEEDED(ac->lpVtbl->Start(ac)))
            started = 1;
    }

    QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&last);
    while (started && !g_quit)
    {
        UINT32 pkt = 0;
        int got = 0;

        while (SUCCEEDED(cc->lpVtbl->GetNextPacketSize(cc, &pkt)) && pkt > 0)
        {
            BYTE  *data   = NULL;
            UINT32 frames = 0, f, done;
            DWORD  flags  = 0;
            if (FAILED(cc->lpVtbl->GetBuffer(cc, &data, &frames, &flags, NULL, NULL)))
                break;
            if (flags & AW_SILENT)
                feed_silence(frames);
            else
                for (done = 0; done < frames; )
                {
                    UINT32 n = frames - done > AW_CHUNK ? AW_CHUNK : frames - done;
                    for (f = 0; f < n; f++)
                    {
                        buf[2 * f]     = sample_at(data, kind, align, bps, done + f, 0);
                        buf[2 * f + 1] = nch > 1
                                       ? sample_at(data, kind, align, bps, done + f, 1)
                                       : buf[2 * f];
                    }
                    g_feed(g_ud, buf, (int)n);
                    done += n;
                }
            cc->lpVtbl->ReleaseBuffer(cc, frames);
            got = 1;
        }

        QueryPerformanceCounter(&now);
        if (got)
            last = now;
        else
        {
            double gap = (double)(now.QuadPart - last.QuadPart) / (double)freq.QuadPart;
            if (gap >= 0.020)               /* nothing playing: feed silence */
            {
                feed_silence((UINT32)(gap * g_rate));
                last = now;
            }
        }
        Sleep(5);
    }

    if (started) ac->lpVtbl->Stop(ac);
    release((IUnknown *)cc);
    release((IUnknown *)ac);
    release((IUnknown *)dev);
    release((IUnknown *)en);
    if (wf) CoTaskMemFree(wf);
    CoUninitialize();
    return 0;
}

int audin_win_prepare(int *rate)
{
    g_quit = 0;
    g_ok   = 0;
    g_ready = CreateEventA(NULL, TRUE, FALSE, NULL);
    g_go    = CreateEventA(NULL, TRUE, FALSE, NULL);
    if (!g_ready || !g_go) { audin_win_stop(); return -1; }
    g_thread = CreateThread(NULL, 0, capture_thread, NULL, 0, NULL);
    if (!g_thread) { audin_win_stop(); return -1; }
    WaitForSingleObject(g_ready, INFINITE);
    if (!g_ok) { audin_win_stop(); return -1; }
    *rate = g_rate;
    return 0;
}

int audin_win_go(audin_win_feed_t *feed, void *ud)
{
    if (!g_thread || !g_ok) return -1;
    g_feed = feed;
    g_ud   = ud;
    SetEvent(g_go);
    return 0;
}

void audin_win_stop(void)
{
    if (g_thread)
    {
        InterlockedExchange(&g_quit, 1);
        WaitForSingleObject(g_thread, 2000);
        CloseHandle(g_thread);
        g_thread = NULL;
    }
    if (g_ready) { CloseHandle(g_ready); g_ready = NULL; }
    if (g_go)    { CloseHandle(g_go);    g_go    = NULL; }
    g_ok = 0;
}
