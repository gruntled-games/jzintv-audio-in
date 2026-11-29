#!/bin/bash
# package.sh [version] -- turns dist/bin/ into the download for this platform:
#   dist/jzintv-audio-in-<version>-<platform>/   and the same as a .zip
# The folder is laid out like jzintv's own (bin/, rom/), and none of its file
# names clash with jzintv's, so it can be unzipped over an existing jzintv.
# REPO_URL (environment) is the source link written into SOURCE.txt.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-dev}"
case "$(uname -s)" in
    Darwin) PLATFORM=mac; EXE=jzintv-audio-in ;;
    Linux)  PLATFORM=linux; EXE=jzintv-audio-in ;;
    *)      PLATFORM=windows; EXE=jzintv-audio-in.exe ;;
esac
NAME="jzintv-audio-in-$VERSION-$PLATFORM"
PKG="$ROOT/dist/$NAME"
[ -f "$ROOT/dist/bin/$EXE" ] || { echo "dist/bin/$EXE is missing: run scripts/build.sh first."; exit 1; }

rm -rf "$PKG" "$PKG.zip"
mkdir -p "$PKG/bin" "$PKG/rom" "$PKG/chroma_organ" "$PKG/extras"
cp "$ROOT/dist/bin/$EXE" "$PKG/bin/"
cp "$ROOT/package/PUT_BIOS_HERE.txt" "$PKG/rom/"
ROM="$(cd "$ROOT/chroma_organ" && ls chroma_organ_v*.rom | sort -V | tail -1)"
BASE="${ROM%.rom}"
cp "$ROOT/chroma_organ/$BASE".* "$PKG/chroma_organ/"
cp "$ROOT/chroma_organ/README.md" "$PKG/chroma_organ/Chroma Organ manual.txt"
cp "$ROOT/test/test_notes.wav" "$PKG/extras/"
cp "$ROOT/jzintv/doc/jzintv/jzintv.txt" "$PKG/extras/jzintv manual.txt"
cp "$ROOT/package/README_PLAYERS.txt" "$PKG/jzintv-audio-in README.txt"
cp "$ROOT/LICENSE" "$PKG/jzintv-audio-in LICENSE.txt"
REPO_URL="${REPO_URL:-https://github.com/gruntled-games/jzintv-audio-in}"
sed -e "s|@VERSION@|$VERSION|" -e "s|@REPO@|$REPO_URL|" "$ROOT/package/SOURCE.txt" > "$PKG/jzintv-audio-in SOURCE.txt"

# the launchers, with the ROM's file name filled in
for f in "$ROOT/package/$PLATFORM"/*; do
    out="$PKG/$(basename "$f")"
    sed "s/@ROM@/$BASE.rom/g" "$f" > "$out"
    chmod +x "$out"
done
if [ "$PLATFORM" = windows ]; then      # Windows batch files want CRLF
    for f in "$PKG"/*.bat; do sed -i 's/$/\r/' "$f"; done
fi

cd "$ROOT/dist"
if command -v zip >/dev/null; then
    zip -qr -X "$NAME.zip" "$NAME"
    echo "packaged dist/$NAME.zip"
else
    echo "packaged dist/$NAME/ (no zip command here, so no .zip)"
fi
