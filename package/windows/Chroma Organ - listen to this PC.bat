@echo off
rem Chroma Organ in Line In: the light show follows whatever this PC is playing.
cd /d "%~dp0"
bin\jzintv-audio-in.exe --audio-in=system "chroma_organ\@ROM@"
if errorlevel 1 pause
