# Chroma Organ v0.4

A music light show for the Intellivision. The cartridge plays its own music and draws pulsing,
colour-shifting shapes from every note. Play along on the disc and side buttons, or stop the music
and play the whole show yourself.

The louder a note, the bigger its shape. Each of the 12 notes of the scale has its own colour, going
round the colour wheel.

**Line In:** in jzintv with Audio In (Windows or Mac), the show follows real sound instead:
whatever the computer is playing, a microphone, or any other input device.

Published by Gruntled Games. Chroma Organ is a working title.

## Files
| File | For |
|---|---|
| `chroma_organ_v0_4.rom` | jzintv (any version), most flash carts |
| `chroma_organ_v0_4.bin` + `.cfg` | jzintv, LTO Flash! and other `.bin`/`.cfg` loaders |
| `chroma_organ_v0_4.ecs` | BackBit Pro |
| `src/` | The source, in the project repository (see **Building it**) |

You need one hand controller. No ECS, Intellivoice or JLP is needed. It uses the standard memory
map: $5000, $A000-$BFFF, $C040+.

## Getting started
1. Load Chroma Organ the way you load any game on your system.
2. After 2 seconds of black, the Gruntled Games intro plays: the logo, then a little yellow note
   walks in and the star twinkles. Any side button or keypad key skips it.
3. The title screen lists the keypad controls. Press any key, move the disc or press a side button
   to begin. The show also starts by itself after about 8 seconds.
4. The cartridge starts playing its first tune, Groove, and the shapes move with it.
5. Try the number keys to change the picture, and the disc to play a melody on top.

Whenever you change a setting, its name appears at the bottom of the screen for about 2½ seconds.

In jzintv with Audio In, Chroma Organ starts in Line In instead (see **Line In**).

## Controls
Every control works at any time, so you can change the picture in the middle of a song.

| Control | What it does |
|---|---|
| 1 | **Solid**: filled shapes, the bass shape inside the lead's |
| 2 | **Hole**: the bass cuts a hole in the lead's shape |
| 3 | **Ring**: outlines only |
| 4 | **Wide**: 1, 2, 5 or 10 shapes across |
| 5 | **High**: 1, 2, 3 or 6 shapes down |
| 6 | **Auto** on or off: a new shape and layout every two bars |
| 7 | **Color**: Mono, Pitch, Ripple or Rainbow |
| 8 | **Contour**: Diamond or Square |
| 9 | **Tune**: Groove, Dreamy, Drive or Sway |
| 0 | **Music**, **Jam Only** and, in jzintv with Audio In, **Line In** |
| CLEAR | Gain down: smaller shapes |
| ENTER | Gain up: bigger shapes (6 steps; it starts at 4) |
| Disc | Plays the lead in the tune's scale: 16 notes, lowest at the top (N), rising clockwise |
| Top side button | Snare |
| Lower left side button | Kick drum |
| Lower right side button | Hi-hat |

**Overlay text**, left to right, top to bottom:

| | | |
|---|---|---|
| SOLID | HOLE | RING |
| WIDE | HIGH | AUTO |
| COLOR | CONTOUR | TUNE |
| GAIN − | MUSIC | GAIN + |

In jzintv the keypad is on the computer's keyboard. See jzintv's own documentation for its key map.

## The picture
The cartridge has three voices, and each drives part of the picture:
- **Lead** (the melody) is the outer shape.
- **Bass** is the inner shape, drawn at about 5/8 of the lead's size so the two nest.
- **Drums:** the kick pumps the inner shape.

Loudness sets each shape's size, and pitch sets its colour. The edges are smooth 45° lines.

**Shapes (keys 1-3)**
- **Solid** fills both shapes, with the bass on top of the lead.
- **Hole** lets the bass cut a hole through the lead's shape.
- **Ring** draws outlines only.

**Layout (keys 4-6):** **Wide** and **High** repeat the shapes across and down the screen, from one
large pair up to 10 × 6 small ones. **Auto** picks a new shape and layout every two bars.

**Colour (key 7)**
- **Mono:** each tune's own two colours, one for the lead and one for the bass.
- **Pitch:** each of the 12 notes has its own colour, going round the colour wheel.
- **Ripple:** each new note starts in the middle and spreads outward as a ring, so the rings show
  the last few notes.
- **Rainbow:** the colours step outward ring by ring and keep turning.

**Contour (key 8):** **Diamond** draws diamonds, and **Square** draws squares.

**Tunes (key 9)**

