jzintv with Audio In
====================

This is the jzintv Intellivision emulator with one addition: Audio In. It
listens to sound on your computer (whatever is playing, a microphone, or a WAV
file) and passes what it hears to the Intellivision program. Chroma Organ, a
music light show, is included to show it off: its pictures follow the music.

Everything else works just like ordinary jzintv, so it runs any Intellivision
game too.


WHAT YOU NEED
-------------
  * Your own Intellivision BIOS files, exec.bin and grom.bin. They aren't
    included. Copy them into the "rom" folder.
  * Windows 10 or 11, macOS 11 or later, or 64-bit Linux.
    Listening to the computer's own sound needs Windows 10 or 11,
    macOS 14.2 or later, or Linux with PulseAudio or PipeWire.


PLAY
----
Double-click one of the launchers:

  Chroma Organ - listen to this PC / this computer
        The light show follows whatever the computer is playing.
        Start some music first.
  Chroma Organ - microphone
        It listens to your microphone. Play music in the room, clap, sing.
  Chroma Organ - its own music
        Chroma Organ plays its own tunes, and you can jam along.
  List audio sources
        Shows every sound source on this computer, with its number.

Chroma Organ's controls are in chroma_organ/Chroma Organ manual.txt. In
short: keypad 1-9 change the picture, 0 switches Music / Jam Only / Line In,
CLEAR and ENTER make the shapes smaller and bigger, and the disc and side
buttons play along. Either hand controller works. In jzintv the controllers
are on your keyboard (or a gamepad): the key map is in
extras/jzintv manual.txt.

The launchers open a 1024x768 window. F9 switches to full screen (good on a
big TV), PgUp/PgDn change the volume, and F1 quits.


FIRST TIME ON A MAC
-------------------
These downloads aren't signed with a paid Apple developer certificate, so
macOS blocks them at first:
  1. Right-click (or Control-click) a launcher and choose Open, then Open
     again. If macOS still refuses, open System Settings > Privacy & Security
     and click "Open Anyway".
  2. Or, once, in Terminal: xattr -dr com.apple.quarantine <this folder>
     (type the command, then drag this folder into the Terminal window).
The first time it listens, macOS asks for "System Audio Recording" (or
"Microphone") permission for Terminal. Allow it.


FIRST TIME ON WINDOWS
---------------------
Windows SmartScreen may say "Windows protected your PC". Click "More info",
then "Run anyway". If the microphone gives silence, check Settings >
Privacy & security > Microphone and let desktop apps use it.


ALREADY HAVE JZINTV?
--------------------
Unzip this folder over your existing jzintv folder (the one with bin and rom
in it). Nothing of jzintv's is replaced: you get bin/jzintv-audio-in next to
your jzintv, and it uses the BIOS already in your rom folder. The launchers
work from there too. Your usual jzintv is untouched.


FROM THE COMMAND LINE
---------------------
jzintv-audio-in takes every option ordinary jzintv does, plus:

  --audio-in=system         whatever the computer is playing
  --audio-in=default        the default input device (usually the microphone)
  --audio-in=2              an input device by its number from the list
  --audio-in=USB            ...or by part of its name
  --audio-in=file:song.wav  a WAV file, looped (16-bit PCM or 32-bit float)
  --audio-in-list           lists the sources, then quits
  --audio-in-agc=0          turns off automatic gain (by default, levels are
                            measured against the recent peak, so quiet and
                            loud music both fill the screen)

For example:
  bin/jzintv-audio-in --audio-in=system chroma_organ/<the .rom file>

Notes on "system":
  * Windows hears everything playing on the default output device, jzintv's
    own sound included. If you change the default device, restart jzintv.
  * macOS leaves jzintv's own sound out.
  * Linux uses the first "Monitor of ..." source. To pick another, use its
    number from the list.


MORE
----
The source, the developer notes (the Audio In registers, for making your own
programs react to music) and new versions are in the project repository: see
"jzintv-audio-in SOURCE.txt". jzintv is free software under the GPL licence,
and so is Audio In: see "jzintv-audio-in LICENSE.txt".

Chroma Organ is published by Gruntled Games.
