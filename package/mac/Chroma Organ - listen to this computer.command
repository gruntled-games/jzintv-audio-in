#!/bin/bash
# Chroma Organ in Line In: the light show follows whatever this computer is playing.
cd "$(dirname "$0")"
./bin/jzintv-audio-in --audio-in=system "chroma_organ/@ROM@" || read -r -p "Press Return to close."
