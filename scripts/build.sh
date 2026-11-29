#!/bin/bash
# build.sh -- builds jzintv-audio-in (and as1600) for this computer.
#   Windows: run from the MSYS2 UCRT64 terminal
#   macOS:   needs Apple's Command Line Tools (xcode-select --install), cmake
#   Linux:   needs gcc, make, cmake and SDL's -dev packages (see BUILDING.md)
# The results go in dist/bin/. SDL2 is built once, statically, in deps/.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/jzintv/src"
OUT="$ROOT/dist/bin"
LOG="$ROOT/dist/build_log.txt"
mkdir -p "$OUT"
: > "$LOG"

case "$(uname -s)" in
    Darwin)               PLATFORM=mac ;;
    Linux)                PLATFORM=linux ;;
    MINGW*|MSYS*|CYGWIN*) PLATFORM=windows ;;
    *) echo "Don't know how to build on $(uname -s)."; exit 1 ;;
esac
if [ "$PLATFORM" = windows ] && [ "$MSYSTEM" != UCRT64 ]; then
    echo "On Windows, run this from the 'MSYS2 UCRT64' terminal."
    exit 1
fi
NCPU="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"

echo "== SDL2 (static)"
SDLP="$ROOT/deps/sdl2-$PLATFORM"
bash "$ROOT/scripts/build_sdl2.sh" "$SDLP" >> "$LOG" 2>&1 || {
    echo "   SDL2 didn't build; see dist/build_log.txt"; tail -20 "$LOG"; exit 1; }
export PATH="$SDLP/bin:$PATH"
echo "   ok: SDL2 $(sdl2-config --version)"

# jzintv includes <SDL2/SDL.h>, so it needs the folder above sdl2-config's
SDLCF="-DUSE_SDL2 $(sdl2-config --cflags) -I$SDLP/include"

# Warnings stay warnings: newer compilers warn about more than jzintv's
# 2020 makefiles expect, and -Werror would stop the build.
# GCC 14 and later also turn some old-style C into errors; these keep them
# as warnings.
OLDC="-Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types -Wno-error=int-conversion"
WARNS=(WARN="-Wall -W -Wshadow -Wpointer-arith $OLDC" WARNXX="-Wall -W -Wshadow -Wpointer-arith")

run_make() {    # run_make <makefile> <target> [VAR=value...]
    local mf="$1" target="$2"; shift 2
    make -f "$mf" "${WARNS[@]}" GNU_READLINE=0 "$@" clean >/dev/null 2>&1 || true
    # "make clean" misses a few platform-only objects (gfx_sdl2_osx.o on
    # macOS), and the Mac build compiles twice, once per chip
    find . \( -name '*.o' -o -name '*.a' \) -delete
    if ! make -f "$mf" "${WARNS[@]}" GNU_READLINE=0 "$@" -j"$NCPU" "$target" >> "$LOG" 2>&1; then
        echo "   Building $target failed. The compiler's messages are in dist/build_log.txt:"
        grep -n -i "error" "$LOG" | tail -15
        exit 1
    fi
}

echo "== jzintv-audio-in ($PLATFORM)"
cd "$SRC"
case "$PLATFORM" in
windows)
    # Makefile.w32_sdl2 passes SDL2_CFLAGS only when linking, so the include
    # folders go in EXTRA, which every compile uses
    WININC="-I$SDLP/include -I$SDLP/include/SDL2"
    run_make Makefile.w32_sdl2 ../bin/jzintv.exe AUDIN_WINLOOP=1 SDL2_CFLAGS="$SDLCF" EXTRA="$WININC"
    cp ../bin/jzintv.exe "$OUT/jzintv-audio-in.exe"
    run_make Makefile.w32_sdl2 ../bin/as1600.exe AUDIN_WINLOOP=1 SDL2_CFLAGS="$SDLCF" EXTRA="$WININC"
    cp ../bin/as1600.exe "$OUT/as1600.exe"
    ;;
linux)
    run_make Makefile.linux_sdl2 ../bin/jzintv SDL2_CFLAGS="$SDLCF"
    cp ../bin/jzintv "$OUT/jzintv-audio-in"
    run_make Makefile.linux_sdl2 ../bin/as1600 SDL2_CFLAGS="$SDLCF"
    cp ../bin/as1600 "$OUT/as1600"
    ;;
mac)
    # one build per chip, joined into one file
    CF="$SDLCF"
    LF="$(sdl2-config --static-libs) -framework AppKit -framework Foundation -framework CoreAudio -lobjc"
    for A in arm64 x86_64; do
        MARGS=(ARCH="-arch $A" MACOS_VERSION_MIN=11.0 EXTRA="-DBYTE_LE"
               SDL2_CFLAGS="$CF" SDL2_LFLAGS="$LF" AUDIN_MACTAP=1)
        run_make Makefile.osx_sdl2 ../bin/jzintv "${MARGS[@]}"
        cp ../bin/jzintv "$ROOT/dist/jzintv-$A"
        run_make Makefile.osx_sdl2 ../bin/as1600 "${MARGS[@]}"
        cp ../bin/as1600 "$ROOT/dist/as1600-$A"
    done
    lipo -create "$ROOT/dist/jzintv-arm64" "$ROOT/dist/jzintv-x86_64" -output "$OUT/jzintv-audio-in"
    lipo -create "$ROOT/dist/as1600-arm64" "$ROOT/dist/as1600-x86_64" -output "$OUT/as1600"
    rm -f "$ROOT"/dist/jzintv-arm64 "$ROOT"/dist/jzintv-x86_64 "$ROOT"/dist/as1600-*
    codesign --force -s - "$OUT/jzintv-audio-in" "$OUT/as1600"   # ad-hoc: lets it run on Apple silicon
    ;;
esac
cd "$ROOT"

echo "== Done: dist/bin/"
ls -l "$OUT"
echo
if [ "$PLATFORM" = windows ]; then "$OUT/jzintv-audio-in.exe" --audio-in-list || true
else "$OUT/jzintv-audio-in" --audio-in-list || true; fi
