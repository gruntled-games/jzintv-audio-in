@echo off
rem Lists what --audio-in can listen to on this PC.
cd /d "%~dp0"
bin\jzintv-audio-in.exe --audio-in-list
pause
