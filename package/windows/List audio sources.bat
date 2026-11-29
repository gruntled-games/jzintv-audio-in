@echo off
rem Lists what --audio-in can listen to on this PC.
rem pushd (not cd) also works from a network or Parallels shared folder
pushd "%~dp0"
bin\jzintv-audio-in.exe --audio-in-list
pause
