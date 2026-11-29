#!/bin/bash
# build_sdl2.sh PREFIX -- downloads SDL2 and builds it as a static library
# into PREFIX, so jzintv-audio-in needs no SDL2 DLL or dylib next to it (and
# can't clash with the SDL2.dll that ships with jzintv on Windows).
#   macOS:   one library for Apple silicon and Intel, for macOS 11 and later
#   Windows: run from the MSYS2 UCRT64 terminal
#   Linux:   SDL loads X11 / Wayland / PulseAudio / PipeWire / ALSA at run
#            time, so their -dev packages must be installed when building
set -e
SDL_VERSION=2.32.10
PREFIX="${1:?usage: build_sdl2.sh PREFIX}"
mkdir -p "$PREFIX"
PREFIX="$(cd "$PREFIX" && pwd)"
if [ -x "$PREFIX/bin/sdl2-config" ] && [ "$("$PREFIX/bin/sdl2-config" --version)" = "$SDL_VERSION" ]; then
    echo "SDL2 $SDL_VERSION is already built in $PREFIX"
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
URL="https://github.com/libsdl-org/SDL/releases/download/release-$SDL_VERSION/SDL2-$SDL_VERSION.tar.gz"
echo "Downloading SDL2 $SDL_VERSION"
curl -fsSL -o sdl.tar.gz "$URL"
tar xzf sdl.tar.gz

EXTRA=()
case "$(uname -s)" in
    Darwin) EXTRA=(-DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0) ;;
    Linux)  EXTRA=(-DCMAKE_POSITION_INDEPENDENT_CODE=ON) ;;
esac
GEN=()
command -v ninja >/dev/null && GEN=(-G Ninja)

cmake -S "SDL2-$SDL_VERSION" -B build "${GEN[@]}" \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX="$PREFIX" \
      -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TEST=OFF \
      "${EXTRA[@]}"
cmake --build build --parallel
cmake --install build
echo "SDL2 $SDL_VERSION built in $PREFIX"
