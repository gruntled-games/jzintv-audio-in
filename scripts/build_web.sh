#!/bin/bash
# build_web.sh [version] -- builds the browser version of Chroma Organ:
#   dist/jzintv-audio-in-<version>-web/  (index.html: the page with the program built in)
#   and the same as a .zip, ready for itch.io ("played in the browser").
# Needs Emscripten (emcc on the PATH; see BUILDING.md). The visitor loads
# their own BIOS in the page; Chroma Organ is built in.
set -e
trap 'echo "   build_web.sh stopped at line $LINENO."' ERR
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-dev}"
SRC="$ROOT/jzintv/src"
NAME="jzintv-audio-in-$VERSION-web"
OUT="$ROOT/dist/$NAME"
LOG="$ROOT/dist/build_log_web.txt"
command -v emcc >/dev/null || { echo "This needs Emscripten: emcc isn't on the PATH."; exit 1; }
mkdir -p "$ROOT/dist"
: > "$LOG"
ROM="$(cd "$ROOT/chroma_organ" && ls chroma_organ_v*.rom | sort -V | tail -1)"
NCPU="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
echo "== Browser version: Chroma Organ ($ROM), emcc $(emcc --version | head -1 | sed 's/.*) //')"

LF="--shell-file $ROOT/web/shell.html"
LF="$LF --embed-file $ROOT/chroma_organ/$ROM@/chroma.rom"
LF="$LF -sEXPORTED_RUNTIME_METHODS=FS,HEAPF32"
LF="$LF -sEXPORTED_FUNCTIONS=_main,_malloc,_audin_web_feed,_audin_web_rate,_audin_web_noisy,_web_start"
# The program goes inside the page rather than in a separate jzintv.wasm, so the page also
# works when it's opened straight from a folder (browsers won't fetch a .wasm from file://).
LF="$LF -sSINGLE_FILE=1"

cd "$SRC"
make -f Makefile.emscripten_sdl2 clean >/dev/null 2>&1 || true
find . \( -name '*.o' -o -name '*.a' \) -delete
if ! make -f Makefile.emscripten_sdl2 WARN="-Wall -W" WARNXX="-Wall -W" LFLAGS="$LF" \
        -j"$NCPU" ../bin/jzintv.html >> "$LOG" 2>&1; then
    echo "   The browser build failed. The compiler's messages are in dist/build_log_web.txt:"
    grep -n -i "error" "$LOG" | tail -15
    exit 1
fi

rm -rf "$OUT" "$OUT.zip"
mkdir -p "$OUT"
cp ../bin/jzintv.html "$OUT/index.html"
# With SINGLE_FILE, Emscripten puts the program inside the page itself; without it,
# there's a jzintv.js (and a jzintv.wasm) beside it.
for f in jzintv.js jzintv.wasm; do
    if [ -f "../bin/$f" ]; then cp "../bin/$f" "$OUT/"; fi
done
cd "$ROOT/dist"
if command -v zip >/dev/null; then
    (cd "$NAME" && zip -qr -X "../$NAME.zip" .)     # index.html at the top, as itch.io wants
    echo "== Done: dist/$NAME.zip"
else
    echo "== Done: dist/$NAME/"
fi
ls -l "$OUT"
