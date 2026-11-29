/*
 * ============================================================================
 *  Title:    Audio In -- this Mac's own sound, through a Core Audio process
 *            tap (macOS 14.2 and later). No loopback driver needed.
 *  Author:   Gruntled Games patch to jzintv (GPL, like the rest of jzintv)
 * ============================================================================
 *  A global stereo tap of everything playing, except jzintv itself (so a
 *  game's own sound doesn't feed back), is put in a private aggregate
 *  device; its IOProc hands the samples to the analyser.  macOS asks for
 *  "System Audio Recording" permission the first time (for the app that
 *  started jzintv: Terminal, or a launcher with NSAudioCaptureUsageDescription
 *  in its Info.plist).  Built with -fobjc-arc.
 * ============================================================================
 */
#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#include <unistd.h>
#include <string.h>

typedef void audin_mac_feed_t(void *ud, const float *lr, int frames);
int  audin_mac_prepare(int *rate);
int  audin_mac_go(audin_mac_feed_t *feed, void *ud);
void audin_mac_stop(void);

static AudioObjectID         g_tap  = kAudioObjectUnknown;
static AudioObjectID         g_agg  = kAudioObjectUnknown;
static AudioDeviceIOProcID   g_proc = NULL;
static CATapDescription     *g_desc = nil;
static audin_mac_feed_t     *g_feed = NULL;
static void                 *g_ud   = NULL;

static AudioObjectPropertyAddress prop(AudioObjectPropertySelector sel)
{
    AudioObjectPropertyAddress a = { sel, kAudioObjectPropertyScopeGlobal,
                                     kAudioObjectPropertyElementMain };
    return a;
}

/* the UID of the default output device (the aggregate's clock) */
static NSString *default_output_uid(void)
{
    AudioObjectPropertyAddress a = prop(kAudioHardwarePropertyDefaultSystemOutputDevice);
    AudioObjectID dev = kAudioObjectUnknown;
    UInt32 sz = sizeof(dev);
    CFStringRef uid = NULL;
    if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &a, 0, NULL, &sz, &dev) || !dev)
        return nil;
    a = prop(kAudioDevicePropertyDeviceUID);
    sz = sizeof(uid);
    if (AudioObjectGetPropertyData(dev, &a, 0, NULL, &sz, &uid) || !uid)
        return nil;
    return (__bridge_transfer NSString *)uid;
}

int audin_mac_prepare(int *rate)
{
    if (@available(macOS 14.2, *))
    {
        AudioObjectPropertyAddress a;
        AudioObjectID me = kAudioObjectUnknown;
        pid_t pid = getpid();
        UInt32 sz = sizeof(me);
        OSStatus st;
        NSArray *exclude = @[];
        NSString *out_uid;
        NSMutableDictionary *agg;
        AudioStreamBasicDescription fmt;

        /* leave jzintv's own sound out of the tap */
        a = prop(kAudioHardwarePropertyTranslatePIDToProcessObject);
        if (!AudioObjectGetPropertyData(kAudioObjectSystemObject, &a,
                                        sizeof(pid), &pid, &sz, &me) &&
            me != kAudioObjectUnknown)
            exclude = @[ @(me) ];

        g_desc = [[CATapDescription alloc] initStereoGlobalTapButExcludeProcesses:exclude];
        g_desc.name = @"jzintv audio in";
        g_desc.privateTap = YES;
        g_desc.muteBehavior = CATapUnmuted;     /* you still hear everything */

        st = AudioHardwareCreateProcessTap(g_desc, &g_tap);
        if (st || g_tap == kAudioObjectUnknown)
        {
            fprintf(stderr, "audio-in: could not create the system audio tap "
                            "(error %d).\n", (int)st);
            g_desc = nil;
            return -1;
        }

        agg = [@{
            @kAudioAggregateDeviceNameKey:         @"jzintv audio in",
            @kAudioAggregateDeviceUIDKey:          [[NSUUID UUID] UUIDString],
            @kAudioAggregateDeviceIsPrivateKey:    @YES,
            @kAudioAggregateDeviceIsStackedKey:    @NO,
            @kAudioAggregateDeviceTapAutoStartKey: @YES,
            @kAudioAggregateDeviceTapListKey: @[ @{
                @kAudioSubTapUIDKey:               [[g_desc UUID] UUIDString],
                @kAudioSubTapDriftCompensationKey: @YES } ],
        } mutableCopy];
        out_uid = default_output_uid();
        if (out_uid)
        {
            agg[@kAudioAggregateDeviceMainSubDeviceKey] = out_uid;
            agg[@kAudioAggregateDeviceSubDeviceListKey] =
                @[ @{ @kAudioSubDeviceUIDKey: out_uid } ];
        }
        st = AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)agg, &g_agg);
        if (st || g_agg == kAudioObjectUnknown)
        {
            fprintf(stderr, "audio-in: could not create the capture device "
                            "(error %d).\n", (int)st);
            audin_mac_stop();
            return -1;
        }

        a = prop(kAudioTapPropertyFormat);
        sz = sizeof(fmt);
        memset(&fmt, 0, sizeof(fmt));
        if (!AudioObjectGetPropertyData(g_tap, &a, 0, NULL, &sz, &fmt) &&
            fmt.mSampleRate > 0)
            *rate = (int)fmt.mSampleRate;
        if (fmt.mFormatID && (fmt.mFormatID != kAudioFormatLinearPCM ||
                              !(fmt.mFormatFlags & kAudioFormatFlagIsFloat) ||
                              fmt.mBitsPerChannel != 32))
            fprintf(stderr, "audio-in: unexpected tap format; expecting 32-bit "
                            "float.\n");
        return 0;
    }
    fprintf(stderr, "audio-in: 'system' needs macOS 14.2 or later.\n");
    return -1;
}

