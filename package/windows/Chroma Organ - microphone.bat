@echo off
rem Chroma Organ in Line In, listening to the default microphone.
rem pushd (not cd) also works from a network or Parallels shared folder
pushd "%~dp0"
bin\jzintv-audio-in.exe --audio-in=default "chroma_organ\@ROM@"
if errorlevel 1 pause
