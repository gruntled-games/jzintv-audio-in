#!/bin/bash
# Chroma Organ in Line In: the light show follows whatever this computer is playing.
cd "$(dirname "$0")"
have() { [ -f "rom/$1" ] || [ -f "$1" ]; }
if ! have exec.bin || ! have grom.bin; then
    echo
    echo "  Chroma Organ needs your own Intellivision BIOS files,"
    echo "  exec.bin and grom.bin. They aren't included."
    echo
    echo "  Copy them into this folder, then run this launcher again:"
    echo "      $(pwd)/rom"
    echo
    read -r -p "Press Return to close."
    exit 1
fi
./bin/jzintv-audio-in -z3 --audio-in=system "chroma_organ/@ROM@" || read -r -p "Press Return to close."
