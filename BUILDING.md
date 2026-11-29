# Building jzintv with Audio In

Most people don't need to build it: the Releases page has downloads for Windows, macOS and Linux,
built automatically from this repository (see [docs/RELEASING.md](docs/RELEASING.md)). This page
is for building your own copy.

Two scripts do the work, the same on every computer:

```
bash scripts/build.sh            # builds dist/bin/jzintv-audio-in and dist/bin/as1600
python3 scripts/selftest.py dist/bin/jzintv-audio-in   # checks it hears (add .exe on Windows)
bash scripts/package.sh mytest   # makes dist/jzintv-audio-in-mytest-<platform>.zip
```

`selftest.py` runs the program with no window or sound card, a stand-in BIOS it makes itself
(one instruction that loops; the real BIOS can't be shipped), and `test/test_notes.wav` as the
sound. It reads the Audio In registers through jzintv's debugger and checks the IDs and the first
notes. The automatic builds run it on every system, so a build that can't hear fails there.

`build.sh` first downloads SDL2 2.32.10 and builds it as a static library in `deps/`. That takes a
few minutes, once. The result is a single program with no SDL2 library next to it, so it can't
clash with the `SDL2.dll` that comes with jzintv. If a step fails, the compiler's messages are in
`dist/build_log.txt`.

## Windows
1. Install [MSYS2](https://www.msys2.org) (free) and open **MSYS2 UCRT64** from the Start menu.
2. Install the tools:
   ```
   pacman -S --needed make zip curl mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake mingw-w64-ucrt-x86_64-ninja
   ```
3. Go to this folder (MSYS2 sees `C:\` as `/c/`) and run `bash scripts/build.sh`.

## macOS
1. Install Apple's Command Line Tools (`xcode-select --install`) and cmake (`brew install cmake`,
   or from cmake.org).
2. Run `bash scripts/build.sh`.

It builds for Apple silicon and Intel and joins them into one program, for macOS 11 and later.
The `system` source needs the macOS 14.2 SDK or newer to build, and macOS 14.2 or later to run.

## Linux
Install gcc, make, cmake and the development packages SDL uses, so that it can talk to X11,
Wayland, PulseAudio, PipeWire and ALSA. On Debian or Ubuntu:

```
sudo apt-get install build-essential cmake ninja-build zip \
  libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev \
  libxkbcommon-dev libwayland-dev wayland-protocols libdecor-0-dev \
  libegl1-mesa-dev libgl1-mesa-dev libgles2-mesa-dev \
  libpulse-dev libasound2-dev libpipewire-0.3-dev libdbus-1-dev libudev-dev
```

Then run `bash scripts/build.sh`.

## The browser version
`scripts/build_web.sh` builds Chroma Organ for web browsers with [Emscripten](https://emscripten.org),
using jzintv's own `Makefile.emscripten_sdl2`. It needs `emcc` on the PATH; the automatic builds
use Emscripten 3.1.74:
```
git clone https://github.com/emscripten-core/emsdk.git && cd emsdk
./emsdk install 3.1.74 && ./emsdk activate 3.1.74 && source ./emsdk_env.sh
cd /path/to/jzintv-audio-in && bash scripts/build_web.sh mytest
```
The result is `dist/jzintv-audio-in-mytest-web/Chroma Organ.html`: the page (from `web/shell.html`)
with the program built in (`-sSINGLE_FILE`), so it works when it's opened straight from a folder.
It's a download like the others: people double-click it to play in their browser.

How it fits together:
- `web/shell.html` is the page. It takes the visitor's `exec.bin` and `grom.bin` (they stay in the
  browser, in IndexedDB), writes them into the emulator's file system, and starts it. It also
  captures the microphone, a music file or a browser tab with Web Audio and feeds it to Audio In,
  and draws the on-screen keypad, disc and side buttons, which press jzintv's keys.
- `jzintv/src/jzintv_em.c` is jzintv's browser main loop. It boots `/exec.bin`, `/grom.bin` and
  `/chroma.rom` (built into the page) with `--audio-in=system`.
- `jzintv/src/audin/audin_web.c` is the browser's `system` source: whatever the page feeds it.

## What's where
| Path | What it is |
|---|---|
| `jzintv/` | jzintv 20200712, with the Audio In patch applied |
| `jzintv/src/audin/` | The Audio In code (see below) |
| `chroma_organ/` | Chroma Organ: the ROM, its manual and its source (`src/build.sh` rebuilds it) |
| `scripts/` | The build, self-test and package scripts |
| `package/` | What goes in the downloads besides the program: launchers and text files |
| `web/shell.html` | The browser version's page |
| `test/test_notes.wav` | 8 seconds of known notes, for testing (see docs/AUDIO_IN.md) |
| `.github/workflows/build.yml` | The automatic builds |

The Audio In code in `jzintv/src/audin/`:
- `audin.c`: the analyser and the registers.
- `audin_sdl.c`: input devices through SDL2, and Linux `system`.
- `audin_win.c`: Windows `system`, through WASAPI loopback.
- `audin_mac.m`: macOS `system`, through a Core Audio process tap.
- `audin_none.c`: the stand-in for builds without SDL2.

The patch also touches `Makefile.common`, `cfg/cfg.c`, `cfg/cfg.h`, `cfg/usage.c` and (for Linux)
`plat/plat_sdl.c`. To see every change against the original jzintv 20200712 source, compare with
the original release or look at the first commit's history.

## Building the jzintv makefiles by hand
`scripts/build.sh` runs jzintv's own makefiles (`Makefile.w32_sdl2`, `Makefile.osx_sdl2`,
`Makefile.linux_sdl2` in `jzintv/src`) with a few settings:
- `AUDIN_WINLOOP=1` (Windows) or `AUDIN_MACTAP=1` (macOS) add the `system` source.
- `GNU_READLINE=0`.
- `WARN`/`WARNXX` without `-Werror`: newer compilers warn about more than jzintv's 2020 makefiles
  expect.
