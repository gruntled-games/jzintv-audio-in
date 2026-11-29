# jzintv with Audio In

The [jzintv](http://spatula-city.org/~im14u2c/intv/) Intellivision emulator, with one addition:
**Audio In**. It listens to sound on your computer (whatever is playing, a microphone, or a WAV
file) and passes what it hears to the Intellivision program, 60 times a second.

**Chroma Organ**, a music light show by Gruntled Games, is included to show it off. Start some
music, and its shapes and colours follow along.

Everything else is ordinary jzintv, so it plays every Intellivision game as usual.

## Download
Get the download for your computer from the **Releases** page (or from Gruntled Games on itch.io):

| Download | Runs on |
|---|---|
| `...-windows.zip` | Windows 10 and 11 (64-bit) |
| `...-mac.zip` | macOS 11 and later, Apple silicon and Intel |
| `...-linux.zip` | 64-bit Linux |
| `...-web.zip` | Any up-to-date web browser (`Chroma Organ.html`) |

**You also need** your own Intellivision BIOS files, `exec.bin` and `grom.bin`. They aren't
included. Copy them into the download's `rom` folder.

## Play
Unzip the download, then double-click a launcher:

| Launcher | What it does |
|---|---|
| **Chroma Organ - listen to this PC** (or **this computer**) | The light show follows whatever the computer is playing. |
| **Chroma Organ - microphone** | It listens to the microphone: play music in the room, clap, sing. |
| **Chroma Organ - its own music** | Chroma Organ plays its own tunes, and you can jam along. |
| **List audio sources** | Shows every sound source, with its number. |

F9 switches to full screen and F1 quits. Chroma Organ's controls are in its manual,
`chroma_organ/Chroma Organ manual.txt`.

**First time on a Mac:** the downloads aren't signed with a paid Apple certificate, so right-click
a launcher and choose **Open** (or use System Settings ▸ Privacy & Security ▸ **Open Anyway**).
Allow **System Audio Recording** when macOS asks.
**First time on Windows:** if SmartScreen appears, click **More info ▸ Run anyway**.

## Play in your browser
The `...-web.zip` download holds `Chroma Organ.html`: unzip it and double-click it, and Chroma
Organ runs in your web browser, with nothing to install. You load your own `exec.bin` and
`grom.bin` once (they stay on your device), and it can listen to your microphone, a music file, or
another browser tab. There's an on-screen keypad and disc for touch screens.

## Already have jzintv?
Unzip the download **over your jzintv folder** (the one with `bin` and `rom` in it). None of its
files replace jzintv's. You get `bin/jzintv-audio-in` beside your `jzintv`, using the BIOS already
in your `rom` folder, and the launchers work from there too.

## Audio sources
`jzintv-audio-in` takes every jzintv option, plus these:

| Option | Listens to |
|---|---|
| `--audio-in=system` | Whatever the computer is playing |
| `--audio-in=default` | The default input device (usually the microphone) |
| `--audio-in=2` or `--audio-in=USB` | An input device, by its number from the list or part of its name |
| `--audio-in=file:song.wav` | A WAV file, looped |
| `--audio-in-list` | Lists the sources, then quits |
| `--audio-in-agc=0` | Turns off automatic gain |

How `system` works on each computer:
- **Windows 10 and 11:** everything on the default output device, jzintv's own sound included.
- **macOS 14.2 and later:** everything except jzintv itself.
- **Linux:** the first PulseAudio or PipeWire "Monitor of" source.

## For developers
- [docs/AUDIO_IN.md](docs/AUDIO_IN.md): the registers, so your own Intellivision programs can react
  to music.
- [BUILDING.md](BUILDING.md): building it yourself.
- [docs/RELEASING.md](docs/RELEASING.md): how releases are built and published.
- [CHANGES.md](CHANGES.md): what changed in each version.

## Licence
jzintv is free software under the GNU General Public License, version 2 ([LICENSE](LICENSE)), and
so is Audio In. jzintv is by Joe Zbiciak; this project isn't affiliated with him, or with anyone
who owns Intellivision. Chroma Organ is published by Gruntled Games.
