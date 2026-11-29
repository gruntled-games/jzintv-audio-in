@echo off
rem Chroma Organ playing its own tunes (no Audio In).
cd /d "%~dp0"
bin\jzintv-audio-in.exe "chroma_organ\@ROM@"
if errorlevel 1 pause