| Tune | Scale | Mono colours (lead, bass) |
|---|---|---|
| Groove | Major | Red, blue |
| Dreamy | Minor | Purple, blue |
| Drive | Minor | Yellow, red |
| Sway | Mixolydian | Green, orange |

## Playing along
Key 0 switches between letting the cartridge play and playing the show yourself.
- **Music:** the cartridge plays the tune. You can add a melody on the disc and drums on the side
  buttons.
- **Jam Only:** the cartridge goes quiet and you are the band. Every note you play on the disc, and
  every drum hit, drives the picture.

The disc always plays notes from the current tune's scale, so whatever you play stays in key.
Change the tune with key 9 to get a different scale.

## Line In
Line In makes the show follow real music. It works only in **jzintv with Audio In**, which listens to the computer's sound and passes
what it hears to the Intellivision program. When Chroma Organ finds it, it starts in Line In, and key
0 cycles **Music**, **Jam Only** and **Line In**. Everywhere else, Line In doesn't appear.

**What you see**
- The **left channel** drives the outer shape, and the **right channel** the inner one.
- The **pitch** of each channel picks its colour.
- The disc and side buttons still play on top, so you can jam along with a record.

All the picture controls (keys 1-8, CLEAR and ENTER) work as usual.

**Starting it:** in the jzintv with Audio In download, start some music playing and double-click
**Chroma Organ - listen to this PC** (or **this computer**). You need your own `exec.bin` and
`grom.bin` in its `rom` folder. From the command line, run it with `--audio-in=system` and this ROM.
On a Mac, macOS asks once for **System Audio Recording** permission. The jzintv with Audio In
README covers microphones, other input devices and WAV files.

## Tips and troubleshooting
- **Shapes too small or too big?** Use CLEAR and ENTER to change the gain. It matters most in Line
  In with quiet music.
- **Want a show that runs itself?** Turn on Auto (key 6) and pick Ripple or Rainbow (key 7).
- **Line In colours look rough?** Pitch is clearest with a simple melody or a solo instrument. Busy,
  full mixes still move the shapes, but the colours wander more.
- **No Line In on key 0?** Chroma Organ didn't find Audio In. Check that you started
  `jzintv-audio-in`, not another copy of jzintv.
- **Line In picture stays still?** Check the music is actually playing, and not muted, on the
  device that's set as the default output.
- **Small toothed edges?** Where two neighbouring rings both use one of the paler colours, the
  Intellivision can't draw a smooth diagonal between them, so one ring takes the nearest basic
  colour. It shows most in Ripple.
- **On a real console** the picture is redrawn while the screen is being drawn. This version
  hasn't been tried on a console yet, so watch for tearing there.

## Building it
The source is in `src/`:
- `chroma.asm`: the program.
- `gen.py`: the tunes and tables, written to `gen_data.asm` at build time.
- `lib/`: the hardware names and the frame loop, controller, text, random-number and sound-effect
  routines it uses.
- `intro/`: the Gruntled Games intro (from the Gruntled Games intro kit), with Chroma Organ's
  character, a yellow eighth note (`chroma_note.asm`). `chroma.asm` sets it to 2 seconds of black
  before the logo (`GGK_DELAY 120`), and lends it 14 words at `$0314` while it plays.
- `t_timing.asm`: a timing build.

`src/build.sh [name]` builds it into `build/`. It needs `bash`, `python3` and `as1600`, jzintv's
assembler. The project's `scripts/build.sh` also builds `as1600`, and `src/build.sh` finds it
there. On Windows, run it in the MSYS2 UCRT64 terminal, after `pacman -S python`.

Notes for changing it:
- Code starts at `$5000`, with data at `$A000` and `$C040`. Don't put code at `$7000`: the EXEC
  checks there.
- `MUSIC` at `$011E`: 1 = Music, 0 = Jam Only, 2 = Line In. `HASAI` at `$0184` is 1 when the
  analyser was found.
- The busiest frame has about 2,500 cycles to spare. The picture redraws 30 times a second, and the
  sound and controls run at 60.

## Versions
- **v0.4:** the Gruntled Games intro, with a yellow eighth note as its character, after 2 seconds
  of black.
- **v0.3:** the screen border stays black. It used to flash in the lead's colour on every snare
  hit and, in Line In, every beat, which framed the picture.
- **v0.2:** Line In.
- **v0.1:** the first version: the picture engine, four tunes, jamming on the disc and side buttons,
  and every keypad control.
