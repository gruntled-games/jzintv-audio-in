#!/bin/bash
# Chroma Organ in Line In, listening to the default microphone.
cd "$(dirname "$0")"
./bin/jzintv-audio-in --audio-in=default "chroma_organ/@ROM@" || read -r -p "Press Return to close."
