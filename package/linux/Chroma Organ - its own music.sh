#!/bin/bash
# Chroma Organ playing its own tunes (no Audio In).
cd "$(dirname "$0")"
./bin/jzintv-audio-in "chroma_organ/@ROM@" || read -r -p "Press Return to close."
