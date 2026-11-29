# Audio In for Intellivision programs

jzintv with Audio In measures its sound source 60 times a second. An Intellivision program reads
the results from 16 words at `$00C0-$00CF`. That's enough to make a game, a title screen or a
visualiser react to music. Chroma Organ's LINE IN mode is the worked example: see
`chroma_organ/src/chroma.asm`.

## The registers
All are read-only.

| Address | Name | Holds |
|---|---|---|
| `$00C0` | ID | `$A0D1` |
| `$00C1` | ID2 | `$5F2E` |
| `$00C2` | VERSION | 1 |
| `$00C3` | STATUS | Bit 0 = signal arriving. Bits 8-15 = analysis frame count. |
| `$00C4` / `$00C5` | LEVEL_L / LEVEL_R | Loudness 0-255. 255 = the recent peak; each step is 3/16 dB. |
| `$00C6` / `$00C7` | NOTE_L / NOTE_R | MIDI note 0-127, from the time between zero crossings. 0 = too quiet. |
| `$00C8` / `$00C9` | ZC_L / ZC_R | Zero crossings in the last 1/60 s. |
| `$00CA` / `$00CB` | LOW / HIGH | Loudness below about 200 Hz / above about 2 kHz. |
| `$00CC` | BEAT | Counts up on each detected beat. |
| `$00CD` | LEVEL | Loudness of both channels together. |

## Check before you use it
Read both ID words first, and only use the analyser if both match.
- Ordinary jzintv reads `$FFFF` here.
- Real hardware and other emulators have no analyser and return whatever is left on the bus.

So a program that uses Audio In has to work without it too. Chroma Organ checks once at start-up,
and only offers LINE IN when both words match.

## How the numbers behave
- **Levels** are measured against the recent peak (automatic gain), so quiet and loud sources
  both use the full 0-255 range. `--audio-in-agc=0` turns that off. Nothing quieter than -40 dBFS
  counts as full volume.
- **Microphones and other input devices** hear the room too, so for them Audio In learns the
  background noise (hiss, a fan) and treats it as silence: anything within 6 dB of it, or below
  -54 dBFS, reads as 0. A file or the computer's own sound skips this, since it has no room noise.
- **Notes** come from zero crossings, so they're clearest for a single melody line or a solo
  instrument. Busy mixes still give a note, but it wanders.
- **BEAT** ticks when the overall loudness jumps well above its recent average, at most about
  7 times a second: drum hits and strong accents.

## Testing with a known sound
`test/test_notes.wav` is 8 seconds of known notes: the left channel plays C5, E5, G5 and C6, the
right channel plays C3 and G2, and then there's a second of silence. Run jzintv with
`--audio-in=file:test/test_notes.wav` to read them in step with the emulation: the same frames get
the same numbers every time, which makes it good for automated tests.