int audin_mac_go(audin_mac_feed_t *feed, void *ud)
{
    OSStatus st;
    g_feed = feed;
    g_ud   = ud;
    st = AudioDeviceCreateIOProcIDWithBlock(&g_proc, g_agg, NULL,
        ^(const AudioTimeStamp *now, const AudioBufferList *in,
          const AudioTimeStamp *in_time, AudioBufferList *out,
          const AudioTimeStamp *out_time)
        {
            static float lr[2 * 1024];
            UInt32 frames, done = 0, i;
            (void)now; (void)in_time; (void)out; (void)out_time;
            if (!in || in->mNumberBuffers == 0 || !g_feed) return;

            if (in->mNumberBuffers == 1)        /* interleaved, 1 or 2 channels */
            {
                const float *s = (const float *)in->mBuffers[0].mData;
                UInt32 ch = in->mBuffers[0].mNumberChannels ? in->mBuffers[0].mNumberChannels : 1;
                frames = in->mBuffers[0].mDataByteSize / (UInt32)(sizeof(float) * ch);
                while (done < frames)
                {
                    UInt32 n = frames - done > 1024 ? 1024 : frames - done;
                    for (i = 0; i < n; i++)
                    {
                        const float *f = s + (done + i) * ch;
                        lr[2 * i]     = f[0];
                        lr[2 * i + 1] = ch > 1 ? f[1] : f[0];
                    }
                    g_feed(g_ud, lr, (int)n);
                    done += n;
                }
            } else                              /* one buffer per channel */
            {
                const float *l = (const float *)in->mBuffers[0].mData;
                const float *r = (const float *)in->mBuffers[1].mData;
                frames = in->mBuffers[0].mDataByteSize / sizeof(float);
                while (done < frames)
                {
                    UInt32 n = frames - done > 1024 ? 1024 : frames - done;
                    for (i = 0; i < n; i++)
                    {
                        lr[2 * i]     = l[done + i];
                        lr[2 * i + 1] = r[done + i];
                    }
                    g_feed(g_ud, lr, (int)n);
                    done += n;
                }
            }
        });
    if (st || !g_proc)
    {
        fprintf(stderr, "audio-in: could not attach to the capture device "
                        "(error %d).\n", (int)st);
        return -1;
    }
    st = AudioDeviceStart(g_agg, g_proc);
    if (st)
    {
        fprintf(stderr, "audio-in: could not start capturing (error %d). Is "
                        "System Audio Recording allowed in System Settings > "
                        "Privacy & Security?\n", (int)st);
        return -1;
    }
    return 0;
}

void audin_mac_stop(void)
{
    if (g_agg != kAudioObjectUnknown && g_proc)
    {
        AudioDeviceStop(g_agg, g_proc);
        AudioDeviceDestroyIOProcID(g_agg, g_proc);
    }
    g_proc = NULL;
    if (g_agg != kAudioObjectUnknown)
        AudioHardwareDestroyAggregateDevice(g_agg);
    g_agg = kAudioObjectUnknown;
    if (@available(macOS 14.2, *))
    {
        if (g_tap != kAudioObjectUnknown)
            AudioHardwareDestroyProcessTap(g_tap);
    }
    g_tap  = kAudioObjectUnknown;
    g_desc = nil;
    g_feed = NULL;
}
