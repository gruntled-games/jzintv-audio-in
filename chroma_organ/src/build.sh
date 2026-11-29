#!/bin/bash
# build.sh [name] -- builds Chroma Organ from this folder.
#   Writes ../build/<name>.rom, <name>.bin + <name>.cfg and <name>.lst
#   (name defaults to chroma_organ).
# Needs python3 and as1600, the assembler that comes with jzintv.
# scripts/build.sh builds it into dist/bin/. This script looks there, then
# on the PATH; or set AS=/path/to/as1600.
set -e
cd "$(dirname "$0")"
NAME=${1:-chroma_organ}
if [ -z "$AS" ]; then
    for c in ../../dist/bin/as1600 ../../dist/bin/as1600.exe; do
        [ -x "$c" ] && AS="$c" && break
    done
fi
AS=${AS:-$(command -v as1600 || true)}
[ -n "$AS" ] || { echo "as1600 wasn't found. Build jzintv with Audio In first, or set AS=/path/to/as1600."; exit 1; }
python3 gen.py
mkdir -p ../build
out=$("$AS" -o ../build/$NAME.rom -l ../build/$NAME.lst -i lib chroma.asm 2>&1)
echo "$out" | grep -q "ERRORS DETECTED 0" || { echo "$out" | grep -v "^ *$" | head -40; exit 1; }
"$AS" -o ../build/$NAME.bin -i lib chroma.asm >/dev/null 2>&1
echo "built ../build/$NAME.rom and ../build/$NAME.bin + .cfg"
