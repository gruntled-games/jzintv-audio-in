# Changes

## r4
- **Downloads for Windows, macOS and Linux,** built automatically by GitHub Actions and published
  to GitHub Releases and itch.io.
- **One program, nothing else.** SDL2 is built in, so there's no DLL or dylib beside it, and it
  can't clash with the `SDL2.dll` that comes with jzintv.
- **Shares a jzintv folder.** The download is laid out like jzintv's (`bin/`, `rom/`), with no
  file names in common, so it can be unzipped over an existing jzintv. It finds the BIOS in the
  `rom` folder by itself.
- **Double-click launchers** for Chroma Organ (listen to the computer, the microphone, or its own
  music) and for listing the audio sources.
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
