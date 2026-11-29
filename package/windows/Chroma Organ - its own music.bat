@echo off
rem Chroma Organ playing its own tunes (no Audio In).
rem pushd (not cd) also works from a network or Parallels shared folder
pushd "%~dp0"
bin\jzintv-audio-in.exe "chroma_organ\@ROM@"
if errorlevel 1 pause
