@echo off
rem Chroma Organ in Line In, listening to the default microphone.
cd /d "%~dp0"
bin\jzintv-audio-in.exe --audio-in=default "chroma_organ\@ROM@"
if errorlevel 1 pause
