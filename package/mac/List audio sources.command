#!/bin/bash
# Lists what --audio-in can listen to on this computer.
cd "$(dirname "$0")"
./bin/jzintv-audio-in --audio-in-list
read -r -p "Press Return to close."
