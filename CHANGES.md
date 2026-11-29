# Changes

## r6
- **Microphones are quieter at rest:** Audio In learns the room's background noise (hiss, a fan)
  and treats it as silence, so an idle microphone no longer fills the screen. Files, tabs and the
  computer's own sound are unchanged.
- **Sound in the browser version:** the intro's "ta-daa" and Chroma Organ's own music now play.
- **Chroma Organ in the browser:** the visitor loads their own BIOS once, and it listens to the
  microphone, a music file or another browser tab. On-screen keypad, disc and side buttons. It's
  one more download, `Chroma Organ.html`, which people double-click to play: nothing to install.
- **The source beside every release:** a `-source` zip goes to GitHub Releases and to itch.io with
  the programs, as the GPL asks.
- **jzintv's changed files** each carry a dated note saying what Gruntled Games changed.

## r5
- **Chroma Organ v0.4:** the Gruntled Games intro, with a yellow eighth note walking in, after
  2 seconds of black.
- **Bigger window:** the Chroma Organ launchers open a 1024x768 window (jzintv's `-z3`).
- **Clearer first run:** if the BIOS files are missing, the launchers say so in plain words and
  show which folder to put them in.
- **Self-test in every build:** each system's build runs the program with the test WAV and checks
  the notes it hears, so a broken build fails on GitHub instead of on someone's computer.

## r4
- **Downloads for Windows, macOS and Linux,** built automatically by GitHub Actions and published
  to GitHub Releases and itch.io.
- **One program, nothing else.** SDL2 is built in, so there's no DLL or dylib beside it, and it
  can't clash with the `SDL2.dll` that comes with jzintv.
- **Shares a jzintv folder.** The download is laid out like jzintv's (`bin/`, `rom/`), with no
  file names in common, so it can be unzipped over an existing jzintv. It finds the BIOS in the
  `rom` folder by itself.
- **Double-click launchers** for Chroma Organ (listen to the computer, the microphone, or its own
  music) and for listing the audio sources. They also work from network and Parallels shared
  folders.
- **macOS:** one program for Apple silicon and Intel, and it runs on macOS 11 and later. The
  `system` source still needs 14.2.
- **Linux `system`:** the first PulseAudio or PipeWire "Monitor of" source.
- **Chroma Organ v0.3:** the border stays black.

## r3
- **Windows support,** with the `system` source through WASAPI loopback.

## r2
- The macOS build finds Homebrew's SDL2 when it's installed as `sdl2-compat`.

## r1
- **The first version:**
  - the Audio In analyser and its registers;
  - input devices through SDL2;
  - macOS `system` through a Core Audio process tap;
  - WAV-file input.
