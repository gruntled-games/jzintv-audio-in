@echo off
rem Chroma Organ in Line In: the light show follows whatever this PC is playing.
rem pushd (not cd) also works from a network or Parallels shared folder
pushd "%~dp0"
bin\jzintv-audio-in.exe --audio-in=system "chroma_organ\@ROM@"
if errorlevel 1 pause
